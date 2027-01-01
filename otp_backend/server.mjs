import crypto from 'node:crypto';
import http from 'node:http';
import nodemailer from 'nodemailer';
import admin from 'firebase-admin';

const PORT = Number(process.env.PORT || 8080);
const OTP_TTL_MS = 5 * 60 * 1000;
const MAX_ATTEMPTS = 5;
const RESEND_COOLDOWN_MS = 45 * 1000;
const GMAIL_RE = /^[a-z0-9._%+-]+@gmail\.com$/;

// Initialize Firebase Admin optionally (for real Firestore access via custom token)
let firebaseReady = false;
if (process.env.FIREBASE_SERVICE_ACCOUNT_JSON) {
  try {
    const sa = JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT_JSON);
    admin.initializeApp({ credential: admin.credential.cert(sa) });
    firebaseReady = true;
    console.log('Firebase Admin initialized for custom tokens.');
  } catch (e) {
    console.error('Failed to init Firebase Admin:', e.message);
  }
}

// In-memory OTP store (for multi-instance prod, swap with Redis / Firestore)
const otpStore = new Map();
// In-memory credential hash store (key: normalized gmail -> scrypt salt:hash)
const userStore = new Map();

function sha256(str) {
  return crypto.createHash('sha256').update(str).digest('hex');
}

function hashPassword(password) {
  const salt = crypto.randomBytes(16).toString('hex');
  const hash = crypto.scryptSync(password, salt, 64).toString('hex');
  return `${salt}:${hash}`;
}

function verifyPassword(password, stored) {
  const [salt, expectedHex] = stored.split(':');
  const actual = crypto.scryptSync(password, salt, 64);
  const expected = Buffer.from(expectedHex, 'hex');
  return actual.length === expected.length && crypto.timingSafeEqual(actual, expected);
}

function generateOtp() {
  return String(crypto.randomInt(0, 1_000_000)).padStart(6, '0');
}

function sendJson(res, status, payload) {
  const body = JSON.stringify(payload);
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Content-Length': Buffer.byteLength(body),
  });
  res.end(body);
}

function readJson(req) {
  return new Promise((resolve, reject) => {
    let raw = '';
    req.on('data', (chunk) => {
      raw += chunk;
      if (raw.length > 16_384) {
        req.destroy();
        reject(new Error('Payload terlalu besar.'));
      }
    });
    req.on('end', () => {
      try {
        resolve(raw ? JSON.parse(raw) : {});
      } catch {
        reject(new Error('Format JSON tidak sah.'));
      }
    });
    req.on('error', reject);
  });
}

async function sendOtpEmail(toEmail, otp) {
  const subject = `Kod OTP Modra Anda: ${otp}`;
  const html = `
    <div style="font-family:system-ui,-apple-system,sans-serif;max-width:440px;margin:auto;padding:24px;background:#0a0a0c;color:#f5f5f7;border-radius:16px;border:1px solid #27272a;">
      <h2 style="margin:0 0 8px;font-size:20px;">Modra</h2>
      <p style="margin:0 0 18px;color:#a1a1aa;font-size:14px;">Gunakan kod 6 digit berikut untuk melengkapkan log masuk anda. Kod tamat tempoh dalam <strong>5 minit</strong>.</p>
      <div style="background:#18181b;border:1px solid #3f3f46;border-radius:12px;padding:16px;text-align:center;font-size:32px;font-weight:800;letter-spacing:8px;">${otp}</div>
      <p style="margin:18px 0 0;color:#71717a;font-size:12px;">Jika anda tidak meminta kod ini, abaikan e-mel ini.</p>
    </div>
  `;

  // Option A: Resend HTTP API (recommended free tier)
  if (process.env.RESEND_API_KEY) {
    const from = process.env.EMAIL_FROM || 'Modra <onboarding@resend.dev>';
    const r = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${process.env.RESEND_API_KEY}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ from, to: [toEmail], subject, html }),
    });
    if (!r.ok) {
      const txt = await r.text();
      throw new Error(`Resend HTTP ${r.status}: ${txt}`);
    }
    return;
  }

  // Option B: Gmail SMTP using Google App Password
  if (process.env.GMAIL_SMTP_USER && process.env.GMAIL_SMTP_APP_PASSWORD) {
    const transporter = nodemailer.createTransport({
      service: 'gmail',
      auth: {
        user: process.env.GMAIL_SMTP_USER,
        pass: process.env.GMAIL_SMTP_APP_PASSWORD,
      },
    });
    await transporter.sendMail({
      from: `Modra <${process.env.GMAIL_SMTP_USER}>`,
      to: toEmail,
      subject,
      html,
    });
    return;
  }

  throw new Error('Tiada pembekal e-mel dikonfigurasi (RESEND_API_KEY atau GMAIL_SMTP_APP_PASSWORD).');
}

const server = http.createServer(async (req, res) => {
  const url = new URL(req.url || '/', `http://${req.headers.host || 'localhost'}`);

  if (req.method === 'GET' && url.pathname === '/health') {
    return sendJson(res, 200, { ok: true, firebaseReady });
  }

  if (req.method === 'POST' && url.pathname === '/auth/gmail/request-otp') {
    try {
      const { email, password } = await readJson(req);
      const norm = String(email || '').trim().toLowerCase();
      const pass = String(password || '');

      if (!GMAIL_RE.test(norm)) {
        return sendJson(res, 400, { error: 'Sila guna alamat e-mel @gmail.com yang sah.' });
      }
      if (pass.length < 6) {
        return sendJson(res, 400, { error: 'Kata laluan mestilah sekurang-kurangnya 6 aksara.' });
      }

      const existingPass = userStore.get(norm);
      if (existingPass && !verifyPassword(pass, existingPass)) {
        return sendJson(res, 401, { error: 'Kata laluan tidak sepadan dengan akaun ini.' });
      }

      const existingOtp = otpStore.get(norm);
      const now = Date.now();
      if (existingOtp && now - existingOtp.sentAt < RESEND_COOLDOWN_MS) {
        const wait = Math.ceil((RESEND_COOLDOWN_MS - (now - existingOtp.sentAt)) / 1000);
        return sendJson(res, 429, { error: `Sila tunggu ${wait}s sebelum meminta kod baharu.` });
      }

      const otp = generateOtp();
      await sendOtpEmail(norm, otp);

      if (!existingPass) {
        userStore.set(norm, hashPassword(pass));
      }
      otpStore.set(norm, {
        hash: sha256(`${norm}:${otp}`),
        expiresAt: now + OTP_TTL_MS,
        sentAt: now,
        attempts: 0,
      });

      return sendJson(res, 200, { ok: true, expiresInSeconds: OTP_TTL_MS / 1000 });
    } catch (e) {
      console.error('request-otp error:', e.message);
      return sendJson(res, 500, { error: 'Gagal menghantar kod OTP. Sila cuba lagi.' });
    }
  }

  if (req.method === 'POST' && url.pathname === '/auth/gmail/verify-otp') {
    try {
      const { email, otp } = await readJson(req);
      const norm = String(email || '').trim().toLowerCase();
      const code = String(otp || '').trim();

      if (!GMAIL_RE.test(norm) || !/^\d{6}$/.test(code)) {
        return sendJson(res, 400, { error: 'E-mel atau kod OTP 6 digit tidak sah.' });
      }

      const entry = otpStore.get(norm);
      if (!entry) {
        return sendJson(res, 400, { error: 'Tiada permintaan OTP aktif. Sila minta kod baharu.' });
      }
      if (Date.now() > entry.expiresAt) {
        otpStore.delete(norm);
        return sendJson(res, 400, { error: 'Kod OTP telah tamat tempoh. Sila minta kod baharu.' });
      }
      if (entry.attempts >= MAX_ATTEMPTS) {
        otpStore.delete(norm);
        return sendJson(res, 429, { error: 'Terlalu banyak percubaan gagal. Sila minta kod baharu.' });
      }

      entry.attempts += 1;
      const expected = Buffer.from(entry.hash, 'hex');
      const actual = Buffer.from(sha256(`${norm}:${code}`), 'hex');
      if (actual.length !== expected.length || !crypto.timingSafeEqual(actual, expected)) {
        return sendJson(res, 401, { error: 'Kod OTP tidak sah.' });
      }

      otpStore.delete(norm);
      const uid = `gmail_${sha256(norm).slice(0, 20)}`;
      const displayName = norm.split('@')[0];

      let firebaseCustomToken = null;
      if (firebaseReady) {
        try {
          firebaseCustomToken = await admin.auth().createCustomToken(uid, { email: norm, email_verified: true });
        } catch (e) {
          console.error('createCustomToken failed:', e.message);
        }
      }

      return sendJson(res, 200, {
        ok: true,
        uid,
        displayName,
        email: norm,
        firebaseCustomToken,
      });
    } catch (e) {
      console.error('verify-otp error:', e.message);
      return sendJson(res, 500, { error: 'Pengesahan OTP gagal.' });
    }
  }

  if (req.method === 'POST' && url.pathname === '/bug-report') {
    try {
      const {
        reporterName = 'Pengguna',
        category = 'Lain-lain',
        title = '',
        reason = '',
        attachmentNames = [],
        appVersion = '1.0.3',
        displayMode = 'oled',
      } = await readJson(req);

      const safeTitle = String(title).trim().slice(0, 160);
      const safeReason = String(reason).trim().slice(0, 3000);
      if (!safeTitle || safeReason.length < 5) {
        return sendJson(res, 400, { error: 'Tajuk dan penerangan laporan diperlukan.' });
      }
      if (!process.env.RESEND_API_KEY) {
        return sendJson(res, 500, { error: 'RESEND_API_KEY belum dikonfigurasi.' });
      }

      const adminEmail = process.env.ADMIN_REPORT_EMAIL || 'haniffadif11@gmail.com';
      const from = process.env.EMAIL_FROM || 'Modra <onboarding@resend.dev>';
      const esc = (s) =>
        String(s)
          .replaceAll('&', '&amp;')
          .replaceAll('<', '&lt;')
          .replaceAll('>', '&gt;');
      const filesText = Array.isArray(attachmentNames) && attachmentNames.length > 0
        ? attachmentNames.map((n) => esc(n)).join(', ')
        : 'Tiada lampiran';

      const html = `
        <div style="font-family:system-ui,-apple-system,sans-serif;max-width:520px;margin:auto;padding:24px;background:#0a0a0c;color:#f5f5f7;border-radius:16px;border:1px solid #27272a;">
          <div style="font-size:11px;font-weight:700;letter-spacing:0.08em;color:#a1a1aa;text-transform:uppercase;">Laporan Masalah • Modra v${esc(appVersion)}</div>
          <h2 style="margin:8px 0 12px;font-size:20px;">${esc(safeTitle)}</h2>
          <p style="margin:0 0 14px;color:#d4d4d8;font-size:14px;line-height:1.5;white-space:pre-wrap;">${esc(safeReason)}</p>
          <table style="width:100%;font-size:13px;color:#a1a1aa;border-top:1px solid #27272a;padding-top:12px;">
            <tr><td style="padding:4px 0;"><strong>Kategori</strong></td><td style="text-align:right;color:#f5f5f7;">${esc(category)}</td></tr>
            <tr><td style="padding:4px 0;"><strong>Pelapor</strong></td><td style="text-align:right;color:#f5f5f7;">${esc(reporterName)}</td></tr>
            <tr><td style="padding:4px 0;"><strong>Mod Paparan</strong></td><td style="text-align:right;color:#f5f5f7;">${esc(displayMode)}</td></tr>
            <tr><td style="padding:4px 0;"><strong>Lampiran</strong></td><td style="text-align:right;color:#f5f5f7;">${filesText}</td></tr>
          </table>
        </div>
      `;

      const r = await fetch('https://api.resend.com/emails', {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${process.env.RESEND_API_KEY}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          from,
          to: [adminEmail],
          subject: `[Modra Bug] ${category}: ${safeTitle}`,
          html,
        }),
      });
      if (!r.ok) {
        const txt = await r.text();
        throw new Error(`Resend HTTP ${r.status}: ${txt}`);
      }
      return sendJson(res, 200, { ok: true });
    } catch (e) {
      console.error('bug-report error:', e.message);
      return sendJson(res, 500, { error: 'Gagal menghantar e-mel laporan masalah.' });
    }
  }

  return sendJson(res, 404, { error: 'Endpoint tidak ditemui.' });
});

server.listen(PORT, () => {
  console.log(`Modra OTP Backend listening on :${PORT}`);
});
