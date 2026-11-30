import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects

Popup {
    id: dialog

    signal saveRequested(string title)

    parent: Overlay.overlay
    x: Math.round((parent.width - width) / 2)
    y: Math.round((parent.height - height) / 2)
    width: 340
    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape
    padding: 20

    function openFresh() {
        playlistNameField.text = ""
        open()
    }

    onOpened: playlistNameField.forceActiveFocus()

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
            text: qsTr("New Playlist")
            font.pixelSize: 16
            font.weight: Typography.emphasisWeight
            color: Theme.textPrimary
        }

        TextField {
            color: Theme.textPrimary
            placeholderTextColor: Theme.textTertiary
            id: playlistNameField
            Layout.fillWidth: true
            placeholderText: qsTr("Playlist name")
            selectByMouse: true
            font.pixelSize: 14
            leftPadding: 10
            rightPadding: 10
            topPadding: 8
            bottomPadding: 8
            background: Rectangle {
                radius: 6
                color: Theme.fieldBackground
            }
            onAccepted: {
                const title = text.trim()
                if (title.length === 0)
                    return
                dialog.saveRequested(title)
                dialog.close()
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignRight
            spacing: 10

            Item {
                id: cancelButton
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

            Item {
                id: saveButton
                readonly property bool canSave: playlistNameField.text.trim().length > 0
                implicitWidth: saveLabel.implicitWidth + 40
                implicitHeight: saveLabel.implicitHeight + 16
                opacity: canSave ? 1.0 : 0.45

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: saveMouseArea.pressed ? Theme.buttonPressed
                                                 : (saveMouseArea.containsMouse ? Theme.buttonHover : Theme.buttonBackground)
                }

                Text {
                    id: saveLabel
                    anchors.centerIn: parent
                    text: qsTr("Save")
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    color: Theme.textPrimary
                }

                MouseArea {
                    id: saveMouseArea
                    anchors.fill: parent
                    enabled: saveButton.canSave
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        dialog.saveRequested(playlistNameField.text.trim())
                        dialog.close()
                    }
                }
            }
        }
    }
}
