use crate::domain::live_view::{BranchCatalog, CameraFeed, LiveViewState};
use crate::services::video_catalog::VideoMediaCatalog;

/// Port for loading branch/camera definitions and stream endpoints.
pub trait LiveViewRepository: Send + Sync {
    fn load_branches(&self) -> Vec<BranchCatalog>;
}

/// Default repository pairing facility camera rosters with local MP4 demos and RTSP endpoints.
#[derive(Debug, Clone)]
pub struct DefaultLiveViewRepository {
    catalog: VideoMediaCatalog,
}

impl DefaultLiveViewRepository {
    pub fn new(catalog: VideoMediaCatalog) -> Self {
        Self { catalog }
    }

    pub fn from_workspace() -> Self {
        Self::new(VideoMediaCatalog::load_default())
    }

    pub fn videos_dir_display(&self) -> String {
        self.catalog.videos_dir_display()
    }

    fn build_cameras(
        &self,
        branch_id: &str,
        ip_prefix: &str,
        specs: &[(&str, &str)],
    ) -> Vec<CameraFeed> {
        specs
            .iter()
            .enumerate()
            .map(|(idx, (id, name))| {
                let ip_last = 101 + idx;
                let default_main = format!(
                    "rtsp://admin:vms@{ip_prefix}.{ip_last}:554/Streaming/Channels/101"
                );
                let default_sub = format!(
                    "rtsp://admin:vms@{ip_prefix}.{ip_last}:554/Streaming/Channels/102"
                );

                let override_cfg = self.catalog.rtsp_override(id);
                let use_rtsp = override_cfg.map(|o| o.use_rtsp).unwrap_or(false);
                let rtsp_main_url = override_cfg
                    .filter(|o| !o.rtsp_main.is_empty())
                    .map(|o| o.rtsp_main.clone())
                    .unwrap_or(default_main);
                let rtsp_sub_url = override_cfg
                    .filter(|o| !o.rtsp_sub.is_empty())
                    .map(|o| o.rtsp_sub.clone())
                    .unwrap_or(default_sub);

                CameraFeed {
                    id: (*id).to_string(),
                    branch_id: branch_id.to_string(),
                    name: (*name).to_string(),
                    ip_address: format!("{ip_prefix}.{ip_last}"),
                    local_url: self.catalog.resolve_local_video_url(id, idx),
                    rtsp_main_url,
                    rtsp_sub_url,
                    use_rtsp,
                }
            })
            .collect()
    }
}

impl LiveViewRepository for DefaultLiveViewRepository {
    fn load_branches(&self) -> Vec<BranchCatalog> {
        let cbn2_specs = [
            ("area-gas", "Area Gas"),
            ("area-gudang", "Area Gudang"),
            ("balong", "Balong"),
            ("cuci-ompreng", "Cuci Ompreng"),
            ("koridor-1", "Koridor 1"),
            ("koridor-2", "Koridor 2"),
            ("loading", "Loading"),
            ("lobby", "Lobby"),
            ("loby", "Loby"),
            ("loker", "Loker"),
            ("office", "Office"),
            ("packing-1", "Packing 1"),
            ("packing-2", "Packing 2"),
            ("parkiran", "Parkiran"),
            ("produksi", "Produksi"),
            ("produksi-2", "Produksi 2"),
            ("produksi-3", "Produksi 3"),
            ("r-meeting", "R. Meeting"),
        ];

        let cbn1_specs = [
            ("cbn1-gerbang", "Gerbang Utama"),
            ("cbn1-lobby", "Lobby Utama"),
            ("cbn1-parkir-a", "Parkiran Barat"),
            ("cbn1-parkir-b", "Parkiran Timur"),
            ("cbn1-gudang-a", "Gudang A"),
            ("cbn1-gudang-b", "Gudang B"),
            ("cbn1-loading-1", "Loading Dock 1"),
            ("cbn1-loading-2", "Loading Dock 2"),
            ("cbn1-produksi-1", "Produksi Line 1"),
            ("cbn1-produksi-2", "Produksi Line 2"),
            ("cbn1-koridor-a", "Koridor A"),
            ("cbn1-koridor-b", "Koridor B"),
            ("cbn1-office", "Kantor Pusat"),
            ("cbn1-server", "Ruang Server"),
            ("cbn1-pintu-blkg", "Pintu Belakang"),
        ];

        let bdg1_specs = [
            ("bdg1-gerbang", "Gerbang Gudang"),
            ("bdg1-dock-1", "Loading Bay 1"),
            ("bdg1-dock-2", "Loading Bay 2"),
            ("bdg1-rak-a", "Zona Rak A"),
            ("bdg1-rak-b", "Zona Rak B"),
            ("bdg1-rak-c", "Zona Rak C"),
            ("bdg1-packing", "Area Packing"),
            ("bdg1-staging", "Area Staging"),
            ("bdg1-parkir", "Area Parkir Truk"),
            ("bdg1-office", "Pos Keamanan"),
            ("bdg1-koridor", "Koridor Barat"),
            ("bdg1-gen", "Area Genset"),
        ];

        vec![
            BranchCatalog {
                id: "cbn2".to_string(),
                label: "CBN2 - Citapen (18)".to_string(),
                cameras: self.build_cameras("cbn2", "192.168.10", &cbn2_specs),
            },
            BranchCatalog {
                id: "cbn1".to_string(),
                label: "CBN1 - Cibinong Utama (15)".to_string(),
                cameras: self.build_cameras("cbn1", "192.168.12", &cbn1_specs),
            },
            BranchCatalog {
                id: "bdg1".to_string(),
                label: "BDG1 - Gudang Rancaekek (12)".to_string(),
                cameras: self.build_cameras("bdg1", "192.168.14", &bdg1_specs),
            },
        ]
    }
}

pub fn create_initial_live_view_state(repo: &dyn LiveViewRepository) -> LiveViewState {
    LiveViewState::new(repo.load_branches())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn loads_all_three_branches_matching_prd_and_html() {
        let repo = DefaultLiveViewRepository::from_workspace();
        let branches = repo.load_branches();
        assert_eq!(branches.len(), 3);
        assert_eq!(branches[0].cameras.len(), 18);
        assert_eq!(branches[1].cameras.len(), 15);
        assert_eq!(branches[2].cameras.len(), 12);
        assert!(!branches[0].cameras[0].local_url.is_empty());
    }
}
