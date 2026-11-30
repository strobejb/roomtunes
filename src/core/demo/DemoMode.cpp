#include "DemoMode.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <memory>

#include "../Logging.h"
#include "../services/MusicService.h"
#include "../settings/Settings.h"
#include "../zone/Household.h"
#include "../zone/ZonePlayer.h"
#include "DemoNetwork.h"

#define QLOG_CATEGORY logDemo

namespace RoomTunes
{

namespace
{

constexpr auto kBundledScenario = ":/qt/qml/RoomTunes/resources/demo/demo.json";

DidlItem didlFromItem(const QVariantMap &item)
{
    auto text = [&item](const char *key) {
        return item.value(QLatin1String(key)).toString();
    };

    DidlItem didl;
    didl.id           = text("didlId").isEmpty() ? text("id") : text("didlId");
    didl.parentId     = text("parentId");
    didl.title        = text("title");
    didl.artist       = text("artist");
    didl.album        = text("album");
    didl.albumArtUri  = text("imageUrl");
    didl.res          = text("uri");
    didl.protocolInfo = text("protocolInfo");
    didl.upnpClass    = text("upnpClass");
    didl.desc         = text("desc");
    return didl;
}

QString titles(const QVariantList &items)
{
    QStringList list;
    for (const QVariant &item : items)
        list.append(item.toMap().value(QStringLiteral("title")).toString());
    return list.join(QStringLiteral(", "));
}

bool isContainer(const QVariantMap &item)
{
    return item.value(QStringLiteral("container")).toBool();
}

} // namespace

DemoMode::DemoMode(Household *household, DemoScenario scenario, QObject *parent)
    : QObject(parent), m_household(household), m_scenario(std::move(scenario))
{
    m_network = new DemoNetworkAccessManager(this);
    m_network->setProxyHostProvider([household]() {
        ZonePlayer *zone = household->browseCoordinator();
        return zone ? zone->deviceIp() : QString();
    });

    createRooms();

    connect(household, &Household::musicServicesReadyChanged, this, &DemoMode::loadSourcesWhenReady);
    connect(household, &Household::musicServicesChanged, this, &DemoMode::loadSourcesWhenReady);
    loadSourcesWhenReady();
}

QString DemoMode::udnForRoom(const QString &name) const
{
    DemoSpeaker *speaker = m_speakerByRoom.value(name.toLower());
    return speaker ? speaker->zone()->udn() : QString();
}

QString DemoMode::scenarioPath(const QString &requested)
{
    if (!requested.isEmpty())
        return QFileInfo(requested).absoluteFilePath();

    const QString path = QDir(configDirectoryPath()).filePath(QStringLiteral("demo.json"));
    if (!QFileInfo::exists(path))
    {
        QDir().mkpath(QFileInfo(path).absolutePath());
        if (QFile::copy(QLatin1String(kBundledScenario), path))
        {
            QFile::setPermissions(path, QFile::ReadOwner | QFile::WriteOwner | QFile::ReadGroup | QFile::ReadOther);
            QLOG() << "demo scenario created at" << path;
        }
    }
    return path;
}

bool DemoMode::loadScenario(const QString &path, DemoScenario *scenario, QString *errorMessage)
{
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly))
    {
        *errorMessage = file.errorString();
        return false;
    }

    errorMessage->clear();
    *scenario = DemoScenario::fromJson(file.readAll(), errorMessage);
    return errorMessage->isEmpty();
}

void DemoMode::createRooms()
{
    // TEST-NET-1 addresses: never routable, so nothing leaks to a real
    // device if a request did slip past the demo network.
    int index = 0;
    for (const DemoRoom &room : m_scenario.rooms)
    {
        ++index;
        const QString host = QStringLiteral("192.0.2.%1").arg(100 + index);
        const QString udn  = QStringLiteral("RINCON_DE30DE30DE%1%2").arg(index, 2, 10, QLatin1Char('0')).arg(1400);

        auto *zone = new ZonePlayer(m_network, host, udn, this);
        zone->setRoomName(room.name);
        zone->setModelName(room.model.isEmpty() ? QStringLiteral("Era 100") : room.model);
        zone->setHasValidTopology(true);
        zone->setReady(true);
        zone->setPositionTickEnabled(!m_scenario.freezePosition);

        DemoSpeaker *speaker = m_network->addSpeaker(host, zone);
        speaker->setVolume(room.volume, room.muted);
        speaker->setPlayMode(room.playMode, room.crossfade);
        speaker->setPositionFrozen(m_scenario.freezePosition);

        m_zones.append(zone);
        m_speakerByRoom.insert(room.name.toLower(), speaker);
    }

    // Groups, once every room exists.
    for (const DemoRoom &room : m_scenario.rooms)
    {
        if (room.group.isEmpty() || room.group.compare(room.name, Qt::CaseInsensitive) == 0)
            continue;

        DemoSpeaker *member      = m_speakerByRoom.value(room.name.toLower());
        DemoSpeaker *coordinator = m_speakerByRoom.value(room.group.toLower());
        if (!coordinator || !coordinator->zone()->isCoordinator())
        {
            QWARN() << room.name << ": group" << room.group << "is not a room leading its own group";
            continue;
        }
        member->zone()->setCoordinatorUdn(coordinator->zone()->udn());
    }

    m_household->setDemoZones(m_zones);

    for (ZonePlayer *zone : std::as_const(m_zones))
    {
        zone->refreshVolume();
        zone->refreshMute();
        zone->refreshTransportState();
    }

    QLOG() << "demo mode:" << m_zones.size() << "rooms";
}

void DemoMode::loadSourcesWhenReady()
{
    if (m_sourcesLoading || !m_household->musicServicesReady() || !m_household->libraryService())
        return;

    m_sourcesLoading = true;
    for (const DemoRoom &room : std::as_const(m_scenario.rooms))
    {
        DemoSpeaker *speaker = m_speakerByRoom.value(room.name.toLower());
        if (!speaker->zone()->isCoordinator())
            continue; // a group member plays whatever its coordinator does

        if (!room.playlist.isEmpty())
            loadPlaylist(speaker, room);
        else if (!room.favourite.isEmpty())
            loadFavourite(speaker, room);
    }
    loadRecentlyPlayed();
}

void DemoMode::loadRecentlyPlayed()
{
    const bool    fromPlaylist = !m_scenario.recentlyPlayedPlaylist.isEmpty();
    const QString title = fromPlaylist ? m_scenario.recentlyPlayedPlaylist : m_scenario.recentlyPlayedFavourite;
    if (title.isEmpty())
        return;

    MusicService *library = m_household->libraryService();
    browse(library, fromPlaylist ? QStringLiteral("SQ:") : QStringLiteral("FV:2"),
           [this, library, title, fromPlaylist](bool ok, const QVariantList &sources) {
               const QVariantMap source = ok ? findByTitle(sources, title) : QVariantMap();
               if (source.isEmpty())
               {
                   QWARN() << "recently played: no Sonos" << (fromPlaylist ? "playlist" : "favourite") << "named"
                           << title << "-- available:" << titles(sources);
                   return;
               }
               browse(library, source, [this, title](bool ok, const QVariantList &items) {
                   QVariantList tracks;
                   for (const QVariant &value : items)
                   {
                       const QVariantMap item = value.toMap();
                       if (ok && !isContainer(item) && !item.value(QStringLiteral("uri")).toString().isEmpty())
                           tracks.append(item);
                   }
                   if (tracks.isEmpty())
                   {
                       QWARN() << "recently played: no playable tracks in" << title;
                       return;
                   }
                   QLOG() << "recently played:" << tracks.size() << "tracks from" << title;
                   emit recentlyPlayedLoaded(tracks);
               });
           });
}

void DemoMode::loadPlaylist(DemoSpeaker *speaker, const DemoRoom &room)
{
    MusicService *library = m_household->libraryService();
    browse(library, QStringLiteral("SQ:"), [this, library, speaker, room](bool ok, const QVariantList &playlists) {
        const QVariantMap playlist = ok ? findByTitle(playlists, room.playlist) : QVariantMap();
        if (playlist.isEmpty())
        {
            QWARN() << room.name << ": no Sonos playlist named" << room.playlist
                    << "-- available:" << titles(playlists);
            return;
        }

        browse(library, playlist, [this, speaker, room](bool ok, const QVariantList &tracks) {
            if (!ok)
            {
                QWARN() << room.name << ": couldn't read playlist" << room.playlist;
                return;
            }
            applyTracks(speaker, room, tracks);
        });
    });
}

void DemoMode::loadFavourite(DemoSpeaker *speaker, const DemoRoom &room)
{
    MusicService *library = m_household->libraryService();
    browse(library, QStringLiteral("FV:2"), [this, library, speaker, room](bool ok, const QVariantList &favourites) {
        const QVariantMap favourite = ok ? findByTitle(favourites, room.favourite) : QVariantMap();
        if (favourite.isEmpty())
        {
            QWARN() << room.name << ": no Sonos favourite named" << room.favourite
                    << "-- available:" << titles(favourites);
            return;
        }

        if (isContainer(favourite))
        {
            // A playlist/album favourite: the library redirects the browse
            // to the owning service (e.g. Spotify), as when it's opened in
            // the UI.
            browse(library, favourite, [this, speaker, room](bool ok, const QVariantList &tracks) {
                if (!ok)
                {
                    QWARN() << room.name << ": couldn't read favourite" << room.favourite;
                    return;
                }
                applyTracks(speaker, room, tracks);
            });
            return;
        }

        // A stream (radio station). The demo speaker reports nowPlaying
        // the way Sonos reports a station's song metadata.
        QString onAir = room.nowPlaying;
        if (!room.nowPlayingArtist.isEmpty())
            onAir = QStringLiteral("TYPE=SNG|TITLE %1|ARTIST %2|ALBUM ").arg(room.nowPlaying, room.nowPlayingArtist);
        speaker->setStream(didlFromItem(favourite), onAir, room.state);
        QLOG() << room.name << ": playing" << room.favourite;
    });
}

void DemoMode::applyTracks(DemoSpeaker *speaker, const DemoRoom &room, const QVariantList &items)
{
    QList<DidlItem> tracks;
    for (const QVariant &value : items)
    {
        const QVariantMap item = value.toMap();
        if (!isContainer(item) && !item.value(QStringLiteral("uri")).toString().isEmpty())
            tracks.append(didlFromItem(item));
    }

    if (tracks.isEmpty())
    {
        QWARN() << room.name << ": no playable tracks in" << (room.playlist.isEmpty() ? room.favourite : room.playlist);
        return;
    }

    speaker->setQueue(tracks, room.track - 1, room.position, room.duration, room.state);
    QLOG() << room.name << ":" << tracks.size() << "tracks queued, at track" << qMin(room.track, int(tracks.size()));
}

void DemoMode::browse(MusicService *service, const QVariant &target, BrowseCallback callback)
{
    const QString token      = QStringLiteral("demo-%1").arg(m_nextToken++);
    auto          connection = std::make_shared<QMetaObject::Connection>();
    *connection              = connect(
        service, &MusicService::browseFinished, this,
        [token, connection, callback](const QString &requestToken, bool ok, const QString &, const QVariantList &items) {
            if (requestToken != token)
                return;
            disconnect(*connection);
            callback(ok, items);
        });

    if (target.typeId() == QMetaType::QVariantMap)
        service->browseItem(token, target.toMap());
    else
        service->browse(token, target.toString());
}

QVariantMap DemoMode::findByTitle(const QVariantList &items, const QString &title)
{
    // An exact match wins, so "Roomtunes" and "RoomTunes" can both exist and
    // be told apart; otherwise any case will do.
    for (const Qt::CaseSensitivity sensitivity : {Qt::CaseSensitive, Qt::CaseInsensitive})
    {
        for (const QVariant &value : items)
        {
            const QVariantMap item = value.toMap();
            if (item.value(QStringLiteral("title")).toString().compare(title, sensitivity) == 0)
                return item;
        }
    }
    return {};
}

} // namespace RoomTunes
