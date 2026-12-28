// One app, whatever sources it can come from, and what is being done with it
#pragma once
#include "search.h"
#include <AppStreamQt/component.h>
#include <QObject>

struct Offer {
    bool flathub = false;
    QString source;    // Flathub, Ubuntu or Mozilla
    QString ref;       // app/org.gimp.GIMP/x86_64/stable, or the name of Ubuntu's package
    QString version;
    QString installed; // the installed version, empty when it isn't
    quint64 download = 0, size = 0;
    QStringList access; // what its sandbox lets it reach: system, files, folder:NAME, internet, devices, sound. Ubuntu's packages have no sandbox
    AppStream::Component data;
};

class App : public QObject, public Entry
{
    Q_OBJECT
    Q_PROPERTY(QString id MEMBER id CONSTANT)
    Q_PROPERTY(QString name MEMBER name CONSTANT)
    Q_PROPERTY(QString summary MEMBER summary CONSTANT)
    Q_PROPERTY(QString developer MEMBER developer CONSTANT)
    Q_PROPERTY(QString icon MEMBER icon CONSTANT)
    Q_PROPERTY(QString colour MEMBER colour CONSTANT) // the one its makers chose for banners, or empty
    Q_PROPERTY(QStringList categories MEMBER categories CONSTANT)
    Q_PROPERTY(bool verified MEMBER verified CONSTANT)
    Q_PROPERTY(bool openSource MEMBER openSource CONSTANT)
    Q_PROPERTY(int age MEMBER age CONSTANT)
    Q_PROPERTY(QDateTime updated MEMBER updated CONSTANT)
    Q_PROPERTY(double stars MEMBER stars NOTIFY numbersChanged)
    Q_PROPERTY(int votes MEMBER votes NOTIFY numbersChanged)
    Q_PROPERTY(int installs MEMBER installs NOTIFY numbersChanged)
    Q_PROPERTY(bool installed MEMBER installed NOTIFY changed)
    Q_PROPERTY(QString installedVersion READ installedVersion NOTIFY changed)
    Q_PROPERTY(QVariantList offers READ offerList NOTIFY changed)
    Q_PROPERTY(int chosen MEMBER chosen WRITE choose NOTIFY changed) // which offer "Get" takes
    Q_PROPERTY(bool openable READ openable NOTIFY changed)
    Q_PROPERTY(QString job MEMBER job NOTIFY changed) // waiting, installing, removing, updating or empty
    Q_PROPERTY(double progress MEMBER progress NOTIFY progressChanged)
    Q_PROPERTY(QString error MEMBER error NOTIFY changed)

public:
    QString id, icon, colour, job, error;
    QList<Offer> offers;
    int chosen = 0;
    double progress = 0;

    const Offer *installedOffer() const;
    QString installedVersion() const;
    QVariantList offerList() const;
    void choose(int index);
    bool openable() const { return !launcher().isEmpty(); }
    QString launcher() const; // the installed .desktop file
    void set(const QString &newJob, double newProgress = 0);
    void refresh(); // after the offers changed

    // What only its own page shows
    Q_INVOKABLE QVariantMap details() const;

Q_SIGNALS:
    void changed();
    void progressChanged();
    void numbersChanged();
};
