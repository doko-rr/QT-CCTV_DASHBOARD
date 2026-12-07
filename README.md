# VMS Sentinel — Qt Quick 6 + Rust (`cxx-qt`)

Implementasi desktop native untuk halaman autentikasi VMS Sentinel (`code.htm`) menggunakan Qt Quick 6 dan backend Rust (`cxx-qt`), dengan pemisahan layer domain, service, bridge ViewModel, dan UI QML.

## Struktur Proyek
- `src/domain/`: Logika bisnis murni (`auth`, `operational_status`) tanpa dependensi Qt.
- `src/services/`: Trait port & implementasi autentikasi serta telemetri sistem.
- `src/bridge/`: Controller `cxx-qt` (`AuthController`, `SystemStatusController`) untuk binding QML.
- `qml/theme/`: Token desain terpusat (`VmsTheme` singleton via `qml/theme.qrc`).
- `qml/components/`: Komponen UI reusable termasuk ikon vektor (`VmsIcon.qml`).
- `qml/views/`: Halaman `LoginView.qml` dan `WorkspacePlaceholderView.qml`.

## Menjalankan Proyek (Windows + Qt 6.8.3)
```powershell
$env:QMAKE = "C:\Qt\6.8.3\msvc2022_64\bin\qmake.exe"
$env:PATH = "C:\Qt\6.8.3\msvc2022_64\bin;" + $env:PATH
cargo test
cargo run
```

## Akun Uji (Mock)
- **Operator** (rute `live_view`): username mengandung `operator` atau `sari` (misal `operator.sari@vms.internal`).
- **Administrator** (rute `dashboard`): username lain (misal `admin@vms.internal`).
- **Simulasi gagal & lockout**: masukkan kata sandi `salah` (terkunci otomatis setelah 5 kali gagal).
