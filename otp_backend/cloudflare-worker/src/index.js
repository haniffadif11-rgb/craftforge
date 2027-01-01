const OTP_TTL_SECONDS = 5 * 60;
const MAX_ATTEMPTS = 5;
const RESEND_COOLDOWN_MS = 45 * 1000;
const GMAIL_RE = /^[a-z0-9._%+-]+@gmail\.com$/;
const PBKDF2_ITERATIONS = 100_000;
const ALLOWED_CATEGORIES = new Set([
  'Muat Turun',
  'Gabung',
  'Log Masuk',
  'Paparan',
  'Lain-lain',
]);
const RATE_LIMIT_WINDOW_MS = 60 * 1000;
const RATE_LIMIT_MAX_REQ = 20;

const SECURITY_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type, Authorization',
  'X-Content-Type-Options': 'nosniff',
  'X-Frame-Options': 'DENY',
  'Referrer-Policy': 'no-referrer',
  'Cache-Control': 'no-store',
};

// Fallback in-memory stores when OTP_KV binding is not yet attached.
const memoryOtpStore = new Map();
const memoryUserStore = new Map();
const ipRateStore = new Map();

function checkRateLimit(request) {
  const ip =
    request.headers.get('CF-Connecting-IP') ||
    request.headers.get('X-Forwarded-For')?.split(',')[0]?.trim() ||
    'unknown';
  const now = Date.now();
  const entry = ipRateStore.get(ip);
  if (!entry || now > entry.resetAt) {
    ipRateStore.set(ip, { count: 1, resetAt: now + RATE_LIMIT_WINDOW_MS });
    return true;
  }
  if (entry.count >= RATE_LIMIT_MAX_REQ) {
    return false;
  }
  entry.count += 1;
  return true;
}

function stripControlChars(s) {
  return String(s || '').replace(/[\r\n\x00-\x1f\x7f]/g, ' ').trim();
}

function encoder() {
  return new TextEncoder();
}

function bytesToHex(bytes) {
  return Array.from(bytes, (b) => b.toString(16).padStart(2, '0')).join('');
}

function hexToBytes(hex) {
  const clean = String(hex || '');
  if (clean.length % 2 !== 0) return new Uint8Array(0);
  const out = new Uint8Array(clean.length / 2);
  for (let i = 0; i < out.length; i += 1) {
    out[i] = parseInt(clean.slice(i * 2, i * 2 + 2), 16);
  }
  return out;
}

function timingSafeEqual(aBytes, bBytes) {
  if (aBytes.length !== bBytes.length || aBytes.length === 0) return false;
  let diff = 0;
  for (let i = 0; i < aBytes.length; i += 1) {
    diff |= aBytes[i] ^ bBytes[i];
  }
  return diff === 0;
}

async function sha256Hex(str) {
  const digest = await crypto.subtle.digest('SHA-256', encoder().encode(str));
  return bytesToHex(new Uint8Array(digest));
}

async function derivePasswordHash(password, saltBytes) {
  const baseKey = await crypto.subtle.importKey(
    'raw',
    encoder().encode(password),
    'PBKDF2',
    false,
    ['deriveBits'],
  );
  const bits = await crypto.subtle.deriveBits(
    {
      name: 'PBKDF2',
      salt: saltBytes,
      iterations: PBKDF2_ITERATIONS,
      hash: 'SHA-256',
    },
    baseKey,
    256,
  );
  return new Uint8Array(bits);
}

async function hashPassword(password) {
  const salt = new Uint8Array(16);
  crypto.getRandomValues(salt);
  const derived = await derivePasswordHash(password, salt);
  return `${bytesToHex(salt)}:${bytesToHex(derived)}`;
}

async function verifyPassword(password, stored) {
  const parts = String(stored || '').split(':');
  if (parts.length !== 2) return false;
  const salt = hexToBytes(parts[0]);
  const expected = hexToBytes(parts[1]);
  if (salt.length === 0 || expected.length === 0) return false;
  const actual = await derivePasswordHash(password, salt);
  return timingSafeEqual(actual, expected);
}

function generateOtp() {
  // Rejection sampling avoids modulo bias across 0..999999.
  const limit = 4_294_000_000;
  const buf = new Uint32Array(1);
  let value = 0;
  do {
    crypto.getRandomValues(buf);
    value = buf[0];
  } while (value >= limit);
  return String(value % 1_000_000).padStart(6, '0');
}

function jsonResponse(status, payload) {
  return new Response(JSON.stringify(payload), {
    status,
    headers: {
      'Content-Type': 'application/json; charset=utf-8',
      ...SECURITY_HEADERS,
    },
  });
}

async function readJson(request) {
  const text = await request.text();
  if (encoder().encode(text).length > 16_384) {
    throw new Error('Payload terlalu besar.');
  }
  if (!text) return {};
  try {
    return JSON.parse(text);
  } catch {
    throw new Error('Format JSON tidak sah.');
  }
}

function escapeHtml(s) {
  return String(s)
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');
}

async function getUserRecord(env, email) {
  if (env.OTP_KV) {
    return env.OTP_KV.get(`user:${email}`);
  }
  return memoryUserStore.get(email) || null;
}

async function setUserRecord(env, email, hash) {
  if (env.OTP_KV) {
    await env.OTP_KV.put(`user:${email}`, hash);
    return;
  }
  memoryUserStore.set(email, hash);
}

async function getOtpRecord(env, email) {
  if (env.OTP_KV) {
    const raw = await env.OTP_KV.get(`otp:${email}`);
    return raw ? JSON.parse(raw) : null;
  }
  return memoryOtpStore.get(email) || null;
}

async function setOtpRecord(env, email, record) {
  if (env.OTP_KV) {
    await env.OTP_KV.put(`otp:${email}`, JSON.stringify(record), {
      expirationTtl: OTP_TTL_SECONDS,
    });
    return;
  }
  memoryOtpStore.set(email, record);
}

async function deleteOtpRecord(env, email) {
  if (env.OTP_KV) {
    await env.OTP_KV.delete(`otp:${email}`);
    return;
  }
  memoryOtpStore.delete(email);
}

async function sendResendEmail(env, { to, subject, html }) {
  if (!env.RESEND_API_KEY) {
    throw new Error('RESEND_API_KEY belum dikonfigurasi pada Worker Secret.');
  }
  const from = env.EMAIL_FROM || 'Modra <onboarding@resend.dev>';
  const safeSubject = stripControlChars(subject).slice(0, 180);
  const res = await fetch('https://api.resend.com/emails', {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${env.RESEND_API_KEY}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ from, to: [to], subject: safeSubject, html }),
  });
  if (!res.ok) {
    const txt = await res.text();
    throw new Error(`Resend HTTP ${res.status}: ${txt}`);
  }
}

async function handleRequestOtp(request, env) {
  try {
    const { email, password } = await readJson(request);
    const norm = String(email || '').trim().toLowerCase();
    const pass = String(password || '');

    if (!GMAIL_RE.test(norm)) {
      return jsonResponse(400, { error: 'Sila guna alamat e-mel @gmail.com yang sah.' });
    }
    if (pass.length < 6 || pass.length > 128) {
      return jsonResponse(400, { error: 'Kata laluan mestilah antara 6 hingga 128 aksara.' });
    }

    const existingPass = await getUserRecord(env, norm);
    if (existingPass && !(await verifyPassword(pass, existingPass))) {
      return jsonResponse(401, { error: 'Kata laluan tidak sepadan dengan akaun ini.' });
    }

    const existingOtp = await getOtpRecord(env, norm);
    const now = Date.now();
    if (existingOtp && now - existingOtp.sentAt < RESEND_COOLDOWN_MS) {
      const wait = Math.ceil((RESEND_COOLDOWN_MS - (now - existingOtp.sentAt)) / 1000);
      return jsonResponse(429, { error: `Sila tunggu ${wait}s sebelum meminta kod baharu.` });
    }

    const otp = generateOtp();
    const html = `
      <div style="font-family:system-ui,-apple-system,sans-serif;max-width:440px;margin:auto;padding:24px;background:#0a0a0c;color:#f5f5f7;border-radius:16px;border:1px solid #27272a;">
        <h2 style="margin:0 0 8px;font-size:20px;">Modra</h2>
        <p style="margin:0 0 18px;color:#a1a1aa;font-size:14px;">Gunakan kod 6 digit berikut untuk melengkapkan log masuk anda. Kod tamat tempoh dalam <strong>5 minit</strong>.</p>
        <div style="background:#18181b;border:1px solid #3f3f46;border-radius:12px;padding:16px;text-align:center;font-size:32px;font-weight:800;letter-spacing:8px;">${otp}</div>
        <p style="margin:18px 0 0;color:#71717a;font-size:12px;">Jika anda tidak meminta kod ini, abaikan e-mel ini.</p>
      </div>
    `;

    await sendResendEmail(env, {
      to: norm,
      subject: `Kod OTP Modra Anda: ${otp}`,
      html,
    });

    if (!existingPass) {
      await setUserRecord(env, norm, await hashPassword(pass));
    }

    await setOtpRecord(env, norm, {
      hash: await sha256Hex(`${norm}:${otp}`),
      expiresAt: now + OTP_TTL_SECONDS * 1000,
      sentAt: now,
      attempts: 0,
    });

    return jsonResponse(200, { ok: true, expiresInSeconds: OTP_TTL_SECONDS });
  } catch (e) {
    console.error('request-otp error:', e.message);
    return jsonResponse(500, { error: 'Gagal menghantar kod OTP. Sila cuba lagi.' });
  }
}

async function handleVerifyOtp(request, env) {
  try {
    const { email, otp } = await readJson(request);
    const norm = String(email || '').trim().toLowerCase();
    const code = String(otp || '').trim();

    if (!GMAIL_RE.test(norm) || !/^\d{6}$/.test(code)) {
      return jsonResponse(400, { error: 'E-mel atau kod OTP 6 digit tidak sah.' });
    }

    const entry = await getOtpRecord(env, norm);
    if (!entry) {
      return jsonResponse(400, { error: 'Tiada permintaan OTP aktif. Sila minta kod baharu.' });
    }
    if (Date.now() > entry.expiresAt) {
      await deleteOtpRecord(env, norm);
      return jsonResponse(400, { error: 'Kod OTP telah tamat tempoh. Sila minta kod baharu.' });
    }
    if (entry.attempts >= MAX_ATTEMPTS) {
      await deleteOtpRecord(env, norm);
      return jsonResponse(429, { error: 'Terlalu banyak percubaan gagal. Sila minta kod baharu.' });
    }

    entry.attempts += 1;
    const expected = hexToBytes(entry.hash);
    const actual = hexToBytes(await sha256Hex(`${norm}:${code}`));
    if (!timingSafeEqual(actual, expected)) {
      await setOtpRecord(env, norm, entry);
      return jsonResponse(401, { error: 'Kod OTP tidak sah.' });
    }

    await deleteOtpRecord(env, norm);
    const uid = `gmail_${(await sha256Hex(norm)).slice(0, 20)}`;
    const displayName = norm.split('@')[0];

    return jsonResponse(200, {
      ok: true,
      uid,
      displayName,
      email: norm,
      firebaseCustomToken: null,
    });
  } catch (e) {
    console.error('verify-otp error:', e.message);
    return jsonResponse(500, { error: 'Pengesahan OTP gagal.' });
  }
}

async function handleBugReport(request, env) {
  try {
    const {
      reporterName = 'Pengguna',
      category = 'Lain-lain',
      title = '',
      reason = '',
      attachmentNames = [],
      appVersion = '1.0.6',
      displayMode = 'oled',
    } = await readJson(request);

    const safeCategory = ALLOWED_CATEGORIES.has(String(category))
      ? String(category)
      : 'Lain-lain';
    const safeTitle = stripControlChars(title).slice(0, 160);
    const safeReason = String(reason).trim().slice(0, 3000);
    if (!safeTitle || safeReason.length < 5) {
      return jsonResponse(400, { error: 'Tajuk dan penerangan laporan diperlukan.' });
    }

    const adminEmail = env.ADMIN_REPORT_EMAIL || 'haniffadif11@gmail.com';
    const safeAttachments = Array.isArray(attachmentNames)
      ? attachmentNames
          .slice(0, 3)
          .map((n) => stripControlChars(n).slice(0, 255))
          .filter(Boolean)
      : [];
    const filesText =
      safeAttachments.length > 0
        ? safeAttachments.map((n) => escapeHtml(n)).join(', ')
        : 'Tiada lampiran';

    const html = `
      <div style="font-family:system-ui,-apple-system,sans-serif;max-width:520px;margin:auto;padding:24px;background:#0a0a0c;color:#f5f5f7;border-radius:16px;border:1px solid #27272a;">
        <div style="font-size:11px;font-weight:700;letter-spacing:0.08em;color:#a1a1aa;text-transform:uppercase;">Laporan Masalah • Modra v${escapeHtml(stripControlChars(appVersion).slice(0, 32))}</div>
        <h2 style="margin:8px 0 12px;font-size:20px;">${escapeHtml(safeTitle)}</h2>
        <p style="margin:0 0 14px;color:#d4d4d8;font-size:14px;line-height:1.5;white-space:pre-wrap;">${escapeHtml(safeReason)}</p>
        <table style="width:100%;font-size:13px;color:#a1a1aa;border-top:1px solid #27272a;padding-top:12px;">
          <tr><td style="padding:4px 0;"><strong>Kategori</strong></td><td style="text-align:right;color:#f5f5f7;">${escapeHtml(safeCategory)}</td></tr>
          <tr><td style="padding:4px 0;"><strong>Pelapor</strong></td><td style="text-align:right;color:#f5f5f7;">${escapeHtml(stripControlChars(reporterName).slice(0, 100))}</td></tr>
          <tr><td style="padding:4px 0;"><strong>Mod Paparan</strong></td><td style="text-align:right;color:#f5f5f7;">${escapeHtml(stripControlChars(displayMode).slice(0, 16))}</td></tr>
          <tr><td style="padding:4px 0;"><strong>Lampiran</strong></td><td style="text-align:right;color:#f5f5f7;">${filesText}</td></tr>
        </table>
      </div>
    `;

    await sendResendEmail(env, {
      to: adminEmail,
      subject: `[Modra Bug] ${safeCategory}: ${safeTitle}`,
      html,
    });

    return jsonResponse(200, { ok: true });
  } catch (e) {
    console.error('bug-report error:', e.message);
    return jsonResponse(500, { error: 'Gagal menghantar e-mel laporan masalah.' });
  }
}

export default {
  async fetch(request, env) {
    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: SECURITY_HEADERS });
    }

    const url = new URL(request.url);
    if (request.method === 'GET' && url.pathname === '/health') {
      return jsonResponse(200, {
        ok: true,
        runtime: 'cloudflare-workers',
        hasResendKey: Boolean(env.RESEND_API_KEY),
        hasKv: Boolean(env.OTP_KV),
      });
    }

    if (request.method === 'POST' && !checkRateLimit(request)) {
      return jsonResponse(429, { error: 'Terlalu banyak permintaan. Sila cuba sebentar lagi.' });
    }

    if (request.method === 'POST' && url.pathname === '/auth/gmail/request-otp') {
      return handleRequestOtp(request, env);
    }
    if (request.method === 'POST' && url.pathname === '/auth/gmail/verify-otp') {
      return handleVerifyOtp(request, env);
    }
    if (request.method === 'POST' && url.pathname === '/bug-report') {
      return handleBugReport(request, env);
    }
    return jsonResponse(404, { error: 'Endpoint tidak ditemui.' });
  },
};
