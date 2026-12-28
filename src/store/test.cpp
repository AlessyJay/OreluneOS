// What a search has to understand. Runs with every build, without internet
#include "flathub.h"
#include "search.h"
#include "updates.h"
#include <QTest>

using namespace Qt::StringLiterals;

class SearchTest : public QObject
{
    Q_OBJECT
    static Entry make(const QString &name, const QString &summary, const QStringList &keywords = {}, int installs = 0)
    {
        Entry app;
        app.name = name;
        app.summary = summary;
        app.keywords = keywords;
        app.installs = installs;
        app.prepare();
        return app;
    }
    static int score(const Entry &app, const QString &text) { return Search::score(app, Search::understand(text).words); }

private Q_SLOTS:
    void meaning()
    {
        const Wish wish = Search::understand(u"Small racing games without internet"_s);
        QCOMPARE(wish.words, QStringList{u"racing"_s});
        QCOMPARE(wish.filter, (QVariantMap{{u"size"_s, 50.}, {u"category"_s, u"games"_s}, {u"offline"_s, true}}));
        // Taken off again, it is a word like any other
        QVERIFY(Search::understand(u"offline maps"_s, {u"offline"_s}).words.contains(u"offline"_s));
        QCOMPARE(Search::understand(u"the best free app"_s).words.size(), 4); // nothing but fillers: then they are the search
        QCOMPARE(Search::understand(u"เกมออฟไลน์"_s).filter.size(), 2);
        QCOMPARE(Search::understand(u"写真編集"_s).words, (QStringList{u"photo"_s, u"editor"_s}));
        QVERIFY(Search::understand(u"  "_s).words.isEmpty());
        QVERIFY(Search::understand(u"c++ (ide"_s).words.contains(u"c++"_s));
    }
    void instead()
    {
        QCOMPARE(Search::understand(u"photoshop"_s).instead, u"Adobe Photoshop"_s);
        QCOMPARE(Search::understand(u"Microsoft Word"_s).instead, u"Microsoft Word"_s);
        QCOMPARE(Search::understand(u"word"_s).instead, u"Microsoft Word"_s);
        QVERIFY(Search::understand(u"word games"_s).instead.isEmpty());
        QVERIFY(Search::understand(u"photo"_s).instead.isEmpty());
        QVERIFY(Search::replacements().size() > 20);
    }
    void order()
    {
        const Entry gimp = make(u"GNU Image Manipulation Program"_s, u"High-end image creation and manipulation"_s, {u"GIMP"_s, u"photo editing"_s}, 40000);
        const Entry viewer = make(u"Peek"_s, u"Look at pictures"_s, {}, 100);
        const Entry chess = make(u"Chess"_s, u"Play against the computer"_s);
        QVERIFY(score(gimp, u"photo editor"_s) > 0);
        QCOMPARE(score(viewer, u"photo editor"_s), 0);
        QVERIFY(score(gimp, u"gimp"_s) > 0);
        QVERIFY(score(chess, u"ches"_s) > 0);
        QVERIFY(score(chess, u"chses"_s) > 0); // two swapped letters
        QVERIFY(score(chess, u"chess"_s) > score(make(u"Knights"_s, u"A chess game"_s, {}, 5000), u"chess"_s));
        QCOMPARE(score(chess, u"spreadsheet"_s), 0);
        Entry firefox = make(u"Firefox"_s, u"Fast and private"_s, {}, 200000);
        firefox.categories = {u"WebBrowser"_s};
        QVERIFY(score(firefox, u"browsers"_s) > score(make(u"DB Browser"_s, u"Look into databases"_s, {}, 2000), u"browsers"_s));
    }
    void filters()
    {
        Entry app = make(u"A"_s, {});
        app.ways = {{true, false, true, 20000000}, {false, false, false, 400000000}};
        const auto fits = [&app](const QVariantMap &map) { return Filter::from(map).fits(app); };
        QVERIFY(fits({}));
        QVERIFY(fits({{u"private"_s, true}, {u"size"_s, 50}}));
        QVERIFY(!fits({{u"private"_s, true}, {u"source"_s, u"ubuntu"_s}})); // no single source is both
        QVERIFY(!fits({{u"offline"_s, true}}));
        QVERIFY(!fits({{u"age"_s, 12}})); // unknown is not suitable for children
        app.age = 7;
        QVERIFY(fits({{u"age"_s, 12}}));
        app.stars = 5, app.votes = 2;
        QVERIFY(!fits({{u"stars"_s, 4}})); // too few votes
        app.categories = {u"Game"_s, u"LogicGame"_s};
        QVERIFY(fits({{u"category"_s, u"games"_s}, {u"kind"_s, u"LogicGame"_s}}) && !fits({{u"category"_s, u"work"_s}}));
    }
    void access()
    {
        const auto found = Flathub::access("[Application]\nname=x\n[Context]\nshared=network;ipc;\nfilesystems=home:ro;xdg-download/x;!host;xdg-run/pipewire-0;\ndevices=dri;\n[Session Bus Policy]\norg.freedesktop.Flatpak=talk\n");
        QCOMPARE(found, (QStringList{u"system"_s, u"internet"_s, u"files"_s, u"folder:download"_s}));
        QCOMPARE(Flathub::access("[Application]\nname=x\n"), QStringList());
        QCOMPARE(Flathub::access("nonsense"), QStringList{u"system"_s});
    }
    void security()
    {
        QCOMPARE(securityFixes("curl:\n  Installed: 1\n  Version table:\n     2 500\n        500 http://x noble-updates/main\n        500 http://y noble-security/main\n *** 1 500\n        500 http://x noble/main\n"
                               "nano:\n  Installed: 1\n  Version table:\n     2 500\n        500 http://x noble-updates/main\n *** 1 500\n        500 http://y noble-security/main\n"), QSet<QString>{u"curl"_s});
        QVERIFY(securityFixes({}).isEmpty());
    }
};
QTEST_GUILESS_MAIN(SearchTest)
#include "test.moc"
