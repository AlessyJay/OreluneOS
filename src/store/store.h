// What the window shows and does: all apps, one job after the other, updates and restore points
#pragma once
#include "app.h"
#include "flathub.h"
#include <PackageKit/Transaction>
#include <QAbstractListModel>
#include <QJsonObject>
#include <QNetworkAccessManager>
#include <QQueue>
#include <QTimer>

class Store : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool ready MEMBER m_ready NOTIFY loaded)
    Q_PROPERTY(QObject *today READ today NOTIFY picksChanged) // Flathub's app of the day
    Q_PROPERTY(QVariantList updates MEMBER m_updates NOTIFY updatesChanged) // apps: { app, version }
    Q_PROPERTY(QVariantList parts MEMBER m_parts NOTIFY updatesChanged)     // everything else: { name, version, security }
    Q_PROPERTY(int updateCount READ updateCount NOTIFY updatesChanged)
    Q_PROPERTY(bool checking MEMBER m_checking NOTIFY updatesChanged)
    Q_PROPERTY(bool updating MEMBER m_updating NOTIFY updatesChanged)
    Q_PROPERTY(double updateProgress MEMBER m_updateProgress NOTIFY updateProgressChanged)
    Q_PROPERTY(QString updateError MEMBER m_updateError NOTIFY updatesChanged)
    Q_PROPERTY(bool restartNeeded READ restartNeeded NOTIFY updatesChanged)
    Q_PROPERTY(bool canGoBack READ canGoBack CONSTANT)
    Q_PROPERTY(QVariantList restorePoints READ restorePoints NOTIFY restorePointsChanged) // { id, time, kind }, newest first
    Q_PROPERTY(bool restoring MEMBER m_restoring NOTIFY restorePointsChanged)

public:
    explicit Store(QObject *parent = nullptr);
    ~Store() override;
    static Store *self() { return s_self; }
    const QList<App *> &apps() const { return m_apps; }
    void load();
    void adopt(const QList<App *> &apps); // instead of load(), when they were read already

    Q_INVOKABLE App *app(const QString &id) const; // also by an older id, a package or a file name; null when unknown
    Q_INVOKABLE void install(App *app);
    Q_INVOKABLE void remove(App *app, bool withData = false);
    Q_INVOKABLE void askRemoval(App *app); // answers with removalKnown
    Q_INVOKABLE void cancel(App *app);
    Q_INVOKABLE bool open(App *app);
    Q_INVOKABLE void checkUpdates(bool lookAgain = false);
    Q_INVOKABLE void updateAll();
    Q_INVOKABLE void goBack(const QString &restorePoint);
    Q_INVOKABLE void makeRestorePoint();
    Q_INVOKABLE void removeRestorePoint(const QString &restorePoint);
    Q_INVOKABLE void restart();
    Q_INVOKABLE QVariantMap localPackage(const QUrl &file) const; // { name, version, summary, maker, size } of a downloaded .deb
    Q_INVOKABLE void installLocal(const QUrl &file);
    Q_INVOKABLE QVariantList replacements() const;
    // Opens what another program asked for: an address, a file or an app's id
    void show(const QString &what);

    int updateCount() const { return int(m_updates.size() + m_parts.size()); }
    bool restartNeeded() const;
    bool canGoBack() const;
    QVariantList restorePoints() const;
    QObject *today() const { return app(m_today); }

Q_SIGNALS:
    void loaded();
    void numbersChanged(); // ratings and downloads arrived
    void installedChanged();
    void picksChanged();
    void updatesChanged();
    void updateProgressChanged();
    void restorePointsChanged();
    void removalKnown(QObject *app, const QStringList &others); // what else would go
    void showApp(QObject *app);
    void showPage(const QString &page, const QString &text);
    void showLocal(const QUrl &file);
    void message(const QString &text);
    void localDone(const QString &error);

private:
    struct Job {
        App *app = nullptr; // none: updates of everything
        QString kind;       // install, remove, update-flathub, update-ubuntu
        Offer offer;
        QStringList refs;
        bool withData = false;
    };
    void add(const Job &job);
    void next();
    void done(const QString &error);
    void flathub(Flathub::Kind kind, const QStringList &refs);
    void follow(PackageKit::Transaction *work);
    void step(double progress);
    void reread(); // what is installed
    void fetchNumbers();
    void fetch(const QString &name, const QUrl &url, const std::function<void(const QJsonDocument &)> &use);
    void restorePoint(const QStringList &arguments, const std::function<void()> &then);

    static Store *s_self;
    QList<App *> m_apps;
    QHash<QString, App *> m_byId;
    QQueue<Job> m_jobs;
    Job m_job;
    bool m_busy = false, m_ready = false, m_checking = false, m_updating = false, m_restoring = false;
    GCancellable *m_cancel = nullptr;
    PackageKit::Transaction *m_work = nullptr;
    QVariantList m_updates, m_parts;
    QStringList m_flathubUpdates, m_ubuntuUpdates;
    double m_updateProgress = 0;
    int m_updateSteps = 0, m_updateStep = 0;
    QString m_updateError, m_today, m_waitingFor;
    QNetworkAccessManager m_net;
};

// The apps that fit a search and its filters, best first
class Results : public QAbstractListModel
{
    Q_OBJECT
    Q_PROPERTY(QString text MEMBER m_text WRITE setText NOTIFY asked)
    Q_PROPERTY(QVariantMap filter MEMBER m_filter WRITE setFilter NOTIFY asked)
    Q_PROPERTY(QString sort MEMBER m_sort WRITE setSort NOTIFY asked) // match, popular, new, updated, rating, name, size
    Q_PROPERTY(int limit MEMBER m_limit WRITE setLimit NOTIFY asked)
    Q_PROPERTY(QVariantMap understood MEMBER m_understood NOTIFY found) // filters that words of the text stand for
    Q_PROPERTY(QString instead MEMBER m_instead NOTIFY found)           // the text names a program that isn't there
    Q_PROPERTY(QVariantList replacements MEMBER m_replacements NOTIFY found)
    Q_PROPERTY(int count READ count NOTIFY found)

public:
    explicit Results(QObject *parent = nullptr);
    int rowCount(const QModelIndex &parent = {}) const override { return parent.isValid() ? 0 : count(); }
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override { return {{Qt::UserRole, "app"}}; }
    int count() const { return int(m_apps.size()); }
    const QList<App *> &apps() const { return m_apps; }
    Q_INVOKABLE void take(const QString &filter); // removes a filter that the text stood for: its word is searched for instead
    void look();

    void setText(const QString &text);
    void setFilter(const QVariantMap &filter);
    void setSort(const QString &sort);
    void setLimit(int limit);

Q_SIGNALS:
    void asked();
    void found();

private:
    QString m_text, m_sort, m_instead;
    QVariantMap m_filter, m_understood;
    QVariantList m_replacements;
    QStringList m_literally;
    QList<App *> m_apps;
    int m_limit = 0;
    QTimer m_soon;
};
