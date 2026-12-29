import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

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

const state = {
  controls: {
    bffOnline: true,
    bffLatencyMs: 0,
    bffForceError: '',
    edcOnline: true,
    edcAutoMode: 'manual',
    edcCardProfile: 'visa',
    cardBalanceMinor: 500000,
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
  logs: [],
};

const uiClients = new Set();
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

function applyEdcAction(action, overrides = {}) {
  const sale = state.edc.activeSale;
  const profile = CARD_PROFILES[state.controls.edcCardProfile] || CARD_PROFILES.visa;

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
        message: `DECLINED: Insufficient balance (available Rp ${state.controls.cardBalanceMinor.toLocaleString('id-ID')})`,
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

function capturePaymentIntent(method, pathname, reqJson, resJson) {
  if (!resJson || typeof resJson !== 'object') return;

  if (method === 'POST' && (pathname === '/v1/payments/authorize' || pathname === '/v1/payments/holds')) {
    if (resJson.gatewayIntentId) {
      upsertIntent({
        gatewayIntentId: resJson.gatewayIntentId,
        tenderType: reqJson?.tenderType || 'qris',
        amountMinor: Number(reqJson?.amountMinor || 0),
        orderId: reqJson?.orderId || null,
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

  try {
    const upstream = await forwardToMockoon({
      method,
      pathWithQuery,
      headers: req.headers,
      bodyBuffer: reqBuffer,
    });
    const resText = upstream.bodyBuffer.toString('utf8');
    const resJson = parseJsonSafe(resText);

    capturePaymentIntent(method, url.pathname, reqJson, resJson);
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
    res.end(upstream.bodyBuffer);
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
    if (url.pathname.startsWith('/__sim/')) {
      await handleSimApi(req, res, url);
      return;
    }
    if (url.pathname.startsWith('/__hal/')) {
      await handleHalApi(req, res, url);
      return;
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
