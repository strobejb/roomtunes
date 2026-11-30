#pragma once

#include <QByteArray>
#include <QList>
#include <QString>
#include <QStringList>

namespace RoomTunes
{

// One room in a demo scenario. A room either leads its own group or joins
// another room's group via `group` (the coordinator's room name). Its
// queue comes from a Sonos playlist (`playlist`) or a Sonos favourite
// (`favourite`): a favourite that is a container (e.g. a Spotify playlist
// saved to My Sonos) becomes the queue, a stream favourite (a radio
// station) plays directly with `nowPlaying`/`nowPlayingArtist` as what's on air.
struct DemoRoom
{
    QString name;
    QString model;     // e.g. "Arc" -- some models offer a TV source
    QString group;     // coordinator room name, empty = own group
    QString state;     // "playing", "paused" or "stopped"
    QString playlist;  // Sonos playlist title
    QString favourite; // Sonos favourite title
    QString nowPlaying;       // stream favourites: song title on air
    QString nowPlayingArtist; // ... and its artist
    QString playMode; // NORMAL, SHUFFLE, REPEAT_ALL, ...
    int     volume    = 20;
    bool    muted     = false;
    bool    crossfade = false;
    int     track     = 1; // 1-based queue position
    int     position  = 0; // seconds into the track
    int     duration  = 0; // seconds, 0 = synthesized
};

// A demo-mode scenario, read from JSON (see resources/demo/demo.json for
// the format). Rooms are fake, but their queues and the music services
// come from the real household, so a scenario names real playlists,
// favourites and services.
struct DemoScenario
{
    QList<DemoRoom> rooms;
    QStringList     services;              // service titles to show, in order; empty = all
    QString         selected;              // room selected at startup
    // Browse home's Recently Played: the tracks of this Sonos playlist or
    // Sonos favourite (e.g. a Spotify playlist saved to My Sonos). Empty =
    // an empty list; demo mode never shows the real history.
    QString recentlyPlayedPlaylist;
    QString recentlyPlayedFavourite;
    bool            freezePosition = true; // elapsed time stays put for stable captures

    static DemoScenario fromJson(const QByteArray &json, QString *errorMessage = nullptr);
};

} // namespace RoomTunes
