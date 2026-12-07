use crate::domain::dashboard::{BitrateRange, BitrateSeries, DashboardSnapshot};
use crate::services::dashboard_repository::DashboardApiClient;

/// Coordinates dashboard snapshot loading, range switching, and alarm acknowledgement.
pub struct DashboardService<C: DashboardApiClient> {
    client: C,
    current_range: BitrateRange,
    snapshot: Option<DashboardSnapshot>,
}

impl<C: DashboardApiClient> DashboardService<C> {
    #[cfg(test)]
    pub fn new(client: C) -> Self {
        Self {
            client,
            current_range: BitrateRange::Last24Hours,
            snapshot: None,
        }
    }

    pub fn with_initial_snapshot(client: C, snapshot: DashboardSnapshot) -> Self {
        Self {
            client,
            current_range: BitrateRange::Last24Hours,
            snapshot: Some(snapshot),
        }
    }

    pub fn refresh(&mut self) -> Result<DashboardSnapshot, String> {
        let mut fresh = self.client.fetch_dashboard(self.current_range)?;

        // Preserve acknowledged flags across manual refreshes during the session.
        if let Some(prev) = &self.snapshot {
            for prev_alarm in prev.alarms.iter().filter(|a| a.acknowledged) {
                fresh.acknowledge_alarm(&prev_alarm.id);
            }
        }

        self.snapshot = Some(fresh.clone());
        Ok(fresh)
    }

    pub fn switch_chart_range(&mut self, range_key: &str) -> Result<BitrateSeries, String> {
        self.current_range = BitrateRange::from_key(range_key);
        let series = self.client.fetch_bitrate_series(self.current_range)?;
        if let Some(snap) = &mut self.snapshot {
            snap.chart = series.clone();
        }
        Ok(series)
    }

    pub fn acknowledge_alarm(&mut self, alarm_id: &str) -> Result<Option<DashboardSnapshot>, String> {
        self.client.acknowledge_alarm(alarm_id)?;
        if let Some(snap) = &mut self.snapshot {
            if snap.acknowledge_alarm(alarm_id) {
                return Ok(Some(snap.clone()));
            }
        }
        Ok(None)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::services::dashboard_repository::DummyDashboardApiClient;

    #[test]
    fn preserves_acknowledged_state_across_refresh() {
        let mut service = DashboardService::new(DummyDashboardApiClient::instant());
        service.refresh().unwrap();

        let updated = service.acknowledge_alarm("alarm-1").unwrap().unwrap();
        assert_eq!(updated.kpi.active_alarms, 1);

        let refreshed = service.refresh().unwrap();
        assert_eq!(refreshed.kpi.active_alarms, 1);
    }

    #[test]
    fn switches_bitrate_chart_range() {
        let mut service = DashboardService::new(DummyDashboardApiClient::instant());
        let series = service.switch_chart_range("7d").unwrap();
        assert_eq!(series.range_key, "7d");
        assert!(series.subtitle.contains("7 hari terakhir"));
    }
}
