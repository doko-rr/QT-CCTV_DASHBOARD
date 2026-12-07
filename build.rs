use cxx_qt_build::{CxxQtBuilder, QmlModule};

fn main() {
    CxxQtBuilder::new()
        .qt_module("Quick")
        .qt_module("QuickControls2")
        .qt_module("Multimedia")
        .qrc("qml/theme.qrc")
        .qml_module(QmlModule {
            uri: "com.vms.sentinel",
            rust_files: &[
                "src/bridge/auth_controller.rs",
                "src/bridge/dashboard_controller.rs",
                "src/bridge/live_view_controller.rs",
                "src/bridge/system_status_controller.rs",
            ],
            qml_files: &[
                "qml/components/VmsIcon.qml",
                "qml/components/VmsBrandMark.qml",
                "qml/components/VmsAlertBanner.qml",
                "qml/components/VmsTextField.qml",
                "qml/components/VmsPrimaryButton.qml",
                "qml/components/VmsStatusMetricCard.qml",
                "qml/components/OperationalStatusPanel.qml",
                "qml/components/VmsSidebar.qml",
                "qml/components/VmsTopBar.qml",
                "qml/components/VmsToast.qml",
                "qml/components/VmsBitrateChart.qml",
                "qml/components/CameraTile.qml",
                "qml/components/QuickPlaybackDialog.qml",
                "qml/views/LoginView.qml",
                "qml/views/DashboardView.qml",
                "qml/views/LiveView.qml",
                "qml/views/WorkspaceShell.qml",
                "qml/Main.qml",
            ],
            ..Default::default()
        })
        .build();
}
