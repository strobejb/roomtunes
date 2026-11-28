#include "AppSettings.h"

#include <QSettings>

#include "Settings.h"

namespace RoomTunes
{

namespace
{
constexpr auto kGroupZones          = "Zones";
constexpr auto kLastSelectedZoneUdn = "lastSelectedZoneUdn";
constexpr auto kGroupAppearance     = "Appearance";
constexpr auto kThemeMode           = "themeMode";
constexpr auto kDefaultThemeMode    = "system";
constexpr auto kPalette             = "palette";

bool isValidThemeMode(const QString &mode)
{
    return mode == QLatin1String("system") || mode == QLatin1String("light") || mode == QLatin1String("dark");
}
} // namespace

AppSettings::AppSettings(QObject *parent) : QObject(parent)
{
}

QString AppSettings::lastSelectedZoneUdn() const
{
    QSettings settings(applicationSettingsFilePath(), QSettings::IniFormat);
    settings.beginGroup(QString::fromLatin1(kGroupZones));
    return settings.value(QString::fromLatin1(kLastSelectedZoneUdn)).toString();
}

void AppSettings::setLastSelectedZoneUdn(const QString &udn)
{
    if (lastSelectedZoneUdn() == udn)
        return;

    QSettings settings(applicationSettingsFilePath(), QSettings::IniFormat);
    settings.beginGroup(QString::fromLatin1(kGroupZones));
    settings.setValue(QString::fromLatin1(kLastSelectedZoneUdn), udn);
    emit lastSelectedZoneUdnChanged();
}

QString AppSettings::themeMode() const
{
    QSettings settings(applicationSettingsFilePath(), QSettings::IniFormat);
    settings.beginGroup(QString::fromLatin1(kGroupAppearance));
    const QString mode = settings.value(QString::fromLatin1(kThemeMode)).toString();
    return isValidThemeMode(mode) ? mode : QString::fromLatin1(kDefaultThemeMode);
}

void AppSettings::setThemeMode(const QString &mode)
{
    if (!isValidThemeMode(mode) || themeMode() == mode)
        return;

    QSettings settings(applicationSettingsFilePath(), QSettings::IniFormat);
    settings.beginGroup(QString::fromLatin1(kGroupAppearance));
    settings.setValue(QString::fromLatin1(kThemeMode), mode);
    emit themeModeChanged();
}

QString AppSettings::palette() const
{
    QSettings settings(applicationSettingsFilePath(), QSettings::IniFormat);
    settings.beginGroup(QString::fromLatin1(kGroupAppearance));
    return settings.value(QString::fromLatin1(kPalette)).toString();
}

void AppSettings::setPalette(const QString &id)
{
    if (palette() == id)
        return;

    QSettings settings(applicationSettingsFilePath(), QSettings::IniFormat);
    settings.beginGroup(QString::fromLatin1(kGroupAppearance));
    settings.setValue(QString::fromLatin1(kPalette), id);
    emit paletteChanged();
}

} // namespace RoomTunes
