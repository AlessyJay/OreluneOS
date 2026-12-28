// Finding apps: what a person typed, what they filtered by, and how well an app fits. Knows nothing of where apps come from.
#pragma once
#include <QDateTime>
#include <QStringList>
#include <QVariantMap>

struct Entry {
    QString name, summary, developer, description;
    QStringList nameWords, keywords, summaryWords, categories; // lower case
    bool verified = false, openSource = false, myLanguage = false, installed = false;
    int age = -1; // from this age on, -1 when its makers don't say
    double stars = 0;
    int votes = 0, installs = 0; // ratings, and downloads last month
    QDateTime updated, added;
    struct Way { // each source it can come from
        bool flathub = false, offline = false, isPrivate = false;
        quint64 size = 0;
    };
    QList<Way> ways;

    void prepare(); // after name, summary and keywords are set
};

struct Filter {
    QString category, kind, source; // category is one of ours, kind a freedesktop one within it, source flathub or ubuntu
    bool verified = false, open = false, offline = false, isPrivate = false, language = false, missing = false;
    int size = 0, age = 0, stars = 0, days = 0; // at most MB, at most years, at least stars, updated within; 0: any

    static Filter from(const QVariantMap &map);
    bool fits(const Entry &app) const;
};

struct Wish {
    QStringList words;  // what is left to search for
    QVariantMap filter; // what words like "offline" or "games" mean
    QString instead;    // the name of a program for another system, such as Photoshop
    QStringList apps;   // and the ids of what does its job here
};

namespace Search
{
Wish understand(const QString &typed, const QStringList &literally = {}); // literally: filters that were taken off again
int score(const Entry &app, const QStringList &words);                    // 0: doesn't fit
QStringList split(const QString &text);
QVariantList replacements(); // { name, apps } of every program known by that
}
