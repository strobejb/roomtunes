#include "UiZoom.h"

#include <QGuiApplication>
#include <QScreen>
#include <QWindow>

#include <private/qhighdpiscaling_p.h>
#include <qpa/qplatformwindow.h>
#include <qpa/qwindowsysteminterface.h>

namespace
{

qreal s_zoom = 1.0;

void applyToScreen(QScreen *screen)
{
    QHighDpiScaling::setScreenFactor(screen, s_zoom);
}

} // namespace

namespace UiZoom
{

void apply(qreal zoom)
{
    static const bool watchingScreens = [] {
        QObject::connect(qApp, &QGuiApplication::screenAdded, qApp, [](QScreen *screen) {
            applyToScreen(screen);
        });
        return true;
    }();
    Q_UNUSED(watchingScreens);

    s_zoom = zoom;
    const auto screens = QGuiApplication::screens();
    for (QScreen *screen : screens)
        applyToScreen(screen);

    // The screens now report the new factor, but existing windows only find
    // out from these events: the ratio change re-renders them at the new
    // resolution, and the geometry change (same native size, new logical
    // size) resizes their content so it reflows.
    const auto windows = QGuiApplication::topLevelWindows();
    for (QWindow *window : windows)
    {
        QPlatformWindow *platformWindow = window->handle();
        if (!platformWindow)
            continue;
        QWindowSystemInterface::handleWindowDevicePixelRatioChanged<QWindowSystemInterface::SynchronousDelivery>(
            window);
        QWindowSystemInterface::handleGeometryChange<QWindowSystemInterface::SynchronousDelivery>(
            window, platformWindow->geometry());
    }
}

} // namespace UiZoom
