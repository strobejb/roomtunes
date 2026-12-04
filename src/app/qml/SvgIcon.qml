import QtQuick

// An SVG icon sized in logical pixels (`size`). Qt rasterizes it at that
// size times the device pixel ratio (which includes the UI zoom), so it
// stays crisp. A wrapper Item keeps its implicit size at exactly `size`.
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
        sourceSize.width: Math.ceil(root.size)
        sourceSize.height: Math.ceil(root.size)
    }
}
