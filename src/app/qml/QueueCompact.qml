import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Compact placeholder for the queue while the narrow zones list is expanded.
Item {
    id: root

    signal expandRequested()
    implicitHeight: 44

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.expandRequested()
    }

    RowLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        height: 32
        spacing: 8

        Label {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            text: qsTr("Queue")
            font.pixelSize: Math.round(18 * UiScale.factor)
            font.weight: Typography.emphasisWeight
            color: Theme.textPrimary
        }

        IconButton {
            iconSource: Theme.icon("triangle_up")
            iconSize: 10
            idleColor: "transparent"
            hoverColor: Theme.buttonHover
            pressedColor: Theme.buttonPressed
            onClicked: root.expandRequested()
        }
    }
}
