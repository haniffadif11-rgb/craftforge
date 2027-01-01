# Modra v1.0.4

[![Built with Antigravity](https://img.shields.io/badge/Built%20with-Antigravity-111113?style=flat-square&logo=google&logoColor=white)](https://deepmind.google)
[![Co-authored with Gemini](https://img.shields.io/badge/Co--authored%20with-Gemini-4285F4?style=flat-square&logo=googlegemini&logoColor=white)](https://deepmind.google/models/gemini/)

Kemas kini pengesahan **Modra v1.0.4** — mengaktifkan **GitHub Device Flow**, **Discord OAuth2 PKCE**, auto-hantar **OTP 6 digit**, serta penghantaran e-mel **Laporan Masalah** ke admin (`Resend`).

| Maklumat | Butiran |
| :--- | :--- |
| **Nama Aplikasi** | **Modra** *(dahulunya CraftForge)* |
| **Versi** | `v1.0.4` (build `+5`) |
| **Tarikh Keluaran** | 1 Januari 2027 |
| **Platform** | Android APK (`minSdk 23` / Android 6.0 ke atas) |
| **Pembangun** | **</>Anipp</>** ([@haniffadif11-rgb](https://github.com/haniffadif11-rgb), Malaysia) |
| **Penyumbang** | **</>Anipp</>** & **Gemini** (Google DeepMind) / **Antigravity** |

---

## ✨ Apa Yang Baharu dalam `v1.0.4`?
- **🐙 GitHub Device Flow Diaktifkan** — log masuk GitHub menggunakan kod peranti rasmi (tanpa perlu *client secret* pada APK).
- **💬 Discord OAuth2 PKCE Diaktifkan** — dikonfigurasi dengan Discord Client ID rasmi & *redirect URI* `craftforge://oauth/callback`.
- **⌨️ OTP 6 Digit Auto-Submit** — sebaik sahaja digit ke-6 dimasukkan atau ditampal (*paste*), papan kekunci ditutup dan pengesahan terus dihantar secara automatik tanpa perlu tekan butang (dilengkapi sekatan hantar berganda).
- **📧 E-mel Laporan Masalah (Resend)** — sedia menghantar setiap **Lapor Bug** terus ke emel admin (`haniffadif11@gmail.com`) apabila `OTP_API_BASE_URL` disambungkan, di samping terus disimpan dalam Firestore `craftforge-db/bug_reports`.

## 📲 Cara Pasang
1. Muat turun **`Modra-release.apk`** di bahagian **Assets** di bawah.
2. Terus *install / update* di atas `v1.0.1`–`v1.0.3` (keystore kekal sama — data & login tidak hilang!).

## 🤝 Penyumbang (Contributors)
- **</>Anipp</>** — Pencipta, UI/UX, & Pembangun Utama
- **Gemini** (Google DeepMind) & **Google Antigravity** — Kejuruteraan Perisian AI, Pengujian & Dokumentasi
