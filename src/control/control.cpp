// The part of the Control Centre that reads and changes settings, and checks what protects this computer.
// Applying a look is left to KDE's own tools, so what is picked here is the same as what is picked in System Settings.
#include <KConfigGroup>
#include <KConfigWatcher>
#include <KPluginFactory>
#include <KSharedConfig>
#include <Plasma/Applet>
#include <Plasma/Containment>
#include <Plasma/Corona>
#include <QColor>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusReply>
#include <QDBusVariant>
#include <QDir>
#include <QFileInfo>
#include <QLocale>
#include <QProcess>
#include <QStandardPaths>
#include <QStorageInfo>
#include <QUrl>

using namespace Qt::StringLiterals;

class Control : public Plasma::Applet
{
    Q_OBJECT
    Q_PROPERTY(QString mode READ mode WRITE setMode NOTIFY changed) // light, dark or auto
    Q_PROPERTY(bool dark READ dark NOTIFY changed)
    Q_PROPERTY(QColor accent READ accent WRITE setAccent RESET resetAccent NOTIFY changed)
    Q_PROPERTY(bool accentFromWallpaper READ accentFromWallpaper WRITE setAccentFromWallpaper NOTIFY changed)
    Q_PROPERTY(QStringList wallpapers READ wallpapers CONSTANT)
    Q_PROPERTY(bool glass READ glass WRITE setGlass NOTIFY changed)
    Q_PROPERTY(bool nightLight READ nightLight WRITE setNightLight NOTIFY changed)
    Q_PROPERTY(QVariantList protections READ protections NOTIFY protectionsChanged)

public:
    Control(QObject *parent, const KPluginMetaData &data, const QVariantList &args)
        : Applet(parent, data, args)
        , m_globals(KSharedConfig::openConfig(u"kdeglobals"_s))
        , m_kwin(KSharedConfig::openConfig(u"kwinrc"_s))
        , m_watcher(KConfigWatcher::create(m_globals))
        , m_nightWatcher(KConfigWatcher::create(m_kwin))
    {
        connect(m_watcher.data(), &KConfigWatcher::configChanged, this, &Control::changed);
        connect(m_nightWatcher.data(), &KConfigWatcher::configChanged, this, &Control::changed);
        checkProtections();
    }

    QString mode() const
    {
        return kde().readEntry("AutomaticLookAndFeel", false) ? u"auto"_s : dark() ? u"dark"_s : u"light"_s;
    }
    void setMode(const QString &mode)
    {
        const bool automatic = mode == "auto"_L1;
        kde().writeEntry("AutomaticLookAndFeel", automatic, KConfig::Notify);
        m_globals->sync();
        if (!automatic)
            applyTheme(mode == "dark"_L1);
        Q_EMIT changed();
    }

    // By the colours in use, so that it also holds for themes other than ours
    bool dark() const
    {
        return m_globals->group(u"Colors:Window"_s).readEntry("BackgroundNormal", QColor(Qt::black)).lightness() < 128;
    }

    // Not valid while the colours are the theme's own
    QColor accent() const
    {
        return general().readEntry("AccentColor", QColor());
    }
    void setAccent(const QColor &colour)
    {
        setAccentFromWallpaper(false);
        // The tool colours everything but does not remember the choice, so the next theme change would lose it
        general().writeEntry("AccentColor", colour, KConfig::Notify);
        m_globals->sync();
        run(u"plasma-apply-colorscheme"_s, {u"--accent-color"_s, colour.name()});
    }
    void resetAccent()
    {
        setAccentFromWallpaper(false);
        general().deleteEntry("AccentColor", KConfig::Notify);
        m_globals->sync();
        applyTheme(dark());
    }

    bool accentFromWallpaper() const
    {
        return general().readEntry("accentColorFromWallpaper", false);
    }
    void setAccentFromWallpaper(bool on)
    {
        general().writeEntry("accentColorFromWallpaper", on, KConfig::Notify);
        m_globals->sync();
        Q_EMIT changed();
    }

    // Folders of the wallpapers that come in a day and a night version
    QStringList wallpapers() const
    {
        QStringList found;
        const auto roots = QStandardPaths::locateAll(QStandardPaths::GenericDataLocation, u"wallpapers"_s, QStandardPaths::LocateDirectory);
        for (const QString &root : roots) {
            const auto names = QDir(root).entryList(QDir::Dirs | QDir::NoDotAndDotDot);
            for (const QString &name : names) {
                const QString folder = root + u'/' + name;
                if (QDir(folder + u"/contents/images_dark"_s).exists() && QFile::exists(folder + u"/contents/screenshot.jpg"_s))
                    found << folder;
            }
        }
        return found;
    }

    Q_INVOKABLE QString currentWallpaper() const
    {
        const auto all = containment()->corona()->containments();
        for (const Plasma::Containment *one : all) {
            if (one->containmentType() == Plasma::Containment::Type::Desktop && one->screen() >= 0) {
                QString image = one->config().group(u"Wallpaper"_s).group(one->wallpaperPlugin()).group(u"General"_s).readEntry("Image", QString());
                if (image.startsWith("file:"_L1))
                    image = QUrl(image).toLocalFile();
                if (!image.isEmpty())
                    return QDir::cleanPath(image);
            }
        }
        // Nothing chosen yet: the theme's own
        return QStandardPaths::locate(QStandardPaths::GenericDataLocation, u"wallpapers/Orelune"_s, QStandardPaths::LocateDirectory);
    }
    Q_INVOKABLE void setWallpaper(const QString &path)
    {
        // The lock screen has a setting of its own
        const auto lock = KSharedConfig::openConfig(u"kscreenlockerrc"_s);
        lock->group(u"Greeter"_s).group(u"Wallpaper"_s).group(u"org.kde.image"_s).group(u"General"_s).writeEntry("Image", QUrl::fromLocalFile(path).toString());
        lock->sync();
        run(u"plasma-apply-wallpaperimage"_s, {path});
    }

    // Panels as panes of glass. Without it they are solid
    bool glass() const
    {
        return m_kwin->group(u"Plugins"_s).readEntry("orelune_glassEnabled", true);
    }
    void setGlass(bool on)
    {
        m_kwin->group(u"Plugins"_s).writeEntry("orelune_glassEnabled", on, KConfig::Notify);
        m_kwin->sync();
        auto load = QDBusMessage::createMethodCall(u"org.kde.KWin"_s, u"/Effects"_s, u"org.kde.kwin.Effects"_s, on ? u"loadEffect"_s : u"unloadEffect"_s);
        QDBusConnection::sessionBus().send(load << u"orelune_glass"_s);
        Q_EMIT changed();
    }

    bool nightLight() const
    {
        return m_kwin->group(u"NightColor"_s).readEntry("Active", false);
    }
    void setNightLight(bool on)
    {
        KConfigGroup night = m_kwin->group(u"NightColor"_s);
        night.writeEntry("Active", on, KConfig::Notify);
        // Warm at once and until switched off, unless hours were chosen in System Settings
        if (!night.hasKey("Mode"))
            night.writeEntry("Mode", "Constant", KConfig::Notify);
        m_kwin->sync();
        Q_EMIT changed();
    }

    // What protects this computer: { id, on, detail }. What can't be found out is left out, never guessed.
    QVariantList protections() const { return m_protections; }

    Q_INVOKABLE void openUpdates() { QProcess::startDetached(u"orelune-store"_s, {u"--updates"_s}); }

    Q_INVOKABLE void checkProtections()
    {
        QVariantList found;
        const auto add = [&found](const QString &id, bool on, const QString &detail = {}) {
            found << QVariantMap{{u"id"_s, id}, {u"on"_s, on}, {u"detail"_s, detail}};
        };

        // The system's own disk: unlocking a different one says nothing about this one
        const QString disk = QFileInfo(QString::fromLocal8Bit(QStorageInfo::root().device())).canonicalFilePath();
        if (disk.startsWith("/dev/"_L1))
            add(u"encryption"_s, read(u"/sys/class/block/%1/dm/uuid"_s.arg(disk.section(u'/', -1))).startsWith("CRYPT-"));

        // Wanted by its settings, and really started
        auto ask = QDBusMessage::createMethodCall(u"org.freedesktop.systemd1"_s, u"/org/freedesktop/systemd1/unit/ufw_2eservice"_s,
                                                  u"org.freedesktop.DBus.Properties"_s, u"Get"_s);
        ask << u"org.freedesktop.systemd1.Unit"_s << u"ActiveState"_s;
        const QDBusReply<QDBusVariant> state = QDBusConnection::systemBus().call(ask, QDBus::Block, 2000);
        add(u"firewall"_s, read(u"/etc/ufw/ufw.conf"_s).contains("\nENABLED=yes") && state.isValid() && state.value().variant() == "active"_L1);

        QProcess apt;
        apt.start(u"apt-config"_s, {u"shell"_s, u"LISTS"_s, u"APT::Periodic::Update-Package-Lists"_s, u"INSTALL"_s, u"APT::Periodic::Unattended-Upgrade"_s});
        if (apt.waitForFinished(3000)) {
            const QByteArray settings = apt.readAllStandardOutput();
            const auto set = [&settings](const char *name) { return settings.contains(name) && !settings.contains(QByteArray(name) + "'0'"); };
            const QDateTime last = QFileInfo(u"/var/lib/apt/periodic/update-success-stamp"_s).lastModified();
            add(u"updates"_s, set("LISTS=") && set("INSTALL="),
                QFile::exists(u"/run/reboot-required"_s) ? u"restart"_s : last.isValid() ? QLocale().toString(last, QLocale::ShortFormat) : QString());
        }

        // Four bytes of attributes, then the value. Computers without UEFI have no such file
        const QByteArray secure = read(u"/sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c"_s);
        if (secure.size() == 5)
            add(u"secureboot"_s, secure[4] == 1);

        const auto lock = KSharedConfig::openConfig(u"kscreenlockerrc"_s, KConfig::NoGlobals);
        lock->reparseConfiguration();
        const KConfigGroup daemon = lock->group(u"Daemon"_s);
        const int minutes = daemon.readEntry("Timeout", 5);
        add(u"screenlock"_s, daemon.readEntry("Autolock", true) && minutes > 0, QString::number(minutes));

        m_protections = found;
        Q_EMIT protectionsChanged();
    }

Q_SIGNALS:
    void changed();
    void protectionsChanged();

private:
    static QByteArray read(const QString &path)
    {
        QFile file(path);
        return file.open(QIODevice::ReadOnly) ? file.readAll() : QByteArray();
    }

    KConfigGroup kde() const { return m_globals->group(u"KDE"_s); }
    KConfigGroup general() const { return m_globals->group(u"General"_s); }

    void applyTheme(bool dark)
    {
        run(u"plasma-apply-lookandfeel"_s, {u"--apply"_s, dark ? u"org.orelune.dark"_s : u"org.orelune.light"_s});
    }

    void run(const QString &tool, const QStringList &arguments)
    {
        auto process = new QProcess(this);
        connect(process, &QProcess::errorOccurred, this, [tool] { qWarning() << "Control Centre: could not run" << tool; });
        connect(process, &QProcess::finished, this, [process] {
            process->deleteLater();
            // KDE's tools tell running programs about new colours just before saving them, so those read the old ones: tell them again
            auto palette = QDBusMessage::createSignal(u"/KGlobalSettings"_s, u"org.kde.KGlobalSettings"_s, u"notifyChange"_s);
            QDBusConnection::sessionBus().send(palette << 0 << 0);
        });
        process->start(tool, arguments);
    }

    KSharedConfig::Ptr m_globals;
    KSharedConfig::Ptr m_kwin;
    KConfigWatcher::Ptr m_watcher;
    KConfigWatcher::Ptr m_nightWatcher;
    QVariantList m_protections;
};

K_PLUGIN_CLASS_WITH_JSON(Control, "metadata.json")

#include "control.moc"
