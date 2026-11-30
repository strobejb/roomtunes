#pragma once

#include <functional>

#include <QHash>
#include <QList>
#include <QObject>
#include <QVariantList>

#include "DemoScenario.h"

namespace RoomTunes
{

class DemoNetworkAccessManager;
class DemoSpeaker;
class Household;
class MusicService;
class ZonePlayer;

// `roomtunes --demo [scenario.json]`: fake rooms in a stable, scripted
// state, for screen captures. Each room is an ordinary ZonePlayer whose
// UPnP traffic goes to an in-process DemoSpeaker instead of the network,
// so the QML and models run unchanged. Discovery of the real household
// continues in the background: its music services, favourites and
// playlists are what the demo browses, and the scenario's queues are
// loaded from its Sonos playlists/favourites once they're available.
//
// Nothing is written back to the real household: demo rooms accept queue,
// favourite and playlist edits but keep them to themselves.
class DemoMode : public QObject
{
    Q_OBJECT

  public:
    DemoMode(Household *household, DemoScenario scenario, QObject *parent = nullptr);

    const DemoScenario &scenario() const
    {
        return m_scenario;
    }

    // The demo room's udn, empty if there's no such room.
    QString udnForRoom(const QString &name) const;

    // The scenario to use: `requested` if given, else demo.json in the
    // config directory, seeded from the bundled example the first time.
    static QString scenarioPath(const QString &requested = QString());
    static bool    loadScenario(const QString &path, DemoScenario *scenario, QString *errorMessage);

  signals:
    // The scenario's recentlyPlayed tracks, once loaded.
    void recentlyPlayedLoaded(const QVariantList &tracks);

  private:
    using BrowseCallback = std::function<void(bool ok, const QVariantList &items)>;

    void createRooms();
    void loadSourcesWhenReady();
    void loadPlaylist(DemoSpeaker *speaker, const DemoRoom &room);
    void loadFavourite(DemoSpeaker *speaker, const DemoRoom &room);
    void loadRecentlyPlayed();
    void applyTracks(DemoSpeaker *speaker, const DemoRoom &room, const QVariantList &items);
    void browse(MusicService *service, const QVariant &target, BrowseCallback callback);

    static QVariantMap findByTitle(const QVariantList &items, const QString &title);

    Household                   *m_household;
    DemoScenario                 m_scenario;
    DemoNetworkAccessManager    *m_network = nullptr;
    QList<ZonePlayer *>          m_zones;
    QHash<QString, DemoSpeaker *> m_speakerByRoom;
    bool                         m_sourcesLoading = false;
    int                          m_nextToken      = 1;
};

} // namespace RoomTunes
