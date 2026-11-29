import QtQuick

// Scroll hints for a scrollable list: a faint round button with an up
// chevron centered at the top of the list, and one with a down chevron
// centered at the bottom. Clicking either scrolls most of a page that way.
//
// Only shown while the pointer is over the list, and only one at a time,
// following the pointer: in the top half the up button shows (if the list
// can scroll up), in the bottom half the down button (if it can scroll
// down). At the very top or bottom, whichever one still works shows
// instead, wherever the pointer is.
//
// Usage -- one line next to the list, anywhere in the same file:
//     ScrollHint { target: listView }
// It reparents itself onto the Flickable (not its contentItem, so it
// doesn't scroll with the content) and covers it, which also takes it out
// of any Layout it was declared in.
Item {
    id: root

    required property Flickable target

    // Treat the last few pixels as "at the end", so a hint doesn't
    // flicker in for a sliver of remaining scroll.
    property real endSlop: 4

    readonly property bool canScrollUp: target
        && target.contentY > target.originY + endSlop
    readonly property bool canScrollDown: target
        && target.contentHeight > target.height
        && target.contentY + target.height
           < target.originY + target.contentHeight - endSlop

    readonly property bool active: hover.hovered && !target.moving
    readonly property bool pointerInTopHalf: hover.point.position.y < height / 2

    // A button under the pointer takes the hover for itself, so the list's
    // HoverHandler reports "not hovered" while it's there. Without these
    // terms the button would fade out, hand hover back to the row beneath,
    // fade back in, and so on -- a flicker loop. So a hovered button stays
    // shown (as long as it can still scroll), and keeps the other hidden.
    readonly property bool showUp: canScrollUp
        && (upButton.hovered
            || (active && !downButton.hovered && (pointerInTopHalf || !canScrollDown)))
    readonly property bool showDown: canScrollDown
        && (downButton.hovered
            || (active && !upButton.hovered && (!pointerInTopHalf || !canScrollUp)))

    parent: target
    anchors.fill: parent
    z: 100

    // Attached to the list itself, not this overlay: a HoverHandler on an
    // item stacked above the rows takes the hover for itself (even with
    // blocking: false, as of Qt 6.10), so every row's hover highlight
    // would stop working. On the Flickable -- the rows' ancestor -- it
    // sees hover after the rows have had theirs. Same geometry as this
    // overlay, so point.position needs no mapping.
    HoverHandler {
        id: hover
        parent: root.target
    }

    NumberAnimation {
        id: scrollAnimation
        target: root.target
        property: "contentY"
        duration: 350
        easing.type: Easing.OutCubic
    }

    function scrollBy(direction) {
        const f = root.target
        const minY = f.originY
        const maxY = f.originY + f.contentHeight - f.height
        scrollAnimation.stop()
        scrollAnimation.from = f.contentY
        scrollAnimation.to = Math.max(minY, Math.min(maxY, f.contentY + direction * f.height * 0.8))
        scrollAnimation.start()
    }

    // Same colors as the Queue panel's round toolbar buttons; faint at
    // rest, fully opaque under the pointer.
    component HintButton: Rectangle {
        id: button
        property bool up: false
        property bool shown: false
        readonly property bool hovered: buttonMouse.containsMouse

        anchors.horizontalCenter: parent.horizontalCenter
        width: 36
        height: 36
        radius: width / 2
        antialiasing: true
        color: buttonMouse.pressed ? Theme.buttonEmphasisPressed
             : buttonMouse.containsMouse ? Theme.buttonEmphasisHover
             : Theme.buttonEmphasis

        opacity: shown ? (buttonMouse.containsMouse ? 1.0 : 0.75) : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation { duration: 180; easing.type: Easing.OutQuad }
        }

        SvgIcon {
            anchors.centerIn: parent
            // The chevron's visual weight sits off-center in its box;
            // nudge it toward the circle's center.
            anchors.verticalCenterOffset: button.up ? -1 : 1
            source: Theme.icon("chevron_down")
            size: 22
            rotation: button.up ? 180 : 0
        }

        MouseArea {
            id: buttonMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.scrollBy(button.up ? -1 : 1)
        }
    }

    HintButton {
        id: upButton
        up: true
        shown: root.showUp
        anchors.top: parent.top
        anchors.topMargin: 10
    }

    HintButton {
        id: downButton
        up: false
        shown: root.showDown
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 10
    }
}
