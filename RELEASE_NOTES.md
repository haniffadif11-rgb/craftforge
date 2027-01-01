# Modra v1.0.6

[![Built with Antigravity](https://img.shields.io/badge/Built%20with-Antigravity-111113?style=flat-square&logo=google&logoColor=white)](https://deepmind.google)
[![Co-authored with Gemini](https://img.shields.io/badge/Co--authored%20with-Gemini-4285F4?style=flat-square&logo=googlegemini&logoColor=white)](https://deepmind.google/models/gemini/)

Kemas kini besar **Modra v1.0.6** — **import terus ke Minecraft Bedrock**, **kemas kini aplikasi terus di dalam Modra (tanpa Chrome)**, dan **audit & pengukuhan keselamatan menyeluruh**.

| Maklumat | Butiran |
| :--- | :--- |
| **Nama Aplikasi** | **Modra** *(dahulunya CraftForge)* |
| **Versi** | `v1.0.6` (build `+7`) |
| **Tarikh Keluaran** | 1 Januari 2027 |
| **Platform** | Android APK (`minSdk 23` / Android 6.0 ke atas) |
| **Pembangun** | **</>Anipp</>** ([@haniffadif11-rgb](https://github.com/haniffadif11-rgb), Malaysia) |
| **Penyumbang** | **</>Anipp</>** & **Gemini** (Google DeepMind) / **Antigravity** |

---

## ✨ Apa Yang Baharu dalam `v1.0.6`?
- **🎮 Buka Terus ke Minecraft Bedrock (Tanpa Popup Share)** — menggunakan `FileProvider` natif (`${applicationId}.fileprovider`) + `Intent.ACTION_VIEW` yang ditujukan terus kepada `com.mojang.minecraftpe` / `.beta` lengkap dengan `ClipData` & `FLAG_GRANT_READ_URI_PERMISSION`. Fail Bedrock `.zip` turut disalin automatik sebagai `.mcaddon` dengan nama bersih.
- **📲 Kemas Kini Terus Dalam Aplikasi (Tanpa Chrome)** — tekan **Semak versi baharu → Kemas Kini Sekarang** untuk memuat turun APK terus di dalam Modra dengan bar progres `%` & `MB/MB`, pengesahan **SHA-256** automatik, dan terus melancarkan pemasang Android natif.
- **🛡️ Audit & Pengukuhan Keselamatan**
  - **Perlindungan Zip-Slip & Zip-Bomb** dalam `AddonMergerService` (menyekat `..`, laluan mutlak, aksara null, had 10,000 fail & 250 MB).
  - **Semakan `canonicalPath` Android** pada `FileProvider` supaya fail di luar storan peribadi Modra tidak boleh didedahkan.
  - **`allowBackup="false"` & `usesCleartextTraffic="false"`** dalam `AndroidManifest.xml` (menyekat trafik `http://` biasa dan sandaran ADB/awan).
  - **Allowlist `https://` & host GitHub** pada pelayar luaran & pengemaskini dalam aplikasi.
  - **Pengukuhan Cloudflare Worker:** security headers (`nosniff`, `DENY`, `no-store`), penapis CRLF pada subjek e-mel, allowlist kategori laporan bug, had badan 16 KB, dan *rate limit* 20 permintaan/minit per IP.
  - **Tiada SQL:** Modra menggunakan Firestore dengan `firestore.rules` ketat (*default deny*, semakan `ownerId`, *immutable role*, dan `email_verified` admin).

## 📲 Cara Pasang
1. Muat turun **`Modra-release.apk`** di bahagian **Assets** di bawah.
2. Terus *install / update* di atas `v1.0.1`–`v1.0.5` (keystore kekal sama — data & login tidak hilang!).
3. *(Selepas memasang `v1.0.6`, kemas kini versi seterusnya seperti `v1.0.7+` boleh dibuat terus di dalam **Info Modra** tanpa membuka Chrome!)*

## 🤝 Penyumbang (Contributors)
- **</>Anipp</>** — Pencipta, UI/UX, & Pembangun Utama
- **Gemini** (Google DeepMind) & **Google Antigravity** — Kejuruteraan Perisian AI, Audit Keselamatan, Pengujian & Dokumentasi
