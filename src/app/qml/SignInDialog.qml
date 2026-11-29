import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects

// DeviceLink/AppLink sign-in flow for a MusicService that needsSignIn --
// see SmapiService::beginSignIn()/completeSignIn(). Styled to match
// ActionMenu.qml's white rounded-corner-plus-shadow popup look. Opened
// from BrowseListPage.qml's "Sign in required" empty state.
Popup {
    id: dialog

    property var service

    parent: Overlay.overlay
    x: Math.round((parent.width - width) / 2)
    y: Math.round((parent.height - height) / 2)
    width: 320
    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape
    padding: 20

    property string linkCode: ""
    property string regUrl: ""
    property bool showLinkCode: true
    property bool browserOpened: false
    property string errorMessage: ""
    property bool waiting: true

    function restartSignIn() {
        linkCode = ""
        regUrl = ""
        showLinkCode = true
        browserOpened = false
        errorMessage = ""
        waiting = true
        if (service)
            service.beginSignIn()
    }

    onOpened: restartSignIn()

    Connections {
        target: dialog.service
        // service isn't always a SmapiService (e.g. the Sonos Music
        // Library never needs sign-in, so this dialog is instantiated for
        // it too but never opened) -- suppress the "no signal matches"
        // warning for a target that legitimately doesn't have these.
        ignoreUnknownSignals: true

        function onDeviceLinkCodeReady(code, url, showCode) {
            dialog.linkCode = code
            dialog.regUrl = url
            dialog.showLinkCode = showCode
            dialog.waiting = false
            if (dialog.regUrl.length > 0 && !dialog.browserOpened) {
                dialog.browserOpened = Qt.openUrlExternally(dialog.regUrl)
            }
        }

        function onAuthorized() {
            dialog.close()
        }

        function onAuthorizationFailed(message) {
            dialog.errorMessage = message
            dialog.waiting = false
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

        Label {
            Layout.fillWidth: true
            text: qsTr("Sign in to %1").arg(dialog.service ? dialog.service.title : "")
            font.pixelSize: 15
            font.weight: Typography.emphasisWeight
            color: Theme.textPrimary
            wrapMode: Text.WordWrap
        }

        Label {
            Layout.fillWidth: true
            visible: dialog.waiting && !dialog.errorMessage
            text: qsTr("Please wait…")
            color: Theme.textTertiary
            font.pixelSize: 13
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6
            visible: !dialog.waiting && !dialog.errorMessage

            Label {
                Layout.fillWidth: true
                text: dialog.browserOpened
                    ? (dialog.showLinkCode
                        ? qsTr("A browser window has opened. Enter this code there if needed:")
                        : qsTr("A browser window has opened. Finish sign-in there."))
                    : (dialog.showLinkCode
                        ? qsTr("Open the browser and enter this code:")
                        : qsTr("Open the browser to finish sign-in."))
                wrapMode: Text.WordWrap
                font.pixelSize: 13
                color: Theme.textPrimary
            }

            Label {
                Layout.alignment: Qt.AlignHCenter
                visible: dialog.showLinkCode
                text: dialog.linkCode
                font.pixelSize: 22
                font.weight: Typography.emphasisWeight
                color: Theme.textPrimary
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 10

                Item {
                    id: signedInButton
                    implicitWidth: signedInLabel.implicitWidth + 40
                    implicitHeight: signedInLabel.implicitHeight + 16

                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: signedInMouseArea.pressed ? Theme.buttonPressed
                                                         : (signedInMouseArea.containsMouse ? Theme.buttonHover : Theme.buttonBackground)
                    }

                    Text {
                        id: signedInLabel
                        anchors.centerIn: parent
                        text: qsTr("I've signed in")
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                        color: Theme.textPrimary
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }

                    MouseArea {
                        id: signedInMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            dialog.waiting = true
                            dialog.service.completeSignIn(dialog.linkCode)
                        }
                    }
                }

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
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }

                    MouseArea {
                        id: cancelMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (dialog.service)
                                dialog.service.cancelSignIn()
                            dialog.close()
                        }
                    }
                }
            }
        }

        Label {
            Layout.fillWidth: true
            visible: !!dialog.errorMessage
            text: dialog.errorMessage
            color: Theme.error
            font.pixelSize: 13
            wrapMode: Text.WordWrap
        }

        Item {
            id: retryButton
            Layout.alignment: Qt.AlignHCenter
            visible: !!dialog.errorMessage
            implicitWidth: retryLabel.implicitWidth + 40
            implicitHeight: retryLabel.implicitHeight + 16

            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: retryMouseArea.pressed ? Theme.buttonPressed
                                              : (retryMouseArea.containsMouse ? Theme.buttonHover : Theme.buttonBackground)
            }

            Text {
                id: retryLabel
                anchors.centerIn: parent
                text: qsTr("Retry")
                font.pixelSize: 14
                font.weight: Font.DemiBold
                color: Theme.textPrimary
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }

            MouseArea {
                id: retryMouseArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (dialog.service)
                        dialog.service.cancelSignIn()
                    dialog.restartSignIn()
                }
            }
        }
    }
}
