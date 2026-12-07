# VMS Sentinel — Qt Quick 6 + Rust (`cxx-qt`)

Implementasi aplikasi desktop native untuk **VMS Sentinel** menggunakan **Qt Quick 6** dan backend **Rust (`cxx-qt`)**, dengan arsitektur berlapis yang memisahkan logika domain, service, bridge ViewModel, dan antarmuka QML.

---

## Demo Aplikasi

https://github.com/user-attachments/assets/e3de5dfa-4ada-4c92-b635-6a43747a1266

---

## Struktur Proyek

| Direktori | Tanggung Jawab |
| :--- | :--- |
| `src/domain/` | Logika bisnis murni (`auth`, `operational_status`) tanpa dependensi Qt. |
| `src/services/` | Trait port serta implementasi layanan autentikasi dan telemetri sistem. |
| `src/bridge/` | Controller `cxx-qt` (`AuthController`, `SystemStatusController`) untuk binding ke QML. |
| `qml/theme/` | Token desain terpusat (`VmsTheme` singleton melalui `qml/theme.qrc`). |
| `qml/components/` | Komponen UI reusable, termasuk ikon vektor (`VmsIcon.qml`). |
| `qml/views/` | Tampilan halaman utama (`LoginView.qml` dan `WorkspacePlaceholderView.qml`). |

---

## Menjalankan Proyek (Windows + Qt 6.8.3)

Pastikan toolchain MSVC, Rust, dan Qt 6.8.3 sudah terpasang, lalu jalankan perintah berikut di PowerShell dari direktori root proyek:

```powershell
$env:QMAKE = "C:\Qt\6.8.3\msvc2022_64\bin\qmake.exe"
$env:PATH = "C:\Qt\6.8.3\msvc2022_64\bin;" + $env:PATH
cargo test
cargo run
```

---

## Akun Uji (Mock)

| Peran / Skenario | Rute Tujuan | Kredensial Pengujian |
| :--- | :--- | :--- |
| **Operator** | `live_view` | Username mengandung `operator` atau `sari` (misal: `operator.sari@vms.internal`) |
| **Administrator** | `dashboard` | Username lainnya (misal: `admin@vms.internal`) |
| **Simulasi Gagal & Lockout** | — | Gunakan kata sandi `salah` (akun terkunci otomatis setelah 5 kali gagal) |
