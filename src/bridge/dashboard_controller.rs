use core::pin::Pin;
use std::sync::{Arc, Mutex};

use cxx_qt::{CxxQtType, Threading};
use cxx_qt_lib::QString;

use crate::domain::dashboard::{BitrateRange, BitrateSeries, DashboardSnapshot};
use crate::services::dashboard_repository::{DashboardApiClient, DummyDashboardApiClient};
use crate::services::dashboard_service::DashboardService;

#[cxx_qt::bridge]
pub mod qobject {
    unsafe extern "C++" {
        include!("cxx-qt-lib/qstring.h");
        type QString = cxx_qt_lib::QString;
    }

    unsafe extern "RustQt" {
        #[qobject]
        #[qml_element]
        #[qproperty(bool, is_refreshing)]
        #[qproperty(QString, total_cameras_value)]
        #[qproperty(QString, total_cameras_sub)]
        #[qproperty(QString, active_branches_value)]
        #[qproperty(QString, active_branches_sub)]
        #[qproperty(i32, active_alarms_count)]
        #[qproperty(QString, active_alarms_sub)]
        #[qproperty(QString, storage_percent_value)]
        #[qproperty(QString, storage_detail_sub)]
        #[qproperty(QString, branch_count_label)]
        #[qproperty(QString, branches_json)]
        #[qproperty(QString, alarms_json)]
        #[qproperty(QString, chart_range_key)]
        #[qproperty(QString, chart_subtitle)]
        #[qproperty(QString, chart_json)]
        #[qproperty(QString, storage_summary_label)]
        #[qproperty(QString, storage_volumes_json)]
        type DashboardController = super::DashboardControllerRust;

        #[qinvokable]
        fn refresh_dashboard(self: Pin<&mut DashboardController>);

        #[qinvokable]
        fn set_chart_range(self: Pin<&mut DashboardController>, range_key: QString);

        #[qinvokable]
        fn acknowledge_alarm(self: Pin<&mut DashboardController>, alarm_id: QString);

        #[qsignal]
        fn toast_requested(self: Pin<&mut DashboardController>, message: QString);
    }

    impl cxx_qt::Threading for DashboardController {}
}

pub struct DashboardControllerRust {
    is_refreshing: bool,
    total_cameras_value: QString,
    total_cameras_sub: QString,
    active_branches_value: QString,
    active_branches_sub: QString,
    active_alarms_count: i32,
    active_alarms_sub: QString,
    storage_percent_value: QString,
    storage_detail_sub: QString,
    branch_count_label: QString,
    branches_json: QString,
    alarms_json: QString,
    chart_range_key: QString,
    chart_subtitle: QString,
    chart_json: QString,
    storage_summary_label: QString,
    storage_volumes_json: QString,
    service: Arc<Mutex<DashboardService<DummyDashboardApiClient>>>,
}

impl Default for DashboardControllerRust {
    fn default() -> Self {
        let initial_snap = DummyDashboardApiClient::instant()
            .fetch_dashboard(BitrateRange::Last24Hours)
            .expect("dummy dashboard snapshot");
        let service = DashboardService::with_initial_snapshot(
            DummyDashboardApiClient::default(),
            initial_snap.clone(),
        );

        let mut instance = Self {
            is_refreshing: false,
            total_cameras_value: QString::default(),
            total_cameras_sub: QString::default(),
            active_branches_value: QString::default(),
            active_branches_sub: QString::default(),
            active_alarms_count: 0,
            active_alarms_sub: QString::default(),
            storage_percent_value: QString::default(),
            storage_detail_sub: QString::default(),
            branch_count_label: QString::default(),
            branches_json: QString::from("[]"),
            alarms_json: QString::from("[]"),
            chart_range_key: QString::from("24h"),
            chart_subtitle: QString::default(),
            chart_json: QString::from("{}"),
            storage_summary_label: QString::default(),
            storage_volumes_json: QString::from("[]"),
            service: Arc::new(Mutex::new(service)),
        };

        instance.populate_fields(&initial_snap);
        instance
    }
}

impl DashboardControllerRust {
    fn populate_fields(&mut self, snap: &DashboardSnapshot) {
        self.total_cameras_value = QString::from(snap.kpi.total_cameras.to_string().as_str());
        self.total_cameras_sub = QString::from(snap.kpi.camera_breakdown().as_str());
        self.active_branches_value = QString::from(snap.kpi.active_branches.to_string().as_str());
        self.active_branches_sub = QString::from(snap.kpi.branches_label.as_str());
        self.active_alarms_count = snap.kpi.active_alarms as i32;
        self.active_alarms_sub = QString::from(snap.kpi.alarm_breakdown().as_str());
        self.storage_percent_value = QString::from(format!("{}%", snap.kpi.storage_percent).as_str());
        self.storage_detail_sub = QString::from(snap.kpi.storage_detail.as_str());
        self.branch_count_label =
            QString::from(format!("{} cabang terhubung", snap.branches.len()).as_str());
        self.branches_json = QString::from(
            serde_json::to_string(&snap.branches)
                .unwrap_or_else(|_| "[]".to_string())
                .as_str(),
        );
        self.alarms_json = QString::from(
            serde_json::to_string(&snap.alarms)
                .unwrap_or_else(|_| "[]".to_string())
                .as_str(),
        );
        self.chart_range_key = QString::from(snap.chart.range_key.as_str());
        self.chart_subtitle = QString::from(snap.chart.subtitle.as_str());
        self.chart_json = QString::from(
            serde_json::to_string(&snap.chart)
                .unwrap_or_else(|_| "{}".to_string())
                .as_str(),
        );
        self.storage_summary_label = QString::from(snap.storage_summary_label.as_str());
        self.storage_volumes_json = QString::from(
            serde_json::to_string(&snap.storage_volumes)
                .unwrap_or_else(|_| "[]".to_string())
                .as_str(),
        );
    }
}

impl qobject::DashboardController {
    pub fn refresh_dashboard(mut self: Pin<&mut Self>) {
        if *self.is_refreshing() {
            return;
        }
        self.as_mut().set_is_refreshing(true);

        let service_handle = Arc::clone(&self.rust().service);
        let qt_thread = self.qt_thread();

        std::thread::spawn(move || {
            let outcome = service_handle.lock().ok().and_then(|mut s| s.refresh().ok());
            let _ = qt_thread.queue(move |mut qobject| {
                qobject.as_mut().set_is_refreshing(false);
                if let Some(snap) = outcome {
                    qobject.as_mut().apply_snapshot(&snap);
                    qobject
                        .as_mut()
                        .toast_requested(QString::from("Data dashboard diperbarui"));
                }
            });
        });
    }

    pub fn set_chart_range(mut self: Pin<&mut Self>, range_key: QString) {
        let key = range_key.to_string();
        let outcome = self
            .rust()
            .service
            .lock()
            .ok()
            .and_then(|mut s| s.switch_chart_range(&key).ok());

        if let Some(series) = outcome {
            self.as_mut().apply_chart(&series);
        }
    }

    pub fn acknowledge_alarm(mut self: Pin<&mut Self>, alarm_id: QString) {
        let id = alarm_id.to_string();
        let outcome = self
            .rust()
            .service
            .lock()
            .ok()
            .and_then(|mut s| s.acknowledge_alarm(&id).ok())
            .flatten();

        if let Some(snap) = outcome {
            self.as_mut().apply_snapshot(&snap);
            self.as_mut()
                .toast_requested(QString::from("Alarm ditandai sudah dibaca"));
        }
    }

    fn apply_snapshot(mut self: Pin<&mut Self>, snap: &DashboardSnapshot) {
        self.as_mut()
            .set_total_cameras_value(QString::from(snap.kpi.total_cameras.to_string().as_str()));
        self.as_mut()
            .set_total_cameras_sub(QString::from(snap.kpi.camera_breakdown().as_str()));
        self.as_mut().set_active_branches_value(QString::from(
            snap.kpi.active_branches.to_string().as_str(),
        ));
        self.as_mut()
            .set_active_branches_sub(QString::from(snap.kpi.branches_label.as_str()));
        self.as_mut()
            .set_active_alarms_count(snap.kpi.active_alarms as i32);
        self.as_mut()
            .set_active_alarms_sub(QString::from(snap.kpi.alarm_breakdown().as_str()));
        self.as_mut().set_storage_percent_value(QString::from(
            format!("{}%", snap.kpi.storage_percent).as_str(),
        ));
        self.as_mut()
            .set_storage_detail_sub(QString::from(snap.kpi.storage_detail.as_str()));
        self.as_mut().set_branch_count_label(QString::from(
            format!("{} cabang terhubung", snap.branches.len()).as_str(),
        ));
        self.as_mut().set_branches_json(QString::from(
            serde_json::to_string(&snap.branches)
                .unwrap_or_else(|_| "[]".to_string())
                .as_str(),
        ));
        self.as_mut().set_alarms_json(QString::from(
            serde_json::to_string(&snap.alarms)
                .unwrap_or_else(|_| "[]".to_string())
                .as_str(),
        ));
        self.as_mut()
            .set_storage_summary_label(QString::from(snap.storage_summary_label.as_str()));
        self.as_mut().set_storage_volumes_json(QString::from(
            serde_json::to_string(&snap.storage_volumes)
                .unwrap_or_else(|_| "[]".to_string())
                .as_str(),
        ));
        self.as_mut().apply_chart(&snap.chart);
    }

    fn apply_chart(mut self: Pin<&mut Self>, chart: &BitrateSeries) {
        self.as_mut()
            .set_chart_range_key(QString::from(chart.range_key.as_str()));
        self.as_mut()
            .set_chart_subtitle(QString::from(chart.subtitle.as_str()));
        self.as_mut().set_chart_json(QString::from(
            serde_json::to_string(chart)
                .unwrap_or_else(|_| "{}".to_string())
                .as_str(),
        ));
    }
}
