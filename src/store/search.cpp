#include "search.h"
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QRegularExpression>
#include <algorithm>
#include <cmath>

using namespace Qt::StringLiterals;

namespace
{
const QJsonObject &table(const QString &name)
{
    static const QJsonObject all = [] {
        QFile file(u":/words.json"_s);
        return file.open(QIODevice::ReadOnly) ? QJsonDocument::fromJson(file.readAll()).object() : QJsonObject();
    }();
    static QHash<QString, QJsonObject> parts;
    auto part = parts.find(name);
    if (part == parts.end())
        part = parts.insert(name, all[name].toObject());
    return *part;
}

QStringList strings(const QJsonValue &value)
{
    QStringList found;
    for (const QJsonValue &one : value.toArray())
        found << one.toString();
    return found;
}

// Takes a word or phrase out of the text. Thai and Japanese put no spaces between words, so there it may touch others
bool take(QString &text, const QString &phrase, const QString &replacement = u" "_s)
{
    const bool spaced = phrase[0].script() == QChar::Script_Latin;
    const QRegularExpression pattern(spaced ? u"(?<![\\w])%1(?![\\w])"_s.arg(QRegularExpression::escape(phrase)) : QRegularExpression::escape(phrase),
                                     QRegularExpression::UseUnicodePropertiesOption);
    if (!text.contains(pattern))
        return false;
    text.replace(pattern, replacement);
    return true;
}

// Same word but for a typing mistake: one letter wrong, missing, extra or swapped with its neighbour
bool nearly(QStringView a, QStringView b)
{
    if (a.size() < b.size())
        std::swap(a, b);
    if (a.size() < 4 || a.size() - b.size() > 1 || a[0] != b[0])
        return false;
    qsizetype i = 0;
    while (i < b.size() && a[i] == b[i])
        ++i;
    if (a.size() != b.size())
        return a.mid(i + 1) == b.mid(i);
    return a.mid(i + 1) == b.mid(i + 1) || (i + 1 < a.size() && a[i] == b[i + 1] && a[i + 1] == b[i] && a.mid(i + 2) == b.mid(i + 2));
}

int best(const QStringList &words, const QString &wanted, int whole, int start)
{
    int found = 0;
    for (const QString &word : words) {
        if (word == wanted)
            return whole;
        if (word.startsWith(wanted))
            found = start;
    }
    return found;
}

int scoreWord(const Entry &app, const QString &word)
{
    int found = std::max({best(app.nameWords, word, 90, 70), best(app.keywords, word, 50, 34), best(app.summaryWords, word, 36, 26)});
    if (found < 40 && word.size() > 2 && app.name.contains(word, Qt::CaseInsensitive))
        found = 40;
    if (found < 30 && app.developer.contains(word, Qt::CaseInsensitive))
        found = 30;
    if (found < 28 && std::any_of(app.nameWords.begin(), app.nameWords.end(), [&](const QString &name) { return nearly(name, word); }))
        found = 28;
    if (!found && word.size() > 2 && app.description.contains(word, Qt::CaseInsensitive))
        found = 6;
    return found;
}
}

void Entry::prepare()
{
    nameWords = Search::split(name);
    summaryWords = Search::split(summary);
    QStringList single;
    for (const QString &keyword : std::as_const(keywords))
        single << Search::split(keyword);
    keywords = single;
}

Filter Filter::from(const QVariantMap &map)
{
    Filter f;
    f.category = map[u"category"_s].toString();
    f.kind = map[u"kind"_s].toString();
    f.source = map[u"source"_s].toString();
    f.verified = map[u"verified"_s].toBool();
    f.open = map[u"open"_s].toBool();
    f.offline = map[u"offline"_s].toBool();
    f.isPrivate = map[u"private"_s].toBool();
    f.language = map[u"language"_s].toBool();
    f.missing = map[u"missing"_s].toBool();
    f.size = map[u"size"_s].toInt();
    f.age = map[u"age"_s].toInt();
    f.stars = map[u"stars"_s].toInt();
    f.days = map[u"days"_s].toInt();
    return f;
}

bool Filter::fits(const Entry &app) const
{
    // Our categories, in the words of the freedesktop.org menus
    static const QHash<QString, QStringList> groups{
        {u"games"_s, {u"Game"_s}},
        {u"create"_s, {u"Graphics"_s, u"AudioVideoEditing"_s}},
        {u"media"_s, {u"AudioVideo"_s, u"Audio"_s, u"Video"_s}},
        {u"internet"_s, {u"Network"_s}},
        {u"work"_s, {u"Office"_s, u"Finance"_s}},
        {u"learn"_s, {u"Education"_s, u"Science"_s}},
        {u"develop"_s, {u"Development"_s}},
        {u"tools"_s, {u"Utility"_s, u"System"_s, u"Settings"_s}},
    };
    if (!category.isEmpty()) {
        const QStringList wanted = groups.value(category);
        if (std::none_of(wanted.begin(), wanted.end(), [&](const QString &one) { return app.categories.contains(one); }))
            return false;
    }
    if ((!kind.isEmpty() && !app.categories.contains(kind)) || (verified && !app.verified) || (open && !app.openSource) || (language && !app.myLanguage)
        || (missing && app.installed) || (age && (app.age < 0 || app.age > age)) || (stars && (app.votes < 5 || app.stars < stars))
        || (days && (!app.updated.isValid() || app.updated.daysTo(QDateTime::currentDateTime()) > days)))
        return false;
    // One and the same source has to fulfil all of these
    return std::any_of(app.ways.begin(), app.ways.end(), [this](const Entry::Way &way) {
        return (source.isEmpty() || way.flathub == (source == "flathub"_L1)) && (!offline || way.offline) && (!isPrivate || way.isPrivate)
            && (!size || (way.size && way.size <= quint64(size) * 1000000));
    });
}

QStringList Search::split(const QString &text)
{
    static const QRegularExpression gaps(u"[^\\p{L}\\p{M}\\p{N}+#]+"_s);
    return text.toLower().split(gaps, Qt::SkipEmptyParts);
}

Wish Search::understand(const QString &typed, const QStringList &literally)
{
    Wish wish;
    QString text = typed.simplified().toLower();
    if (text.isEmpty())
        return wish;

    // The longest name wins: "microsoft word" before "word"
    qsizetype longest = 0;
    const QJsonObject &programs = table(u"instead"_s);
    for (auto one = programs.begin(); one != programs.end(); ++one) {
        const QStringList names = strings(one.value()["names"_L1]) << one.key().toLower();
        for (const QString &name : names) {
            QString rest = text;
            // "=word": everyday words count only when nothing else was typed
            if (name.size() > longest && (name[0] == u'=' ? text == name.mid(1) : take(rest, name) && split(rest).size() < 3)) {
                longest = name.size();
                wish.instead = one.key();
                wish.apps = strings(one.value()["apps"_L1]);
            }
        }
    }

    const QJsonArray meanings = QJsonArray(table(u"meanings"_s)["list"_L1].toArray());
    for (const QJsonValue &meaning : meanings) {
        const QVariantMap filter = meaning["filter"_L1].toObject().toVariantMap();
        if (std::any_of(filter.keyBegin(), filter.keyEnd(), [&](const QString &key) { return literally.contains(key) || wish.filter.contains(key); }))
            continue;
        const QStringList phrases = strings(meaning["words"_L1]);
        for (const QString &phrase : phrases) {
            if (take(text, phrase)) {
                wish.filter.insert(filter);
                break;
            }
        }
    }

    const QJsonObject &translated = table(u"translated"_s); // what people type in Thai or Japanese, in the words that apps describe themselves with
    QStringList known = translated.keys();
    std::sort(known.begin(), known.end(), [](const QString &a, const QString &b) { return a.size() > b.size(); }); // photo editing before photo
    for (const QString &word : std::as_const(known))
        take(text, word, u' ' + translated[word].toString() + u' ');

    const QStringList fillers = strings(table(u"meanings"_s)["fillers"_L1]);
    const QStringList all = split(text);
    for (const QString &word : all) {
        if (!fillers.contains(word))
            wish.words << word;
    }
    if (wish.words.isEmpty() && wish.filter.isEmpty())
        wish.words = all;
    return wish;
}

int Search::score(const Entry &app, const QStringList &words)
{
    if (words.isEmpty())
        return 1;
    const QJsonObject &synonyms = table(u"synonyms"_s);
    const QJsonObject &kinds = table(u"kinds"_s);
    int sum = 0;
    for (const QString &word : words) {
        int found = scoreWord(app, word);
        const QString kind = kinds[word.endsWith(u's') && !kinds.contains(word) ? word.chopped(1) : word].toString();
        if (!kind.isEmpty() && app.categories.contains(kind))
            found = std::max(found, 90); // Firefox is a browser, whether its name says so or not
        if (word.size() > 4 && word.endsWith(u's')) // editors, browsers
            found = std::max(found, scoreWord(app, word.chopped(1)) - 1);
        if (found < 50) {
            const QStringList others = strings(synonyms[word.size() > 4 && word.endsWith(u's') && !synonyms.contains(word) ? word.chopped(1) : word]);
            for (const QString &other : others)
                found = std::max(found, scoreWord(app, other) * 7 / 10);
        }
        if (!found)
            return 0;
        sum += found;
    }
    if (app.nameWords == words)
        sum += 60 * int(words.size());
    // Among those that fit equally well, what many people use
    return sum + int(std::log10(app.installs + 1) * 10 * words.size()) + (app.verified ? 3 : 0);
}

QVariantList Search::replacements()
{
    QVariantList found;
    const QJsonObject &programs = table(u"instead"_s);
    for (auto one = programs.begin(); one != programs.end(); ++one)
        found << QVariantMap{{u"name"_s, one.key()}, {u"apps"_s, strings(one.value()["apps"_L1])}};
    return found;
}
