find_package(Qt6 REQUIRED COMPONENTS Quick QuickControls2 Svg GuiPrivate)

qt_standard_project_setup()

if(QT_KNOWN_POLICY_QTP0001)
    qt_policy(SET QTP0001 NEW)
endif()
if(QT_KNOWN_POLICY_QTP0004)
    qt_policy(SET QTP0004 NEW)
endif()

qt_add_executable(RoomTunes
    main.cpp
    version.h
    ui/RoundedImage.h
    ui/RoundedImage.cpp
    ui/ZoomWheelFilter.h
    ui/ZoomWheelFilter.cpp
    desktop/chrome/PlatformChrome.h
    desktop/chrome/PlatformChrome.cpp
    desktop/chrome/WindowsChrome.h
    desktop/chrome/WindowsChrome.cpp
    desktop/zoom/UiZoom.h
    desktop/zoom/UiZoom.cpp
)

target_include_directories(RoomTunes PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}
)

# pragma Singleton inside UiScale.qml isn't enough on its own -- without
# this, qt_add_qml_module registers it as an ordinary (non-singleton)
# type, so a bare "UiScale.factor" reference silently resolves to
# undefined instead of the shared instance.
set_source_files_properties(qml/UiScale.qml qml/BrowseGrid.qml qml/Typography.qml qml/VolumeIcon.qml
    qml/ActionMenuState.qml qml/Theme.qml PROPERTIES
    QT_QML_SINGLETON_TYPE TRUE
)

qt_add_qml_module(RoomTunes
    URI RoomTunes
    VERSION 1.0
    QML_FILES
        qml/Main.qml
        qml/UiScale.qml
        qml/SvgIcon.qml
        qml/ScrollHint.qml
        qml/SectionHeader.qml
        qml/AboutDialog.qml
        qml/BrowseGrid.qml
        qml/Typography.qml
        qml/Theme.qml
        qml/VolumeIcon.qml
        qml/ActionMenuState.qml
        qml/Panel.qml
        qml/EqualizerIcon.qml
        qml/ScrollingText.qml
        qml/ZoneGroupCard.qml
        qml/ZoneGroupList.qml
        qml/ZonesPanel.qml
        qml/ZoneDragGhost.qml
        qml/BusySpinner.qml
        qml/ZoneGroupCompact.qml
        qml/NowPlayingPanel.qml
        qml/NowPlayingWide.qml
        qml/NowPlayingCompact.qml
        qml/NowPlayingArt.qml
        qml/NowPlayingScrubBar.qml
        qml/NowPlayingTransportControls.qml
        qml/NowPlayingVolumeControl.qml
        qml/NowPlayingActionStrip.qml
        qml/NowPlayingContextMenu.qml
        qml/ZoneVolumeControl.qml
        qml/QueuePanel.qml
        qml/NewPlaylistDialog.qml
        qml/SonosPlaylistPicker.qml
        qml/NoticePill.qml
        qml/SonosPlaylistEditPage.qml
        qml/ConfirmDialog.qml
        qml/ZonePickerMenu.qml
        qml/MacMenuBar.qml
        qml/QueueCompact.qml
        qml/MusicServiceRow.qml
        qml/BrowseHome.qml
        qml/BrowseTile.qml
        qml/RecentlyPlayedPage.qml
        qml/AllServicesPage.qml
        qml/BrowseStack.qml
        qml/BrowseListPage.qml
        qml/BrowseHomeSearchPage.qml
        qml/SignInDialog.qml
        qml/SearchIconButton.qml
        qml/IconButton.qml
        qml/PillIconButton.qml
        qml/ActionMenu.qml
        qml/ThemeSwitcher.qml
        qml/TransportIconButton.qml
        qml/TitleBar.qml
        qml/WindowButton.qml
        qml/ResizeBorder.qml
        qml/SlimScrollBar.qml
    RESOURCES
        resources/icons/group.svg
        resources/icons/group_light.svg
        resources/icons/app.png
        resources/icons/skip_previous.svg
        resources/icons/skip_next.svg
        resources/icons/skip_previous_light.svg
        resources/icons/skip_next_light.svg
        resources/icons/search.svg
        resources/icons/search_light.svg
        resources/icons/chevron_left.svg
        resources/icons/chevron_left_light.svg
        resources/icons/chevron_right.svg
        resources/icons/chevron_right_light.svg
        resources/icons/chevron_down.svg
        resources/icons/chevron_down_light.svg
        resources/icons/external_link.svg
        resources/icons/external_link_light.svg
        resources/icons/repeat.svg
        resources/icons/repeat_light.svg
        resources/icons/heart.svg
        resources/icons/heart_light.svg
        resources/icons/heart_outline.svg
        resources/icons/heart_outline_light.svg
        resources/icons/shuffle.svg
        resources/icons/shuffle_light.svg
        resources/icons/volume_0.svg
        resources/icons/volume_0_light.svg
        resources/icons/volume_1.svg
        resources/icons/volume_1_light.svg
        resources/icons/volume_2.svg
        resources/icons/volume_2_light.svg
        resources/icons/volume_x.svg
        resources/icons/volume_x_light.svg
        resources/icons/play.svg
        resources/icons/play_light.svg
        resources/icons/pause.svg
        resources/icons/pause_light.svg
        resources/icons/roomtunes-logo.svg
        resources/icons/house_pause.svg
        resources/icons/settings.svg
        resources/icons/settings_light.svg
        resources/icons/queue_play.svg
        resources/icons/queue_play_light.svg
        resources/icons/drag_handle.svg
        resources/icons/drag_handle_light.svg
        resources/icons/three_dots.svg
        resources/icons/three_dots_light.svg
        resources/icons/three_dots_vertical.svg
        resources/icons/three_dots_vertical_light.svg
        resources/icons/library.svg
        resources/icons/line_in.svg
        resources/icons/tv.svg
        resources/icons/unlink.svg
        resources/icons/unlink_light.svg
        resources/icons/triangle_down.svg
        resources/icons/triangle_down_light.svg
        resources/icons/triangle_up.svg
        resources/icons/triangle_up_light.svg
        resources/icons/window_close_symbolic.svg
        resources/icons/window_close_symbolic_light.svg
        resources/icons/window_maximize_symbolic.svg
        resources/icons/window_maximize_symbolic_light.svg
        resources/icons/window_minimize_symbolic.svg
        resources/icons/window_minimize_symbolic_light.svg
        resources/icons/window_restore_symbolic.svg
        resources/icons/window_restore_symbolic_light.svg
        resources/palettes/catch22.palette
        resources/demo/demo.json
)

# GuiPrivate: UiZoom.cpp sets Qt's high-DPI scale factor at runtime.
target_link_libraries(RoomTunes PRIVATE Qt6::Quick Qt6::QuickControls2 Qt6::Svg Qt6::GuiPrivate roomtunes_core)

if(WIN32)
    target_link_libraries(RoomTunes PRIVATE dwmapi)
    # Embeds resources/icons/app.ico as the compiled .exe's own icon --
    # shown in Explorer, taskbar pins, shortcuts, and (since QML has no
    # writable Window.icon property in this Qt build) the running window's
    # taskbar icon too, which Windows derives from the exe's own resource.
    target_sources(RoomTunes PRIVATE resources/app.rc)
endif()

set_target_properties(RoomTunes PROPERTIES
    WIN32_EXECUTABLE ON
    MACOSX_BUNDLE ON
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}"
)

if(APPLE)
    # App icon: AppIcon.icns built from resources/icons/app.png at build
    # time with macOS's own sips/iconutil, so no .icns is checked in (same
    # idea as the Windows CI job generating app.ico from the PNG).
    set(ROOMTUNES_ICONSET "${CMAKE_CURRENT_BINARY_DIR}/AppIcon.iconset")
    set(ROOMTUNES_ICNS "${CMAKE_CURRENT_BINARY_DIR}/AppIcon.icns")
    set(ROOMTUNES_ICON_PNG "${CMAKE_CURRENT_SOURCE_DIR}/resources/icons/app.png")
    set(_iconset_commands)
    foreach(_size 16 32 128 256 512)
        math(EXPR _size2x "${_size} * 2")
        list(APPEND _iconset_commands
            COMMAND sips -z ${_size} ${_size} "${ROOMTUNES_ICON_PNG}"
                    --out "${ROOMTUNES_ICONSET}/icon_${_size}x${_size}.png"
            COMMAND sips -z ${_size2x} ${_size2x} "${ROOMTUNES_ICON_PNG}"
                    --out "${ROOMTUNES_ICONSET}/icon_${_size}x${_size}@2x.png")
    endforeach()
    add_custom_command(
        OUTPUT "${ROOMTUNES_ICNS}"
        COMMAND ${CMAKE_COMMAND} -E rm -rf "${ROOMTUNES_ICONSET}"
        COMMAND ${CMAKE_COMMAND} -E make_directory "${ROOMTUNES_ICONSET}"
        ${_iconset_commands}
        COMMAND iconutil -c icns "${ROOMTUNES_ICONSET}" -o "${ROOMTUNES_ICNS}"
        DEPENDS "${ROOMTUNES_ICON_PNG}"
        COMMENT "Generating AppIcon.icns"
        VERBATIM
    )
    target_sources(RoomTunes PRIVATE "${ROOMTUNES_ICNS}")
    set_source_files_properties("${ROOMTUNES_ICNS}" PROPERTIES MACOSX_PACKAGE_LOCATION Resources)

    # Custom Info.plist (resources/macos/Info.plist.in) -- mainly for
    # NSLocalNetworkUsageDescription, without which macOS 15+ blocks the
    # SSDP discovery and every speaker request.
    set_target_properties(RoomTunes PROPERTIES
        MACOSX_BUNDLE_INFO_PLIST "${CMAKE_CURRENT_SOURCE_DIR}/resources/macos/Info.plist.in"
        MACOSX_BUNDLE_BUNDLE_NAME "Room Tunes"
        MACOSX_BUNDLE_GUI_IDENTIFIER "net.catch22.roomtunes"
        MACOSX_BUNDLE_ICON_FILE "AppIcon"
        MACOSX_BUNDLE_SHORT_VERSION_STRING "${PROJECT_VERSION}"
        MACOSX_BUNDLE_BUNDLE_VERSION "${PROJECT_VERSION}.${ROOMTUNES_VERSION_BUILD_COUNT}"
        MACOSX_BUNDLE_COPYRIGHT "Copyright James Brown. GPL-3.0-or-later."
    )
endif()

if(UNIX AND NOT APPLE)
    set_target_properties(RoomTunes PROPERTIES OUTPUT_NAME roomtunes)

    include(GNUInstallDirs)
    install(FILES resources/roomtunes.desktop
        DESTINATION ${CMAKE_INSTALL_DATADIR}/applications
    )
    install(FILES resources/roomtunes.metainfo.xml
        DESTINATION ${CMAKE_INSTALL_DATADIR}/metainfo
    )
    install(FILES resources/icons/app.svg
        DESTINATION ${CMAKE_INSTALL_DATADIR}/icons/hicolor/scalable/apps
        RENAME roomtunes.svg
    )
endif()
