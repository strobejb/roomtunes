#include "ZoomWheelFilter.h"

#include <QQuickWindow>
#include <QWheelEvent>

#include "settings/AppSettings.h"

namespace RoomTunes
{

ZoomWheelFilter::ZoomWheelFilter(AppSettings *settings, QObject *parent) : QObject(parent), m_settings(settings)
{
}

bool ZoomWheelFilter::eventFilter(QObject *watched, QEvent *event)
{
    // The application-level filter sees each event once per delivery
    // target; only act on the copy sent to the window itself.
    if (event->type() != QEvent::Wheel || !qobject_cast<QQuickWindow *>(watched))
        return false;

    auto *wheel = static_cast<QWheelEvent *>(event);
    if (!(wheel->modifiers() & Qt::ControlModifier))
    {
        m_pendingDelta = 0;
        return false;
    }

    constexpr int notch = QWheelEvent::DefaultDeltasPerStep; // 120
    m_pendingDelta += wheel->angleDelta().y();
    while (m_pendingDelta >= notch)
    {
        m_settings->stepUiZoom(1);
        m_pendingDelta -= notch;
    }
    while (m_pendingDelta <= -notch)
    {
        m_settings->stepUiZoom(-1);
        m_pendingDelta += notch;
    }
    return true;
}

} // namespace RoomTunes
