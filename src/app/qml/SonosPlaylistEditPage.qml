import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Editor for one Sonos playlist, pushed onto the Browse stack from a
// playlist's "Edit Playlist" action. Works like the Queue panel's edit
// mode: drag a row by the strip on its left to move it, or remove it with
// the x on its right. Each change is saved to the household as soon as
// it's made (see SonosPlaylistModel).
Item {
    id: root

    property StackView stack
    property var zone
    property string playlistId: ""
    property string title: ""
    // Set to true once anything is saved.
    property bool edited: false
    // The page that opened the editor; it reloads when shown again if
    // anything changed (see BrowseListPage.reloadOnReturn).
    property var sourcePage: null
    onEditedChanged: {
        if (edited && sourcePage && sourcePage.reloadOnReturn !== undefined)
            sourcePage.reloadOnReturn = true
    }
    property var failedImageUrls: ({})

    function imageUrlAvailable(url) {
        return !!url && !failedImageUrls[String(url)]
    }

    function markImageUrlFailed(url) {
        if (!url)
            return
        var failed = Object.assign({}, failedImageUrls)
        failed[String(url)] = true
        failedImageUrls = failed
    }

    SonosPlaylistModel {
        id: playlistModel
        zone: root.zone
        playlistId: root.playlistId
        onEdited: root.edited = true
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 5
        anchors.rightMargin: 5
        spacing: 8

        Item {
            Layout.fillWidth: true
            implicitHeight: 32

            // Chevron + title act as one back control -- see BrowseListPage.qml.
            MouseArea {
                id: backTitleMouseArea
                anchors.left: backButton.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: backTitle.x + Math.min(backTitle.contentWidth, backTitle.width) - backButton.x
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.stack.goBack()
            }

            Item {
                id: backButton
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: 32
                height: 32

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: backMouseArea.containsMouse || backTitleMouseArea.containsMouse ? Theme.hover : "transparent"
                }

                SvgIcon {
                    anchors.centerIn: parent
                    source: Theme.icon("chevron_left")
                    size: 26
                }

                MouseArea {
                    id: backMouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.stack.goBack()
                }
            }

            Label {
                id: backTitle
                anchors.left: backButton.right
                anchors.leftMargin: 4
                anchors.right: doneButton.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("Edit %1").arg(root.title)
                font.pixelSize: Math.round(16 * UiScale.factor)
                font.weight: Typography.emphasisWeight
                color: Theme.textPrimary
                elide: Text.ElideRight
            }

            PillIconButton {
                id: doneButton
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                iconSource: Theme.icon("queue_play")
                label: qsTr("Done")
                idleColor: Theme.buttonEmphasis
                hoverColor: Theme.buttonEmphasisHover
                pressedColor: Theme.buttonEmphasisPressed
                onClicked: root.stack.goBack()
            }
        }

        ListView {
            id: listView
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 4
            model: playlistModel
            interactive: !dragState.active
            ScrollBar.vertical: SlimScrollBar {}

            property int rowHeight: 56

            QtObject {
                id: dragState
                property bool active: false
                property int originalIndex: -1
                property int currentIndex: -1
                property real pointerY: 0
            }

            // Auto-scroll while dragging near the top/bottom edge -- same
            // as QueuePanel.qml.
            Timer {
                id: dragScrollTimer
                interval: 16
                repeat: true
                onTriggered: {
                    const edge = 36
                    const maxSpeed = 8
                    var speed = 0
                    if (dragState.pointerY < edge)
                        speed = -maxSpeed * (1 - dragState.pointerY / edge)
                    else if (dragState.pointerY > listView.height - edge)
                        speed = maxSpeed * (1 - (listView.height - dragState.pointerY) / edge)

                    if (speed === 0) {
                        stop()
                        return
                    }

                    listView.contentY = Math.max(0,
                        Math.min(Math.max(0, listView.contentHeight - listView.height),
                                  listView.contentY + speed))
                    listView.updateDraggedRow(dragState.pointerY)
                }
            }

            function rowIndexAt(pointerY) {
                if (count <= 0)
                    return -1
                var target = indexAt(width / 2, pointerY + contentY)
                if (target < 0)
                    target = Math.floor((pointerY + contentY) / (rowHeight + spacing))
                return Math.max(0, Math.min(count - 1, target))
            }

            function updateDraggedRow(pointerY) {
                if (!dragState.active)
                    return

                dragState.pointerY = pointerY
                const targetIndex = rowIndexAt(pointerY)
                if (targetIndex >= 0 && targetIndex !== dragState.currentIndex) {
                    playlistModel.moveTrack(dragState.currentIndex, targetIndex)
                    dragState.currentIndex = targetIndex
                }

                const edge = 36
                if (pointerY < edge || pointerY > height - edge)
                    dragScrollTimer.start()
                else
                    dragScrollTimer.stop()
            }

            function finishDrag() {
                dragScrollTimer.stop()
                if (!dragState.active)
                    return

                const from = dragState.originalIndex
                const to = dragState.currentIndex
                dragState.active = false
                dragState.originalIndex = -1
                dragState.currentIndex = -1
                playlistModel.commitTrackMove(from, to)
            }

            delegate: Item {
                id: rowItem
                width: listView.width - 16
                height: listView.rowHeight
                readonly property bool dragging: dragState.active && dragState.currentIndex === index

                Rectangle {
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: parent.width + 16
                    radius: 10
                    antialiasing: true
                    color: rowItem.dragging ? Theme.rowPressed : "transparent"
                }

                RowLayout {
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.right: parent.right
                    anchors.rightMargin: -8
                    spacing: 12

                    Item {
                        Layout.preferredWidth: 24
                        Layout.preferredHeight: 44
                        // No moving while the rest of a long playlist is
                        // still loading -- the positions sent to Sonos
                        // must match the whole list.
                        enabled: !playlistModel.loading
                        opacity: enabled ? 1 : 0.4

                        Rectangle {
                            anchors.centerIn: parent
                            width: 28
                            height: 28
                            radius: 14
                            antialiasing: true
                            color: dragHandleMouseArea.pressed
                                   ? Theme.pressed
                                   : (dragHandleMouseArea.containsMouse ? Theme.buttonHover : "transparent")
                        }

                        SvgIcon {
                            anchors.centerIn: parent
                            source: Theme.icon("drag_handle")
                            size: 16
                            smooth: true
                            opacity: dragHandleMouseArea.containsMouse || dragHandleMouseArea.pressed ? 1.0 : 0.65
                        }

                        MouseArea {
                            id: dragHandleMouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.SizeVerCursor

                            onPressed: (mouse) => {
                                dragState.active = true
                                dragState.originalIndex = index
                                dragState.currentIndex = index
                                const pos = mapToItem(listView, mouse.x, mouse.y)
                                listView.updateDraggedRow(pos.y)
                            }

                            onPositionChanged: (mouse) => {
                                if (!dragState.active)
                                    return
                                const pos = mapToItem(listView, mouse.x, mouse.y)
                                listView.updateDraggedRow(pos.y)
                            }

                            onReleased: listView.finishDrag()
                            onCanceled: listView.finishDrag()
                        }
                    }

                    Item {
                        Layout.preferredWidth: 44
                        Layout.preferredHeight: 44

                        Rectangle {
                            anchors.fill: parent
                            radius: 6
                            antialiasing: true
                            color: Theme.placeholderBackground
                            visible: artImage.status !== RoundedImage.Ready
                        }

                        RoundedImage {
                            id: artImage
                            anchors.fill: parent
                            readonly property string requestedUrl: model.imageUrl ? String(model.imageUrl) : ""
                            source: root.imageUrlAvailable(requestedUrl) ? requestedUrl : ""
                            radius: 6
                            visible: status === RoundedImage.Ready
                            onStatusChanged: {
                                if (status === RoundedImage.Error)
                                    root.markImageUrlFailed(requestedUrl)
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: artImage.status !== RoundedImage.Ready
                            text: "♪"
                            font.pixelSize: 16
                            color: Theme.placeholderForeground
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 2

                        Text {
                            Layout.fillWidth: true
                            text: model.title
                            font.pixelSize: Math.round(15 * UiScale.factor)
                            font.weight: Typography.emphasisWeight
                            color: Theme.textPrimary
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: model.artist
                            font.pixelSize: 12
                            color: Theme.textSecondary
                            elide: Text.ElideRight
                        }
                    }

                    IconButton {
                        enabled: !playlistModel.loading && !dragState.active
                        opacity: enabled ? 1 : 0.4
                        iconSource: Theme.icon("window_close_symbolic")
                        iconSize: 14
                        ToolTip.visible: hovered
                        ToolTip.delay: 600
                        ToolTip.text: qsTr("Remove from playlist")
                        onClicked: playlistModel.removeTrack(index)
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: listView.count === 0
                text: playlistModel.loading ? qsTr("Loading…")
                    : playlistModel.errorMessage.length > 0 ? playlistModel.errorMessage
                    : qsTr("This playlist is empty")
                color: playlistModel.errorMessage.length > 0 ? Theme.error : Theme.textTertiary
                font.pixelSize: 13
            }
        }
    }
}
