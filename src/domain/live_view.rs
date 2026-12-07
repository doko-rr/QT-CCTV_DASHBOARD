use serde::Serialize;

/// Stream resolution mode selected from the Live View toolbar.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum StreamQuality {
    Auto,
    Main,
    Sub,
}

impl StreamQuality {
    pub fn from_key(key: &str) -> Self {
        match key.to_ascii_lowercase().as_str() {
            "main" | "main 1080p" => Self::Main,
            "sub" | "sub 480p" => Self::Sub,
            _ => Self::Auto,
        }
    }

    pub fn as_key(&self) -> &'static str {
        match self {
            Self::Auto => "auto",
            Self::Main => "main",
            Self::Sub => "sub",
        }
    }

    /// Uses Sub stream automatically on dense grids (>= 9 tiles) to preserve GPU/network headroom.
    pub fn effective_profile_label(&self, effective_grid_size: usize) -> &'static str {
        match self {
            Self::Main => "Main 1080p",
            Self::Sub => "Sub 480p",
            Self::Auto => {
                if effective_grid_size >= 9 {
                    "Sub 480p"
                } else {
                    "Main 1080p"
                }
            }
        }
    }

    pub fn prefers_sub_stream(&self, effective_grid_size: usize) -> bool {
        match self {
            Self::Main => false,
            Self::Sub => true,
            Self::Auto => effective_grid_size >= 9,
        }
    }
}

/// Camera stream definition supporting local MP4 demos and live RTSP links.
#[derive(Debug, Clone, Serialize)]
pub struct CameraFeed {
    pub id: String,
    pub branch_id: String,
    pub name: String,
    pub ip_address: String,
    pub local_url: String,
    pub rtsp_main_url: String,
    pub rtsp_sub_url: String,
    pub use_rtsp: bool,
}

impl CameraFeed {
    pub fn resolve_stream_url(
        &self,
        quality: StreamQuality,
        effective_grid_size: usize,
    ) -> (String, &'static str) {
        if self.use_rtsp {
            let url = if quality.prefers_sub_stream(effective_grid_size)
                && !self.rtsp_sub_url.is_empty()
            {
                &self.rtsp_sub_url
            } else {
                &self.rtsp_main_url
            };
            (url.clone(), "RTSP")
        } else {
            (self.local_url.clone(), "MP4")
        }
    }
}

/// Compact camera option exposed to empty-tile dropdowns in QML.
#[derive(Debug, Clone, Serialize)]
pub struct CameraOption {
    pub id: String,
    pub name: String,
}

/// Branch option displayed in the Live View branch selector.
#[derive(Debug, Clone, Serialize)]
pub struct BranchInfo {
    pub id: String,
    pub label: String,
    pub camera_count: usize,
}

/// Internal branch catalog holding all cameras belonging to one facility.
#[derive(Debug, Clone)]
pub struct BranchCatalog {
    pub id: String,
    pub label: String,
    pub cameras: Vec<CameraFeed>,
}

/// Resolved grid slot serialized to QML for active or empty tile rendering.
#[derive(Debug, Clone, Serialize)]
pub struct ResolvedSlot {
    pub slot_index: usize,
    pub camera_id: String,
    pub camera_name: String,
    pub ip_address: String,
    pub stream_url: String,
    pub source_kind: String,
    pub quality_label: String,
    pub is_empty: bool,
    pub is_visible: bool,
}

/// Stateful Live View grid manager independent of Qt.
#[derive(Debug, Clone)]
pub struct LiveViewState {
    branches: Vec<BranchCatalog>,
    active_branch_id: String,
    slots: Vec<Option<String>>,
    grid_size: usize,
    quality: StreamQuality,
    focused_slot_index: Option<usize>,
    search_query: String,
}

impl LiveViewState {
    pub const MAX_SLOTS: usize = 32;

    pub fn new(branches: Vec<BranchCatalog>) -> Self {
        let first_branch = branches
            .first()
            .map(|b| b.id.clone())
            .unwrap_or_else(|| "cbn2".to_string());

        let mut state = Self {
            branches,
            active_branch_id: first_branch.clone(),
            slots: vec![None; Self::MAX_SLOTS],
            grid_size: 25,
            quality: StreamQuality::Auto,
            focused_slot_index: None,
            search_query: String::new(),
        };
        state.populate_slots_for_branch(&first_branch);
        state
    }

    pub fn active_branch_id(&self) -> &str {
        &self.active_branch_id
    }

    pub fn grid_size(&self) -> usize {
        self.grid_size
    }

    pub fn quality(&self) -> StreamQuality {
        self.quality
    }

    pub fn focused_slot_index(&self) -> Option<usize> {
        self.focused_slot_index
    }

    pub fn search_query(&self) -> &str {
        &self.search_query
    }

    pub fn branch_infos(&self) -> Vec<BranchInfo> {
        self.branches
            .iter()
            .map(|b| BranchInfo {
                id: b.id.clone(),
                label: b.label.clone(),
                camera_count: b.cameras.len(),
            })
            .collect()
    }

    pub fn active_branch_cameras(&self) -> Vec<CameraOption> {
        self.current_branch()
            .map(|b| {
                b.cameras
                    .iter()
                    .map(|c| CameraOption {
                        id: c.id.clone(),
                        name: c.name.clone(),
                    })
                    .collect()
            })
            .unwrap_or_default()
    }

    pub fn select_branch(&mut self, branch_id: &str) -> bool {
        let resolved_id = self.resolve_branch_id(branch_id);
        let Some(target) = resolved_id else {
            return false;
        };
        self.active_branch_id = target.clone();
        self.focused_slot_index = None;
        self.populate_slots_for_branch(&target);
        true
    }

    pub fn set_grid_size(&mut self, size: usize) {
        self.grid_size = match size {
            1 | 4 | 9 | 16 | 25 | 32 => size,
            _ => 25,
        };
        self.focused_slot_index = None;
    }

    pub fn set_stream_quality(&mut self, quality: StreamQuality) {
        self.quality = quality;
    }

    pub fn set_search_query(&mut self, query: &str) {
        self.search_query = query.trim().to_ascii_lowercase();
        self.focused_slot_index = None;
    }

    pub fn assign_slot(&mut self, slot_index: usize, camera_id: &str) -> bool {
        if slot_index >= self.slots.len() || camera_id.is_empty() {
            return false;
        }
        let exists = self
            .current_branch()
            .map(|b| b.cameras.iter().any(|c| c.id == camera_id))
            .unwrap_or(false);
        if !exists {
            return false;
        }
        self.slots[slot_index] = Some(camera_id.to_string());
        true
    }

    pub fn clear_slot(&mut self, slot_index: usize) -> bool {
        if slot_index >= self.slots.len() {
            return false;
        }
        self.slots[slot_index] = None;
        if self.focused_slot_index == Some(slot_index) {
            self.focused_slot_index = None;
        }
        true
    }

    pub fn toggle_focus(&mut self, slot_index: usize) {
        if slot_index >= self.slots.len() {
            return;
        }
        if self.focused_slot_index == Some(slot_index) {
            self.focused_slot_index = None;
        } else if self.slots[slot_index].is_some() {
            self.focused_slot_index = Some(slot_index);
        }
    }

    pub fn exit_focus(&mut self) {
        self.focused_slot_index = None;
    }

    /// Fills any empty visible slots cyclically from the active branch's camera list.
    pub fn autofill_empty_slots(&mut self) -> usize {
        let cam_ids: Vec<String> = self
            .current_branch()
            .map(|b| b.cameras.iter().map(|c| c.id.clone()).collect())
            .unwrap_or_default();
        if cam_ids.is_empty() {
            return 0;
        }

        let limit = self.visible_slot_limit();
        let mut filled = 0;
        for idx in 0..limit {
            if self.slots[idx].is_none() {
                self.slots[idx] = Some(cam_ids[idx % cam_ids.len()].clone());
                filled += 1;
            }
        }
        filled
    }

    pub fn visible_slots(&self) -> Vec<ResolvedSlot> {
        let Some(branch) = self.current_branch() else {
            return Vec::new();
        };

        let effective_grid = if self.focused_slot_index.is_some() {
            1
        } else {
            self.grid_size
        };
        let quality_label = self.quality.effective_profile_label(effective_grid);

        // Always emit stable slot positions up to the active preset limit so QML delegates stay mounted.
        let limit = self.visible_slot_limit();
        let mut out = Vec::with_capacity(limit);

        for slot_index in 0..limit {
            let cam_opt = self.slots[slot_index]
                .as_ref()
                .and_then(|cid| branch.cameras.iter().find(|c| &c.id == cid));

            let visible_for_focus = match self.focused_slot_index {
                Some(focused) => focused == slot_index,
                None => true,
            };

            if let Some(cam) = cam_opt {
                let matches_search = self.search_query.is_empty()
                    || cam.name.to_ascii_lowercase().contains(&self.search_query);
                let (stream_url, source_kind) =
                    cam.resolve_stream_url(self.quality, effective_grid);
                out.push(ResolvedSlot {
                    slot_index,
                    camera_id: cam.id.clone(),
                    camera_name: cam.name.clone(),
                    ip_address: cam.ip_address.clone(),
                    stream_url,
                    source_kind: source_kind.to_string(),
                    quality_label: quality_label.to_string(),
                    is_empty: false,
                    is_visible: visible_for_focus && matches_search,
                });
            } else {
                out.push(ResolvedSlot {
                    slot_index,
                    camera_id: String::new(),
                    camera_name: String::new(),
                    ip_address: String::new(),
                    stream_url: String::new(),
                    source_kind: String::new(),
                    quality_label: quality_label.to_string(),
                    is_empty: true,
                    is_visible: visible_for_focus && self.search_query.is_empty(),
                });
            }
        }
        out
    }

    fn visible_slot_limit(&self) -> usize {
        match self.grid_size {
            // Preset 25 matches the 5x4 dense matrix (18 active + 2 empty slots) from LiveView.html.
            25 => 20,
            other => other.min(Self::MAX_SLOTS),
        }
    }

    fn current_branch(&self) -> Option<&BranchCatalog> {
        self.branches
            .iter()
            .find(|b| b.id == self.active_branch_id)
    }

    fn resolve_branch_id(&self, branch_id: &str) -> Option<String> {
        if self.branches.iter().any(|b| b.id == branch_id) {
            return Some(branch_id.to_string());
        }
        // Fallback alias if Dashboard passes "cbn3" -> map to "bdg1" or first matching branch.
        if branch_id == "cbn3" {
            return self.branches.last().map(|b| b.id.clone());
        }
        None
    }

    fn populate_slots_for_branch(&mut self, branch_id: &str) {
        self.slots.fill(None);
        let Some(branch) = self.branches.iter().find(|b| b.id == branch_id) else {
            return;
        };
        for (idx, cam) in branch.cameras.iter().take(Self::MAX_SLOTS).enumerate() {
            self.slots[idx] = Some(cam.id.clone());
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn sample_branches() -> Vec<BranchCatalog> {
        let cameras = (1..=18)
            .map(|i| CameraFeed {
                id: format!("cam-{i}"),
                branch_id: "cbn2".to_string(),
                name: format!("Kamera {i}"),
                ip_address: format!("192.168.10.{i}"),
                local_url: format!("file:///videos/cam-{i}.mp4"),
                rtsp_main_url: format!("rtsp://192.168.10.{i}:554/main"),
                rtsp_sub_url: format!("rtsp://192.168.10.{i}:554/sub"),
                use_rtsp: i == 1,
            })
            .collect();

        vec![BranchCatalog {
            id: "cbn2".to_string(),
            label: "CBN2 - Citapen (18)".to_string(),
            cameras,
        }]
    }

    #[test]
    fn preset_25_displays_18_active_and_2_empty_slots() {
        let state = LiveViewState::new(sample_branches());
        let slots = state.visible_slots();
        assert_eq!(slots.len(), 20);
        assert_eq!(slots.iter().filter(|s| !s.is_empty).count(), 18);
        assert_eq!(slots.iter().filter(|s| s.is_empty).count(), 2);
    }

    #[test]
    fn autofill_populates_empty_slots_and_auto_quality_uses_sub_for_dense_grid() {
        let mut state = LiveViewState::new(sample_branches());
        assert_eq!(state.autofill_empty_slots(), 2);
        let slots = state.visible_slots();
        assert!(slots.iter().all(|s| !s.is_empty));
        assert_eq!(slots[0].quality_label, "Sub 480p");
        assert!(slots[0].stream_url.ends_with("/sub"));

        state.toggle_focus(0);
        let visible_after_focus: Vec<_> = state
            .visible_slots()
            .into_iter()
            .filter(|s| s.is_visible)
            .collect();
        assert_eq!(visible_after_focus.len(), 1);
        assert_eq!(visible_after_focus[0].quality_label, "Main 1080p");
        assert!(visible_after_focus[0].stream_url.ends_with("/main"));
    }

    #[test]
    fn clearing_slot_keeps_other_slot_indices_and_urls_unchanged() {
        let mut state = LiveViewState::new(sample_branches());
        let before = state.visible_slots();
        assert!(state.clear_slot(2));
        let after = state.visible_slots();

        assert_eq!(after.len(), before.len());
        assert!(after[2].is_empty);
        assert_eq!(after[0].stream_url, before[0].stream_url);
        assert_eq!(after[1].stream_url, before[1].stream_url);
        assert_eq!(after[3].stream_url, before[3].stream_url);

        state.set_search_query("Kamera 1");
        let searched = state.visible_slots();
        assert_eq!(searched.len(), 20);
        assert!(searched[0].is_visible);
        assert!(!searched[1].is_visible);
    }
}
