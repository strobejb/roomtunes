import QtQuick
import QtQuick.Controls
import QtQuick.Shapes

// GNOME-style "style switcher": a row of three swatch circles
// (Follow System / Light / Dark) shown at the top of the app menu. Each
// swatch previews the surface color of the palette it selects; the
// current choice gets an accent ring plus a small check badge.
//
// Picking a swatch writes appSettings.themeMode, which Main.qml binds
// into Theme.mode -- so the choice applies instantly and persists.
Item {
    id: root

    readonly property string currentMode: appSettings.themeMode

    readonly property int swatchSize: 44
    readonly property int ringGap: 3
    readonly property int ringWidth: 2

    implicitWidth: row.implicitWidth + 24
    implicitHeight: row.implicitHeight + 16

    readonly property color lightSwatch: Theme.lightPalette.surface
    readonly property color darkSwatch: Theme.darkPalette.surface

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 14

        Repeater {
            model: [
                { mode: "system", label: qsTr("Follow System Style") },
                { mode: "light",  label: qsTr("Light Style") },
                { mode: "dark",   label: qsTr("Dark Style") }
            ]

            delegate: Item {
                id: option
                readonly property bool selected: root.currentMode === modelData.mode
                width: root.swatchSize + 2 * (root.ringGap + root.ringWidth)
                height: width

                // Selection / hover ring
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "transparent"
                    border.width: root.ringWidth
                    border.color: option.selected
                        ? Theme.selectionRing
                        : (mouseArea.containsMouse ? Theme.divider : "transparent")
                    Behavior on border.color { ColorAnimation { duration: 120 } }
                }

                // Swatch. "system" is split diagonally: light top-left,
                // dark bottom-right (drawn as an antialiased half-disc).
                Rectangle {
                    id: swatch
                    anchors.centerIn: parent
                    width: root.swatchSize
                    height: width
                    radius: width / 2
                    antialiasing: true
                    color: modelData.mode === "dark" ? root.darkSwatch : root.lightSwatch
                }

                Shape {
                    visible: modelData.mode === "system"
                    anchors.fill: swatch
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        id: darkHalf
                        readonly property real r: root.swatchSize / 2
                        readonly property real d: r * Math.SQRT1_2
                        strokeWidth: -1
                        fillColor: root.darkSwatch
                        startX: darkHalf.r + darkHalf.d
                        startY: darkHalf.r - darkHalf.d
                        PathArc {
                            x: darkHalf.r - darkHalf.d
                            y: darkHalf.r + darkHalf.d
                            radiusX: darkHalf.r
                            radiusY: darkHalf.r
                            direction: PathArc.Clockwise
                        }
                    }
                }

                Rectangle {
                    anchors.fill: swatch
                    radius: width / 2
                    antialiasing: true
                    color: "transparent"
                    border.width: 1
                    border.color: Theme.divider
                }

                // Check badge
                Rectangle {
                    visible: option.selected
                    width: 18
                    height: 18
                    radius: 9
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    color: Theme.selectionRing
                    border.width: 2
                    border.color: Theme.popupBackground

                    Text {
                        anchors.centerIn: parent
                        text: "✓"
                        font.pixelSize: 11
                        font.bold: true
                        color: Theme.inkOnDark
                    }
                }

                MouseArea {
                    id: mouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: appSettings.themeMode = modelData.mode
                }

                ToolTip.visible: mouseArea.containsMouse
                ToolTip.delay: 600
                ToolTip.text: modelData.label
            }
        }
    }
}
