#pragma once

#include <QObject>

namespace RoomTunes
{

class AppSettings;

// App-wide event filter: Ctrl+mouse wheel steps AppSettings::uiZoom (90%-160%).
// Installed on the application rather than handled by a QML WheelHandler,
// because every ListView/Flickable under the cursor would otherwise take
// the wheel event first and scroll instead of zooming.
class ZoomWheelFilter : public QObject
{
    Q_OBJECT

  public:
    explicit ZoomWheelFilter(AppSettings *settings, QObject *parent = nullptr);

  protected:
    bool eventFilter(QObject *watched, QEvent *event) override;

  private:
    AppSettings *m_settings;
    // Touchpads deliver many small deltas rather than 120-unit notches;
    // only step once a whole notch's worth has built up.
    int m_pendingDelta = 0;
};

} // namespace RoomTunes
