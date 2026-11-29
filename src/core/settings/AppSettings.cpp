#include "AppSettings.h"

#include <algorithm>
#include <cmath>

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
constexpr auto kUiZoom              = "uiZoom";

bool isValidThemeMode(const QString &mode)
{
    return mode == QLatin1String("system") || mode == QLatin1String("light") || mode == QLatin1String("dark");
}
// Snaps to the nearest whole step and clamps, so persisted/stepped values
// never drift (0.1 + 0.1 + 0.1 != 0.3 in floating point).
qreal normalizedUiZoom(qreal zoom)
{
    if (!std::isfinite(zoom))
        return 1.0;
    const qreal snapped = std::round(zoom / AppSettings::uiZoomStep) * AppSettings::uiZoomStep;
    return std::clamp(snapped, AppSettings::minUiZoom, AppSettings::maxUiZoom);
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

qreal AppSettings::uiZoom() const
{
    QSettings settings(applicationSettingsFilePath(), QSettings::IniFormat);
    settings.beginGroup(QString::fromLatin1(kGroupAppearance));
    return normalizedUiZoom(settings.value(QString::fromLatin1(kUiZoom), 1.0).toReal());
}

void AppSettings::setUiZoom(qreal zoom)
{
    zoom = normalizedUiZoom(zoom);
    if (qFuzzyCompare(uiZoom(), zoom))
        return;

    QSettings settings(applicationSettingsFilePath(), QSettings::IniFormat);
    settings.beginGroup(QString::fromLatin1(kGroupAppearance));
    settings.setValue(QString::fromLatin1(kUiZoom), zoom);
    emit uiZoomChanged();
}

void AppSettings::stepUiZoom(int steps)
{
    setUiZoom(steps == 0 ? 1.0 : uiZoom() + steps * uiZoomStep);
}

} // namespace RoomTunes
