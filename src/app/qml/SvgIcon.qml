import QtQuick

// An icon sized in logical pixels (`size`), but rasterized at
// size * UiScale.zoom. Main.qml zooms the whole UI with a scale transform,
// and an SVG Image is turned into a bitmap at its sourceSize *before* that
// transform -- so a plain `sourceSize: 16` icon gets drawn at 16px and
// stretched, looking soft whenever the zoom is above 100%.
//
// A wrapper Item rather than an Image subclass: Image resets its own
// implicit size to the (zoomed) raster size whenever it loads, which would
// make icons inside Layouts/Rows grow with the zoom on top of the scale
// transform.
Item {
    id: root

    property real size: 16
    property alias source: image.source
    property alias smooth: image.smooth
    property alias status: image.status

    implicitWidth: size
    implicitHeight: size

    Image {
        id: image
        anchors.fill: parent
        sourceSize.width: Math.ceil(root.size * UiScale.zoom)
        sourceSize.height: Math.ceil(root.size * UiScale.zoom)
    }
}
