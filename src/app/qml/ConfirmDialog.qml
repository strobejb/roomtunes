import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects

// Small "are you sure?" dialog -- title, message, Cancel and a confirm
// button. destructive: true colours the confirm label as an error, for
// actions that can't be undone (e.g. deleting a Sonos playlist).
Popup {
    id: dialog

    property string title: ""
    property string message: ""
    property string confirmText: qsTr("OK")
    property bool destructive: false

    signal confirmed()

    parent: Overlay.overlay
    x: Math.round((parent.width - width) / 2)
    y: Math.round((parent.height - height) / 2)
    width: 340
    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape
    padding: 20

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
        spacing: 14

        Label {
            Layout.fillWidth: true
            text: dialog.title
            font.pixelSize: 16
            font.weight: Typography.emphasisWeight
            color: Theme.textPrimary
        }

        Label {
            Layout.fillWidth: true
            visible: text.length > 0
            text: dialog.message
            wrapMode: Text.Wrap
            font.pixelSize: 14
            color: Theme.textSecondary
        }

        RowLayout {
            Layout.alignment: Qt.AlignRight
            spacing: 10

            DialogButton {
                text: qsTr("Cancel")
                onClicked: dialog.close()
            }

            DialogButton {
                text: dialog.confirmText
                textColor: dialog.destructive ? Theme.error : Theme.textPrimary
                onClicked: {
                    dialog.close()
                    dialog.confirmed()
                }
            }
        }
    }

    component DialogButton: Item {
        id: button

        property string text: ""
        property color textColor: Theme.textPrimary
        signal clicked()

        implicitWidth: label.implicitWidth + 36
        implicitHeight: label.implicitHeight + 16

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: mouseArea.pressed ? Theme.buttonPressed
                                     : (mouseArea.containsMouse ? Theme.buttonHover : Theme.buttonBackground)
        }

        Text {
            id: label
            anchors.centerIn: parent
            text: button.text
            font.pixelSize: 14
            font.weight: Font.DemiBold
            color: button.textColor
        }

        MouseArea {
            id: mouseArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }
}
