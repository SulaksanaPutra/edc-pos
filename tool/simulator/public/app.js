const TAB_FRAMES = {
  'tab-edc': 'frame-edc',
  'tab-qris': 'frame-qris',
  'tab-printer': 'frame-printer',
};

const state = {
  activeTab: 'tab-edc',
  drawerTab: 'device', // 'device' | 'network'
  qrisSubTab: 'wallet', // 'wallet' | 'va'
  intents: new Map(),
  lastReceiptCount: 0,
  network: {
    condition: 'online', // 'online' | 'offline' | 'error500' | 'timeout'
    latencyMs: 0,
  },
  edc: {
    online: true,
    type: 'visa-credit',
    balance: 500000,
    scenario: 'normal',
  },
  qris: {
    walletApp: 'GoPay',
    balance: 500000,
    pin: '123456',
    scenario: 'normal',
  },
  va: {
    bankApp: 'BCA Mobile',
    bankShort: 'BCA',
    balance: 500000,
    pin: '123456',
    scenario: 'normal',
  },
  printer: {
    hwState: 'connected',
    paperRoll: 100,
    soundEnabled: true,
  },
};

function formatRupiah(num) {
  const clean = Math.max(0, Math.floor(Number(num) || 0));
  return 'Rp ' + clean.toString().replace(/\B(?=(\d{3})+(?!\d))/g, '.');
}

function parseRupiah(str) {
  const digits = String(str || '').replace(/[^\d]/g, '');
  return parseInt(digits, 10) || 0;
}

async function patchControls(patch) {
  await fetch('/__sim/controls', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(patch),
  });
}

function postToFrame(frameId, payload) {
  const frame = document.getElementById(frameId);
  if (frame?.contentWindow) {
    frame.contentWindow.postMessage(payload, '*');
  }
}

function selectTab(tabId) {
  state.activeTab = tabId;
  for (const [id, frameId] of Object.entries(TAB_FRAMES)) {
    const tab = document.getElementById(id);
    const frame = document.getElementById(frameId);
    const active = id === tabId;
    tab.setAttribute('aria-selected', active ? 'true' : 'false');
    tab.className = active
      ? 'device-tab inline-flex items-center gap-1.5 rounded-[9px] px-3 py-1.5 text-[12.5px] font-semibold transition-all cursor-pointer whitespace-nowrap bg-[#FFFFFF] text-[#1D1D1F] shadow-[0_1px_3px_rgba(0,0,0,0.08)]'
      : 'device-tab inline-flex items-center gap-1.5 rounded-[9px] px-3 py-1.5 text-[12.5px] font-semibold transition-all cursor-pointer whitespace-nowrap text-[#6E6E73] hover:text-[#1D1D1F]';
    frame.hidden = !active;
  }
  syncDrawerSections();
}

function syncDrawerSections() {
  const deviceLabel = document.getElementById('dtab-device-label');
  const titleEl = document.getElementById('drawer-title');
  const applyBtn = document.getElementById('btn-apply-drawer');
  const secAction = document.getElementById('btn-drawer-secondary-action');

  if (state.activeTab === 'tab-edc') {
    deviceLabel.textContent = 'Mock Card';
    titleEl.textContent = state.drawerTab === 'device' ? 'Configure Mock Card' : 'Network Scenario';
    applyBtn.textContent = state.drawerTab === 'device' ? 'Apply Card' : 'Apply Network';
    secAction.classList.add('hidden');
  } else if (state.activeTab === 'tab-qris') {
    deviceLabel.textContent = state.qrisSubTab === 'va' ? 'Mock Bank' : 'Mock Wallet';
    titleEl.textContent = state.drawerTab === 'device'
      ? (state.qrisSubTab === 'va' ? 'Configure Mock Bank' : 'Configure Mock Wallet')
      : 'Network Scenario';
    applyBtn.textContent = state.drawerTab === 'device'
      ? (state.qrisSubTab === 'va' ? 'Apply Account' : 'Apply Wallet')
      : 'Apply Network';
    secAction.classList.add('hidden');
  } else {
    deviceLabel.textContent = 'Printer';
    titleEl.textContent = state.drawerTab === 'device' ? 'Printer Settings' : 'Network Scenario';
    applyBtn.textContent = state.drawerTab === 'device' ? 'Apply' : 'Apply Network';
    secAction.classList.toggle('hidden', state.drawerTab !== 'device');
  }

  const dDevice = document.getElementById('dtab-device');
  const dNetwork = document.getElementById('dtab-network');
  const setTabStyle = (btn, active) => {
    btn.setAttribute('aria-selected', active ? 'true' : 'false');
    btn.className = active
      ? 'drawer-tab rounded-[9px] py-1.5 text-[12.5px] font-semibold bg-[#FFFFFF] text-[#1D1D1F] shadow-[0_1px_3px_rgba(0,0,0,0.08)] transition-all cursor-pointer'
      : 'drawer-tab rounded-[9px] py-1.5 text-[12.5px] font-semibold text-[#6E6E73] hover:text-[#1D1D1F] transition-all cursor-pointer';
  };
  setTabStyle(dDevice, state.drawerTab === 'device');
  setTabStyle(dNetwork, state.drawerTab === 'network');

  const toggleFlex = (id, show) => {
    const node = document.getElementById(id);
    node.classList.toggle('hidden', !show);
    node.classList.toggle('flex', show);
  };
  toggleFlex('sec-edc', state.drawerTab === 'device' && state.activeTab === 'tab-edc');
  toggleFlex('sec-qris', state.drawerTab === 'device' && state.activeTab === 'tab-qris');
  toggleFlex('sec-printer', state.drawerTab === 'device' && state.activeTab === 'tab-printer');
  toggleFlex('sec-network', state.drawerTab === 'network');
}

function syncEdcForm() {
  document.querySelectorAll('.edc-conn-btn').forEach((b) => {
    const isOnlineBtn = b.dataset.edcConn === 'online';
    b.classList.toggle('is-active', isOnlineBtn === state.edc.online);
  });
  document.querySelectorAll('.card-type-btn').forEach((b) => {
    b.classList.toggle('is-active', b.dataset.cardType === state.edc.type);
  });
  document.getElementById('edc-balance-input').value = formatRupiah(state.edc.balance);
  document.querySelectorAll('.edc-preset-chip').forEach((c) => {
    c.classList.toggle('is-active', Number(c.dataset.edcPreset) === state.edc.balance);
  });
  document.querySelectorAll('.edc-scenario-opt').forEach((label) => {
    const r = label.querySelector('input');
    r.checked = r.value === state.edc.scenario;
    label.classList.toggle('is-active', r.checked);
  });
}

function syncQrisForm() {
  const wBtn = document.getElementById('qris-sub-wallet');
  const vBtn = document.getElementById('qris-sub-va');
  const isVa = state.qrisSubTab === 'va';
  wBtn.className = !isVa
    ? 'rounded-[8px] py-1.5 text-[12px] font-semibold bg-[#FFFFFF] text-[#1D1D1F] shadow-sm cursor-pointer'
    : 'rounded-[8px] py-1.5 text-[12px] font-semibold text-[#6E6E73] cursor-pointer';
  vBtn.className = isVa
    ? 'rounded-[8px] py-1.5 text-[12px] font-semibold bg-[#FFFFFF] text-[#1D1D1F] shadow-sm cursor-pointer'
    : 'rounded-[8px] py-1.5 text-[12px] font-semibold text-[#6E6E73] cursor-pointer';

  document.getElementById('qris-wallet-fields').classList.toggle('hidden', isVa);
  document.getElementById('qris-wallet-fields').classList.toggle('flex', !isVa);
  document.getElementById('qris-va-fields').classList.toggle('hidden', !isVa);
  document.getElementById('qris-va-fields').classList.toggle('flex', isVa);

  document.querySelectorAll('.qris-app-btn').forEach((b) => {
    b.classList.toggle('is-active', b.dataset.walletApp === state.qris.walletApp);
  });
  document.getElementById('qris-balance-input').value = formatRupiah(state.qris.balance);
  document.querySelectorAll('.qris-preset-chip').forEach((c) => {
    c.classList.toggle('is-active', Number(c.dataset.qrisPreset) === state.qris.balance);
  });
  document.getElementById('qris-pin-input').value = state.qris.pin;
  document.querySelectorAll('.qris-scenario-opt').forEach((label) => {
    const r = label.querySelector('input');
    r.checked = r.value === state.qris.scenario;
    label.classList.toggle('is-active', r.checked);
  });

  document.getElementById('va-balance-input').value = formatRupiah(state.va.balance);
  document.querySelectorAll('.va-preset-chip').forEach((c) => {
    c.classList.toggle('is-active', Number(c.dataset.vaPreset) === state.va.balance);
  });
  document.getElementById('va-pin-input').value = state.va.pin;
  document.querySelectorAll('.va-scenario-opt').forEach((label) => {
    const r = label.querySelector('input');
    r.checked = r.value === state.va.scenario;
    label.classList.toggle('is-active', r.checked);
  });
  syncDrawerSections();
}

function syncPrinterForm() {
  document.querySelectorAll('.hw-state-btn').forEach((b) => {
    b.classList.toggle('is-active', b.dataset.hwState === state.printer.hwState);
  });
  const pct = Math.max(0, Math.min(100, Math.round(state.printer.paperRoll)));
  const receiptsLeft = Math.floor(pct / 5);
  document.getElementById('paper-roll-slider').value = pct;
  document.getElementById('paper-roll-label').textContent = pct > 0 && receiptsLeft === 0
    ? `${pct}% (<1 receipt)`
    : `${pct}% (~${receiptsLeft} receipts)`;
  const bar = document.getElementById('paper-roll-bar');
  bar.style.width = `${pct}%`;
  bar.className = `h-full rounded-full transition-all duration-150 ${pct === 0 ? 'bg-[#FF3B30]' : pct <= 20 ? 'bg-[#FF9F0A]' : 'bg-[#34C759]'}`;
  document.querySelectorAll('.roll-preset-chip').forEach((c) => {
    c.classList.toggle('is-active', Number(c.dataset.rollPreset) === pct);
  });
  document.querySelectorAll('.sound-opt-btn').forEach((b) => {
    const isOn = b.dataset.soundOpt === 'on';
    b.classList.toggle('is-active', isOn === state.printer.soundEnabled);
  });
}

function syncNetworkForm() {
  document.querySelectorAll('.net-cond-btn').forEach((b) => {
    b.classList.toggle('is-active', b.dataset.netCond === state.network.condition);
  });
  document.querySelectorAll('.latency-chip').forEach((c) => {
    c.classList.toggle('is-active', Number(c.dataset.latency) === Number(state.network.latencyMs));
  });
}

function syncServerControlsIntoState(controls) {
  if (!controls) return;
  if (!controls.bffOnline) state.network.condition = 'offline';
  else if (controls.bffForceError === '500' || controls.bffForceError === '503') state.network.condition = 'error500';
  else if (controls.bffForceError === 'timeout') state.network.condition = 'timeout';
  else state.network.condition = 'online';

  state.network.latencyMs = Number(controls.bffLatencyMs || 0);
  if (typeof controls.edcOnline === 'boolean') {
    state.edc.online = controls.edcOnline;
  }
  syncNetworkForm();
  syncEdcForm();
}

function openDrawer({ drawerTab = 'device', qrisSubTab = null } = {}) {
  state.drawerTab = drawerTab;
  if (qrisSubTab) state.qrisSubTab = qrisSubTab;
  syncEdcForm();
  syncQrisForm();
  syncPrinterForm();
  syncNetworkForm();
  syncDrawerSections();
  document.getElementById('settings-backdrop').classList.remove('hidden');
}

function closeDrawer() {
  document.getElementById('settings-backdrop').classList.add('hidden');
}

function updateIntentBadge() {
  const pendingCount = Array.from(state.intents.values()).filter(
    (i) => i.state === 'PENDING' || i.state === 'HELD',
  ).length;
  const badge = document.getElementById('badge-qris');
  badge.textContent = String(pendingCount);
  badge.classList.toggle('hidden', pendingCount === 0);
}

function connectEvents() {
  const es = new EventSource('/__sim/events');
  es.addEventListener('snapshot', (e) => {
    const snap = JSON.parse(e.data);
    syncServerControlsIntoState(snap.controls);
    if (snap.edc) {
      document.getElementById('badge-edc').classList.toggle('hidden', snap.edc.phase !== 'WAITING_FOR_CARD');
    }
    state.lastReceiptCount = (snap.printer?.receipts || []).length;
    const pBadge = document.getElementById('badge-printer');
    pBadge.textContent = String(state.lastReceiptCount);
    pBadge.classList.toggle('hidden', state.lastReceiptCount === 0);
    state.intents.clear();
    for (const it of (snap.intents || []).slice().reverse()) {
      state.intents.set(it.gatewayIntentId, it);
    }
    updateIntentBadge();
  });

  es.addEventListener('controls', (e) => syncServerControlsIntoState(JSON.parse(e.data)));

  es.addEventListener('edc', (e) => {
    const edc = JSON.parse(e.data);
    document.getElementById('badge-edc').classList.toggle('hidden', edc.phase !== 'WAITING_FOR_CARD');
    if (edc.phase === 'WAITING_FOR_CARD') selectTab('tab-edc');
  });

  es.addEventListener('intent', (e) => {
    const it = JSON.parse(e.data);
    const isNew = !state.intents.has(it.gatewayIntentId);
    state.intents.set(it.gatewayIntentId, it);
    updateIntentBadge();
    if (isNew && (it.state === 'PENDING' || it.state === 'HELD')) selectTab('tab-qris');
  });

  es.addEventListener('printer', (e) => {
    const printer = JSON.parse(e.data);
    const count = (printer.receipts || []).length;
    const pBadge = document.getElementById('badge-printer');
    pBadge.textContent = String(count);
    pBadge.classList.toggle('hidden', count === 0);
    if (count > state.lastReceiptCount) selectTab('tab-printer');
    state.lastReceiptCount = count;
  });
}

function wireUi() {
  for (const tabId of Object.keys(TAB_FRAMES)) {
    document.getElementById(tabId).addEventListener('click', () => selectTab(tabId));
  }

  document.getElementById('btn-open-drawer').addEventListener('click', () => openDrawer({ drawerTab: 'device' }));
  document.getElementById('btn-close-drawer').addEventListener('click', closeDrawer);
  document.getElementById('btn-cancel-drawer').addEventListener('click', closeDrawer);
  document.getElementById('settings-backdrop').addEventListener('click', (e) => {
    if (e.target.id === 'settings-backdrop') closeDrawer();
  });
  document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape') closeDrawer();
  });

  document.getElementById('dtab-device').addEventListener('click', () => {
    state.drawerTab = 'device';
    syncDrawerSections();
  });
  document.getElementById('dtab-network').addEventListener('click', () => {
    state.drawerTab = 'network';
    syncNetworkForm();
    syncDrawerSections();
  });

  // EDC form listeners
  document.querySelectorAll('.edc-conn-btn').forEach((b) => {
    b.addEventListener('click', () => { state.edc.online = b.dataset.edcConn === 'online'; syncEdcForm(); });
  });
  document.querySelectorAll('.card-type-btn').forEach((b) => {
    b.addEventListener('click', () => { state.edc.type = b.dataset.cardType; syncEdcForm(); });
  });
  document.querySelectorAll('.edc-preset-chip').forEach((c) => {
    c.addEventListener('click', () => { state.edc.balance = Number(c.dataset.edcPreset); syncEdcForm(); });
  });
  document.getElementById('edc-balance-input').addEventListener('input', (e) => {
    state.edc.balance = parseRupiah(e.target.value);
  });
  document.querySelectorAll('.edc-scenario-opt input').forEach((r) => {
    r.addEventListener('change', () => { state.edc.scenario = r.value; syncEdcForm(); });
  });

  // QRIS / VA form listeners
  document.getElementById('qris-sub-wallet').addEventListener('click', () => { state.qrisSubTab = 'wallet'; syncQrisForm(); });
  document.getElementById('qris-sub-va').addEventListener('click', () => { state.qrisSubTab = 'va'; syncQrisForm(); });

  document.querySelectorAll('.qris-app-btn').forEach((b) => {
    b.addEventListener('click', () => { state.qris.walletApp = b.dataset.walletApp; syncQrisForm(); });
  });
  document.querySelectorAll('.qris-preset-chip').forEach((c) => {
    c.addEventListener('click', () => { state.qris.balance = Number(c.dataset.qrisPreset); syncQrisForm(); });
  });
  document.getElementById('qris-balance-input').addEventListener('input', (e) => { state.qris.balance = parseRupiah(e.target.value); });
  document.getElementById('qris-pin-input').addEventListener('input', (e) => {
    e.target.value = e.target.value.replace(/\D/g, '').slice(0, 6);
    state.qris.pin = e.target.value;
  });
  document.querySelectorAll('.qris-scenario-opt input').forEach((r) => {
    r.addEventListener('change', () => { state.qris.scenario = r.value; syncQrisForm(); });
  });

  document.querySelectorAll('.va-preset-chip').forEach((c) => {
    c.addEventListener('click', () => { state.va.balance = Number(c.dataset.vaPreset); syncQrisForm(); });
  });
  document.getElementById('va-balance-input').addEventListener('input', (e) => { state.va.balance = parseRupiah(e.target.value); });
  document.getElementById('va-pin-input').addEventListener('input', (e) => {
    e.target.value = e.target.value.replace(/\D/g, '').slice(0, 6);
    state.va.pin = e.target.value;
  });
  document.querySelectorAll('.va-scenario-opt input').forEach((r) => {
    r.addEventListener('change', () => { state.va.scenario = r.value; syncQrisForm(); });
  });

  // Printer form listeners
  document.querySelectorAll('.hw-state-btn').forEach((b) => {
    b.addEventListener('click', () => {
      state.printer.hwState = b.dataset.hwState;
      if (state.printer.hwState === 'paperOut') state.printer.paperRoll = 0;
      else if (state.printer.hwState === 'connected' && state.printer.paperRoll === 0) state.printer.paperRoll = 100;
      syncPrinterForm();
    });
  });
  document.getElementById('paper-roll-slider').addEventListener('input', (e) => {
    state.printer.paperRoll = Number(e.target.value);
    if (state.printer.paperRoll === 0) state.printer.hwState = 'paperOut';
    else if (state.printer.hwState === 'paperOut') state.printer.hwState = 'connected';
    syncPrinterForm();
  });
  document.querySelectorAll('.roll-preset-chip').forEach((c) => {
    c.addEventListener('click', () => {
      state.printer.paperRoll = Number(c.dataset.rollPreset);
      if (state.printer.paperRoll === 0) state.printer.hwState = 'paperOut';
      else if (state.printer.hwState === 'paperOut') state.printer.hwState = 'connected';
      syncPrinterForm();
    });
  });
  document.querySelectorAll('.sound-opt-btn').forEach((b) => {
    b.addEventListener('click', () => {
      state.printer.soundEnabled = b.dataset.soundOpt === 'on';
      syncPrinterForm();
    });
  });

  // Network scenario listeners
  document.querySelectorAll('.net-cond-btn').forEach((b) => {
    b.addEventListener('click', () => { state.network.condition = b.dataset.netCond; syncNetworkForm(); });
  });
  document.querySelectorAll('.latency-chip').forEach((c) => {
    c.addEventListener('click', () => { state.network.latencyMs = Number(c.dataset.latency); syncNetworkForm(); });
  });

  document.getElementById('btn-drawer-secondary-action').addEventListener('click', () => {
    postToFrame('frame-printer', { type: 'apply-printer-config', config: state.printer, testPrint: true });
    closeDrawer();
  });

  // Apply button
  document.getElementById('btn-apply-drawer').addEventListener('click', async () => {
    if (state.drawerTab === 'network') {
      const cond = state.network.condition;
      await patchControls({
        bffOnline: cond !== 'offline',
        bffForceError: cond === 'error500' ? '500' : cond === 'timeout' ? 'timeout' : '',
        bffLatencyMs: state.network.latencyMs,
      });
    } else if (state.activeTab === 'tab-edc') {
      state.edc.balance = parseRupiah(document.getElementById('edc-balance-input').value);
      await patchControls({ edcOnline: state.edc.online });
      postToFrame('frame-edc', { type: 'apply-edc-config', config: state.edc });
    } else if (state.activeTab === 'tab-qris') {
      if (state.qrisSubTab === 'wallet') {
        state.qris.balance = parseRupiah(document.getElementById('qris-balance-input').value);
        postToFrame('frame-qris', { type: 'apply-qris-config', config: state.qris });
      } else {
        state.va.balance = parseRupiah(document.getElementById('va-balance-input').value);
        postToFrame('frame-qris', { type: 'apply-va-config', config: state.va });
      }
    } else if (state.activeTab === 'tab-printer') {
      postToFrame('frame-printer', { type: 'apply-printer-config', config: state.printer, testPrint: false });
    }
    closeDrawer();
  });

  window.addEventListener('message', (e) => {
    const msg = e.data;
    if (!msg || typeof msg !== 'object') return;
    if (msg.type === 'open-settings') {
      if (msg.state) {
        if (msg.section === 'edc') state.edc = { ...state.edc, ...msg.state };
        if (msg.section === 'qris') {
          if (msg.state.qris) state.qris = { ...state.qris, ...msg.state.qris };
          if (msg.state.va) state.va = { ...state.va, ...msg.state.va };
        }
        if (msg.section === 'printer') state.printer = { ...state.printer, ...msg.state };
      }
      openDrawer({
        drawerTab: 'device',
        qrisSubTab: msg.subTab || null,
      });
    }
  });
}

wireUi();
connectEvents();
