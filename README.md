<div align="center">

<img src="assets/icons/app_icon.png" alt="CraftForge Logo" width="104" style="border-radius: 24px;" />

# CraftForge

**Hab sehenti untuk mencari, memuat turun, dan menggabungkan addon Minecraft Bedrock serta mod Java kegemaran anda.**

[![Versi](https://img.shields.io/badge/versi-1.0.0-16A34A?style=flat-square)](https://github.com/haniffadif11-rgb/craftforge/releases)
[![Flutter](https://img.shields.io/badge/Flutter-3.50.0-02569B?style=flat-square&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.14.0-0175C2?style=flat-square&logo=dart&logoColor=white)](https://dart.dev)
[![Platform](https://img.shields.io/badge/Platform-Android%20APK-3DDC84?style=flat-square&logo=android&logoColor=white)](https://github.com/haniffadif11-rgb/craftforge/releases)
[![Built with Antigravity](https://img.shields.io/badge/Built%20with-Antigravity-111113?style=flat-square&logo=google&logoColor=white)](https://deepmind.google)
[![Co-authored with Gemini](https://img.shields.io/badge/Co--authored%20with-Gemini-4285F4?style=flat-square&logo=googlegemini&logoColor=white)](https://deepmind.google/models/gemini/)
[![Build APK](https://github.com/haniffadif11-rgb/craftforge/actions/workflows/build-apk.yml/badge.svg)](https://github.com/haniffadif11-rgb/craftforge/actions/workflows/build-apk.yml)

[Muat Turun APK (v1.0.0)](https://github.com/haniffadif11-rgb/craftforge/releases/tag/v1.0.0) • [Ciri Utama](#-ciri-utama) • [Teknologi](#-bahasa-pemograman--teknologi) • [Pembangun](#-pembangun--penyumbang)

</div>

---

## 📌 Mengenai Aplikasi

| Maklumat | Butiran |
| :--- | :--- |
| **Nama Aplikasi** | CraftForge |
| **Versi Semasa** | `v1.0.0` (binaan pertama) |
| **Tarikh Pelancaran** | 1 Januari 2027 |
| **Platform** | Android (APK — `minSdk 23`, Android 6.0 ke atas) |
| **Pembangun / Pemilik** | **</>Anipp</>** (`haniffadif11-rgb`, Malaysia) |
| **Penyumbang (Contributors)** | **</>Anipp</>** & **Gemini** (Google DeepMind) |

**Apa yang CraftForge buat?**
CraftForge memudahkan pemain **Minecraft Bedrock Edition** dan **Java Edition** mencari addon, mod, *texture pack*, dan *shader* terus daripada **CurseForge API v1**, mengurus muat turun dengan progres masa nyata, serta menggabungkan berbilang pek ke dalam satu fail yang sedia diimport ke dalam permainan — semuanya dalam antara muka gelap **OLED** atau **Mod Cerah** yang bersih, ringkas, dan kemas tanpa iklan atau hiasan berlebihan.

---

## ✨ Ciri Utama

- **Sokongan Dua Edisi (`BEDROCK` & `JAVA`)**
  Setiap item ditandakan dengan label warna jelas — hijau untuk **Bedrock** dan ambar untuk **Java**. Penapis kategori berada di bahagian atas, dan penukar `Semua | Bedrock | Java` dengan animasi luncur lancar di bawahnya.
- **Katalog Sebenar CurseForge API v1**
  Carian langsung dengan *pagination*, penapis kategori (`Semua`, `Addons`, `Mods`, `Texture`, `Shaders`), dan tiada data demo. Kunci API disembunyikan sepenuhnya daripada UI dan disuntik secara selamat ketika binaan melalui `--dart-define`.
- **Muat Turun Dalam Skrin Butiran**
  Tekan `Muat Turun` pada skrin Butiran dan pantau peratusan, MB dimuat turun, kelajuan (`MB/s`), serta butang `Batal` terus di bar tindakan tanpa berpindah halaman.
- **Penggabung Pek Beranimasi (*Multi-Stage Merge Chamber*)**
  Berjalan dalam `Isolate.run` supaya antaramuka kekal lancar:
  - **Bedrock:** *Bundle `.mcaddon`* dan *Smart Merge BP + RP* (penjanaan UUIDv4 baharu + gabung JSON/lang).
  - **Java:** *Modpack `.zip`* dan *Smart Resource/Data Pack Merge*.
  - **Penyekat Keselamatan:** Menyekat gabungan bercampur antara fail Bedrock dan Java.
- **Reka Bentuk Matang & Navigasi *Liquid Glass***
  Satu warna aksen bersih (**Monokrom** secara lalai atau **Emerald Solid**), suis **Mod Cerah / OLED** dengan ikon matahari & bulan, serta bar navigasi bawah terapung gaya **Liquid Glass** dengan kesan kabur kaca dan animasi muncul.
- **Tetapan Gaya iPhone**
  Susun atur berkumpulan (*inset grouped*): kad profil statik, suis tema, **Lapor Bug** (sehingga 3 lampiran gambar/video dihantar ke Firestore `craftforge-db/bug_reports`), pengurusan storan tempatan, dan **Info Aplikasi** (video gelung senyap tanpa henti + foto profil + pautan sosial pembangun).
- **Sistem Log Masuk Sebenar**
  Menyokong **Firebase Google Sign-In**, **GitHub Device Flow**, **Discord OAuth2 PKCE**, serta borang **`@gmail.com` + OTP 6 digit** *(memerlukan pelayan `OTP_API_BASE_URL` untuk penghantaran kod sebenar)*.

---

## 💻 Bahasa Pemograman & Teknologi

| Lapisan | Bahasa / Alat | Kegunaan |
| :--- | :--- | :--- |
| **Aplikasi Utama** | **Dart `3.14.0`** & **Flutter `3.50.0`** | UI mudah alih, animasi, state management, & `Isolate` merger |
| **Platform Android** | **Kotlin** & **Gradle (KTS)** | Konfigurasi binaan APK, `google-services`, & *deep link* OAuth |
| **Pangkalan Data & Auth** | **Firebase Auth** & **Cloud Firestore** | Pengesahan pengguna, simpanan keutamaan, sejarah gabungan, & laporan bug (`craftforge-db`) |
| **Keselamatan Peraturan** | **Firestore Security Rules** | Kawalan capaian berasaskan pemilik akaun & admin |
| **API & Arkib** | **CurseForge REST API v1**, **Dio**, **Archive (ZIP)** | Carian, muat turun penstriman, inspeksi `manifest.json` / `fabric.mod.json` / `pack.mcmeta`, & gabungan pek |
| **CI/CD & Binaan APK** | **YAML** (**GitHub Actions**) | Analisis kod, ujian automatik, binaan APK release, & penerbitan Release automatik |
| **Media & Ikon** | **FFmpeg**, **Python (Pillow)** | Pembuangan trek audio video intro & penyediaan aset ikon telus |

---

## 📲 Cara Memuat Turun & Pasang

1. Pergi ke halaman [**Releases**](https://github.com/haniffadif11-rgb/craftforge/releases/tag/v1.0.0).
2. Muat turun fail **`CraftForge-release.apk`** (dan pilihan `CraftForge-release.apk.sha256` untuk semakan integriti).
3. Pada telefon Android anda, buka fail APK dan benarkan **Pasang daripada sumber tidak dikenali** jika diminta.
4. Sahkan checksum (pilihan):
   ```bash
   sha256sum CraftForge-release.apk
   ```

---

## ⚙️ Binaan Automatik (GitHub Actions)

Fail workflow terletak di [`.github/workflows/build-apk.yml`](.github/workflows/build-apk.yml) (tanpa `render.yaml`).

| GitHub Secret | Status | Kegunaan |
| :--- | :--- | :--- |
| `CURSEFORGE_API_KEY` | **Wajib** | Akses carian & muat turun CurseForge API v1 |
| `GITHUB_OAUTH_CLIENT_ID` | Pilihan | Aktifkan log masuk GitHub Device Flow |
| `DISCORD_OAUTH_CLIENT_ID` | Pilihan | Aktifkan log masuk Discord OAuth2 PKCE |
| `OAUTH_TOKEN_EXCHANGE_URL` | Pilihan | Endpoint pertukaran token Discord |
| `OTP_API_BASE_URL` | Pilihan | Pelayan penghantaran & pengesahan OTP `@gmail.com` |
| `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD` | Pilihan | Tandatangan keystore release (fallback ke debug signing jika tiada) |

### Ujian & Binaan Tempatan
```bash
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter build apk --release --dart-define=CURSEFORGE_API_KEY="<KEY_ANDA>"
```

---

## 👨‍💻 Pembangun & Penyumbang

- **</>Anipp</>** — Pencipta, Pemilik Produk, Reka Bentuk UI/UX & Pembangun Utama
  - GitHub: [@haniffadif11-rgb](https://github.com/haniffadif11-rgb)
  - Telegram: [@Anipgantengbgt](https://t.me/Anipgantengbgt)
  - TikTok: [@anipp_nip](https://www.tiktok.com/@anipp_nip)
  - Discord: `anipp7`
- **Gemini** (Google DeepMind) & **Google Antigravity** — Penyumbang Kejuruteraan Perisian AI, Seni Bina Kod, Pengujian & Dokumentasi

---

## 🛡️ Nota Keselamatan & Penafian

- Tiada API key CurseForge disimpan dalam repositori ini.
- CraftForge ialah projek bebas dan **tidak bersekutu secara rasmi dengan Mojang Studios, Microsoft, atau Overwolf/CurseForge**.
- Peraturan `firestore.rules` semasa ialah peraturan prototaip yang telah diaudit — semak semula sebelum penggunaan produksi berskala besar.
