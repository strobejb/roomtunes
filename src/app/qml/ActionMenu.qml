import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects

// Small popup-based context menu, styled to match Panel.qml's white
// rounded-corner-plus-shadow look rather than relying on the platform's
// default QQC2 Menu appearance (plain/inconsistent across styles). Not a
// generic Menu replacement -- just enough for short, static action lists
// like the settings buttons' menus.
//
// `items` is a flat list of strings; the sentinel "-" renders as a
// separator rather than a clickable row. Positioning (x/y relative to the
// button that opened it) is left to the caller, since it depends on which
// corner of the panel the triggering button sits in.
Popup {
    id: menu

    property var items: []
    // Optional custom content shown above the item rows (e.g. the app
    // menu's ThemeSwitcher); separated from the rows by a divider.
    property Component headerComponent: null
    property bool countedOpen: false

    signal itemClicked(string text)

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

    onVisibleChanged: updateOpenCount()
    Component.onDestruction: {
        if (countedOpen)
            ActionMenuState.openCount = Math.max(0, ActionMenuState.openCount - 1)
    }

    // The window-wide dim (see Main.qml's own overlayDim Rectangle) is
    // hand-rolled and animated there instead of relying on this Popup's
    // own default modal-dimming visual -- suppress that one entirely so
    // the two don't double up/flash against each other, while keeping
    // modal:true itself for the outside-press-to-close and focus-trap
    // behavior it still provides.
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

        Loader {
            Layout.fillWidth: true
            active: menu.headerComponent !== null
            visible: active
            sourceComponent: menu.headerComponent
        }

        Rectangle {
            visible: menu.headerComponent !== null && menu.items.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            Layout.topMargin: 4
            Layout.bottomMargin: 4
            color: Theme.divider
        }

        Repeater {
            model: menu.items

            delegate: Item {
                id: row
                Layout.fillWidth: true
                implicitWidth: modelData === "-" ? 1 : (rowText.implicitWidth + 28)
                implicitHeight: modelData === "-" ? 9 : 32

                Rectangle {
                    visible: modelData === "-"
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    height: 1
                    color: Theme.divider
                }

                Rectangle {
                    visible: modelData !== "-"
                    anchors.fill: parent
                    radius: 6
                    color: rowMouseArea.pressed
                        ? Theme.pressed
                        : (rowMouseArea.containsMouse ? Theme.hover : "transparent")
                }

                Text {
                    id: rowText
                    visible: modelData !== "-"
                    anchors.left: parent.left
                    anchors.leftMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData
                    font.pixelSize: 13
                    color: Theme.textPrimary
                }

                MouseArea {
                    id: rowMouseArea
                    anchors.fill: parent
                    enabled: modelData !== "-"
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        menu.itemClicked(modelData)
                        menu.close()
                    }
                }
            }
        }
    }
}
