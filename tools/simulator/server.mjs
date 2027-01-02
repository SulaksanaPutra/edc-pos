import http from 'node:http';
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import './public/money.js';
import { buildQrisPayload } from './qris.mjs';
import { ResellerDesk } from './resellers.mjs';

const { simMoney } = globalThis;

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const PUBLIC_DIR = path.join(__dirname, 'public');

function parseArgs(argv) {
  const opts = {
    port: Number(process.env.SIM_PORT || 3002),
    mockoonUrl: process.env.MOCKOON_URL || 'http://127.0.0.1:3001',
    host: process.env.SIM_HOST || '0.0.0.0',
  };
  for (let i = 0; i < argv.length; i += 1) {
    const arg = argv[i];
    if (arg === '--port' && argv[i + 1]) {
      opts.port = Number(argv[++i]);
    } else if (arg === '--mockoon' && argv[i + 1]) {
      opts.mockoonUrl = argv[++i];
    } else if (arg === '--host' && argv[i + 1]) {
      opts.host = argv[++i];
    }
  }
  return opts;
}

const config = parseArgs(process.argv.slice(2));
const mockoonOrigin = new URL(config.mockoonUrl);

const MIME_TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.svg': 'image/svg+xml',
  '.png': 'image/png',
  '.ico': 'image/x-icon',
};

const CARD_PROFILES = {
  visa: {
    label: 'Visa Platinum',
    maskedPan: '4811-11XX-XXXX-1114',
    cardTokenHash: 'tok_visa_481111_1114',
  },
  mastercard: {
    label: 'Mastercard Debit',
    maskedPan: '5200-82XX-XXXX-0005',
    cardTokenHash: 'tok_mc_520082_0005',
  },
  gpn: {
    label: 'GPN Debit',
    maskedPan: '6274-01XX-XXXX-8891',
    cardTokenHash: 'tok_gpn_627401_8891',
  },
};

const BOOKING_CODE_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

function generateBookingCode(existing = new Map()) {
  for (let attempt = 0; attempt < 32; attempt += 1) {
    const bytes = crypto.randomBytes(8);
    let chars = '';
    for (let i = 0; i < 8; i += 1) {
      chars += BOOKING_CODE_ALPHABET[bytes[i] % BOOKING_CODE_ALPHABET.length];
    }
    const candidate = `BK-${chars.slice(0, 4)}-${chars.slice(4, 8)}`;
    if (!existing.has(candidate)) {
      return candidate;
    }
  }
  return `BK-${crypto.randomBytes(4).toString('hex').toUpperCase()}`;
}

function normalizeCouponCode(rawInput) {
  const trimmed = String(rawInput || '').trim();
  if (!trimmed) return '';
  const upper = trimmed.toUpperCase();
  if (upper.startsWith('COUPON:')) {
    return upper.slice('COUPON:'.length).trim();
  }
  return upper;
}

function normalizeCouponSessionId(rawInput) {
  const trimmed = String(rawInput || '').trim();
  if (!trimmed) return '';
  const upper = trimmed.toUpperCase();
  if (upper.startsWith('COUPON:')) {
    const parts = upper.split(':');
    return (parts[1] || '').trim();
  }
  return upper;
}

function verifyCouponQrPayload(session, rawQrPayload) {
  const trimmed = String(rawQrPayload || '').trim();
  if (!trimmed) {
    return { ok: false, reason: 'Missing POS QR watermark. Scan directly from the POS screen.' };
  }
  const parts = trimmed.split(':');
  if (parts.length !== 6 || parts[0].toUpperCase() !== 'COUPON') {
    return { ok: false, reason: 'Invalid POS QR format. Scan directly from the POS screen.' };
  }
  const [, payloadSessionId, payloadTerminalId, payloadIssuedAtRaw, payloadNonce, payloadSig] =
    parts;
  const payloadIssuedAt = Number(payloadIssuedAtRaw);
  if (
    payloadSessionId.toUpperCase() !== session.sessionId.toUpperCase() ||
    payloadTerminalId !== session.terminalId ||
    !Number.isFinite(payloadIssuedAt) ||
    payloadIssuedAt !== session.issuedAtServerMs ||
    payloadNonce.toUpperCase() !== session.nonce.toUpperCase()
  ) {
    return { ok: false, reason: 'POS QR payload mismatch. Scan the latest QR on POS.' };
  }
  const expectedSig = signBookingSessionWatermark({
    sessionId: session.sessionId,
    terminalId: session.terminalId,
    issuedAtServerMs: session.issuedAtServerMs,
    nonce: session.nonce,
  });
  if (payloadSig.toUpperCase() !== expectedSig) {
    return { ok: false, reason: 'Invalid POS QR signature. Scan directly from the POS screen.' };
  }
  return { ok: true };
}

function seatCreditBooking(bookingCode, guestName, creditMinor, notes) {
  return [
    bookingCode,
    {
      bookingCode,
      guestName,
      totalAmountMinor: creditMinor,
      paidAmountMinor: creditMinor,
      remainingBalanceMinor: 0,
      creditMinor,
      status: 'paid',
      items: [],
      scheduledTimeLabel: '11:00 WITA',
      notes,
    },
  ];
}

function createDefaultBookings(tenantId) {
  if (tenantId === 'senja') {
    return new Map([
      seatCreditBooking('BK-5H2M-7P9X', 'Ayu Lestari', 2000000, 'Hammock 4, seat for 2'),
      seatCreditBooking('BK-8T6K-3W4D', 'Bima Santoso', 3500000, 'Daybed 2, seat for 4'),
    ]);
  }
  return new Map([
    seatCreditBooking('BK-4C8S-2N6R', 'Maya Hartono', simMoney.units(2), 'Table 7, minimum spend paid online'),
    [
      'BK-7F4K-9M2P',
      {
        bookingCode: 'BK-7F4K-9M2P',
        guestName: 'Raka Pratama',
        totalAmountMinor: simMoney.units(1.2),
        paidAmountMinor: simMoney.units(0.6),
        remainingBalanceMinor: simMoney.units(0.6),
        status: 'deposit_paid',
        items: [
          { sku: 'MRC-BNS', name: 'Kintamani Natural 250g', unitPriceMinor: simMoney.units(0.8), quantity: 1 },
          { sku: 'BEV-ESP', name: 'Double Espresso', unitPriceMinor: simMoney.units(0.4), quantity: 1 },
        ],
        scheduledTimeLabel: '21:00 WITA',
        notes: 'Deposit paid online',
      },
    ],
    [
      'BK-3R8N-5W6Q',
      {
        bookingCode: 'BK-3R8N-5W6Q',
        guestName: 'Nadia Putri',
        totalAmountMinor: simMoney.units(0.7),
        paidAmountMinor: 0,
        remainingBalanceMinor: simMoney.units(0.7),
        status: 'pending_payment',
        items: [
          { sku: 'MRC-FLR', name: 'Flores Bajawa Washed 250g', unitPriceMinor: simMoney.units(0.7), quantity: 1 },
        ],
        scheduledTimeLabel: '19:30 WITA',
        notes: null,
      },
    ],
    [
      'BK-9D2V-4H7T',
      {
        bookingCode: 'BK-9D2V-4H7T',
        guestName: 'Kevin Wijaya',
        totalAmountMinor: 0,
        paidAmountMinor: 0,
        remainingBalanceMinor: 0,
        status: 'paid',
        items: [],
        scheduledTimeLabel: '22:00 WITA',
        notes: null,
      },
    ],
    [
      'BK-6X5L-8C3J',
      {
        bookingCode: 'BK-6X5L-8C3J',
        guestName: 'Sinta Dewi',
        totalAmountMinor: simMoney.units(0.525),
        paidAmountMinor: simMoney.units(0.525),
        remainingBalanceMinor: 0,
        status: 'checked_in',
        items: [
          { sku: 'BEV-MTC', name: 'Uji Matcha Latte', unitPriceMinor: simMoney.units(0.525), quantity: 1 },
        ],
        scheduledTimeLabel: '20:00 WITA',
        notes: null,
      },
    ],
  ]);
}

function normalizeBookingCode(rawInput) {
  const trimmed = String(rawInput || '').trim();
  if (!trimmed) return '';
  const upper = trimmed.toUpperCase();
  if (upper.startsWith('BOOKING:')) {
    return upper.slice('BOOKING:'.length).trim();
  }
  try {
    const parsed = new URL(trimmed);
    const q = parsed.searchParams.get('code') || parsed.searchParams.get('bookingCode');
    if (q && q.trim()) return q.trim().toUpperCase();
    const parts = parsed.pathname.split('/').filter(Boolean);
    if (parts.length > 0) return parts[parts.length - 1].trim().toUpperCase();
  } catch {
    // Plain code
  }
  return upper;
}

const BOOKING_QR_HMAC_SECRET =
  process.env.BOOKING_QR_HMAC_SECRET || crypto.randomBytes(32).toString('hex');
const BOOKING_QR_TTL_MS = 60 * 1000;

function signBookingSessionWatermark({ sessionId, terminalId, issuedAtServerMs, nonce }) {
  return crypto
    .createHmac('sha256', BOOKING_QR_HMAC_SECRET)
    .update(`${sessionId}|${terminalId}|${issuedAtServerMs}|${nonce}`)
    .digest('hex')
    .slice(0, 16)
    .toUpperCase();
}

function verifyBookingQrPayload(session, rawQrPayload) {
  const trimmed = String(rawQrPayload || '').trim();
  if (!trimmed) {
    return { ok: false, reason: 'Missing POS QR watermark. Scan directly from the POS screen.' };
  }
  const parts = trimmed.split(':');
  if (parts.length !== 6 || parts[0].toUpperCase() !== 'CHECKIN') {
    return { ok: false, reason: 'Invalid POS QR format. Scan directly from the POS screen.' };
  }
  const [, payloadSessionId, payloadTerminalId, payloadIssuedAtRaw, payloadNonce, payloadSig] =
    parts;
  const payloadIssuedAt = Number(payloadIssuedAtRaw);
  if (
    payloadSessionId.toUpperCase() !== session.sessionId.toUpperCase() ||
    payloadTerminalId !== session.terminalId ||
    !Number.isFinite(payloadIssuedAt) ||
    payloadIssuedAt !== session.issuedAtServerMs ||
    payloadNonce.toUpperCase() !== session.nonce.toUpperCase()
  ) {
    return {
      ok: false,
      reason: 'POS QR watermark mismatch. Refresh and scan the latest QR on POS.',
    };
  }
  const expectedSig = signBookingSessionWatermark({
    sessionId: session.sessionId,
    terminalId: session.terminalId,
    issuedAtServerMs: session.issuedAtServerMs,
    nonce: session.nonce,
  });
  const providedBuf = Buffer.from(payloadSig.toUpperCase(), 'utf8');
  const expectedBuf = Buffer.from(expectedSig, 'utf8');
  if (providedBuf.length !== expectedBuf.length || !crypto.timingSafeEqual(providedBuf, expectedBuf)) {
    return {
      ok: false,
      reason: 'Invalid or tampered POS QR signature. Scan directly from the POS screen.',
    };
  }
  return { ok: true };
}

function normalizeSessionId(rawInput) {
  const trimmed = String(rawInput || '').trim();
  if (!trimmed) return '';
  const upper = trimmed.toUpperCase();
  if (upper.startsWith('CHECKIN:')) {
    const parts = upper.split(':');
    return (parts[1] || '').trim();
  }
  try {
    const parsed = new URL(trimmed);
    const q = parsed.searchParams.get('session') || parsed.searchParams.get('sessionId');
    if (q && q.trim()) return q.trim().toUpperCase();
    const parts = parsed.pathname.split('/').filter(Boolean);
    if (parts.length > 0) return parts[parts.length - 1].trim().toUpperCase();
  } catch {
    // Plain session ID
  }
  return upper;
}

const state = {
  store: null,
  controls: {
    bffOnline: true,
    bffLatencyMs: 0,
    bffForceError: '',
    edcOnline: true,
    edcAutoMode: 'manual',
    edcCardProfile: 'visa',
    cardBalanceMinor: 0,
    cardUnlimited: false,
    cardStatus: 'active',
    cardTapBehavior: 'normal',
    printerOnline: true,
    printerStatus: 'PAPER_OK',
  },
  edc: {
    phase: 'IDLE',
    activeSale: null,
    stanCounter: 0,
    batchId: 'BATCH-SIM-001',
    transactionCount: 0,
    totalMinor: 0,
    history: [],
  },
  printer: {
    activeDeviceId: 'sim-printer-01',
    devices: [
      { deviceId: 'sim-printer-01', name: 'Counter Thermal 80mm (Virtual)' },
      { deviceId: 'sim-printer-02', name: 'Kitchen Impact 58mm (Virtual)' },
    ],
    receipts: [],
    lastDrawerKickAt: null,
    drawerKickCount: 0,
  },
  intents: new Map(),
  bookings: new Map(),
  bookingSessions: new Map(),
  coupons: new Map(),
  couponSessions: new Map(),
  logs: [],
};

const resellerDesk = new ResellerDesk({
  bookings: () => state.bookings,
  findPayment: (gatewayIntentId) => state.intents.get(gatewayIntentId),
  createBookingCode: () => generateBookingCode(state.bookings),
});

const uiClients = new Set();
const bookingScanClients = new Set();
const sessionStreamClients = new Map();
const couponSessionStreamClients = new Map();
let nextBookingSessionSeq = 1;
let nextCouponSessionSeq = 1;
let activeEdcStreamRes = null;
let activeEdcAutoTimer = null;
let nextLogId = 1;
let nextReceiptId = 1;
const pendingDelayedTriggers = new Map();

function broadcast(event, payload) {
  const frame = `event: ${event}\ndata: ${JSON.stringify(payload)}\n\n`;
  for (const res of uiClients) {
    try {
      res.write(frame);
    } catch {
      uiClients.delete(res);
    }
  }
}

function sendJson(res, statusCode, body) {
  const data = JSON.stringify(body);
  res.writeHead(statusCode, {
    'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': 'no-store',
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Headers': '*',
    'Access-Control-Allow-Methods': 'GET,POST,PUT,PATCH,DELETE,OPTIONS',
  });
  res.end(data);
}

function readBody(req) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    req.on('data', (chunk) => chunks.push(chunk));
    req.on('end', () => resolve(Buffer.concat(chunks)));
    req.on('error', reject);
  });
}

function parseJsonSafe(text) {
  if (!text) return null;
  try {
    return JSON.parse(text);
  } catch {
    return null;
  }
}

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

function pushLog(entry) {
  const record = {
    id: nextLogId++,
    timestamp: new Date().toISOString(),
    ...entry,
  };
  state.logs.unshift(record);
  if (state.logs.length > 150) {
    state.logs.length = 150;
  }
  broadcast('log', record);
  return record;
}

function upsertIntent(patch) {
  const id = patch.gatewayIntentId;
  if (!id) return null;
  const existing = state.intents.get(id) || {
    gatewayIntentId: id,
    tenderType: 'qris',
    amountMinor: 0,
    state: 'PENDING',
    orderId: null,
    idempotencyKey: null,
    qrPayload: null,
    vaNumber: null,
    vaBank: null,
    expiresAt: null,
    approvalCode: null,
    rrn: null,
    updatedAt: new Date().toISOString(),
  };
  const next = {
    ...existing,
    ...patch,
    updatedAt: new Date().toISOString(),
  };
  state.intents.set(id, next);
  if (state.intents.size > 80) {
    const oldestKey = state.intents.keys().next().value;
    if (oldestKey) state.intents.delete(oldestKey);
  }
  broadcast('intent', next);
  return next;
}

function snapshotState() {
  return {
    config: {
      port: config.port,
      mockoonUrl: config.mockoonUrl,
    },
    store: state.store,
    controls: state.controls,
    cardProfiles: CARD_PROFILES,
    edc: {
      ...state.edc,
      activeSale: state.edc.activeSale,
      history: state.edc.history.slice(0, 20),
    },
    printer: {
      activeDeviceId: state.printer.activeDeviceId,
      devices: state.printer.devices.map((d) => ({
        ...d,
        status: state.controls.printerOnline ? state.controls.printerStatus : 'BLUETOOTH_TIMEOUT',
        isActive: d.deviceId === state.printer.activeDeviceId,
      })),
      receipts: state.printer.receipts.slice(0, 25),
      lastDrawerKickAt: state.printer.lastDrawerKickAt,
      drawerKickCount: state.printer.drawerKickCount,
    },
    intents: Array.from(state.intents.values()).reverse(),
    bookings: Array.from(state.bookings.values()),
    coupons: Array.from(state.coupons.values()),
    logs: state.logs.slice(0, 80),
  };
}

function clearEdcTimers() {
  if (activeEdcAutoTimer) {
    clearTimeout(activeEdcAutoTimer);
    activeEdcAutoTimer = null;
  }
}

function emitEdcFrame(frame, { terminal = false } = {}) {
  state.edc.phase = frame.phase;
  const entry = {
    timestamp: new Date().toISOString(),
    ...frame,
    amountMinor: state.edc.activeSale?.amountMinor ?? null,
    idempotencyKey: state.edc.activeSale?.idempotencyKey ?? null,
  };
  state.edc.history.unshift(entry);
  if (state.edc.history.length > 40) {
    state.edc.history.length = 40;
  }

  if (activeEdcStreamRes && !activeEdcStreamRes.writableEnded) {
    activeEdcStreamRes.write(`data: ${JSON.stringify(frame)}\n\n`);
    if (terminal) {
      activeEdcStreamRes.end();
      activeEdcStreamRes = null;
    }
  }

  if (terminal) {
    clearEdcTimers();
    if (frame.phase === 'APPROVED' && state.edc.activeSale) {
      state.edc.transactionCount += 1;
      state.edc.totalMinor += Number(state.edc.activeSale.amountMinor || 0);
    }
    state.edc.activeSale = null;
  }

  broadcast('edc', {
    ...state.edc,
    history: state.edc.history.slice(0, 20),
  });
}

const CARD_ACTIONS = new Set([
  'tap_card',
  'reading_chip',
  'authorizing',
  'approve',
  'decline',
  'early_pull',
  'nfc_clash',
]);

function applyEdcAction(action, overrides = {}) {
  const sale = state.edc.activeSale;
  const profile = CARD_PROFILES[state.controls.edcCardProfile] || CARD_PROFILES.visa;

  if (CARD_ACTIONS.has(action) && !sale) {
    return { ok: false, error: 'No sale is waiting for a card' };
  }

  if (action === 'tap_card') {
    if (!state.controls.edcOnline) {
      return applyEdcAction('disconnect');
    }
    if (state.controls.cardTapBehavior === 'early_pull') {
      return applyEdcAction('early_pull');
    }
    if (state.controls.cardTapBehavior === 'nfc_clash') {
      return applyEdcAction('nfc_clash');
    }
    if (state.controls.cardStatus === 'expired') {
      return applyEdcAction('decline', {
        errorCode: 'EXPIRED_CARD',
        message: 'DECLINED: Card expired (code 54)',
      });
    }
    if (state.controls.cardStatus === 'blocked') {
      return applyEdcAction('decline', {
        errorCode: 'CARD_BLOCKED',
        message: 'DECLINED: Card blocked by issuer (code 62)',
      });
    }
    const saleAmount = Number(sale?.amountMinor || 0);
    if (!state.controls.cardUnlimited && saleAmount > 0 && saleAmount > state.controls.cardBalanceMinor) {
      return applyEdcAction('decline', {
        errorCode: 'INSUFFICIENT_FUNDS',
        message: `DECLINED: Insufficient balance (available ${simMoney.format(state.controls.cardBalanceMinor)})`,
      });
    }
    if (!state.controls.cardUnlimited && saleAmount > 0) {
      state.controls.cardBalanceMinor = Math.max(0, state.controls.cardBalanceMinor - saleAmount);
      broadcast('controls', state.controls);
    }
    return applyEdcAction('approve', overrides);
  }

  switch (action) {
    case 'reading_chip':
      emitEdcFrame({
        phase: 'READING_CHIP',
        message: `READING_CHIP card=${profile.maskedPan}`,
      });
      return { ok: true };
    case 'authorizing':
      emitEdcFrame({
        phase: 'AUTHORIZING',
        message: 'AUTHORIZING with acquirer host',
      });
      return { ok: true };
    case 'approve': {
      state.edc.stanCounter += 1;
      const stan = String(state.edc.stanCounter).padStart(6, '0');
      const approvalCode = overrides.approvalCode || `APPR${String(Math.floor(1000 + Math.random() * 9000))}`;
      if (sale && !overrides.skipIntermediate) {
        if (state.edc.phase === 'WAITING_FOR_CARD' || state.edc.phase === 'IDLE') {
          emitEdcFrame({
            phase: 'READING_CHIP',
            message: `READING_CHIP card=${overrides.maskedPan || profile.maskedPan}`,
          });
        }
        if (state.edc.phase !== 'AUTHORIZING') {
          emitEdcFrame({
            phase: 'AUTHORIZING',
            message: `AUTHORIZING amount=${sale.amountMinor} stan=${stan}`,
          });
        }
      }
      emitEdcFrame(
        {
          phase: 'APPROVED',
          message: `APPROVED stan=${stan} code=${approvalCode}`,
          stan,
          approvalCode,
          maskedPan: overrides.maskedPan || profile.maskedPan,
          cardTokenHash: overrides.cardTokenHash || profile.cardTokenHash,
        },
        { terminal: true },
      );
      return { ok: true, stan, approvalCode };
    }
    case 'decline':
      emitEdcFrame(
        {
          phase: 'DECLINED',
          message: overrides.message || 'DECLINED: Insufficient funds (code 51)',
          errorCode: overrides.errorCode || 'EDC_DECLINED',
        },
        { terminal: true },
      );
      return { ok: true };
    case 'early_pull':
      emitEdcFrame(
        {
          phase: 'EARLY_CHIP_PULL',
          message: 'EMV_EARLY_CARD_REMOVAL: Chip card removed before read completed.',
          errorCode: 'EMV_EARLY_CARD_REMOVAL',
        },
        { terminal: true },
      );
      return { ok: true };
    case 'nfc_clash':
      emitEdcFrame(
        {
          phase: 'NFC_CLASH',
          message: 'NFC_COLLISION_MULTI_CARD: Multiple contactless cards detected.',
          errorCode: 'NFC_COLLISION_MULTI_CARD',
        },
        { terminal: true },
      );
      return { ok: true };
    case 'disconnect':
      state.controls.edcOnline = false;
      broadcast('controls', state.controls);
      emitEdcFrame(
        {
          phase: 'DISCONNECTED',
          message: 'EDC peripheral disconnected',
          errorCode: 'EDC_DISCONNECTED',
        },
        { terminal: true },
      );
      return { ok: true };
    case 'cancel':
      emitEdcFrame(
        {
          phase: 'DECLINED',
          message: 'Sale cancelled by terminal',
          errorCode: 'CANCELLED',
        },
        { terminal: true },
      );
      return { ok: true };
    case 'reset':
      clearEdcTimers();
      if (activeEdcStreamRes && !activeEdcStreamRes.writableEnded) {
        activeEdcStreamRes.end();
        activeEdcStreamRes = null;
      }
      state.edc.activeSale = null;
      state.edc.phase = state.controls.edcOnline ? 'IDLE' : 'DISCONNECTED';
      broadcast('edc', {
        ...state.edc,
        history: state.edc.history.slice(0, 20),
      });
      return { ok: true };
    case 'new-batch':
      state.edc.transactionCount = 0;
      state.edc.totalMinor = 0;
      for (const [intentId, intent] of state.intents) {
        if (!intent.resellerId) state.intents.delete(intentId);
      }
      return { ok: true };
    default:
      return { ok: false, error: `Unknown EDC action: ${action}` };
  }
}

function forwardToMockoon({ method, pathWithQuery, headers = {}, bodyBuffer = Buffer.alloc(0) }) {
  return new Promise((resolve, reject) => {
    const start = Date.now();
    const outHeaders = { ...headers };
    delete outHeaders.host;
    delete outHeaders['content-length'];
    if (bodyBuffer.length > 0) {
      outHeaders['content-length'] = String(bodyBuffer.length);
    }

    const upstreamReq = http.request(
      {
        hostname: mockoonOrigin.hostname,
        port: mockoonOrigin.port || 80,
        path: pathWithQuery,
        method,
        headers: outHeaders,
        timeout: 8000,
      },
      (upstreamRes) => {
        const chunks = [];
        upstreamRes.on('data', (c) => chunks.push(c));
        upstreamRes.on('end', () => {
          resolve({
            statusCode: upstreamRes.statusCode || 502,
            headers: upstreamRes.headers,
            bodyBuffer: Buffer.concat(chunks),
            latencyMs: Date.now() - start,
          });
        });
      },
    );

    upstreamReq.on('timeout', () => {
      upstreamReq.destroy(new Error('Upstream Mockoon timeout'));
    });
    upstreamReq.on('error', reject);
    if (bodyBuffer.length > 0) {
      upstreamReq.write(bodyBuffer);
    }
    upstreamReq.end();
  });
}

async function fetchFromMockoon(pathWithQuery, tenantId) {
  const resp = await forwardToMockoon({
    method: 'GET',
    pathWithQuery,
    headers: tenantId ? { 'x-tenant-id': tenantId } : {},
  });
  const body = parseJsonSafe(resp.bodyBuffer.toString('utf8'));
  if (resp.statusCode !== 200 || !body) {
    throw new Error(`${pathWithQuery} returned HTTP ${resp.statusCode}`);
  }
  return body;
}

async function loadCoupons(tenantId) {
  const coupons = await fetchFromMockoon('/v1/coupons', tenantId);
  return new Map(coupons.map((coupon) => [coupon.code, coupon]));
}

async function loadStore(tenantId) {
  const [storeConfig, coupons, resellers] = await Promise.all([
    fetchFromMockoon('/v1/terminal/config', tenantId),
    loadCoupons(tenantId),
    fetchFromMockoon('/v1/mock/resellers', tenantId),
  ]);
  resellerDesk.load(resellers);
  simMoney.use(storeConfig.moneySettings);
  state.store = { tenantId, config: storeConfig };
  state.controls.cardBalanceMinor = simMoney.units(10);
  state.bookings = createDefaultBookings(tenantId);
  state.bookingSessions.clear();
  state.coupons = coupons;
  state.couponSessions.clear();
  broadcast('snapshot', snapshotState());
}

let storeLoading = Promise.resolve();

function ensureStore(tenantId) {
  storeLoading = storeLoading.then(async () => {
    if (state.store && (!tenantId || state.store.tenantId === tenantId)) return;
    try {
      await loadStore(tenantId);
    } catch (err) {
      console.warn(`Store settings are not available yet: ${err.message}`);
    }
  });
  return storeLoading;
}

async function triggerMockoonIntent(intentId, nextState) {
  const payload = Buffer.from(JSON.stringify({ state: nextState }));
  const pathWithQuery = `/v1/mock/payments/${encodeURIComponent(intentId)}/trigger`;
  const resp = await forwardToMockoon({
    method: 'POST',
    pathWithQuery,
    headers: { 'content-type': 'application/json' },
    bodyBuffer: payload,
  });
  const text = resp.bodyBuffer.toString('utf8');
  const json = parseJsonSafe(text);
  pushLog({
    source: 'simulator',
    method: 'POST',
    path: pathWithQuery,
    statusCode: resp.statusCode,
    latencyMs: resp.latencyMs,
    requestBody: { state: nextState },
    responseBody: json ?? text,
  });
  if (resp.statusCode >= 200 && resp.statusCode < 300) {
    upsertIntent({
      gatewayIntentId: intentId,
      state: nextState,
    });
  }
  return { statusCode: resp.statusCode, body: json ?? text };
}

function addQrisPayload(method, pathname, reqJson, resJson) {
  if (
    method !== 'POST' ||
    pathname !== '/v1/payments/authorize' ||
    reqJson?.tenderType !== 'qris' ||
    !resJson?.gatewayIntentId ||
    !state.store
  ) {
    return false;
  }
  resJson.qrPayload = buildQrisPayload({
    storeConfig: state.store.config,
    intentId: resJson.gatewayIntentId,
    orderId: reqJson.orderId || resJson.gatewayIntentId,
    amountMinor: Number(reqJson.amountMinor || 0),
  });
  return true;
}

function capturePaymentIntent(method, pathname, reqJson, resJson, reqHeaders = {}) {
  if (!resJson || typeof resJson !== 'object') return;

  if (method === 'POST' && (pathname === '/v1/payments/authorize' || pathname === '/v1/payments/holds')) {
    if (resJson.gatewayIntentId) {
      upsertIntent({
        gatewayIntentId: resJson.gatewayIntentId,
        tenderType: reqJson?.tenderType || 'qris',
        amountMinor: Number(reqJson?.amountMinor || 0),
        orderId: reqJson?.orderId || null,
        resellerId: reqJson?.resellerId || null,
        idempotencyKey: reqJson?.idempotencyKey || null,
        state: resJson.state || (pathname.endsWith('/holds') ? 'HELD' : 'PENDING'),
        qrPayload: resJson.qrPayload || null,
        vaNumber: resJson.vaNumber || null,
        vaBank: resJson.vaBank || null,
        expiresAt: resJson.expiresAt || resJson.expiryAt || null,
        approvalCode: resJson.approvalCode || null,
        rrn: resJson.rrn || null,
      });
    }
    return;
  }

  const intentMatch = pathname.match(/^\/v1\/payments\/(?:holds\/)?([^/]+)\/(commit|release|void|refund|status)$/);
  if (intentMatch) {
    const intentId = decodeURIComponent(intentMatch[1]);
    if (resJson.state === 'REVERSED') {
      const isRefund = intentMatch[2] === 'refund';
      const isRecorded = resellerDesk.recordRefund({
        gatewayIntentId: intentId,
        amountMinor: isRefund ? reqJson?.amountMinor : undefined,
        requestKey: reqHeaders['idempotency-key'],
      });
      if (isRecorded) broadcast('bookings', Array.from(state.bookings.values()));
    }
    if (resJson.state) {
      upsertIntent({
        gatewayIntentId: intentId,
        state: resJson.state,
        expiresAt: resJson.expiresAt || resJson.expiryAt || undefined,
        approvalCode: resJson.approvalCode || undefined,
        rrn: resJson.rrn || undefined,
      });
    }
  }
}

function serveStaticFile(reqPath, res) {
  const rel = reqPath === '/' ? 'index.html' : reqPath.replace(/^\/+/, '');
  const resolved = path.normalize(path.join(PUBLIC_DIR, rel));
  if (!resolved.startsWith(PUBLIC_DIR)) {
    res.writeHead(403);
    res.end('Forbidden');
    return;
  }
  fs.readFile(resolved, (err, data) => {
    if (err) {
      res.writeHead(404);
      res.end('Not found');
      return;
    }
    const ext = path.extname(resolved);
    res.writeHead(200, {
      'Content-Type': MIME_TYPES[ext] || 'application/octet-stream',
      'Cache-Control': 'no-store',
    });
    res.end(data);
  });
}

async function handleSimApi(req, res, url) {
  const pathname = url.pathname;
  const method = req.method || 'GET';

  if (method === 'GET' && pathname === '/__sim/events') {
    res.writeHead(200, {
      'Content-Type': 'text/event-stream',
      'Cache-Control': 'no-cache',
      Connection: 'keep-alive',
      'Access-Control-Allow-Origin': '*',
    });
    res.write(`event: snapshot\ndata: ${JSON.stringify(snapshotState())}\n\n`);
    uiClients.add(res);
    req.on('close', () => uiClients.delete(res));
    return;
  }

  if (method === 'GET' && pathname === '/__sim/state') {
    sendJson(res, 200, snapshotState());
    return;
  }

  if (method === 'POST' && pathname === '/__sim/controls') {
    const raw = await readBody(req);
    const body = parseJsonSafe(raw.toString('utf8')) || {};
    state.controls = {
      ...state.controls,
      ...(typeof body.bffOnline === 'boolean' ? { bffOnline: body.bffOnline } : {}),
      ...(typeof body.bffLatencyMs === 'number' ? { bffLatencyMs: Math.max(0, Math.min(10000, body.bffLatencyMs)) } : {}),
      ...(typeof body.bffForceError === 'string' ? { bffForceError: body.bffForceError } : {}),
      ...(typeof body.edcOnline === 'boolean' ? { edcOnline: body.edcOnline } : {}),
      ...(typeof body.edcAutoMode === 'string' ? { edcAutoMode: body.edcAutoMode } : {}),
      ...(typeof body.edcCardProfile === 'string' ? { edcCardProfile: body.edcCardProfile } : {}),
      ...(typeof body.cardBalanceMinor === 'number' ? { cardBalanceMinor: Math.max(0, Math.round(body.cardBalanceMinor)) } : {}),
      ...(typeof body.cardUnlimited === 'boolean' ? { cardUnlimited: body.cardUnlimited } : {}),
      ...(typeof body.cardStatus === 'string' ? { cardStatus: body.cardStatus } : {}),
      ...(typeof body.cardTapBehavior === 'string' ? { cardTapBehavior: body.cardTapBehavior } : {}),
      ...(typeof body.printerOnline === 'boolean' ? { printerOnline: body.printerOnline } : {}),
      ...(typeof body.printerStatus === 'string' ? { printerStatus: body.printerStatus } : {}),
    };
    if (!state.controls.edcOnline) {
      if (state.edc.activeSale) {
        applyEdcAction('disconnect');
      } else {
        state.edc.phase = 'DISCONNECTED';
        broadcast('edc', { ...state.edc, history: state.edc.history.slice(0, 20) });
      }
    } else if (state.edc.phase === 'DISCONNECTED') {
      state.edc.phase = 'IDLE';
      broadcast('edc', { ...state.edc, history: state.edc.history.slice(0, 20) });
    }
    broadcast('controls', state.controls);
    broadcast('printer', snapshotState().printer);
    sendJson(res, 200, { ok: true, controls: state.controls });
    return;
  }

  if (method === 'POST' && pathname === '/__sim/edc/action') {
    const raw = await readBody(req);
    const body = parseJsonSafe(raw.toString('utf8')) || {};
    const result = applyEdcAction(body.action || '', body);
    sendJson(res, result.ok ? 200 : 400, result);
    return;
  }

  const triggerMatch = pathname.match(/^\/__sim\/payments\/([^/]+)\/trigger$/);
  if (method === 'POST' && triggerMatch) {
    const intentId = decodeURIComponent(triggerMatch[1]);
    const raw = await readBody(req);
    const body = parseJsonSafe(raw.toString('utf8')) || {};
    const nextState = String(body.state || 'PAID').toUpperCase();
    const delayMs = Number(body.delayMs || 0);

    const existingTimer = pendingDelayedTriggers.get(intentId);
    if (existingTimer) {
      clearTimeout(existingTimer);
      pendingDelayedTriggers.delete(intentId);
    }

    if (delayMs > 0) {
      const fireAt = Date.now() + delayMs;
      upsertIntent({
        gatewayIntentId: intentId,
        scheduledState: nextState,
        scheduledAt: new Date(fireAt).toISOString(),
      });
      const timer = setTimeout(async () => {
        pendingDelayedTriggers.delete(intentId);
        try {
          await triggerMockoonIntent(intentId, nextState);
          upsertIntent({
            gatewayIntentId: intentId,
            scheduledState: null,
            scheduledAt: null,
          });
        } catch (err) {
          pushLog({
            source: 'simulator',
            method: 'POST',
            path: `/v1/mock/payments/${intentId}/trigger`,
            statusCode: 502,
            latencyMs: 0,
            responseBody: { error: err.message },
          });
        }
      }, delayMs);
      pendingDelayedTriggers.set(intentId, timer);
      sendJson(res, 202, { ok: true, scheduled: true, intentId, state: nextState, delayMs });
      return;
    }

    try {
      const resp = await triggerMockoonIntent(intentId, nextState);
      sendJson(res, resp.statusCode, resp.body);
    } catch (err) {
      sendJson(res, 502, { error: `Failed to reach Mockoon: ${err.message}` });
    }
    return;
  }

  if (method === 'POST' && pathname === '/__sim/logs/clear') {
    state.logs = [];
    broadcast('logs_cleared', {});
    sendJson(res, 200, { ok: true });
    return;
  }

  if (method === 'POST' && pathname === '/__sim/printer/clear') {
    state.printer.receipts = [];
    broadcast('printer', snapshotState().printer);
    sendJson(res, 200, { ok: true });
    return;
  }

  if (method === 'GET' && pathname === '/__sim/bookings/stream') {
    res.writeHead(200, {
      'Content-Type': 'text/event-stream',
      'Cache-Control': 'no-cache',
      Connection: 'keep-alive',
      'Access-Control-Allow-Origin': '*',
    });
    res.write('event: ready\ndata: {"ok":true}\n\n');
    bookingScanClients.add(res);
    req.on('close', () => bookingScanClients.delete(res));
    return;
  }

  if (method === 'POST' && pathname === '/__sim/bookings/scan') {
    const raw = await readBody(req);
    const body = parseJsonSafe(raw.toString('utf8')) || {};
    const code = normalizeBookingCode(body.code || body.qrPayload || '');
    if (!code) {
      sendJson(res, 400, { ok: false, errorMessage: 'Missing booking code.' });
      return;
    }
    const booking = state.bookings.get(code) || null;
    const scanPayload = {
      code,
      qrPayload: `BOOKING:${code}`,
      found: Boolean(booking),
      booking,
      scannedAt: new Date().toISOString(),
    };
    const frame = `event: scan\ndata: ${JSON.stringify(scanPayload)}\n\n`;
    for (const client of bookingScanClients) {
      try {
        client.write(frame);
      } catch {
        bookingScanClients.delete(client);
      }
    }
    broadcast('booking_scan', scanPayload);
    pushLog({
      source: 'simulator',
      method,
      path: pathname,
      statusCode: booking ? 200 : 404,
      latencyMs: 0,
      requestBody: { code },
      responseBody: scanPayload,
    });
    sendJson(res, booking ? 200 : 404, {
      ok: Boolean(booking),
      ...scanPayload,
      ...(booking ? {} : { errorMessage: `Booking "${code}" was not found.` }),
    });
    return;
  }

  if (method === 'POST' && pathname === '/__sim/bookings/create') {
    const raw = await readBody(req);
    const body = parseJsonSafe(raw.toString('utf8')) || {};
    const code = normalizeBookingCode(
      body.bookingCode || generateBookingCode(state.bookings),
    );
    const totalMinor = Math.max(0, Math.round(Number(body.totalAmountMinor || 0)));
    const requestedStatus = String(body.status || '').trim().toLowerCase();
    let paidMinor = Math.max(0, Math.min(totalMinor, Math.round(Number(body.paidAmountMinor || 0))));
    let remainingMinor = Math.max(0, totalMinor - paidMinor);
    let status =
      remainingMinor === 0
        ? 'paid'
        : paidMinor > 0
          ? 'deposit_paid'
          : 'pending_payment';
    if (requestedStatus === 'checked_in') {
      paidMinor = totalMinor;
      remainingMinor = 0;
      status = 'checked_in';
    } else if (requestedStatus === 'paid') {
      paidMinor = totalMinor;
      remainingMinor = 0;
      status = 'paid';
    } else if (requestedStatus === 'pending_payment') {
      paidMinor = 0;
      remainingMinor = totalMinor;
      status = totalMinor > 0 ? 'pending_payment' : 'paid';
    }
    const notesRaw = body.notes ? String(body.notes).trim() : '';
    const normalizedItems = Array.isArray(body.items) && body.items.length > 0
      ? body.items
          .filter((item) => item && typeof item.name === 'string' && item.name.trim())
          .map((item, idx) => ({
            sku: item.sku ? String(item.sku).trim() : `BOOKING-ITEM-${idx + 1}`,
            name: String(item.name).trim(),
            unitPriceMinor: Math.max(0, Math.round(Number(item.unitPriceMinor || 0))),
            quantity: Math.max(1, Math.round(Number(item.quantity || 1))),
          }))
      : totalMinor > 0
        ? [{ sku: 'BOOKING-PKG', name: 'Reserved Package', unitPriceMinor: totalMinor, quantity: 1 }]
        : [];
    const booking = {
      bookingCode: code,
      guestName: String(body.guestName || 'Guest').trim() || 'Guest',
      totalAmountMinor: totalMinor,
      paidAmountMinor: paidMinor,
      remainingBalanceMinor: remainingMinor,
      status,
      items: normalizedItems,
      scheduledTimeLabel: body.scheduledTimeLabel ? String(body.scheduledTimeLabel).trim() : '21:00 WITA',
      notes: notesRaw || null,
    };
    state.bookings.set(code, booking);
    broadcast('bookings', Array.from(state.bookings.values()));
    sendJson(res, 201, { ok: true, booking });
    return;
  }

  const deleteBookingMatch = pathname.match(/^\/__sim\/bookings\/([^/]+)$/);
  if (method === 'DELETE' && deleteBookingMatch) {
    const code = normalizeBookingCode(decodeURIComponent(deleteBookingMatch[1]));
    if (!state.bookings.has(code)) {
      sendJson(res, 404, { ok: false, errorMessage: `Booking "${code}" was not found.` });
      return;
    }
    state.bookings.delete(code);
    broadcast('bookings', Array.from(state.bookings.values()));
    sendJson(res, 200, { ok: true, deletedCode: code, bookings: Array.from(state.bookings.values()) });
    return;
  }

  if (method === 'POST' && pathname === '/__sim/bookings/reset') {
    state.bookings = createDefaultBookings(state.store?.tenantId);
    state.bookingSessions.clear();
    broadcast('bookings', Array.from(state.bookings.values()));
    sendJson(res, 200, { ok: true, bookings: Array.from(state.bookings.values()) });
    return;
  }

  if (method === 'POST' && pathname === '/__sim/coupons/reset') {
    state.coupons = await loadCoupons(state.store?.tenantId);
    state.couponSessions.clear();
    broadcast('coupons', Array.from(state.coupons.values()));
    sendJson(res, 200, { ok: true, coupons: Array.from(state.coupons.values()) });
    return;
  }

  sendJson(res, 404, { error: 'Unknown simulator endpoint' });
}

async function handleHalApi(req, res, url) {
  const pathname = url.pathname;
  const method = req.method || 'GET';

  if (pathname.startsWith('/__hal/edc/')) {
    if (method === 'GET' && pathname === '/__hal/edc/health') {
      const connected = state.controls.edcOnline;
      pushLog({
        source: 'pos-hal',
        method,
        path: pathname,
        statusCode: connected ? 200 : 503,
        latencyMs: 0,
        responseBody: { connected },
      });
      sendJson(res, connected ? 200 : 503, { connected });
      return;
    }

    if (method === 'GET' && pathname === '/__hal/edc/batch-totals') {
      if (!state.controls.edcOnline) {
        sendJson(res, 503, { errorCode: 'EDC_DISCONNECTED', message: 'EDC reader is offline' });
        return;
      }
      const totals = {
        batchId: state.edc.batchId,
        transactionCount: state.edc.transactionCount,
        totalMinor: state.edc.totalMinor,
      };
      sendJson(res, 200, totals);
      return;
    }

    if (method === 'POST' && pathname === '/__hal/edc/sales/cancel') {
      if (state.edc.activeSale || activeEdcStreamRes) {
        applyEdcAction('cancel');
      }
      pushLog({
        source: 'pos-hal',
        method,
        path: pathname,
        statusCode: 200,
        latencyMs: 0,
        responseBody: { ok: true },
      });
      sendJson(res, 200, { ok: true });
      return;
    }

    if (method === 'POST' && pathname === '/__hal/edc/sales/stream') {
      const raw = await readBody(req);
      const body = parseJsonSafe(raw.toString('utf8')) || {};
      const idempotencyKey = String(body.idempotencyKey || '');
      const amountMinor = Number(body.amountMinor || 0);

      pushLog({
        source: 'pos-hal',
        method,
        path: pathname,
        statusCode: state.controls.edcOnline ? 200 : 503,
        latencyMs: 0,
        requestBody: { idempotencyKey, amountMinor },
        responseBody: { mode: state.controls.edcAutoMode },
      });

      res.writeHead(200, {
        'Content-Type': 'text/event-stream',
        'Cache-Control': 'no-cache',
        Connection: 'keep-alive',
        'Access-Control-Allow-Origin': '*',
      });

      clearEdcTimers();
      if (activeEdcStreamRes && !activeEdcStreamRes.writableEnded) {
        activeEdcStreamRes.end();
      }
      activeEdcStreamRes = res;

      req.on('close', () => {
        if (activeEdcStreamRes === res) {
          activeEdcStreamRes = null;
          clearEdcTimers();
          if (state.edc.activeSale) {
            state.edc.activeSale = null;
            state.edc.phase = state.controls.edcOnline ? 'IDLE' : 'DISCONNECTED';
            broadcast('edc', { ...state.edc, history: state.edc.history.slice(0, 20) });
          }
        }
      });

      state.edc.activeSale = {
        idempotencyKey,
        amountMinor,
        startedAt: new Date().toISOString(),
      };

      if (!state.controls.edcOnline) {
        emitEdcFrame(
          {
            phase: 'DISCONNECTED',
            message: `EDC peripheral disconnected for key=${idempotencyKey}`,
            errorCode: 'EDC_DISCONNECTED',
          },
          { terminal: true },
        );
        return;
      }

      emitEdcFrame({
        phase: 'WAITING_FOR_CARD',
        message: `WAITING_FOR_CARD amount=${amountMinor} key=${idempotencyKey}`,
      });

      const autoMode = state.controls.edcAutoMode;
      if (autoMode && autoMode !== 'manual') {
        activeEdcAutoTimer = setTimeout(() => {
          applyEdcAction(autoMode);
        }, 1200);
      }
      return;
    }
  }

  if (pathname.startsWith('/__hal/printer/')) {
    const currentStatus = state.controls.printerOnline
      ? state.controls.printerStatus
      : 'BLUETOOTH_TIMEOUT';

    if (method === 'GET' && pathname === '/__hal/printer/devices') {
      const devices = state.printer.devices.map((d) => ({
        ...d,
        status: currentStatus,
        isActive: d.deviceId === state.printer.activeDeviceId,
      }));
      sendJson(res, 200, { devices });
      return;
    }

    if (method === 'POST' && pathname === '/__hal/printer/active') {
      const raw = await readBody(req);
      const body = parseJsonSafe(raw.toString('utf8')) || {};
      if (body.deviceId) {
        state.printer.activeDeviceId = String(body.deviceId);
        broadcast('printer', snapshotState().printer);
      }
      sendJson(res, 200, { activeDeviceId: state.printer.activeDeviceId });
      return;
    }

    if (method === 'GET' && pathname === '/__hal/printer/status') {
      sendJson(res, 200, { status: currentStatus });
      return;
    }

    if (method === 'POST' && pathname === '/__hal/printer/print') {
      const raw = await readBody(req);
      const body = parseJsonSafe(raw.toString('utf8')) || {};
      const receipt = {
        id: nextReceiptId++,
        printedAt: new Date().toISOString(),
        deviceId: state.printer.activeDeviceId,
        orderId: body.orderId || 'UNKNOWN',
        receiptNumber: body.receiptNumber || 'RCPT-000',
        printCount: Number(body.printCount || 0),
        isDuplicate: Number(body.printCount || 0) >= 1,
        contentLines: Array.isArray(body.contentLines) ? body.contentLines.map(String) : [],
        status: currentStatus,
      };
      state.printer.receipts.unshift(receipt);
      if (state.printer.receipts.length > 50) {
        state.printer.receipts.length = 50;
      }
      broadcast('printer', snapshotState().printer);
      pushLog({
        source: 'pos-hal',
        method,
        path: pathname,
        statusCode: 200,
        latencyMs: 0,
        requestBody: {
          orderId: receipt.orderId,
          receiptNumber: receipt.receiptNumber,
          printCount: receipt.printCount,
        },
        responseBody: { status: currentStatus },
      });
      sendJson(res, 200, { status: currentStatus });
      return;
    }

    if (method === 'POST' && pathname === '/__hal/printer/cash-drawer') {
      if (!state.controls.printerOnline) {
        sendJson(res, 503, { status: 'BLUETOOTH_TIMEOUT' });
        return;
      }
      state.printer.drawerKickCount += 1;
      state.printer.lastDrawerKickAt = new Date().toISOString();
      broadcast('printer', snapshotState().printer);
      pushLog({
        source: 'pos-hal',
        method,
        path: pathname,
        statusCode: 200,
        latencyMs: 0,
        responseBody: { kicked: true, count: state.printer.drawerKickCount },
      });
      sendJson(res, 200, { kicked: true });
      return;
    }
  }

  sendJson(res, 404, { error: 'Unknown HAL endpoint' });
}

async function handleProxy(req, res, url) {
  const method = req.method || 'GET';
  const pathWithQuery = url.pathname + url.search;
  const reqBuffer = await readBody(req);
  const reqText = reqBuffer.toString('utf8');
  const reqJson = parseJsonSafe(reqText);

  if (state.controls.bffLatencyMs > 0) {
    await sleep(state.controls.bffLatencyMs);
  }

  if (!state.controls.bffOnline) {
    pushLog({
      source: 'pos-bff',
      method,
      path: pathWithQuery,
      statusCode: 503,
      latencyMs: state.controls.bffLatencyMs,
      requestBody: reqJson ?? (reqText || null),
      responseBody: { errorCode: 'SIM_BFF_OFFLINE', message: 'Cloud BFF simulator switch is OFF' },
    });
    sendJson(res, 503, {
      errorCode: 'SIM_BFF_OFFLINE',
      message: 'Cloud BFF simulator switch is OFF',
    });
    return;
  }

  if (state.controls.bffForceError === 'timeout') {
    await sleep(6000);
    pushLog({
      source: 'pos-bff',
      method,
      path: pathWithQuery,
      statusCode: 504,
      latencyMs: 6000 + state.controls.bffLatencyMs,
      requestBody: reqJson ?? (reqText || null),
      responseBody: { errorCode: 'SIM_TIMEOUT', message: 'Forced timeout from simulator' },
    });
    sendJson(res, 504, { errorCode: 'SIM_TIMEOUT', message: 'Forced timeout from simulator' });
    return;
  }

  if (state.controls.bffForceError === '500' || state.controls.bffForceError === '503') {
    const code = Number(state.controls.bffForceError);
    const body = { errorCode: `SIM_HTTP_${code}`, message: `Forced HTTP ${code} from simulator` };
    pushLog({
      source: 'pos-bff',
      method,
      path: pathWithQuery,
      statusCode: code,
      latencyMs: state.controls.bffLatencyMs,
      requestBody: reqJson ?? (reqText || null),
      responseBody: body,
    });
    sendJson(res, code, body);
    return;
  }

  if (method === 'GET' && handleClearingSummary(res, url.pathname)) {
    return;
  }

  try {
    const upstream = await forwardToMockoon({
      method,
      pathWithQuery,
      headers: req.headers,
      bodyBuffer: reqBuffer,
    });
    const isImage = String(upstream.headers['content-type'] || '').startsWith('image/');
    const resText = isImage ? '[image]' : upstream.bodyBuffer.toString('utf8');
    const resJson = parseJsonSafe(resText);

    const hasQrisPayload = addQrisPayload(method, url.pathname, reqJson, resJson);
    capturePaymentIntent(method, url.pathname, reqJson, resJson, req.headers);
    pushLog({
      source: 'pos-bff',
      method,
      path: pathWithQuery,
      statusCode: upstream.statusCode,
      latencyMs: upstream.latencyMs + state.controls.bffLatencyMs,
      requestBody: reqJson ?? (reqText || null),
      responseBody: resJson ?? (resText || null),
    });

    const responseHeaders = {
      ...upstream.headers,
      'access-control-allow-origin': '*',
      'access-control-allow-headers': '*',
      'access-control-allow-methods': 'GET,POST,PUT,PATCH,DELETE,OPTIONS',
    };
    delete responseHeaders['content-length'];
    res.writeHead(upstream.statusCode, responseHeaders);
    res.end(hasQrisPayload ? JSON.stringify(resJson) : upstream.bodyBuffer);
  } catch (err) {
    const body = {
      errorCode: 'MOCKOON_UNREACHABLE',
      message: `Cannot reach Mockoon at ${config.mockoonUrl}: ${err.message}`,
    };
    pushLog({
      source: 'pos-bff',
      method,
      path: pathWithQuery,
      statusCode: 502,
      latencyMs: state.controls.bffLatencyMs,
      requestBody: reqJson ?? (reqText || null),
      responseBody: body,
    });
    sendJson(res, 502, body);
  }
}

async function handleBookingsApi(req, res, url) {
  const method = req.method || 'GET';
  const pathname = url.pathname;

  if (state.controls.bffLatencyMs > 0) {
    await sleep(state.controls.bffLatencyMs);
  }
  if (!state.controls.bffOnline) {
    sendJson(res, 503, {
      errorCode: 'SIM_BFF_OFFLINE',
      errorMessage: 'Cloud BFF simulator switch is OFF',
    });
    return true;
  }

  if (method === 'GET' && pathname === '/v1/bookings') {
    sendJson(res, 200, Array.from(state.bookings.values()));
    return true;
  }

  if (method === 'POST' && pathname === '/v1/bookings/sessions') {
    const raw = await readBody(req);
    const reqJson = parseJsonSafe(raw.toString('utf8')) || {};
    const terminalId = String(reqJson.terminalId || 'POS-TERM-01').trim() || 'POS-TERM-01';
    for (const [existingId, existingSession] of state.bookingSessions.entries()) {
      if (existingSession.terminalId === terminalId && existingSession.status === 'waiting') {
        state.bookingSessions.set(existingId, { ...existingSession, status: 'superseded' });
        const staleClients = sessionStreamClients.get(existingId);
        if (staleClients) {
          for (const clientRes of staleClients) {
            try {
              clientRes.write(`event: superseded\ndata: ${JSON.stringify({ sessionId: existingId })}\n\n`);
              clientRes.end();
            } catch {
              // ignore
            }
          }
          sessionStreamClients.delete(existingId);
        }
      }
    }
    const idSalt = crypto.randomBytes(3).toString('hex').toUpperCase();
    const sessionId = `CHK-${String(nextBookingSessionSeq++).padStart(4, '0')}-${idSalt}`;
    const issuedAtServerMs = Date.now();
    const expiresAtServerMs = issuedAtServerMs + BOOKING_QR_TTL_MS;
    const nonce = crypto.randomBytes(6).toString('hex').toUpperCase();
    const watermark = signBookingSessionWatermark({
      sessionId,
      terminalId,
      issuedAtServerMs,
      nonce,
    });
    const qrPayload = `CHECKIN:${sessionId}:${terminalId}:${issuedAtServerMs}:${nonce}:${watermark}`;
    const session = {
      sessionId,
      terminalId,
      qrPayload,
      nonce,
      watermark,
      status: 'waiting',
      bookingCode: null,
      createdAt: new Date(issuedAtServerMs).toISOString(),
      issuedAtServerMs,
      expiresAtServerMs,
    };
    state.bookingSessions.set(sessionId, session);
    if (state.bookingSessions.size > 40) {
      const oldest = state.bookingSessions.keys().next().value;
      if (oldest) state.bookingSessions.delete(oldest);
    }
    pushLog({
      source: 'pos-bff',
      method,
      path: pathname,
      statusCode: 201,
      latencyMs: state.controls.bffLatencyMs,
      requestBody: reqJson,
      responseBody: session,
    });
    sendJson(res, 201, session);
    return true;
  }

  const sessionStreamMatch = pathname.match(/^\/v1\/bookings\/sessions\/([^/]+)\/stream$/);
  if (method === 'GET' && sessionStreamMatch) {
    const sessionId = normalizeSessionId(decodeURIComponent(sessionStreamMatch[1]));
    res.writeHead(200, {
      'Content-Type': 'text/event-stream',
      'Cache-Control': 'no-cache',
      Connection: 'keep-alive',
      'Access-Control-Allow-Origin': '*',
    });
    const existing = state.bookingSessions.get(sessionId);
    if (existing && existing.status === 'claimed' && existing.booking) {
      res.write(`event: claimed\ndata: ${JSON.stringify({ sessionId, booking: existing.booking })}\n\n`);
      res.end();
      return true;
    }
    res.write(`event: waiting\ndata: ${JSON.stringify({ sessionId })}\n\n`);
    if (!sessionStreamClients.has(sessionId)) {
      sessionStreamClients.set(sessionId, new Set());
    }
    const clients = sessionStreamClients.get(sessionId);
    clients.add(res);
    req.on('close', () => {
      clients.delete(res);
      if (clients.size === 0) sessionStreamClients.delete(sessionId);
    });
    return true;
  }

  const sessionClaimMatch = pathname.match(/^\/v1\/bookings\/sessions\/([^/]+)\/claim$/);
  if (method === 'POST' && sessionClaimMatch) {
    const sessionId = normalizeSessionId(decodeURIComponent(sessionClaimMatch[1]));
    const raw = await readBody(req);
    const reqJson = parseJsonSafe(raw.toString('utf8')) || {};
    const session = state.bookingSessions.get(sessionId);
    if (!session) {
      sendJson(res, 404, { ok: false, errorMessage: `Check-in QR "${sessionId}" was not found.` });
      return true;
    }
    if (session.status === 'superseded') {
      sendJson(res, 410, {
        ok: false,
        errorMessage: 'This POS QR was refreshed. Scan the latest QR on POS.',
      });
      return true;
    }
    if (Date.now() > session.expiresAtServerMs) {
      session.status = 'expired';
      sendJson(res, 410, {
        ok: false,
        errorMessage: 'This one-time POS QR has expired. Refresh QR on POS.',
      });
      return true;
    }
    if (session.status === 'claimed') {
      sendJson(res, 409, { ok: false, errorMessage: 'This one-time POS QR was already used.' });
      return true;
    }
    const watermarkCheck = verifyBookingQrPayload(session, reqJson.qrPayload);
    if (!watermarkCheck.ok) {
      sendJson(res, 403, { ok: false, errorMessage: watermarkCheck.reason });
      return true;
    }
    const bookingCode = normalizeBookingCode(reqJson.bookingCode || reqJson.code || '');
    const booking = state.bookings.get(bookingCode);
    if (!booking) {
      sendJson(res, 404, { ok: false, errorMessage: `Booking "${bookingCode}" was not found.` });
      return true;
    }
    const updatedSession = {
      ...session,
      status: 'claimed',
      bookingCode: booking.bookingCode,
      booking,
      claimedAt: new Date().toISOString(),
    };
    state.bookingSessions.set(sessionId, updatedSession);
    const clients = sessionStreamClients.get(sessionId);
    if (clients) {
      const frame = `event: claimed\ndata: ${JSON.stringify({ sessionId, booking })}\n\n`;
      for (const client of clients) {
        try {
          client.write(frame);
          client.end();
        } catch {
          // Ignore closed client
        }
      }
      sessionStreamClients.delete(sessionId);
    }
    pushLog({
      source: 'simulator',
      method,
      path: pathname,
      statusCode: 200,
      latencyMs: state.controls.bffLatencyMs,
      requestBody: reqJson,
      responseBody: { ok: true, sessionId, bookingCode: booking.bookingCode },
    });
    sendJson(res, 200, { ok: true, session: updatedSession, booking });
    return true;
  }

  const checkInMatch = pathname.match(/^\/v1\/bookings\/([^/]+)\/check-in$/);
  if (method === 'POST' && checkInMatch) {
    const code = normalizeBookingCode(decodeURIComponent(checkInMatch[1]));
    const raw = await readBody(req);
    const reqJson = parseJsonSafe(raw.toString('utf8')) || {};
    const existing = state.bookings.get(code);
    if (!existing) {
      const body = { errorMessage: `Booking "${code}" was not found.` };
      pushLog({
        source: 'pos-bff',
        method,
        path: pathname,
        statusCode: 404,
        latencyMs: state.controls.bffLatencyMs,
        requestBody: reqJson,
        responseBody: body,
      });
      sendJson(res, 404, body);
      return true;
    }
    if (existing.status === 'checked_in') {
      const body = { errorMessage: 'This booking has already been checked in.' };
      pushLog({
        source: 'pos-bff',
        method,
        path: pathname,
        statusCode: 409,
        latencyMs: state.controls.bffLatencyMs,
        requestBody: reqJson,
        responseBody: body,
      });
      sendJson(res, 409, body);
      return true;
    }
    const updated = {
      ...existing,
      status: 'checked_in',
      paidAmountMinor: existing.totalAmountMinor,
      remainingBalanceMinor: 0,
      checkedInOrderId: reqJson.orderId || null,
      checkedInAt: new Date().toISOString(),
    };
    state.bookings.set(code, updated);
    resellerDesk.recordCheckIn({ bookingCode: code, orderId: updated.checkedInOrderId });
    broadcast('bookings', Array.from(state.bookings.values()));
    pushLog({
      source: 'pos-bff',
      method,
      path: pathname,
      statusCode: 200,
      latencyMs: state.controls.bffLatencyMs,
      requestBody: reqJson,
      responseBody: updated,
    });
    sendJson(res, 200, updated);
    return true;
  }

  const lookupMatch = pathname.match(/^\/v1\/bookings\/([^/]+)$/);
  if (method === 'GET' && lookupMatch) {
    const code = normalizeBookingCode(decodeURIComponent(lookupMatch[1]));
    const booking = state.bookings.get(code);
    if (!booking) {
      const body = { errorMessage: `Booking "${code}" was not found.` };
      pushLog({
        source: 'pos-bff',
        method,
        path: pathname,
        statusCode: 404,
        latencyMs: state.controls.bffLatencyMs,
        responseBody: body,
      });
      sendJson(res, 404, body);
      return true;
    }
    pushLog({
      source: 'pos-bff',
      method,
      path: pathname,
      statusCode: 200,
      latencyMs: state.controls.bffLatencyMs,
      responseBody: booking,
    });
    sendJson(res, 200, booking);
    return true;
  }

  return false;
}

async function handleResellersApi(req, res, url) {
  const method = req.method || 'GET';
  const pathname = url.pathname;
  const reqJson = parseJsonSafe((await readBody(req)).toString('utf8')) || {};
  const accessToken = String(req.headers.authorization || '').replace(/^Bearer /, '');
  const salesMatch = pathname.match(/^\/v1\/resellers\/([^/]+)\/sales$/);

  if (state.controls.bffLatencyMs > 0) {
    await sleep(state.controls.bffLatencyMs);
  }
  let result = {
    statusCode: 404,
    body: { errorCode: 'NOT_FOUND', errorMessage: 'Unknown reseller endpoint.' },
  };
  if (!state.controls.bffOnline) {
    result = {
      statusCode: 503,
      body: { errorCode: 'SIM_BFF_OFFLINE', errorMessage: 'Cloud BFF simulator switch is OFF' },
    };
  } else if (method === 'POST' && pathname === '/v1/resellers/sessions') {
    result = resellerDesk.signIn(reqJson);
  } else if (method === 'POST' && pathname === '/v1/resellers/bookings') {
    result = resellerDesk.createBooking(reqJson, accessToken);
    if (result.isChanged) broadcast('bookings', Array.from(state.bookings.values()));
  } else if (method === 'GET' && salesMatch) {
    result = resellerDesk.listSales({
      resellerId: decodeURIComponent(salesMatch[1]),
      accessToken,
    });
  }
  const isSignIn = pathname === '/v1/resellers/sessions';
  pushLog({
    source: 'pos-bff',
    method,
    path: pathname,
    statusCode: result.statusCode,
    latencyMs: state.controls.bffLatencyMs,
    requestBody: isSignIn ? { resellerCode: reqJson.resellerCode } : reqJson,
    responseBody: isSignIn ? { resellerId: result.body.resellerId } : result.body,
  });
  sendJson(res, result.statusCode, result.body);
}

async function handleCouponSessionsApi(req, res, url) {
  const pathname = url.pathname;
  const method = req.method || 'GET';

  if (state.controls.bffLatencyMs > 0) {
    await new Promise((r) => setTimeout(r, state.controls.bffLatencyMs));
  }
  if (!state.controls.bffOnline) {
    sendJson(res, 503, {
      errorCode: 'SIM_BFF_OFFLINE',
      errorMessage: 'Cloud BFF simulator switch is OFF',
    });
    return true;
  }

  if (method === 'POST' && pathname === '/v1/coupons/sessions') {
    const raw = await readBody(req);
    const reqJson = parseJsonSafe(raw.toString('utf8')) || {};
    const terminalId = String(reqJson.terminalId || 'POS-TERM-01').trim() || 'POS-TERM-01';
    for (const [existingId, existingSession] of state.couponSessions.entries()) {
      if (existingSession.terminalId === terminalId && existingSession.status === 'waiting') {
        state.couponSessions.set(existingId, { ...existingSession, status: 'superseded' });
        const staleClients = couponSessionStreamClients.get(existingId);
        if (staleClients) {
          for (const clientRes of staleClients) {
            try {
              clientRes.write(`event: superseded\ndata: ${JSON.stringify({ sessionId: existingId })}\n\n`);
              clientRes.end();
            } catch {
              // ignore
            }
          }
          couponSessionStreamClients.delete(existingId);
        }
      }
    }
    const idSalt = crypto.randomBytes(3).toString('hex').toUpperCase();
    const sessionId = `CPN-${String(nextCouponSessionSeq++).padStart(4, '0')}-${idSalt}`;
    const issuedAtServerMs = Date.now();
    const expiresAtServerMs = issuedAtServerMs + BOOKING_QR_TTL_MS;
    const nonce = crypto.randomBytes(6).toString('hex').toUpperCase();
    const watermark = signBookingSessionWatermark({
      sessionId,
      terminalId,
      issuedAtServerMs,
      nonce,
    });
    const qrPayload = `COUPON:${sessionId}:${terminalId}:${issuedAtServerMs}:${nonce}:${watermark}`;
    const session = {
      sessionId,
      terminalId,
      qrPayload,
      nonce,
      watermark,
      status: 'waiting',
      couponCode: null,
      createdAt: new Date(issuedAtServerMs).toISOString(),
      issuedAtServerMs,
      expiresAtServerMs,
    };
    state.couponSessions.set(sessionId, session);
    if (state.couponSessions.size > 40) {
      const oldest = state.couponSessions.keys().next().value;
      if (oldest) state.couponSessions.delete(oldest);
    }
    pushLog({
      source: 'pos-bff',
      method,
      path: pathname,
      statusCode: 201,
      latencyMs: state.controls.bffLatencyMs,
      requestBody: reqJson,
      responseBody: session,
    });
    sendJson(res, 201, session);
    return true;
  }

  const sessionStreamMatch = pathname.match(/^\/v1\/coupons\/sessions\/([^/]+)\/stream$/);
  if (method === 'GET' && sessionStreamMatch) {
    const sessionId = normalizeCouponSessionId(decodeURIComponent(sessionStreamMatch[1]));
    res.writeHead(200, {
      'Content-Type': 'text/event-stream',
      'Cache-Control': 'no-cache',
      Connection: 'keep-alive',
      'Access-Control-Allow-Origin': '*',
    });
    const existing = state.couponSessions.get(sessionId);
    if (existing && existing.status === 'claimed' && existing.couponCode) {
      res.write(
        `event: claimed\ndata: ${JSON.stringify({ sessionId, couponCode: existing.couponCode })}\n\n`,
      );
      res.end();
      return true;
    }
    res.write(`event: waiting\ndata: ${JSON.stringify({ sessionId })}\n\n`);
    if (!couponSessionStreamClients.has(sessionId)) {
      couponSessionStreamClients.set(sessionId, new Set());
    }
    const clients = couponSessionStreamClients.get(sessionId);
    clients.add(res);
    req.on('close', () => {
      clients.delete(res);
      if (clients.size === 0) couponSessionStreamClients.delete(sessionId);
    });
    return true;
  }

  const sessionClaimMatch = pathname.match(/^\/v1\/coupons\/sessions\/([^/]+)\/claim$/);
  if (method === 'POST' && sessionClaimMatch) {
    const sessionId = normalizeCouponSessionId(decodeURIComponent(sessionClaimMatch[1]));
    const raw = await readBody(req);
    const reqJson = parseJsonSafe(raw.toString('utf8')) || {};
    const session = state.couponSessions.get(sessionId);
    if (!session) {
      sendJson(res, 404, { ok: false, errorMessage: `Coupon QR "${sessionId}" was not found.` });
      return true;
    }
    if (session.status === 'superseded') {
      sendJson(res, 410, {
        ok: false,
        errorMessage: 'This POS QR was refreshed. Scan the latest QR on POS.',
      });
      return true;
    }
    if (Date.now() > session.expiresAtServerMs) {
      session.status = 'expired';
      sendJson(res, 410, {
        ok: false,
        errorMessage: 'This one-time POS QR has expired. Refresh QR on POS.',
      });
      return true;
    }
    if (session.status === 'claimed') {
      sendJson(res, 409, { ok: false, errorMessage: 'This one-time POS QR was already used.' });
      return true;
    }
    const watermarkCheck = verifyCouponQrPayload(session, reqJson.qrPayload);
    if (!watermarkCheck.ok) {
      sendJson(res, 403, { ok: false, errorMessage: watermarkCheck.reason });
      return true;
    }
    const couponCode = normalizeCouponCode(reqJson.couponCode || reqJson.code || '');
    if (!couponCode) {
      sendJson(res, 400, { ok: false, errorMessage: 'Select a coupon to send to POS.' });
      return true;
    }
    const coupon = state.coupons.get(couponCode) || {
      code: couponCode,
      label: couponCode,
    };
    const updatedSession = {
      ...session,
      status: 'claimed',
      couponCode: coupon.code,
      coupon,
      claimedAt: new Date().toISOString(),
    };
    state.couponSessions.set(sessionId, updatedSession);
    const clients = couponSessionStreamClients.get(sessionId);
    if (clients) {
      const frame = `event: claimed\ndata: ${JSON.stringify({ sessionId, couponCode: coupon.code, coupon })}\n\n`;
      for (const client of clients) {
        try {
          client.write(frame);
          client.end();
        } catch {
          // Ignore closed client
        }
      }
      couponSessionStreamClients.delete(sessionId);
    }
    pushLog({
      source: 'simulator',
      method,
      path: pathname,
      statusCode: 200,
      latencyMs: state.controls.bffLatencyMs,
      requestBody: reqJson,
      responseBody: { ok: true, sessionId, couponCode: coupon.code },
    });
    sendJson(res, 200, { ok: true, session: updatedSession, coupon });
    return true;
  }

  return false;
}

function handleClearingSummary(res, pathname) {
  const match = pathname.match(/^\/v1\/clearing\/batches\/([^/]+)\/summary$/);
  if (!match) return false;
  const qrisWalletTotalMinor = Array.from(state.intents.values())
    .filter((intent) =>
        intent.state === 'PAID' && intent.tenderType !== 'edcCard' && !intent.resellerId,
    )
    .reduce((sum, intent) => sum + Number(intent.amountMinor || 0), 0);
  sendJson(res, 200, {
    batchId: decodeURIComponent(match[1]),
    cardTotalMinor: state.edc.totalMinor,
    qrisWalletTotalMinor,
  });
  return true;
}

const server = http.createServer(async (req, res) => {
  const url = new URL(req.url || '/', `http://${req.headers.host || 'localhost'}`);

  if (req.method === 'OPTIONS') {
    res.writeHead(204, {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Headers': '*',
      'Access-Control-Allow-Methods': 'GET,POST,PUT,PATCH,DELETE,OPTIONS',
    });
    res.end();
    return;
  }

  try {
    if (/^\/(__sim|__hal|v1)\//.test(url.pathname)) {
      await ensureStore(req.headers['x-tenant-id']);
    }
    if (url.pathname.startsWith('/__sim/')) {
      await handleSimApi(req, res, url);
      return;
    }
    if (url.pathname.startsWith('/__hal/')) {
      await handleHalApi(req, res, url);
      return;
    }
    if (url.pathname.startsWith('/v1/bookings')) {
      const handled = await handleBookingsApi(req, res, url);
      if (handled) return;
    }
    if (url.pathname.startsWith('/v1/resellers/')) {
      await handleResellersApi(req, res, url);
      return;
    }
    if (url.pathname.startsWith('/v1/coupons/sessions')) {
      const handled = await handleCouponSessionsApi(req, res, url);
      if (handled) return;
    }
    if (url.pathname.startsWith('/v1/')) {
      await handleProxy(req, res, url);
      return;
    }
    serveStaticFile(url.pathname, res);
  } catch (err) {
    sendJson(res, 500, { error: err.message });
  }
});

server.listen(config.port, config.host, () => {
  console.log(`POS Simulator Lab running at http://localhost:${config.port}`);
  console.log(`  Proxying /v1/*     -> ${config.mockoonUrl}`);
  console.log(`  Virtual EDC HAL    -> /__hal/edc/*`);
  console.log(`  Virtual Printer    -> /__hal/printer/*`);
});
