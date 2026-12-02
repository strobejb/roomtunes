import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes

// App menu content (ActionMenu headerComponent), two GNOME-style pages
// that slide between each other in place:
//
//   main:     style switcher (Follow System / Light / Dark swatch
//             circles), Zoom row ([-] 120% [+], same as Ctrl+wheel /
//             Ctrl+=/-; click the % to reset), "Theme (current) ›",
//             "About", "Quit".
//   palettes: "‹ Theme" back row, then the palette list (built-in
//             Default plus one row per *.palette file from PaletteStore)
//             and "Open Palettes Folder…".
//
// Swatches preview the current palette's light/dark base colors; the
// current choice gets an accent ring plus a small check badge. Picking a
// style or palette writes appSettings.themeMode / appSettings.palette,
// which Main.qml binds into Theme -- so choices apply instantly (the menu
// stays open for comparing) and persist.
Item {
    id: root

    readonly property string currentMode: appSettings.themeMode
    readonly property string currentPalette: Theme.userPalette ? Theme.userPalette.id : ""

    readonly property int swatchSize: 44
    readonly property int ringGap: 3
    readonly property int ringWidth: 2

    readonly property color lightSwatch: Theme.previewLight
    readonly property color darkSwatch: Theme.previewDark

    // "main" or "palettes".
    property string page: "main"
    readonly property bool onPalettes: page === "palettes"

    // The menu owner closes the menu and shows the About dialog.
    signal aboutRequested()

    implicitWidth: Math.max(row.implicitWidth + 24, 220, palettesPage.implicitWidth)
    implicitHeight: onPalettes ? palettesPage.implicitHeight : column.implicitHeight
    clip: true

    // Closing the menu hides this too; always reopen on the main page.
    onVisibleChanged: {
        if (!visible)
            page = "main"
    }

    // A full-width menu row: label on the left, optional dimmed value
    // text, and an optional trailing (or leading) icon.
    component MenuRow: Item {
        id: menuRow
        property string label
        property string value
        property url leadingIcon: ""
        property url trailingIcon: ""
        property bool bold: false
        signal clicked()

        Layout.fillWidth: true
        implicitWidth: rowLabel.implicitWidth + rowValue.implicitWidth + 80
        implicitHeight: 32

        Rectangle {
            anchors.fill: parent
            radius: 6
            color: rowMouse.pressed ? Theme.pressed
                 : rowMouse.containsMouse ? Theme.hover
                 : "transparent"
        }

        SvgIcon {
            id: rowLeading
            visible: menuRow.leadingIcon.toString().length > 0
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            source: menuRow.leadingIcon
            size: 16
        }

        Text {
            id: rowLabel
            anchors.left: rowLeading.visible ? rowLeading.right : parent.left
            anchors.leftMargin: rowLeading.visible ? 8 : 14
            anchors.verticalCenter: parent.verticalCenter
            text: menuRow.label
            font.pixelSize: 13
            font.weight: menuRow.bold ? Typography.emphasisWeight : Font.Normal
            color: Theme.textPrimary
        }

        Text {
            id: rowValue
            anchors.right: rowTrailing.visible ? rowTrailing.left : parent.right
            anchors.rightMargin: rowTrailing.visible ? 6 : 14
            anchors.verticalCenter: parent.verticalCenter
            text: menuRow.value
            font.pixelSize: 13
            color: Theme.textSecondary
        }

        SvgIcon {
            id: rowTrailing
            visible: menuRow.trailingIcon.toString().length > 0
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            source: menuRow.trailingIcon
            size: 16
        }

        MouseArea {
            id: rowMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: menuRow.clicked()
        }
    }

    component MenuDivider: Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 1
        Layout.topMargin: 4
        Layout.bottomMargin: 4
        color: Theme.divider
    }

    function inkFor(c) {
        return Theme.luminance(c) > 0.55 ? Theme.inkOnLight : Theme.inkOnDark
    }

    ColumnLayout {
        id: column
        width: root.width
        x: root.onPalettes ? -root.width : 0
        spacing: 2

        Behavior on x {
            NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
        }

        Item {
            Layout.fillWidth: true
            implicitHeight: row.implicitHeight + 16

            Row {
                id: row
                anchors.centerIn: parent
                spacing: 14

                Repeater {
                    model: [
                        { mode: "system", label: qsTr("Follow System Style") },
                        { mode: "light",  label: qsTr("Light Style") },
                        { mode: "dark",   label: qsTr("Dark Style") }
                    ]

                    delegate: Item {
                        id: option
                        readonly property bool selected: root.currentMode === modelData.mode
                        width: root.swatchSize + 2 * (root.ringGap + root.ringWidth)
                        height: width

                        // Selection / hover ring
                        Rectangle {
                            anchors.fill: parent
                            radius: width / 2
                            color: "transparent"
                            border.width: root.ringWidth
                            border.color: option.selected
                                ? Theme.selectionRing
                                : (mouseArea.containsMouse ? Theme.divider : "transparent")
                            Behavior on border.color { ColorAnimation { duration: 120 } }
                        }

                        // Swatch. "system" is split diagonally: light
                        // top-left, dark bottom-right (an antialiased
                        // half-disc).
                        Rectangle {
                            id: swatch
                            anchors.centerIn: parent
                            width: root.swatchSize
                            height: width
                            radius: width / 2
                            antialiasing: true
                            color: modelData.mode === "dark" ? root.darkSwatch : root.lightSwatch
                        }

                        Shape {
                            visible: modelData.mode === "system"
                            anchors.fill: swatch
                            preferredRendererType: Shape.CurveRenderer

                            ShapePath {
                                id: darkHalf
                                readonly property real r: root.swatchSize / 2
                                readonly property real d: r * Math.SQRT1_2
                                strokeWidth: -1
                                fillColor: root.darkSwatch
                                startX: darkHalf.r + darkHalf.d
                                startY: darkHalf.r - darkHalf.d
                                PathArc {
                                    x: darkHalf.r - darkHalf.d
                                    y: darkHalf.r + darkHalf.d
                                    radiusX: darkHalf.r
                                    radiusY: darkHalf.r
                                    direction: PathArc.Clockwise
                                }
                            }
                        }

                        Rectangle {
                            anchors.fill: swatch
                            radius: width / 2
                            antialiasing: true
                            color: "transparent"
                            border.width: 1
                            border.color: Theme.divider
                        }

                        // Check badge
                        Rectangle {
                            visible: option.selected
                            width: 18
                            height: 18
                            radius: 9
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            color: Theme.selectionRing
                            border.width: 2
                            border.color: Theme.popupBackground

                            Text {
                                anchors.centerIn: parent
                                text: "✓"
                                font.pixelSize: 11
                                font.bold: true
                                color: root.inkFor(Theme.selectionRing)
                            }
                        }

                        MouseArea {
                            id: mouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: appSettings.themeMode = modelData.mode
                        }

                        ToolTip.visible: mouseArea.containsMouse
                        ToolTip.delay: 600
                        ToolTip.text: modelData.label
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            Layout.topMargin: 4
            Layout.bottomMargin: 4
            color: Theme.divider
        }

        // Zoom: [-] 120% [+]. Writes appSettings.uiZoom like Ctrl+wheel,
        // so the whole app (this menu included) rescales live.
        Item {
            id: zoomRow
            Layout.fillWidth: true
            implicitHeight: 36

            readonly property real zoom: appSettings.uiZoom
            // Half a step of slack so floating-point noise never leaves a
            // button enabled at the limit.
            readonly property bool canZoomOut: zoom > appSettings.uiZoomMin + 0.05
            readonly property bool canZoomIn: zoom < appSettings.uiZoomMax - 0.05

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("Zoom")
                font.pixelSize: 13
                color: Theme.textPrimary
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                component ZoomButton: Rectangle {
                    id: zoomButton
                    property alias label: zoomButtonLabel.text
                    property int labelPixelSize: 16
                    property string tip
                    signal clicked()

                    width: 32
                    height: 28
                    radius: 6
                    color: !enabled ? "transparent"
                         : zoomButtonMouse.pressed ? Theme.pressed
                         : zoomButtonMouse.containsMouse ? Theme.hover
                         : "transparent"

                    Text {
                        id: zoomButtonLabel
                        anchors.centerIn: parent
                        font.pixelSize: zoomButton.labelPixelSize
                        color: Theme.textPrimary
                        opacity: zoomButton.enabled ? 1 : 0.35
                    }

                    MouseArea {
                        id: zoomButtonMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: zoomButton.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: zoomButton.clicked()
                    }

                    ToolTip.visible: zoomButtonMouse.containsMouse && tip.length > 0
                    ToolTip.delay: 600
                    ToolTip.text: tip
                }

                ZoomButton {
                    label: "−"
                    enabled: zoomRow.canZoomOut
                    tip: qsTr("Zoom Out (Ctrl+−)")
                    onClicked: appSettings.stepUiZoom(-1)
                }

                ZoomButton {
                    width: 52
                    label: Math.round(zoomRow.zoom * 100) + "%"
                    labelPixelSize: 13
                    tip: qsTr("Reset Zoom (Ctrl+0)")
                    onClicked: appSettings.stepUiZoom(0)
                }

                ZoomButton {
                    label: "+"
                    enabled: zoomRow.canZoomIn
                    tip: qsTr("Zoom In (Ctrl++)")
                    onClicked: appSettings.stepUiZoom(1)
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            Layout.topMargin: 4
            Layout.bottomMargin: 4
            color: Theme.divider
        }

        MenuRow {
            label: qsTr("Theme (%1)").arg(root.currentPalette === ""
                ? qsTr("Default")
                : (Theme.userPalette ? Theme.userPalette.name : ""))
            trailingIcon: Theme.icon("chevron_right")
            onClicked: root.page = "palettes"
        }

        MenuDivider {}

        MenuRow {
            label: qsTr("About Room Tunes")
            onClicked: root.aboutRequested()
        }

        MenuRow {
            label: qsTr("Quit")
            value: qsTr("Ctrl+Q")
            onClicked: Qt.quit()
        }
    }

    ColumnLayout {
        id: palettesPage
        width: root.width
        x: root.onPalettes ? 0 : root.width
        spacing: 2

        Behavior on x {
            NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
        }

        MenuRow {
            label: qsTr("Theme")
            bold: true
            leadingIcon: Theme.icon("chevron_left")
            onClicked: root.page = "main"
        }

        MenuDivider {}

        // Palette rows: built-in Default, then each user palette.
        Repeater {
            model: [{ id: "", name: qsTr("Default") }].concat(paletteStore.palettes)

            delegate: Item {
                id: paletteRow
                readonly property bool selected: root.currentPalette === modelData.id
                // Preview the section the current style would pick.
                readonly property var section: modelData.id === ""
                    ? null
                    : (Theme.styleDark ? (modelData.dark || modelData.light) : (modelData.light || modelData.dark))
                readonly property var sectionBase: section ? Theme.toColor(section.base) : null
                readonly property var sectionHighlight: section ? Theme.toColor(section.highlight) : null
                readonly property color baseColor: sectionBase
                    ? sectionBase
                    : (Theme.styleDark ? Theme.darkPalette.surface : Theme.lightPalette.surface)
                readonly property color highlightColor: sectionHighlight
                    ? sectionHighlight
                    : (Theme.styleDark ? Theme.darkPalette.selectionRing : Theme.lightPalette.selectionRing)

                Layout.fillWidth: true
                implicitHeight: 32

                Rectangle {
                    anchors.fill: parent
                    radius: 6
                    color: paletteMouseArea.pressed
                        ? Theme.pressed
                        : (paletteMouseArea.containsMouse ? Theme.hover : "transparent")
                }

                // Mini swatch: palette base with a highlight dot.
                Rectangle {
                    id: miniSwatch
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: 18
                    height: 18
                    radius: 9
                    antialiasing: true
                    color: paletteRow.baseColor
                    border.width: 1
                    border.color: Theme.divider

                    Rectangle {
                        anchors.centerIn: parent
                        width: 8
                        height: 8
                        radius: 4
                        antialiasing: true
                        color: paletteRow.highlightColor
                    }
                }

                Text {
                    anchors.left: miniSwatch.right
                    anchors.leftMargin: 10
                    anchors.right: check.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.name
                    elide: Text.ElideRight
                    font.pixelSize: 13
                    color: Theme.textPrimary
                }

                Text {
                    id: check
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    text: "✓"
                    font.pixelSize: 13
                    font.bold: true
                    color: Theme.selectionRing
                    opacity: paletteRow.selected ? 1 : 0
                }

                MouseArea {
                    id: paletteMouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: appSettings.palette = modelData.id
                }
            }
        }

        Item {
            Layout.fillWidth: true
            implicitHeight: 32

            Rectangle {
                anchors.fill: parent
                radius: 6
                color: folderMouseArea.pressed
                    ? Theme.pressed
                    : (folderMouseArea.containsMouse ? Theme.hover : "transparent")
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("Open Palettes Folder…")
                font.pixelSize: 13
                color: Theme.textSecondary
            }

            MouseArea {
                id: folderMouseArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Qt.openUrlExternally(paletteStore.directoryUrl)
            }
        }
    }
}
