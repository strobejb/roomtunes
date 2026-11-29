import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects

Popup {
    id: menu

    property var zone: null
    property var track: null
    property string musicServiceName: qsTr("Music Service")
    property bool countedOpen: false

    function openFor(button) {
        parent = button
        x = button.width - width
        y = button.height + 6
        open()
    }

    function updateOpenCount() {
        if (visible && !countedOpen) {
            ActionMenuState.openCount += 1
            countedOpen = true
        } else if (!visible && countedOpen) {
            ActionMenuState.openCount = Math.max(0, ActionMenuState.openCount - 1)
            countedOpen = false
        }
    }

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 6
    width: 254

    onVisibleChanged: updateOpenCount()
    Component.onDestruction: {
        if (countedOpen)
            ActionMenuState.openCount = Math.max(0, ActionMenuState.openCount - 1)
    }

    Overlay.modal: Item {}

    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: 180; easing.type: Easing.OutQuad }
    }
    exit: Transition {
        NumberAnimation { property: "opacity"; from: 1.0; to: 0.0; duration: 140; easing.type: Easing.InQuad }
    }

    background: Rectangle {
        radius: 10
        color: Theme.popupBackground

        layer.enabled: true
        layer.textureSize: UiScale.layerSize(width, height)
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Theme.shadowPopup
            shadowBlur: 0.6
            shadowVerticalOffset: 4
        }
    }

    contentItem: ColumnLayout {
        spacing: 2

        MenuTextRow {
            text: qsTr("Save to Sonos Favourites")
            onClicked: {
                if (menu.zone)
                    menu.zone.addCurrentTrackToSonosFavourites()
                menu.close()
            }
        }

        MenuTextRow {
            text: qsTr("Add to Sonos Playlist")
        }

        Item {
            Layout.fillWidth: true
            implicitHeight: 32

            Rectangle {
                anchors.fill: parent
                radius: 6
                color: crossfadeMouseArea.pressed
                    ? Theme.pressed
                    : (crossfadeMouseArea.containsMouse ? Theme.hover : "transparent")
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("Crossfade")
                font.pixelSize: 13
                color: Theme.textPrimary
            }

            Rectangle {
                id: crossfadeSwitch
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                width: 34
                height: 18
                radius: height / 2
                antialiasing: true
                color: menu.zone && menu.zone.crossfadeEnabled ? Theme.positive : Theme.toggleOff

                Behavior on color {
                    ColorAnimation { duration: 120 }
                }

                Rectangle {
                    width: 14
                    height: 14
                    radius: 7
                    antialiasing: true
                    color: Theme.toggleKnob
                    y: 2
                    x: menu.zone && menu.zone.crossfadeEnabled ? crossfadeSwitch.width - width - 2 : 2

                    Behavior on x {
                        NumberAnimation { duration: 120; easing.type: Easing.OutQuad }
                    }
                }
            }

            MouseArea {
                id: crossfadeMouseArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (menu.zone)
                        menu.zone.setCrossfadeEnabled(!menu.zone.crossfadeEnabled)
                }
            }
        }

        Item {
            Layout.fillWidth: true
            implicitHeight: 9

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                height: 1
                color: Theme.divider
            }
        }

        MenuTextRow {
            text: qsTr("Start Radio")
        }

        MenuTextRow {
            text: qsTr("Save to Your Music")
        }

        MenuTextRow {
            text: qsTr("Add to %1 Playlist").arg(menu.musicServiceName)
        }

        MenuTextRow {
            text: qsTr("Album Info")
        }

        MenuTextRow {
            text: qsTr("Browse Artist")
        }
    }

    component MenuTextRow: Item {
        id: row

        property string text: ""
        signal clicked()

        Layout.fillWidth: true
        implicitHeight: 32

        Rectangle {
            anchors.fill: parent
            radius: 6
            color: rowMouseArea.pressed
                ? Theme.pressed
                : (rowMouseArea.containsMouse ? Theme.hover : "transparent")
        }

        Text {
            anchors.left: parent.left
            anchors.leftMargin: 14
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            text: row.text
            font.pixelSize: 13
            color: Theme.textPrimary
            elide: Text.ElideRight
        }

        MouseArea {
            id: rowMouseArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: row.clicked()
        }
    }
}
