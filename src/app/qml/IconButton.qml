import QtQuick

// Small reusable circular-hover icon button for header/corner affordances
// (pause-all, settings) that sit directly on a plain white Panel, alongside
// the existing SearchIconButton -- generic over iconSource since these
// appear in more than one place with different icons, unlike
// SearchIconButton's single hardcoded use.
Item {
    id: button

    property url iconSource: ""
    property int iconSize: 18
    // Default reproduces the plain "transparent until hovered" affordance
    // used elsewhere (settings/pause icons); callers that need a
    // persistently-visible background (e.g. the Queue panel's toolbar,
    // which wants contrast against the panel even at rest) override both.
    property color idleColor: "transparent"
    property color hoverColor: Theme.hover
    property color pressedColor: Theme.pressed
    readonly property bool hovered: mouseArea.containsMouse
    // Shows the hover look while something else is hovered -- e.g. the
    // whole header row a chevron button belongs to (SectionHeader.qml).
    property bool highlighted: false

    signal clicked()
    signal pressed()

    implicitWidth: 32
    implicitHeight: 32

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        antialiasing: true
        color: mouseArea.pressed
            ? button.pressedColor
            : (mouseArea.containsMouse || button.highlighted ? button.hoverColor : button.idleColor)
    }

    SvgIcon {
        anchors.centerIn: parent
        source: button.iconSource
        size: button.iconSize
        smooth: true
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
        onPressed: button.pressed()
    }
}
