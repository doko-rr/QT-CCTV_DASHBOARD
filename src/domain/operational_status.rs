/// Snapshot of live operational metrics displayed on the login status panel.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct OperationalSnapshot {
    pub app_version: String,
    pub server_connected: bool,
    pub active_recording_cameras: u32,
    pub connected_branches: u32,
    pub online_compression_nodes: u32,
    pub total_compression_nodes: u32,
}

impl OperationalSnapshot {
    pub fn active_cameras_badge(&self) -> String {
        format!("{} kamera merekam aktif", self.active_recording_cameras)
    }

    pub fn connected_branches_value(&self) -> String {
        format!("{} Lokasi Aktif", self.connected_branches)
    }

    pub fn compression_nodes_value(&self) -> String {
        format!(
            "{} / {} Online",
            self.online_compression_nodes, self.total_compression_nodes
        )
    }

    pub fn connection_status_label(&self) -> &'static str {
        if self.server_connected {
            "Server Terhubung"
        } else {
            "Server Terputus"
        }
    }
}

/// 24-hour server clock formatted with dot separators (HH.MM.SS).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ServerClock {
    seconds_since_midnight: u32,
}

impl ServerClock {
    const SECONDS_PER_DAY: u32 = 86_400;

    pub fn from_hms(hours: u32, minutes: u32, seconds: u32) -> Self {
        let total = hours * 3600 + minutes * 60 + seconds;
        Self {
            seconds_since_midnight: total % Self::SECONDS_PER_DAY,
        }
    }

    pub fn tick(&mut self) {
        self.seconds_since_midnight = (self.seconds_since_midnight + 1) % Self::SECONDS_PER_DAY;
    }

    pub fn format_wib(&self) -> String {
        let h = self.seconds_since_midnight / 3600;
        let m = (self.seconds_since_midnight % 3600) / 60;
        let s = self.seconds_since_midnight % 60;
        format!("{h:02}.{m:02}.{s:02}")
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn ticks_and_wraps_midnight() {
        let mut clock = ServerClock::from_hms(23, 59, 59);
        assert_eq!(clock.format_wib(), "23.59.59");
        clock.tick();
        assert_eq!(clock.format_wib(), "00.00.00");
    }
}
