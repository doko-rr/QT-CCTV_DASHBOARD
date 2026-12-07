# Folder Video Demo & Konfigurasi RTSP

Letakkan file video demo (`.mp4`, `.mkv`, `.webm`, `.avi`, `.mov`) di folder ini agar diputar langsung di grid **Live View** menggunakan backend **FFmpeg dengan akselerasi GPU** (`d3d11va` / `dxva2` / `qsv` / `cuda`).

## Penamaan File Otomatis
- Anda dapat menamai file sesuai ID kamera, misalnya:
  - `area-gas.mp4` atau `cam_area_gas.mp4`
  - `area-gudang.mp4` atau `cam_area_gudang.mp4`
  - `loading.mp4`, `lobby.mp4`, `parkiran.mp4`, `produksi.mp4`, dst.
- Kamera yang tidak memiliki file spesifik otomatis memutar video demo yang tersedia di folder ini secara bergantian.

## Beralih ke Link RTSP Produksi
Edit atau buat file `streams.json` di folder ini untuk mengarahkan kamera ke stream RTSP asli:
```json
{
  "cameras": {
    "area-gas": {
      "use_rtsp": true,
      "rtsp_main": "rtsp://admin:password@192.168.10.101:554/Streaming/Channels/101",
      "rtsp_sub": "rtsp://admin:password@192.168.10.101:554/Streaming/Channels/102"
    }
  }
}
```
