# Modra — Real 6-Digit OTP Backend

Pelayan kecil untuk menghantar & mengesahkan kod **OTP 6 digit sebenar** bagi log masuk `@gmail.com` pada aplikasi **Modra**.

## Pemboleh Ubah Persekitaran
Pilih **salah satu** pembekal e-mel:
- **Pilihan A — Resend (Disyorkan, percuma 3,000 e-mel/bulan):**
  - `RESEND_API_KEY`
  - `EMAIL_FROM` *(pilihan; lalai: `Modra <onboarding@resend.dev>`)*
- **Pilihan B — Gmail SMTP (App Password):**
  - `GMAIL_SMTP_USER` *(contoh: `nama@gmail.com`)*
  - `GMAIL_SMTP_APP_PASSWORD` *(16 aksara daripada Google Account → Security → App passwords)*

Untuk memberi pengguna `@gmail.com` akses penuh ke Firestore `craftforge-db`, tetapkan juga:
- `FIREBASE_SERVICE_ACCOUNT_JSON` *(kandungan JSON Service Account projek Firebase `heroic-list-xbpf3`)*

## Sambungan ke Aplikasi Modra
Selepas pelayan ini di-*deploy* (contoh: Railway, Fly.io, Render, atau Cloud Run), simpan URL HTTPS pelayan dalam **GitHub Actions Secret**:
```text
OTP_API_BASE_URL=https://url-pelayan-otp-anda
```
Kemudian bina semula APK melalui tag baharu (contoh `v1.0.4`).
