#include "app.h"
#include <AppStreamQt/image.h>
#include <AppStreamQt/launchable.h>
#include <AppStreamQt/release.h>
#include <AppStreamQt/screenshot.h>
#include <QFile>
#include <QStandardPaths>
#include <algorithm>

using namespace Qt::StringLiterals;

const Offer *App::installedOffer() const
{
    const auto one = std::find_if(offers.begin(), offers.end(), [](const Offer &offer) { return !offer.installed.isEmpty(); });
    return one == offers.end() ? nullptr : &*one;
}

QString App::installedVersion() const
{
    const Offer *offer = installedOffer();
    return offer ? offer->installed : QString();
}

QVariantList App::offerList() const
{
    QVariantList list;
    for (const Offer &offer : offers)
        list << QVariantMap{{u"flathub"_s, offer.flathub}, {u"source"_s, offer.source}, {u"version"_s, offer.version},          {u"installed"_s, offer.installed},
                            {u"access"_s, offer.access},   {u"download"_s, double(offer.download)}, {u"size"_s, double(offer.size)}};
    return list;
}

void App::choose(int index)
{
    if (index == chosen || index < 0 || index >= offers.size())
        return;
    chosen = index;
    Q_EMIT changed();
}

QString App::launcher() const
{
    const Offer *offer = installedOffer();
    if (!offer)
        return {};
    QStringList names = offer->data.launchable(AppStream::Launchable::KindDesktopId).entries();
    names << id + u".desktop"_s << offer->ref + u".desktop"_s;
    for (const QString &name : std::as_const(names)) {
        // Flathub's apps are linked into a folder that a session started before the first of them doesn't know
        const QString outside = u"/var/lib/flatpak/exports/share/applications/"_s + name;
        if (offer->flathub && QFile::exists(outside))
            return outside;
        if (const QString file = QStandardPaths::locate(QStandardPaths::ApplicationsLocation, name); !file.isEmpty())
            return file;
    }
    return {};
}

void App::set(const QString &newJob, double newProgress)
{
    progress = newProgress;
    Q_EMIT progressChanged();
    if (job != newJob) {
        job = newJob;
        Q_EMIT changed();
    }
}

void App::refresh()
{
    ways.clear();
    installed = false;
    for (const Offer &offer : std::as_const(offers)) {
        const auto reaches = [&offer](const QString &what) { return offer.access.contains(what); };
        // Nothing is known about what Ubuntu's packages do, so they don't pass as offline or private
        ways << Way{offer.flathub, offer.flathub && !reaches(u"internet"_s) && !reaches(u"system"_s), offer.flathub && !reaches(u"files"_s) && !reaches(u"system"_s),
                    offer.download ? offer.download : offer.size};
        installed = installed || !offer.installed.isEmpty();
    }
    Q_EMIT changed();
}

QVariantMap App::details() const
{
    if (offers.isEmpty())
        return {};
    const AppStream::Component &data = offers[chosen].data;
    QVariantMap map{{u"description"_s, data.description()}, {u"license"_s, data.projectLicense()}};

    QVariantList pictures;
    const auto shots = data.screenshotsAll();
    for (const AppStream::Screenshot &shot : shots) {
        if (shot.mediaKind() == AppStream::Screenshot::MediaKindVideo)
            continue;
        const auto small = shot.image(752, 423, 1), large = shot.image(1920, 1080, 1);
        if (small && large)
            pictures << QVariantMap{{u"small"_s, small->url()}, {u"large"_s, large->url()}, {u"caption"_s, shot.caption()},
                                    {u"ratio"_s, small->height() ? double(small->width()) / small->height() : 1.6}};
    }
    map[u"pictures"_s] = pictures;

    QVariantList news;
    const auto releases = data.releasesPlain().entries();
    for (const AppStream::Release &release : releases) {
        news << QVariantMap{{u"version"_s, release.version()}, {u"date"_s, release.timestamp()}, {u"text"_s, release.description()}};
        if (news.size() == 3)
            break;
    }
    map[u"news"_s] = news;

    QVariantMap links;
    using Url = AppStream::Component;
    for (const auto &[name, kind] : {std::pair{u"homepage"_s, Url::UrlKindHomepage}, {u"help"_s, Url::UrlKindHelp}, {u"problem"_s, Url::UrlKindBugtracker},
                                     {u"donate"_s, Url::UrlKindDonation}, {u"source"_s, Url::UrlKindVcsBrowser}}) {
        // Only pages: these addresses come from the app's makers
        if (const QUrl url = data.url(kind); url.scheme() == "https"_L1 || url.scheme() == "http"_L1)
            links[name] = url;
    }
    map[u"links"_s] = links;
    return map;
}
