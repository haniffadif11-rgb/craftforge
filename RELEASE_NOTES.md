# CraftForge v1.0.1

[![Built with Antigravity](https://img.shields.io/badge/Built%20with-Antigravity-111113?style=flat-square&logo=google&logoColor=white)](https://deepmind.google)
[![Co-authored with Gemini](https://img.shields.io/badge/Co--authored%20with-Gemini-4285F4?style=flat-square&logo=googlegemini&logoColor=white)](https://deepmind.google/models/gemini/)

Kemas kini besar **CraftForge v1.0.1** — membetulkan **Google Sign-In**, menyelaraskan reka bentuk *pixel-demi-pixel* dengan prototaip `craftforge_try.html`, serta menambah **muat turun latar belakang (*background*) dengan notifikasi progres gaya Chrome!**

| Maklumat | Butiran |
| :--- | :--- |
| **Versi** | `v1.0.1` (build `+2`) |
| **Tarikh Keluaran** | 1 Januari 2027 |
| **Platform** | Android APK (`minSdk 23` / Android 6.0 ke atas) |
| **Pembangun** | **</>Anipp</>** ([@haniffadif11-rgb](https://github.com/haniffadif11-rgb), Malaysia) |
| **Penyumbang** | **</>Anipp</>** & **Gemini** (Google DeepMind) / **Antigravity** |

---

## 🔥 Apa Yang Baharu dalam `v1.0.1`?
- **✅ Google Sign-In Kini Berfungsi Penuh** — APK ditandatangani dengan *release keystore* kekal dan cap jari **SHA-1 / SHA-256** telah didaftarkan di Firebase (`google-services.json` dikemas kini dengan Android OAuth client).
- **⬇️ Muat Turun Latar Belakang + Notifikasi Progres Gaya Chrome** — Android *Foreground Service* (`dataSync`) dengan *WakeLock* supaya muat turun addon/mod terus berjalan walaupun aplikasi diminimalkan:
  - Bar progres senyap (`%`, `MB / MB`, kelajuan `MB/s`) di panel notifikasi Android
  - Butang **`Batal`** terus di dalam notifikasi
  - Notifikasi selesai — tekan untuk terus membuka tab **Muat Turun**
- **🎨 Diselaraskan Tepat Dengan `craftforge_try.html`** — token warna, lencana `rounded-6`, bar navigasi **Liquid Glass**, *gliding category pill*, *seg-slide* `Semua | Bedrock | Java`, banner poster `112px`, kotak progres `.dl-prog`, *Merge Chamber* berbilang tahap, **Tetapan** gaya iPhone dengan kad profil statik & tanda `✓`, serta butang OAuth putih pada Mod Cerah.
- **📂 Pembaikan Import & Lapor Bug** — fail `.mcaddon`, `.mcpack`, dan `.mcworld` kini sentiasa boleh dipilih pada pengurus fail Android (`FileType.any` + semakan sambungan), dan lampiran gambar/video **Lapor Bug** guna `FileType.media` dengan kotak *dropzone* putus-putus sebenar.

## 💻 Bahasa Pemograman & Teknologi
- **Dart `3.14.0`** & **Flutter `3.50.0`** — UI utama, animasi, state management, & `Isolate` merger
- **Kotlin** & **Gradle (KTS)** — `DownloadForegroundService`, *MethodChannel*, *deep link* OAuth, & tandatangan APK
- **Firebase Auth** & **Cloud Firestore** (`craftforge-db`) — pengesahan Google, keutamaan, sejarah gabungan, & laporan bug
- **CurseForge REST API v1** & **Dio** — carian & muat turun penstriman
- **GitHub Actions (YAML)** — analisis kod, ujian automatik (`9/9` lulus), & binaan/penerbitan APK automatik

## 📲 Cara Pasang
1. Muat turun **`CraftForge-release.apk`** di bahagian **Assets** di bawah.
2. Buka fail APK pada telefon Android anda (jika ada versi `v1.0.0`, nyahpasang dahulu kerana `v1.0.1` menggunakan *release keystore* kekal yang baharu!).
3. Semak integriti fail menggunakan `CraftForge-release.apk.sha256` (pilihan).

## 🤝 Penyumbang (Contributors)
- **</>Anipp</>** — Pencipta, UI/UX, & Pembangun Utama
- **Gemini** (Google DeepMind) & **Google Antigravity** — Kejuruteraan Perisian AI, Pengujian & Dokumentasi

---
*Nota: CraftForge ialah projek bebas dan tidak bersekutu secara rasmi dengan Mojang Studios, Microsoft, atau Overwolf/CurseForge.*
