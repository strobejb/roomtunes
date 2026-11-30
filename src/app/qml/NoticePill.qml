import QtQuick
import QtQuick.Effects

// Small floating pill at the bottom of the window that reports the result
// of an action whose effect isn't otherwise visible (saving to Sonos
// Favourites, adding to a Sonos playlist, ...). show() slides it up, it
// hides itself after a few seconds -- longer for errors -- or on click.
// A new notice replaces the current one.
Item {
    id: root

    property string text: ""
    property bool isError: false
    property bool shown: false

    function show(text, isError) {
        root.text = text
        root.isError = isError
        root.shown = true
        hideTimer.interval = isError ? 6000 : 2500
        hideTimer.restart()
    }

    width: Math.min(pill.implicitWidth, parent ? parent.width / UiScale.zoom - 40 : pill.implicitWidth)
    height: pill.implicitHeight
    scale: UiScale.zoom
    transformOrigin: Item.Bottom
    visible: opacity > 0
    opacity: shown ? 1 : 0
    // Slides up from just below its resting place.
    transform: Translate {
        y: root.shown ? 0 : 16
        Behavior on y {
            NumberAnimation { duration: 200; easing.type: Easing.OutQuad }
        }
    }

    Behavior on opacity {
        NumberAnimation { duration: 200; easing.type: Easing.OutQuad }
    }

    Timer {
        id: hideTimer
        onTriggered: root.shown = false
    }

    Rectangle {
        id: pill
        anchors.fill: parent
        implicitWidth: row.implicitWidth + 32
        implicitHeight: 36
        radius: height / 2
        color: Theme.popupBackground

        layer.enabled: true
        layer.textureSize: UiScale.layerSize(width, height)
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Theme.shadowPopup
            shadowBlur: 0.6
            shadowVerticalOffset: 3
        }

        Row {
            id: row
            anchors.centerIn: parent
            width: Math.min(implicitWidth, pill.width - 32)
            spacing: 8

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 8
                height: 8
                radius: 4
                color: root.isError ? Theme.error : Theme.positive
            }

            Text {
                id: label
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, row.width - 16)
                text: root.text
                font.pixelSize: 13
                color: Theme.textPrimary
                elide: Text.ElideRight
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.shown = false
        }
    }
}
