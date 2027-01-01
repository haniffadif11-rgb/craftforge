# Modra OTP & Bug Report Backend — Cloudflare Workers (Percuma)

Pelayan tanpa kebergantungan (`zero-dependency`) untuk **Cloudflare Workers** pelan percuma (**100,000 permintaan/hari, tanpa kad kredit, secret disulitkan**).

## Deploy Pantas
```bash
cd otp_backend/cloudflare-worker
npx wrangler kv namespace create OTP_KV
# Salin ID KV ke wrangler.toml, kemudian:
npx wrangler secret put RESEND_API_KEY
npx wrangler deploy
```

Selepas deploy, simpan URL `https://modra-otp-backend.<subdomain>.workers.dev` dalam GitHub Actions Secret:
```text
OTP_API_BASE_URL=https://modra-otp-backend.<subdomain>.workers.dev
```
