mod bridge;
mod domain;
mod services;

use cxx_qt_lib::{QGuiApplication, QQmlApplicationEngine, QUrl};

fn configure_qt_environment() {
    // Use Basic style so custom QML control backgrounds render consistently across OS themes.
    if std::env::var_os("QT_QUICK_CONTROLS_STYLE").is_none() {
        std::env::set_var("QT_QUICK_CONTROLS_STYLE", "Basic");
    }

    // Force Qt Multimedia's FFmpeg backend with GPU hardware decoding and RTSP support.
    if std::env::var_os("QT_MEDIA_BACKEND").is_none() {
        std::env::set_var("QT_MEDIA_BACKEND", "ffmpeg");
    }
    if std::env::var_os("QT_FFMPEG_DECODING_HW_DEVICE_TYPES").is_none() {
        std::env::set_var("QT_FFMPEG_DECODING_HW_DEVICE_TYPES", "d3d11va,dxva2,qsv,cuda");
    }
    if std::env::var_os("QT_FFMPEG_PROTOCOL_WHITELIST").is_none() {
        std::env::set_var(
            "QT_FFMPEG_PROTOCOL_WHITELIST",
            "file,rtsp,rtsps,rtp,tcp,udp,http,https",
        );
    }
}

fn main() {
    configure_qt_environment();

    let mut app = QGuiApplication::new();
    let mut engine = QQmlApplicationEngine::new();

    if let Some(engine) = engine.as_mut() {
        engine.load(&QUrl::from("qrc:/qt/qml/com/vms/sentinel/qml/Main.qml"));
    }

    if let Some(app) = app.as_mut() {
        app.exec();
    }
}
