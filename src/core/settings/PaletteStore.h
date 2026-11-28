#pragma once

#include <QFileSystemWatcher>
#include <QObject>
#include <QString>
#include <QStringList>
#include <QTimer>
#include <QUrl>
#include <QVariantList>
#include <QVariantMap>

namespace RoomTunes
{

// User-defined color palettes, one *.palette file each, in
// ~/.config/catch22/roomtunes/palettes/ -- the same per-app layout and
// file format as Neatpad's palettes:
//
//     # comment
//     [palette]
//     name=Catch22
//
//     [dark]            ; and/or [light]
//     window=#241F29
//     base=#2C2632
//     text=#FFE5CD
//     highlight=#74DFC4
//     text-tertiary=#91889B   ; any Theme role, kebab-case
//
// Exposed to QML as a list of plain maps (see parsePalette); Theme.qml does
// all the color derivation. The directory is watched, so saving a palette
// file restyles the running app.
class PaletteStore : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantList palettes READ palettes NOTIFY palettesChanged)
    Q_PROPERTY(QUrl directoryUrl READ directoryUrl CONSTANT)

  public:
    // directory defaults to <configDirectoryPath()>/palettes. If it doesn't
    // exist yet it is created and seeded with copies of seedFiles (e.g.
    // bundled qrc: palettes), so a fresh install has something to start from.
    explicit PaletteStore(const QStringList &seedFiles = {}, const QString &directory = {},
                          QObject *parent = nullptr);

    QVariantList palettes() const
    {
        return m_palettes;
    }
    QUrl directoryUrl() const;

    // Parses one palette file's text. Returns
    //   { id, name, light: {role: "#rrggbb", ...}, dark: {...} }
    // with kebab-case keys converted to camelCase (text-tertiary ->
    // textTertiary). light/dark are omitted when the file has no such
    // section; an empty map is returned when it has neither.
    static QVariantMap parsePalette(const QString &text, const QString &id);

  public slots:
    void reload();

  signals:
    void palettesChanged();

  private:
    QString            m_directory;
    QVariantList       m_palettes;
    QFileSystemWatcher m_watcher;
    QTimer             m_reloadTimer;
};

} // namespace RoomTunes
