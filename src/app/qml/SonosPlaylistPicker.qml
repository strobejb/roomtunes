import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects

// "Add to Sonos Playlist": lists the household's Sonos playlists so a browse
// or search item (track, album, service playlist...) can be appended to
// one, with a "New Playlist" row on top that asks for a name and creates a
// playlist holding the item instead. Opened with openFor(zone, item).
Popup {
    id: dialog

    property var zone: null
    property var item: ({})
    property var playlists: []
    property bool loading: false
    property bool failed: false

    function openFor(zone, item) {
        dialog.zone = zone
        dialog.item = item
        dialog.playlists = []
        dialog.failed = false
        dialog.loading = true
        open()
        zone.fetchSonosPlaylists()
    }

    parent: Overlay.overlay
    x: Math.round((parent.width - width) / 2)
    y: Math.round((parent.height - height) / 2)
    width: 340
    height: Math.min(480, parent.height - 80)
    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 20

    onClosed: loading = false

    Connections {
        target: dialog.zone
        enabled: dialog.loading

        function onSonosPlaylistsFetched(ok, playlists) {
            dialog.loading = false
            dialog.failed = !ok
            dialog.playlists = ok ? playlists.slice().sort(
                (a, b) => String(a.title).localeCompare(String(b.title))) : []
        }
    }

    NewPlaylistDialog {
        id: newPlaylistDialog
        onSaveRequested: (title) => {
            if (dialog.zone)
                dialog.zone.addItemToNewSonosPlaylist(dialog.item, title)
        }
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
        spacing: 12

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Label {
                Layout.fillWidth: true
                text: qsTr("Add to Sonos Playlist")
                font.pixelSize: 16
                font.weight: Typography.emphasisWeight
                color: Theme.textPrimary
            }

            Label {
                Layout.fillWidth: true
                visible: text.length > 0
                text: dialog.item ? String(dialog.item.title || "") : ""
                font.pixelSize: 13
                color: Theme.textSecondary
                elide: Text.ElideRight
            }
        }

        ListView {
            id: playlistList
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: -8
            Layout.rightMargin: -8
            clip: true
            spacing: 2
            model: dialog.playlists
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: SlimScrollBar {}

            header: Column {
                width: playlistList.width

                PlaylistRow {
                    width: parent.width
                    text: qsTr("New Playlist")
                    isNew: true
                    onClicked: {
                        dialog.close()
                        newPlaylistDialog.openFresh()
                    }
                }

                Text {
                    width: parent.width
                    visible: dialog.loading || dialog.failed
                             || dialog.playlists.length === 0
                    topPadding: 12
                    leftPadding: 10
                    text: dialog.loading ? qsTr("Loading playlists…")
                        : dialog.failed ? qsTr("Couldn't load Sonos playlists.")
                        : qsTr("No Sonos playlists yet.")
                    font.pixelSize: 13
                    color: dialog.failed ? Theme.error : Theme.textTertiary
                }
            }

            delegate: PlaylistRow {
                width: playlistList.width
                text: modelData.title
                onClicked: {
                    if (dialog.zone)
                        dialog.zone.addItemToSonosPlaylist(dialog.item, modelData.id, modelData.title)
                    dialog.close()
                }
            }
        }

        Item {
            id: cancelButton
            Layout.alignment: Qt.AlignRight
            implicitWidth: cancelLabel.implicitWidth + 36
            implicitHeight: cancelLabel.implicitHeight + 16

            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: cancelMouseArea.pressed ? Theme.buttonPressed
                                               : (cancelMouseArea.containsMouse ? Theme.buttonHover : Theme.buttonBackground)
            }

            Text {
                id: cancelLabel
                anchors.centerIn: parent
                text: qsTr("Cancel")
                font.pixelSize: 14
                font.weight: Font.DemiBold
                color: Theme.textPrimary
            }

            MouseArea {
                id: cancelMouseArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: dialog.close()
            }
        }
    }

    component PlaylistRow: Item {
        id: row

        property string text: ""
        property bool isNew: false
        signal clicked()

        implicitHeight: 40

        Rectangle {
            anchors.fill: parent
            radius: 6
            color: rowMouseArea.pressed
                ? Theme.pressed
                : (rowMouseArea.containsMouse ? Theme.hover : "transparent")
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 10

            Rectangle {
                visible: row.isNew
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                radius: 6
                color: Theme.buttonBackground

                Text {
                    anchors.centerIn: parent
                    text: "+"
                    font.pixelSize: 18
                    font.weight: Font.DemiBold
                    color: Theme.textPrimary
                }
            }

            Text {
                Layout.fillWidth: true
                text: row.text
                font.pixelSize: 14
                font.weight: row.isNew ? Font.DemiBold : Font.Normal
                color: Theme.textPrimary
                elide: Text.ElideRight
            }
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
