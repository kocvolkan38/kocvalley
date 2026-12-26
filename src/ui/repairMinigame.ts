import { audio } from '../engine/audio';

export type MinigameKind = 'torque' | 'fluid' | 'wiring' | 'salvage';

export interface MinigameResult {
  quality: 'perfect' | 'good' | 'ok';
  bonusMult: number; // 1.25 for perfect, 1.1 for good, 1.0 for ok
  perfectHits: number;
}

export function pickMinigameKind(serviceId: string): MinigameKind {
  if (serviceId === 'oil_change' || serviceId === 'antifreeze') return 'fluid';
  if (serviceId === 'battery_spark' || serviceId === 'tune_chip' || serviceId === 'filter_change') return 'wiring';
  if (serviceId === 'salvage' || serviceId === 'heritage') return 'salvage';
  return 'torque';
}

const STEP_LABELS = [
  '1/3 • Civataları Sök & Kontrol Et',
  '2/3 • Yeni Parçayı Yerleştir',
  '3/3 • Tork Anahtarıyla Sık & Test Et',
];

/**
 * 4 Diverse Tactile Mini-Games (Torque Timing, Fluid Fill Gauge, Wire Color Match, Rapid Bolt Salvage)
 * Works seamlessly with Mouse, Keyboard, and Android Landscape Touch!
 */
export function launchRepairMinigame(opts: {
  title: string;
  subtitle: string;
  sweetSpotBonus: number;
  kind?: MinigameKind;
  onComplete: (result: MinigameResult) => void;
  onCancel: () => void;
}) {
  const kind = opts.kind ?? 'torque';
  if (kind === 'fluid') {
    launchFluidMinigame(opts);
    return;
  }
  if (kind === 'wiring') {
    launchWiringMinigame(opts);
    return;
  }
  if (kind === 'salvage') {
    launchSalvageMinigame(opts);
    return;
  }
  launchTorqueMinigame(opts);
}

// =============================================================================
// 1. TORQUE WRENCH TIMING BAR
// =============================================================================
function launchTorqueMinigame(opts: {
  title: string;
  subtitle: string;
  sweetSpotBonus: number;
  onComplete: (result: MinigameResult) => void;
  onCancel: () => void;
}) {
  const existing = document.getElementById('repair-minigame-overlay');
  if (existing) existing.remove();

  const overlay = document.createElement('div');
  overlay.id = 'repair-minigame-overlay';
  overlay.className = 'modal-backdrop';
  overlay.style.zIndex = '45';

  let step = 0;
  let pos = 0.05;
  let dir = 1;
  let perfectHits = 0;
  let goodHits = 0;
  let rafId = 0;
  let lastTs = performance.now();
  let finished = false;

  const targets = [0.52, 0.36 + Math.random() * 0.28, 0.32 + Math.random() * 0.36];
  const perfectHalf = Math.min(0.14, 0.075 + opts.sweetSpotBonus * 0.45);
  const goodHalf = Math.min(0.26, 0.17 + opts.sweetSpotBonus * 0.6);

  overlay.innerHTML = `
    <div class="kv-box" style="width:min(480px, 94vw); padding:16px; text-align:center;">
      <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:6px;">
        <b style="font-size:15px;">🔧 ${opts.title}</b>
        <button class="kv-btn danger" id="mg-cancel" style="padding:3px 8px;">✕</button>
      </div>
      <div style="font-size:12px; color:#5c4330; margin-bottom:10px;">${opts.subtitle}</div>
      <div id="mg-step" style="font-weight:bold; font-size:13px; margin-bottom:10px; color:#3b2314;">${STEP_LABELS[0]}</div>
      <div id="mg-bar" style="position:relative; height:36px; background:#2b1d14; border:4px solid #3b2314; border-radius:6px; overflow:hidden; margin:10px 0;">
        <div id="mg-good" style="position:absolute; top:0; bottom:0; background:#d9a438;"></div>
        <div id="mg-perfect" style="position:absolute; top:0; bottom:0; background:#3fbf58;"></div>
        <div id="mg-cursor" style="position:absolute; top:-2px; bottom:-2px; width:8px; margin-left:-4px; background:#fff; border:2px solid #1a120d; box-shadow:0 0 8px #fff;"></div>
      </div>
      <div id="mg-feedback" style="height:22px; font-weight:bold; font-size:14px; margin-bottom:10px;"></div>
      <button class="kv-btn primary" id="mg-strike" style="padding:12px 24px; font-size:15px; width:100%;">
        ⚡ SIK / VUR! (SPACE veya DOKUN)
      </button>
      <div style="font-size:11px; color:#6b4c35; margin-top:8px;">
        Yeşil bölgede vurursan <b>MÜKEMMEL!</b> (+%25 bahşiş & ekstra XP)
      </div>
    </div>
  `;
  document.body.appendChild(overlay);

  const stepEl = overlay.querySelector('#mg-step') as HTMLElement;
  const goodEl = overlay.querySelector('#mg-good') as HTMLElement;
  const perfEl = overlay.querySelector('#mg-perfect') as HTMLElement;
  const cursorEl = overlay.querySelector('#mg-cursor') as HTMLElement;
  const feedbackEl = overlay.querySelector('#mg-feedback') as HTMLElement;

  const updateZones = () => {
    const t = targets[Math.min(step, 2)];
    goodEl.style.left = `${Math.max(0, t - goodHalf) * 100}%`;
    goodEl.style.width = `${(Math.min(1, t + goodHalf) - Math.max(0, t - goodHalf)) * 100}%`;
    perfEl.style.left = `${Math.max(0, t - perfectHalf) * 100}%`;
    perfEl.style.width = `${(Math.min(1, t + perfectHalf) - Math.max(0, t - perfectHalf)) * 100}%`;
    stepEl.textContent = STEP_LABELS[Math.min(step, 2)];
  };
  updateZones();

  const cleanup = () => {
    finished = true;
    cancelAnimationFrame(rafId);
    window.removeEventListener('keydown', onKey, true);
    overlay.remove();
  };

  const handleStrike = () => {
    if (finished) return;
    const dist = Math.abs(pos - targets[step]);
    if (dist <= perfectHalf) {
      perfectHits += 1;
      feedbackEl.textContent = '✨ MÜKEMMEL TORK! (+Bahşiş)';
      feedbackEl.style.color = '#278f3c';
      audio.levelUp();
    } else if (dist <= goodHalf) {
      goodHits += 1;
      feedbackEl.textContent = '👍 İYİ İŞÇİLİK!';
      feedbackEl.style.color = '#b57b14';
      audio.wrench();
    } else {
      feedbackEl.textContent = '🔧 BİRAZ KAÇTI, TAMAMLANDI';
      feedbackEl.style.color = '#a83c2b';
      audio.click();
    }
    step += 1;
    if (step >= 3) {
      finished = true;
      cancelAnimationFrame(rafId);
      window.removeEventListener('keydown', onKey, true);
      const quality: MinigameResult['quality'] =
        perfectHits >= 2 ? 'perfect' : perfectHits + goodHits >= 2 ? 'good' : 'ok';
      setTimeout(() => {
        overlay.remove();
        opts.onComplete({ quality, bonusMult: quality === 'perfect' ? 1.25 : quality === 'good' ? 1.1 : 1.0, perfectHits });
      }, 320);
    } else {
      updateZones();
    }
  };

  const onKey = (e: KeyboardEvent) => {
    if (e.key === ' ' || e.key.toLowerCase() === 'e' || e.key === 'Enter') {
      e.preventDefault();
      e.stopPropagation();
      handleStrike();
    } else if (e.key === 'Escape') {
      e.preventDefault();
      cleanup();
      opts.onCancel();
    }
  };
  window.addEventListener('keydown', onKey, true);
  overlay.querySelector('#mg-strike')?.addEventListener('click', handleStrike);
  overlay.querySelector('#mg-cancel')?.addEventListener('click', () => {
    cleanup();
    opts.onCancel();
  });

  const tick = (ts: number) => {
    if (finished) return;
    const dt = Math.min(0.05, (ts - lastTs) / 1000);
    lastTs = ts;
    pos += dir * (1.05 + step * 0.22) * dt;
    if (pos >= 0.98) { pos = 0.98; dir = -1; }
    else if (pos <= 0.02) { pos = 0.02; dir = 1; }
    cursorEl.style.left = `${(pos * 100).toFixed(1)}%`;
    rafId = requestAnimationFrame(tick);
  };
  rafId = requestAnimationFrame(tick);
}

// =============================================================================
// 2. OIL & FLUID HOLD-TO-FILL GAUGE MINI-GAME
// =============================================================================
function launchFluidMinigame(opts: {
  title: string;
  subtitle: string;
  sweetSpotBonus: number;
  onComplete: (result: MinigameResult) => void;
  onCancel: () => void;
}) {
  const existing = document.getElementById('repair-minigame-overlay');
  if (existing) existing.remove();

  const overlay = document.createElement('div');
  overlay.id = 'repair-minigame-overlay';
  overlay.className = 'modal-backdrop';
  overlay.style.zIndex = '45';

  let level = 0;
  let pouring = false;
  let finished = false;
  let rafId = 0;
  let lastTs = performance.now();
  const minOk = 0.66 - opts.sweetSpotBonus * 0.25;
  const maxOk = 0.88 + opts.sweetSpotBonus * 0.2;
  const minPerf = 0.72 - opts.sweetSpotBonus * 0.15;
  const maxPerf = 0.84 + opts.sweetSpotBonus * 0.15;

  overlay.innerHTML = `
    <div class="kv-box" style="width:min(460px, 94vw); padding:16px; text-align:center;">
      <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:6px;">
        <b style="font-size:15px;">🛢️ ${opts.title}</b>
        <button class="kv-btn danger" id="mg-cancel" style="padding:3px 8px;">✕</button>
      </div>
      <div style="font-size:12px; color:#5c4330; margin-bottom:8px;">${opts.subtitle}</div>
      <div style="font-size:12px; font-weight:bold; margin-bottom:8px;">Basılı tutup sıvıyı YEŞİL dolum çizgisinde bırak! Taşırma!</div>
      <div style="position:relative; height:120px; width:96px; margin:10px auto; background:#231b16; border:4px solid #3b2314; border-radius:8px; overflow:hidden;">
        <div id="fl-fill" style="position:absolute; left:0; right:0; bottom:0; height:0%; background:linear-gradient(180deg, #f0b83c, #c97e1c);"></div>
        <div style="position:absolute; left:0; right:0; bottom:${minOk * 100}%; height:${(maxOk - minOk) * 100}%; background:rgba(240,190,60,0.28); border-top:2px dashed #ffe066; border-bottom:2px dashed #ffe066;"></div>
        <div style="position:absolute; left:0; right:0; bottom:${minPerf * 100}%; height:${(maxPerf - minPerf) * 100}%; background:rgba(63,191,88,0.42); border-top:2px solid #59ff7a; border-bottom:2px solid #59ff7a;"></div>
      </div>
      <div id="fl-pct" style="font-weight:bold; font-size:14px; margin-bottom:10px;">%0</div>
      <button class="kv-btn primary" id="fl-pour" style="padding:14px 24px; font-size:15px; width:100%;">
        💧 BASILI TUT & DOLDUR (SPACE / DOKUN)
      </button>
    </div>
  `;
  document.body.appendChild(overlay);

  const fillEl = overlay.querySelector('#fl-fill') as HTMLElement;
  const pctEl = overlay.querySelector('#fl-pct') as HTMLElement;
  const pourBtn = overlay.querySelector('#fl-pour') as HTMLButtonElement;

  const cleanup = () => {
    finished = true;
    cancelAnimationFrame(rafId);
    window.removeEventListener('keydown', onKeyDown, true);
    window.removeEventListener('keyup', onKeyUp, true);
    overlay.remove();
  };

  const finishPour = () => {
    if (finished || level < 0.08) return;
    finished = true;
    cancelAnimationFrame(rafId);
    window.removeEventListener('keydown', onKeyDown, true);
    window.removeEventListener('keyup', onKeyUp, true);
    let quality: MinigameResult['quality'] = 'ok';
    if (level >= minPerf && level <= maxPerf) {
      quality = 'perfect';
      pctEl.textContent = '✨ TAM SEVİYE! MÜKEMMEL DOLUM!';
      pctEl.style.color = '#278f3c';
      audio.levelUp();
    } else if (level >= minOk && level <= maxOk) {
      quality = 'good';
      pctEl.textContent = '👍 GÜZEL DOLUM!';
      pctEl.style.color = '#b57b14';
      audio.wrench();
    } else {
      pctEl.textContent = level > maxOk ? '💦 BİRAZ TAŞTI!' : '💧 AZ DOLDU, TAMAMLANDI';
      pctEl.style.color = '#a83c2b';
      audio.click();
    }
    setTimeout(() => {
      overlay.remove();
      opts.onComplete({ quality, bonusMult: quality === 'perfect' ? 1.25 : quality === 'good' ? 1.1 : 1.0, perfectHits: quality === 'perfect' ? 3 : 1 });
    }, 380);
  };

  const onKeyDown = (e: KeyboardEvent) => {
    if (e.key === ' ' || e.key.toLowerCase() === 'e') { e.preventDefault(); pouring = true; }
    else if (e.key === 'Escape') { cleanup(); opts.onCancel(); }
  };
  const onKeyUp = (e: KeyboardEvent) => {
    if (e.key === ' ' || e.key.toLowerCase() === 'e') { pouring = false; finishPour(); }
  };

  window.addEventListener('keydown', onKeyDown, true);
  window.addEventListener('keyup', onKeyUp, true);
  pourBtn.addEventListener('pointerdown', (e) => { e.preventDefault(); pouring = true; });
  pourBtn.addEventListener('pointerup', () => { pouring = false; finishPour(); });
  pourBtn.addEventListener('pointerleave', () => { if (pouring) { pouring = false; finishPour(); } });
  overlay.querySelector('#mg-cancel')?.addEventListener('click', () => { cleanup(); opts.onCancel(); });

  const tick = (ts: number) => {
    if (finished) return;
    const dt = Math.min(0.05, (ts - lastTs) / 1000);
    lastTs = ts;
    if (pouring) {
      level = Math.min(1, level + dt * 0.62);
      fillEl.style.height = `${Math.round(level * 100)}%`;
      pctEl.textContent = `%${Math.round(level * 100)}`;
      if (level >= 1) {
        pouring = false;
        finishPour();
      }
    }
    rafId = requestAnimationFrame(tick);
  };
  rafId = requestAnimationFrame(tick);
}

// =============================================================================
// 3. ELECTRICAL WIRE / DIAGNOSTIC COLOR MATCHING MINI-GAME
// =============================================================================
function launchWiringMinigame(opts: {
  title: string;
  subtitle: string;
  onComplete: (result: MinigameResult) => void;
  onCancel: () => void;
}) {
  const existing = document.getElementById('repair-minigame-overlay');
  if (existing) existing.remove();

  const overlay = document.createElement('div');
  overlay.id = 'repair-minigame-overlay';
  overlay.className = 'modal-backdrop';
  overlay.style.zIndex = '45';

  const wires = [
    { id: 'red', label: '🔴 Kırmızı (+12V)', color: '#d93829' },
    { id: 'blue', label: '🔵 Mavi (ECU)', color: '#2b70d9' },
    { id: 'yellow', label: '🟡 Sarı (Toprak)', color: '#e6b82c' },
    { id: 'green', label: '🟢 Yeşil (Sensör)', color: '#34a853' },
  ];
  const rightOrder = [...wires].sort(() => Math.random() - 0.5);
  let selectedLeft: string | null = null;
  const matched = new Set<string>();
  let mistakes = 0;

  const render = () => {
    overlay.innerHTML = `
      <div class="kv-box" style="width:min(480px, 94vw); padding:16px; text-align:center;">
        <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:6px;">
          <b style="font-size:15px;">⚡ ${opts.title}</b>
          <button class="kv-btn danger" id="mg-cancel" style="padding:3px 8px;">✕</button>
        </div>
        <div style="font-size:12px; color:#5c4330; margin-bottom:10px;">Soldaki kabloyu sağdaki AYNI RENK soketle eşleştir! (${matched.size}/4)</div>
        <div style="display:grid; grid-template-columns:1fr 1fr; gap:12px; margin:10px 0;">
          <div style="display:flex; flex-direction:column; gap:8px;">
            ${wires.map((w) => `<button class="kv-btn" data-wl="${w.id}" style="background:${matched.has(w.id) ? '#444' : w.color}; color:#fff; border-color:${selectedLeft === w.id ? '#fff' : '#2b1a0e'}; opacity:${matched.has(w.id) ? 0.45 : 1};">${w.label}</button>`).join('')}
          </div>
          <div style="display:flex; flex-direction:column; gap:8px;">
            ${rightOrder.map((w) => `<button class="kv-btn" data-wr="${w.id}" style="background:${matched.has(w.id) ? '#444' : w.color}; color:#fff; opacity:${matched.has(w.id) ? 0.45 : 1};">${matched.has(w.id) ? '✓ BAĞLANDI' : w.label}</button>`).join('')}
          </div>
        </div>
        <div style="font-size:11px; color:#5c4330;">Hata sayısı: <b>${mistakes}</b> (0 hata = ✨ MÜKEMMEL!)</div>
      </div>
    `;
    overlay.querySelector('#mg-cancel')?.addEventListener('click', () => { overlay.remove(); opts.onCancel(); });
    overlay.querySelectorAll<HTMLElement>('[data-wl]').forEach((el) => {
      el.addEventListener('click', () => {
        const id = el.dataset.wl!;
        if (matched.has(id)) return;
        selectedLeft = id;
        audio.click();
        render();
      });
    });
    overlay.querySelectorAll<HTMLElement>('[data-wr]').forEach((el) => {
      el.addEventListener('click', () => {
        const id = el.dataset.wr!;
        if (!selectedLeft || matched.has(id)) return;
        if (selectedLeft === id) {
          matched.add(id);
          selectedLeft = null;
          audio.wrench();
          if (matched.size >= 4) {
            const quality: MinigameResult['quality'] = mistakes === 0 ? 'perfect' : mistakes <= 1 ? 'good' : 'ok';
            audio.levelUp();
            setTimeout(() => {
              overlay.remove();
              opts.onComplete({ quality, bonusMult: quality === 'perfect' ? 1.25 : quality === 'good' ? 1.1 : 1.0, perfectHits: quality === 'perfect' ? 3 : 1 });
            }, 220);
          } else {
            render();
          }
        } else {
          mistakes += 1;
          selectedLeft = null;
          audio.crash();
          render();
        }
      });
    });
  };
  document.body.appendChild(overlay);
  render();
}

// =============================================================================
// 4. RAPID BOLT UNSCREWING SALVAGE MINI-GAME (Hurdalık & Kaporta!)
// =============================================================================
function launchSalvageMinigame(opts: {
  title: string;
  subtitle: string;
  onComplete: (result: MinigameResult) => void;
  onCancel: () => void;
}) {
  const existing = document.getElementById('repair-minigame-overlay');
  if (existing) existing.remove();

  const overlay = document.createElement('div');
  overlay.id = 'repair-minigame-overlay';
  overlay.className = 'modal-backdrop';
  overlay.style.zIndex = '45';

  let progress = 0;
  let timeLeft = 6.5;
  let finished = false;
  let rafId = 0;
  let lastTs = performance.now();

  overlay.innerHTML = `
    <div class="kv-box" style="width:min(460px, 94vw); padding:16px; text-align:center;">
      <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:6px;">
        <b style="font-size:15px;">🔩 ${opts.title}</b>
        <button class="kv-btn danger" id="mg-cancel" style="padding:3px 8px;">✕</button>
      </div>
      <div style="font-size:12px; color:#5c4330; margin-bottom:8px;">${opts.subtitle}</div>
      <div id="sv-time" style="font-weight:bold; font-size:13px; color:#b82925; margin-bottom:6px;">Süre: 6.5s</div>
      <div class="bar-wrap" style="height:24px; margin:10px 0;">
        <div id="sv-bar" class="bar-fill bar-energy" style="width:0%;"></div>
      </div>
      <button class="kv-btn warn" id="sv-tap" style="padding:16px 24px; font-size:16px; width:100%;">
        🔧 HIZLI HIZLI TIKLA / SPACE! (Paslı Civataları Sök!)
      </button>
    </div>
  `;
  document.body.appendChild(overlay);

  const barEl = overlay.querySelector('#sv-bar') as HTMLElement;
  const timeEl = overlay.querySelector('#sv-time') as HTMLElement;

  const cleanup = () => {
    finished = true;
    cancelAnimationFrame(rafId);
    window.removeEventListener('keydown', onKey, true);
    overlay.remove();
  };

  const tap = () => {
    if (finished) return;
    progress = Math.min(100, progress + 12);
    barEl.style.width = `${progress}%`;
    audio.wrench();
    if (progress >= 100) {
      finished = true;
      cancelAnimationFrame(rafId);
      window.removeEventListener('keydown', onKey, true);
      const quality: MinigameResult['quality'] = timeLeft >= 2.2 ? 'perfect' : 'good';
      audio.levelUp();
      setTimeout(() => {
        overlay.remove();
        opts.onComplete({ quality, bonusMult: quality === 'perfect' ? 1.25 : 1.1, perfectHits: 3 });
      }, 240);
    }
  };

  const onKey = (e: KeyboardEvent) => {
    if (e.key === ' ' || e.key.toLowerCase() === 'e') { e.preventDefault(); e.stopPropagation(); tap(); }
    else if (e.key === 'Escape') { cleanup(); opts.onCancel(); }
  };
  window.addEventListener('keydown', onKey, true);
  overlay.querySelector('#sv-tap')?.addEventListener('click', tap);
  overlay.querySelector('#mg-cancel')?.addEventListener('click', () => { cleanup(); opts.onCancel(); });

  const tick = (ts: number) => {
    if (finished) return;
    const dt = Math.min(0.05, (ts - lastTs) / 1000);
    lastTs = ts;
    timeLeft -= dt;
    progress = Math.max(0, progress - dt * 11);
    barEl.style.width = `${Math.round(progress)}%`;
    timeEl.textContent = `Süre: ${Math.max(0, timeLeft).toFixed(1)}s`;
    if (timeLeft <= 0) {
      finished = true;
      cancelAnimationFrame(rafId);
      window.removeEventListener('keydown', onKey, true);
      overlay.remove();
      opts.onComplete({ quality: 'ok', bonusMult: 1.0, perfectHits: 0 });
    } else {
      rafId = requestAnimationFrame(tick);
    }
  };
  rafId = requestAnimationFrame(tick);
}
