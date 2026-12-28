#include "store.h"
#include "catalogue.h"
#include <KLocalizedString>
#include <PackageKit/Daemon>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDir>
#include <QFile>
#include <QFutureWatcher>
#include <QJsonArray>
#include <QJsonDocument>
#include <QNetworkReply>
#include <QPointer>
#include <QProcess>
#include "updates.h"
#include <QRegularExpression>
#include <QStandardPaths>
#include <QStorageInfo>
#include <QtConcurrentRun>
#include <algorithm>
#include <gio/gio.h>

using namespace Qt::StringLiterals;
using PackageKit::Daemon, PackageKit::Transaction;

Store *Store::s_self = nullptr;
constexpr auto RESTORE = "/usr/lib/orelune/restore-point";
constexpr auto POINTS = "/boot/grub/restore-points.cfg";

namespace
{
// Runs work elsewhere and hands its result to the window's thread
template<typename Work, typename Then>
void aside(QObject *owner, Work work, Then then)
{
    auto watcher = new QFutureWatcher<decltype(work())>(owner);
    QObject::connect(watcher, &QFutureWatcherBase::finished, owner, [watcher, then] {
        then(watcher->result());
        watcher->deleteLater();
    });
    watcher->setFuture(QtConcurrent::run(work));
}

QString plain(Transaction::Error error, const QString &details)
{
    switch (error) {
    case Transaction::ErrorNoNetwork:
    case Transaction::ErrorPackageDownloadFailed:
    case Transaction::ErrorNoMoreMirrorsToTry:
        return i18nd("orelune", "There is no connection to the store. Check your internet.");
    case Transaction::ErrorNoSpaceOnDevice:
        return i18nd("orelune", "There is not enough free space on the disk.");
    case Transaction::ErrorCannotGetLock:
        return i18nd("orelune", "Another program is installing something. Try again when it is done.");
    case Transaction::ErrorNotAuthorized:
    case Transaction::ErrorTransactionCancelled:
        return u"cancelled"_s;
    default:
        return details.section(u'\n', 0, 0);
    }
}
}

Store::Store(QObject *parent)
    : QObject(parent)
{
    s_self = this;
    m_net.setTransferTimeout(20000);
    Daemon::setHints(QStringList{u"interactive=true"_s, u"locale="_s + QLocale().name() + u".UTF-8"_s}); // it may ask for the password
    connect(this, &Store::installedChanged, this, [this] { checkUpdates(); });
}

Store::~Store()
{
    s_self = nullptr;
}

void Store::load()
{
    aside(this, [thread = thread()] {
        auto apps = Catalogue::load();
        const auto fromFlathub = std::count_if(apps.begin(), apps.end(), [](const App *app) { return app->offers.first().flathub; });
        if (fromFlathub < 100) { // the first start: Flathub's list is not here yet
            Flathub::refreshList();
            qDeleteAll(apps);
            apps = Catalogue::load();
        }
        for (App *app : std::as_const(apps))
            app->moveToThread(thread);
        return apps;
    }, [this](const QList<App *> &apps) { adopt(apps); });
}

void Store::adopt(const QList<App *> &apps)
{
    m_apps = apps;
    for (App *app : apps) {
        app->setParent(this); // else the window's JavaScript would delete what it was given
        m_byId.insert(app->id.toLower(), app);
        for (const Offer &offer : std::as_const(app->offers)) {
            QString other = offer.data.id().toLower();
            if (other.endsWith(".desktop"_L1))
                other.chop(8);
            m_byId.tryEmplace(other, app);
            m_byId.tryEmplace(offer.flathub ? offer.ref.toLower() : offer.ref, app);
        }
    }
    m_ready = true;
    Q_EMIT loaded();
    fetchNumbers();
    checkUpdates();
    if (!m_waitingFor.isEmpty())
        show(std::exchange(m_waitingFor, QString()));
}

App *Store::app(const QString &id) const
{
    QString key = id.toLower();
    if (key.endsWith(".desktop"_L1))
        key.chop(8);
    return m_byId.value(key);
}

QVariantList Store::replacements() const
{
    QVariantList found;
    const auto all = Search::replacements();
    for (const QVariant &one : all) {
        QVariantList apps;
        const auto ids = one.toMap()[u"apps"_s].toStringList();
        for (const QString &id : ids) {
            if (App *known = app(id))
                apps << QVariant::fromValue(known);
        }
        if (!apps.isEmpty())
            found << QVariantMap{{u"name"_s, one.toMap()[u"name"_s]}, {u"apps"_s, apps}};
    }
    return found;
}

// --- Jobs, one after the other

void Store::install(App *app)
{
    if (app && app->job.isEmpty() && !app->installed)
        add({app, u"install"_s, app->offers[app->chosen]});
}

void Store::remove(App *app, bool withData)
{
    if (app && app->job.isEmpty() && app->installedOffer())
        add({app, u"remove"_s, *app->installedOffer(), {}, withData});
}

void Store::add(const Job &job)
{
    if (job.app) {
        job.app->error.clear();
        job.app->set(u"waiting"_s);
    }
    m_jobs << job;
    if (!m_busy)
        next();
}

void Store::cancel(App *app)
{
    for (qsizetype i = 0; i < m_jobs.size(); ++i) {
        if (m_jobs[i].app == app) {
            m_jobs.removeAt(i);
            app->set({});
            return;
        }
    }
    if (m_busy && m_job.app == app) {
        if (m_cancel)
            g_cancellable_cancel(m_cancel);
        if (m_work && m_work->allowCancel())
            m_work->cancel();
    }
}

void Store::next()
{
    if (m_jobs.isEmpty())
        return;
    m_busy = true;
    m_job = m_jobs.dequeue();
    const bool install = m_job.kind == "install"_L1, remove = m_job.kind == "remove"_L1;
    if (m_job.app)
        m_job.app->set(install ? u"installing"_s : u"removing"_s);

    if (m_job.kind == "update-flathub"_L1 || ((install || remove) && m_job.offer.flathub)) {
        flathub(install ? Flathub::Install : remove ? Flathub::Remove : Flathub::Update, m_job.app ? QStringList{m_job.offer.ref} : m_job.refs);
    } else if (m_job.kind == "update-ubuntu"_L1) {
        follow(Daemon::updatePackages(m_job.refs));
    } else {
        // The package's full id, with its version and source, then the work itself
        auto found = std::make_shared<QString>();
        Transaction *search = Daemon::resolve(m_job.offer.ref, remove ? Transaction::FilterInstalled : Transaction::FilterNotInstalled | Transaction::FilterNewest);
        connect(search, &Transaction::package, this, [found, name = m_job.offer.ref](Transaction::Info, const QString &id) {
            if (Daemon::packageName(id) == name && (found->isEmpty() || Daemon::packageArch(id) != "i386"_L1))
                *found = id;
        });
        connect(search, &Transaction::finished, this, [this, found, remove] {
            if (found->isEmpty())
                done(i18nd("orelune", "Ubuntu's archive doesn't have this app at the moment. Look for updates, then try again."));
            else
                // shortcut: leaves libraries that only this app needed, a few MB. Removing those too could take parts of the desktop with it
                follow(remove ? Daemon::removePackage(*found, true, false) : Daemon::installPackage(*found));
        });
    }
}

void Store::flathub(Flathub::Kind kind, const QStringList &refs)
{
    m_cancel = g_cancellable_new();
    aside(this, [this, kind, refs, cancel = m_cancel] {
        return Flathub::run(kind, refs, cancel, [this](double progress) { QMetaObject::invokeMethod(this, [this, progress] { step(progress); }); });
    }, [this](const QString &error) {
        g_clear_object(&m_cancel);
        if (error.isEmpty() && m_job.withData && !m_job.app->id.contains(u'/')) // what the app kept about its user
            QDir(QDir::homePath() + u"/.var/app/"_s + m_job.offer.ref.section(u'/', 1, 1)).removeRecursively();
        done(error);
    });
}

void Store::follow(Transaction *work)
{
    m_work = work;
    auto error = std::make_shared<QString>();
    connect(work, &Transaction::percentageChanged, this, [this, work] {
        if (work->percentage() <= 100) // 101: not known
            step(work->percentage() / 100.);
    });
    connect(work, &Transaction::errorCode, this, [error](Transaction::Error code, const QString &details) { *error = plain(code, details); });
    connect(work, &Transaction::finished, this, [this, error](Transaction::Exit exit) {
        m_work = nullptr;
        done(exit == Transaction::ExitSuccess ? QString() : error->isEmpty() ? u"cancelled"_s : *error);
    });
}

void Store::step(double progress)
{
    if (m_job.app) {
        m_job.app->set(m_job.app->job, std::max(m_job.app->progress, progress));
    } else if (m_updateSteps) {
        m_updateProgress = std::max(m_updateProgress, (m_updateStep + progress) / m_updateSteps);
        Q_EMIT updateProgressChanged();
    }
}

void Store::done(const QString &error)
{
    m_busy = false;
    const bool failed = !error.isEmpty() && error != "cancelled"_L1;
    if (m_job.app) {
        m_job.app->error = failed ? error : QString();
        m_job.app->set({});
        if (failed)
            Q_EMIT message(m_job.app->name + u": "_s + error);
    } else {
        ++m_updateStep;
        if (failed)
            m_updateError = error;
    }
    if (m_updating && std::none_of(m_jobs.begin(), m_jobs.end(), [](const Job &job) { return !job.app; })) {
        m_updating = false;
        m_updateProgress = 0;
        Q_EMIT updatesChanged();
        Q_EMIT updateProgressChanged();
    }
    reread();
    next();
}

void Store::reread()
{
    aside(this, [] { return std::pair{Flathub::installed(), Catalogue::packages()}; }, [this](const std::pair<QHash<QString, QString>, QHash<QString, QString>> &now) {
        for (App *app : std::as_const(m_apps)) {
            bool different = false;
            for (int i = 0; i < app->offers.size(); ++i) {
                Offer &offer = app->offers[i];
                QString version = (offer.flathub ? now.first : now.second).value(offer.ref);
                if (!version.isEmpty() && !offer.flathub && !offer.version.isEmpty() && version.contains(offer.version))
                    version = offer.version;
                if (version.isEmpty() != offer.installed.isEmpty()) {
                    offer.installed = version;
                    different = true;
                    if (!version.isEmpty())
                        app->chosen = i;
                }
            }
            if (different)
                app->refresh();
        }
        Q_EMIT installedChanged();
        Q_EMIT restorePointsChanged(); // Ubuntu's packages make one
    });
}

void Store::askRemoval(App *app)
{
    const Offer *offer = app ? app->installedOffer() : nullptr;
    if (!offer)
        return;
    if (offer->flathub) {
        Q_EMIT removalKnown(app, {});
        return;
    }
    auto id = std::make_shared<QString>();
    Transaction *search = Daemon::resolve(offer->ref, Transaction::FilterInstalled);
    connect(search, &Transaction::package, this, [id, name = offer->ref](Transaction::Info, const QString &found) {
        if (Daemon::packageName(found) == name)
            *id = found;
    });
    connect(search, &Transaction::finished, this, [this, id, app, name = offer->ref] {
        auto others = std::make_shared<QStringList>();
        Transaction *trial = Daemon::removePackage(*id, true, false, Transaction::TransactionFlagSimulate);
        connect(trial, &Transaction::package, this, [others, name](Transaction::Info info, const QString &found) {
            if ((info == Transaction::InfoRemoving || info == Transaction::InfoRemove) && Daemon::packageName(found) != name)
                *others << Daemon::packageName(found);
        });
        connect(trial, &Transaction::finished, this, [this, others, app] { Q_EMIT removalKnown(app, *others); });
    });
}

bool Store::open(App *app)
{
    const QString file = app ? app->launcher() : QString();
    return !file.isEmpty() && QProcess::startDetached(u"kioclient"_s, {u"exec"_s, file});
}

// --- Updates

void Store::checkUpdates(bool lookAgain)
{
    if (m_checking || m_updating)
        return;
    m_checking = true;
    m_updateError.clear();
    Q_EMIT updatesChanged();
    const auto ask = [this, lookAgain] {
        auto found = std::make_shared<QVariantList>();
        auto ids = std::make_shared<QStringList>();
        Transaction *search = Daemon::getUpdates();
        connect(search, &Transaction::package, this, [found, ids](Transaction::Info info, const QString &id) {
            if (info == Transaction::InfoBlocked)
                return;
            *ids << id;
            *found << QVariantMap{{u"name"_s, Daemon::packageName(id)}, {u"version"_s, Daemon::packageVersion(id)}};
        });
        connect(search, &Transaction::finished, this, [this, found, ids, lookAgain] {
            QStringList names;
            for (const QVariant &one : std::as_const(*found))
                names << one.toMap()[u"name"_s].toString();
            aside(this, [lookAgain, names] {
                if (lookAgain)
                    Flathub::refreshList();
                QProcess apt;
                if (!names.isEmpty()) {
                    apt.start(u"apt-cache"_s, QStringList{u"policy"_s, u"--"_s} + names, QIODevice::ReadOnly);
                    apt.waitForFinished(20000);
                }
                return std::pair(Flathub::updates(), securityFixes(apt.isOpen() ? apt.readAllStandardOutput() : QByteArray()));
            }, [this, found, ids](const std::pair<QStringList, QSet<QString>> &answer) {
                const auto &[refs, fixes] = answer;
                m_ubuntuUpdates = *ids;
                m_flathubUpdates = refs;
                m_updates.clear();
                m_parts.clear();
                for (const QVariant &one : std::as_const(*found)) {
                    if (App *known = m_byId.value(one.toMap()[u"name"_s].toString()); known && known->installedOffer() && !known->installedOffer()->flathub)
                        m_updates << QVariantMap{{u"app"_s, QVariant::fromValue(known)}, {u"version"_s, known->offers[known->chosen].version}};
                    else
                        m_parts << QVariantMap{{u"name"_s, one.toMap()[u"name"_s] == u"orelune-desktop"_s ? u"OreluneOS"_s : one.toMap()[u"name"_s]}, {u"version"_s, one.toMap()[u"version"_s]}, {u"security"_s, fixes.contains(one.toMap()[u"name"_s].toString())}};
                }
                for (const QString &ref : refs) {
                    if (App *known = m_byId.value(ref.toLower()))
                        m_updates << QVariantMap{{u"app"_s, QVariant::fromValue(known)}, {u"version"_s, known->offers[known->chosen].version}};
                    else
                        m_parts << QVariantMap{{u"name"_s, ref.section(u'/', 1, 1)}, {u"version"_s, ref.section(u'/', 3, 3)}, {u"security"_s, false}};
                }
                m_checking = false;
                Q_EMIT updatesChanged();
            });
        });
    };
    if (!lookAgain) {
        ask();
        return;
    }
    Transaction *refresh = Daemon::refreshCache(false);
    connect(refresh, &Transaction::errorCode, this, [this](Transaction::Error code, const QString &details) { m_updateError = plain(code, details); });
    connect(refresh, &Transaction::finished, this, ask);
}

void Store::updateAll()
{
    if (m_updating || !updateCount())
        return;
    m_updating = true;
    m_updateError.clear();
    m_updateProgress = 0;
    m_updateStep = 0;
    m_updateSteps = int(!m_ubuntuUpdates.isEmpty()) + int(!m_flathubUpdates.isEmpty());
    Q_EMIT updatesChanged();
    if (!m_ubuntuUpdates.isEmpty())
        add({nullptr, u"update-ubuntu"_s, {}, m_ubuntuUpdates});
    if (!m_flathubUpdates.isEmpty())
        add({nullptr, u"update-flathub"_s, {}, m_flathubUpdates});
}

bool Store::restartNeeded() const
{
    return QFile::exists(u"/run/reboot-required"_s);
}

void Store::restart()
{
    // KDE asks the open programs to save their work first
    QDBusConnection::sessionBus().send(QDBusMessage::createMethodCall(u"org.kde.Shutdown"_s, u"/Shutdown"_s, u"org.kde.Shutdown"_s, u"logoutAndReboot"_s));
}

// --- Restore points

bool Store::canGoBack() const
{
    return QStorageInfo::root().fileSystemType() == "btrfs" && QFile::exists(QString::fromLatin1(RESTORE));
}

QVariantList Store::restorePoints() const
{
    QVariantList found;
    QFile file(QString::fromLatin1(POINTS));
    if (!file.open(QIODevice::ReadOnly))
        return found;
    static const QRegularExpression line(u"^# ((\\d{4}-\\d{2}-\\d{2}_\\d{2}-\\d{2}-\\d{2})_(update|hand|back))$"_s, QRegularExpression::MultilineOption);
    auto all = line.globalMatch(QString::fromUtf8(file.readAll()));
    while (all.hasNext()) {
        const auto one = all.next();
        found.prepend(QVariantMap{{u"id"_s, one.captured(1)}, {u"time"_s, QDateTime::fromString(one.captured(2), u"yyyy-MM-dd_HH-mm-ss"_s)}, {u"kind"_s, one.captured(3)}});
    }
    return found;
}

void Store::restorePoint(const QStringList &arguments, const std::function<void()> &then)
{
    if (m_restoring)
        return;
    m_restoring = true;
    Q_EMIT restorePointsChanged();
    auto helper = new QProcess(this);
    connect(helper, &QProcess::finished, this, [this, helper, then](int code) {
        helper->deleteLater();
        m_restoring = false;
        Q_EMIT restorePointsChanged();
        if (code == 0)
            then();
        else if (code != 126) // 126: the password question was closed
            Q_EMIT message(QString::fromUtf8(helper->readAllStandardError()).trimmed().section(u'\n', -1));
    });
    connect(helper, &QProcess::errorOccurred, this, [this, helper](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart) {
            helper->deleteLater();
            m_restoring = false;
            Q_EMIT restorePointsChanged();
        }
    });
    helper->start(u"pkexec"_s, QStringList{QString::fromLatin1(RESTORE)} + arguments);
}

void Store::goBack(const QString &id)
{
    restorePoint({u"go-back"_s, id}, [this] { restart(); });
}

void Store::makeRestorePoint()
{
    restorePoint({u"create"_s, u"hand"_s}, [] {});
}

void Store::removeRestorePoint(const QString &id)
{
    restorePoint({u"remove"_s, id}, [] {});
}

// --- Asked for from outside

void Store::show(const QString &what)
{
    if (what.startsWith("page:"_L1)) {
        Q_EMIT showPage(what.mid(5), {});
        return;
    }
    if (what.endsWith(".deb"_L1)) {
        Q_EMIT showLocal(QUrl::fromUserInput(what, QDir::currentPath(), QUrl::AssumeLocalFile));
        return;
    }
    if (!m_ready) {
        m_waitingFor = what;
        return;
    }
    QString id = what;
    if (what.startsWith("appstream:"_L1)) {
        id = QUrl(what).host().isEmpty() ? what.mid(10) : what.mid(12);
        id.remove(u'/');
    } else if (what.endsWith(".flatpakref"_L1)) {
        id = what.section(u'/', -1).chopped(11); // flatpak+https://dl.flathub.org/repo/appstream/org.gimp.GIMP.flatpakref
        QFile file(QUrl::fromUserInput(what, QDir::currentPath(), QUrl::AssumeLocalFile).toLocalFile());
        if (file.open(QIODevice::ReadOnly)) {
            static const QRegularExpression name(u"^Name=(.+)$"_s, QRegularExpression::MultilineOption);
            id = name.match(QString::fromUtf8(file.readAll())).captured(1);
        }
    }
    if (App *known = app(id))
        Q_EMIT showApp(known);
    else
        Q_EMIT showPage(u"search"_s, id.section(u'.', -1));
}

QVariantMap Store::localPackage(const QUrl &file) const
{
    QProcess dpkg;
    dpkg.start(u"dpkg-deb"_s, {u"--showformat=${Package}\\n${Version}\\n${Maintainer}\\n${Installed-Size}\\n${Description}\\n"_s, u"--show"_s, file.toLocalFile()});
    dpkg.waitForFinished(10000);
    const QStringList lines = QString::fromUtf8(dpkg.readAllStandardOutput()).split(u'\n');
    if (dpkg.exitCode() != 0 || lines.size() < 5)
        return {};
    return {{u"name"_s, lines[0]}, {u"version"_s, lines[1]}, {u"maker"_s, lines[2]}, {u"size"_s, lines[3].toDouble() * 1024}, {u"summary"_s, lines[4]}};
}

void Store::installLocal(const QUrl &file)
{
    auto error = std::make_shared<QString>();
    Transaction *work = Daemon::installFile(file.toLocalFile(), Transaction::TransactionFlagNone);
    connect(work, &Transaction::errorCode, this, [error](Transaction::Error code, const QString &details) { *error = plain(code, details); });
    connect(work, &Transaction::finished, this, [this, error](Transaction::Exit exit) {
        Q_EMIT localDone(exit == Transaction::ExitSuccess ? QString() : error->isEmpty() ? u"cancelled"_s : *error);
        reread();
    });
}

// --- How popular and how liked apps are. Public lists: nothing about this computer is sent

void Store::fetch(const QString &name, const QUrl &url, const std::function<void(const QJsonDocument &)> &use)
{
    const QString folder = QStandardPaths::writableLocation(QStandardPaths::CacheLocation);
    const QString path = folder + u'/' + name;
    QFile old(path);
    const bool there = old.open(QIODevice::ReadOnly);
    if (there) {
        use(QJsonDocument::fromJson(old.readAll()));
        if (QFileInfo(old).lastModified().secsTo(QDateTime::currentDateTime()) < 24 * 3600)
            return;
    }
    QNetworkReply *reply = m_net.get(QNetworkRequest(url));
    connect(reply, &QNetworkReply::finished, this, [reply, folder, path, use] {
        reply->deleteLater();
        const QByteArray data = reply->readAll();
        const QJsonDocument list = QJsonDocument::fromJson(data);
        if (reply->error() != QNetworkReply::NoError || list.isNull())
            return;
        QDir().mkpath(folder);
        if (QFile file(path); file.open(QIODevice::WriteOnly))
            file.write(data);
        use(list);
    });
}

void Store::fetchNumbers()
{
    const QString api = u"https://flathub.org/api/v2/"_s, today = QDate::currentDate().toString(Qt::ISODate);
    const auto numbers = [this](const QJsonDocument &list) {
        const QJsonArray hits = list[u"hits"_s].toArray();
        for (const QJsonValue &hit : hits) {
            if (App *known = app(hit["app_id"_L1].toString())) {
                known->installs = hit["installs_last_month"_L1].toInt();
                known->added = QDateTime::fromSecsSinceEpoch(hit["added_at"_L1].toInteger());
                Q_EMIT known->numbersChanged();
            }
        }
        Q_EMIT numbersChanged();
    };
    for (int page = 1; page < 5; ++page) // the thousand that matter: the rest has few users anyway
        fetch(u"popular-%1.json"_s.arg(page), QUrl(api + u"collection/popular?page=%1&per_page=250"_s.arg(page)), numbers);
    fetch(u"new.json"_s, QUrl(api + u"collection/recently-added?page=1&per_page=60"_s), numbers);
    fetch(u"today-%1.json"_s.arg(QDate::currentDate().dayOfWeek()), QUrl(api + u"app-picks/app-of-the-day/"_s + today), [this](const QJsonDocument &pick) {
        m_today = pick[u"app_id"_s].toString();
        Q_EMIT picksChanged();
    });
    fetch(u"ratings.json"_s, QUrl(u"https://odrs.gnome.org/1.0/reviews/api/ratings"_s), [this](const QJsonDocument &list) {
        const QJsonObject all = list.object();
        QHash<App *, QList<int>> sums; // the same app under its older names as well
        for (auto one = all.begin(); one != all.end(); ++one) {
            App *known = app(one.key());
            if (!known)
                continue;
            QList<int> &stars = sums[known];
            stars.resize(6);
            for (int i = 1; i < 6; ++i)
                stars[i] += one.value()[u"star%1"_s.arg(i)].toInt();
        }
        for (auto one = sums.begin(); one != sums.end(); ++one) {
            int votes = 0, sum = 0;
            for (int i = 1; i < 6; ++i) {
                votes += one.value()[i];
                sum += one.value()[i] * i;
            }
            one.key()->votes = votes;
            one.key()->stars = votes ? double(sum) / votes : 0;
            Q_EMIT one.key()->numbersChanged();
        }
        Q_EMIT numbersChanged();
    });
}

// --- Results

Results::Results(QObject *parent)
    : QAbstractListModel(parent)
{
    m_soon.setSingleShot(true);
    m_soon.setInterval(60);
    connect(&m_soon, &QTimer::timeout, this, &Results::look);
    connect(this, &Results::asked, &m_soon, qOverload<>(&QTimer::start));
    if (Store *store = Store::self()) {
        connect(store, &Store::loaded, this, &Results::look);
        connect(store, &Store::numbersChanged, &m_soon, qOverload<>(&QTimer::start));
        connect(store, &Store::installedChanged, this, [this] {
            if (m_filter.contains(u"missing"_s) || m_filter.contains(u"here"_s))
                m_soon.start();
        });
    }
    m_soon.start();
}

QVariant Results::data(const QModelIndex &index, int) const
{
    return index.isValid() && index.row() < count() ? QVariant::fromValue(m_apps[index.row()]) : QVariant();
}

void Results::setText(const QString &text)
{
    if (text == m_text)
        return;
    m_text = text;
    m_literally.clear();
    Q_EMIT asked();
}

void Results::setFilter(const QVariantMap &filter)
{
    if (filter == m_filter)
        return;
    m_filter = filter;
    Q_EMIT asked();
}

void Results::setSort(const QString &sort)
{
    if (sort == m_sort)
        return;
    m_sort = sort;
    Q_EMIT asked();
}

void Results::setLimit(int limit)
{
    m_limit = limit;
    Q_EMIT asked();
}

void Results::take(const QString &filter)
{
    m_literally << filter;
    Q_EMIT asked();
}

void Results::look()
{
    const Store *store = Store::self();
    const Wish wish = Search::understand(m_text, m_literally);
    QVariantMap map = wish.filter;
    map.insert(m_filter); // what was chosen by hand wins
    const Filter filter = Filter::from(map);
    const bool here = m_filter[u"here"_s].toBool();

    struct Hit {
        App *app;
        int score;
    };
    QList<Hit> hits;
    for (App *app : store->apps()) {
        if ((here && !app->installed) || !filter.fits(*app))
            continue;
        if (const int score = Search::score(*app, wish.words))
            hits << Hit{app, score};
    }
    const QString sort = !m_sort.isEmpty() ? m_sort : wish.words.isEmpty() ? u"popular"_s : u"match"_s;
    const auto size = [](const App *app) { return app->ways.isEmpty() ? 0 : app->ways.first().size; };
    std::stable_sort(hits.begin(), hits.end(), [&](const Hit &a, const Hit &b) {
        if (sort == "match"_L1 && a.score != b.score)
            return a.score > b.score;
        if (sort == "new"_L1 && a.app->added != b.app->added)
            return a.app->added > b.app->added;
        if (sort == "updated"_L1 && a.app->updated != b.app->updated)
            return a.app->updated > b.app->updated;
        // Few votes say little: they are mixed with ten average ones
        if (sort == "rating"_L1)
            return (a.app->stars * a.app->votes + 35) / (a.app->votes + 10) > (b.app->stars * b.app->votes + 35) / (b.app->votes + 10);
        if (sort == "size"_L1 && size(a.app) != size(b.app))
            return size(a.app) && (!size(b.app) || size(a.app) < size(b.app));
        if (sort == "name"_L1 || a.app->installs == b.app->installs)
            return QString::localeAwareCompare(a.app->name, b.app->name) < 0;
        return a.app->installs > b.app->installs;
    });
    if (m_limit && hits.size() > m_limit)
        hits.resize(m_limit);

    QList<App *> apps;
    apps.reserve(hits.size());
    for (const Hit &hit : std::as_const(hits))
        apps << hit.app;
    if (apps != m_apps) {
        beginResetModel();
        m_apps = apps;
        endResetModel();
    }
    m_understood = wish.filter;
    m_instead.clear();
    m_replacements.clear();
    // Not when the program itself is here, as Zoom and Steam are
    if (!wish.instead.isEmpty() && std::none_of(m_apps.begin(), m_apps.begin() + std::min<qsizetype>(3, m_apps.size()), [&](const App *app) { return app->name.compare(wish.instead, Qt::CaseInsensitive) == 0; })) {
        for (const QString &id : wish.apps) {
            if (App *known = store->app(id))
                m_replacements << QVariant::fromValue(known);
        }
        if (!m_replacements.isEmpty())
            m_instead = wish.instead;
    }
    Q_EMIT found();
}
