# Modra v1.0.5

[![Built with Antigravity](https://img.shields.io/badge/Built%20with-Antigravity-111113?style=flat-square&logo=google&logoColor=white)](https://deepmind.google)
[![Co-authored with Gemini](https://img.shields.io/badge/Co--authored%20with-Gemini-4285F4?style=flat-square&logo=googlegemini&logoColor=white)](https://deepmind.google/models/gemini/)

Keluaran **Modra v1.0.5** — kini disambungkan terus ke pelayan **Cloudflare Workers** untuk pengesahan **OTP 6 digit (`@gmail.com`)** dan penghantaran e-mel **Laporan Masalah** ke admin melalui **Resend**.

| Maklumat | Butiran |
| :--- | :--- |
| **Nama Aplikasi** | **Modra** *(dahulunya CraftForge)* |
| **Versi** | `v1.0.5` (build `+6`) |
| **Tarikh Keluaran** | 1 Januari 2027 |
| **Platform** | Android APK (`minSdk 23` / Android 6.0 ke atas) |
| **Pembangun** | **</>Anipp</>** ([@haniffadif11-rgb](https://github.com/haniffadif11-rgb), Malaysia) |
| **Penyumbang** | **</>Anipp</>** & **Gemini** (Google DeepMind) / **Antigravity** |

---

## ✨ Apa Yang Baharu dalam `v1.0.5`?
- **☁️ Sambungan Pelayan OTP & Laporan Masalah (Cloudflare Workers + Resend)** — `OTP_API_BASE_URL` kini diaktifkan secara terbina dalam APK (`--dart-define` daripada GitHub Actions Secret tanpa mendedahkan kunci dalam kod sumber).
- **📧 E-mel OTP 6 Digit & Lapor Masalah** — menyokong penghantaran kod OTP `@gmail.com` dan e-mel laporan masalah terus ke inbox admin (`haniffadif11@gmail.com`), di samping terus disimpan dalam Firestore `craftforge-db/bug_reports`.
- **🔐 Semua Pembekal Log Masuk Aktif** — Google Sign-In (Firebase), GitHub Device Flow, Discord OAuth2 PKCE, dan E-mel `@gmail.com` + OTP 6 digit auto-submit.

## 📲 Cara Pasang
1. Muat turun **`Modra-release.apk`** di bahagian **Assets** di bawah.
2. Terus *install / update* di atas `v1.0.1`–`v1.0.4` (keystore kekal sama — data & login tidak hilang!).

## 🤝 Penyumbang (Contributors)
- **</>Anipp</>** — Pencipta, UI/UX, & Pembangun Utama
- **Gemini** (Google DeepMind) & **Google Antigravity** — Kejuruteraan Perisian AI, Pengujian & Dokumentasi
