import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Shapes

ApplicationWindow {
    id: window

    width: 1100
    height: 700
    // Starts hidden: on Windows, main.cpp installs the WM_NCCALCSIZE chrome
    // filter and then shows the window itself, so the native title bar
    // never flashes on screen for a frame before collapsing.
    visible: false
    title: qsTr("Room Tunes")

    // Windows keeps its native frame (DWM draws the rounded corners/shadow/
    // border; WindowsChrome.cpp collapses the title bar visually via
    // WM_NCCALCSIZE). GNOME/KDE have no equivalent, so they go fully
    // frameless and RoomTunes draws its own chrome instead.
    //
    // macOS keeps the native window too -- frame, rounded corners, shadow,
    // edge resizing, the traffic lights and the window title -- but extends
    // the content up under the (transparent) title bar, so the window is
    // one colour top to bottom and TitleBar.qml draws its ☰ button in that
    // strip, at the right (the left is the traffic lights and title).
    flags: PlatformChrome.isWindows
           ? Qt.Window
           : PlatformChrome.isMac
             ? (Qt.Window | Qt.ExpandedClientAreaHint | Qt.NoTitleBarBackgroundHint)
             : (Qt.Window | Qt.FramelessWindowHint)
    color: PlatformChrome.isWindows || PlatformChrome.isMac ? Theme.windowBackground : "transparent"

    // Since Qt 6.9 ApplicationWindow pads its content inside the window's
    // safe area by default. On macOS, with ExpandedClientAreaHint, that's
    // the whole native title bar strip, which pushed TitleBar.qml down
    // below it. The content has to start at the very top.
    topPadding: 0
    leftPadding: 0
    rightPadding: 0
    bottomPadding: 0

    readonly property bool maximizedOrFullScreen:
        visibility === Window.Maximized || visibility === Window.FullScreen

    // KDE's compositor (KWin) doesn't shadow client-side-decorated windows
    // the way GNOME's Mutter does, so only KDE needs an inset transparent
    // margin to self-paint a shadow into (linux-chrome.cpp/shadow-chrome.cpp
    // in qexed). That margin doubles as extra resize-grab area.
    readonly property int shadowMargin: (PlatformChrome.isKde && !maximizedOrFullScreen) ? 10 : 0
    readonly property int contentRadius: (!PlatformChrome.isWindows && !PlatformChrome.isMac && !maximizedOrFullScreen) ? 12 : 0

    // NowPlayingWide's own cap in a very wide window -- past this, its
    // title/artist column would just be mostly empty space next to a
    // short track title, so growth stops here instead (referenced by
    // both nowPlayingColumn's own Layout.maximumWidth below and
    // maxContentWidth's sum).
    readonly property int nowPlayingMaxWidth: 640

    // Total width of the 3-column group once every column has hit its
    // own individual cap (zonesColumn's is implicitly 280, since
    // UiScale.factor never exceeds 1.0) -- the whole RowLayout's own
    // Layout.maximumWidth below, so a very wide window centers the
    // group with grey margins on both sides instead of continuing to
    // stretch it.
    readonly property int maxContentWidth: 280 + nowPlayingMaxWidth + BrowseGrid.maxWidth
                                            + 20 * 2 // RowLayout spacing between the 3 columns

    // Hard floor for the OS-level window resize itself, tight enough to
    // preserve real shrink range but still enough to stop the
    // RowLayout's content from genuinely overflowing the window: without
    // this, dragging narrower than the sum of every visible column's own
    // Layout.minimumWidth just pushes Browse off the window's right edge
    // instead of anything actually resizing further.
    //
    // Only nowPlaying's and browseColumn's own floors -- not
    // zonesColumn's -- since zonesColumn hides itself (see its own
    // visible binding below) once it would otherwise need to shrink to
    // that floor, so the true achievable minimum never actually needs
    // zonesColumn's floor accounted for.
    //
    // Everything except shadowMargin is in zoomed (logical) units -- see
    // zoomRoot below -- so it's multiplied back up to real window pixels.
    minimumWidth: Math.ceil((nowPlaying.minimumCompactWidth + BrowseGrid.minimumColumnWidth
                             + 20 // RowLayout spacing -- one gap, between 2 columns, once Zones is hidden
                             + 20 * 2) // RowLayout Layout.margins (left + right)
                            * UiScale.zoom)
                  + shadowMargin * 2

    // Vertical counterpart of minimumWidth: title bar, Now Playing at its
    // full preferred height, the compact zone picker (only once Zones has
    // folded away) and the Queue at its own Layout.minimumHeight. Never
    // binds at 100% zoom in practice (it comes to roughly 520-590px), but
    // zooming in makes it grow, so the window gets taller instead of the
    // Queue being pushed off the bottom edge. Uses the collapsed compact
    // picker height (44), not its live one, so expanding it can't resize
    // the window.
    minimumHeight: Math.ceil((titleBar.implicitHeight
                              + 20 * 2 // contentRow Layout.margins (top + bottom)
                              + nowPlaying.preferredHeight
                              + (zonesColumn.visible ? 0 : 44 + 20) // compact zone picker + its spacing
                              + 20 // spacing above the Queue
                              + queuePanel.Layout.minimumHeight)
                             * UiScale.zoom)
                   + shadowMargin * 2

    property var selectedZone: null
    property bool compactZonesExpanded: false
    property bool userSelectedZone: false

    function setSelectedZone(zone, persist) {
        const coordinator = groupsModel.canonicalCoordinator(zone)
        window.selectedZone = coordinator
        if (persist && coordinator)
            appSettings.lastSelectedZoneUdn = coordinator.udn
    }

    function restoreSelectedZone() {
        if (window.userSelectedZone)
            return

        const lastUdn = appSettings.lastSelectedZoneUdn
        if (lastUdn.length > 0
                && (!window.selectedZone || window.selectedZone.udn !== lastUdn)) {
            const restored = groupsModel.coordinatorByUdn(lastUdn)
            if (restored) {
                window.setSelectedZone(restored, false)
                return
            }
        }

        if (!window.selectedZone)
            window.setSelectedZone(groupsModel.firstCoordinator(), false)
    }

    function reconcileSelectedZone() {
        if (!window.selectedZone) {
            window.restoreSelectedZone()
            return
        }

        const coordinator = groupsModel.canonicalCoordinator(window.selectedZone)
        if (coordinator !== window.selectedZone)
            window.setSelectedZone(coordinator, false)

        if (!window.userSelectedZone)
            window.restoreSelectedZone()
    }

    function chooseZone(zone) {
        window.userSelectedZone = true
        window.setSelectedZone(zone, true)
    }

    // Drives UiScale.factor (Zones column width + headline text) and
    // BrowseGrid.factor (Browse column width + tile grid column count)
    // as the window narrows -- see UiScale.qml for why NowPlaying and
    // everything else is excluded.
    //
    // TEMPORARILY a direct Binding instead of a debounced Timer, to A/B
    // whether debouncing is still worth it now that both UiScale and
    // BrowseGrid hang off the same signal -- a live drag-resize fires
    // window.width changes dozens of times a second, and each one
    // re-triggers font relayout across every headline Text *and* a
    // GridLayout reflow across every visible BrowseTile, not just
    // zonesColumn's own RowLayout pass. If this turns out to feel
    // sluggish again, reintroduce a Timer here: restart it from an
    // onWidthChanged handler and only write windowWidth to both
    // singletons once it fires, instead of writing directly below.
    //
    // window.width is in zoomed units (the zoom is part of the device pixel
    // ratio -- see UiZoom.h), so it's multiplied back up: zooming in
    // shouldn't also shrink the headline text back down.
    Binding {
        target: UiScale
        property: "windowWidth"
        value: window.width * appSettings.uiZoom
    }

    // Unlike UiScale.windowWidth above, Browse sizes from the zoomed width:
    // zooming in leaves room for fewer tiles across.
    Binding {
        target: BrowseGrid
        property: "windowWidth"
        value: window.width / UiScale.zoom
    }

    // Whole-UI zoom: applied by UiZoom.cpp as the window's device pixel
    // ratio, so UiScale.zoom stays 1 and the zoom transforms below (zoomRoot,
    // the overlay, the drag layer) are no-ops.
    Binding {
        target: UiScale
        property: "devicePixelRatio"
        value: window.Screen.devicePixelRatio
    }

    // Popups/menus/dialogs live in the window's overlay layer, outside
    // zoomRoot, so it gets the same logical-size-then-scale treatment.
    //
    // Its size can't be a plain Binding: ApplicationWindow itself resets
    // the overlay to the real window size on every resize, and depending
    // on ordering that can land after the Binding's own update -- leaving
    // the overlay unzoomed, so centered dialogs (About, Sign In, New
    // Playlist) sit off-center and run off the window. Re-assert it
    // whenever anything (including that reset) changes it instead.
    function syncOverlaySize() {
        const overlay = window.Overlay.overlay
        const w = window.width / UiScale.zoom
        const h = window.height / UiScale.zoom
        if (overlay.width !== w)
            overlay.width = w
        if (overlay.height !== h)
            overlay.height = h
    }
    onWidthChanged: syncOverlaySize()
    onHeightChanged: syncOverlaySize()
    Connections {
        target: UiScale
        function onZoomChanged() { window.syncOverlaySize() }
    }
    Connections {
        target: window.Overlay.overlay
        function onWidthChanged() { window.syncOverlaySize() }
        function onHeightChanged() { window.syncOverlaySize() }
    }
    Binding {
        target: window.Overlay.overlay
        property: "transformOrigin"
        value: Item.TopLeft
    }
    Binding {
        target: window.Overlay.overlay
        property: "scale"
        value: UiScale.zoom
    }

    Shortcut {
        sequences: [StandardKey.ZoomIn, "Ctrl+="]
        onActivated: appSettings.stepUiZoom(1)
    }
    Shortcut {
        sequences: [StandardKey.ZoomOut]
        onActivated: appSettings.stepUiZoom(-1)
    }
    // macOS: the native menu bar too (About, Quit, and a View menu with
    // the same settings as TitleBar's ☰ menu), as Mac apps are expected
    // to have.
    Loader {
        active: PlatformChrome.isMac
        sourceComponent: MacMenuBar {
            onAboutRequested: macAboutDialog.open()
        }
        // Set here, not as "window: window" in the component above --
        // there "window" would be the menu bar's own property.
        onLoaded: item.window = window
    }
    AboutDialog {
        id: macAboutDialog
    }

    Shortcut {
        sequence: "Ctrl+Q"
        context: Qt.ApplicationShortcut
        onActivated: Qt.quit()
    }
    Shortcut {
        sequence: "Ctrl+0"
        onActivated: appSettings.stepUiZoom(0)
    }

    // A network change (see Household::onNetworkChanged) destroys every
    // known ZonePlayer, including whichever one is currently selected --
    // dropped here *before* that happens (aboutToResetZones fires ahead of
    // the actual teardown) rather than left to become a stale reference.
    Connections {
        target: household
        function onAboutToResetZones() {
            window.selectedZone = null
            window.userSelectedZone = false
        }
    }

    Connections {
        target: groupsModel
        function onModelReset() {
            window.reconcileSelectedZone()
        }
    }

    Component.onCompleted: {
        restoreSelectedZone()
        syncOverlaySize()
    }

    // Drives the window-wide dim behind an open ActionMenu (see
    // overlayDim below) -- ActionMenuState is incremented by every
    // ActionMenu instance, so row menus and panel-header menus dim the
    // window consistently without each caller wiring itself into Main.
    readonly property bool anyActionMenuOpen: ActionMenuState.openCount > 0

    // Persisted light/dark/system choice (app menu's ThemeSwitcher) drives
    // the Theme singleton's palette selection.
    Binding {
        target: Theme
        property: "mode"
        value: appSettings.themeMode
    }
    Binding {
        target: Theme
        property: "palettes"
        value: paletteStore.palettes
    }
    Binding {
        target: Theme
        property: "paletteId"
        value: appSettings.palette
    }

    onSelectedZoneChanged: {
        if (selectedZone) {
            selectedZone.refreshTransportState()
            selectedZone.refreshVolume()
            selectedZone.refreshMute()
        }
        queueModel.zone = selectedZone
    }

    Item {
        anchors.fill: parent

        // Sits above zonesColumn (and everything else) so the zone
        // group-drag ghost (see sharedDragGhost below) isn't clipped by
        // ZonesPanel's own card list the moment it moves outside
        // whichever card started the drag.
        Item {
            id: dragOverlayLayer
            // Zoomed like zoomRoot, so the ghost matches the card it was
            // lifted from.
            width: parent.width / UiScale.zoom
            height: parent.height / UiScale.zoom
            scale: UiScale.zoom
            transformOrigin: Item.TopLeft
            z: 9999

            // Shared by every ZoneGroupCard (via ZonesPanel/ZoneGroupList)
            // -- see ZoneDragGhost.qml's own comment for why this is one
            // statically-declared item passed down to every card, rather
            // than each card owning (and dynamically reparenting into
            // this layer) its own.
            ZoneDragGhost {
                id: sharedDragGhost
            }
        }

        Rectangle {
            id: background
            anchors.fill: parent
            anchors.margins: window.shadowMargin
            radius: window.contentRadius
            color: Theme.windowBackground
            clip: true

            layer.enabled: PlatformChrome.isKde && !window.maximizedOrFullScreen
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: Theme.shadowWindow
                shadowBlur: 0.7
                shadowVerticalOffset: 3
            }

            // The whole-UI zoom (UiScale.zoom): content is laid out at the
            // background's size divided by the zoom, then drawn scaled back
            // up to fill it. Everything inside lays out against that
            // smaller logical size -- that's what reflows the columns.
            // background itself (shadow, rounded corners), the resize
            // border and the menu dim stay at real window pixels.
            Item {
                id: zoomRoot
                width: parent.width / UiScale.zoom
                height: parent.height / UiScale.zoom
                scale: UiScale.zoom
                transformOrigin: Item.TopLeft

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 0

                    TitleBar {
                        id: titleBar
                        Layout.fillWidth: true
                        appWindow: window
                        // In the 3-column layout, center over Now Playing. Once
                        // Zones folds away for the compact 2-column layout, use
                        // the window midpoint instead.
                        // Keep ancestor position changes explicit here:
                        // mapToItem() returns the right coordinate, but the
                        // binding does not reliably re-run when the capped
                        // content row is re-centered in a very wide window.
                        centerX: !zonesColumn.visible
                                 ? width / 2
                                 : contentRow.x - titleBar.x
                                   + nowPlayingColumn.x + nowPlayingColumn.width / 2
                    }

                    RowLayout {
                        id: contentRow
                        // Keep the inter-column gaps fixed. Browse snaps to
                        // fixed tile-column widths, so the row itself must cap
                        // to the actual visible column sum; otherwise leftover
                        // width can sit inside the RowLayout and read as a
                        // growing gap between Now Playing and Browse.
                        Layout.fillWidth: true
                        Layout.maximumWidth: resolvedContentWidth
                        Layout.alignment: Qt.AlignHCenter
                        Layout.fillHeight: true
                        Layout.margins: 20
                        spacing: 20
                        readonly property int outerMargins: 40
                        readonly property int zonesPreferredWidth: Math.round(280 * UiScale.factor)
                        readonly property int visibleGapWidth: zonesColumn.visible ? spacing * 2 : spacing
                        readonly property int compactBrowsePreferredWidth:
                            zoomRoot.width - outerMargins - spacing - nowPlaying.minimumCompactWidth
                            >= BrowseGrid.outerWidthFor(4)
                                ? BrowseGrid.outerWidthFor(4)
                                : BrowseGrid.minimumColumnWidth
                        readonly property int browsePreferredWidth:
                            zonesColumn.visible ? BrowseGrid.idealWidth : compactBrowsePreferredWidth
                        readonly property int availableNowPlayingWidth:
                            zoomRoot.width - outerMargins - visibleGapWidth
                            - (zonesColumn.visible ? zonesPreferredWidth : 0)
                            - browsePreferredWidth
                        readonly property int nowPlayingPreferredWidth:
                            Math.min(window.nowPlayingMaxWidth,
                                     Math.max(nowPlaying.minimumCompactWidth, availableNowPlayingWidth))
                        readonly property int resolvedContentWidth:
                            (zonesColumn.visible ? zonesPreferredWidth + spacing : 0)
                            + nowPlayingPreferredWidth + spacing + browsePreferredWidth
                        readonly property int wideLayoutRequiredWidth:
                            zonesPreferredWidth + nowPlaying.minimumCompactWidth + BrowseGrid.minimumColumnWidth
                            + 40 // two inter-column gaps while Zones is visible
                            + outerMargins

                        // Plain Item (not a Layout type) so Layout.preferredWidth actually
                        // sticks -- a ColumnLayout used directly as the RowLayout-managed,
                        // width-constrained item doesn't reliably hold that width.
                        Item {
                            id: zonesColumn
                            Layout.preferredWidth: Math.round(280 * UiScale.factor)
                            Layout.fillHeight: true
                            clip: true
                            // Hide as soon as the full three-column layout no
                            // longer fits inside the window's real content width.
                            // Checking only UiScale.factor let the wide layout
                            // persist a little too long, so Browse got clipped on
                            // the right and lost its gutter before compact mode
                            // took over.
                            visible: zoomRoot.width >= parent.wideLayoutRequiredWidth
                            onVisibleChanged: {
                                if (visible)
                                    window.compactZonesExpanded = false
                            }

                            ZonesPanel {
                                id: zonesPanel
                                anchors.fill: parent
                                dragGhost: sharedDragGhost
                                selectedZone: window.selectedZone
                                onZoneSelected: (zone) => window.chooseZone(zone)
                            }
                        }

                        // Same Item-not-Layout pattern as zonesColumn above.
                        Item {
                            id: nowPlayingColumn
                            Layout.preferredWidth: contentRow.nowPlayingPreferredWidth
                            Layout.fillHeight: true
                            // Protects NowPlayingCompact's transport controls
                            // from shrinking past nowPlaying.compactSizeFloor
                            // -- see NowPlayingPanel.qml's minimumCompactWidth.
                            // zonesColumn absorbs the squeeze instead once
                            // this floor is reached.
                            Layout.minimumWidth: nowPlaying.minimumCompactWidth
                            // See window.nowPlayingMaxWidth's own comment.
                            Layout.maximumWidth: window.nowPlayingMaxWidth

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 20

                                // Sized to its own content, not fillHeight -- a ColumnLayout
                                // much taller than its content, with no child marked
                                // fillHeight, still spreads the surplus across children and
                                // centers each one in its (inflated) cell rather than
                                // packing at the top. "Up Next" is the one that should
                                // reasonably grow (it'll hold a variable-length list).
                                Panel {
                                    Layout.fillWidth: true
                                    // NowPlayingPanel.qml's own preferredHeight,
                                    // not a flat constant -- its narrow-panel
                                    // layout (NowPlayingCompact.qml) needs more
                                    // vertical room than the normal 280px to
                                    // show its transport controls without
                                    // clipping them, unlike the side-by-side
                                    // NowPlayingWide.qml arrangement that 280px
                                    // was originally sized around.
                                    Layout.preferredHeight: nowPlaying.preferredHeight
                                    color: nowPlaying.panelBackgroundColor

                                    NowPlayingPanel {
                                        id: nowPlaying
                                        anchors.fill: parent
                                        zone: window.selectedZone
                                    }
                                }

                                // Stands in for zonesColumn's full list once
                                // that's hidden (see its own visible binding)
                                // -- just enough to see/change which zone
                                // Now Playing and Queue below refer to,
                                // without needing the room back that a full
                                // list display would take.
                                ZoneGroupCompact {
                                    id: zoneCompact
                                    Layout.fillWidth: true
                                    Layout.fillHeight: window.compactZonesExpanded
                                    Layout.preferredHeight: window.compactZonesExpanded
                                        ? Math.max(180, nowPlayingColumn.height
                                                    - nowPlaying.preferredHeight
                                                    - compactQueuePanel.Layout.preferredHeight
                                                    - 40)
                                        : implicitHeight
                                    visible: !zonesColumn.visible
                                    expanded: window.compactZonesExpanded
                                    dragGhost: sharedDragGhost
                                    selectedZone: window.selectedZone
                                    onZoneSelected: (zone) => {
                                        window.chooseZone(zone)
                                        window.compactZonesExpanded = false
                                    }
                                    onExpandRequested: window.compactZonesExpanded = !window.compactZonesExpanded

                                    Behavior on Layout.preferredHeight {
                                        NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
                                    }
                                }

                                Panel {
                                    id: queuePanel
                                    Layout.fillWidth: true
                                    Layout.fillHeight: !window.compactZonesExpanded
                                    Layout.minimumHeight: 140
                                    visible: !window.compactZonesExpanded

                                    QueuePanel {
                                        anchors.fill: parent
                                        queue: queueModel
                                    }
                                }

                                Panel {
                                    id: compactQueuePanel
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 44
                                    visible: window.compactZonesExpanded
                                    radius: height / 2

                                    QueueCompact {
                                        anchors.fill: parent
                                        onExpandRequested: window.compactZonesExpanded = false
                                    }
                                }
                            }
                        }

                        // Same Item-not-Layout pattern as zonesColumn above.
                        // Unlike zonesColumn (which only ever shrinks from its
                        // 280 baseline), this can also grow past its own 320
                        // baseline in a wide window -- see BrowseGrid.qml for
                        // why a tile grid benefits from that where a room list
                        // doesn't.
                        Item {
                            id: browseColumn
                            Layout.preferredWidth: contentRow.browsePreferredWidth
                            Layout.minimumWidth: BrowseGrid.minimumColumnWidth
                            Layout.maximumWidth: contentRow.browsePreferredWidth
                            Layout.fillHeight: true

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 12

                                Panel {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true

                                    // Each page owns its own header (title +
                                    // back button + search icon, see
                                    // BrowseStack.qml/BrowseListPage.qml) so the
                                    // whole header slides in/out with the page
                                    // beneath it, rather than staying fixed
                                    // above a separately-animated list.
                                    BrowseStack {
                                        id: browseStack
                                        anchors.fill: parent
                                        anchors.topMargin: 20
                                        anchors.bottomMargin: 20
                                        anchors.leftMargin: 15
                                        anchors.rightMargin: 15
                                        zone: window.selectedZone
                                        onZoneChosen: (zone) => window.chooseZone(zone)
                                    }
                                }

                                // Reclaims, below the panel, exactly the height
                                // the Zones panel's own header row (pause/
                                // settings icons) takes up above its list --
                                // same icon row height, same spacing before/
                                // after -- so the settings icon here sits
                                // "under" the Browse panel rather than
                                // overlapping its content.
                                Item {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: zonesPanel.headerHeight

                                    IconButton {
                                        id: browseSettingsButton
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        iconSource: Theme.icon("settings")
                                        onPressed: browseSettingsMenu.open()
                                    }

                                    // Opens upward (not downward, like the
                                    // Zones one) -- this button sits right at
                                    // the bottom of the window, so a
                                    // downward-opening menu would run off the
                                    // bottom edge. Still right-aligned to the
                                    // button for the same clipping reason.
                                    ActionMenu {
                                        id: browseSettingsMenu
                                        parent: browseSettingsButton
                                        x: browseSettingsButton.width - width
                                        y: -height - 6
                                        items: [qsTr("Add new service")]
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // Window-wide dim behind an open ActionMenu. ActionMenu suppresses
        // QQC2's own modal overlay, so this is the only dimming that
        // renders; the short delay keeps quick menu flicks from flashing
        // the whole app.
        Rectangle {
            id: overlayDim
            anchors.fill: parent
            color: Theme.overlayDim
            opacity: 0
            visible: opacity > 0 || window.anyActionMenuOpen

            state: window.anyActionMenuOpen ? "shown" : "hidden"
            states: [
                State {
                    name: "shown"
                    PropertyChanges {
                        target: overlayDim
                        opacity: 1
                    }
                },
                State {
                    name: "hidden"
                    PropertyChanges {
                        target: overlayDim
                        opacity: 0
                    }
                }
            ]
            transitions: [
                Transition {
                    from: "hidden"
                    to: "shown"
                    SequentialAnimation {
                        PauseAnimation { duration: 160 }
                        NumberAnimation { property: "opacity"; duration: 460; easing.type: Easing.OutQuad }
                    }
                },
                Transition {
                    from: "shown"
                    to: "hidden"
                    NumberAnimation { property: "opacity"; duration: 320; easing.type: Easing.InOutQuad }
                }
            ]
        }

        NoticePill {
            id: noticePill
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 24
            z: 10000
        }

        Connections {
            target: window.selectedZone
            ignoreUnknownSignals: true

            function onNoticePosted(text, isError) {
                noticePill.show(text, isError)
            }
        }

        ResizeBorder {
            appWindow: window
            // No point grabbing for a resize on a maximized/full-screen window.
            // macOS's native frame does its own edge resizing (and
            // startSystemResize isn't supported there).
            enabled: !window.maximizedOrFullScreen && !PlatformChrome.isMac
            visible: enabled
        }
    }
}
