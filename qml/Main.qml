import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Window
import com.vms.sentinel
import "theme"
import "views"

ApplicationWindow {
    id: window

    readonly property bool startInDashboard: Qt.application.arguments.indexOf("--dashboard") !== -1
    readonly property bool startInLiveView: Qt.application.arguments.indexOf("--live-view") !== -1
    property bool isFullscreenMode: false

    visible: true
    width: 1280
    height: 860
    minimumWidth: 420
    minimumHeight: 620
    visibility: isFullscreenMode ? Window.FullScreen : Window.Windowed
    title: startInLiveView
        ? ("Live View " + VmsTheme.emDash + " VMS Sentinel")
        : (startInDashboard
            ? ("Dashboard " + VmsTheme.emDash + " VMS Sentinel")
            : ("Masuk " + VmsTheme.emDash + " VMS Sentinel"))
    color: VmsTheme.appBackground

    AuthController {
        id: rootAuthController

        onLogin_succeeded: function(routeId, routeTitle, username) {
            window.title = (routeId === "live_view" ? "Live View" : "Dashboard") + " " + VmsTheme.emDash + " VMS Sentinel"
            stackView.push(workspaceComponent, {
                initialRouteId: routeId,
                initialRouteTitle: routeTitle,
                username: username
            })
        }
    }

    SystemStatusController {
        id: rootStatusController
    }

    DashboardController {
        id: rootDashboardController
    }

    LiveViewController {
        id: rootLiveViewController
    }

    StackView {
        id: stackView
        anchors.fill: parent
        initialItem: (window.startInDashboard || window.startInLiveView) ? workspaceComponent : loginComponent
    }

    Component {
        id: loginComponent
        LoginView {
            authController: rootAuthController
            statusController: rootStatusController
        }
    }

    Component {
        id: workspaceComponent
        WorkspaceShell {
            initialRouteId: window.startInLiveView ? "live_view" : "dashboard"
            initialRouteTitle: window.startInLiveView ? "Live View" : "Dashboard"
            isFullscreen: window.isFullscreenMode
            statusController: rootStatusController
            dashboardController: rootDashboardController
            liveViewController: rootLiveViewController
            onToggleFullscreenRequested: window.isFullscreenMode = !window.isFullscreenMode
            onLogoutRequested: {
                window.isFullscreenMode = false
                window.title = "Masuk " + VmsTheme.emDash + " VMS Sentinel"
                rootAuthController.reset_for_logout()
                stackView.pop()
            }
        }
    }
}
