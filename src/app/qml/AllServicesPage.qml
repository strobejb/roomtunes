import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Pushed by BrowseHome.qml's "Your Services" section header chevron --
// every installed service (musicServiceModel in full), not just the
// handful of tiles shown on the home page. Otherwise identical to the
// plain vertical services list BrowseStack.qml used to show as its whole
// root page before BrowseHome.qml replaced it.
Item {
    id: root

    property StackView stack
    property Component pageComponent

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        Item {
            id: header
            Layout.fillWidth: true
            implicitHeight: 32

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
                    color: backMouseArea.containsMouse ? Theme.hover : "transparent"
                }

                Image {
                    anchors.centerIn: parent
                    source: Theme.icon("chevron_left")
                    sourceSize.width: 26
                    sourceSize.height: 26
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
                anchors.left: backButton.right
                anchors.leftMargin: 4
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("Your Services")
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
            model: musicServiceModel

            delegate: MusicServiceRow {
                width: listView.width - 20
                title: model.item.title
                imageUrl: model.item.imageUrl

                onClicked: {
                    const item = model.item
                    browseHistory.recordUse(item.serviceKey)
                    root.stack.pushFolder(root.pageComponent, {
                        title: item.title,
                        service: item.serviceObject,
                        objectId: item.objectId,
                        stack: root.stack,
                        pageComponent: root.pageComponent
                    })
                }
            }

            Label {
                anchors.centerIn: parent
                visible: listView.count === 0
                text: qsTr("No music services found")
                color: Theme.textTertiary
                font.pixelSize: 13
            }
        }
    }
}
