#pragma once

#include <QAbstractListModel>
#include <QList>
#include <QPair>
#include <QPointer>

#include "../zone/ZonePlayer.h"

namespace RoomTunes
{

class MediaItem;

// The tracks of one Sonos playlist ("SQ:<n>") for the playlist editor:
// loads every track, and moves/removes them on the household through the
// given zone (AVTransport::ReorderTracksInSavedQueue). Same drag contract
// as QueueModel: moveTrack() while dragging, commitTrackMove() on drop.
// Edits are applied locally right away; if Sonos rejects one, the model
// reloads to show what's really there and noticePosted() says why.
class SonosPlaylistModel : public QAbstractListModel
{
    Q_OBJECT

    Q_PROPERTY(RoomTunes::ZonePlayer *zone READ zone WRITE setZone NOTIFY zoneChanged)
    Q_PROPERTY(QString playlistId READ playlistId WRITE setPlaylistId NOTIFY playlistIdChanged)
    Q_PROPERTY(bool loading READ loading NOTIFY loadingChanged)
    Q_PROPERTY(QString errorMessage READ errorMessage NOTIFY errorMessageChanged)
    Q_PROPERTY(int count READ count NOTIFY countChanged)

  public:
    enum Role
    {
        TitleRole = Qt::UserRole + 1,
        ArtistRole,
        ImageUrlRole,
        IdRole,
    };

    explicit SonosPlaylistModel(QObject *parent = nullptr);
    ~SonosPlaylistModel() override;

    ZonePlayer *zone() const
    {
        return m_zone;
    }
    void    setZone(ZonePlayer *zone);
    QString playlistId() const
    {
        return m_playlistId;
    }
    void setPlaylistId(const QString &playlistId);
    bool loading() const
    {
        return m_loading;
    }
    QString errorMessage() const
    {
        return m_errorMessage;
    }
    int count() const
    {
        return m_items.size();
    }

    int                    rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant               data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    Q_INVOKABLE void reload();
    Q_INVOKABLE void moveTrack(int fromIndex, int toIndex);
    Q_INVOKABLE void commitTrackMove(int fromIndex, int toIndex);
    Q_INVOKABLE void removeTrack(int index);

  signals:
    void zoneChanged();
    void playlistIdChanged();
    void loadingChanged();
    void errorMessageChanged();
    void countChanged();
    // A change was saved to the household -- pages showing this playlist
    // should reload.
    void edited();

  private:
    void clearItems();
    void loadPage(int startingIndex);
    void setLoading(bool loading);
    void setErrorMessage(const QString &message);
    void applyEdit(const QString &trackList, const QString &newPositionList);
    void sendNextEdit();

    QPointer<ZonePlayer> m_zone;
    QString              m_playlistId;
    QList<MediaItem *>   m_items; // owned
    int                  m_updateId   = 0;
    int                  m_generation = 0; // bumped on reload; stale replies are dropped
    bool                 m_loading    = false;
    bool                 m_editInFlight = false;
    QList<QPair<QString, QString>> m_pendingEdits; // (TrackList, NewPositionList)
    QString              m_errorMessage;
};

} // namespace RoomTunes
