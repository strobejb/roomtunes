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
    // Whole-UI zoom (Ctrl+wheel, Ctrl+=/-/0), 1.0 = 100%. Clamped to
    // [minUiZoom, maxUiZoom] and snapped to uiZoomStep -- see UiScale.qml.
    Q_PROPERTY(qreal uiZoom READ uiZoom WRITE setUiZoom NOTIFY uiZoomChanged)
    Q_PROPERTY(qreal uiZoomMin READ uiZoomMin CONSTANT)
    Q_PROPERTY(qreal uiZoomMax READ uiZoomMax CONSTANT)

  public:
    explicit AppSettings(QObject *parent = nullptr);

    QString lastSelectedZoneUdn() const;
    void    setLastSelectedZoneUdn(const QString &udn);

    QString themeMode() const;
    void    setThemeMode(const QString &mode);

    QString palette() const;
    void    setPalette(const QString &id);

    static constexpr qreal minUiZoom  = 0.9;
    static constexpr qreal maxUiZoom  = 1.6;
    static constexpr qreal uiZoomStep = 0.1;

    qreal uiZoom() const;
    qreal uiZoomMin() const
    {
        return minUiZoom;
    }
    qreal uiZoomMax() const
    {
        return maxUiZoom;
    }
    void  setUiZoom(qreal zoom);

    // Moves uiZoom by `steps` whole uiZoomSteps (negative zooms out);
    // 0 resets to 100%.
    Q_INVOKABLE void stepUiZoom(int steps);

  signals:
    void lastSelectedZoneUdnChanged();
    void themeModeChanged();
    void paletteChanged();
    void uiZoomChanged();
};

} // namespace RoomTunes
