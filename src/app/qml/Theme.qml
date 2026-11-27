pragma Singleton
import QtQuick

// App-wide color palette. Every color in the QML tree should come from
// here by *semantic role* (what it's for), never by literal value, so a
// whole palette can be swapped at once.
//
//   mode       "system" (follow the OS light/dark setting), "light", "dark"
//   overrides  user-defined palette: { roleName: color, ... } layered on top
//              of whichever base palette mode selects, so a custom theme
//              only needs to name the roles it changes.
//
// Some roles are deliberately the same in both palettes (the "contrast"
// group, closeHover, artworkScrim): they sit on top of album-art-derived
// accent colors or carry fixed platform meaning, and are picked by
// luminance at the call site rather than by theme.
QtObject {
    id: theme

    property string mode: "system"
    property var overrides: ({})

    readonly property bool systemDark: Qt.styleHints.colorScheme === Qt.ColorScheme.Dark
    readonly property bool dark: mode === "dark" || (mode === "system" && systemDark)

    readonly property var lightPalette: ({
        // Surfaces
        windowBackground:      "#EAEAEA",
        surface:               "#FFFFFF",
        surfaceAlt:            "#F5F5F5",
        popupBackground:       "#FFFFFF",

        // Text
        textPrimary:           "#212121",
        textSecondary:         "#757575",
        textTertiary:          "#9E9E9E",
        textChrome:            "#3A3A3A",
        error:                 "#D32F2F",
        positive:              "#4CAF50",

        // Transparent-at-rest controls (icon buttons, back buttons, menu rows)
        hover:                 "#F0F0F0",
        pressed:               "#D0D0D0",

        // Filled neutral buttons / pills
        buttonBackground:      "#F0F0F0",
        buttonHover:           "#E8E8E8",
        buttonPressed:         "#D0D0D0",
        buttonEmphasis:        "#E8E8E8",
        buttonEmphasisHover:   "#D0D0D0",
        buttonEmphasisPressed: "#B8B8B8",
        chipSelected:          "#D0D0D0",
        fieldBackground:       "#F0F0F0",

        // List rows
        rowHover:              "#F5F5F5",
        rowPressed:            "#E8E8E8",
        rowCurrent:            "#E0E0E0",

        // Browse tiles
        tileBackground:        "#E8E8E8",
        tilePressed:           "#DCDCDC",

        // Missing-artwork placeholder
        placeholderBackground: "#BDBDBD",
        placeholderForeground: "#7A7A7A",

        // Lines, strokes, icons, indicators
        divider:               "#E0E0E0",
        strokeStrong:          "#424242",
        iconDefault:           "#424242",
        iconDisabled:          "#D0D0D0",
        statusInactive:        "#BDBDBD",
        statusIdle:            "#616161",
        toggleOff:             "#D0D0D0",
        toggleKnob:            "#FFFFFF",
        selectionRing:         "#3584E4",
        noArtworkAccent:       "#000000",

        // Scrollbar thumb
        scrollbarThumb:        "#D6D6D6",
        scrollbarThumbHover:   "#BDBDBD",
        scrollbarThumbPressed: "#9E9E9E",

        // Translucent ink overlays (hover/press over arbitrary backgrounds)
        hoverOverlay:          Qt.rgba(0, 0, 0, 0.10),
        pressedOverlay:        Qt.rgba(0, 0, 0, 0.20),

        // Shadows (by elevation) and dimming
        shadowCard:            "#1A000000",
        shadowPanel:           "#22000000",
        shadowPopup:           "#33000000",
        shadowWindow:          "#40000000",
        overlayDim:            "#40000000",
        artworkScrim:          "#000000",

        // Window controls (custom title bar)
        windowButtonHover:     "#14000000",
        windowButtonPressed:   "#26000000",
        windowButtonPressedWin:"#D6D6D6",
        closeHover:            "#E81123",
        closePressed:          "#C42B1C",
        onClose:               "#FFFFFF",

        // Contrast inks: chosen per call site by background luminance,
        // NOT by theme (backgrounds may be album-art accent colors).
        inkOnLight:            "#212121",
        inkOnDark:             "#FFFFFF",
        onLightHover:          "#E0E0E0",
        onLightPressed:        "#D0D0D0",
        onDarkHover:           "#FFFFFF33",
        onDarkPressed:         "#FFFFFF55",
        veilOnLight:           Qt.rgba(1, 1, 1, 0.22),
        veilOnDark:            Qt.rgba(0, 0, 0, 0.22)
    })

    readonly property var darkPalette: ({
        windowBackground:      "#121212",
        surface:               "#1E1E1E",
        surfaceAlt:            "#262626",
        popupBackground:       "#2A2A2A",

        textPrimary:           "#EDEDED",
        textSecondary:         "#B0B0B0",
        textTertiary:          "#8A8A8A",
        textChrome:            "#D0D0D0",
        error:                 "#EF5350",
        positive:              "#66BB6A",

        hover:                 "#2E2E2E",
        pressed:               "#3C3C3C",

        buttonBackground:      "#2E2E2E",
        buttonHover:           "#383838",
        buttonPressed:         "#444444",
        buttonEmphasis:        "#333333",
        buttonEmphasisHover:   "#3E3E3E",
        buttonEmphasisPressed: "#4A4A4A",
        chipSelected:          "#4A4A4A",
        fieldBackground:       "#2E2E2E",

        rowHover:              "#262626",
        rowPressed:            "#303030",
        rowCurrent:            "#333333",

        tileBackground:        "#262626",
        tilePressed:           "#303030",

        placeholderBackground: "#3A3A3A",
        placeholderForeground: "#8A8A8A",

        divider:               "#3A3A3A",
        strokeStrong:          "#CFCFCF",
        iconDefault:           "#CFCFCF",
        iconDisabled:          "#555555",
        statusInactive:        "#5E5E5E",
        statusIdle:            "#9E9E9E",
        toggleOff:             "#555555",
        toggleKnob:            "#FFFFFF",
        selectionRing:         "#78AEED",
        noArtworkAccent:       "#E8E8E8",

        scrollbarThumb:        "#4A4A4A",
        scrollbarThumbHover:   "#5E5E5E",
        scrollbarThumbPressed: "#7A7A7A",

        hoverOverlay:          Qt.rgba(1, 1, 1, 0.12),
        pressedOverlay:        Qt.rgba(1, 1, 1, 0.22),

        shadowCard:            "#66000000",
        shadowPanel:           "#80000000",
        shadowPopup:           "#99000000",
        shadowWindow:          "#A0000000",
        overlayDim:            "#80000000",
        artworkScrim:          "#000000",

        windowButtonHover:     "#1FFFFFFF",
        windowButtonPressed:   "#33FFFFFF",
        windowButtonPressedWin:"#3A3A3A",
        closeHover:            "#E81123",
        closePressed:          "#C42B1C",
        onClose:               "#FFFFFF",

        inkOnLight:            "#212121",
        inkOnDark:             "#FFFFFF",
        onLightHover:          "#E0E0E0",
        onLightPressed:        "#D0D0D0",
        onDarkHover:           "#FFFFFF33",
        onDarkPressed:         "#FFFFFF55",
        veilOnLight:           Qt.rgba(1, 1, 1, 0.22),
        veilOnDark:            Qt.rgba(0, 0, 0, 0.22)
    })

    // Monochrome UI icon that sits on a plain themed surface (not on an
    // accent/artwork background -- those pick by luminance instead).
    // Returns resources/icons/<name>.svg in light mode and the matching
    // <name>_light.svg variant in dark mode.
    function icon(name) {
        return Qt.resolvedUrl("../resources/icons/" + name + (dark ? "_light" : "") + ".svg")
    }

    // A zone's album-art accent color, or noArtworkAccent when there is
    // none. ZonePlayer resets accentColor to an invalid QColor when there's
    // no track/art -- which reads as opaque black in QML (alpha 1, rgb 0),
    // so test .valid rather than alpha.
    function artworkAccent(c) {
        return c.valid ? c : noArtworkAccent
    }

    readonly property var palette: Object.assign({}, dark ? darkPalette : lightPalette, overrides)

    // Surfaces
    readonly property color windowBackground: palette.windowBackground
    readonly property color surface: palette.surface
    readonly property color surfaceAlt: palette.surfaceAlt
    readonly property color popupBackground: palette.popupBackground

    // Text
    readonly property color textPrimary: palette.textPrimary
    readonly property color textSecondary: palette.textSecondary
    readonly property color textTertiary: palette.textTertiary
    readonly property color textChrome: palette.textChrome
    readonly property color error: palette.error
    readonly property color positive: palette.positive

    // Transparent-at-rest controls
    readonly property color hover: palette.hover
    readonly property color pressed: palette.pressed

    // Filled buttons / pills
    readonly property color buttonBackground: palette.buttonBackground
    readonly property color buttonHover: palette.buttonHover
    readonly property color buttonPressed: palette.buttonPressed
    readonly property color buttonEmphasis: palette.buttonEmphasis
    readonly property color buttonEmphasisHover: palette.buttonEmphasisHover
    readonly property color buttonEmphasisPressed: palette.buttonEmphasisPressed
    readonly property color chipSelected: palette.chipSelected
    readonly property color fieldBackground: palette.fieldBackground

    // Rows / tiles
    readonly property color rowHover: palette.rowHover
    readonly property color rowPressed: palette.rowPressed
    readonly property color rowCurrent: palette.rowCurrent
    readonly property color tileBackground: palette.tileBackground
    readonly property color tilePressed: palette.tilePressed

    // Placeholder artwork
    readonly property color placeholderBackground: palette.placeholderBackground
    readonly property color placeholderForeground: palette.placeholderForeground

    // Lines, strokes, icons, indicators
    readonly property color divider: palette.divider
    readonly property color strokeStrong: palette.strokeStrong
    readonly property color iconDefault: palette.iconDefault
    readonly property color iconDisabled: palette.iconDisabled
    readonly property color statusInactive: palette.statusInactive
    readonly property color statusIdle: palette.statusIdle
    readonly property color toggleOff: palette.toggleOff
    readonly property color toggleKnob: palette.toggleKnob
    readonly property color selectionRing: palette.selectionRing
    readonly property color noArtworkAccent: palette.noArtworkAccent

    // Scrollbar
    readonly property color scrollbarThumb: palette.scrollbarThumb
    readonly property color scrollbarThumbHover: palette.scrollbarThumbHover
    readonly property color scrollbarThumbPressed: palette.scrollbarThumbPressed

    // Overlays
    readonly property color hoverOverlay: palette.hoverOverlay
    readonly property color pressedOverlay: palette.pressedOverlay

    // Shadows / dimming
    readonly property color shadowCard: palette.shadowCard
    readonly property color shadowPanel: palette.shadowPanel
    readonly property color shadowPopup: palette.shadowPopup
    readonly property color shadowWindow: palette.shadowWindow
    readonly property color overlayDim: palette.overlayDim
    readonly property color artworkScrim: palette.artworkScrim

    // Window controls
    readonly property color windowButtonHover: palette.windowButtonHover
    readonly property color windowButtonPressed: palette.windowButtonPressed
    readonly property color windowButtonPressedWin: palette.windowButtonPressedWin
    readonly property color closeHover: palette.closeHover
    readonly property color closePressed: palette.closePressed
    readonly property color onClose: palette.onClose

    // Contrast inks (selected by background luminance at the call site)
    readonly property color inkOnLight: palette.inkOnLight
    readonly property color inkOnDark: palette.inkOnDark
    readonly property color onLightHover: palette.onLightHover
    readonly property color onLightPressed: palette.onLightPressed
    readonly property color onDarkHover: palette.onDarkHover
    readonly property color onDarkPressed: palette.onDarkPressed
    readonly property color veilOnLight: palette.veilOnLight
    readonly property color veilOnDark: palette.veilOnDark
}
