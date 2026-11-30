#include "DemoScenario.h"

#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>

namespace RoomTunes
{

DemoScenario DemoScenario::fromJson(const QByteArray &json, QString *errorMessage)
{
    DemoScenario scenario;

    QJsonParseError     parseError;
    const QJsonDocument doc = QJsonDocument::fromJson(json, &parseError);
    if (!doc.isObject())
    {
        if (errorMessage)
            *errorMessage = parseError.error != QJsonParseError::NoError
                                ? QStringLiteral("%1 at offset %2").arg(parseError.errorString()).arg(parseError.offset)
                                : QStringLiteral("top level is not an object");
        return scenario;
    }

    const QJsonObject root  = doc.object();
    scenario.freezePosition = root.value(QStringLiteral("freezePosition")).toBool(true);
    scenario.selected       = root.value(QStringLiteral("selected")).toString().trimmed();

    const QJsonObject recent         = root.value(QStringLiteral("recentlyPlayed")).toObject();
    scenario.recentlyPlayedPlaylist  = recent.value(QStringLiteral("playlist")).toString().trimmed();
    scenario.recentlyPlayedFavourite = recent.value(QStringLiteral("favourite")).toString().trimmed();

    for (const QJsonValue &service : root.value(QStringLiteral("services")).toArray())
    {
        const QString title = service.toString().trimmed();
        if (!title.isEmpty())
            scenario.services.append(title);
    }

    for (const QJsonValue &value : root.value(QStringLiteral("rooms")).toArray())
    {
        const QJsonObject object = value.toObject();

        DemoRoom room;
        room.name = object.value(QStringLiteral("name")).toString().trimmed();
        if (room.name.isEmpty())
            continue;

        room.model      = object.value(QStringLiteral("model")).toString();
        room.group      = object.value(QStringLiteral("group")).toString().trimmed();
        room.state      = object.value(QStringLiteral("state")).toString(QStringLiteral("stopped")).toLower();
        room.playlist   = object.value(QStringLiteral("playlist")).toString().trimmed();
        room.favourite  = object.value(QStringLiteral("favourite")).toString().trimmed();
        room.nowPlaying = object.value(QStringLiteral("nowPlaying")).toString();
        room.nowPlayingArtist = object.value(QStringLiteral("nowPlayingArtist")).toString();
        room.playMode   = object.value(QStringLiteral("playMode")).toString(QStringLiteral("NORMAL")).toUpper();
        room.volume     = qBound(0, object.value(QStringLiteral("volume")).toInt(room.volume), 100);
        room.muted      = object.value(QStringLiteral("muted")).toBool();
        room.crossfade  = object.value(QStringLiteral("crossfade")).toBool();
        room.track      = qMax(1, object.value(QStringLiteral("track")).toInt(1));
        room.position   = qMax(0, object.value(QStringLiteral("position")).toInt());
        room.duration   = qMax(0, object.value(QStringLiteral("duration")).toInt());
        scenario.rooms.append(room);
    }

    if (scenario.rooms.isEmpty() && errorMessage)
        *errorMessage = QStringLiteral("no rooms defined");

    return scenario;
}

} // namespace RoomTunes
