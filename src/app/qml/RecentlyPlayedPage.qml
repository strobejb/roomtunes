import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Pushed by BrowseHome.qml's "Recently Played" section header chevron --
// the full history (up to RecentlyPlayedModel's own cap), not just the
// handful of tiles shown on the home page. Plain vertical list, not
// MusicServiceRow (which has no artist subtext slot and assumes a
// browse/menu-driven row) -- a recently-played row is simpler: tap it,
// it plays, that's the whole interaction.
Item {
    id: root

    property StackView stack

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        Item {
            id: header
            Layout.fillWidth: true
            implicitHeight: 32

            // The back chevron plus the title text act as one back control:
            // hovering the title highlights the chevron (and shows the pointing
            // hand), and clicking it goes back too. Stops at the end of the title
            // text rather than spanning the whole header. Declared before
            // backButton so the chevron keeps its own hover when pointed at.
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
                    antialiasing: true
                    color: backMouseArea.containsMouse || backTitleMouseArea.containsMouse ? Theme.hover : "transparent"
                }

                SvgIcon {
                    anchors.centerIn: parent
                    source: Theme.icon("chevron_left")
                    size: 26
                    smooth: true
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
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("Recently Played")
                font.pixelSize: Math.round(16 * UiScale.factor)
                font.weight: Typography.emphasisWeight
                color: Theme.textPrimary
                elide: Text.ElideRight
            }
        }

        ListView {
            id: listView
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            spacing: 4
            model: recentlyPlayedModel

            delegate: MusicServiceRow {
                width: listView.width - 20
                title: model.title
                imageUrl: model.imageUrl
                showChevron: false
                circularIcon: false

                onClicked: {
                    if (root.stack.zone)
                        root.stack.zone.playItem(model.item)
                }
            }

            Label {
                anchors.centerIn: parent
                visible: listView.count === 0
                text: qsTr("Nothing played yet")
                color: Theme.textTertiary
                font.pixelSize: 13
            }
        }

        ScrollHint { target: listView }
    }
}
