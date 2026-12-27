pragma Singleton
import QtQuick
import QtCore
import Quickshell.Io
import Quickshell

Singleton {
    id: style
    Settings {
        id: saved
        location: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/raniel-shell/appearance.ini"
        property string preset: "Fluid"
        property string palette: "Cyberpunk Red"
        property bool reduce: false
        property int speed: 100
        property int thickness: 8
        property int rounding: 22
        property int rail: 52
        property bool label: true
        property int timeoutMs: 4500
        property bool dynamic: true
        property bool followLock: false
        property bool stillLock: false
        property int intensity: 1
    }

    // Startup overrides last until the corresponding control is changed.
    property string motion: Quickshell.env("RANIEL_MOTION") || saved.preset
    property string theme: Quickshell.env("RANIEL_THEME") || saved.palette
    property bool reduced: Quickshell.env("RANIEL_REDUCED_MOTION") === "1" || saved.reduce
    readonly property int speed: Math.max(50, Math.min(200, saved.speed))
    readonly property int railWidth: Math.max(44, Math.min(72, saved.rail))
    readonly property bool showLabel: saved.label
    readonly property int previewMs: Math.max(1500, Math.min(15000, saved.timeoutMs))
    readonly property bool dynamicAccent: saved.dynamic
    readonly property bool followLock: saved.followLock
    readonly property bool stillLock: saved.stillLock
    property string lockStatus: ""
    readonly property int accentIntensity: Math.max(0, Math.min(2, saved.intensity))
    readonly property real tintStrength: accentIntensity === 0 ? 0.35 : accentIntensity === 2 ? 1.0 : 0.72
    property string wallpaperColor: ""
    property var wallpaperPalette: null
    property string wallpaperPath: ""
    property bool samplePending: false
    readonly property bool sampling: sampler.running || samplePending
    readonly property string accentScript: decodeURIComponent(Qt.resolvedUrl("accent.py").toString().replace(/^file:\/\//, ""))
    readonly property string wallpaperUrl: wallpaperPath ? ("file://" + wallpaperPath.split("/").map(encodeURIComponent).join("/")) : ""
    readonly property bool hasWallpaperPalette: dynamicAccent && wallpaperPalette !== null

    function tint(hex: string, alpha: real): color {
        const c = Qt.color(hex)
        return Qt.rgba(c.r, c.g, c.b, alpha)
    }

    function blend(baseHex: string, tintHex: string, amount: real, alpha: real): color {
        const a = Qt.color(baseHex)
        const b = Qt.color(tintHex)
        return Qt.rgba(
            a.r + (b.r - a.r) * amount,
            a.g + (b.g - a.g) * amount,
            a.b + (b.b - a.b) * amount,
            alpha
        )
    }

    function applyPaletteJson(raw: string) {
        const trimmed = raw.trim()
        if (!trimmed) return
        try {
            const parsed = JSON.parse(trimmed)
            if (parsed && typeof parsed.accent === "string" && /^#[0-9a-f]{6}$/.test(parsed.accent)) {
                wallpaperPalette = parsed
                wallpaperColor = parsed.accent
                if (typeof parsed.path === "string" && parsed.path.length > 0)
                    wallpaperPath = parsed.path
            } else {
                wallpaperPalette = null
                wallpaperColor = ""
            }
        } catch (error) {
            if (/^#[0-9a-f]{6}$/.test(trimmed)) {
                wallpaperPalette = null
                wallpaperColor = trimmed
            }
        }
    }

    function change(key: string, value) {
        if (key === "preset") motion = value
        if (key === "palette") theme = value
        if (key === "reduce") reduced = value
        saved[key] = value
        saved.sync()
        if (key === "dynamic") {
            if (value) refreshAccent()
            else {
                wallpaperPalette = null
                wallpaperColor = ""
            }
        }
    }
    function reset() {
        motion = saved.preset = "Fluid"
        theme = saved.palette = "Cyberpunk Red"
        reduced = saved.reduce = false
        saved.speed = 100
        saved.thickness = 8
        saved.rounding = 22
        saved.rail = 52
        saved.label = true
        saved.timeoutMs = 4500
        saved.dynamic = true
        saved.followLock = false
        saved.stillLock = false
        saved.intensity = 1
        wallpaperPath = ""
        saved.sync()
        refreshAccent()
    }
    function refreshAccent() {
        if (!dynamicAccent) return
        if (sampler.running) {
            samplePending = true
            return
        }
        samplePending = false
        sampler.command = ["python3", accentScript, "--json"]
            .concat(wallpaperPath ? [wallpaperPath] : [])
        sampler.running = true
    }
    function refreshWallpaperPath() {
        if (dynamicAccent || pathReader.running) return
        pathReader.running = true
    }
    Component.onCompleted: Qt.callLater(() => {
        if (dynamicAccent) refreshAccent()
        else refreshWallpaperPath()
    })
    Process {
        id: pathReader
        command: ["python3", style.accentScript, "--path"]
        stdout: StdioCollector {
            onStreamFinished: {
                const next = text.trim()
                if (next.startsWith("/")) style.wallpaperPath = next
            }
        }
    }
    Process {
        id: sampler
        stdout: StdioCollector {
            onStreamFinished: if (!style.samplePending) style.applyPaletteJson(text)
        }
        onExited: if (style.samplePending) Qt.callLater(style.refreshAccent)
    }
    Process {
        id: wallpaperWatcher
        running: style.dynamicAccent
        command: ["python3", style.accentScript, "--watch"]
        stdout: SplitParser {
            onRead: line => style.applyPaletteJson(line)
        }
    }
    readonly property bool classic: motion === "Classic"
    readonly property bool elastic: motion === "Elastic"
    readonly property bool minimal: motion === "Minimal"
    readonly property bool black: theme === "Minimal Black"
    readonly property bool glass: theme === "Glass"
    readonly property bool white: theme === "Snow White"

    property int expandMs: 380
    property int collapseMs: 260
    property int sidebarMs: 320
    property int launcherMs: 350
    property int notificationMs: 300
    property int fadeMs: 170
    property int microMs: 140
    property int openCurve: Easing.OutQuart
    property int closeCurve: Easing.InOutCubic
    property int switchCurve: Easing.InOutCubic
    property real overshoot: 0.78
    function duration(ms: int): int {
        return reduced ? 0 : Math.round((minimal ? Math.min(115, ms) : ms) * 100 / speed)
    }

    property color surface: hasWallpaperPalette
        ? (white ? blend("#f4f2f5", wallpaperPalette.surfaceLight, tintStrength, 1.0)
            : black ? "#090909"
            : glass ? blend("#1b1b29", wallpaperPalette.surface, tintStrength, 0.88)
            : blend("#101015", wallpaperPalette.surface, tintStrength, 1.0))
        : (white ? "#f4f2f5" : black ? "#090909" : glass ? "#e01b1b29" : "#101015")
    property color card: hasWallpaperPalette
        ? (white ? wallpaperPalette.cardLight
            : black ? "#1b1b1b"
            : glass ? blend("#333349", wallpaperPalette.card, tintStrength, 0.72)
            : blend("#1f1e26", wallpaperPalette.card, tintStrength, 1.0))
        : (white ? "#ffffff" : black ? "#1b1b1b" : glass ? "#b8333349" : "#231f29")
    property color raised: hasWallpaperPalette
        ? (white ? blend("#ebe7ed", wallpaperPalette.raisedLight, tintStrength, 1.0)
            : black ? "#323232"
            : glass ? blend("#504565", wallpaperPalette.raised, tintStrength, 0.74)
            : blend("#332933", wallpaperPalette.raised, tintStrength, 1.0))
        : (white ? "#ebe7ed" : black ? "#323232" : glass ? "#bd504565" : "#422631")
    property color selected: hasWallpaperPalette
        ? (white ? blend("#f1dce4", wallpaperPalette.selectedLight, tintStrength, 1.0)
            : black ? blend("#474747", wallpaperPalette.selected, tintStrength * 0.7, 0.88)
            : glass ? blend("#63466a", wallpaperPalette.selected, tintStrength, 0.73)
            : blend("#47303e", wallpaperPalette.selected, tintStrength, 1.0))
        : (white ? "#f1dce4" : black ? "#474747" : glass ? "#ba63466a" : "#692639")
    property color accent: dynamicAccent && wallpaperColor
        ? (white && wallpaperPalette?.accentLight ? wallpaperPalette.accentLight : wallpaperColor)
        : (white ? "#a73559" : black ? "#efefef" : glass ? "#ffc2db" : "#ff7287")
    property color ink: hasWallpaperPalette
        ? (white ? "#ffffff" : wallpaperPalette.ink)
        : (white ? "#ffffff" : black ? "#111111" : "#281820")
    property color text: white ? "#28232b" : "#fff8fb"
    property color muted: hasWallpaperPalette
        ? (white ? blend("#716a75", wallpaperPalette.mutedLight, tintStrength, 1.0)
            : blend("#d4ced8", wallpaperPalette.muted, tintStrength, 1.0))
        : (white ? "#716a75" : black ? "#c6c6c6" : glass ? "#dfd9f5" : "#e2bfc9")
    property color warm: hasWallpaperPalette && !white && !black
        ? wallpaperPalette.warm
        : (white ? "#a86632" : black ? "#bbbbbb" : "#ffba92")
    property color cool: hasWallpaperPalette && !white && !black
        ? wallpaperPalette.cool
        : (white ? "#477b91" : black ? "#999999" : "#ec9abc")
    property color edgeLine: white ? "#200e1320" : glass ? "#30ffffff" : "#1affffff"
    property color accentGlow: Qt.rgba(accent.r, accent.g, accent.b, white ? 0.16 : 0.24)
    property color shadow: white ? "#180e1320" : glass ? "#55000000" : "#32000000"
    Behavior on surface { ColorAnimation { duration: style.duration(style.fadeMs) } }
    Behavior on card { ColorAnimation { duration: style.duration(style.fadeMs) } }
    Behavior on raised { ColorAnimation { duration: style.duration(style.fadeMs) } }
    Behavior on selected { ColorAnimation { duration: style.duration(style.fadeMs) } }
    Behavior on accent { ColorAnimation { duration: style.duration(style.fadeMs) } }
    Behavior on ink { ColorAnimation { duration: style.duration(style.fadeMs) } }
    Behavior on muted { ColorAnimation { duration: style.duration(style.fadeMs) } }
    Behavior on warm { ColorAnimation { duration: style.duration(style.fadeMs) } }
    Behavior on cool { ColorAnimation { duration: style.duration(style.fadeMs) } }
    property string fontFamily: "SF Pro Rounded"
    property string logoFont: "SF Pro Rounded"
    property int small: 12
    property int body: 14
    property int heading: 16
    property int gap: 10
    property int padding: 16
    readonly property int radius: Math.max(4, corner - 4)
    readonly property int corner: Math.max(8, Math.min(32, saved.rounding))
    readonly property int border: Math.max(4, Math.min(14, saved.thickness))
}
