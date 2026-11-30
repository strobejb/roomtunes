import QtQuick
import QtQuick.Controls
import QtQuick.Effects

// Popup list of the household's play groups (one row per group, named by
// its rooms, e.g. "Kitchen + Living Room"), for choosing where to play --
// the Play pill's chevron in BrowseListPage.qml. Styled like ActionMenu.
// picked() hands back the group's coordinator.
Popup {
    id: menu

    property var currentZone: null
    property bool countedOpen: false

    signal picked(var zone)

    function groupName(members) {
        var names = []
        for (var i = 0; i < members.length; ++i) {
            if (members[i] && members[i].roomName)
                names.push(members[i].roomName)
        }
        return names.join(" + ")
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
    width: 240
    height: Math.min(implicitHeight, 360)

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

    contentItem: ListView {
        id: list
        implicitHeight: contentHeight
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: groupsModel
        ScrollBar.vertical: SlimScrollBar {}

        header: Text {
            width: list.width
            leftPadding: 14
            topPadding: 6
            bottomPadding: 6
            text: qsTr("Play on")
            font.pixelSize: 12
            color: Theme.textTertiary
        }

        delegate: Item {
            id: row
            required property var coordinator
            required property var members
            readonly property bool isCurrent: row.coordinator === menu.currentZone

            width: list.width
            implicitHeight: 32

            Rectangle {
                anchors.fill: parent
                radius: 6
                color: rowMouseArea.pressed
                    ? Theme.pressed
                    : (rowMouseArea.containsMouse ? Theme.hover : (row.isCurrent ? Theme.rowCurrent : "transparent"))
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 14
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                text: menu.groupName(row.members)
                font.pixelSize: 13
                font.weight: row.isCurrent ? Typography.emphasisWeight : Font.Normal
                color: Theme.textPrimary
                elide: Text.ElideRight
            }

            MouseArea {
                id: rowMouseArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    menu.close()
                    menu.picked(row.coordinator)
                }
            }
        }
    }
}
