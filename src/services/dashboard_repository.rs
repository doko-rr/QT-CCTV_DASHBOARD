use std::time::Duration;

use crate::domain::dashboard::{
    AlarmItem, BitrateRange, BitrateSeries, BranchSummary, DashboardSnapshot, KpiSummary,
    StorageVolume,
};

/// Port representing the remote VMS Dashboard API.
pub trait DashboardApiClient: Send + Sync {
    fn fetch_dashboard(&self, range: BitrateRange) -> Result<DashboardSnapshot, String>;
    fn fetch_bitrate_series(&self, range: BitrateRange) -> Result<BitrateSeries, String>;
    fn acknowledge_alarm(&self, alarm_id: &str) -> Result<(), String>;
}

/// Dummy API implementation simulating network latency and realistic VMS metrics.
#[derive(Debug, Clone)]
pub struct DummyDashboardApiClient {
    refresh_latency: Duration,
}

impl Default for DummyDashboardApiClient {
    fn default() -> Self {
        Self {
            refresh_latency: Duration::from_millis(650),
        }
    }
}

impl DummyDashboardApiClient {
    pub fn instant() -> Self {
        Self {
            refresh_latency: Duration::ZERO,
        }
    }

    fn build_chart(&self, range: BitrateRange) -> BitrateSeries {
        match range {
            BitrateRange::Last24Hours => BitrateSeries {
                range_key: range.as_key().to_string(),
                subtitle: "Rata-rata 78,4 Mbps · 33 kamera merekam".to_string(),
                bitrate_points: vec![60.0, 63.3, 68.3, 65.0, 73.3, 76.7, 71.7, 75.0],
                stream_points: vec![43.3, 43.3, 45.0, 45.0, 46.7, 46.7, 45.8, 46.7],
                x_labels: vec![
                    "00.00".into(),
                    "06.00".into(),
                    "12.00".into(),
                    "18.00".into(),
                    "24.00".into(),
                ],
            },
            BitrateRange::Last7Days => BitrateSeries {
                range_key: range.as_key().to_string(),
                subtitle: "Rata-rata 76,1 Mbps · 7 hari terakhir".to_string(),
                bitrate_points: vec![56.7, 66.7, 61.7, 71.7, 68.3, 80.0, 75.8, 78.3],
                stream_points: vec![42.5, 44.0, 43.5, 46.0, 45.0, 47.0, 46.2, 46.8],
                x_labels: vec![
                    "Min".into(),
                    "Sel".into(),
                    "Kam".into(),
                    "Sab".into(),
                    "Hari Ini".into(),
                ],
            },
        }
    }
}

impl DashboardApiClient for DummyDashboardApiClient {
    fn fetch_dashboard(&self, range: BitrateRange) -> Result<DashboardSnapshot, String> {
        if !self.refresh_latency.is_zero() {
            std::thread::sleep(self.refresh_latency);
        }

        Ok(DashboardSnapshot {
            kpi: KpiSummary {
                total_cameras: 36,
                recording_cameras: 33,
                standby_cameras: 2,
                offline_cameras: 1,
                active_branches: 3,
                branches_label: "CBN1 - Bandung · CBN2 - Citapen · CBN3 - Bekasi".to_string(),
                active_alarms: 2,
                critical_alarms: 1,
                warning_alarms: 1,
                storage_percent: 74,
                storage_detail: "29,6 TB terpakai dari 40 TB · Retensi ~18 hari".to_string(),
            },
            branches: vec![
                BranchSummary {
                    id: "cbn2".to_string(),
                    name: "CBN2 - Citapen".to_string(),
                    total_cameras: 18,
                    recording_cameras: 18,
                    offline_cameras: 0,
                    status_kind: "normal".to_string(),
                    status_label: "Normal".to_string(),
                },
                BranchSummary {
                    id: "cbn1".to_string(),
                    name: "CBN1 - Bandung".to_string(),
                    total_cameras: 10,
                    recording_cameras: 9,
                    offline_cameras: 1,
                    status_kind: "warning".to_string(),
                    status_label: "Peringatan".to_string(),
                },
                BranchSummary {
                    id: "cbn3".to_string(),
                    name: "CBN3 - Bekasi".to_string(),
                    total_cameras: 8,
                    recording_cameras: 6,
                    offline_cameras: 0,
                    status_kind: "normal".to_string(),
                    status_label: "Normal".to_string(),
                },
            ],
            alarms: vec![
                AlarmItem {
                    id: "alarm-1".to_string(),
                    severity: "critical".to_string(),
                    badge_label: "KRITIS".to_string(),
                    timestamp: "08.39.10".to_string(),
                    message: "Kamera Offline: Pintu Belakang (CBN1 - Bandung)".to_string(),
                    action_type: "acknowledge".to_string(),
                    action_label: "Tandai Dibaca".to_string(),
                    acknowledged: false,
                },
                AlarmItem {
                    id: "alarm-2".to_string(),
                    severity: "warning".to_string(),
                    badge_label: "PERINGATAN".to_string(),
                    timestamp: "08.12.44".to_string(),
                    message: "Storage NAS-02 mendekati 85%".to_string(),
                    action_type: "check_storage".to_string(),
                    action_label: "Cek Storage".to_string(),
                    acknowledged: false,
                },
            ],
            chart: self.build_chart(range),
            storage_summary_label: "29,6 / 40,0 TB".to_string(),
            storage_volumes: vec![
                StorageVolume {
                    name: "NAS-01 (Citapen)".to_string(),
                    usage_label: "16,4 / 20 TB (82%)".to_string(),
                    percent: 82,
                    is_warning: false,
                },
                StorageVolume {
                    name: "NAS-02 (Bandung)".to_string(),
                    usage_label: "10,2 / 12 TB (85%)".to_string(),
                    percent: 85,
                    is_warning: true,
                },
                StorageVolume {
                    name: "NAS-03 (Bekasi)".to_string(),
                    usage_label: "3,0 / 8 TB (38%)".to_string(),
                    percent: 38,
                    is_warning: false,
                },
            ],
        })
    }

    fn fetch_bitrate_series(&self, range: BitrateRange) -> Result<BitrateSeries, String> {
        Ok(self.build_chart(range))
    }

    fn acknowledge_alarm(&self, _alarm_id: &str) -> Result<(), String> {
        Ok(())
    }
}
