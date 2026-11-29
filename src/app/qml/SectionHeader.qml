import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// A Browse home section header: title on the left, chevron button on the
// right. The whole row is the click target -- hovering anywhere on it
// highlights the chevron (and shows the pointing-hand cursor), so it's
// clear the title itself leads somewhere, not just the small chevron.
// Disable it (enabled: false) while the section's page can't be opened.
Item {
    id: header

    property string title

    signal clicked()

    Layout.fillWidth: true
    implicitHeight: row.implicitHeight

    // Underneath the row, so the chevron keeps its own hover/press when
    // the pointer is directly on it.
    MouseArea {
        id: headerMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: header.clicked()
    }

    RowLayout {
        id: row
        anchors.fill: parent
        spacing: 4

        Label {
            Layout.fillWidth: true
            text: header.title
            font.pixelSize: 14
            font.weight: Typography.emphasisWeight
            color: Theme.textPrimary
        }

        IconButton {
            iconSource: Theme.icon("chevron_right")
            iconSize: 16
            highlighted: headerMouse.containsMouse
            onClicked: header.clicked()
        }
    }
}
