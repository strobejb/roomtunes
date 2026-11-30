#include "SonosPlaylistModel.h"

#include "../media/MediaItem.h"

namespace RoomTunes
{

namespace
{
constexpr int pageSize = 100;
}

SonosPlaylistModel::SonosPlaylistModel(QObject *parent) : QAbstractListModel(parent)
{
}

SonosPlaylistModel::~SonosPlaylistModel()
{
    qDeleteAll(m_items);
}

void SonosPlaylistModel::setZone(ZonePlayer *zone)
{
    if (m_zone == zone)
        return;
    m_zone = zone;
    emit zoneChanged();
    reload();
}

void SonosPlaylistModel::setPlaylistId(const QString &playlistId)
{
    if (m_playlistId == playlistId)
        return;
    m_playlistId = playlistId;
    emit playlistIdChanged();
    reload();
}

void SonosPlaylistModel::clearItems()
{
    beginResetModel();
    qDeleteAll(m_items);
    m_items.clear();
    endResetModel();
    emit countChanged();
}

void SonosPlaylistModel::reload()
{
    ++m_generation;
    m_pendingEdits.clear();
    m_editInFlight = false;
    clearItems();
    m_updateId = 0;
    setErrorMessage(QString());

    if (!m_zone || !m_playlistId.startsWith(QStringLiteral("SQ:")))
    {
        setLoading(false);
        return;
    }

    setLoading(true);
    loadPage(0);
}

void SonosPlaylistModel::loadPage(int startingIndex)
{
    ZonePlayer *zone       = m_zone;
    const int   generation = m_generation;
    zone->browseSonosPlaylist(
        m_playlistId,
        [this, zone, generation, startingIndex](bool ok, const QString &errorMessage, const QList<DidlItem> &items,
                                                int updateId) {
            if (generation != m_generation)
                return;
            if (!ok)
            {
                setErrorMessage(errorMessage.isEmpty() ? tr("Couldn't load the playlist") : errorMessage);
                setLoading(false);
                return;
            }

            if (!items.isEmpty())
            {
                beginInsertRows(QModelIndex(), m_items.size(), m_items.size() + items.size() - 1);
                for (const DidlItem &item : items)
                {
                    DidlItem resolved = item;
                    // Library art is relative to the zone -- see QueueModel.
                    if (!resolved.albumArtUri.isEmpty() && resolved.albumArtUri.startsWith(QLatin1Char('/')))
                        resolved.albumArtUri = zone->baseUrl().chopped(1) + resolved.albumArtUri;
                    m_items.append(MediaItem::fromDidl(resolved, this));
                }
                endInsertRows();
                emit countChanged();
            }
            m_updateId = updateId;

            if (items.size() == pageSize)
                loadPage(startingIndex + pageSize);
            else
                setLoading(false);
        },
        startingIndex, pageSize);
}

int SonosPlaylistModel::rowCount(const QModelIndex &parent) const
{
    return parent.isValid() ? 0 : m_items.size();
}

QVariant SonosPlaylistModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() < 0 || index.row() >= m_items.size())
        return {};

    const MediaItem *item = m_items.at(index.row());
    switch (role)
    {
    case TitleRole:
        return item->title();
    case ArtistRole:
        return item->artist();
    case ImageUrlRole:
        return item->imageUrl();
    case IdRole:
        return item->id();
    default:
        return {};
    }
}

QHash<int, QByteArray> SonosPlaylistModel::roleNames() const
{
    return {{TitleRole, "title"}, {ArtistRole, "artist"}, {ImageUrlRole, "imageUrl"}, {IdRole, "id"}};
}

void SonosPlaylistModel::moveTrack(int fromIndex, int toIndex)
{
    if (fromIndex == toIndex || fromIndex < 0 || fromIndex >= m_items.size() || toIndex < 0 ||
        toIndex >= m_items.size())
        return;

    beginMoveRows(QModelIndex(), fromIndex, fromIndex, QModelIndex(), toIndex > fromIndex ? toIndex + 1 : toIndex);
    m_items.move(fromIndex, toIndex);
    endMoveRows();
}

void SonosPlaylistModel::commitTrackMove(int fromIndex, int toIndex)
{
    if (fromIndex == toIndex || fromIndex < 0 || toIndex < 0)
        return;
    applyEdit(QString::number(fromIndex), QString::number(toIndex));
}

void SonosPlaylistModel::removeTrack(int index)
{
    if (index < 0 || index >= m_items.size())
        return;

    beginRemoveRows(QModelIndex(), index, index);
    delete m_items.takeAt(index);
    endRemoveRows();
    emit countChanged();

    // An empty new position removes the track.
    applyEdit(QString::number(index), QString());
}

void SonosPlaylistModel::applyEdit(const QString &trackList, const QString &newPositionList)
{
    // Each edit needs the UpdateID the previous one returned, so they go to
    // the speaker one at a time.
    m_pendingEdits.append({trackList, newPositionList});
    if (!m_editInFlight)
        sendNextEdit();
}

void SonosPlaylistModel::sendNextEdit()
{
    if (!m_zone || m_pendingEdits.isEmpty())
        return;

    const auto [trackList, newPositionList] = m_pendingEdits.takeFirst();
    m_editInFlight                          = true;

    const int   generation = m_generation;
    ZonePlayer *zone       = m_zone;
    zone->reorderSonosPlaylist(m_playlistId, m_updateId, trackList, newPositionList,
                               [this, zone, generation](bool ok, int newUpdateId, const QString &error) {
                                   if (generation != m_generation)
                                       return;
                                   m_editInFlight = false;
                                   if (ok)
                                   {
                                       m_updateId = newUpdateId;
                                       emit edited();
                                       sendNextEdit();
                                       return;
                                   }
                                   // Most likely the playlist changed elsewhere (stale
                                   // UpdateID): show the real contents again.
                                   emit zone->noticePosted(tr("Couldn't change the playlist (%1)").arg(error), true);
                                   reload();
                               });
}

void SonosPlaylistModel::setLoading(bool loading)
{
    if (m_loading == loading)
        return;
    m_loading = loading;
    emit loadingChanged();
}

void SonosPlaylistModel::setErrorMessage(const QString &message)
{
    if (m_errorMessage == message)
        return;
    m_errorMessage = message;
    emit errorMessageChanged();
}

} // namespace RoomTunes
