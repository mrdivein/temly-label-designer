pragma Singleton
import QtQuick

// Design tokens. One set of components; light/dark is only a different palette (Theme.dark).
//
// Colour roles — each colour means one thing everywhere, so it can be read at a glance:
//   indigo (accent)  = what you are editing: selection, focus, active tab, Save
//   green  (print)   = printing: the "In tem" button, printer status
//   violet (data)    = data from Excel / Google Sheet: {{fields}}, row navigator, data badge
//   amber  (warning) = unsaved changes, cautions
//   red    (danger)  = delete, "Không in"
// Everything else is neutral grey, with text kept at WCAG AA contrast or better.
QtObject {
    id: t
    property bool dark: false

    // ---- spacing (4 px grid) ----
    readonly property int s1: 4
    readonly property int s2: 8
    readonly property int s3: 12
    readonly property int s4: 16
    readonly property int s5: 24
    readonly property int s6: 32

    // ---- shape ----
    readonly property int radiusSm: 6
    readonly property int radiusMd: 8
    readonly property int radiusLg: 12
    readonly property int radiusXl: 16
    readonly property int controlH: 32          // standard control height
    readonly property int controlHSm: 26
    readonly property int controlHLg: 40        // the main print button

    // ---- type ----
    // Windows 11 ships "Segoe UI Variable" (the modern optical-size cut); fall back to Segoe UI, then the system font.
    readonly property string fontFamily: Qt.fontFamilies().indexOf("Segoe UI Variable Text") >= 0 ? "Segoe UI Variable Text"
                                       : Qt.platform.os === "windows" ? "Segoe UI" : Qt.application.font.family
    readonly property string monoFamily: Qt.platform.os === "osx" ? "Menlo" : "Consolas"
    // Shortcuts written the way the system writes them: "Ctrl+Shift+S" is ⇧⌘S on a Mac.
    function keys(text) { return Qt.platform.os === "osx" ? text.replace(/Ctrl\+Shift\+/g, "⇧⌘").replace(/Ctrl\+/g, "⌘") : text }
    readonly property int fsXs: 11
    readonly property int fsSm: 12
    readonly property int fsBase: 13
    readonly property int fsMd: 14
    readonly property int fsLg: 16
    readonly property int fsXl: 20

    // ---- motion ----
    readonly property int dFast: 120
    readonly property int dBase: 180
    readonly property int dSlow: 240
    readonly property int easing: Easing.OutCubic

    // ---- bars ----
    readonly property int appBarH: 52
    readonly property int toolBarH: 46
    readonly property int statusBarH: 30

    // ---- neutrals ----
    readonly property color bg:          dark ? "#0f1115" : "#f3f4f7"   // window chrome (bars)
    readonly property color surface:     dark ? "#171a20" : "#ffffff"   // panels, fields
    readonly property color surfaceAlt:  dark ? "#1d2128" : "#f7f8fa"   // subtle fills, segmented controls
    readonly property color canvas:      dark ? "#0a0c10" : "#e4e7ec"   // design workspace: darker so the white label stands out
    readonly property color canvasDot:   dark ? "#1c2029" : "#d2d6de"   // dot grid on the workspace
    readonly property color border:      dark ? "#272b34" : "#e3e6eb"   // hairlines between areas
    readonly property color borderStrong:dark ? "#414855" : "#c3c9d3"   // input outlines, outlined buttons
    readonly property color text:        dark ? "#f2f4f7" : "#101828"
    readonly property color textMuted:   dark ? "#c2c8d2" : "#3d4757"   // labels (≈ 9:1 on white)
    readonly property color textFaint:   dark ? "#8b94a3" : "#667085"   // hints, units (≈ 4.8:1 on white)
    readonly property color hover:       dark ? "#232731" : "#eef0f4"
    readonly property color pressed:     dark ? "#2c313c" : "#e2e5eb"
    readonly property color disabledFg:  dark ? "#565f6e" : "#a6adb9"

    // ---- blue: editing / selection ----
    readonly property color accent:      dark ? "#8b93ff" : "#4f5bf0"   // the Temly indigo (logo, README)
    readonly property color accentHover: dark ? "#a3a9ff" : "#4048dc"
    readonly property color accentPressed:dark ? "#747dfa" : "#3539c2"
    readonly property color accentText:  dark ? "#0b0d2e" : "#ffffff"   // not "onAccent": QML takes on<Property> for a handler of `accent` and it reads as black
    readonly property color accentSoft:  dark ? "#1f2350" : "#eef0ff"
    readonly property color selected:    dark ? "#272c63" : "#e1e4ff"

    // ---- green: printing ----
    readonly property color printColor:      dark ? "#3fcf86" : "#15803d"
    readonly property color printHover:  dark ? "#5fdc9c" : "#166534"
    readonly property color printPressed:dark ? "#2fb873" : "#14532d"
    readonly property color onPrint:     dark ? "#04210f" : "#ffffff"
    readonly property color printSoft:   dark ? "#123524" : "#dcfce7"

    // ---- violet: data source ----
    readonly property color data:        dark ? "#b49bff" : "#6d28d9"
    readonly property color dataSoft:    dark ? "#2a2147" : "#ede9fe"

    // ---- teal: automatic fields (counter, dates, inputs asked when printing) ----
    readonly property color auto:        dark ? "#5eead4" : "#0f766e"
    readonly property color autoSoft:    dark ? "#0f2f2c" : "#ccfbf1"

    // ---- status ----
    readonly property color danger:      dark ? "#ff8a80" : "#b91c1c"
    readonly property color dangerSoft:  dark ? "#3a1a1a" : "#fee2e2"
    readonly property color warning:     dark ? "#f5b54a" : "#b45309"
    readonly property color warningSoft: dark ? "#3a2a10" : "#fef3c7"
    readonly property color success:     dark ? "#3fcf86" : "#15803d"
    readonly property color shadow:      dark ? "#99000000" : "#26141c30"
    readonly property color shadowSoft:  dark ? "#59000000" : "#14141c30"

    // design-surface overlay colours (also drawn on the paper, so they stay the same in both themes)
    readonly property color guideFold:   "#d97706"
    readonly property color guideArea:   "#15803d"
    readonly property color guideSmart:  "#e11d74"   // smart guides while dragging
}
