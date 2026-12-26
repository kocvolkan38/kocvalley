import { PORTRAIT_URLS } from '../art/assets';
import { getPortraitDataUrl } from '../art/pixelArt';
import {
  APPRENTICE_POOL,
  BARBER_BEARD_STYLES,
  BARBER_HAIR_COLORS,
  BARBER_HAIR_STYLES,
  BUSINESS_TYPE_INFO,
  CAR_CATEGORY_LABELS,
  CAR_MODELS,
  CLOTHES_CATALOG,
  FOODS,
  FOOD_MAP,
  FURNITURE,
  GIFT_CATALOG,
  HERITAGE_STAGES,
  HOME_ITEMS,
  PARTS,
  PART_MAP,
  SEASON_INFO,
  SERVICE_MAP,
  SHOES_CATALOG,
  TUNER_BODY_CATALOG,
  TUNER_ENGINE_CATALOG,
  TUNER_NEON_CATALOG,
  TUNER_PAINT_CATALOG,
  xpForNextLevel,
} from '../data/catalog';
import { getActiveMilestone } from '../data/objectives';
import { SCENARIOS } from '../data/scenarios';
import { audio } from '../engine/audio';
import { launchRepairMinigame, pickMinigameKind } from './repairMinigame';
import {
  NotifyFn,
  ToastType,
  acceptCarOffer,
  applyBarberService,
  applyTunerShopMod,
  buyFoodItem,
  buyFurniture,
  buyHomeItem,
  buyJunkPart,
  buyNewCarOnline,
  buyOrEquipClothes,
  buyOrEquipShoes,
  buyPartInStore,
  buyUsedCar,
  closeCommercialBusiness,
  cookOrEatPantry,
  estimateCarFairValue,
  fireApprentice,
  getDemandLabel,
  getEffectivePartPrice,
  getEffectiveWorkSpeed,
  getPendingScenarioForNpc,
  getServiceDemandFactor,
  getUnlockedServices,
  giveGiftToNpc,
  grantXp,
  hireApprentice,
  listCarForSale,
  modifyOwnedVehicle,
  openCargoBox,
  openCommercialBusiness,
  orderPart,
  performCustomerJob,
  refuelVehicle,
  repairOwnedVehicle,
  repairVehicleWithUsedPart,
  restoreHeritageDogan,
  sellUsedPart,
  sendApprenticeForPart,
} from '../engine/simulation';
import { createInitialState, formatTime, getShopBonuses, loadGame, saveGame } from '../state/gameState';
import { BusinessType, CarCategory, GameState, NpcDef, PhoneTheme, PhoneWallpaper } from '../types';
import { SCENES } from '../world/scenes';

export type ModalType =
  | null
  | 'shop_workbay'
  | 'shop_desk'
  | 'shop_customize'
  | 'apprentice_board'
  | 'heritage_car'
  | 'home_workbench'
  | 'cook'
  | 'fridge'
  | 'market_shop'
  | 'restaurant_menu'
  | 'street_vendor'
  | 'fuel_pump'
  | 'used_car_market'
  | 'phone'
  | 'inventory'
  | 'rival_prices_hasan'
  | 'rival_prices_simsek'
  | 'daily_report'
  | 'barber_shop'
  | 'clothes_shop'
  | 'shoes_shop'
  | 'furniture_store'
  | 'appliances_store'
  | 'parts_store'
  | 'tuner_paint'
  | 'tuner_body'
  | 'tuner_neon'
  | 'tuner_engine'
  | 'junk_dealer'
  | 'business_slot'
  | 'cargo_box';

export interface UiCallbacks {
  getState: () => GameState;
  setState: (s: GameState) => void;
  toggleMap: () => void;
  toggleMount: () => void;
  sleepNow: () => void;
  onStartNewGame: () => void;
  onContinueGame: () => void;
  isRaceRunning: () => boolean;
  getRaceBanner: () => string | null;
  getPromptText: () => string | null;
  triggerPromptAction: () => void;
  refreshTouchVisibility: () => void;
  onJuiceFeedback: (tier: 'small' | 'medium' | 'large', popupText?: string, color?: string) => void;
  isReduceMotion: () => boolean;
  toggleReduceMotion: () => void;
  isArrangeMode?: () => boolean;
  toggleArrangeMode?: () => void;
}

export class UiManager {
  private root: HTMLElement;
  private toastLayer: HTMLElement;
  private cb: UiCallbacks;
  public activeModal: ModalType = null;
  public modalTab = 'tab1';
  public phoneApp:
    | 'home'
    | 'parts'
    | 'otonet'
    | 'evmoda'
    | 'demand'
    | 'race'
    | 'apprentices'
    | 'businesses'
    | 'cargo'
    | 'quests'
    | 'settings' = 'home';
  public selectedBusinessSlotId: string | null = null;
  public selectedTunerVehicleUid: string | null = null;
  private giftDrawerOpen = false;
  public activeDialogue: {
    npc: NpcDef;
    lines: string[];
    lineIdx: number;
    scenarioId?: string;
    rewardMoney?: number;
    rewardXp?: number;
  } | null = null;
  public showTitleScreen = true;

  private hudEl!: HTMLDivElement;
  private modalEl!: HTMLDivElement;
  private dialogueEl!: HTMLDivElement;
  private promptEl!: HTMLDivElement;
  private raceHudEl!: HTMLDivElement;
  private titleEl!: HTMLDivElement;

  constructor(cb: UiCallbacks) {
    this.cb = cb;
    this.root = document.getElementById('ui-layer')!;
    this.toastLayer = document.getElementById('toast-layer')!;

    this.hudEl = document.createElement('div');
    this.raceHudEl = document.createElement('div');
    this.promptEl = document.createElement('div');
    this.dialogueEl = document.createElement('div');
    this.modalEl = document.createElement('div');
    this.titleEl = document.createElement('div');

    this.root.append(
      this.hudEl,
      this.raceHudEl,
      this.promptEl,
      this.dialogueEl,
      this.modalEl,
      this.titleEl
    );

    this.renderTitle();
  }

  public notify: NotifyFn = (msg: string, type: ToastType = 'info') => {
    const t = document.createElement('div');
    t.className = `toast ${type}`;
    t.textContent = msg;
    this.toastLayer.appendChild(t);
    setTimeout(() => t.remove(), 3600);
  };

  public isBlockingInput(): boolean {
    return this.showTitleScreen || this.activeModal !== null || this.activeDialogue !== null;
  }

  public openModal(modal: ModalType, tab = 'tab1') {
    this.activeModal = modal;
    this.modalTab = tab;
    audio.click();
    this.renderModal();
  }

  public closeModal() {
    this.activeModal = null;
    this.modalEl.innerHTML = '';
  }

  public openNpcDialogue(npc: NpcDef) {
    const state = this.cb.getState();
    state.npcFriendship[npc.id] = (state.npcFriendship[npc.id] || 0) + 1;
    const sc = getPendingScenarioForNpc(state, npc.id);
    if (sc) {
      this.activeDialogue = {
        npc,
        lines: sc.dialogueLines,
        lineIdx: 0,
        scenarioId: sc.id,
        rewardMoney: sc.rewardMoney,
        rewardXp: sc.rewardXp,
      };
    } else {
      const m = state.timeMinutes;
      const bucket =
        m < 660
          ? npc.dialogues.morning
          : m < 1050
          ? npc.dialogues.day
          : m < 1260
          ? npc.dialogues.evening
          : npc.dialogues.night;
      const line = bucket[Math.floor(Math.random() * bucket.length)];
      this.activeDialogue = { npc, lines: [line], lineIdx: 0 };
    }
    audio.click();
    this.renderDialogue();
  }

  public renderTitle() {
    if (!this.showTitleScreen) {
      this.titleEl.innerHTML = '';
      return;
    }
    const hasSave = loadGame() !== null;
    this.titleEl.innerHTML = `
      <div class="title-screen">
        <div class="kv-box title-card">
          <img
            src="./assets/logo_kocvalley.png"
            alt="KocValley Logo"
            style="width:108px; height:108px; image-rendering:pixelated; margin:0 auto 8px; display:block; filter:drop-shadow(0 4px 8px rgba(0,0,0,0.45));"
          />
          <h1>KOCVALLEY</h1>
          <p style="font-size:13px; margin: 0 0 14px; line-height:1.5;">
            <b>KoçVadisi</b> kasabasında dedenden kalan küçük tamirci dükkanını büyüt!<br/>
            Yağ & balata değişiminden modifiye ve oto ticaretine, çırak yetiştirmeden
            ev garajındaki kazalı <b>Tofaş Doğan SLX</b> restorasyonuna ve gece sokak yarışlarına uzanan pixel-art yaşam RPG’si!
          </p>
          <div style="display:flex; flex-direction:column; gap:8px; max-width:280px; margin: 0 auto 14px;">
            ${hasSave ? `<button class="kv-btn primary" id="btn-continue" style="padding:10px; font-size:14px;">▶ Kayıtlı Oyuna Devam Et</button>` : ''}
            <button class="kv-btn ${hasSave ? '' : 'primary'}" id="btn-newgame" style="padding:10px; font-size:14px;">✨ Yeni Oyun Başlat</button>
          </div>
          <div style="font-size:11px; color:#5c4330; border-top:2px solid #cfa978; padding-top:10px;">
            <b>Kontroller:</b> WASD / Yön Tuşları: Hareket • <b>E</b>: Etkileşim • <b>F</b>: Scooter/Araç Bin-İn • <b>M</b>: Harita • <b>P</b>: Telefon • <b>I</b>: Çanta/Garaj<br/>
            <i>Android/Mobil tarayıcılarda dokunmatik kontroller otomatik açılır.</i>
          </div>
        </div>
      </div>
    `;
    this.titleEl.querySelector('#btn-continue')?.addEventListener('click', () => {
      this.showTitleScreen = false;
      this.renderTitle();
      this.cb.onContinueGame();
    });
    this.titleEl.querySelector('#btn-newgame')?.addEventListener('click', () => {
      this.showTitleScreen = false;
      this.renderTitle();
      this.cb.onStartNewGame();
    });
  }

  public updateHud() {
    if (this.showTitleScreen) {
      this.hudEl.innerHTML = '';
      this.promptEl.innerHTML = '';
      this.raceHudEl.innerHTML = '';
      return;
    }
    const s = this.cb.getState();
    const scene = SCENES[s.currentScene];
    const seasonInfo = SEASON_INFO[s.season];
    const xpNeed = xpForNextLevel(s.level);
    const activeVeh = s.drivingVehicleUid
      ? s.vehicles.find((v) => v.uid === s.drivingVehicleUid)
      : null;
    const isNightRaceAlert = s.timeMinutes >= 21 * 60 && !s.nightRace.completedTonight;
    const milestone = getActiveMilestone(s);

    this.hudEl.innerHTML = `
      <div class="hud-top-left">
        <div class="kv-box hud-badge interactive">
          <span>📍 ${scene.name}</span>
        </div>
        ${
          milestone
            ? `<div class="kv-box hud-badge interactive" style="flex-direction:column; align-items:flex-start; gap:2px; background:#fff6de; border-color:#8c5933;">
                 <span style="font-size:11px; color:#8f3a1d;">🎯 ${milestone.title}</span>
                 <span style="font-size:10px; font-weight:normal; color:#4a3322; line-height:1.3;">${milestone.hint}</span>
               </div>`
            : ''
        }
        ${
          isNightRaceAlert
            ? `<div class="kv-box hud-badge interactive" style="background:#3d1620; color:#ffd7dc; border-color:#ff4757; cursor:pointer;" id="hud-race-alert">
                 🏁 Gece Yarışı Başladı! (${SCENES[s.nightRace.scene].name})
               </div>`
            : ''
        }
        ${
          activeVeh
            ? `<div class="kv-box hud-badge" style="flex-direction:column; align-items:stretch; gap:4px;">
                 <div style="display:flex; justify-content:space-between;">
                   <span>🚗 ${activeVeh.name}</span>
                   <span>Hasar %${Math.round(100 - activeVeh.condition)}</span>
                 </div>
                 <div style="font-size:10px; display:flex; justify-content:space-between;">
                   <span>⛽ Benzin: ${activeVeh.fuel.toFixed(1)}/${activeVeh.maxFuel}L</span>
                   <span>F: İn</span>
                 </div>
                 <div class="bar-wrap"><div class="bar-fill bar-fuel" style="width:${Math.round((activeVeh.fuel / activeVeh.maxFuel) * 100)}%"></div></div>
               </div>`
            : ''
        }
      </div>

      <div class="kv-box hud-top-right interactive">
        <div class="hud-row">
          <span>Yıl ${s.year} • ${seasonInfo.name} ${s.day}</span>
          <span>🕒 ${formatTime(s.timeMinutes)}</span>
        </div>
        <div class="hud-money">${s.money.toLocaleString('tr-TR')} TL</div>
        <div class="hud-row" style="font-size:11px;">
          <span>⭐ Sv.${s.level} (${s.xp}/${xpNeed})</span>
          <span>Ün: ${s.reputation}</span>
        </div>
        <div class="bar-wrap"><div class="bar-fill bar-xp" style="width:${Math.min(100, Math.round((s.xp / xpNeed) * 100))}%"></div></div>
        <div class="hud-row" style="font-size:11px; margin-top:5px;">
          <span>⚡ Enerji</span><span>${Math.round(s.energy)}/${s.maxEnergy}</span>
        </div>
        <div class="bar-wrap"><div class="bar-fill bar-energy" style="width:${Math.round((s.energy / s.maxEnergy) * 100)}%"></div></div>
        <div class="hud-row" style="font-size:11px; margin-top:5px;">
          <span>🍽 Tokluk</span><span>%${Math.round(s.hunger)}</span>
        </div>
        <div class="bar-wrap"><div class="bar-fill bar-hunger" style="width:${Math.round(s.hunger)}%"></div></div>
      </div>

      <div class="kv-box hud-toolbar interactive">
        <button class="kv-btn" id="tb-phone">📱 Telefon (P)</button>
        <button class="kv-btn" id="tb-map">🗺 Harita (M)</button>
        <button class="kv-btn" id="tb-inv">🎒 Çanta (I)</button>
        <button class="kv-btn" id="tb-mount">🛵 Araç (F)</button>
        ${
          s.currentScene === 'home_interior' || s.currentScene === 'home_garage' || s.currentScene === 'repair_shop'
            ? `<button class="kv-btn ${this.cb.isArrangeMode?.() ? 'warn' : ''}" id="tb-arrange">📐 Yerleştir (B)</button>`
            : ''
        }
        ${
          (s.cargoBoxes || []).some((b) => b.delivered && !b.opened)
            ? `<button class="kv-btn primary" id="tb-cargo">📦 Kargo Aç</button>`
            : ''
        }
        <button class="kv-btn" id="tb-touch" title="Dokunmatik Kontrolleri Aç/Kapat">🎮</button>
        <button class="kv-btn" id="tb-mute" title="Ses Aç/Kapat">${s.soundMuted ? '🔇' : '🔊'}</button>
      </div>
    `;

    this.hudEl.querySelector('#tb-phone')?.addEventListener('click', () => {
      this.phoneApp = 'home';
      this.openModal('phone', 'home');
    });
    this.hudEl.querySelector('#tb-map')?.addEventListener('click', () => this.cb.toggleMap());
    this.hudEl.querySelector('#tb-inv')?.addEventListener('click', () => this.openModal('inventory', 'parts'));
    this.hudEl.querySelector('#tb-mount')?.addEventListener('click', () => this.cb.toggleMount());
    this.hudEl.querySelector('#tb-arrange')?.addEventListener('click', () => {
      this.cb.toggleArrangeMode?.();
      this.updateHud();
    });
    this.hudEl.querySelector('#tb-cargo')?.addEventListener('click', () => this.openModal('cargo_box'));
    this.hudEl.querySelector('#hud-race-alert')?.addEventListener('click', () => this.cb.toggleMap());
    this.hudEl.querySelector('#tb-touch')?.addEventListener('click', () => {
      s.forceTouchControls = !s.forceTouchControls;
      this.cb.refreshTouchVisibility();
      this.notify(
        s.forceTouchControls ? 'Dokunmatik kontroller açıldı.' : 'Dokunmatik kontroller otomatik moda alındı.',
        'info'
      );
    });
    this.hudEl.querySelector('#tb-mute')?.addEventListener('click', () => {
      s.soundMuted = !s.soundMuted;
      audio.muted = s.soundMuted;
      this.updateHud();
    });

    // Race HUD
    const raceBanner = this.cb.getRaceBanner();
    this.raceHudEl.innerHTML = raceBanner ? `<div class="race-hud">${raceBanner}</div>` : '';

    // Context action prompt
    const prompt = !this.isBlockingInput() ? this.cb.getPromptText() : null;
    if (prompt) {
      this.promptEl.innerHTML = `<button class="action-prompt interactive" id="ctx-prompt-btn">${prompt}</button>`;
      this.promptEl.querySelector('#ctx-prompt-btn')?.addEventListener('click', () => {
        this.cb.triggerPromptAction();
      });
    } else {
      this.promptEl.innerHTML = '';
    }
  }

  private renderDialogue() {
    const d = this.activeDialogue;
    if (!d) {
      this.dialogueEl.innerHTML = '';
      return;
    }
    const s = this.cb.getState();
    const portrait =
      PORTRAIT_URLS[d.npc.id] ??
      getPortraitDataUrl(d.npc.shirtColor, d.npc.hairColor, d.npc.skinColor);
    const isLast = d.lineIdx >= d.lines.length - 1;
    const hearts = Math.min(5, Math.floor((s.npcFriendship[d.npc.id] || 0) / 2));
    const alreadyGifted = Boolean(s.npcGiftedToday?.[d.npc.id]);
    const availableGifts = GIFT_CATALOG.filter((g) => {
      const store = g.source === 'pantry' ? s.pantry : s.parts;
      return (store[g.id] || 0) > 0;
    });

    this.dialogueEl.innerHTML = `
      <div class="kv-box dialogue-wrap" style="flex-direction:column;">
        <div style="display:flex; gap:12px;">
          <img class="dialogue-portrait" src="${portrait}" alt="${d.npc.name}" />
          <div class="dialogue-content">
            <div style="display:flex; justify-content:space-between; align-items:center;">
              <div>
                <b>${d.npc.name}</b>
                <span class="tag" style="margin-left:6px;">${d.npc.role}</span>
              </div>
              <span style="color:#c93838;" title="Arkadaşlık arttıkça dükkanına müşteri artar!">${'♥'.repeat(hearts)}${'♡'.repeat(5 - hearts)}</span>
            </div>
            <div class="dialogue-text">${d.lines[d.lineIdx]}</div>
            <div style="display:flex; justify-content:flex-end; gap:6px; flex-wrap:wrap;">
              ${
                !alreadyGifted
                  ? `<button class="kv-btn" id="dlg-gift-toggle">🎁 Hediye Ver</button>`
                  : `<span class="tag green" style="align-self:center;">✓ Bugün hediye verildi</span>`
              }
              ${
                d.npc.vendorType
                  ? `<button class="kv-btn warn" id="dlg-vendor">🥪 Tezgaha Bak</button>`
                  : ''
              }
              ${
                d.npc.rivalShopId
                  ? `<button class="kv-btn" id="dlg-rival">📋 Rakip Fiyatları</button>`
                  : ''
              }
              <button class="kv-btn primary" id="dlg-next">${isLast ? 'Tamam (E)' : 'Devam ▶'}</button>
            </div>
          </div>
        </div>
        ${
          this.giftDrawerOpen && !alreadyGifted
            ? `<div style="border-top:2px solid #cfa978; padding-top:8px; display:flex; flex-wrap:wrap; gap:6px;">
                ${
                  availableGifts.length === 0
                    ? `<span style="font-size:11px; color:#5c4330;">Hediye verecek ürünün yok. Marketten kahve/sucuk/enerji içeceği veya parçacıdan yağ alabilirsin!</span>`
                    : availableGifts
                        .map((g) => {
                          const qty = (g.source === 'pantry' ? s.pantry[g.id] : s.parts[g.id]) || 0;
                          return `<button class="kv-btn" data-give-gift="${g.id}">🎁 ${g.name} (x${qty})</button>`;
                        })
                        .join('')
                }
              </div>`
            : ''
        }
      </div>
    `;

    this.dialogueEl.querySelector('#dlg-gift-toggle')?.addEventListener('click', () => {
      this.giftDrawerOpen = !this.giftDrawerOpen;
      audio.click();
      this.renderDialogue();
    });
    this.dialogueEl.querySelectorAll<HTMLElement>('[data-give-gift]').forEach((el) => {
      el.addEventListener('click', () => {
        const res = giveGiftToNpc(s, d.npc, el.dataset.giveGift!, this.notify);
        if (res.ok) {
          this.giftDrawerOpen = false;
          d.lines = [res.reactionText];
          d.lineIdx = 0;
          this.cb.onJuiceFeedback('small', '♥ Arkadaşlık Arttı!', '#ff7aa2');
          this.renderDialogue();
          this.updateHud();
        }
      });
    });
    this.dialogueEl.querySelector('#dlg-vendor')?.addEventListener('click', () => {
      this.giftDrawerOpen = false;
      this.activeDialogue = null;
      this.dialogueEl.innerHTML = '';
      this.openModal('street_vendor');
    });
    this.dialogueEl.querySelector('#dlg-rival')?.addEventListener('click', () => {
      const target = d.npc.rivalShopId === 'rival_hasan' ? 'rival_prices_hasan' : 'rival_prices_simsek';
      this.giftDrawerOpen = false;
      this.activeDialogue = null;
      this.dialogueEl.innerHTML = '';
      this.openModal(target);
    });
    this.dialogueEl.querySelector('#dlg-next')?.addEventListener('click', () => {
      this.giftDrawerOpen = false;
      this.advanceDialogue();
    });
  }

  public advanceDialogue() {
    const d = this.activeDialogue;
    if (!d) return;
    if (d.lineIdx < d.lines.length - 1) {
      d.lineIdx += 1;
      audio.click();
      this.renderDialogue();
    } else {
      if (d.scenarioId) {
        const s = this.cb.getState();
        if (!s.completedScenarios.includes(d.scenarioId)) {
          s.completedScenarios.push(d.scenarioId);
          if (d.rewardMoney) s.money += d.rewardMoney;
          if (d.rewardXp) grantXp(s, d.rewardXp, this.notify);
          audio.cash();
          this.notify(
            `Görev tamamlandı! +${d.rewardMoney ?? 0} TL, +${d.rewardXp ?? 0} XP`,
            'good'
          );
        }
      }
      this.activeDialogue = null;
      this.dialogueEl.innerHTML = '';
      this.updateHud();
    }
  }

  public renderModal() {
    if (!this.activeModal) {
      this.modalEl.innerHTML = '';
      return;
    }
    const s = this.cb.getState();
    let title = '';
    let tabs: Array<{ id: string; label: string }> = [];
    let body = '';

    if (this.activeModal === 'phone') {
      this.renderAndroidPhone(s);
      return;
    }

    switch (this.activeModal) {
      case 'shop_workbay': {
        title = '🔧 Tamir Alanı & Müşteri Sırası';
        tabs = [
          { id: 'tab1', label: `Müşteri Sırası (${s.shopQueue.length})` },
          { id: 'tab2', label: 'Kendi Araçlarını Tamir / Modifiye Et' },
        ];
        if (this.modalTab === 'tab1') {
          const spd = getEffectiveWorkSpeed(s);
          body += `<div class="card-meta" style="margin-bottom:10px;">
            <b>Çalışma Hızı Çarpanı:</b> x${spd.toFixed(2)} • <b>Aktif Çırak:</b> ${s.apprentices.length} • 
            <b>Mevsim:</b> ${SEASON_INFO[s.season].name} (${SEASON_INFO[s.season].description})
          </div>`;
          if (s.shopQueue.length === 0) {
            body += `<div class="card"><div class="card-title">Şu an bekleyen müşteri yok.</div>
              <div class="card-meta">08:00–20:30 arasında müşteriler fiyatlarına ve dükkan prestijine göre gelir. Fiyatların çok yüksekse müşteriler rakiplere gider!</div></div>`;
          } else {
            body += `<div class="grid-cards">`;
            for (const job of s.shopQueue) {
              const svc = SERVICE_MAP[job.serviceId];
              const partsTxt = Object.entries(svc.parts)
                .map(([pid, q]) => {
                  const have = s.parts[pid] || 0;
                  const ok = have >= q;
                  return `<span style="color:${ok ? '#236e2f' : '#b82925'}; font-weight:bold;">${PART_MAP[pid].name} (${have}/${q})</span>`;
                })
                .join(', ');
              body += `
                <div class="card">
                  <div class="card-title">
                    <span>🚗 ${job.customerName}</span>
                    <span class="tag green">${job.quotedPrice} TL</span>
                  </div>
                  <div class="card-meta">
                    <b>Araç:</b> ${job.carName}<br/>
                    <b>İşlem:</b> ${svc.name}<br/>
                    <b>Parça:</b> ${partsTxt}<br/>
                    <b>Süre/Enerji:</b> ~${Math.max(10, Math.round(svc.baseMinutes / spd))} dk • ⚡${svc.energyCost} • +${svc.xpReward} XP
                  </div>
                  <div style="display:flex; gap:6px;">
                    <button class="kv-btn primary" style="flex:1;" data-do-job="${job.id}">🔧 Tamire Başla (Mini-Oyun)</button>
                    ${s.apprentices.length > 0 ? `<button class="kv-btn" data-quick-job="${job.id}" title="Çırakla Hızlı Tamir">⚡</button>` : ''}
                  </div>
                </div>
              `;
            }
            body += `</div>`;
          }
        } else {
          body += this.renderOwnedVehicleRepairList(s);
        }
        break;
      }

      case 'shop_desk': {
        const bonuses = getShopBonuses(s);
        title = bonuses.unlocksOnlinePC
          ? '💻 Dükkan Bilgisayarı & Yönetim'
          : '📋 Dükkan Masası & Fiyatlandırma';
        tabs = [
          { id: 'tab1', label: '💰 Hizmet Fiyatları & Rekabet' },
          { id: 'tab2', label: bonuses.unlocksOnlinePC ? '📦 PC Parça Siparişi' : '📦 Parça Siparişi' },
          { id: 'tab3', label: `👷 Çıraklar (${s.apprentices.length}/2)` },
        ];
        if (this.modalTab === 'tab1') {
          const unlocked = getUnlockedServices(s);
          body += `<div class="card-meta" style="margin-bottom:8px;">
            Fiyatı yükseltirsen talep düşer; fiyatı çok kırarsan müşteri çoğalır ama parça & kira masraflarını zor çıkarırsın!
          </div>`;
          for (const svc of unlocked) {
            const p = s.servicePrices[svc.id] ?? svc.marketPrice;
            const partCost = Object.entries(svc.parts).reduce(
              (acc, [pid, q]) => acc + getEffectivePartPrice(s, pid, bonuses.unlocksOnlinePC) * q,
              0
            );
            const profit = p - partCost;
            const hasan = s.rivalPrices.hasan[svc.id] ?? svc.marketPrice;
            const simsek = s.rivalPrices.simsek[svc.id] ?? svc.marketPrice;
            const dem = getServiceDemandFactor(s, svc.id);
            const demLbl = getDemandLabel(dem);
            body += `
              <div class="price-row">
                <div>
                  <b>${svc.name}</b> ${svc.isMod ? '<span class="tag blue">MOD</span>' : ''}<br/>
                  <span style="font-size:10px; color:#5c4330;">Parça: ~${partCost} TL • Net: <b style="color:${profit > 100 ? '#236e2f' : '#b82925'}">${profit} TL</b></span>
                </div>
                <div style="font-size:11px;">
                  Hasan: ${hasan} TL<br/>Şimşek: ${simsek} TL
                </div>
                <div style="display:flex; align-items:center; gap:4px;">
                  <button class="kv-btn" data-price-delta="${svc.id}:-40">-40</button>
                  <b style="min-width:58px; text-align:center;">${p} TL</b>
                  <button class="kv-btn" data-price-delta="${svc.id}:40">+40</button>
                </div>
                <div style="font-size:11px; font-weight:bold; color:${demLbl.color}; text-align:right;">
                  ${demLbl.text}
                </div>
              </div>
            `;
          }
        } else if (this.modalTab === 'tab2') {
          body += this.renderPartsOrderBody(s, bonuses.unlocksOnlinePC);
        } else {
          body += this.renderApprenticeBody(s);
        }
        break;
      }

      case 'shop_customize': {
        title = '🛋 Dükkan Özelleştirme & Ekipmanlar';
        body += `<div class="card-meta" style="margin-bottom:10px;">
          Aldığın her masa, bilgisayar, lift ve dekor dükkanında <b>görsel olarak yerleşir</b> ve hız, indirim veya prestij kazandırır!
        </div><div class="grid-cards">`;
        for (const f of FURNITURE) {
          const owned = s.ownedFurniture.includes(f.id);
          const locked = s.level < f.minLevel;
          body += `
            <div class="card">
              <div class="card-title">
                <span>${f.name}</span>
                <span class="tag ${owned ? 'green' : locked ? 'red' : 'gold'}">${owned ? 'KURULU' : `${f.price.toLocaleString('tr-TR')} TL`}</span>
              </div>
              <div class="card-meta">
                ${f.description}<br/>
                <b>Gereksinim:</b> Seviye ${f.minLevel}
              </div>
              <button class="kv-btn ${owned ? '' : 'primary'}" ${owned || locked ? 'disabled' : ''} data-buy-furn="${f.id}">
                ${owned ? '✓ Dükkanında Kurulu' : locked ? `🔒 Seviye ${f.minLevel}` : 'Satın Al & Kur'}
              </button>
            </div>
          `;
        }
        body += `</div>`;
        break;
      }

      case 'apprentice_board': {
        title = '👷 Sanayi Çırak İlan Panosu';
        body = this.renderApprenticeBody(s);
        break;
      }

      case 'heritage_car': {
        const dogan = s.vehicles.find((v) => v.isHeritage)!;
        const st = dogan.heritageStage ?? 0;
        title = `🚗 Dede Mirası: Tofaş Doğan SLX (Aşama ${st}/6)`;
        body += `<div class="card" style="margin-bottom:10px;">
          <div class="card-title"><span>Restorasyon Durumu</span><span class="tag blue">%${Math.round((st / 6) * 100)}</span></div>
          <div class="bar-wrap" style="height:14px;"><div class="bar-fill bar-xp" style="width:${Math.round((st / 6) * 100)}%"></div></div>
          <div class="card-meta">
            ${
              st < 5
                ? 'Araba şu an hurda/kazalı durumda. <b>Aşama 5</b> tamamlandığında motor çalışacak ve evin önünde sürebileceksin!'
                : st === 5
                ? 'Motor çalışıyor ve sürebiliyorsun! Son aşamayı yapıp efsane SLX modifiye & boyayı tamamla!'
                : 'Dedenin yadigarı tamamen restore edildi! Artık sokak yarışlarının efsanesi!'
            }
          </div>
        </div><div class="grid-cards">`;
        for (const h of HERITAGE_STAGES) {
          const done = st >= h.stage;
          const isNext = st + 1 === h.stage;
          const partsTxt = Object.entries(h.parts)
            .map(([pid, q]) => `${PART_MAP[pid].name} (${s.parts[pid] || 0}/${q})`)
            .join(', ');
          body += `
            <div class="card" style="opacity:${done ? 0.72 : 1};">
              <div class="card-title">
                <span>${h.title}</span>
                <span class="tag ${done ? 'green' : isNext ? 'gold' : ''}">${done ? 'TAMAM' : `Sv.${h.minLevel}`}</span>
              </div>
              <div class="card-meta">
                ${h.description}<br/>
                <b>Parçalar:</b> ${partsTxt}<br/>
                <b>Enerji/Süre:</b> ⚡${h.energyCost} • ${h.minutes} dk • +${h.xpReward} XP
              </div>
              ${
                isNext
                  ? `<button class="kv-btn primary" id="btn-restore-dogan">🔧 Bu Aşamayı Yap</button>`
                  : ''
              }
            </div>
          `;
        }
        body += `</div>`;
        break;
      }

      case 'home_workbench': {
        title = '🛠 Ev Garajı Tamir Tezgahı';
        body = `<div class="card-meta" style="margin-bottom:8px;">
          Ev garajında da el aletlerinle kendi arabalarını ve scooterını tamir edebilir veya modifiye edebilirsin!
        </div>${this.renderOwnedVehicleRepairList(s)}`;
        break;
      }

      case 'cook': {
        title = '🍳 Ev Mutfağı — Ocak & Mutfak Aletleri';
        const owned = s.ownedHomeItems || [];
        const hasToaster = owned.includes('home_toaster');
        const hasOven = owned.includes('home_oven');
        const hasEspresso = owned.includes('home_espresso');
        const activeApp =
          this.modalTab === 'toaster' || this.modalTab === 'oven' || this.modalTab === 'espresso'
            ? this.modalTab
            : 'stove';

        body += `
          <div class="appliance-bar">
            <button class="appliance-btn ${activeApp === 'stove' ? 'active' : ''}" data-tab="stove">
              <span style="font-size:22px;">🔥</span><span>Ocak</span>
            </button>
            <button class="appliance-btn ${activeApp === 'toaster' ? 'active' : ''} ${hasToaster ? '' : 'locked'}" data-tab="toaster">
              <span style="font-size:22px;">🥪</span><span>Tost Mak.${hasToaster ? '' : ' 🔒'}</span>
            </button>
            <button class="appliance-btn ${activeApp === 'oven' ? 'active' : ''} ${hasOven ? '' : 'locked'}" data-tab="oven">
              <span style="font-size:22px;">♨️</span><span>Fırın${hasOven ? '' : ' 🔒'}</span>
            </button>
            <button class="appliance-btn ${activeApp === 'espresso' ? 'active' : ''} ${hasEspresso ? '' : 'locked'}" data-tab="espresso">
              <span style="font-size:22px;">☕</span><span>Kahve Mak.${hasEspresso ? '' : ' 🔒'}</span>
            </button>
          </div>
        `;

        const unlockedNow =
          activeApp === 'stove' ||
          (activeApp === 'toaster' && hasToaster) ||
          (activeApp === 'oven' && hasOven) ||
          (activeApp === 'espresso' && hasEspresso);

        if (!unlockedNow) {
          body += `
            <div class="card" style="text-align:center; padding:18px;">
              <div class="card-title" style="justify-content:center;">🔒 Bu Mutfak Aleti Evinde Yok!</div>
              <div class="card-meta" style="margin:6px 0 12px;">
                Android telefonundaki <b>🛋 EvModa</b> uygulamasından Tost Makinesi, Ankastre Fırın veya Kahve Makinesi satın alabilirsin!
              </div>
              <button class="kv-btn primary" id="btn-open-evmoda">📱 EvModa Uygulamasını Aç</button>
            </div>
          `;
        } else {
          const recipes = FOODS.filter(
            (f) => f.source === 'recipe' && (f.appliance ?? 'stove') === activeApp
          );
          body += `<div class="grid-cards">`;
          for (const r of recipes) {
            const ingTxt = Object.entries(r.ingredients || {})
              .map(([id, q]) => {
                const have = s.pantry[id] || 0;
                return `<span style="color:${have >= q ? '#236e2f' : '#b82925'}; font-weight:bold;">${FOOD_MAP[id]?.name ?? id} (${have}/${q})</span>`;
              })
              .join(', ');
            body += `
              <div class="card">
                <div class="card-title"><span>🍲 ${r.name}</span><span class="tag green">+${r.energy}⚡ +${r.hunger}🍽</span></div>
                <div class="card-meta">${r.description}<br/><b>Malzeme:</b> ${ingTxt}</div>
                <button class="kv-btn primary" data-cook="${r.id}">🔥 Pişir ve Ye</button>
              </div>
            `;
          }
          body += `</div>`;
        }
        break;
      }

      case 'fridge': {
        title = '🧊 Ev Buzdolabı — Soğuk Raflar';
        const drinks = ['water', 'energy_drink', 'coffee_beans'];
        const dairy = ['egg', 'cheese', 'sucuk', 'bread'];
        const produce = ['tomato', 'veg', 'meat', 'pasta', 'dough'];

        const renderShelf = (shelfTitle: string, ids: string[]) => {
          const cells = ids
            .map((id) => {
              const f = FOOD_MAP[id];
              const qty = s.pantry[id] || 0;
              if (!f) return '';
              return `
                <div class="card" style="opacity:${qty > 0 ? 1 : 0.45}; background:#ffffff;">
                  <div class="card-title"><span>${f.name}</span><span class="tag ${qty > 0 ? 'blue' : ''}">x${qty}</span></div>
                  <div class="card-meta">${f.energy > 0 ? `+${f.energy}⚡ +${f.hunger}🍽` : 'Ocak/Fırın malzemesi'}</div>
                  ${
                    qty > 0 && f.energy > 0
                      ? `<button class="kv-btn primary" data-cook="${id}">Hemen Ye / İç</button>`
                      : ''
                  }
                </div>
              `;
            })
            .join('');
          return `<div class="fridge-shelf"><div class="fridge-shelf-title">${shelfTitle}</div><div class="grid-cards">${cells}</div></div>`;
        };

        body = `
          <div class="fridge-door">
            ${renderShelf('❄️ Üst Raf — İçecek & Kahve', drinks)}
            ${renderShelf('🧀 Orta Raf — Kahvaltılık & Şarküteri', dairy)}
            ${renderShelf('🥬 Alt Sebzelik — Et, Sebze & Hamur', produce)}
          </div>
          <div style="margin-top:8px; text-align:right;">
            <button class="kv-btn warn" id="btn-switch-stove">🍳 Ocak & Mutfak Aletlerine Geç</button>
          </div>
        `;
        break;
      }

      case 'market_shop': {
        title = '🛒 Koç Market & Pazar';
        const items = FOODS.filter((f) => f.source === 'market');
        body += `<div class="card-meta" style="margin-bottom:8px;">Malzemeleri alıp evde pişirmek restorana göre çok daha ekonomiktir!</div><div class="grid-cards">`;
        for (const f of items) {
          body += `
            <div class="card">
              <div class="card-title"><span>${f.name}</span><span class="tag gold">${f.price} TL</span></div>
              <div class="card-meta">${f.description}<br/>Çantanda: <b>${s.pantry[f.id] || 0}</b> ${f.energy > 0 ? `• +${f.energy}⚡ +${f.hunger}🍽` : '• (Pişirilmeli)'}</div>
              <div style="display:flex; gap:6px;">
                <button class="kv-btn primary" style="flex:1;" data-buy-food="${f.id}:0">Sepete Al</button>
                ${f.energy > 0 ? `<button class="kv-btn" data-buy-food="${f.id}:1">Hemen Ye</button>` : ''}
              </div>
            </div>
          `;
        }
        body += `</div>`;
        break;
      }

      case 'restaurant_menu': {
        title = '🍽 KoçVadisi Lokantası (Ayşe Abla)';
        const items = FOODS.filter((f) => f.source === 'restaurant');
        body += `<div class="grid-cards">`;
        for (const f of items) {
          body += `
            <div class="card">
              <div class="card-title"><span>🍛 ${f.name}</span><span class="tag gold">${f.price} TL</span></div>
              <div class="card-meta">${f.description}<br/><b>Etki:</b> +${f.energy} Enerji, +${f.hunger} Tokluk</div>
              <button class="kv-btn primary" data-buy-food="${f.id}:1">Sipariş Ver & Ye</button>
            </div>
          `;
        }
        body += `</div>`;
        break;
      }

      case 'street_vendor': {
        const isNight = s.timeMinutes >= 15 * 60;
        title = isNight ? '🌭 Sokakçı Memo: Kokoreç & Tost Tezgahı' : '🥨 Sokakçı Memo: Sıcak Simit & Poğaça';
        const items = FOODS.filter((f) =>
          isNight ? f.source === 'street_night' : f.source === 'street_morning'
        );
        body += `<div class="grid-cards">`;
        for (const f of items) {
          body += `
            <div class="card">
              <div class="card-title"><span>${f.name}</span><span class="tag gold">${f.price} TL</span></div>
              <div class="card-meta">${f.description}<br/><b>Etki:</b> +${f.energy} Enerji, +${f.hunger} Tokluk</div>
              <button class="kv-btn primary" data-buy-food="${f.id}:1">Hemen Al & Ye</button>
            </div>
          `;
        }
        body += `</div>`;
        break;
      }

      case 'fuel_pump': {
        title = `⛽ KoçPetrol Benzin İstasyonu (Litre: ${s.fuelPricePerLiter} TL)`;
        body += `<div class="grid-cards">`;
        for (const v of s.vehicles) {
          if (v.isHeritage && (v.heritageStage ?? 0) < 5) continue;
          const missing = Math.max(0, v.maxFuel - v.fuel);
          const fullCost = Math.round(missing * s.fuelPricePerLiter);
          body += `
            <div class="card">
              <div class="card-title"><span>🚗 ${v.name}</span><span class="tag blue">${v.fuel.toFixed(1)}/${v.maxFuel} L</span></div>
              <div class="bar-wrap"><div class="bar-fill bar-fuel" style="width:${Math.round((v.fuel / v.maxFuel) * 100)}%"></div></div>
              <div style="display:flex; gap:6px; margin-top:4px;">
                <button class="kv-btn" data-refuel="${v.uid}:10">+10L (${10 * s.fuelPricePerLiter} TL)</button>
                <button class="kv-btn primary" data-refuel="${v.uid}:999">Fullet (${fullCost} TL)</button>
              </div>
            </div>
          `;
        }
        body += `</div>`;
        break;
      }

      case 'used_car_market': {
        title = '🚗 KoçVadisi İkinci El Oto Pazarı';
        tabs = [
          { id: 'tab1', label: `Satılık Araçlar (${s.usedMarket.length})` },
          { id: 'tab2', label: 'Araçlarım & Satış İlanları' },
          { id: 'tab3', label: '📈 Piyasa Talep Raporu' },
        ];
        if (this.modalTab === 'tab1') {
          body += `<div class="card-meta" style="margin-bottom:8px;">
            Ucuz hasarlı araçları alıp tamir ederek yüksek fiyata satabilirsin. <b>Dikkat:</b> Talebi düşük araçlara para bağlarsan elinde kalabilir!
          </div><div class="grid-cards">`;
          for (const u of s.usedMarket) {
            const dInfo = getDemandLabel(s.carDemand[u.category]);
            body += `
              <div class="card">
                <div class="card-title"><span>${u.name}</span><span class="tag gold">${u.price.toLocaleString('tr-TR')} TL</span></div>
                <div class="card-meta">
                  <b>Sınıf:</b> ${CAR_CATEGORY_LABELS[u.category]} (<span style="color:${dInfo.color}; font-weight:bold;">${dInfo.text}</span>)<br/>
                  <b>Kondisyon:</b> %${u.condition} • <b>KM:</b> ${u.km.toLocaleString('tr-TR')}<br/>
                  <i>"${u.sellerNote}"</i>${u.hiddenIssue ? `<br/><span style="color:#b5362c;">⚠ Kusur: ${u.hiddenIssue}</span>` : ''}
                </div>
                <button class="kv-btn primary" data-buy-used="${u.id}">Satın Al (${u.price.toLocaleString('tr-TR')} TL)</button>
              </div>
            `;
          }
          body += `</div>`;
        } else if (this.modalTab === 'tab2') {
          body += this.renderMyCarsTradingBody(s);
        } else {
          body += this.renderMarketDemandReport(s);
        }
        break;
      }

      case 'inventory': {
        title = '🎒 Çanta, Stoklar & Araç Garajım';
        tabs = [
          { id: 'parts', label: '🔩 Yedek Parçalar' },
          { id: 'food', label: '🥪 Yiyecekler' },
          { id: 'cars', label: `🚗 Araçlarım (${s.vehicles.length})` },
        ];
        if (this.modalTab === 'parts' || this.modalTab === 'tab1') {
          body += `<div class="grid-cards">`;
          for (const p of PARTS) {
            const qty = s.parts[p.id] || 0;
            if (qty <= 0) continue;
            body += `<div class="card"><div class="card-title"><span>${p.name}</span><span class="tag blue">x${qty}</span></div></div>`;
          }
          if (Object.values(s.parts).every((v) => !v)) {
            body += `<div class="card">Hiç yedek parçan yok. Telefon (P) veya dükkan PC’sinden sipariş verebilirsin.</div>`;
          }
          body += `</div>`;
          if (s.pendingOrders.length > 0) {
            body += `<h4 style="margin:12px 0 6px;">🚚 Yoldaki Kargolar (${s.pendingOrders.length})</h4>`;
            for (const o of s.pendingOrders) {
              body += `<div class="card-meta">• ${o.qty}x ${PART_MAP[o.partId]?.name} — Tahmini Varış: ${formatTime(o.arrivalMinute)}</div>`;
            }
          }
        } else if (this.modalTab === 'food') {
          body += this.renderPantryList(s);
        } else {
          body += this.renderMyCarsTradingBody(s);
        }
        break;
      }

      case 'rival_prices_hasan':
      case 'rival_prices_simsek': {
        const isHasan = this.activeModal === 'rival_prices_hasan';
        title = isHasan ? '📋 Usta Hasan Oto - Fiyat Listesi' : '📋 Şimşek Servis - Fiyat Listesi';
        const map = isHasan ? s.rivalPrices.hasan : s.rivalPrices.simsek;
        body += `<div class="card-meta" style="margin-bottom:8px;">Rakibinin güncel fiyatları ile kendi fiyatlarını kıyasla:</div>`;
        for (const svc of getUnlockedServices(s)) {
          const rp = map[svc.id] ?? svc.marketPrice;
          const mp = s.servicePrices[svc.id] ?? svc.marketPrice;
          body += `<div class="price-row">
            <b>${svc.name}</b>
            <span>Rakip: <b>${rp} TL</b></span>
            <span>Senin Fiyatın: <b>${mp} TL</b></span>
            <span style="color:${mp <= rp ? '#236e2f' : '#b82925'}; font-weight:bold;">${mp <= rp ? 'Daha Ucuz ✓' : 'Daha Pahalı'}</span>
          </div>`;
        }
        break;
      }

      case 'daily_report': {
        const r = s.lastReport;
        title = r ? `🌙 Gün Sonu Bilançosu (Yıl ${r.year} • ${SEASON_INFO[r.season].name} ${r.day})` : '🌙 Gün Sonu';
        if (r) {
          const bizIn = r.incomeBusinesses ?? 0;
          const totalIn = r.incomeJobs + r.incomeSales + r.incomeRaces + Math.max(0, bizIn);
          const totalOut = r.expenseParts + r.expenseRent + r.expenseApprentices + r.expenseFoodFuel + (r.passedOut ? 150 : 0) + Math.max(0, -bizIn);
          const net = totalIn - totalOut;
          body = `
            <div class="card">
              ${r.passedOut ? `<div class="tag red" style="margin-bottom:6px;">⚠ Gece yorgunluktan bayıldın! (-150 TL eve nakil masrafı & düşük enerji)</div>` : ''}
              <div class="hud-row"><span>🔧 Tamir Gelirleri (${r.jobsCompleted} iş):</span><span style="color:#236e2f">+${r.incomeJobs.toLocaleString('tr-TR')} TL</span></div>
              <div class="hud-row"><span>🚗 Araç & Hurda Satış Geliri:</span><span style="color:#236e2f">+${r.incomeSales.toLocaleString('tr-TR')} TL</span></div>
              <div class="hud-row"><span>🏁 Gece Yarışı Ödülleri:</span><span style="color:#236e2f">+${r.incomeRaces.toLocaleString('tr-TR')} TL</span></div>
              ${bizIn !== 0 ? `<div class="hud-row"><span>🏢 Ek İşletmeler Net Geliri:</span><span style="color:${bizIn >= 0 ? '#236e2f' : '#b82925'}">${bizIn >= 0 ? '+' : ''}${bizIn.toLocaleString('tr-TR')} TL</span></div>` : ''}
              <hr/>
              <div class="hud-row"><span>📦 Parça Giderleri:</span><span style="color:#b82925">-${r.expenseParts.toLocaleString('tr-TR')} TL</span></div>
              <div class="hud-row"><span>🏪 Dükkan Kira & Elektrik:</span><span style="color:#b82925">-${r.expenseRent.toLocaleString('tr-TR')} TL</span></div>
              <div class="hud-row"><span>👷 Çırak Maaş & Yemek:</span><span style="color:#b82925">-${r.expenseApprentices.toLocaleString('tr-TR')} TL</span></div>
              <div class="hud-row"><span>🍽 Yemek & ⛽ Benzin:</span><span style="color:#b82925">-${r.expenseFoodFuel.toLocaleString('tr-TR')} TL</span></div>
              <hr/>
              <div class="hud-row" style="font-size:15px;">
                <span>NET GÜNLÜK KÂR / ZARAR:</span>
                <span style="color:${net >= 0 ? '#236e2f' : '#b82925'}">${net >= 0 ? '+' : ''}${net.toLocaleString('tr-TR')} TL</span>
              </div>
              <div style="margin-top:10px; text-align:right;">
                <button class="kv-btn primary" id="btn-close-report">☀ Yeni Güne Başla!</button>
              </div>
            </div>
          `;
        }
        break;
      }

      // === YENİ FİZİKSEL MAĞAZALAR, BERBER, MODİFİYE, HURDACI, İŞLETME & KARGO ===
      case 'barber_shop': {
        title = '💈 Berber Salih — Saç & Sakal Tasarımı';
        const app = s.appearance;
        body += `<div class="card-meta" style="margin-bottom:8px;">Saç stilini, rengini ve sakalını değiştir — karakterin haritada anında güncellenir!</div>`;
        body += `<h4 style="margin:6px 0;">✂️ Saç Modelleri</h4><div class="grid-cards">`;
        for (const h of BARBER_HAIR_STYLES) {
          body += `<div class="card"><div class="card-title"><span>${h.name}</span><span class="tag gold">${h.price} TL</span></div>
            <button class="kv-btn ${app?.hairStyle === h.id ? '' : 'primary'}" data-barber-hair="${h.id}">${app?.hairStyle === h.id ? '✓ Aktif' : 'Kestir'}</button></div>`;
        }
        body += `</div><h4 style="margin:10px 0 6px;">🎨 Saç Boyası (140 TL)</h4><div style="display:flex; flex-wrap:wrap; gap:6px; margin-bottom:10px;">`;
        for (const c of BARBER_HAIR_COLORS) {
          body += `<button class="kv-btn" data-barber-color="${c.color}" style="border-left:14px solid ${c.color};">${c.name}</button>`;
        }
        body += `</div><h4 style="margin:6px 0;">🧔 Sakal & Bıyık</h4><div class="grid-cards">`;
        for (const b of BARBER_BEARD_STYLES) {
          body += `<div class="card"><div class="card-title"><span>${b.name}</span><span class="tag gold">${b.price} TL</span></div>
            <button class="kv-btn ${app?.beardStyle === b.id ? '' : 'primary'}" data-barber-beard="${b.id}">${app?.beardStyle === b.id ? '✓ Aktif' : 'Uygula'}</button></div>`;
        }
        body += `</div>`;
        break;
      }

      case 'clothes_shop': {
        title = '👕 Modacı Seda — Kıyafet Butiği';
        body += `<div class="grid-cards">`;
        for (const c of CLOTHES_CATALOG) {
          const owned = (s.ownedClothes || []).includes(c.id);
          body += `<div class="card">
            <div class="card-title"><span>${c.name}</span><span class="tag ${owned ? 'green' : 'gold'}">${owned ? 'DOLABINDA' : `${c.price} TL`}</span></div>
            <div class="card-meta">${c.desc}</div>
            <button class="kv-btn primary" data-buy-clothes="${c.id}">${owned ? '👕 Giy' : `Satın Al & Giy (${c.price} TL)`}</button>
          </div>`;
        }
        body += `</div>`;
        break;
      }

      case 'shoes_shop': {
        title = '👟 Koç Kundura & Spor Ayakkabı';
        body += `<div class="card-meta" style="margin-bottom:8px;">Kaliteli ayakkabılar yürüme hızını kalıcı olarak artırır!</div><div class="grid-cards">`;
        for (const sh of SHOES_CATALOG) {
          const owned = (s.ownedShoes || []).includes(sh.id);
          body += `<div class="card">
            <div class="card-title"><span>${sh.name}</span><span class="tag ${owned ? 'green' : 'gold'}">${owned ? 'DOLABINDA' : `${sh.price} TL`}</span></div>
            <div class="card-meta">${sh.desc}</div>
            <button class="kv-btn primary" data-buy-shoe="${sh.id}">${owned ? '👟 Giy' : `Satın Al & Giy (${sh.price} TL)`}</button>
          </div>`;
        }
        body += `</div>`;
        break;
      }

      case 'furniture_store': {
        title = '🛋 KoçVadisi Mobilya & Dükkan Ekipmanı Mağazası';
        body += `<div class="card-meta" style="margin-bottom:8px;">
          <b>Mağaza Teslimat Kuralı:</b> Taşınabilir ürünler <b>ANINDA</b>, ağır mobilyalar <b>YARIN SABAH</b> kapına kargo kutusuyla gelir! (Online sipariş 2 gün sürer!)
        </div><div class="grid-cards">`;
        for (const item of HOME_ITEMS.filter((i) => i.kind === 'decor')) {
          const owned = (s.ownedHomeItems || []).includes(item.id);
          body += `<div class="card">
            <div class="card-title"><span>🏠 ${item.name}</span><span class="tag ${owned ? 'green' : 'gold'}">${owned ? 'SENDE' : `${item.price} TL`}</span></div>
            <div class="card-meta">${item.description}<br/><b>Teslimat:</b> ${item.isHeavy ? '📦 Yarın Sabah Kargo' : '🛍 Anında Al'}</div>
            <button class="kv-btn primary" ${owned ? 'disabled' : ''} data-buy-home-store="${item.id}">${owned ? '✓ Sende' : 'Mağazadan Al'}</button>
          </div>`;
        }
        for (const f of FURNITURE) {
          const owned = s.ownedFurniture.includes(f.id);
          body += `<div class="card">
            <div class="card-title"><span>🔧 ${f.name}</span><span class="tag ${owned ? 'green' : 'gold'}">${owned ? 'KURULU' : `${f.price} TL`}</span></div>
            <div class="card-meta">${f.description} (Sv.${f.minLevel})<br/><b>Teslimat:</b> ${f.slot === 'computer' || f.slot === 'decor' ? '🛍 Anında Al' : '📦 Yarın Sabah Kargo'}</div>
            <button class="kv-btn primary" ${owned || s.level < f.minLevel ? 'disabled' : ''} data-buy-furn-store="${f.id}">${owned ? '✓ Kurulu' : s.level < f.minLevel ? `🔒 Sv.${f.minLevel}` : 'Mağazadan Al'}</button>
          </div>`;
        }
        body += `</div>`;
        break;
      }

      case 'appliances_store': {
        title = '🍳 Beyaz Eşya & Mutfak Mağazası';
        body += `<div class="card-meta" style="margin-bottom:8px;">Taşınabilir küçük mutfak aletlerini (Tost/Kahve Makinesi) <b>HEMEN</b> alıp götür! Ankastre Fırın gibi büyük beyaz eşyalar <b>yarın sabah kargo</b> ile kapına gelir!</div><div class="grid-cards">`;
        for (const item of HOME_ITEMS.filter((i) => i.kind === 'appliance')) {
          const owned = (s.ownedHomeItems || []).includes(item.id);
          body += `<div class="card">
            <div class="card-title"><span>${item.name}</span><span class="tag ${owned ? 'green' : 'gold'}">${owned ? 'EVDE' : `${item.price} TL`}</span></div>
            <div class="card-meta">${item.description}<br/><b>Teslimat:</b> ${item.isHeavy ? '📦 Yarın Sabah Kargo' : '🛍 Anında Götür!'}</div>
            <button class="kv-btn primary" ${owned ? 'disabled' : ''} data-buy-home-store="${item.id}">${owned ? '✓ Evde Kurulu' : 'Mağazadan Al'}</button>
          </div>`;
        }
        body += `</div>`;
        break;
      }

      case 'parts_store': {
        title = '🔩 Parçacı Tarık — Anında Yedek Parça & Hurda Alımı';
        tabs = [
          { id: 'tab1', label: '⚡ Sıfır Parça Al (ANINDA!)' },
          { id: 'tab2', label: `♻️ Çıkma Parçalarını Sat (${(s.usedParts || []).length})` },
        ];
        if (this.modalTab === 'tab1') {
          body += `<div class="card-meta" style="margin-bottom:8px;">Kendin geldiğin için kurye ücreti ve bekleme süresi <b>SIFIR!</b> Anında çantana eklenir.</div><div class="grid-cards">`;
          for (const p of PARTS) {
            body += `<div class="card">
              <div class="card-title"><span>${p.name}</span><span class="tag green">${p.basePrice} TL</span></div>
              <div class="card-meta">Stoğun: <b>${s.parts[p.id] || 0}</b></div>
              <div style="display:flex; gap:6px;">
                <button class="kv-btn primary" style="flex:1;" data-store-part="${p.id}:1">+1 Al (Anında)</button>
                <button class="kv-btn" data-store-part="${p.id}:3">+3 Al</button>
              </div>
            </div>`;
          }
          body += `</div>`;
        } else {
          body += this.renderSellUsedPartsBody(s, 1.05);
        }
        break;
      }

      case 'junk_dealer': {
        title = '♻️ Hurdacı Rıza — Çıkma Parça Pazarı';
        tabs = [
          { id: 'tab1', label: `🛠 Satılık Çıkma Parçalar (${(s.junkDealerStock || []).length})` },
          { id: 'tab2', label: `💰 Bulduğun Parçaları Sat (${(s.usedParts || []).length})` },
        ];
        if (this.modalTab === 'tab1') {
          body += `<div class="card-meta" style="margin-bottom:8px;">Kondisyonlar her gün değişir! Ucuz çıkma parçalarla ev garajında araç tamir edebilirsin.</div><div class="grid-cards">`;
          for (const item of s.junkDealerStock || []) {
            body += `<div class="card">
              <div class="card-title"><span>${PART_MAP[item.partId]?.name ?? item.partId}</span><span class="tag gold">${item.price} TL</span></div>
              <div class="card-meta">Kondisyon: <b style="color:${item.condition > 65 ? '#236e2f' : '#b85c14'}">%${item.condition}</b></div>
              <button class="kv-btn primary" data-buy-junk="${item.id}">Satın Al (${item.price} TL)</button>
            </div>`;
          }
          body += `</div>`;
        } else {
          body += this.renderSellUsedPartsBody(s, 0.92);
        }
        break;
      }

      case 'tuner_paint':
      case 'tuner_body':
      case 'tuner_neon':
      case 'tuner_engine': {
        const mapKind = {
          tuner_paint: { kind: 'paint' as const, title: '🎨 90s/2000s Boya & Yarış Şeridi Atölyesi' },
          tuner_body: { kind: 'body' as const, title: '🛡 Kaporta, Widebody & Karbon Kanat Atölyesi' },
          tuner_neon: { kind: 'neon' as const, title: '💡 Underground Alt Neon, Xenon & Ses Sistemi' },
          tuner_engine: { kind: 'engine' as const, title: '🔥 Turbo Kaan — Twin-Turbo, Coilover & NOS' },
        }[this.activeModal];
        title = mapKind.title;
        body = this.renderTunerShopBody(s, mapKind.kind);
        break;
      }

      case 'business_slot': {
        title = '🏢 Ticari Emlak & İşletme Yönetimi';
        body = this.renderBusinessManagerBody(s, this.selectedBusinessSlotId);
        break;
      }

      case 'cargo_box': {
        title = '📦 Gelen Kargo Kutuların';
        const delivered = (s.cargoBoxes || []).filter((b) => b.delivered && !b.opened);
        const inTransit = (s.cargoBoxes || []).filter((b) => !b.delivered && !b.opened);
        body += `<div class="card-meta" style="margin-bottom:8px;">
          Kargoları <b>Ev İçi, Garaj veya Dükkanında</b> istediğin noktada durup açabilir, sonra <b>B tuşu (Yerleştirme Modu)</b> ile istediğin yere taşıyabilirsin!
        </div>`;
        if (delivered.length === 0) {
          body += `<div class="card">Şu an açılmayı bekleyen teslim edilmiş kargo kutun yok.</div>`;
        } else {
          body += `<div class="grid-cards">`;
          for (const b of delivered) {
            body += `<div class="card">
              <div class="card-title"><span>📦 ${b.name}</span><span class="tag green">TESLİM EDİLDİ</span></div>
              <div class="card-meta">Şu an bulunduğun oda: <b>${SCENES[s.currentScene].name}</b></div>
              <button class="kv-btn primary" data-open-cargo="${b.id}">📦 Kargoyu Burada Aç & Yerleştir</button>
            </div>`;
          }
          body += `</div>`;
        }
        if (inTransit.length > 0) {
          body += `<h4 style="margin:12px 0 6px;">🚚 Yoldaki Kargolar (${inTransit.length})</h4>`;
          for (const b of inTransit) {
            const left = Math.max(1, b.arrivalDay - s.totalDays);
            body += `<div class="card-meta">• <b>${b.name}</b> — Kalan süre: <b>${left} gün</b> (${b.source === 'online' ? 'Online 2 Gün Kargo' : 'Mağaza Ertesi Sabah Kargo'})</div>`;
          }
        }
        break;
      }
    }

    this.modalEl.innerHTML = `
      <div class="modal-backdrop" id="modal-bg">
        <div class="kv-box modal-window">
          <div class="modal-header">
            <h2>${title}</h2>
            <button class="kv-btn danger" id="modal-close">✕</button>
          </div>
          ${
            tabs.length > 0
              ? `<div class="modal-tabs">${tabs
                  .map(
                    (t) =>
                      `<button class="modal-tab ${this.modalTab === t.id ? 'active' : ''}" data-tab="${t.id}">${t.label}</button>`
                  )
                  .join('')}</div>`
              : ''
          }
          <div class="modal-body">${body}</div>
        </div>
      </div>
    `;

    this.bindModalEvents();
  }

  private renderPartsOrderBody(s: GameState, viaPC: boolean): string {
    const bonuses = getShopBonuses(s);
    const info = bonuses.instantDelivery
      ? '⚡ Pro Laptop aktif: %12 toptan indirim ve ANINDA teslimat!'
      : viaPC || bonuses.unlocksOnlinePC
      ? '💻 PC aktif: %5 indirimli ve hızlı kargo!'
      : '📱 Telefondan sipariş: +%15 kurye ücreti ve 75 dk kargo süresi. (Dükkana PC alınca ucuzlar!)';

    let html = `<div class="card-meta" style="margin-bottom:8px;">${info}<br/><b>İpucu:</b> Parçacı Tarık’a kendin gidersen <b>ANINDA</b>, çırağını gönderirsen <b>~15 dk</b> içinde gelir!</div><div class="grid-cards">`;
    for (const p of PARTS) {
      const price = getEffectivePartPrice(s, p.id, viaPC);
      html += `
        <div class="card">
          <div class="card-title"><span>${p.name}</span><span class="tag gold">${price} TL</span></div>
          <div class="card-meta">Stok: <b>${s.parts[p.id] || 0}</b></div>
          <div style="display:flex; gap:4px; flex-wrap:wrap;">
            <button class="kv-btn primary" style="flex:1;" data-order-part="${p.id}:1:${viaPC ? 1 : 0}">+1 Kargo</button>
            <button class="kv-btn" data-order-part="${p.id}:3:${viaPC ? 1 : 0}">+3</button>
            ${
              s.apprentices.length > 0
                ? `<button class="kv-btn warn" data-apprentice-part="${p.id}:1" title="Çırağı Parçacıya Gönder (~15 dk)">🏃 Çırak</button>`
                : ''
            }
          </div>
        </div>
      `;
    }
    html += `</div>`;
    return html;
  }

  private renderSellUsedPartsBody(s: GameState, mult: number): string {
    const list = s.usedParts || [];
    if (list.length === 0) {
      return `<div class="card">Elinde çıkma parça yok! Hurdalık Bölgesi’ne gidip her gün 3 rastgele çıkma parça sökebilirsin.</div>`;
    }
    let html = `<div class="grid-cards">`;
    for (const u of list) {
      const base = PART_MAP[u.partId]?.basePrice ?? 300;
      const payout = Math.max(30, Math.round((base * (0.2 + (u.condition / 100) * 0.55) * mult) / 5) * 5);
      html += `<div class="card">
        <div class="card-title"><span>♻️ ${PART_MAP[u.partId]?.name ?? u.partId}</span><span class="tag green">+${payout} TL</span></div>
        <div class="card-meta">Kondisyon: <b>%${u.condition}</b></div>
        <button class="kv-btn primary" data-sell-used="${u.uid}:${mult}">Sat (+${payout} TL)</button>
      </div>`;
    }
    html += `</div>`;
    return html;
  }

  private renderTunerShopBody(s: GameState, kind: 'paint' | 'body' | 'neon' | 'engine'): string {
    const cars = s.vehicles.filter((v) => v.category !== 'scooter' && (!v.isHeritage || (v.heritageStage ?? 0) >= 5));
    if (cars.length === 0) {
      return `<div class="card">Modifiye edilecek çalışır bir araban yok! Doğan SLX’i restore et veya Oto Pazarından / OtoNet’ten bir 90s/2000s Tuner aracı al!</div>`;
    }
    if (!this.selectedTunerVehicleUid || !cars.some((c) => c.uid === this.selectedTunerVehicleUid)) {
      this.selectedTunerVehicleUid = cars[0].uid;
    }
    const veh = cars.find((c) => c.uid === this.selectedTunerVehicleUid)!;
    let html = `<div style="display:flex; gap:6px; flex-wrap:wrap; margin-bottom:10px;">
      ${cars.map((c) => `<button class="kv-btn ${c.uid === veh.uid ? 'primary' : ''}" data-pick-tuner-car="${c.uid}">🚗 ${c.name}</button>`).join('')}
    </div>
    <div class="card-meta" style="margin-bottom:8px;">Seçili Araç: <b>${veh.name}</b> • Hız: ${veh.maxSpeed} • Yol Tutuş: ${veh.handling} • Modifiyeler: ${veh.mods.length > 0 ? veh.mods.join(', ') : 'Stok'}</div>
    <div class="grid-cards">`;

    if (kind === 'paint') {
      for (const item of TUNER_PAINT_CATALOG) {
        html += `<div class="card">
          <div class="card-title"><span style="border-left:12px solid ${item.color}; padding-left:6px;">${item.name}</span><span class="tag gold">${item.price} TL</span></div>
          <div class="card-meta">${item.desc}</div>
          <button class="kv-btn primary" data-tuner-apply="paint:${veh.uid}:${item.id}">🎨 Boya Uygula</button>
        </div>`;
      }
    } else if (kind === 'body') {
      for (const item of TUNER_BODY_CATALOG) {
        html += `<div class="card">
          <div class="card-title"><span>${item.name}</span><span class="tag gold">${item.price} TL</span></div>
          <div class="card-meta">${item.desc} (+${item.handlingBonus} yol tutuş)</div>
          <button class="kv-btn primary" data-tuner-apply="body:${veh.uid}:${item.id}">🛡 Tak</button>
        </div>`;
      }
    } else if (kind === 'neon') {
      for (const item of TUNER_NEON_CATALOG) {
        html += `<div class="card">
          <div class="card-title"><span>${item.name}</span><span class="tag gold">${item.price} TL</span></div>
          <div class="card-meta">${item.desc}</div>
          <button class="kv-btn primary" data-tuner-apply="neon:${veh.uid}:${item.id}">💡 Monte Et</button>
        </div>`;
      }
    } else {
      for (const item of TUNER_ENGINE_CATALOG) {
        const installed = Boolean(veh.tunerMods?.[item.key]);
        html += `<div class="card">
          <div class="card-title"><span>${item.name}</span><span class="tag ${installed ? 'green' : 'gold'}">${installed ? 'TAKILI' : `${item.price} TL`}</span></div>
          <div class="card-meta">${item.desc} (+${item.speed} Hız)</div>
          <button class="kv-btn primary" ${installed ? 'disabled' : ''} data-tuner-apply="engine:${veh.uid}:${item.id}">${installed ? '✓ Takılı' : '🔥 Kur'}</button>
        </div>`;
      }
    }
    html += `</div>`;
    return html;
  }

  private renderBusinessManagerBody(s: GameState, filterSlotId: string | null): string {
    const all = s.businesses || [];
    const slots = filterSlotId ? all.filter((b) => b.id === filterSlotId) : all;
    const districtLabels = {
      town_center: 'Kasaba Merkezi',
      industrial_zone: 'Sanayi Bölgesi',
      valley_highway: 'Vadi Yolu',
    };
    let html = `<div class="card-meta" style="margin-bottom:8px;">
      Boş kalan dükkanların kirası her gün düşer! Açacağın işletmenin <b>konumuyla uyumlu</b> olmasına dikkat et (ör. Kasabada Oto Elektrik tutmaz!).
    </div>`;
    for (const slot of slots) {
      const statusTag =
        slot.status === 'vacant'
          ? `<span class="tag green">BOŞ / KİRALIK (${slot.daysVacant} gündür boş)</span>`
          : slot.status === 'ai_open'
          ? `<span class="tag">ESNAF İŞLETİYOR (${slot.aiName})</span>`
          : slot.status === 'player_owned'
          ? `<span class="tag blue">SENİN MÜLKÜN</span>`
          : `<span class="tag gold">KİRALADIN (${slot.dailyRent} TL/gün)</span>`;

      html += `<div class="card" style="margin-bottom:10px;">
        <div class="card-title"><span>🏢 ${slot.name} (${districtLabels[slot.district]})</span>${statusTag}</div>`;

      if (slot.status === 'ai_open') {
        html += `<div class="card-meta">Şu an başka bir esnaf işletiyor. İş yapamazsa kapatıp gider ve kiralığa düşer!</div>`;
      } else if (slot.status === 'vacant') {
        html += `<div class="card-meta">Güncel Günlük Kira: <b>${slot.dailyRent} TL</b> (Taban: ${slot.baseRent} TL) • Satın Alma: <b>${slot.buyPrice.toLocaleString('tr-TR')} TL</b><br/>Açmak istediğin işletme türünü seç:</div>
        <div class="grid-cards">`;
        for (const [bType, info] of Object.entries(BUSINESS_TYPE_INFO)) {
          const syn = info.synergy[slot.district];
          const synText = syn >= 1.2 ? '🔥 MÜKEMMEL KONUM' : syn >= 0.8 ? '👍 Orta Uyum' : '⚠ ZAYIF KONUM (Az Müşteri!)';
          const synCol = syn >= 1.2 ? '#236e2f' : syn >= 0.8 ? '#b87e1a' : '#b82925';
          const rentUpfront = slot.dailyRent * 3 + info.setupCost;
          const buyUpfront = slot.buyPrice + info.setupCost;
          html += `<div class="card" style="background:#fffaf0;">
            <div class="card-title"><span>${info.name}</span><span style="font-size:10px; color:${synCol};">${synText}</span></div>
            <div class="card-meta">${info.desc}</div>
            <div style="display:flex; gap:5px;">
              <button class="kv-btn primary" style="flex:1;" data-open-biz="${slot.id}:${bType}:rent">Kirala (${rentUpfront.toLocaleString('tr-TR')}₺)</button>
              <button class="kv-btn warn" data-open-biz="${slot.id}:${bType}:buy">Satın Al (${buyUpfront.toLocaleString('tr-TR')}₺)</button>
            </div>
          </div>`;
        }
        html += `</div>`;
      } else {
        const info = slot.businessType ? BUSINESS_TYPE_INFO[slot.businessType] : null;
        const syn = info ? info.synergy[slot.district] : 1;
        html += `<div class="card-meta">
          <b>İşletme:</b> ${info?.name ?? '-'} • <b>Konum Uyumu:</b> %${Math.round(syn * 100)}<br/>
          <b>Son Günlük Net:</b> <b style="color:${(slot.lastDailyProfit ?? 0) >= 0 ? '#236e2f' : '#b82925'}">${slot.lastDailyProfit !== undefined ? `${slot.lastDailyProfit >= 0 ? '+' : ''}${slot.lastDailyProfit} TL` : 'Yarın hesaplanacak'}</b>
        </div>
        <button class="kv-btn danger" data-close-biz="${slot.id}">${slot.status === 'player_owned' ? 'Mülkü Sat & Kapat' : 'Kirayı Feshet'}</button>`;
      }
      html += `</div>`;
    }
    return html;
  }

  private renderApprenticeBody(s: GameState): string {
    let html = `<div class="card-meta" style="margin-bottom:8px;">
      Çıraklar tamirlerini hızlandırır ve müşteri kapasiteni artırır. <b>Zeka</b> hızlı seviye atlamasını, <b>Zanaat</b> müşteri bahşişini, <b>Hız</b> iş süresini etkiler. Günlük maaş ve yeme-içme masrafları her gece kesilir!
    </div>`;
    if (s.apprentices.length > 0) {
      html += `<h4 style="margin:6px 0;">Çalışan Çırakların (${s.apprentices.length}/2)</h4><div class="grid-cards" style="margin-bottom:12px;">`;
      for (const a of s.apprentices) {
        html += `
          <div class="card">
            <div class="card-title"><span>👷 ${a.name}</span><span class="tag blue">Sv.${a.level}</span></div>
            <div class="card-meta">
              🧠 Zeka: <b>${a.intelligence}</b> • 🛠 Zanaat: <b>${a.craft}</b> • ⚡ Hız: <b>${a.speed}</b><br/>
              Günlük Masraf: <b>${a.dailyWage + a.dailyFoodCost} TL</b> (${a.dailyWage} maaş + ${a.dailyFoodCost} yemek)<br/>
              XP: ${a.xp}/${85 * a.level}
            </div>
            <button class="kv-btn danger" data-fire-app="${a.id}">İşten Çıkar</button>
          </div>
        `;
      }
      html += `</div>`;
    }

    html += `<h4 style="margin:6px 0;">İşe Alınabilir Adaylar</h4><div class="grid-cards">`;
    for (const tpl of APPRENTICE_POOL) {
      const hired = s.apprentices.some((a) => a.id === tpl.id);
      html += `
        <div class="card">
          <div class="card-title"><span>${tpl.name}</span><span class="tag gold">${tpl.hireFee} TL</span></div>
          <div class="card-meta">
            ${tpl.bio}<br/>
            🧠 Zeka: <b>${tpl.intelligence}</b> • 🛠 Zanaat: <b>${tpl.craft}</b> • ⚡ Hız: <b>${tpl.speed}</b><br/>
            Günlük Gider: <b>${tpl.dailyWage + tpl.dailyFoodCost} TL</b>
          </div>
          <button class="kv-btn primary" ${hired ? 'disabled' : ''} data-hire-app="${tpl.id}">
            ${hired ? '✓ Dükkanında Çalışıyor' : `İşe Al (${tpl.hireFee} TL)`}
          </button>
        </div>
      `;
    }
    html += `</div>`;
    return html;
  }

  private renderOwnedVehicleRepairList(s: GameState): string {
    let html = `<div class="grid-cards">`;
    for (const v of s.vehicles) {
      const lockedHeritage = v.isHeritage && (v.heritageStage ?? 0) < 5;
      html += `
        <div class="card">
          <div class="card-title"><span>🚗 ${v.name}</span><span class="tag ${v.condition > 75 ? 'green' : 'red'}">%${Math.round(v.condition)}</span></div>
          <div class="card-meta">
            Benzin: ${v.fuel.toFixed(1)}/${v.maxFuel}L • Hız: ${v.maxSpeed}<br/>
            Modifiye: ${v.mods.length > 0 ? v.mods.join(', ') : 'Yok'}
          </div>
          ${
            lockedHeritage
              ? `<div class="card-meta" style="color:#b5362c;">Önce ev garajında Doğan SLX restorasyonunu Aşama 5’e getir!</div>`
              : `<div style="display:flex; gap:6px; flex-wrap:wrap;">
                   <button class="kv-btn primary" style="flex:1;" data-repair-veh="${v.uid}">🔧 Sıfır Parçayla Onar</button>
                   <button class="kv-btn warn" style="flex:1;" data-mod-veh="${v.uid}">⚡ Modifiye (Sv.5)</button>
                   ${
                     (s.usedParts || []).length > 0
                       ? `<button class="kv-btn" style="width:100%;" data-repair-used="${v.uid}:${s.usedParts![0].uid}">♻️ Çıkma Parçayla Onar (${PART_MAP[s.usedParts![0].partId]?.name} %${s.usedParts![0].condition})</button>`
                       : ''
                   }
                 </div>`
          }
        </div>
      `;
    }
    html += `</div>`;
    return html;
  }

  private renderMyCarsTradingBody(s: GameState): string {
    let html = `<div class="grid-cards">`;
    for (const v of s.vehicles) {
      const fair = estimateCarFairValue(s, v);
      const dInfo = getDemandLabel(s.carDemand[v.category]);
      const lockedHeritage = v.isHeritage && (v.heritageStage ?? 0) < 5;
      html += `
        <div class="card">
          <div class="card-title">
            <span>🚗 ${v.name}</span>
            <span class="tag ${v.forSale ? 'gold' : 'blue'}">${v.forSale ? 'İLANDA' : lockedHeritage ? 'HURDA' : 'GARAJDA'}</span>
          </div>
          <div class="card-meta">
            Kondisyon: <b>%${Math.round(v.condition)}</b> • Benzin: ${v.fuel.toFixed(1)}/${v.maxFuel}L<br/>
            Alış + Masraf: <b>${(v.purchasePrice + v.investedCost).toLocaleString('tr-TR')} TL</b><br/>
            Güncel Piyasa Değeri: <b>~${fair.toLocaleString('tr-TR')} TL</b><br/>
            Talep: <span style="color:${dInfo.color}; font-weight:bold;">${dInfo.text}</span>
          </div>
          ${
            v.pendingOffer
              ? `<div style="background:#e6f5d5; border:2px solid #3f9c4f; padding:6px; border-radius:4px; font-size:11px;">
                   <b>📩 Alıcı Teklifi (${v.pendingOffer.buyerName}):</b> ${v.pendingOffer.amount.toLocaleString('tr-TR')} TL<br/>
                   <i>"${v.pendingOffer.message}"</i>
                   <div style="margin-top:4px;"><button class="kv-btn primary" data-accept-offer="${v.uid}">✓ Teklifi Kabul Et & Sat</button></div>
                 </div>`
              : ''
          }
          <div style="display:flex; gap:6px; flex-wrap:wrap;">
            ${
              !lockedHeritage && !v.forSale
                ? `<button class="kv-btn" data-select-veh="${v.uid}">🔑 Aktif Araç Yap</button>`
                : ''
            }
            ${
              !v.isHeritage && !v.forSale
                ? `<button class="kv-btn warn" data-list-sale="${v.uid}:${Math.round(fair * 1.08)}">🏷 İlan Ver (${Math.round(fair * 1.08).toLocaleString('tr-TR')} TL)</button>`
                : ''
            }
            ${
              v.forSale
                ? `<button class="kv-btn danger" data-unlist-sale="${v.uid}">İlandan Çek</button>`
                : ''
            }
          </div>
        </div>
      `;
    }
    html += `</div>`;
    return html;
  }

  private renderMarketDemandReport(s: GameState): string {
    const cats: CarCategory[] = ['classic', 'economy', 'sedan', 'suv', 'sport', 'commercial', 'tuner'];
    let html = `<div class="card"><div class="card-title"><span>📊 Güncel İkinci El Araç Talebi</span><span class="tag">${SEASON_INFO[s.season].name}</span></div>`;
    for (const c of cats) {
      const m = s.carDemand[c] ?? 1.0;
      const lbl = getDemandLabel(m);
      html += `<div class="hud-row" style="padding:4px 0; border-bottom:1px dashed #c4a87d;">
        <span>${CAR_CATEGORY_LABELS[c]}</span>
        <span style="color:${lbl.color};">${lbl.text} (x${m.toFixed(2)})</span>
      </div>`;
    }
    html += `<div class="card-meta" style="margin-top:6px;">Talep 2 günde bir ve mevsim değişiminde dalgalanır. Çöküşteki bir arabaya çok para harcarsan satmakta zorlanırsın!</div></div>`;
    return html;
  }

  /**
   * GENUINE ANDROID SMARTPHONE OS UI!
   * Status bar (time, 5G, Wi-Fi, battery), Home Screen App Drawer, Native App Views & Android Nav Bar!
   */
  private renderAndroidPhone(s: GameState) {
    const timeStr = formatTime(s.timeMinutes);
    const raceActive = s.timeMinutes >= 21 * 60 && !s.nightRace.completedTonight;
    const offersCount = s.vehicles.filter((v) => v.pendingOffer).length;

    let screenHtml = '';
    if (this.phoneApp === 'home') {
      screenHtml = `
        <div class="android-clock-widget">
          <div class="android-clock-big">${timeStr}</div>
          <div style="font-size:12px; opacity:0.92; margin-top:4px;">
            Yıl ${s.year} • ${SEASON_INFO[s.season].name} ${s.day} • ${s.money.toLocaleString('tr-TR')} TL
          </div>
        </div>
        <div class="android-app-grid">
          <button class="android-app-icon" data-phone-app="parts">
            <div class="android-icon-tile" style="background:linear-gradient(135deg,#e67e22,#d35400);">📦</div>
            ${s.pendingOrders.length > 0 ? `<span class="android-badge">${s.pendingOrders.length}</span>` : ''}
            <span>ParçaSepeti</span>
          </button>
          <button class="android-app-icon" data-phone-app="otonet">
            <div class="android-icon-tile" style="background:linear-gradient(135deg,#2980b9,#1b4f72);">🚘</div>
            ${offersCount > 0 ? `<span class="android-badge">${offersCount}</span>` : ''}
            <span>OtoNet</span>
          </button>
          <button class="android-app-icon" data-phone-app="evmoda">
            <div class="android-icon-tile" style="background:linear-gradient(135deg,#27ae60,#1e8449);">🛋</div>
            <span>EvModa</span>
          </button>
          <button class="android-app-icon" data-phone-app="demand">
            <div class="android-icon-tile" style="background:linear-gradient(135deg,#8e44ad,#5b2c6f);">📈</div>
            <span>Piyasa</span>
          </button>
          <button class="android-app-icon" data-phone-app="race">
            <div class="android-icon-tile" style="background:linear-gradient(135deg,#e74c3c,#922b21);">🏁</div>
            ${raceActive ? `<span class="android-badge">!</span>` : ''}
            <span>GeceYarışı</span>
          </button>
          <button class="android-app-icon" data-phone-app="apprentices">
            <div class="android-icon-tile" style="background:linear-gradient(135deg,#16a085,#117864);">👷</div>
            <span>Sanayiİlan</span>
          </button>
          <button class="android-app-icon" data-phone-app="businesses">
            <div class="android-icon-tile" style="background:linear-gradient(135deg,#c0392b,#78281f);">🏢</div>
            <span>İşletmeler</span>
          </button>
          <button class="android-app-icon" data-phone-app="cargo">
            <div class="android-icon-tile" style="background:linear-gradient(135deg,#d68910,#935116);">📬</div>
            ${(s.cargoBoxes || []).filter((b) => !b.opened).length > 0 ? `<span class="android-badge">${(s.cargoBoxes || []).filter((b) => !b.opened).length}</span>` : ''}
            <span>Kargolarım</span>
          </button>
          <button class="android-app-icon" id="phone-open-map">
            <div class="android-icon-tile" style="background:linear-gradient(135deg,#f39c12,#b9770e);">🗺</div>
            <span>Haritalar</span>
          </button>
          <button class="android-app-icon" data-phone-app="quests">
            <div class="android-icon-tile" style="background:linear-gradient(135deg,#34495e,#212f3c);">📜</div>
            <span>Görevler</span>
          </button>
          <button class="android-app-icon" data-phone-app="settings">
            <div class="android-icon-tile" style="background:linear-gradient(135deg,#7f8c8d,#4d5656);">⚙️</div>
            <span>Ayarlar</span>
          </button>
        </div>
      `;
    } else {
      const appHeaders: Record<string, { title: string; bg: string }> = {
        parts: { title: '📦 ParçaSepeti — Yedek Parça', bg: '#d35400' },
        otonet: { title: '🚘 OtoNet — Sıfır & 90s Tuner', bg: '#1b4f72' },
        evmoda: { title: '🛋 EvModa — Online (2 Gün Kargo)', bg: '#1e8449' },
        demand: { title: '📈 KoçPiyasa — Canlı Talep & Yakıt', bg: '#5b2c6f' },
        race: { title: '🏁 GeceYarışı — Yeraltı Yarış Ağı', bg: '#922b21' },
        apprentices: { title: '👷 Sanayiİlan — Çırak Ekibi', bg: '#117864' },
        businesses: { title: '🏢 KoçEmlak — Kiralık İşletmeler', bg: '#78281f' },
        cargo: { title: '📬 Kargo Takip & Kutularım', bg: '#935116' },
        quests: { title: '📜 KoçVadisi Görev Defteri', bg: '#2c3e50' },
        settings: { title: '⚙️ Ayarlar, Tema & Duvar Kağıdı', bg: '#4d5656' },
      };
      const hdr = appHeaders[this.phoneApp];
      let appContent = '';

      if (this.phoneApp === 'parts') {
        appContent = this.renderPartsOrderBody(s, false);
      } else if (this.phoneApp === 'otonet') {
        appContent = `<div style="font-size:12px; color:#555; margin-bottom:4px;"><b>Sıfır Araç Bayii</b> (Evinin önüne teslim)</div>`;
        for (const m of CAR_MODELS) {
          if (m.category === 'scooter') continue;
          const dInfo = getDemandLabel(s.carDemand[m.category] ?? 1.0);
          appContent += `
            <div class="android-card">
              <div class="card-title"><span>${m.name}</span><span class="tag blue">${m.newPrice.toLocaleString('tr-TR')} TL</span></div>
              <div class="card-meta">${m.description}<br/>Hız: ${m.maxSpeed} • Depo: ${m.maxFuel}L • Talep: <b style="color:${dInfo.color}">${dInfo.text}</b></div>
              <button class="kv-btn primary" data-buy-new="${m.id}">Sipariş Ver</button>
            </div>
          `;
        }
        appContent += `<div style="font-size:12px; color:#555; margin-top:8px;"><b>Garajım & Satılık İlanlarım</b></div>${this.renderMyCarsTradingBody(s)}`;
      } else if (this.phoneApp === 'evmoda') {
        const owned = s.ownedHomeItems || [];
        appContent = `<div style="font-size:12px; color:#444;">Aldığın tost makinesi, fırın, akvaryum ve mobilyalar <b>evinin içine anında yerleştirilir!</b></div>`;
        for (const item of HOME_ITEMS) {
          const has = owned.includes(item.id);
          appContent += `
            <div class="android-card">
              <div class="card-title">
                <span>${item.kind === 'appliance' ? '🍳' : '🛋'} ${item.name}</span>
                <span class="tag ${has ? 'green' : 'gold'}">${has ? 'EVDE KURULU' : `${item.price.toLocaleString('tr-TR')} TL`}</span>
              </div>
              <div class="card-meta">${item.description}</div>
              <button class="kv-btn ${has ? '' : 'primary'}" ${has ? 'disabled' : ''} data-buy-home="${item.id}">
                ${has ? '✓ Evinde Kurulu' : 'Satın Al & Eve Gönder'}
              </button>
            </div>
          `;
        }
      } else if (this.phoneApp === 'demand') {
        appContent = `${this.renderMarketDemandReport(s)}
          <div class="android-card">
            <div class="card-title"><span>⛽ Güncel Akaryakıt</span><span class="tag gold">${s.fuelPricePerLiter} TL / L</span></div>
            <div class="card-meta">KoçPetrol Vadi Yolu üzerinde 24 saat açık.</div>
          </div>`;
      } else if (this.phoneApp === 'race') {
        appContent = `
          <div class="android-card" style="background:#261822; color:#ffefc7; border-color:#ff4757;">
            <div class="card-title"><span>🏁 Bu Geceki Yarış</span><span class="tag red">21:00 - 02:00</span></div>
            <div style="font-size:12px; line-height:1.5;">
              ${
                raceActive
                  ? `<b>AKTİF!</b><br/>Bölge: <b>${SCENES[s.nightRace.scene].name}</b><br/>Parkur: ${s.nightRace.routeName}<br/>Giriş: ${s.nightRace.entryFee} TL • Büyük Ödül: <b>${s.nightRace.prizeMoney} TL</b>`
                  : s.nightRace.completedTonight
                  ? 'Bu gecenin yarışını tamamladın! Yarın gece yeni bir bölgede görüşmek üzere.'
                  : `Yarış saat <b>21:00</b>’de haritanın rastgele bir bölgesinde açılacak. Aracının benzinini ve kondisyonunu hazırla!`
              }
            </div>
          </div>
        `;
      } else if (this.phoneApp === 'apprentices') {
        appContent = this.renderApprenticeBody(s);
      } else if (this.phoneApp === 'businesses') {
        appContent = this.renderBusinessManagerBody(s, null);
      } else if (this.phoneApp === 'cargo') {
        const boxes = (s.cargoBoxes || []).filter((b) => !b.opened);
        appContent = boxes.length === 0
          ? `<div class="android-card">Yolda veya bekleyen kargon yok.</div>`
          : boxes
              .map(
                (b) => `<div class="android-card">
                  <div class="card-title"><span>📦 ${b.name}</span><span class="tag ${b.delivered ? 'green' : 'gold'}">${b.delivered ? 'GELDİ' : `${Math.max(1, b.arrivalDay - s.totalDays)} GÜN`}</span></div>
                  ${b.delivered ? `<button class="kv-btn primary" data-open-cargo="${b.id}">📦 Şu Anki Odada Aç</button>` : ''}
                </div>`
              )
              .join('');
      } else if (this.phoneApp === 'quests') {
        for (const sc of SCENARIOS) {
          const done = s.completedScenarios.includes(sc.id);
          appContent += `
            <div class="android-card">
              <div class="card-title"><span>${sc.title}</span><span class="tag ${done ? 'green' : 'gold'}">${done ? 'TAMAMLANDI' : 'AKTİF'}</span></div>
              <div class="card-meta">${sc.description}</div>
            </div>
          `;
        }
      } else if (this.phoneApp === 'settings') {
        appContent = `
          <div class="android-card">
            <div class="card-title"><span>🎨 Telefon Teması</span></div>
            <div style="display:flex; gap:5px; flex-wrap:wrap;">
              ${(['blue', 'amoled', 'gold', 'tuner'] as PhoneTheme[])
                .map(
                  (t) =>
                    `<button class="kv-btn ${s.phoneTheme === t ? 'primary' : ''}" data-phone-theme="${t}">${t === 'blue' ? 'Klasik' : t === 'amoled' ? 'AMOLED Siyah' : t === 'gold' ? 'Altın' : '90s Tuner'}</button>`
                )
                .join('')}
            </div>
          </div>
          <div class="android-card">
            <div class="card-title"><span>🖼 Arkaplan Duvar Kağıdı</span></div>
            <div style="display:flex; gap:5px; flex-wrap:wrap;">
              ${(['sunset', 'neon', 'forest', 'cyber', 'wood', 'dark'] as PhoneWallpaper[])
                .map(
                  (wp) =>
                    `<button class="kv-btn ${s.phoneWallpaper === wp ? 'primary' : ''}" data-phone-wp="${wp}">${wp === 'sunset' ? 'Gün Batımı' : wp === 'neon' ? 'Neon Gece' : wp === 'forest' ? 'Orman' : wp === 'cyber' ? 'Siber Mavi' : wp === 'wood' ? 'Ahşap' : 'Koyu'}</button>`
                )
                .join('')}
            </div>
          </div>
          <div class="android-card">
            <div class="card-title"><span>💾 Kayıt Yönetimi</span></div>
            <button class="kv-btn primary" id="btn-save-now">💾 Oyunu Şimdi Kaydet</button>
            <button class="kv-btn danger" id="btn-reset-save">🗑 Kaydı Sıfırla</button>
          </div>
          <div class="android-card">
            <div class="card-title"><span>♿ Erişilebilirlik & Ses</span></div>
            <button class="kv-btn" id="btn-toggle-music">🎵 Arka Plan Müziği: ${s.musicMuted ? 'Kapalı' : 'Açık'}</button>
            <button class="kv-btn" id="btn-reduce-motion">🎥 Ekran Sarsıntısı: ${this.cb.isReduceMotion() ? 'Azaltılmış' : 'Normal'}</button>
            <button class="kv-btn" id="btn-toggle-font">🔤 Yüksek Okunabilirlik Yazı Tipi: ${s.highContrastFont ? 'Açık' : 'Kapalı'}</button>
          </div>
        `;
      }

      screenHtml = `
        <div class="android-app-bar" style="background:${hdr.bg};">
          <button class="kv-btn" id="phone-back-btn" style="padding:3px 9px;">◀</button>
          <span>${hdr.title}</span>
          <span style="font-size:11px;">${s.money.toLocaleString('tr-TR')}₺</span>
        </div>
        <div class="android-app-body">${appContent}</div>
      `;
    }

    const themeCls = `theme-${s.phoneTheme ?? 'blue'}`;
    const wpCls = `wp-${s.phoneWallpaper ?? 'sunset'}`;

    this.modalEl.innerHTML = `
      <div class="modal-backdrop" id="modal-bg">
        <div class="android-phone ${themeCls}">
          <div class="android-status">
            <span>${timeStr}</span>
            <div class="android-camera-dot"></div>
            <span>5G 📶 🔋88%</span>
          </div>
          <div class="android-screen ${wpCls} ${this.phoneApp !== 'home' ? 'app-open' : ''}">
            ${screenHtml}
          </div>
          <div class="android-nav">
            <button id="and-nav-back" title="Geri">◁</button>
            <button id="and-nav-home" title="Ana Ekran">○</button>
            <button id="and-nav-close" title="Telefonu Kapat">✕</button>
          </div>
        </div>
      </div>
    `;

    // Bind Android Phone navigation + app actions
    this.modalEl.querySelectorAll<HTMLElement>('[data-phone-app]').forEach((el) => {
      el.addEventListener('click', () => {
        this.phoneApp = el.dataset.phoneApp as typeof this.phoneApp;
        audio.click();
        this.renderModal();
      });
    });
    this.modalEl.querySelector('#phone-open-map')?.addEventListener('click', () => {
      this.closeModal();
      this.cb.toggleMap();
    });
    const goBack = () => {
      audio.click();
      if (this.phoneApp !== 'home') {
        this.phoneApp = 'home';
        this.renderModal();
      } else {
        this.closeModal();
      }
    };
    this.modalEl.querySelector('#phone-back-btn')?.addEventListener('click', goBack);
    this.modalEl.querySelector('#and-nav-back')?.addEventListener('click', goBack);
    this.modalEl.querySelector('#and-nav-home')?.addEventListener('click', () => {
      audio.click();
      this.phoneApp = 'home';
      this.renderModal();
    });
    this.modalEl.querySelector('#and-nav-close')?.addEventListener('click', () => this.closeModal());

    this.bindModalEvents();
  }

  private renderPantryList(s: GameState): string {
    const entries = Object.entries(s.pantry).filter(([, q]) => q > 0);
    if (entries.length === 0) {
      return `<div class="card">Çantanda yiyecek yok. Kasabadaki Koç Market’ten malzeme alabilirsin.</div>`;
    }
    let html = `<div class="grid-cards">`;
    for (const [id, qty] of entries) {
      const f = FOOD_MAP[id];
      if (!f) continue;
      html += `
        <div class="card">
          <div class="card-title"><span>${f.name}</span><span class="tag blue">x${qty}</span></div>
          <div class="card-meta">${f.energy > 0 ? `+${f.energy}⚡ +${f.hunger}🍽` : 'Evde ocakta pişirmelisin.'}</div>
          ${f.energy > 0 ? `<button class="kv-btn primary" data-cook="${id}">Ye / İç</button>` : ''}
        </div>
      `;
    }
    html += `</div>`;
    return html;
  }

  private bindModalEvents() {
    const s = this.cb.getState();

    this.modalEl.querySelector('#modal-close')?.addEventListener('click', () => this.closeModal());
    this.modalEl.querySelector('#btn-close-report')?.addEventListener('click', () => this.closeModal());
    this.modalEl.querySelector('#modal-bg')?.addEventListener('click', (e) => {
      if ((e.target as HTMLElement).id === 'modal-bg') this.closeModal();
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-tab]').forEach((el) => {
      el.addEventListener('click', () => {
        this.modalTab = el.dataset.tab!;
        audio.click();
        this.renderModal();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-do-job]').forEach((el) => {
      el.addEventListener('click', () => {
        const jobId = el.dataset.doJob!;
        const job = s.shopQueue.find((j) => j.id === jobId);
        if (!job) return;
        const svc = SERVICE_MAP[job.serviceId];
        // Pre-validate parts & energy before launching mini-game
        for (const [pid, qty] of Object.entries(svc.parts)) {
          if ((s.parts[pid] || 0) < qty) {
            this.notify(`Eksik parça: ${PART_MAP[pid]?.name ?? pid}! Önce sipariş ver.`, 'bad');
            return;
          }
        }
        const bonuses = getShopBonuses(s);
        const sweetBonus = bonuses.speedBonus * 0.35 + s.apprentices.length * 0.04;
        this.closeModal();
        launchRepairMinigame({
          title: `${svc.name} (${job.carName})`,
          subtitle: `Müşteri: ${job.customerName} • Ücret: ${job.quotedPrice} TL`,
          sweetSpotBonus: sweetBonus,
          kind: pickMinigameKind(job.serviceId),
          onComplete: (res) => {
            if (performCustomerJob(s, jobId, this.notify, res.bonusMult)) {
              this.cb.onJuiceFeedback(
                res.quality === 'perfect' ? 'large' : 'medium',
                res.quality === 'perfect' ? `✨ MÜKEMMEL! +${Math.round(job.quotedPrice * res.bonusMult)} TL` : `+${job.quotedPrice} TL`,
                res.quality === 'perfect' ? '#6dff8e' : '#ffe566'
              );
            }
            this.openModal('shop_workbay', 'tab1');
            this.updateHud();
          },
          onCancel: () => {
            this.openModal('shop_workbay', 'tab1');
          },
        });
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-quick-job]').forEach((el) => {
      el.addEventListener('click', () => {
        if (performCustomerJob(s, el.dataset.quickJob!, this.notify, 1.0)) {
          this.cb.onJuiceFeedback('small', '🔧 Tamir Tamam!', '#ffe566');
        }
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-price-delta]').forEach((el) => {
      el.addEventListener('click', () => {
        const [sid, deltaStr] = el.dataset.priceDelta!.split(':');
        const cur = s.servicePrices[sid] ?? SERVICE_MAP[sid].marketPrice;
        s.servicePrices[sid] = Math.max(100, cur + Number(deltaStr));
        audio.click();
        this.renderModal();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-order-part]').forEach((el) => {
      el.addEventListener('click', () => {
        const [pid, qty, via] = el.dataset.orderPart!.split(':');
        orderPart(s, pid, Number(qty), via === '1', this.notify);
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-buy-furn]').forEach((el) => {
      el.addEventListener('click', () => {
        buyFurniture(s, el.dataset.buyFurn!, this.notify);
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-hire-app]').forEach((el) => {
      el.addEventListener('click', () => {
        hireApprentice(s, el.dataset.hireApp!, this.notify);
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-fire-app]').forEach((el) => {
      el.addEventListener('click', () => {
        fireApprentice(s, el.dataset.fireApp!, this.notify);
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelector('#btn-restore-dogan')?.addEventListener('click', () => {
      const dogan = s.vehicles.find((v) => v.isHeritage);
      const curStage = dogan?.heritageStage ?? 0;
      const nextDef = HERITAGE_STAGES[curStage];
      if (!nextDef) return;
      if (s.level < nextDef.minLevel) {
        this.notify(`Bu aşama için Seviye ${nextDef.minLevel} olmalısın!`, 'warn');
        return;
      }
      for (const [pid, qty] of Object.entries(nextDef.parts)) {
        if ((s.parts[pid] || 0) < qty) {
          this.notify(`Eksik parça: ${PART_MAP[pid]?.name ?? pid}`, 'bad');
          return;
        }
      }
      this.closeModal();
      launchRepairMinigame({
        title: `Doğan SLX Restorasyon (${nextDef.stage}/6)`,
        subtitle: nextDef.title,
        sweetSpotBonus: 0.06,
        kind: curStage % 2 === 0 ? 'salvage' : 'torque',
        onComplete: () => {
          if (restoreHeritageDogan(s, this.notify)) {
            this.cb.onJuiceFeedback('large', `🚗 DOĞAN SLX ${curStage + 1}/6!`, '#7df9ff');
          }
          this.openModal('heritage_car');
          this.updateHud();
        },
        onCancel: () => {
          this.openModal('heritage_car');
        },
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-repair-veh]').forEach((el) => {
      el.addEventListener('click', () => {
        repairOwnedVehicle(s, el.dataset.repairVeh!, this.notify);
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-mod-veh]').forEach((el) => {
      el.addEventListener('click', () => {
        modifyOwnedVehicle(s, el.dataset.modVeh!, this.notify);
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-cook]').forEach((el) => {
      el.addEventListener('click', () => {
        cookOrEatPantry(s, el.dataset.cook!, this.notify);
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-buy-food]').forEach((el) => {
      el.addEventListener('click', () => {
        const [fid, eat] = el.dataset.buyFood!.split(':');
        buyFoodItem(s, fid, eat === '1', this.notify);
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-refuel]').forEach((el) => {
      el.addEventListener('click', () => {
        const [uid, l] = el.dataset.refuel!.split(':');
        refuelVehicle(s, uid, Number(l), this.notify);
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-buy-used]').forEach((el) => {
      el.addEventListener('click', () => {
        buyUsedCar(s, el.dataset.buyUsed!, this.notify);
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-buy-new]').forEach((el) => {
      el.addEventListener('click', () => {
        buyNewCarOnline(s, el.dataset.buyNew!, this.notify);
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-list-sale]').forEach((el) => {
      el.addEventListener('click', () => {
        const [uid, price] = el.dataset.listSale!.split(':');
        listCarForSale(s, uid, Number(price), this.notify);
        this.renderModal();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-unlist-sale]').forEach((el) => {
      el.addEventListener('click', () => {
        const v = s.vehicles.find((x) => x.uid === el.dataset.unlistSale!);
        if (v) {
          v.forSale = false;
          v.pendingOffer = undefined;
          this.notify(`${v.name} ilandan çekildi.`, 'info');
        }
        this.renderModal();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-accept-offer]').forEach((el) => {
      el.addEventListener('click', () => {
        acceptCarOffer(s, el.dataset.acceptOffer!, this.notify);
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-select-veh]').forEach((el) => {
      el.addEventListener('click', () => {
        const v = s.vehicles.find((x) => x.uid === el.dataset.selectVeh!);
        if (v) {
          // Move chosen vehicle to current exterior scene (or home_yard) so player can hop right in
          const curScene = SCENES[s.currentScene];
          v.parkedScene = curScene.isExterior ? s.currentScene : 'home_yard';
          this.notify(`${v.name} hazır! Dışarıda F tuşu ile binebilirsin.`, 'good');
          this.closeModal();
        }
      });
    });

    this.modalEl.querySelector('#btn-save-now')?.addEventListener('click', () => {
      saveGame(s);
      this.notify('Oyun başarıyla kaydedildi!', 'good');
    });

    this.modalEl.querySelector('#btn-reduce-motion')?.addEventListener('click', () => {
      this.cb.toggleReduceMotion();
      this.renderModal();
    });

    this.modalEl.querySelector('#btn-toggle-music')?.addEventListener('click', () => {
      s.musicMuted = !s.musicMuted;
      audio.musicMuted = s.musicMuted;
      this.renderModal();
    });

    this.modalEl.querySelector('#btn-toggle-font')?.addEventListener('click', () => {
      s.highContrastFont = !s.highContrastFont;
      document.body.classList.toggle('accessible-font', Boolean(s.highContrastFont));
      this.renderModal();
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-buy-home]').forEach((el) => {
      el.addEventListener('click', () => {
        if (buyHomeItem(s, el.dataset.buyHome!, this.notify, 'online')) {
          this.cb.onJuiceFeedback('medium', '📦 Kargo Siparişi Verildi!', '#6dff8e');
        }
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-buy-home-store]').forEach((el) => {
      el.addEventListener('click', () => {
        if (buyHomeItem(s, el.dataset.buyHomeStore!, this.notify, 'store')) {
          this.cb.onJuiceFeedback('medium', '🛍 Mağazadan Alındı!', '#6dff8e');
        }
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-buy-furn-store]').forEach((el) => {
      el.addEventListener('click', () => {
        buyFurniture(s, el.dataset.buyFurnStore!, this.notify, 'store');
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-apprentice-part]').forEach((el) => {
      el.addEventListener('click', () => {
        const [pid, qty] = el.dataset.apprenticePart!.split(':');
        sendApprenticeForPart(s, pid, Number(qty), this.notify);
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-store-part]').forEach((el) => {
      el.addEventListener('click', () => {
        const [pid, qty] = el.dataset.storePart!.split(':');
        buyPartInStore(s, pid, Number(qty), this.notify);
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-buy-junk]').forEach((el) => {
      el.addEventListener('click', () => {
        buyJunkPart(s, el.dataset.buyJunk!, this.notify);
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-sell-used]').forEach((el) => {
      el.addEventListener('click', () => {
        const [uid, mult] = el.dataset.sellUsed!.split(':');
        sellUsedPart(s, uid, Number(mult), this.notify);
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-repair-used]').forEach((el) => {
      el.addEventListener('click', () => {
        const [vUid, upUid] = el.dataset.repairUsed!.split(':');
        repairVehicleWithUsedPart(s, vUid, upUid, this.notify);
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-pick-tuner-car]').forEach((el) => {
      el.addEventListener('click', () => {
        this.selectedTunerVehicleUid = el.dataset.pickTunerCar!;
        audio.click();
        this.renderModal();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-tuner-apply]').forEach((el) => {
      el.addEventListener('click', () => {
        const [kind, vUid, itemId] = el.dataset.tunerApply!.split(':');
        if (applyTunerShopMod(s, vUid, kind as 'paint' | 'body' | 'neon' | 'engine', itemId, this.notify)) {
          this.cb.onJuiceFeedback('large', '🔥 MODİFİYE TAMAM!', '#36f5ff');
        }
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-barber-hair]').forEach((el) => {
      el.addEventListener('click', () => {
        applyBarberService(s, { hairStyle: el.dataset.barberHair as 'short' | 'spiky' | 'long' | 'fade' | 'bald' }, this.notify);
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-barber-color]').forEach((el) => {
      el.addEventListener('click', () => {
        applyBarberService(s, { hairColor: el.dataset.barberColor! }, this.notify);
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-barber-beard]').forEach((el) => {
      el.addEventListener('click', () => {
        applyBarberService(s, { beardStyle: el.dataset.barberBeard as 'none' | 'stubble' | 'mustache' | 'full_beard' }, this.notify);
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-buy-clothes]').forEach((el) => {
      el.addEventListener('click', () => {
        buyOrEquipClothes(s, el.dataset.buyClothes!, this.notify);
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-buy-shoe]').forEach((el) => {
      el.addEventListener('click', () => {
        buyOrEquipShoes(s, el.dataset.buyShoe!, this.notify);
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-open-biz]').forEach((el) => {
      el.addEventListener('click', () => {
        const [slotId, bType, mode] = el.dataset.openBiz!.split(':');
        if (openCommercialBusiness(s, slotId, bType as BusinessType, mode as 'rent' | 'buy', this.notify)) {
          this.cb.onJuiceFeedback('large', '🏢 YENİ İŞLETME AÇILDI!', '#ffe566');
        }
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-close-biz]').forEach((el) => {
      el.addEventListener('click', () => {
        closeCommercialBusiness(s, el.dataset.closeBiz!, this.notify);
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-open-cargo]').forEach((el) => {
      el.addEventListener('click', () => {
        if (openCargoBox(s, el.dataset.openCargo!, this.notify)) {
          this.cb.onJuiceFeedback('medium', '📦 Kargo Açıldı!', '#7df9ff');
        }
        this.renderModal();
        this.updateHud();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-phone-theme]').forEach((el) => {
      el.addEventListener('click', () => {
        s.phoneTheme = el.dataset.phoneTheme as PhoneTheme;
        audio.click();
        this.renderModal();
      });
    });

    this.modalEl.querySelectorAll<HTMLElement>('[data-phone-wp]').forEach((el) => {
      el.addEventListener('click', () => {
        s.phoneWallpaper = el.dataset.phoneWp as PhoneWallpaper;
        audio.click();
        this.renderModal();
      });
    });

    this.modalEl.querySelector('#btn-open-evmoda')?.addEventListener('click', () => {
      this.phoneApp = 'evmoda';
      this.openModal('phone', 'evmoda');
    });

    this.modalEl.querySelector('#btn-switch-stove')?.addEventListener('click', () => {
      this.openModal('cook', 'stove');
    });

    this.modalEl.querySelector('#btn-reset-save')?.addEventListener('click', () => {
      const fresh = createInitialState();
      saveGame(fresh);
      this.cb.setState(fresh);
      this.closeModal();
      this.notify('Oyun sıfırlandı! Yeni maceraya hoş geldin.', 'warn');
      this.updateHud();
    });
  }
}
