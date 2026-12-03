import QtQuick
import QtQuick.Window
import QtQuick.Layouts

// Custom-drawn title bar: draggable title strip + platform-appropriate
// minimize/maximize/close buttons. Windows keeps its native right-side
// caption layout; the Linux/GNOME-style headerbar keeps a single app/menu
// button on the left and puts window controls on the right.
Item {
    id: titleBar

    property var appWindow // the ApplicationWindow this bar controls
    property string titleText: appWindow ? appWindow.title : ""
    // X (in this item's own coordinates) to center the title text over.
    // Defaults to the title bar's own center; Main.qml overrides this to
    // the Now Playing column's center instead.
    property real centerX: width / 2

    // Header-bar style (menu button on the left, symbolic icons): Linux and
    // macOS. On macOS the native traffic lights sit at the bar's top-left,
    // so the menu button moves right of them (SafeArea reports how much
    // room they take, already in this item's zoomed coordinates; the
    // fallback covers a Qt that reports none) and no window buttons are
    // drawn. The bar is also shorter there, near the native title bar
    // height, so the traffic lights line up with its contents.
    readonly property bool linuxHeaderBar: !PlatformChrome.isWindows
    readonly property var linuxWindowButtons: configuredWindowButtons()
    readonly property int buttonEdgePadding: linuxHeaderBar ? 6 : 0
    readonly property real trafficLightsInset: PlatformChrome.isMac
        ? Math.max(SafeArea.margins.left, 72 / UiScale.zoom) + 4
        : 0

    implicitHeight: PlatformChrome.isMac ? 32 : (linuxHeaderBar ? 46 : 40)

    function glyphFor(name) {
        switch (name) {
        case "minimize": return "─"
        case "maximize": return appWindow && appWindow.visibility === Window.Maximized ? "❑" : "□"
        case "close": return "✕"
        default: return ""
        }
    }

    function isWindowButton(name) {
        return name === "minimize" || name === "maximize" || name === "close"
    }

    function configuredWindowButtons() {
        if (PlatformChrome.isMac)
            return []
        var controls = []
        var configured = PlatformChrome.leftButtons.concat(PlatformChrome.rightButtons)
        for (var i = 0; i < configured.length; ++i) {
            if (isWindowButton(configured[i]) && controls.indexOf(configured[i]) < 0)
                controls.push(configured[i])
        }
        return controls.length > 0 ? controls : ["close"]
    }

    function toggleMaximize() {
        if (!appWindow) return
        appWindow.visibility = (appWindow.visibility === Window.Maximized) ? Window.Windowed : Window.Maximized
    }

    function activate(name) {
        if (!appWindow) return
        switch (name) {
        case "minimize": appWindow.showMinimized(); break
        case "maximize": toggleMaximize(); break
        case "close": appWindow.close(); break
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // App menu button -- opens the app menu (style switcher, zoom,
        // palettes and About; see ThemeSwitcher.qml).
        WindowButton {
            id: menuButton
            Layout.leftMargin: PlatformChrome.isMac ? titleBar.trafficLightsInset : titleBar.buttonEdgePadding
            glyph: "☰"
            glyphPixelSize: titleBar.linuxHeaderBar ? 20 : 11
            linuxHeaderBar: titleBar.linuxHeaderBar
            onClicked: appMenu.open()

            ActionMenu {
                id: appMenu
                x: 0
                y: menuButton.height + 6
                headerComponent: ThemeSwitcher {
                    onAboutRequested: {
                        appMenu.close()
                        aboutDialog.open()
                    }
                }
            }

            AboutDialog {
                id: aboutDialog
            }
        }

        // Repeater delegates directly as RowLayout children (not wrapped in
        // their own nested RowLayout) -- a RowLayout-within-RowLayout
        // wrapper here doesn't reliably pick up its implicit size from
        // Repeater-instantiated children, leaving every button stacked at
        // (0,0) instead of laid out side by side.
        Repeater {
            model: titleBar.linuxHeaderBar ? [] : PlatformChrome.leftButtons
            delegate: WindowButton {
                buttonName: modelData
                appWindow: titleBar.appWindow
                linuxHeaderBar: titleBar.linuxHeaderBar
                glyph: titleBar.glyphFor(modelData)
                danger: modelData === "close"
                onClicked: titleBar.activate(modelData)
            }
        }

        MouseArea {
            id: dragArea
            Layout.fillWidth: true
            Layout.fillHeight: true
            acceptedButtons: Qt.LeftButton

            // Set when startSystemMove() isn't available (it can refuse on
            // macOS): the window is then moved by hand, following the
            // pointer from where it was pressed.
            property bool manualMove: false
            property point pressGlobal
            property point pressWindowPos

            onPressed: (mouse) => {
                manualMove = false
                if (mouse.button !== Qt.LeftButton || !titleBar.appWindow)
                    return
                if (!titleBar.appWindow.startSystemMove()) {
                    manualMove = true
                    pressGlobal = dragArea.mapToGlobal(mouse.x, mouse.y)
                    pressWindowPos = Qt.point(titleBar.appWindow.x, titleBar.appWindow.y)
                }
            }
            onPositionChanged: (mouse) => {
                if (!manualMove || !titleBar.appWindow)
                    return
                var p = dragArea.mapToGlobal(mouse.x, mouse.y)
                titleBar.appWindow.x = pressWindowPos.x + (p.x - pressGlobal.x)
                titleBar.appWindow.y = pressWindowPos.y + (p.y - pressGlobal.y)
            }
            onReleased: manualMove = false
            onCanceled: manualMove = false
            onDoubleClicked: titleBar.toggleMaximize()
        }

        Repeater {
            model: titleBar.linuxHeaderBar ? titleBar.linuxWindowButtons : PlatformChrome.rightButtons
            delegate: WindowButton {
                Layout.rightMargin: titleBar.linuxHeaderBar && index === titleBar.linuxWindowButtons.length - 1
                                    ? titleBar.buttonEdgePadding
                                    : 0
                buttonName: modelData
                appWindow: titleBar.appWindow
                linuxHeaderBar: titleBar.linuxHeaderBar
                glyph: titleBar.glyphFor(modelData)
                danger: modelData === "close"
                onClicked: titleBar.activate(modelData)
            }
        }
    }

    // Centered on titleBar.centerX, not just on dragArea's leftover space
    // or the title bar's own midpoint -- dragArea only spans what's left
    // after the button groups, and the title bar's own midpoint isn't the
    // same as the Now Playing column's midpoint when the side columns are
    // different widths. A plain Text with no MouseArea doesn't intercept
    // drag/click input, so it can sit on top of the RowLayout unattached.
    Text {
        x: titleBar.centerX - width / 2
        anchors.verticalCenter: parent.verticalCenter
        text: titleBar.titleText
        font.pixelSize: 13
        font.weight: Typography.emphasisWeight
        color: Theme.textChrome
        elide: Text.ElideRight
    }
}
