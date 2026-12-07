import QtQuick
import QtQuick.Layouts
import com.vms.sentinel
import "../theme"
import "../components"

Item {
    id: root

    property string initialRouteId: "dashboard"
    property string initialRouteTitle: "Dashboard"
    property string username: "Administrator"
    property bool isFullscreen: false
    required property var statusController
    required property var dashboardController
    required property var liveViewController

    signal logoutRequested()
    signal toggleFullscreenRequested()

    property string activeRoute: initialRouteId === "live_view" ? "live_view" : "dashboard"
    property string activeTitle: initialRouteId === "live_view" ? "Live View" : "Dashboard"
    property bool drawerOpen: false

    readonly property bool isDesktop: width >= VmsTheme.desktopBreakpoint
    readonly property bool isXlWindow: width >= VmsTheme.xlBreakpoint
    readonly property bool showClock: width >= VmsTheme.smallBreakpoint
    readonly property bool showUserLabels: width >= 768

    onIsDesktopChanged: {
        if (isDesktop) drawerOpen = false
    }

    Connections {
        target: root.dashboardController
        function onToast_requested(message) {
            toastBanner.show(message)
        }
    }

    Connections {
        target: root.liveViewController
        function onToast_requested(message) {
            toastBanner.show(message)
        }
    }

    function navigateTo(routeId, title) {
        if (routeId !== "live_view" && root.isFullscreen) {
            root.toggleFullscreenRequested()
        }
        activeRoute = routeId
        activeTitle = title
        drawerOpen = false
    }

    Rectangle {
        anchors.fill: parent
        color: VmsTheme.appBackground
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // Persistent Desktop Sidebar (224px, hidden during Live View fullscreen)
        VmsSidebar {
            visible: root.isDesktop && !root.isFullscreen
            Layout.fillHeight: true
            Layout.preferredWidth: VmsTheme.sidebarWidth
            activeRoute: root.activeRoute
            unreadAlarmCount: root.dashboardController.active_alarms_count
            roleLabel: root.activeRoute === "live_view" && root.username.toLowerCase().indexOf("admin") === -1
                ? "Operator"
                : "Administrator"
            drawerMode: false
            onRouteSelected: function(routeId, routeTitle) {
                root.navigateTo(routeId, routeTitle)
            }
        }

        // Main Column (TopBar + Active Workspace View)
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            VmsTopBar {
                visible: !root.isFullscreen
                Layout.fillWidth: true
                pageTitle: root.activeTitle
                username: root.username
                roleSubtitle: root.username.toLowerCase().indexOf("operator") !== -1
                    ? "Operator CCTV"
                    : "Operator Pusat"
                recordingLabel: "33 merekam"
                clockText: root.statusController.server_clock_text
                showMenuButton: !root.isDesktop
                isRefreshing: root.dashboardController.is_refreshing
                isDesktop: root.isDesktop
                showClock: root.showClock
                showUserLabels: root.showUserLabels
                onMenuRequested: root.drawerOpen = true
                onRefreshRequested: {
                    if (root.activeRoute === "dashboard") {
                        root.dashboardController.refresh_dashboard()
                    } else if (root.activeRoute === "live_view") {
                        root.liveViewController.refresh_feeds()
                    } else {
                        toastBanner.show("Data " + root.activeTitle + " diperbarui")
                    }
                }
                onLogoutRequested: root.logoutRequested()
            }

            // Active Route Switcher
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                DashboardView {
                    anchors.fill: parent
                    visible: root.activeRoute === "dashboard"
                    dashboardController: root.dashboardController
                    isDesktopWindow: root.isDesktop
                    isXlWindow: root.isXlWindow
                    onOpenBranchLiveView: function(branchId, branchName) {
                        root.liveViewController.select_branch(branchId, false)
                        root.navigateTo("live_view", "Live View")
                        toastBanner.show("Membuka Live View: " + branchName)
                    }
                }

                LiveView {
                    anchors.fill: parent
                    visible: root.activeRoute === "live_view"
                    activeInShell: root.activeRoute === "live_view"
                    liveViewController: root.liveViewController
                    statusController: root.statusController
                    isFullscreen: root.isFullscreen
                    isDesktopWindow: root.isDesktop
                    isXlWindow: root.isXlWindow
                    onToggleFullscreenRequested: root.toggleFullscreenRequested()
                }

                // Transition view for future PRD modules (Playback, Event & Alarm, Export, etc.)
                Item {
                    anchors.fill: parent
                    visible: root.activeRoute !== "dashboard" && root.activeRoute !== "live_view"

                    Rectangle {
                        anchors.centerIn: parent
                        width: Math.min(parent.width - 48, 520)
                        implicitHeight: placeholderCol.implicitHeight + 48
                        radius: VmsTheme.radiusMd
                        color: VmsTheme.cardSurface
                        border.width: 1
                        border.color: VmsTheme.borderSubtle

                        ColumnLayout {
                            id: placeholderCol
                            anchors.fill: parent
                            anchors.margins: VmsTheme.space2xl
                            spacing: VmsTheme.spaceMd

                            VmsAlertBanner {
                                Layout.fillWidth: true
                                variant: "info"
                                message: "Modul " + root.activeTitle + " siap dibangun berikutnya sesuai PRD."
                            }

                            Text {
                                text: root.activeTitle
                                font.family: VmsTheme.fontSans
                                font.pixelSize: VmsTheme.textHeadlineMd
                                font.weight: Font.DemiBold
                                color: VmsTheme.textPrimary
                            }

                            Text {
                                Layout.fillWidth: true
                                wrapMode: Text.WordWrap
                                text: root.statusController.active_cameras_label + " " + VmsTheme.middleDot + " "
                                      + root.statusController.connected_branches_label
                                font.family: VmsTheme.fontSans
                                font.pixelSize: VmsTheme.textBodySm
                                color: VmsTheme.textSecondary
                            }

                            Rectangle {
                                implicitWidth: backLbl.implicitWidth + 24
                                height: 34
                                radius: VmsTheme.radiusDefault
                                color: backHover.hovered ? VmsTheme.primaryHover : VmsTheme.primary

                                Text {
                                    id: backLbl
                                    anchors.centerIn: parent
                                    text: "Kembali ke Dashboard"
                                    font.family: VmsTheme.fontSans
                                    font.pixelSize: VmsTheme.textLabelMd
                                    font.weight: Font.DemiBold
                                    color: VmsTheme.textOnPrimary
                                }

                                HoverHandler {
                                    id: backHover
                                    cursorShape: Qt.PointingHandCursor
                                }

                                TapHandler {
                                    onTapped: root.navigateTo("dashboard", "Dashboard")
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Mobile Sidebar Backdrop + Animated Slide-Over Drawer
    Rectangle {
        anchors.fill: parent
        visible: opacity > 0.01
        opacity: (!root.isDesktop && root.drawerOpen) ? 0.6 : 0.0
        color: VmsTheme.viewport

        Behavior on opacity {
            NumberAnimation { duration: VmsTheme.durationDrawerSlide; easing.type: Easing.OutCubic }
        }

        MouseArea {
            anchors.fill: parent
            enabled: !root.isDesktop && root.drawerOpen
            onClicked: root.drawerOpen = false
        }
    }

    VmsSidebar {
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: VmsTheme.sidebarWidth
        x: (!root.isDesktop && root.drawerOpen) ? 0 : -VmsTheme.sidebarWidth
        visible: !root.isDesktop
        activeRoute: root.activeRoute
        unreadAlarmCount: root.dashboardController.active_alarms_count
        drawerMode: true
        onRouteSelected: function(routeId, routeTitle) {
            root.navigateTo(routeId, routeTitle)
        }
        onCloseDrawerRequested: root.drawerOpen = false

        Behavior on x {
            NumberAnimation { duration: VmsTheme.durationDrawerSlide; easing.type: Easing.OutCubic }
        }
    }

    // Bottom-Right Non-blocking Toast
    VmsToast {
        id: toastBanner
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: VmsTheme.spaceLg
        z: 50
    }
}
