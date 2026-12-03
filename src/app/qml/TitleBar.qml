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

    // Header-bar style (menu button, symbolic icons): Linux and macOS.
    // On macOS this bar sits in the native title bar's (transparent)
    // strip: the traffic lights and the window title are macOS's own, at
    // the top-left, so no window buttons or title are drawn here and the
    // menu button moves to the right-hand end. The bar is also shorter
    // there, near the native title bar height, so it lines up with them.
    readonly property bool linuxHeaderBar: !PlatformChrome.isWindows
    readonly property var linuxWindowButtons: configuredWindowButtons()
    readonly property int buttonEdgePadding: linuxHeaderBar ? 6 : 0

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
        // palettes and About; see ThemeSwitcher.qml). At the left, except
        // on macOS: macMenuButton below.
        WindowButton {
            id: menuButton
            visible: !PlatformChrome.isMac
            Layout.leftMargin: titleBar.buttonEdgePadding
            glyph: "☰"
            glyphPixelSize: titleBar.linuxHeaderBar ? 20 : 11
            linuxHeaderBar: titleBar.linuxHeaderBar
            onClicked: appMenu.open()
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

            // Set when startSystemMove() isn't available: the window is
            // then moved by hand, following the pointer from where it was
            // pressed.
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

        // macOS: the app menu button at the right-hand end -- the left is
        // taken by the traffic lights and macOS's own window title.
        WindowButton {
            id: macMenuButton
            visible: PlatformChrome.isMac
            Layout.rightMargin: 8
            glyph: "☰"
            glyphPixelSize: 20
            linuxHeaderBar: true
            onClicked: appMenu.open()
        }
    }

    // The app menu, opened by whichever menu button is showing. Below that
    // button, and lined up with its outer edge so it stays in the window:
    // left-aligned under the left button, right-aligned under macOS's.
    ActionMenu {
        id: appMenu
        parent: PlatformChrome.isMac ? macMenuButton : menuButton
        x: PlatformChrome.isMac ? parent.width - width : 0
        y: parent.height + 6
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

    // Centered on titleBar.centerX, not just on dragArea's leftover space
    // or the title bar's own midpoint -- dragArea only spans what's left
    // after the button groups, and the title bar's own midpoint isn't the
    // same as the Now Playing column's midpoint when the side columns are
    // different widths. A plain Text with no MouseArea doesn't intercept
    // drag/click input, so it can sit on top of the RowLayout unattached.
    // Not on macOS, which draws its own window title.
    Text {
        visible: !PlatformChrome.isMac
        x: titleBar.centerX - width / 2
        anchors.verticalCenter: parent.verticalCenter
        text: titleBar.titleText
        font.pixelSize: 13
        font.weight: Typography.emphasisWeight
        color: Theme.textChrome
        elide: Text.ElideRight
    }
}
