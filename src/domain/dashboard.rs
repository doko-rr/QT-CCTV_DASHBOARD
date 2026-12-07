use serde::Serialize;

/// Time window selector for the bitrate and active camera chart.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum BitrateRange {
    Last24Hours,
    Last7Days,
}

impl BitrateRange {
    pub fn from_key(key: &str) -> Self {
        match key {
            "7d" => Self::Last7Days,
            _ => Self::Last24Hours,
        }
    }

    pub fn as_key(&self) -> &'static str {
        match self {
            Self::Last24Hours => "24h",
            Self::Last7Days => "7d",
        }
    }
}

/// Top-row KPI summary metrics.
#[derive(Debug, Clone, Serialize)]
pub struct KpiSummary {
    pub total_cameras: u32,
    pub recording_cameras: u32,
    pub standby_cameras: u32,
    pub offline_cameras: u32,
    pub active_branches: u32,
    pub branches_label: String,
    pub active_alarms: u32,
    pub critical_alarms: u32,
    pub warning_alarms: u32,
    pub storage_percent: u32,
    pub storage_detail: String,
}

impl KpiSummary {
    pub fn camera_breakdown(&self) -> String {
        format!(
            "{} merekam · {} standby · {} offline",
            self.recording_cameras, self.standby_cameras, self.offline_cameras
        )
    }

    pub fn alarm_breakdown(&self) -> String {
        format!(
            "{} kritis · {} peringatan",
            self.critical_alarms, self.warning_alarms
        )
    }
}

/// Per-branch camera status row shown in the dashboard summary table.
#[derive(Debug, Clone, Serialize)]
pub struct BranchSummary {
    pub id: String,
    pub name: String,
    pub total_cameras: u32,
    pub recording_cameras: u32,
    pub offline_cameras: u32,
    pub status_kind: String,
    pub status_label: String,
}

/// Actionable alarm card shown in the right middle panel.
#[derive(Debug, Clone, Serialize)]
pub struct AlarmItem {
    pub id: String,
    pub severity: String,
    pub badge_label: String,
    pub timestamp: String,
    pub message: String,
    pub action_type: String,
    pub action_label: String,
    pub acknowledged: bool,
}

/// Time-series chart payload for incoming bitrate and active streams.
#[derive(Debug, Clone, Serialize)]
pub struct BitrateSeries {
    pub range_key: String,
    pub subtitle: String,
    pub bitrate_points: Vec<f64>,
    pub stream_points: Vec<f64>,
    pub x_labels: Vec<String>,
}

/// Storage node capacity bar item.
#[derive(Debug, Clone, Serialize)]
pub struct StorageVolume {
    pub name: String,
    pub usage_label: String,
    pub percent: u32,
    pub is_warning: bool,
}

/// Complete dashboard state returned by the backend API.
#[derive(Debug, Clone)]
pub struct DashboardSnapshot {
    pub kpi: KpiSummary,
    pub branches: Vec<BranchSummary>,
    pub alarms: Vec<AlarmItem>,
    pub chart: BitrateSeries,
    pub storage_summary_label: String,
    pub storage_volumes: Vec<StorageVolume>,
}

impl DashboardSnapshot {
    /// Marks a matching alarm as read and recalculates active alarm counters.
    pub fn acknowledge_alarm(&mut self, alarm_id: &str) -> bool {
        let Some(alarm) = self.alarms.iter_mut().find(|item| item.id == alarm_id) else {
            return false;
        };
        if alarm.acknowledged {
            return false;
        }

        alarm.acknowledged = true;
        alarm.action_label = "Sudah Dibaca".to_string();

        let unacked_critical = self
            .alarms
            .iter()
            .filter(|a| !a.acknowledged && a.severity == "critical")
            .count() as u32;
        let unacked_warning = self
            .alarms
            .iter()
            .filter(|a| !a.acknowledged && a.severity == "warning")
            .count() as u32;

        self.kpi.critical_alarms = unacked_critical;
        self.kpi.warning_alarms = unacked_warning;
        self.kpi.active_alarms = unacked_critical + unacked_warning;
        true
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::services::dashboard_repository::{DashboardApiClient, DummyDashboardApiClient};

    #[test]
    fn acknowledging_alarm_decrements_active_and_critical_counts() {
        let client = DummyDashboardApiClient::instant();
        let mut snapshot = client.fetch_dashboard(BitrateRange::Last24Hours).unwrap();
        assert_eq!(snapshot.kpi.active_alarms, 2);
        assert_eq!(snapshot.kpi.critical_alarms, 1);

        assert!(snapshot.acknowledge_alarm("alarm-1"));
        assert_eq!(snapshot.kpi.active_alarms, 1);
        assert_eq!(snapshot.kpi.critical_alarms, 0);
        assert!(!snapshot.acknowledge_alarm("alarm-1"));
    }
}
