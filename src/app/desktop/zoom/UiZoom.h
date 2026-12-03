#pragma once

#include <QtGlobal>

// Whole-UI zoom (appSettings.uiZoom: Ctrl+wheel, Ctrl+=/-/0), applied as
// Qt's own high-DPI scale factor on every screen, so the zoom is part of
// each window's device pixel ratio. Qt then renders text, SVGs, images and
// layers at the zoomed resolution, crisp at any zoom, and the window's
// logical size shrinks by the zoom so the layout reflows to fit.
//
// An earlier version scaled the QML content with a transform instead, which
// left text slightly soft at zooms like 120%.
//
// Uses Qt's private QHighDpiScaling::setScreenFactor (no public API changes
// the scale factor at runtime), so this is tied to the Qt version it's
// built against -- recheck after Qt upgrades.
namespace UiZoom
{

// Sets the zoom for every screen (and any screen added later), then tells
// each existing window its device pixel ratio and logical size changed.
// Call after the QGuiApplication exists; before the first window is fine.
void apply(qreal zoom);

} // namespace UiZoom
