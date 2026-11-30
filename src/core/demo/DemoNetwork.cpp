#include "DemoNetwork.h"

#include <QBuffer>
#include <QTimer>
#include <QXmlStreamWriter>

#include "../Logging.h"
#include "../xml/XmlUtils.h"
#include "../zone/ZonePlayer.h"

#define QLOG_CATEGORY logDemo

namespace RoomTunes
{

namespace
{

constexpr auto kDidlNs = "urn:schemas-upnp-org:metadata-1-0/DIDL-Lite/";
constexpr auto kDcNs   = "http://purl.org/dc/elements/1.1/";
constexpr auto kUpnpNs = "urn:schemas-upnp-org:metadata-1-0/upnp/";
constexpr auto kRNs    = "urn:schemas-rinconnetworks-com:metadata-1-0/";

QString formatTime(int totalSeconds)
{
    totalSeconds = qMax(0, totalSeconds);
    return QStringLiteral("%1:%2:%3")
        .arg(totalSeconds / 3600)
        .arg((totalSeconds / 60) % 60, 2, 10, QLatin1Char('0'))
        .arg(totalSeconds % 60, 2, 10, QLatin1Char('0'));
}

int parseTime(const QString &text)
{
    int seconds = 0;
    for (const QString &part : text.split(QLatin1Char(':')))
        seconds = seconds * 60 + part.toInt();
    return seconds;
}

// Plausible, stable track length for items whose duration isn't known.
int synthesizedDuration(const DidlItem &item)
{
    return 150 + int(qHash(item.title + item.artist) % 150);
}

void writeDidlItem(QXmlStreamWriter &xml, const QString &id, const QString &parentId, const DidlItem &item,
                   int durationSeconds, const QString &streamContent = QString())
{
    xml.writeStartElement(QStringLiteral("item"));
    xml.writeAttribute(QStringLiteral("id"), id);
    xml.writeAttribute(QStringLiteral("parentID"), parentId);
    xml.writeAttribute(QStringLiteral("restricted"), QStringLiteral("true"));

    if (!item.res.isEmpty())
    {
        xml.writeStartElement(QStringLiteral("res"));
        if (!item.protocolInfo.isEmpty())
            xml.writeAttribute(QStringLiteral("protocolInfo"), item.protocolInfo);
        if (durationSeconds > 0)
            xml.writeAttribute(QStringLiteral("duration"), formatTime(durationSeconds));
        xml.writeCharacters(item.res);
        xml.writeEndElement();
    }
    if (!item.albumArtUri.isEmpty())
        xml.writeTextElement(QLatin1String(kUpnpNs), QStringLiteral("albumArtURI"), item.albumArtUri);
    xml.writeTextElement(QLatin1String(kDcNs), QStringLiteral("title"), item.title);
    xml.writeTextElement(QLatin1String(kUpnpNs), QStringLiteral("class"),
                         item.upnpClass.isEmpty() ? QStringLiteral("object.item.audioItem.musicTrack")
                                                  : item.upnpClass);
    if (!item.artist.isEmpty())
        xml.writeTextElement(QLatin1String(kDcNs), QStringLiteral("creator"), item.artist);
    if (!item.album.isEmpty())
        xml.writeTextElement(QLatin1String(kUpnpNs), QStringLiteral("album"), item.album);
    if (!streamContent.isEmpty())
        xml.writeTextElement(QLatin1String(kRNs), QStringLiteral("streamContent"), streamContent);
    if (!item.desc.isEmpty())
    {
        xml.writeStartElement(QStringLiteral("desc"));
        xml.writeAttribute(QStringLiteral("id"), QStringLiteral("cdudn"));
        xml.writeAttribute(QStringLiteral("nameSpace"), QLatin1String(kRNs));
        xml.writeCharacters(item.desc);
        xml.writeEndElement();
    }
    xml.writeEndElement(); // item
}

QByteArray didlDocument(const std::function<void(QXmlStreamWriter &)> &writeItems)
{
    QByteArray       out;
    QXmlStreamWriter xml(&out);
    xml.writeStartElement(QStringLiteral("DIDL-Lite"));
    xml.writeDefaultNamespace(QLatin1String(kDidlNs));
    xml.writeNamespace(QLatin1String(kDcNs), QStringLiteral("dc"));
    xml.writeNamespace(QLatin1String(kUpnpNs), QStringLiteral("upnp"));
    xml.writeNamespace(QLatin1String(kRNs), QStringLiteral("r"));
    writeItems(xml);
    xml.writeEndElement();
    return out;
}

QByteArray soapResponse(const QString &serviceType, const QString &method, const DemoSpeaker::Result &result)
{
    QByteArray       out;
    QXmlStreamWriter xml(&out);
    xml.writeStartDocument();
    xml.writeStartElement(QStringLiteral("s:Envelope"));
    xml.writeNamespace(QStringLiteral("http://schemas.xmlsoap.org/soap/envelope/"), QStringLiteral("s"));
    xml.writeAttribute(QStringLiteral("s:encodingStyle"), QStringLiteral("http://schemas.xmlsoap.org/soap/encoding/"));
    xml.writeStartElement(QStringLiteral("s:Body"));

    if (result.ok)
    {
        xml.writeStartElement(QStringLiteral("u:%1Response").arg(method));
        xml.writeNamespace(serviceType, QStringLiteral("u"));
        for (const auto &value : result.values)
            xml.writeTextElement(value.first, value.second);
        xml.writeEndElement();
    }
    else
    {
        xml.writeStartElement(QStringLiteral("s:Fault"));
        xml.writeTextElement(QStringLiteral("faultcode"), QStringLiteral("s:Client"));
        xml.writeTextElement(QStringLiteral("faultstring"), QStringLiteral("UPnPError"));
        xml.writeStartElement(QStringLiteral("detail"));
        xml.writeStartElement(QStringLiteral("UPnPError"));
        xml.writeDefaultNamespace(QStringLiteral("urn:schemas-upnp-org:control-1-0"));
        xml.writeTextElement(QStringLiteral("errorCode"), QString::number(result.upnpErrorCode));
        xml.writeEndElement();
        xml.writeEndElement();
        xml.writeEndElement();
    }

    xml.writeEndElement(); // Body
    xml.writeEndElement(); // Envelope
    return out;
}

DemoSpeaker::Result ok(QList<QPair<QString, QString>> values = {})
{
    DemoSpeaker::Result result;
    result.values = std::move(values);
    return result;
}

DemoSpeaker::Result fault(int code)
{
    DemoSpeaker::Result result;
    result.ok            = false;
    result.upnpErrorCode = code;
    return result;
}

// A canned reply, delivered on the next event-loop turn like a real one.
class DemoReply : public QNetworkReply
{
  public:
    DemoReply(QNetworkAccessManager::Operation op, const QNetworkRequest &request, QByteArray body, int httpStatus,
              QObject *parent)
        : QNetworkReply(parent), m_body(std::move(body))
    {
        setRequest(request);
        setUrl(request.url());
        setOperation(op);
        setAttribute(QNetworkRequest::HttpStatusCodeAttribute, httpStatus);
        setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("text/xml; charset=\"utf-8\""));
        setHeader(QNetworkRequest::ContentLengthHeader, m_body.size());
        if (httpStatus == 404)
            setError(ContentNotFoundError, QStringLiteral("Not found"));
        open(QIODevice::ReadOnly | QIODevice::Unbuffered);

        QTimer::singleShot(0, this, [this]() {
            if (!m_body.isEmpty())
                emit readyRead();
            setFinished(true);
            emit finished();
        });
    }

    void abort() override
    {
    }

    qint64 bytesAvailable() const override
    {
        return m_body.size() - m_offset + QNetworkReply::bytesAvailable();
    }

  protected:
    qint64 readData(char *data, qint64 maxSize) override
    {
        const qint64 count = std::min(maxSize, qint64(m_body.size()) - m_offset);
        if (count <= 0)
            return -1;
        memcpy(data, m_body.constData() + m_offset, size_t(count));
        m_offset += count;
        return count;
    }

  private:
    QByteArray m_body;
    qint64     m_offset = 0;
};

} // namespace

// --- DemoSpeaker ------------------------------------------------------------

DemoSpeaker::DemoSpeaker(DemoNetworkAccessManager *network, const QString &host, ZonePlayer *zone)
    : m_network(network), m_host(host), m_zone(zone)
{
}

void DemoSpeaker::setVolume(int volume, bool muted)
{
    m_volume = volume;
    m_muted  = muted;
}

void DemoSpeaker::setPlayMode(const QString &playMode, bool crossfade)
{
    m_playMode  = playMode;
    m_crossfade = crossfade;
}

void DemoSpeaker::setPositionFrozen(bool frozen)
{
    m_positionBase   = positionSeconds();
    m_positionFrozen = frozen;
    if (m_state == QStringLiteral("PLAYING"))
        m_clock.start();
}

void DemoSpeaker::setQueue(const QList<DidlItem> &items, int trackIndex, int positionSeconds, int durationSeconds,
                           const QString &state)
{
    m_queue.clear();
    for (int i = 0; i < items.size(); ++i)
        m_queue.append(makeTrack(items.at(i), i == trackIndex ? durationSeconds : 0));

    m_source = m_queue.isEmpty() ? Source::None : Source::Queue;
    setCurrentIndex(qBound(0, trackIndex, qMax(0, int(m_queue.size()) - 1)));
    m_positionBase = qMin(positionSeconds, currentDuration());
    setState(m_source == Source::None ? QStringLiteral("STOPPED") : state);
    queueChanged();
    announce();
}

void DemoSpeaker::setStream(const DidlItem &station, const QString &nowPlaying, const QString &state)
{
    m_station      = station;
    m_nowPlaying   = nowPlaying;
    m_source       = Source::Stream;
    m_positionBase = 0;
    setState(state);
    announce();
}

void DemoSpeaker::announce()
{
    // A GENA AVTransport NOTIFY: <e:propertyset> holding an escaped
    // LastChange <Event> document.
    QByteArray event;
    {
        QXmlStreamWriter xml(&event);
        xml.writeStartElement(QStringLiteral("Event"));
        xml.writeDefaultNamespace(QStringLiteral("urn:schemas-upnp-org:metadata-1-0/AVT/"));
        xml.writeStartElement(QStringLiteral("InstanceID"));
        xml.writeAttribute(QStringLiteral("val"), QStringLiteral("0"));
        auto value = [&xml](const QString &name, const QString &val) {
            xml.writeStartElement(name);
            xml.writeAttribute(QStringLiteral("val"), val);
            xml.writeEndElement();
        };
        value(QStringLiteral("TransportState"), transportStateValue());
        value(QStringLiteral("CurrentPlayMode"), m_playMode);
        value(QStringLiteral("CurrentCrossfadeMode"), m_crossfade ? QStringLiteral("1") : QStringLiteral("0"));
        value(QStringLiteral("CurrentTrackURI"), m_source == Source::Stream ? m_station.res
                                                 : currentTrack()          ? currentTrack()->didl.res
                                                                           : QString());
        value(QStringLiteral("CurrentTrackMetaData"), QString::fromUtf8(currentTrackDidl()));
        xml.writeEndElement();
        xml.writeEndElement();
    }

    QByteArray body;
    {
        QXmlStreamWriter xml(&body);
        xml.writeStartElement(QStringLiteral("e:propertyset"));
        xml.writeNamespace(QStringLiteral("urn:schemas-upnp-org:event-1-0"), QStringLiteral("e"));
        xml.writeStartElement(QStringLiteral("e:property"));
        xml.writeTextElement(QStringLiteral("LastChange"), QString::fromUtf8(event));
        xml.writeEndElement();
        xml.writeEndElement();
    }

    // After any in-flight reply for the action that caused this, as with a
    // real speaker's NOTIFY.
    ZonePlayer *zone = m_zone;
    QTimer::singleShot(20, zone, [zone, body]() {
        zone->handleAVTransportEvent(body);
    });
}

bool DemoSpeaker::isProxiedBrowse(const QString &method, const QMap<QString, QString> &args)
{
    return method == QStringLiteral("Browse") && !args.value(QStringLiteral("ObjectID")).startsWith(QStringLiteral("Q:"));
}

DemoSpeaker::Result DemoSpeaker::handle(const QString &method, const QMap<QString, QString> &args)
{
    // --- RenderingControl
    if (method == QStringLiteral("GetVolume"))
        return ok({{QStringLiteral("CurrentVolume"), QString::number(m_volume)}});
    if (method == QStringLiteral("SetVolume"))
    {
        m_volume = qBound(0, args.value(QStringLiteral("DesiredVolume")).toInt(), 100);
        return ok();
    }
    if (method == QStringLiteral("GetMute"))
        return ok({{QStringLiteral("CurrentMute"), m_muted ? QStringLiteral("1") : QStringLiteral("0")}});
    if (method == QStringLiteral("SetMute"))
    {
        m_muted = args.value(QStringLiteral("DesiredMute")) == QStringLiteral("1");
        return ok();
    }

    // --- AVTransport: state
    if (method == QStringLiteral("GetTransportInfo"))
        return ok({{QStringLiteral("CurrentTransportState"), transportStateValue()},
                   {QStringLiteral("CurrentTransportStatus"), QStringLiteral("OK")},
                   {QStringLiteral("CurrentSpeed"), QStringLiteral("1")}});
    if (method == QStringLiteral("GetTransportSettings"))
        return ok({{QStringLiteral("PlayMode"), m_playMode}, {QStringLiteral("RecQualityMode"), QStringLiteral("NOT_IMPLEMENTED")}});
    if (method == QStringLiteral("GetCrossfadeMode"))
        return ok({{QStringLiteral("CrossfadeMode"), m_crossfade ? QStringLiteral("1") : QStringLiteral("0")}});
    if (method == QStringLiteral("GetPositionInfo"))
        return positionInfo();
    if (method == QStringLiteral("GetMediaInfo"))
        return mediaInfo();

    // --- AVTransport: control
    if (method == QStringLiteral("Play"))
    {
        if (m_source == Source::None && !m_queue.isEmpty())
            m_source = Source::Queue;
        if (m_source == Source::None)
            return fault(701); // transition not available
        setState(QStringLiteral("PLAYING"));
        announce();
        return ok();
    }
    if (method == QStringLiteral("Pause") || method == QStringLiteral("Stop"))
    {
        setState(method == QStringLiteral("Pause") ? QStringLiteral("PAUSED_PLAYBACK") : QStringLiteral("STOPPED"));
        announce();
        return ok();
    }
    if (method == QStringLiteral("Next") || method == QStringLiteral("Previous"))
    {
        if (m_source != Source::Queue || m_queue.isEmpty())
            return fault(701);
        const int current = currentTrack() ? int(currentTrack() - m_queue.constData()) : 0;
        const int step    = method == QStringLiteral("Next") ? 1 : -1;
        setCurrentIndex((current + step + m_queue.size()) % m_queue.size());
        m_positionBase = 0;
        if (m_state == QStringLiteral("PLAYING"))
            m_clock.start();
        announce();
        return ok();
    }
    if (method == QStringLiteral("Seek"))
    {
        const QString unit   = args.value(QStringLiteral("Unit"));
        const QString target = args.value(QStringLiteral("Target"));
        if (unit == QStringLiteral("TRACK_NR"))
        {
            const int index = target.toInt() - 1;
            if (index < 0 || index >= m_queue.size())
                return fault(711); // illegal seek target
            setCurrentIndex(index);
            m_positionBase = 0;
        }
        else if (unit == QStringLiteral("REL_TIME"))
        {
            m_positionBase = qBound(0, parseTime(target), currentDuration());
        }
        if (m_state == QStringLiteral("PLAYING"))
            m_clock.start();
        announce();
        return ok();
    }
    if (method == QStringLiteral("SetPlayMode"))
    {
        m_playMode = args.value(QStringLiteral("NewPlayMode"));
        announce();
        return ok();
    }
    if (method == QStringLiteral("SetCrossfadeMode"))
    {
        m_crossfade = args.value(QStringLiteral("CrossfadeMode")) == QStringLiteral("1");
        announce();
        return ok();
    }
    if (method == QStringLiteral("SetAVTransportURI"))
    {
        setTransportUri(args.value(QStringLiteral("CurrentURI")), args.value(QStringLiteral("CurrentURIMetaData")));
        return ok();
    }
    if (method == QStringLiteral("BecomeCoordinatorOfStandaloneGroup"))
    {
        leaveGroup();
        return ok();
    }

    // --- Queue
    if (method == QStringLiteral("Browse"))
    {
        // Only reached for non-queue ids when no real zone is available to
        // forward to: answer with nothing rather than this room's queue.
        if (isProxiedBrowse(method, args))
            return ok({{QStringLiteral("Result"), QString::fromUtf8(didlDocument([](QXmlStreamWriter &) {}))},
                       {QStringLiteral("NumberReturned"), QStringLiteral("0")},
                       {QStringLiteral("TotalMatches"), QStringLiteral("0")},
                       {QStringLiteral("UpdateID"), QStringLiteral("1")}});
        return browseQueue(args);
    }
    if (method == QStringLiteral("AddURIToQueue"))
        return addToQueue(args);
    if (method == QStringLiteral("RemoveTrackFromQueue"))
    {
        const QString objectId = args.value(QStringLiteral("ObjectID"));
        const int     index    = objectId.section(QLatin1Char('/'), -1).toInt() - 1;
        if (index < 0 || index >= m_queue.size())
            return fault(701);
        removeFromQueue(index);
        return ok({{QStringLiteral("NewUpdateID"), QString::number(m_updateId)}});
    }
    if (method == QStringLiteral("RemoveAllTracksFromQueue"))
    {
        m_queue.clear();
        m_currentKey = 0;
        if (m_source == Source::Queue)
        {
            m_source = Source::None;
            setState(QStringLiteral("STOPPED"));
        }
        queueChanged();
        announce();
        return ok();
    }
    if (method == QStringLiteral("ReorderTracksInQueue"))
    {
        reorderQueue(args.value(QStringLiteral("StartingIndex")).toInt(),
                     args.value(QStringLiteral("NumberOfTracks")).toInt(),
                     args.value(QStringLiteral("InsertBefore")).toInt());
        return ok();
    }

    // Writes to the household's own lists (favourites, playlists) are
    // accepted but go nowhere -- demo mode leaves the real household alone.
    if (method == QStringLiteral("CreateObject"))
        return ok({{QStringLiteral("ObjectID"), QStringLiteral("FV:2/demo")},
                   {QStringLiteral("Result"), QString()},
                   {QStringLiteral("NewUpdateID"), QStringLiteral("1")}});
    if (method == QStringLiteral("DestroyObject") || method == QStringLiteral("SaveQueue") ||
        method == QStringLiteral("SaveAsSonosPlaylist") || method == QStringLiteral("AddURIToSavedQueue"))
        return ok();
    if (method == QStringLiteral("ReorderTracksInSavedQueue"))
        return ok({{QStringLiteral("NewUpdateID"), QString::number(args.value(QStringLiteral("UpdateID")).toInt() + 1)}});
    if (method == QStringLiteral("CreateSavedQueue"))
        return ok({{QStringLiteral("AssignedObjectID"), QStringLiteral("SQ:demo")},
                   {QStringLiteral("NewUpdateID"), QStringLiteral("1")}});

    QWARN() << m_zone->roomName() << "demo speaker: unhandled action" << method;
    return fault(401); // invalid action
}

DemoSpeaker::Result DemoSpeaker::browseQueue(const QMap<QString, QString> &args) const
{
    const int start     = qMax(0, args.value(QStringLiteral("StartingIndex")).toInt());
    const int requested = args.value(QStringLiteral("RequestedCount")).toInt();
    const int end = requested > 0 ? qMin(int(m_queue.size()), start + requested) : int(m_queue.size());

    const QByteArray result = didlDocument([this, start, end](QXmlStreamWriter &xml) {
        for (int i = start; i < end; ++i)
        {
            const Track &track = m_queue.at(i);
            writeDidlItem(xml, QStringLiteral("Q:0/%1").arg(i + 1), QStringLiteral("Q:0"), track.didl,
                          track.durationSeconds);
        }
    });

    return ok({{QStringLiteral("Result"), QString::fromUtf8(result)},
               {QStringLiteral("NumberReturned"), QString::number(qMax(0, end - start))},
               {QStringLiteral("TotalMatches"), QString::number(m_queue.size())},
               {QStringLiteral("UpdateID"), QString::number(m_updateId)}});
}

DemoSpeaker::Result DemoSpeaker::positionInfo() const
{
    const Track  *track    = m_source == Source::Queue ? currentTrack() : nullptr;
    const QString trackUri = m_source == Source::Stream ? m_station.res : (track ? track->didl.res : QString());
    const int     trackNumber = track ? int(track - m_queue.constData()) + 1 : (m_source == Source::Stream ? 1 : 0);

    return ok({{QStringLiteral("Track"), QString::number(trackNumber)},
               {QStringLiteral("TrackDuration"), formatTime(currentDuration())},
               {QStringLiteral("TrackMetaData"), QString::fromUtf8(currentTrackDidl())},
               {QStringLiteral("TrackURI"), trackUri},
               {QStringLiteral("RelTime"), formatTime(positionSeconds())},
               {QStringLiteral("AbsTime"), QStringLiteral("NOT_IMPLEMENTED")},
               {QStringLiteral("RelCount"), QStringLiteral("2147483647")},
               {QStringLiteral("AbsCount"), QStringLiteral("2147483647")}});
}

DemoSpeaker::Result DemoSpeaker::mediaInfo() const
{
    QString metaData;
    if (m_source == Source::Stream)
        metaData = QString::fromUtf8(didlDocument([this](QXmlStreamWriter &xml) {
            DidlItem station  = m_station;
            station.upnpClass = QStringLiteral("object.item.audioItem.audioBroadcast");
            writeDidlItem(xml, QStringLiteral("-1"), QStringLiteral("-1"), station, 0);
        }));

    return ok({{QStringLiteral("NrTracks"), QString::number(m_source == Source::Queue ? m_queue.size() : 1)},
               {QStringLiteral("MediaDuration"), QStringLiteral("NOT_IMPLEMENTED")},
               {QStringLiteral("CurrentURI"), currentUri()},
               {QStringLiteral("CurrentURIMetaData"), metaData},
               {QStringLiteral("NextURI"), QString()},
               {QStringLiteral("NextURIMetaData"), QString()},
               {QStringLiteral("PlayMedium"), QStringLiteral("NETWORK")},
               {QStringLiteral("RecordMedium"), QStringLiteral("NOT_IMPLEMENTED")},
               {QStringLiteral("WriteStatus"), QStringLiteral("NOT_IMPLEMENTED")}});
}

void DemoSpeaker::setTransportUri(const QString &uri, const QString &metaData)
{
    if (uri.startsWith(QStringLiteral("x-rincon:")))
    {
        // Joining another room's group (ZonePlayer::joinGroup). Any rooms
        // grouped with this one come along.
        const QString coordinatorUdn = uri.mid(int(qstrlen("x-rincon:")));
        if (!m_network->speakerForUdn(coordinatorUdn) || coordinatorUdn == m_zone->udn())
            return;

        const QString ownUdn = m_zone->udn();
        for (DemoSpeaker *speaker : m_network->speakers())
        {
            if (speaker != this && speaker->zone()->coordinatorUdn() == ownUdn)
                speaker->zone()->setCoordinatorUdn(coordinatorUdn);
        }
        setState(QStringLiteral("STOPPED"));
        m_zone->setCoordinatorUdn(coordinatorUdn);
        return;
    }

    if (uri.startsWith(QStringLiteral("x-rincon-queue:")))
    {
        m_source = Source::Queue;
        if (!currentTrack() && !m_queue.isEmpty())
            setCurrentIndex(0);
    }
    else
    {
        const QList<DidlItem> items = Didl::parseItems(metaData.toUtf8());
        m_station                   = items.isEmpty() ? DidlItem{} : items.first();
        m_station.res               = uri;
        m_nowPlaying.clear();
        m_source = Source::Stream;
    }

    m_positionBase = 0;
    setState(QStringLiteral("STOPPED"));
    announce();
}

DemoSpeaker::Result DemoSpeaker::addToQueue(const QMap<QString, QString> &args)
{
    const QString uri = args.value(QStringLiteral("EnqueuedURI"));
    if (uri.isEmpty())
        return fault(402); // invalid args

    const QList<DidlItem> items = Didl::parseItems(args.value(QStringLiteral("EnqueuedURIMetaData")).toUtf8());
    DidlItem              item  = items.isEmpty() ? DidlItem{} : items.first();
    item.res                    = uri;
    if (item.title.isEmpty())
        item.title = uri.section(QLatin1Char('/'), -1);

    // Containers (albums, playlists) are enqueued as a single row: a real
    // speaker would expand them, the demo doesn't fetch their tracks.
    const int  desired = args.value(QStringLiteral("DesiredFirstTrackNumberEnqueued")).toInt();
    const bool asNext  = args.value(QStringLiteral("EnqueueAsNext")) == QStringLiteral("1");
    const int  current = currentTrack() ? int(currentTrack() - m_queue.constData()) : -1;

    int index = int(m_queue.size());
    if (desired > 0)
        index = qMin(desired - 1, int(m_queue.size()));
    else if (asNext && current >= 0)
        index = current + 1;

    m_queue.insert(index, makeTrack(item));
    queueChanged();

    return ok({{QStringLiteral("FirstTrackNumberEnqueued"), QString::number(index + 1)},
               {QStringLiteral("NumTracksAdded"), QStringLiteral("1")},
               {QStringLiteral("NewQueueLength"), QString::number(m_queue.size())},
               {QStringLiteral("NewUpdateID"), QString::number(m_updateId)}});
}

void DemoSpeaker::removeFromQueue(int index)
{
    const bool wasCurrent = m_queue.at(index).key == m_currentKey;
    m_queue.removeAt(index);

    if (wasCurrent)
    {
        if (m_queue.isEmpty())
        {
            m_currentKey = 0;
            if (m_source == Source::Queue)
            {
                m_source = Source::None;
                setState(QStringLiteral("STOPPED"));
            }
        }
        else
        {
            setCurrentIndex(qMin(index, int(m_queue.size()) - 1));
            m_positionBase = 0;
        }
        announce();
    }
    queueChanged();
}

void DemoSpeaker::reorderQueue(int startingIndex, int count, int insertBefore)
{
    // One-based, with InsertBefore in the queue's original coordinates.
    const int from = startingIndex - 1;
    count          = qMax(1, count);
    if (from < 0 || from + count > m_queue.size() || insertBefore < 1)
        return;

    const QList<Track> moved = m_queue.mid(from, count);
    m_queue.remove(from, count);

    int to = insertBefore - 1;
    if (to > from)
        to -= count;
    to = qBound(0, to, int(m_queue.size()));

    for (int i = 0; i < moved.size(); ++i)
        m_queue.insert(to + i, moved.at(i));
    queueChanged();
}

void DemoSpeaker::setCurrentIndex(int index)
{
    m_currentKey = index >= 0 && index < m_queue.size() ? m_queue.at(index).key : 0;
}

void DemoSpeaker::setState(const QString &state)
{
    QString normalized = state.toUpper();
    if (normalized == QStringLiteral("PAUSED"))
        normalized = QStringLiteral("PAUSED_PLAYBACK");
    if (normalized != QStringLiteral("PLAYING") && normalized != QStringLiteral("PAUSED_PLAYBACK"))
        normalized = QStringLiteral("STOPPED");

    m_positionBase = positionSeconds();
    m_state        = normalized;
    if (m_state == QStringLiteral("PLAYING"))
        m_clock.start();
    else
        m_clock.invalidate();
}

void DemoSpeaker::leaveGroup()
{
    const QString ownUdn = m_zone->udn();
    if (m_zone->isCoordinator())
    {
        // The coordinator leaving: the next room takes over the group and
        // carries on with what it was playing.
        DemoSpeaker *successor = nullptr;
        for (DemoSpeaker *speaker : m_network->speakers())
        {
            if (speaker == this || speaker->zone()->coordinatorUdn() != ownUdn)
                continue;
            if (!successor)
            {
                successor = speaker;
                successor->m_source       = m_source;
                successor->m_queue        = m_queue;
                successor->m_currentKey   = m_currentKey;
                successor->m_station      = m_station;
                successor->m_nowPlaying   = m_nowPlaying;
                successor->m_playMode     = m_playMode;
                successor->m_positionBase = positionSeconds();
                successor->setState(m_state);
                successor->zone()->setCoordinatorUdn(successor->zone()->udn());
                successor->queueChanged();
                successor->announce();
            }
            else
            {
                speaker->zone()->setCoordinatorUdn(successor->zone()->udn());
            }
        }
        if (!successor)
            return;
    }

    m_zone->setCoordinatorUdn(ownUdn);
    setState(QStringLiteral("STOPPED"));
    announce();
}

void DemoSpeaker::queueChanged()
{
    ++m_updateId;
    // As a ContentDirectory ContainerUpdateIDs event would: QueueModel
    // refetches. Usually redundant with ZonePlayer's own queueChanged()
    // after a queue action, but needed for scenario setup.
    ZonePlayer *zone = m_zone;
    QTimer::singleShot(20, zone, [zone]() {
        zone->handleContentDirectoryEvent({});
    });
}

int DemoSpeaker::positionSeconds() const
{
    int seconds = m_positionBase;
    if (!m_positionFrozen && m_state == QStringLiteral("PLAYING") && m_clock.isValid())
        seconds += int(m_clock.elapsed() / 1000);
    const int duration = currentDuration();
    return duration > 0 ? qMin(seconds, duration) : seconds;
}

int DemoSpeaker::currentDuration() const
{
    if (m_source != Source::Queue)
        return 0;
    const Track *track = currentTrack();
    return track ? track->durationSeconds : 0;
}

const DemoSpeaker::Track *DemoSpeaker::currentTrack() const
{
    if (m_currentKey == 0)
        return nullptr;
    for (const Track &track : m_queue)
    {
        if (track.key == m_currentKey)
            return &track;
    }
    return nullptr;
}

QByteArray DemoSpeaker::currentTrackDidl() const
{
    if (m_source == Source::Stream)
    {
        return didlDocument([this](QXmlStreamWriter &xml) {
            DidlItem item;
            item.res          = m_station.res;
            item.protocolInfo = m_station.protocolInfo;
            item.title        = m_station.title;
            item.upnpClass    = QStringLiteral("object.item");
            writeDidlItem(xml, QStringLiteral("-1"), QStringLiteral("-1"), item, 0, m_nowPlaying);
        });
    }

    const Track *track = m_source == Source::Queue ? currentTrack() : nullptr;
    if (!track)
        return {};

    return didlDocument([track](QXmlStreamWriter &xml) {
        writeDidlItem(xml, track->didl.id.isEmpty() ? QStringLiteral("-1") : track->didl.id,
                      track->didl.parentId.isEmpty() ? QStringLiteral("-1") : track->didl.parentId, track->didl,
                      track->durationSeconds);
    });
}

QString DemoSpeaker::transportStateValue() const
{
    return m_source == Source::None ? QStringLiteral("STOPPED") : m_state;
}

QString DemoSpeaker::currentUri() const
{
    switch (m_source)
    {
    case Source::Queue:
        return m_zone->queueUri();
    case Source::Stream:
        return m_station.res;
    case Source::None:
    default:
        return QString();
    }
}

DemoSpeaker::Track DemoSpeaker::makeTrack(const DidlItem &item, int durationSeconds)
{
    Track track;
    track.key             = m_nextKey++;
    track.didl            = item;
    track.durationSeconds = durationSeconds > 0 ? durationSeconds : synthesizedDuration(item);
    return track;
}

// --- DemoNetworkAccessManager ------------------------------------------------

DemoNetworkAccessManager::DemoNetworkAccessManager(QObject *parent) : QNetworkAccessManager(parent)
{
}

DemoNetworkAccessManager::~DemoNetworkAccessManager()
{
    qDeleteAll(m_speakers);
}

DemoSpeaker *DemoNetworkAccessManager::addSpeaker(const QString &host, ZonePlayer *zone)
{
    auto *speaker = new DemoSpeaker(this, host, zone);
    m_speakers.append(speaker);
    m_byHost.insert(host, speaker);
    return speaker;
}

DemoSpeaker *DemoNetworkAccessManager::speakerForUdn(const QString &udn) const
{
    for (DemoSpeaker *speaker : m_speakers)
    {
        if (speaker->zone()->udn() == udn)
            return speaker;
    }
    return nullptr;
}

QNetworkReply *DemoNetworkAccessManager::createRequest(Operation op, const QNetworkRequest &request,
                                                       QIODevice *outgoingData)
{
    DemoSpeaker *speaker = m_byHost.value(request.url().host());
    if (!speaker)
        return QNetworkAccessManager::createRequest(op, request, outgoingData);

    const QByteArray body = outgoingData ? outgoingData->readAll() : QByteArray();

    // "urn:schemas-upnp-org:service:AVTransport:1#Play" (quoted)
    QString soapAction = QString::fromUtf8(request.rawHeader("SOAPACTION"));
    soapAction.remove(QLatin1Char('"'));
    const QString serviceType = soapAction.section(QLatin1Char('#'), 0, 0);
    const QString method      = soapAction.section(QLatin1Char('#'), 1);

    if (op != PostOperation || method.isEmpty())
        return new DemoReply(op, request, QByteArray(), 404, this);

    const XmlDoc                 doc     = XmlDoc::parse(body);
    const XmlNode                bodyEl  = doc.first("//Body");
    const QVector<XmlNode>       actions = bodyEl ? bodyEl.children() : QVector<XmlNode>();
    const QMap<QString, QString> args    = actions.isEmpty() ? QMap<QString, QString>() : actions.first().childTextMap();

    if (DemoSpeaker::isProxiedBrowse(method, args))
    {
        const QString proxyHost = m_proxyHostProvider ? m_proxyHostProvider() : QString();
        if (!proxyHost.isEmpty())
        {
            QUrl url = request.url();
            url.setHost(proxyHost);
            QNetworkRequest forwarded(request);
            forwarded.setUrl(url);

            auto *buffer = new QBuffer;
            buffer->setData(body);
            buffer->open(QIODevice::ReadOnly);
            QNetworkReply *reply = QNetworkAccessManager::createRequest(op, forwarded, buffer);
            buffer->setParent(reply);
            return reply;
        }
    }

    const DemoSpeaker::Result result = speaker->handle(method, args);
    return new DemoReply(op, request, soapResponse(serviceType, method, result), result.ok ? 200 : 500, this);
}

} // namespace RoomTunes
