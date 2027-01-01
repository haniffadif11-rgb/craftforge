# CraftForge v1.0.0

[![Built with Antigravity](https://img.shields.io/badge/Built%20with-Antigravity-111113?style=flat-square&logo=google&logoColor=white)](https://deepmind.google)
[![Co-authored with Gemini](https://img.shields.io/badge/Co--authored%20with-Gemini-4285F4?style=flat-square&logo=googlegemini&logoColor=white)](https://deepmind.google/models/gemini/)

Keluaran rasmi pertama **CraftForge** — aplikasi mudah alih **Android** untuk mencari, memuat turun, dan menggabungkan addon **Minecraft Bedrock Edition** serta mod/pek **Java Edition** terus daripada **CurseForge API v1**.

| Maklumat | Butiran |
| :--- | :--- |
| **Versi** | `v1.0.0` |
| **Tarikh Keluaran** | 1 Januari 2027 |
| **Platform** | Android APK (`minSdk 23` / Android 6.0 ke atas) |
| **Pembangun** | **</>Anipp</>** ([@haniffadif11-rgb](https://github.com/haniffadif11-rgb), Malaysia) |
| **Penyumbang** | **</>Anipp</>** & **Gemini** (Google DeepMind) |

---

## ✨ Apa Yang Aplikasi Ini Buat?
- **Katalog Sebenar Dua Edisi (`BEDROCK` & `JAVA`)** — label warna jelas hijau/ambar, carian langsung CurseForge API v1 (tiada data demo, tiada API key terdedah dalam UI).
- **Muat Turun Terus Dalam Skrin Butiran** — progres `%`, `MB`, kelajuan (`MB/s`), dan butang `Batal` terus di bar tindakan.
- **Penggabung Pek Beranimasi (*Merge Chamber*)** — berjalan dalam `Isolate.run`:
  - **Bedrock:** *Bundle `.mcaddon`* dan *Smart Merge BP + RP* (penjanaan UUIDv4 baharu + gabung JSON/lang).
  - **Java:** *Modpack `.zip`* dan *Smart Resource/Data Pack Merge*.
  - Menghalang gabungan bercampur antara fail Bedrock dan Java.
- **Rekaan Matang & Navigasi *Liquid Glass*** — Mod **OLED** & **Mod Cerah** (ikon matahari/bulan), tema **Monokrom / Emerald Solid**, serta bar navigasi kaca kabur terapung.
- **Tetapan Gaya iPhone** — kad profil statik, **Lapor Bug** (gambar/video sehingga 3 lampiran → Firestore `craftforge-db/bug_reports`), storan tempatan, & **Info Aplikasi** (video gelung senyap + sosial pembangun).
- **Sistem Log Masuk** — Firebase Google Sign-In, GitHub Device Flow, Discord OAuth2 PKCE, dan borang `@gmail.com` + OTP 6 digit *(memerlukan pelayan `OTP_API_BASE_URL` untuk penghantaran OTP sebenar)*.

## 💻 Bahasa Pemograman & Teknologi
- **Dart `3.14.0`** & **Flutter `3.50.0`** — aplikasi utama, animasi, state management, & `Isolate` merger
- **Kotlin** & **Gradle (KTS)** — konfigurasi Android, *deep link* OAuth, & `google-services`
- **Firebase Auth** & **Cloud Firestore** (`craftforge-db`) — pengesahan, keutamaan, sejarah gabungan, & laporan bug
- **CurseForge REST API v1** & **Dio** — carian & muat turun penstriman
- **GitHub Actions (YAML)** — analisis kod, ujian automatik (`9/9` lulus), & binaan APK automatik

## 📲 Cara Pasang
1. Muat turun **`CraftForge-release.apk`** di bahagian **Assets** di bawah.
2. Buka fail APK pada telefon Android anda dan benarkan **Pasang daripada sumber tidak dikenali** jika diminta.
3. Semak integriti fail menggunakan `CraftForge-release.apk.sha256` (pilihan).

## 🤝 Penyumbang (Contributors)
- **</>Anipp</>** — Pencipta, UI/UX, & Pembangun Utama
- **Gemini** (Google DeepMind) — Kejuruteraan Perisian AI, Pengujian & Dokumentasi

---
*Nota: CraftForge ialah projek bebas dan tidak bersekutu secara rasmi dengan Mojang Studios, Microsoft, atau Overwolf/CurseForge. Jika anda mengguna Google Sign-In pada binaan keystore sendiri, pastikan cap jari SHA-1/SHA-256 didaftarkan di Firebase Console.*
