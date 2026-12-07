use core::pin::Pin;
use std::sync::{
    atomic::{AtomicBool, Ordering},
    Arc,
};
use std::time::Duration;

use cxx_qt::{CxxQtType, Threading};
use cxx_qt_lib::QString;

use crate::domain::operational_status::ServerClock;
use crate::services::telemetry_service::{MockTelemetryProvider, TelemetryProvider};

#[cxx_qt::bridge]
pub mod qobject {
    unsafe extern "C++" {
        include!("cxx-qt-lib/qstring.h");
        type QString = cxx_qt_lib::QString;
    }

    unsafe extern "RustQt" {
        #[qobject]
        #[qml_element]
        #[qproperty(QString, active_cameras_label)]
        #[qproperty(QString, connected_branches_label)]
        #[qproperty(QString, compression_nodes_label)]
        #[qproperty(QString, footer_prefix_label)]
        #[qproperty(QString, server_clock_text)]
        type SystemStatusController = super::SystemStatusControllerRust;
    }

    impl cxx_qt::Threading for SystemStatusController {}
    impl cxx_qt::Initialize for SystemStatusController {}
}

pub struct SystemStatusControllerRust {
    active_cameras_label: QString,
    connected_branches_label: QString,
    compression_nodes_label: QString,
    footer_prefix_label: QString,
    server_clock_text: QString,
    initial_clock: ServerClock,
    stop_flag: Arc<AtomicBool>,
}

impl Default for SystemStatusControllerRust {
    fn default() -> Self {
        let provider = MockTelemetryProvider;
        let snapshot = provider.current_snapshot();
        let initial_clock = provider.initial_server_clock();

        let footer_prefix = format!(
            "{} · {} · Waktu Server",
            snapshot.app_version,
            snapshot.connection_status_label()
        );

        Self {
            active_cameras_label: QString::from(snapshot.active_cameras_badge().as_str()),
            connected_branches_label: QString::from(snapshot.connected_branches_value().as_str()),
            compression_nodes_label: QString::from(snapshot.compression_nodes_value().as_str()),
            footer_prefix_label: QString::from(footer_prefix.as_str()),
            server_clock_text: QString::from(initial_clock.format_wib().as_str()),
            initial_clock,
            stop_flag: Arc::new(AtomicBool::new(false)),
        }
    }
}

impl Drop for SystemStatusControllerRust {
    fn drop(&mut self) {
        self.stop_flag.store(true, Ordering::Relaxed);
    }
}

impl cxx_qt::Initialize for qobject::SystemStatusController {
    fn initialize(self: Pin<&mut Self>) {
        let stop_flag = Arc::clone(&self.rust().stop_flag);
        let mut clock = self.rust().initial_clock;
        let qt_thread = self.qt_thread();

        std::thread::spawn(move || {
            while !stop_flag.load(Ordering::Relaxed) {
                std::thread::sleep(Duration::from_secs(1));
                if stop_flag.load(Ordering::Relaxed) {
                    break;
                }

                clock.tick();
                let formatted = clock.format_wib();

                let queued = qt_thread.queue(move |mut qobject| {
                    qobject
                        .as_mut()
                        .set_server_clock_text(QString::from(formatted.as_str()));
                });

                if queued.is_err() {
                    break;
                }
            }
        });
    }
}
