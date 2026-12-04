import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects

// GNOME-style About window (after q22's DlgAbout): app icon, name, author
// and a version pill, then cards of link rows -- Website and Licence, then
// the config folder. Opened from the app menu (see TitleBar.qml).
Popup {
    id: dialog

    parent: Overlay.overlay
    x: Math.round((parent.width - width) / 2)
    y: Math.round((parent.height - height) / 2)
    width: 360
    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: 20
    topPadding: 12

    background: Rectangle {
        radius: 12
        color: Theme.popupBackground

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Theme.shadowPopup
            shadowBlur: 0.6
            shadowVerticalOffset: 4
        }
    }

    // One clickable row inside a card: label, optional dimmed value, and
    // an external-link icon. Opens `url` when clicked. The first/last row
    // in a card rounds its hover highlight's outer corners to match the
    // card -- a Rectangle's clip is rectangular, not rounded, so clipping
    // in Card alone would leave square hover corners poking out.
    component LinkRow: Item {
        id: linkRow
        property string label
        property string value
        property url url

        readonly property bool firstInCard: parent && parent.children[0] === linkRow
        readonly property bool lastInCard: parent && parent.children[parent.children.length - 1] === linkRow

        Layout.fillWidth: true
        implicitHeight: 44

        Rectangle {
            anchors.fill: parent
            // Inside the card's 1px border, with the radius reduced to match.
            anchors.topMargin: linkRow.firstInCard ? 1 : 0
            anchors.bottomMargin: linkRow.lastInCard ? 1 : 0
            anchors.leftMargin: 1
            anchors.rightMargin: 1
            topLeftRadius: linkRow.firstInCard ? 9 : 0
            topRightRadius: linkRow.firstInCard ? 9 : 0
            bottomLeftRadius: linkRow.lastInCard ? 9 : 0
            bottomRightRadius: linkRow.lastInCard ? 9 : 0
            color: linkMouse.pressed ? Theme.pressed
                 : linkMouse.containsMouse ? Theme.hover
                 : "transparent"
        }

        Text {
            anchors.left: parent.left
            anchors.leftMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            text: linkRow.label
            font.pixelSize: 14
            color: Theme.textPrimary
        }

        Text {
            anchors.right: linkIcon.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: linkRow.value
            font.pixelSize: 13
            color: Theme.textSecondary
        }

        SvgIcon {
            id: linkIcon
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            source: Theme.icon("external_link")
            size: 14
            opacity: 0.8
        }

        MouseArea {
            id: linkMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Qt.openUrlExternally(linkRow.url)
        }
    }

    // Rounded card grouping rows, with hairline dividers between them
    // (GNOME "boxed list").
    component Card: Rectangle {
        default property alias rows: cardColumn.data

        Layout.fillWidth: true
        implicitHeight: cardColumn.implicitHeight
        radius: 10
        color: Theme.surfaceAlt
        border.width: 1
        border.color: Theme.divider

        ColumnLayout {
            id: cardColumn
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 0
        }
    }

    component CardDivider: Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 1
        color: Theme.divider
    }

    contentItem: ColumnLayout {
        spacing: 0

        IconButton {
            Layout.alignment: Qt.AlignRight
            iconSource: Theme.icon("window_close_symbolic")
            iconSize: 16
            onClicked: dialog.close()
        }

        Image {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 128
            Layout.preferredHeight: 128
            source: "../resources/icons/app.png"
            // A PNG, so the device pixel ratio (which includes the UI
            // zoom) isn't applied to sourceSize for us.
            sourceSize.width: Math.ceil(128 * Screen.devicePixelRatio)
            sourceSize.height: Math.ceil(128 * Screen.devicePixelRatio)
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 14
            text: qsTr("Room Tunes")
            font.pixelSize: 22
            font.weight: Font.Bold
            color: Theme.textPrimary
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 6
            text: "James Brown"
            font.pixelSize: 14
            color: Theme.textSecondary
        }

        // Version pill
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 16
            implicitWidth: versionText.implicitWidth + 24
            implicitHeight: versionText.implicitHeight + 10
            radius: height / 2
            color: Theme.textPrimary

            Text {
                id: versionText
                anchors.centerIn: parent
                text: appVersion
                font.pixelSize: 13
                font.weight: Typography.emphasisWeight
                color: Theme.popupBackground
            }
        }

        Card {
            Layout.topMargin: 24

            LinkRow {
                label: qsTr("Website")
                url: "https://www.catch22.net/projects/roomtunes/"
            }
            CardDivider {}
            LinkRow {
                label: qsTr("Licence")
                value: "GPL-3.0"
                url: "https://www.gnu.org/licenses/gpl-3.0.html"
            }
        }

        Card {
            Layout.topMargin: 10

            LinkRow {
                label: qsTr("Config")
                url: configDirUrl
            }
        }
    }
}
