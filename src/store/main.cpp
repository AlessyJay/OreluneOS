#include "catalogue.h"
#include "store.h"
#include <KDBusService>
#include <KIconTheme>
#include <KLocalizedQmlContext>
#include <KLocalizedString>
#include <KNotification>
#include <KWindowSystem>
#include <PackageKit/Daemon>
#include <QApplication>
#include <QCommandLineParser>
#include <QIcon>
#include <QProcess>
#include <QQmlApplicationEngine>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QTextStream>

using namespace Qt::StringLiterals;

// orelune-store --list "photo editor": what a search finds, for tests
static int list(QCoreApplication &app, const QString &text)
{
    Store store;
    store.adopt(Catalogue::load());
    QTimer::singleShot(6000, &app, [&] { // popularity counts, and comes from the internet
        Results results;
        results.setText(text);
        results.look();
        QTextStream out(stdout);
        const auto replacements = results.property("replacements").toList();
        for (const QVariant &one : replacements)
            out << "instead\t" << one.value<App *>()->name << '\t' << one.value<App *>()->id << '\n';
        for (const App *one : results.apps().first(std::min<qsizetype>(12, results.count())))
            out << one->name << '\t' << one->id << '\t' << one->installs << '\t' << (one->offers.size() > 1 ? u"both"_s : one->offers.first().source) << '\n';
        out << results.count() << " of " << store.apps().size() << " apps\n";
        app.quit();
    });
    return app.exec();
}

// Once a day in the background: says so when there are updates
static int check(QApplication &app)
{
    Store store;
    PackageKit::Daemon::setHints(QStringList{u"interactive=false"_s, u"background=true"_s});
    QObject::connect(&store, &Store::updatesChanged, &app, [&] {
        if (store.property("checking").toBool())
            return;
        if (!store.updateCount()) {
            app.quit();
            return;
        }
        auto note = new KNotification(u"updates"_s, KNotification::CloseOnTimeout);
        note->setComponentName(u"orelune-store"_s);
        note->setIconName(u"org.orelune.store"_s);
        note->setTitle(i18nd("orelune", "Updates are ready"));
        note->setText(i18nd("orelune", "Install them when it suits you. You can always go back."));
        const auto show = [&app] {
            QProcess::startDetached(u"orelune-store"_s, {u"--updates"_s});
            app.quit();
        };
        QObject::connect(note->addDefaultAction(i18nd("orelune", "Show")), &KNotificationAction::activated, &app, show);
        QObject::connect(note, &KNotification::closed, &app, &QCoreApplication::quit);
        note->sendEvent();
    });
    store.checkUpdates(true);
    QTimer::singleShot(15 * 60 * 1000, &app, &QCoreApplication::quit);
    return app.exec();
}

int main(int argc, char **argv)
{
    if (argc == 3 && qstrcmp(argv[1], "--list") == 0) {
        QCoreApplication app(argc, argv);
        app.setApplicationName(u"orelune-store"_s);
        return list(app, QString::fromLocal8Bit(argv[2]));
    }
    KIconTheme::initTheme();
    QApplication app(argc, argv);
    app.setApplicationName(u"orelune-store"_s);
    app.setOrganizationDomain(u"orelune.org"_s);
    app.setApplicationDisplayName(i18nd("orelune", "App Store"));
    app.setDesktopFileName(u"org.orelune.store"_s);
    app.setWindowIcon(QIcon::fromTheme(u"org.orelune.store"_s));

    QCommandLineParser options;
    options.addOption({u"updates"_s, u"Show the updates"_s});
    options.addOption({u"installed"_s, u"Show the installed apps"_s});
    options.addOption({u"restore"_s, u"Show the restore points"_s});
    options.addOption({u"search"_s, u"Search for an app"_s, u"text"_s});
    options.addOption({u"check"_s, u"Look for updates in the background"_s});
    options.addPositionalArgument(u"app"_s, u"An app's id, an appstream: address, or a .deb or .flatpakref file"_s);
    options.addHelpOption();
    options.process(app);
    if (options.isSet(u"check"_s))
        return check(app);

    // One window: a second start only tells the first what to show
    KDBusService service(KDBusService::Unique);
    if (qEnvironmentVariableIsEmpty("QT_QUICK_CONTROLS_STYLE"))
        QQuickStyle::setStyle(u"org.kde.desktop"_s);
    Store store;
    qmlRegisterSingletonInstance("Orelune.Backend", 1, 0, "Store", &store);
    qmlRegisterType<Results>("Orelune.Backend", 1, 0, "Results");
    qmlRegisterUncreatableType<App>("Orelune.Backend", 1, 0, "App", {});

    QQmlApplicationEngine engine;
    KLocalization::setupLocalizedContext(&engine);
    engine.loadFromModule("Orelune.Store", "Main");
    if (engine.rootObjects().isEmpty())
        return 1;
    auto window = qobject_cast<QQuickWindow *>(engine.rootObjects().first());

    const auto obey = [&](const QStringList &arguments) {
        QCommandLineParser &wanted = options;
        if (!wanted.parse(arguments))
            return;
        if (wanted.isSet(u"updates"_s) || wanted.isSet(u"restore"_s))
            store.show(u"page:updates"_s);
        else if (wanted.isSet(u"installed"_s))
            store.show(u"page:installed"_s);
        else if (wanted.isSet(u"search"_s))
            Q_EMIT store.showPage(u"search"_s, wanted.value(u"search"_s));
        else if (!wanted.positionalArguments().isEmpty())
            store.show(wanted.positionalArguments().first());
    };
    QObject::connect(&service, &KDBusService::activateRequested, &app, [&](const QStringList &arguments) {
        KWindowSystem::updateStartupId(window);
        window->show();
        window->raise();
        KWindowSystem::activateWindow(window);
        obey(arguments);
    });
    obey(app.arguments());
    store.load();
    return app.exec();
}
