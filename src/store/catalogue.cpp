#include "catalogue.h"
#include "flathub.h"
#include <AppStreamQt/branding.h>
#include <AppStreamQt/bundle.h>
#include <AppStreamQt/contentrating.h>
#include <AppStreamQt/developer.h>
#include <AppStreamQt/icon.h>
#include <AppStreamQt/pool.h>
#include <AppStreamQt/release.h>
#include <QDebug>
#include <QFile>
#include <QLocale>
#include <QProcess>
#include <appstream.h>

using namespace Qt::StringLiterals;

namespace
{
struct Package {
    QString version;
    quint64 download = 0, size = 0;
    bool multiverse = false;
};

QHash<QString, Package> available(const QStringList &names)
{
    QHash<QString, Package> found;
    if (names.isEmpty())
        return found;
    QProcess apt;
    apt.start(u"apt-cache"_s, QStringList{u"show"_s, u"--no-all-versions"_s, u"--"_s} + names, QIODevice::ReadOnly);
    apt.waitForFinished(20000);
    Package one;
    QString name;
    const auto lines = apt.readAllStandardOutput().split('\n');
    for (const QByteArray &line : lines) {
        if (line.startsWith("Package: "))
            name = QString::fromUtf8(line.mid(9));
        else if (line.startsWith("Version: "))
            one.version = QString::fromUtf8(line.mid(9));
        else if (line.startsWith("Size: "))
            one.download = line.mid(6).toULongLong();
        else if (line.startsWith("Installed-Size: "))
            one.size = line.mid(16).toULongLong() * 1024;
        else if (line.startsWith("Section: multiverse/"))
            one.multiverse = true;
        else if (line.isEmpty() && !name.isEmpty()) {
            found.insert(name, one);
            one = {};
            name.clear();
        }
    }
    return found;
}

QString picture(const AppStream::Component &data, const QString &id)
{
    // Ours, for apps that have one in our theme: the same as in the dock
    for (const QString &name : {id, data.icon(QSize()).name(), id.section(u'.', -1)}) {
        if (!name.isEmpty() && QFile::exists(u"/usr/share/icons/orelune/apps/64/%1.svg"_s.arg(name)))
            return name;
    }
    const AppStream::Icon icon = data.icon(QSize(128, 128));
    if (!icon.isEmpty() && icon.url().isLocalFile())
        return icon.url().toString();
    return icon.kind() == AppStream::Icon::KindStock ? icon.name() : icon.url().toString();
}

// 4:26.04.1-0ubuntu2 is 26.04.1 to people
QString shown(QString version)
{
    if (const qsizetype epoch = version.indexOf(u':'); epoch >= 0)
        version.remove(0, epoch + 1);
    return version.section(u'-', 0, 0).section(u"+dfsg"_s, 0, 0).section(u"~"_s, 0, 0);
}
}

QHash<QString, QString> Catalogue::packages()
{
    QHash<QString, QString> found;
    QFile status(u"/var/lib/dpkg/status"_s);
    if (!status.open(QIODevice::ReadOnly))
        return found;
    QString name;
    bool there = false;
    const auto lines = status.readAll().split('\n');
    for (const QByteArray &line : lines) {
        if (line.startsWith("Package: "))
            name = QString::fromUtf8(line.mid(9));
        else if (line.startsWith("Status: "))
            there = line.endsWith(" installed");
        else if (line.startsWith("Version: ") && there)
            found.insert(name, QString::fromUtf8(line.mid(9)));
    }
    return found;
}

QList<App *> Catalogue::load()
{
    AppStream::Pool pool;
    pool.setFlags(AppStream::Pool::Flags(AppStream::Pool::FlagLoadOsCatalog) | AppStream::Pool::FlagLoadFlatpak);
    if (!pool.load())
        qWarning() << "App Store: a list of apps could not be read:" << pool.lastError();

    QList<AppStream::Component> all;
    QStringList names{u"firefox"_s};
    const auto listed = pool.components().toList();
    for (const AppStream::Component &data : listed) {
        if (data.kind() != AppStream::Component::KindDesktopApp || data.isIgnored() || data.name().isEmpty())
            continue;
        if (!data.packageNames().isEmpty())
            names << data.packageNames().first();
        else if (data.bundle(AppStream::Bundle::KindFlatpak).id().isEmpty())
            continue;
        all << data;
    }
    names.removeDuplicates();
    const auto debs = available(names);
    const auto here = packages();
    const auto offered = Flathub::offered();
    const auto installed = Flathub::installed();

    QList<App *> apps;
    QHash<QString, App *> byId, byName;
    const QString language = QLocale().name();
    // Flathub's first: their texts are newer, and Ubuntu's packages then join them
    std::stable_partition(all.begin(), all.end(), [](const AppStream::Component &data) { return data.packageNames().isEmpty(); });
    for (const AppStream::Component &data : std::as_const(all)) {
        Offer offer;
        bool multiverse = false;
        offer.data = data;
        offer.flathub = data.packageNames().isEmpty();
        offer.source = offer.flathub ? u"Flathub"_s : u"Ubuntu"_s;
        if (offer.flathub) {
            offer.ref = data.bundle(AppStream::Bundle::KindFlatpak).id();
            const auto details = offered.constFind(offer.ref);
            offer.installed = installed.value(offer.ref);
            if (details != offered.constEnd()) {
                if (details->dead && offer.installed.isEmpty())
                    continue;
                offer.download = details->download;
                offer.size = details->size;
                offer.access = details->access;
            } else if (!offered.isEmpty() && offer.installed.isEmpty()) {
                continue; // not for this kind of computer
            }
            const auto releases = data.releasesPlain().entries();
            offer.version = releases.isEmpty() ? QString() : releases.first().version();
        } else {
            offer.ref = data.packageNames().first();
            const auto package = debs.constFind(offer.ref);
            offer.installed = shown(here.value(offer.ref));
            if (package == debs.constEnd() && offer.installed.isEmpty())
                continue;
            if (package != debs.constEnd()) {
                offer.version = shown(package->version);
                offer.download = package->download;
                offer.size = package->size;
                multiverse = package->multiverse;
            }
        }

        QString id = data.id();
        if (id.endsWith(".desktop"_L1))
            id.chop(8);
        const QString key = id.toLower(), site = data.url(AppStream::Component::UrlKindHomepage).host().remove(u"www."_s);
        const QString nameKey = data.name().toLower() + u'\n' + site;
        App *app = byId.value(key);
        if (!app && !site.isEmpty())
            app = byName.value(nameKey);
        if (app && std::none_of(app->offers.begin(), app->offers.end(), [&](const Offer &other) { return other.flathub == offer.flathub; })) {
            // Ubuntu's team doesn't look after multiverse, and its Steam needs 32-bit parts and a licence question that we don't have
            if (!multiverse || !offer.installed.isEmpty())
                app->offers << offer;
            continue;
        }
        if (byId.contains(key))
            continue; // an older branch, or a second package of the same

        app = new App;
        app->id = id;
        app->name = data.name();
        app->summary = data.summary();
        app->developer = data.developer().name().isEmpty() ? data.projectGroup() : data.developer().name();
        app->icon = picture(data, id);
        app->colour = data.branding().color(AppStream::Branding::ColorKind::Primary, AppStream::Branding::ColorSchemeKind::Dark);
        app->categories = data.categories();
        if (const GPtrArray *words = as_component_get_keywords(data.cPtr())) { // missing in the Qt library
            for (guint i = 0; i < words->len; ++i)
                app->keywords << QString::fromUtf8(static_cast<const char *>(g_ptr_array_index(words, i)));
        }
        app->description = data.description();
        app->verified = data.customValue(u"flathub::verification::verified"_s) == "true"_L1;
        app->openSource = data.isFloss();
        app->myLanguage = language.startsWith("en"_L1) || data.language(language) > 0 || data.language(language.section(u'_', 0, 0)) > 0;
        const auto ratings = data.contentRatings();
        if (!ratings.isEmpty())
            app->age = int(ratings.first().minimumAge());
        const auto releases = data.releasesPlain().entries();
        for (const AppStream::Release &release : releases)
            app->updated = qMax(app->updated, release.timestamp());
        app->prepare();
        app->offers << offer;
        apps << app;
        byId.insert(key, app);
        if (!site.isEmpty())
            byName.insert(nameKey, app);
    }
    // Firefox comes from Mozilla itself, whose source has no list of apps
    if (App *firefox = byId.value(u"org.mozilla.firefox"_s); firefox && firefox->offers.size() == 1) {
        const QString installed = here.value(u"firefox"_s);
        if (const Package package = debs.value(u"firefox"_s); !installed.isEmpty() || !package.version.isEmpty())
            firefox->offers << Offer{false, u"Mozilla"_s, u"firefox"_s, shown(package.version), shown(installed), package.download, package.size, {}, firefox->offers.first().data};
    }
    for (App *app : std::as_const(apps)) {
        // From Ubuntu's team rather than from somebody that Flathub couldn't check
        if (app->offers.size() > 1 && !app->verified)
            app->chosen = 1;
        // What is installed counts, and is what "Open" and "Remove" mean
        for (int i = 0; i < app->offers.size(); ++i) {
            if (!app->offers[i].installed.isEmpty())
                app->chosen = i;
        }
        app->refresh();
    }
    return apps;
}
