#pragma once

#include <QAbstractListModel>
#include <QList>
#include <QStringList>
#include <QVariantList>

namespace RoomTunes
{

class Household;
class BrowseHistoryStore;
class MusicService;

// One row per browsable music service on this household -- the Sonos
// Music Library plus every SMAPI service actually configured/logged-in --
// see Household::services(). TitleRole/ImageUrlRole are read straight off
// the MusicService object, kept as roles purely for QML delegate
// convenience; ServiceRole is the object itself, for anything that needs
// to call browse()/search() on it (see src/app/qml/BrowseStack.qml).
class MusicServiceListModel : public QAbstractListModel
{
    Q_OBJECT

  public:
    enum Role
    {
        ServiceRole = Qt::UserRole + 1,
        TitleRole,
        ImageUrlRole,
        ServiceKeyRole,
        ServiceIdRole,
        ItemRole,
    };

    explicit MusicServiceListModel(Household *household, BrowseHistoryStore *browseHistoryStore,
                                   QObject *parent = nullptr);

    int                    rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant               data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    Q_INVOKABLE QVariantList searchServiceItems() const;

    // Demo mode: show only these services (matched by title, ignoring
    // case), in this order. Empty = every service, ordered by use.
    void setServiceFilter(const QStringList &titles);

  private slots:
    void rebuild();

  private:
    MusicService         *serviceAt(int row) const;
    QList<MusicService *> orderedServices() const;
    qint64                browseHistoryScore(MusicService *service) const;
    QList<MusicService *> filteredServices(const QList<MusicService *> &services) const;

    Household            *m_household;
    BrowseHistoryStore   *m_browseHistoryStore;
    QList<MusicService *> m_services;
    QStringList           m_serviceFilter;
    mutable bool          m_filterMissesLogged = false;
};

} // namespace RoomTunes
