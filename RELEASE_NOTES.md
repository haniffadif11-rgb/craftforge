# CraftForge v1.0.2

[![Built with Antigravity](https://img.shields.io/badge/Built%20with-Antigravity-111113?style=flat-square&logo=google&logoColor=white)](https://deepmind.google)
[![Co-authored with Gemini](https://img.shields.io/badge/Co--authored%20with-Gemini-4285F4?style=flat-square&logo=googlegemini&logoColor=white)](https://deepmind.google/models/gemini/)

Kemas kini pembaikan kritikal **CraftForge v1.0.2** — membetulkan pepijat **muat turun & import**, menambah **label loader Java sebenar** (`Forge`, `Fabric`, `NeoForge`, `Quilt`), **reka bentuk baharu `Info CraftForge`**, serta **penormalan skrin DPI `500dp`**!

| Maklumat | Butiran |
| :--- | :--- |
| **Versi** | `v1.0.2` (build `+3`) |
| **Tarikh Keluaran** | 1 Januari 2027 |
| **Platform** | Android APK (`minSdk 23` / Android 6.0 ke atas) |
| **Pembangun** | **</>Anipp</>** ([@haniffadif11-rgb](https://github.com/haniffadif11-rgb), Malaysia) |
| **Penyumbang** | **</>Anipp</>** & **Gemini** (Google DeepMind) / **Antigravity** |

---

## 🛠️ Apa Yang Diperbaiki & Baharu dalam `v1.0.2`?
- **✅ Baiki Muat Turun & Import (`Unsupported operation: Cannot add to an unmodifiable list`)** — `DownloadService.loadHistory()` sebelum ini memulangkan `const []` (senarai tidak boleh diubah), menyebabkan butang **`Muat Turun`** dan **`Import`** gagal secara senyap apabila senarai sejarah kosong. Kini sudah dibaiki sepenuhnya bersama maklum balas ralat yang jelas.
- **🏷️ Label Loader Java Sebenar (`Forge`, `Fabric`, `NeoForge`, `Quilt`, dll.)** — kini membaca terus `latestFilesIndexes[].modLoader` daripada CurseForge API v1 dan memaparkannya dengan kemas pada kad **Teroka** dan halaman **Butiran**.
- **📱 Penormalan Lebar Skrin (`500dp` / High DPI)** — pengguna yang menetapkan *Smallest width* tinggi seperti **`500dp`** kini tetap mendapat saiz teks, butang, kad, dan bar navigasi **Liquid Glass** yang normal seperti telefon `390dp`.
- **✨ Reka Bentuk Baharu `Info CraftForge`** — kad identiti aplikasi, kad gabungan video gelung senyap + foto profil bertindih + 4 butang bulatan media sosial (Telegram, TikTok lutsinar, GitHub, Discord — tanpa IG), semakan **versi baharu** terus daripada GitHub Releases, dan pintasan **Lapor masalah**.
- **🧼 Kemasan UI** — *SnackBar* kini terapung bersih di atas bar navigasi **Liquid Glass**, dan mesej ralat log masuk GitHub/Discord/E-mel lebih kemas tanpa memaparkan nama pemboleh ubah dalaman.

## 📲 Cara Pasang
1. Muat turun **`CraftForge-release.apk`** di bahagian **Assets** di bawah.
2. Anda boleh terus *update* di atas `v1.0.1` (keystore kekal sama — data & login tidak hilang!).

## 🤝 Penyumbang (Contributors)
- **</>Anipp</>** — Pencipta, UI/UX, & Pembangun Utama
- **Gemini** (Google DeepMind) & **Google Antigravity** — Kejuruteraan Perisian AI, Pengujian & Dokumentasi

---
*Nota: Google Sign-In telah berfungsi penuh. Log masuk GitHub, Discord, dan E-mel OTP memerlukan Client ID / pelayan OTP rasmi untuk diaktifkan.*
