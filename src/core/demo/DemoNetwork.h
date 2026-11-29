#pragma once

#include <functional>

#include <QElapsedTimer>
#include <QHash>
#include <QList>
#include <QMap>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QString>

#include "../control/Didl.h"

namespace RoomTunes
{

class DemoNetworkAccessManager;
class ZonePlayer;

// The state of one fake Sonos speaker, answering the UPnP SOAP actions
// ZonePlayer/SonosZoneControl send it -- transport, queue, volume, group
// membership. State changes are also announced the way a real speaker
// does, as an AVTransport LastChange event fed to
// ZonePlayer::handleAVTransportEvent(), so the app picks them up through
// its ordinary code paths.
class DemoSpeaker
{
  public:
    struct Track
    {
        quint32  key = 0; // stable across queue edits (ids are positional)
        DidlItem didl;
        int      durationSeconds = 0;
    };

    struct Result
    {
        bool                           ok = true;
        int                            upnpErrorCode = 0;
        QList<QPair<QString, QString>> values;
    };

    DemoSpeaker(DemoNetworkAccessManager *network, const QString &host, ZonePlayer *zone);

    const QString &host() const
    {
        return m_host;
    }

    ZonePlayer *zone() const
    {
        return m_zone;
    }

    // Scenario setup (DemoMode). setQueue/setStream replace whatever was
    // playing and announce the change.
    void setVolume(int volume, bool muted);
    void setPlayMode(const QString &playMode, bool crossfade);
    void setPositionFrozen(bool frozen);
    void setQueue(const QList<DidlItem> &items, int trackIndex, int positionSeconds, int durationSeconds,
                  const QString &state);
    void setStream(const DidlItem &station, const QString &nowPlaying, const QString &state);
    void announce();

    Result handle(const QString &method, const QMap<QString, QString> &args);

    // True when this ContentDirectory::Browse should go to the real
    // household instead (anything but this speaker's own queue).
    static bool isProxiedBrowse(const QString &method, const QMap<QString, QString> &args);

  private:
    enum class Source
    {
        None,
        Queue,
        Stream
    };

    Result browseQueue(const QMap<QString, QString> &args) const;
    Result positionInfo() const;
    Result mediaInfo() const;
    void   setTransportUri(const QString &uri, const QString &metaData);
    Result addToQueue(const QMap<QString, QString> &args);
    void   removeFromQueue(int index);
    void   reorderQueue(int startingIndex, int count, int insertBefore);
    void   setCurrentIndex(int index);
    void   setState(const QString &state);
    void   leaveGroup();
    void   queueChanged();

    int        positionSeconds() const;
    int        currentDuration() const;
    const Track *currentTrack() const;
    QByteArray currentTrackDidl() const;
    QString    transportStateValue() const;
    QString    currentUri() const;

    Track makeTrack(const DidlItem &item, int durationSeconds = 0);

    DemoNetworkAccessManager *m_network;
    QString                   m_host;
    ZonePlayer               *m_zone;

    int     m_volume    = 20;
    bool    m_muted     = false;
    QString m_playMode  = QStringLiteral("NORMAL");
    bool    m_crossfade = false;

    Source       m_source = Source::None;
    QString      m_state  = QStringLiteral("STOPPED");
    QList<Track> m_queue;
    quint32      m_nextKey    = 1;
    quint32      m_currentKey = 0;
    int          m_updateId   = 1;
    DidlItem     m_station;
    QString      m_nowPlaying;

    bool          m_positionFrozen = true;
    int           m_positionBase   = 0;
    QElapsedTimer m_clock; // valid while playing (and not frozen)
};

// Answers every request addressed to a demo speaker's host; everything else
// (album art, music services, the real household) goes to the network as
// normal. Demo-zone browses of anything but their own queue (Sonos
// favourites, playlists, the library) are forwarded to a real zone, so
// browsing and favourite checks see the real household.
class DemoNetworkAccessManager : public QNetworkAccessManager
{
    Q_OBJECT

  public:
    explicit DemoNetworkAccessManager(QObject *parent = nullptr);
    ~DemoNetworkAccessManager() override;

    DemoSpeaker *addSpeaker(const QString &host, ZonePlayer *zone);
    DemoSpeaker *speakerForUdn(const QString &udn) const;

    const QList<DemoSpeaker *> &speakers() const
    {
        return m_speakers;
    }

    // Host of a real zone to forward library browses to; empty = none yet.
    void setProxyHostProvider(std::function<QString()> provider)
    {
        m_proxyHostProvider = std::move(provider);
    }

  protected:
    QNetworkReply *createRequest(Operation op, const QNetworkRequest &request, QIODevice *outgoingData) override;

  private:
    QList<DemoSpeaker *>          m_speakers; // owned
    QHash<QString, DemoSpeaker *> m_byHost;
    std::function<QString()>      m_proxyHostProvider;
};

} // namespace RoomTunes
