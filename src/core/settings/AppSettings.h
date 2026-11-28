#pragma once

#include <QObject>
#include <QString>

namespace RoomTunes
{

class AppSettings : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString lastSelectedZoneUdn READ lastSelectedZoneUdn WRITE setLastSelectedZoneUdn NOTIFY
                   lastSelectedZoneUdnChanged)
    // "system", "light" or "dark" -- see Theme.qml.
    Q_PROPERTY(QString themeMode READ themeMode WRITE setThemeMode NOTIFY themeModeChanged)
    // Palette id (file base name in PaletteStore's directory); empty for the
    // built-in default palette.
    Q_PROPERTY(QString palette READ palette WRITE setPalette NOTIFY paletteChanged)

  public:
    explicit AppSettings(QObject *parent = nullptr);

    QString lastSelectedZoneUdn() const;
    void    setLastSelectedZoneUdn(const QString &udn);

    QString themeMode() const;
    void    setThemeMode(const QString &mode);

    QString palette() const;
    void    setPalette(const QString &id);

  signals:
    void lastSelectedZoneUdnChanged();
    void themeModeChanged();
    void paletteChanged();
};

} // namespace RoomTunes
