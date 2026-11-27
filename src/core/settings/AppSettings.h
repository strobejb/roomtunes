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

  public:
    explicit AppSettings(QObject *parent = nullptr);

    QString lastSelectedZoneUdn() const;
    void    setLastSelectedZoneUdn(const QString &udn);

    QString themeMode() const;
    void    setThemeMode(const QString &mode);

  signals:
    void lastSelectedZoneUdnChanged();
    void themeModeChanged();
};

} // namespace RoomTunes
