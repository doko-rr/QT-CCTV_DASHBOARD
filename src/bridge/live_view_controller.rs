use core::pin::Pin;
use std::sync::Mutex;

use cxx_qt::CxxQtType;
use cxx_qt_lib::QString;

use crate::domain::live_view::{LiveViewState, StreamQuality};
use crate::services::live_view_service::{
    create_initial_live_view_state, DefaultLiveViewRepository, LiveViewRepository,
};
use crate::services::video_catalog::ensure_snapshots_dir_url;

#[cxx_qt::bridge]
pub mod qobject {
    unsafe extern "C++" {
        include!("cxx-qt-lib/qstring.h");
        type QString = cxx_qt_lib::QString;
    }

    unsafe extern "RustQt" {
        #[qobject]
        #[qml_element]
        #[qproperty(QString, active_branch_id)]
        #[qproperty(QString, branches_json)]
        #[qproperty(QString, branch_cameras_json)]
        #[qproperty(QString, visible_slots_json)]
        #[qproperty(i32, grid_size)]
        #[qproperty(QString, stream_quality)]
        #[qproperty(i32, focused_slot_index)]
        #[qproperty(QString, search_query)]
        #[qproperty(QString, snapshots_dir_url)]
        #[qproperty(QString, videos_dir_path)]
        #[qproperty(QString, video_backend_label)]
        type LiveViewController = super::LiveViewControllerRust;

        #[qinvokable]
        fn select_branch(self: Pin<&mut LiveViewController>, branch_id: QString, emit_toast: bool);

        #[qinvokable]
        fn change_grid_size(self: Pin<&mut LiveViewController>, size: i32);

        #[qinvokable]
        fn change_stream_quality(self: Pin<&mut LiveViewController>, quality: QString);

        #[qinvokable]
        fn update_search_query(self: Pin<&mut LiveViewController>, query: QString);

        #[qinvokable]
        fn assign_slot(self: Pin<&mut LiveViewController>, slot_index: i32, camera_id: QString);

        #[qinvokable]
        fn clear_slot(self: Pin<&mut LiveViewController>, slot_index: i32);

        #[qinvokable]
        fn toggle_focus_slot(self: Pin<&mut LiveViewController>, slot_index: i32);

        #[qinvokable]
        fn exit_focus(self: Pin<&mut LiveViewController>);

        #[qinvokable]
        fn autofill_slots(self: Pin<&mut LiveViewController>);

        #[qinvokable]
        fn refresh_feeds(self: Pin<&mut LiveViewController>);

        #[qinvokable]
        fn notify_snapshot_saved(self: Pin<&mut LiveViewController>, camera_name: QString);

        #[qsignal]
        fn toast_requested(self: Pin<&mut LiveViewController>, message: QString);
    }
}

pub struct LiveViewControllerRust {
    active_branch_id: QString,
    branches_json: QString,
    branch_cameras_json: QString,
    visible_slots_json: QString,
    grid_size: i32,
    stream_quality: QString,
    focused_slot_index: i32,
    search_query: QString,
    snapshots_dir_url: QString,
    videos_dir_path: QString,
    video_backend_label: QString,
    state: Mutex<LiveViewState>,
}

impl Default for LiveViewControllerRust {
    fn default() -> Self {
        let repo = DefaultLiveViewRepository::from_workspace();
        let videos_dir_path = repo.videos_dir_display();
        let state = create_initial_live_view_state(&repo);

        let branches_json = serde_json::to_string(&state.branch_infos()).unwrap_or_else(|_| "[]".into());
        let branch_cameras_json =
            serde_json::to_string(&state.active_branch_cameras()).unwrap_or_else(|_| "[]".into());
        let visible_slots_json =
            serde_json::to_string(&state.visible_slots()).unwrap_or_else(|_| "[]".into());

        Self {
            active_branch_id: QString::from(state.active_branch_id()),
            branches_json: QString::from(branches_json.as_str()),
            branch_cameras_json: QString::from(branch_cameras_json.as_str()),
            visible_slots_json: QString::from(visible_slots_json.as_str()),
            grid_size: state.grid_size() as i32,
            stream_quality: QString::from(state.quality().as_key()),
            focused_slot_index: state.focused_slot_index().map(|i| i as i32).unwrap_or(-1),
            search_query: QString::from(state.search_query()),
            snapshots_dir_url: QString::from(ensure_snapshots_dir_url().as_str()),
            videos_dir_path: QString::from(videos_dir_path.as_str()),
            video_backend_label: QString::from("FFmpeg GPU (D3D11VA / DXVA2)"),
            state: Mutex::new(state),
        }
    }
}

impl qobject::LiveViewController {
    pub fn select_branch(mut self: Pin<&mut Self>, branch_id: QString, emit_toast: bool) {
        let id = branch_id.to_string();
        let label = {
            let mut guard = self.rust().state.lock().expect("LiveViewState poisoned");
            if !guard.select_branch(&id) {
                return;
            }
            guard
                .branch_infos()
                .into_iter()
                .find(|b| b.id == guard.active_branch_id())
                .map(|b| b.label)
                .unwrap_or_default()
        };

        self.as_mut().sync_properties();
        if emit_toast && !label.is_empty() {
            self.as_mut()
                .toast_requested(QString::from(format!("Cabang aktif: {label}").as_str()));
        }
    }

    pub fn change_grid_size(mut self: Pin<&mut Self>, size: i32) {
        if size <= 0 {
            return;
        }
        {
            let mut guard = self.rust().state.lock().expect("LiveViewState poisoned");
            guard.set_grid_size(size as usize);
        }
        self.as_mut().sync_properties();
    }

    pub fn change_stream_quality(mut self: Pin<&mut Self>, quality: QString) {
        let parsed = StreamQuality::from_key(&quality.to_string());
        {
            let mut guard = self.rust().state.lock().expect("LiveViewState poisoned");
            guard.set_stream_quality(parsed);
        }
        self.as_mut().sync_properties();
    }

    pub fn update_search_query(mut self: Pin<&mut Self>, query: QString) {
        let raw = query.to_string();
        {
            let mut guard = self.rust().state.lock().expect("LiveViewState poisoned");
            guard.set_search_query(&raw);
        }
        self.as_mut().sync_properties();
    }

    pub fn assign_slot(mut self: Pin<&mut Self>, slot_index: i32, camera_id: QString) {
        if slot_index < 0 {
            return;
        }
        let cid = camera_id.to_string();
        let assigned_name = {
            let mut guard = self.rust().state.lock().expect("LiveViewState poisoned");
            if !guard.assign_slot(slot_index as usize, &cid) {
                return;
            }
            guard
                .active_branch_cameras()
                .into_iter()
                .find(|c| c.id == cid)
                .map(|c| c.name)
                .unwrap_or(cid)
        };
        self.as_mut().sync_properties();
        self.as_mut().toast_requested(QString::from(
            format!("Kamera '{assigned_name}' ditambahkan ke slot").as_str(),
        ));
    }

    pub fn clear_slot(mut self: Pin<&mut Self>, slot_index: i32) {
        if slot_index < 0 {
            return;
        }
        {
            let mut guard = self.rust().state.lock().expect("LiveViewState poisoned");
            guard.clear_slot(slot_index as usize);
        }
        self.as_mut().sync_properties();
    }

    pub fn toggle_focus_slot(mut self: Pin<&mut Self>, slot_index: i32) {
        if slot_index < 0 {
            return;
        }
        {
            let mut guard = self.rust().state.lock().expect("LiveViewState poisoned");
            guard.toggle_focus(slot_index as usize);
        }
        self.as_mut().sync_properties();
    }

    pub fn exit_focus(mut self: Pin<&mut Self>) {
        {
            let mut guard = self.rust().state.lock().expect("LiveViewState poisoned");
            guard.exit_focus();
        }
        self.as_mut().sync_properties();
    }

    pub fn autofill_slots(mut self: Pin<&mut Self>) {
        let filled = {
            let mut guard = self.rust().state.lock().expect("LiveViewState poisoned");
            guard.autofill_empty_slots()
        };
        self.as_mut().sync_properties();
        let msg = if filled > 0 {
            "Slot kosong diisi otomatis"
        } else {
            "Semua slot sudah terisi"
        };
        self.as_mut().toast_requested(QString::from(msg));
    }

    pub fn refresh_feeds(mut self: Pin<&mut Self>) {
        // Reload video catalog in case new MP4/RTSP streams were added to `videos/`.
        let repo = DefaultLiveViewRepository::from_workspace();
        let new_branches = repo.load_branches();
        {
            let mut guard = self.rust().state.lock().expect("LiveViewState poisoned");
            let prev_branch = guard.active_branch_id().to_string();
            let prev_grid = guard.grid_size();
            let prev_quality = guard.quality();
            let prev_query = guard.search_query().to_string();

            *guard = LiveViewState::new(new_branches);
            guard.select_branch(&prev_branch);
            guard.set_grid_size(prev_grid);
            guard.set_stream_quality(prev_quality);
            guard.set_search_query(&prev_query);
        }
        self.as_mut().sync_properties();
        self.as_mut()
            .toast_requested(QString::from("Status feed kamera diperbarui"));
    }

    pub fn notify_snapshot_saved(self: Pin<&mut Self>, camera_name: QString) {
        let name = camera_name.to_string();
        self.toast_requested(QString::from(
            format!("Snapshot tersimpan \u{00B7} {name}").as_str(),
        ));
    }

    fn sync_properties(mut self: Pin<&mut Self>) {
        let (branch_id, branches, cameras, slots, grid_size, quality, focused, query) = {
            let guard = self.rust().state.lock().expect("LiveViewState poisoned");
            (
                guard.active_branch_id().to_string(),
                serde_json::to_string(&guard.branch_infos()).unwrap_or_else(|_| "[]".into()),
                serde_json::to_string(&guard.active_branch_cameras())
                    .unwrap_or_else(|_| "[]".into()),
                serde_json::to_string(&guard.visible_slots()).unwrap_or_else(|_| "[]".into()),
                guard.grid_size() as i32,
                guard.quality().as_key().to_string(),
                guard.focused_slot_index().map(|i| i as i32).unwrap_or(-1),
                guard.search_query().to_string(),
            )
        };

        self.as_mut()
            .set_active_branch_id(QString::from(branch_id.as_str()));
        self.as_mut()
            .set_branches_json(QString::from(branches.as_str()));
        self.as_mut()
            .set_branch_cameras_json(QString::from(cameras.as_str()));
        self.as_mut()
            .set_visible_slots_json(QString::from(slots.as_str()));
        self.as_mut().set_grid_size(grid_size);
        self.as_mut()
            .set_stream_quality(QString::from(quality.as_str()));
        self.as_mut().set_focused_slot_index(focused);
        self.as_mut()
            .set_search_query(QString::from(query.as_str()));
    }
}
