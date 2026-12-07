use crate::domain::operational_status::{OperationalSnapshot, ServerClock};

/// Port for retrieving cluster status metrics and initial server time.
pub trait TelemetryProvider: Send + Sync {
    fn current_snapshot(&self) -> OperationalSnapshot;
    fn initial_server_clock(&self) -> ServerClock;
}

/// Default mock telemetry matching the PRD baseline metrics.
#[derive(Debug, Default, Clone)]
pub struct MockTelemetryProvider;

impl TelemetryProvider for MockTelemetryProvider {
    fn current_snapshot(&self) -> OperationalSnapshot {
        OperationalSnapshot {
            app_version: "VMS 0.3".to_string(),
            server_connected: true,
            active_recording_cameras: 33,
            connected_branches: 3,
            online_compression_nodes: 3,
            total_compression_nodes: 3,
        }
    }

    fn initial_server_clock(&self) -> ServerClock {
        ServerClock::from_hms(8, 43, 26)
    }
}
