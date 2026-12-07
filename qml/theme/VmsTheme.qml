pragma Singleton
import QtQuick

QtObject {
    // Brand & Interactive Accents
    readonly property color primary: "#2563EB"
    readonly property color textOnPrimary: "#FFFFFF"
    readonly property color primaryHover: "#1D4ED8"
    readonly property color primarySubtle: "#EFF6FF"
    readonly property color primarySubtleActive: "#DBEAFE"
    readonly property color focusRing: "#3B82F6"

    // Left Operational Panel (Viewport Slate)
    readonly property color viewport: "#0B0F17"
    readonly property color textOnViewport: "#F8FAFC"
    readonly property color viewportMuted: "#94A3B8"
    readonly property color viewportBorder: "#1E293B"
    readonly property color viewportPillBg: "#B31E293B"
    readonly property color viewportCardBg: "#990F172A"

    // Light Surfaces (Matches HTML Templates)
    readonly property color appBackground: "#F8FAFC"
    readonly property color sidebarSurface: "#F4F6FA"
    readonly property color cardSurface: "#FFFFFF"
    readonly property color inputSurface: "#FFFFFF"
    readonly property color inputDisabledSurface: "#F1F5F9"
    readonly property color buttonSecondaryBg: "#F1F5F9"
    readonly property color buttonSecondaryHover: "#E2E8F0"

    // Typography on Light Surfaces
    readonly property color textPrimary: "#0F172A"
    readonly property color textSecondary: "#475569"
    readonly property color textMuted: "#64748B"

    // Borders
    readonly property color borderSubtle: "#E2E8F0"
    readonly property color borderControl: "#CBD5E1"
    readonly property color borderControlHover: "#94A3B8"

    // Semantic Status
    readonly property color success: "#166534"
    readonly property color textOnSuccess: "#FFFFFF"
    readonly property color successSurface: "#ECFDF5"
    readonly property color successBorder: "#A7F3D0"
    readonly property color textOnSuccessSurface: "#166534"
    readonly property color successDot: "#10B981"

    readonly property color danger: "#DC2626"
    readonly property color textOnDanger: "#FFFFFF"
    readonly property color dangerSurface: "#FFFFFF"
    readonly property color dangerBorder: "#DC2626"
    readonly property color textOnDangerSurface: "#0F172A"

    readonly property color warning: "#D97706"
    readonly property color warningSurface: "#FEF3C7"
    readonly property color warningBorder: "#D97706"
    readonly property color textOnWarningSurface: "#92400E"

    // Radius
    readonly property int radiusXs: 4
    readonly property int radiusSm: 6
    readonly property int radiusDefault: 8
    readonly property int radiusMd: 12
    readonly property int radiusFull: 9999

    // Spacing
    readonly property int spaceBase: 4
    readonly property int spaceSm: 8
    readonly property int spaceMd: 12
    readonly property int spaceLg: 16
    readonly property int spaceXl: 20
    readonly property int space2xl: 24
    readonly property int space3xl: 32

    // Typography
    readonly property string fontSans: "Inter, Segoe UI, sans-serif"
    readonly property string fontMono: "JetBrains Mono, Consolas, monospace"
    readonly property string emDash: String.fromCharCode(0x2014)
    readonly property string middleDot: String.fromCharCode(0x00B7)

    readonly property int textHeadlineLg: 20
    readonly property int textHeadlineMd: 16
    readonly property int textBodyMd: 14
    readonly property int textBodySm: 13
    readonly property int textLabelMd: 12
    readonly property int textLabelSm: 11
    readonly property int textMicroBadge: 10
    readonly property int textMonoMd: 13
    readonly property int textMonoSm: 11

    // Motion, Shell Dimensions & Breakpoints
    readonly property int durationHoverReveal: 150
    readonly property int durationDrawerSlide: 200
    readonly property int sidebarWidth: 224
    readonly property int topbarHeight: 56
    readonly property int desktopBreakpoint: 1024
    readonly property int smallBreakpoint: 640
    readonly property int xlBreakpoint: 1280
}
