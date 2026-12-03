import QtQuick
import Qt.labs.platform as Platform

// macOS's native menu bar, with the same settings as the title bar's ☰
// app menu (ThemeSwitcher.qml), as native menus -- Mac apps are expected
// to have these in the menu bar too:
//
//   Room Tunes:  About Room Tunes (moved there by its role), Quit (Qt's own)
//   View:        Zoom In / Zoom Out / Actual Size,
//                Appearance > Follow System / Light / Dark,
//                Theme > Default, each user palette, Open Palettes Folder…
//
// Loaded by Main.qml on macOS only.
Platform.MenuBar {
    id: menuBar

    // Opens the About dialog (Main.qml owns it).
    signal aboutRequested()

    Platform.Menu {
        title: qsTr("View")

        Platform.MenuItem {
            text: qsTr("Zoom In")
            shortcut: StandardKey.ZoomIn
            enabled: appSettings.uiZoom < appSettings.uiZoomMax - 0.05
            onTriggered: appSettings.stepUiZoom(1)
        }
        Platform.MenuItem {
            text: qsTr("Zoom Out")
            shortcut: StandardKey.ZoomOut
            enabled: appSettings.uiZoom > appSettings.uiZoomMin + 0.05
            onTriggered: appSettings.stepUiZoom(-1)
        }
        Platform.MenuItem {
            text: qsTr("Actual Size")
            shortcut: "Ctrl+0"
            onTriggered: appSettings.stepUiZoom(0)
        }

        Platform.MenuSeparator {}

        Platform.Menu {
            title: qsTr("Appearance")

            Platform.MenuItemGroup { id: styleGroup }

            Platform.MenuItem {
                text: qsTr("Follow System")
                checkable: true
                checked: appSettings.themeMode === "system"
                group: styleGroup
                onTriggered: appSettings.themeMode = "system"
            }
            Platform.MenuItem {
                text: qsTr("Light")
                checkable: true
                checked: appSettings.themeMode === "light"
                group: styleGroup
                onTriggered: appSettings.themeMode = "light"
            }
            Platform.MenuItem {
                text: qsTr("Dark")
                checkable: true
                checked: appSettings.themeMode === "dark"
                group: styleGroup
                onTriggered: appSettings.themeMode = "dark"
            }
        }

        Platform.Menu {
            id: themeMenu
            title: qsTr("Theme")

            readonly property string currentPalette: Theme.userPalette ? Theme.userPalette.id : ""

            Platform.MenuItemGroup { id: paletteGroup }

            // Built-in Default, then one item per *.palette file; rebuilt
            // when the palettes folder changes. Inserted above the
            // separator and "Open Palettes Folder…".
            Instantiator {
                model: [{ id: "", name: qsTr("Default") }].concat(paletteStore.palettes)
                delegate: Platform.MenuItem {
                    required property var modelData
                    text: modelData.name
                    checkable: true
                    checked: themeMenu.currentPalette === modelData.id
                    group: paletteGroup
                    onTriggered: appSettings.palette = modelData.id
                }
                onObjectAdded: (index, object) => themeMenu.insertItem(index, object)
                onObjectRemoved: (index, object) => themeMenu.removeItem(object)
            }

            Platform.MenuSeparator {}

            Platform.MenuItem {
                text: qsTr("Open Palettes Folder…")
                onTriggered: Qt.openUrlExternally(paletteStore.directoryUrl)
            }
        }

        // Moved into the application menu by its role.
        Platform.MenuItem {
            text: qsTr("About Room Tunes")
            role: Platform.MenuItem.AboutRole
            onTriggered: menuBar.aboutRequested()
        }
    }
}
