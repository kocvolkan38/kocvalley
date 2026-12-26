import {
  APPRENTICE_POOL,
  BARBER_BEARD_STYLES,
  BARBER_HAIR_STYLES,
  BUSINESS_TYPE_INFO,
  CAR_MODELS,
  CAR_MODEL_MAP,
  CLOTHES_CATALOG,
  FOOD_MAP,
  FURNITURE_MAP,
  GIFT_CATALOG,
  HERITAGE_STAGES,
  HOME_ITEM_MAP,
  PART_MAP,
  SEASON_INFO,
  SERVICES,
  SERVICE_MAP,
  SHOES_CATALOG,
  SHOP_DAILY_RENT,
  SHOP_DAILY_UTILITIES,
  START_DAY_MINUTE,
  TUNER_BODY_CATALOG,
  TUNER_ENGINE_CATALOG,
  TUNER_NEON_CATALOG,
  TUNER_PAINT_CATALOG,
  xpForNextLevel,
} from '../data/catalog';
import { NPCS } from '../data/npcs';
import { MILESTONES } from '../data/objectives';
import { SCENARIOS } from '../data/scenarios';
import {
  createDefaultAppearance,
  generateDailyScrapNodes,
  generateJunkDealerStock,
  generateUsedMarket,
  getNextDayDate,
  getShopBonuses,
  rollCarDemand,
  rollNightRace,
  rollRivalPrices,
  saveGame,
} from '../state/gameState';
import {
  ApprenticeState,
  BusinessType,
  CustomerJob,
  GameState,
  NpcDef,
  NpcScheduleEntry,
  OwnedVehicle,
  SceneId,
  ScenarioQuest,
} from '../types';
import { audio } from './audio';

export type ToastType = 'info' | 'good' | 'warn' | 'bad';
export type NotifyFn = (msg: string, type?: ToastType) => void;

const CUSTOMER_NAMES = [
  'Mehmet Bey',
  'Zeynep Hanım',
  'Kadir Abi',
  'Selin',
  'Ömer Usta',
  'Turgut',
  'Derya',
  'Hakan',
  'Furkan',
  'İsmail Dayı',
];

const CUSTOMER_CARS = [
  { name: 'Vadi Star', color: '#4b86b4' },
  { name: 'Rüzgar 1.6', color: '#8f2d2d' },
  { name: 'Anadolu Pikap', color: '#c48f35' },
  { name: 'Doğan L', color: '#d9d9d9' },
  { name: 'Toros 4x4', color: '#355c3c' },
  { name: 'Şahin S', color: '#2b4d8a' },
  { name: 'Şimşek GT', color: '#d93636' },
];

export function grantXp(state: GameState, amount: number, notify: NotifyFn) {
  const bookBonus = state.ownedHomeItems?.includes('home_bookshelf') ? 1.1 : 1.0;
  state.xp += Math.round(amount * bookBonus);
  while (state.xp >= xpForNextLevel(state.level)) {
    state.xp -= xpForNextLevel(state.level);
    state.level += 1;
    state.maxEnergy = Math.min(200, 100 + (state.level - 1) * 5 + getHomeMaxEnergyBonus(state));
    state.energy = Math.min(state.maxEnergy, state.energy + 25);
    audio.levelUp();
    notify(`TEBRİKLER! Seviye ${state.level} oldun! Yeni işler & özellikler açıldı!`, 'good');
  }
}

export function getHomeMaxEnergyBonus(state: GameState): number {
  let b = 0;
  for (const id of state.ownedHomeItems || []) {
    b += HOME_ITEM_MAP[id]?.maxEnergyBonus ?? 0;
  }
  return b;
}

export function buyHomeItem(
  state: GameState,
  itemId: string,
  notify: NotifyFn,
  source: 'store' | 'online' = 'online'
): boolean {
  const item = HOME_ITEM_MAP[itemId];
  if (!item) return false;
  if (!state.ownedHomeItems) state.ownedHomeItems = [];
  if (!state.cargoBoxes) state.cargoBoxes = [];
  if (
    state.ownedHomeItems.includes(itemId) ||
    state.cargoBoxes.some((b) => b.itemKind === 'home' && b.itemId === itemId && !b.opened)
  ) {
    notify('Bu eşyaya zaten sahipsin veya kargoda!', 'info');
    return false;
  }
  if (state.money < item.price) {
    notify('Yetersiz bakiye!', 'bad');
    return false;
  }
  state.money -= item.price;
  audio.cash();

  // Portable items bought in physical store -> instant pickup!
  if (source === 'store' && !item.isHeavy) {
    state.ownedHomeItems.push(itemId);
    if (item.maxEnergyBonus) {
      state.maxEnergy += item.maxEnergyBonus;
      state.energy = Math.min(state.maxEnergy, state.energy + item.maxEnergyBonus);
    }
    notify(`🛍 ${item.name} taşınabilir olduğu için hemen alıp evine yerleştirdin!`, 'good');
    return true;
  }

  // Heavy items from physical store -> Next morning cargo (1 day); Online orders -> 2 days cargo!
  const waitDays = source === 'store' ? 1 : 2;
  state.cargoBoxes.push({
    id: `cargo_${Date.now()}_${Math.floor(Math.random() * 999)}`,
    itemKind: 'home',
    itemId,
    name: item.name,
    arrivalDay: state.totalDays + waitDays,
    delivered: false,
    opened: false,
    source: source === 'store' ? 'store_heavy' : 'online',
  });
  notify(
    source === 'store'
      ? `📦 ${item.name} büyük eşya! Yarın sabah kapına kargo kutusuyla gelecek.`
      : `📦 ${item.name} online sipariş edildi! Kargo 2 gün içinde kapına gelecek.`,
    'good'
  );
  return true;
}

export function openCargoBox(state: GameState, boxId: string, notify: NotifyFn): boolean {
  if (!state.cargoBoxes) return false;
  const box = state.cargoBoxes.find((b) => b.id === boxId && b.delivered && !b.opened);
  if (!box) return false;
  box.opened = true;
  if (!state.placedPositions) state.placedPositions = {};

  if (box.itemKind === 'home') {
    if (!state.ownedHomeItems.includes(box.itemId)) state.ownedHomeItems.push(box.itemId);
    const def = HOME_ITEM_MAP[box.itemId];
    if (def?.maxEnergyBonus) {
      state.maxEnergy += def.maxEnergyBonus;
      state.energy = Math.min(state.maxEnergy, state.energy + def.maxEnergyBonus);
    }
  } else {
    if (!state.ownedFurniture.includes(box.itemId)) state.ownedFurniture.push(box.itemId);
  }

  // Allow opening cargo box inside Home, Garage, or Repair Shop -> places it right where player stands!
  const validPlaceScenes: SceneId[] = ['home_interior', 'home_garage', 'repair_shop'];
  if (validPlaceScenes.includes(state.currentScene)) {
    state.placedPositions[box.itemId] = {
      scene: state.currentScene,
      x: Number((state.playerX / 32).toFixed(1)),
      y: Number((state.playerY / 32).toFixed(1)),
    };
  }
  audio.levelUp();
  notify(
    `📦 ${box.name} kutusundan açıldı ve yerleştirildi! (İç mekanlarda B tuşuyla yerini değiştirebilirsin)`,
    'good'
  );
  return true;
}

export function getUnlockedServices(state: GameState) {
  return SERVICES.filter((s) => s.minLevel <= state.level);
}

/**
 * Demand multiplier for a service based on player's price vs rival average,
 * shop prestige, reputation, and season.
 */
export function getServiceDemandFactor(state: GameState, serviceId: string): number {
  const s = SERVICE_MAP[serviceId];
  if (!s) return 0;
  const playerPrice = state.servicePrices[serviceId] ?? s.marketPrice;
  const hasanP = state.rivalPrices.hasan[serviceId] ?? s.marketPrice;
  const simsekP = state.rivalPrices.simsek[serviceId] ?? s.marketPrice;
  const rivalAvg = (hasanP + simsekP) / 2;
  const bonuses = getShopBonuses(state);

  // Effective fair price rises with prestige & reputation
  const fairPrice = rivalAvg * (1 + bonuses.prestigeBonus * 0.65 + (state.reputation - 15) * 0.0025);
  const ratio = playerPrice / Math.max(1, fairPrice);

  let demand = 1.0;
  if (ratio <= 0.75) demand = 1.75;
  else if (ratio <= 0.92) demand = 1.35;
  else if (ratio <= 1.08) demand = 1.0;
  else if (ratio <= 1.25) demand = 0.55;
  else if (ratio <= 1.45) demand = 0.22;
  else demand = 0.05;

  if (SEASON_INFO[state.season].demandBonusServices.includes(serviceId)) {
    demand *= 1.3;
  }
  if (state.ownedFurniture.includes('neon_sign')) {
    demand *= 1.2;
  }
  // Town Friendship Customer Boost: being loved by NPCs brings loyal word-of-mouth customers!
  const totalFriendship = Object.values(state.npcFriendship || {}).reduce((a, b) => a + b, 0);
  const friendBoost = 1 + Math.min(0.45, totalFriendship * 0.008);
  demand *= friendBoost;
  return Number(demand.toFixed(2));
}

export function getEffectiveWorkSpeed(state: GameState): number {
  const bonuses = getShopBonuses(state);
  const season = SEASON_INFO[state.season];
  const seasonMult = bonuses.negatesSeasonPenalty ? 1.0 : season.speedMult;
  const hungerMult = state.hunger < 20 ? 0.75 : state.hunger < 40 ? 0.9 : 1.0;
  const apprenticeBoost = state.apprentices.reduce(
    (sum, a) => sum + 0.07 * a.speed + 0.03 * (a.level - 1),
    0
  );
  return Math.max(0.5, (1 + bonuses.speedBonus + apprenticeBoost) * seasonMult * hungerMult);
}

export function getEffectiveEnergyCost(state: GameState, baseCost: number): number {
  const bonuses = getShopBonuses(state);
  const season = SEASON_INFO[state.season];
  const mult = bonuses.negatesSeasonPenalty ? 1.0 : season.energyMult;
  const liftSave = state.ownedFurniture.includes('hydraulic_lift') ? 0.85 : 1.0;
  return Math.max(2, Math.round(baseCost * mult * liftSave));
}

export function getEffectivePartPrice(state: GameState, partId: string, viaPC = false): number {
  const p = PART_MAP[partId];
  if (!p) return 0;
  const bonuses = getShopBonuses(state);
  let mult = 1.15; // Phone courier surcharge by default
  if (viaPC || bonuses.unlocksOnlinePC) {
    mult = 1.05 - bonuses.partDiscount;
  }
  return Math.max(20, Math.round((p.basePrice * mult) / 5) * 5);
}

export function buyPartInStore(
  state: GameState,
  partId: string,
  qty: number,
  notify: NotifyFn
): boolean {
  const p = PART_MAP[partId];
  if (!p || qty <= 0) return false;
  const total = p.basePrice * qty;
  if (state.money < total) {
    notify('Yetersiz bakiye!', 'bad');
    return false;
  }
  state.money -= total;
  state.todayStats.expenseParts += total;
  state.parts[partId] = (state.parts[partId] || 0) + qty;
  audio.cash();
  notify(`⚡ Parçacıdan ANINDA alındı: +${qty}x ${p.name} (-${total} TL)`, 'good');
  return true;
}

export function sendApprenticeForPart(
  state: GameState,
  partId: string,
  qty: number,
  notify: NotifyFn
): boolean {
  if (state.apprentices.length === 0) {
    notify('Önce dükkana bir çırak almalısın!', 'warn');
    return false;
  }
  const p = PART_MAP[partId];
  if (!p || qty <= 0) return false;
  const total = Math.round(p.basePrice * 1.03) * qty;
  if (state.money < total) {
    notify('Yetersiz bakiye!', 'bad');
    return false;
  }
  state.money -= total;
  state.todayStats.expenseParts += total;
  const fastest = Math.max(...state.apprentices.map((a) => a.speed));
  const delayMin = Math.max(8, 22 - fastest); // ~12-16 dk -> much faster than courier!
  state.pendingOrders.push({
    id: `app_ord_${Date.now()}_${Math.random()}`,
    partId,
    qty,
    cost: total,
    arrivalDay: state.totalDays,
    arrivalMinute: state.timeMinutes + delayMin,
  });
  audio.cash();
  notify(
    `🏃 Çırağın parçacıya koştu! ${qty}x ${p.name} sadece ${delayMin} dk içinde gelecek (-${total} TL).`,
    'good'
  );
  return true;
}

export function orderPart(
  state: GameState,
  partId: string,
  qty: number,
  viaPC: boolean,
  notify: NotifyFn
): boolean {
  const p = PART_MAP[partId];
  if (!p || qty <= 0) return false;
  const unit = getEffectivePartPrice(state, partId, viaPC);
  const total = unit * qty;
  if (state.money < total) {
    notify('Yetersiz bakiye! Bu parça için yeterli paran yok.', 'bad');
    return false;
  }
  state.money -= total;
  state.todayStats.expenseParts += total;
  const bonuses = getShopBonuses(state);

  if (bonuses.instantDelivery) {
    state.parts[partId] = (state.parts[partId] || 0) + qty;
    audio.cash();
    notify(`${qty}x ${p.name} anında dükkanına teslim edildi! (-${total} TL)`, 'good');
  } else {
    const delayMin = viaPC || bonuses.unlocksOnlinePC ? 35 : 75;
    let arrMin = state.timeMinutes + delayMin;
    let arrDay = state.totalDays;
    if (arrMin >= 23 * 60) {
      arrDay += 1;
      arrMin = START_DAY_MINUTE + 30;
    }
    state.pendingOrders.push({
      id: `ord_${Date.now()}_${Math.random()}`,
      partId,
      qty,
      cost: total,
      arrivalDay: arrDay,
      arrivalMinute: arrMin,
    });
    audio.cash();
    notify(
      `${qty}x ${p.name} sipariş edildi (-${total} TL). Kargo ${delayMin} dk içinde gelecek.`,
      'info'
    );
  }
  return true;
}

export function checkPendingOrders(state: GameState, notify: NotifyFn) {
  const remaining = [];
  for (const ord of state.pendingOrders) {
    const arrived =
      state.totalDays > ord.arrivalDay ||
      (state.totalDays === ord.arrivalDay && state.timeMinutes >= ord.arrivalMinute);
    if (arrived) {
      state.parts[ord.partId] = (state.parts[ord.partId] || 0) + ord.qty;
      const p = PART_MAP[ord.partId];
      notify(`Kargo geldi! +${ord.qty}x ${p?.name ?? ord.partId} stoğa eklendi.`, 'good');
    } else {
      remaining.push(ord);
    }
  }
  state.pendingOrders = remaining;
}

export function maybeSpawnCustomer(state: GameState, dtGameMin: number, notify: NotifyFn) {
  if (!state.shopOpen) return;
  // Customers visit during business hours 08:00 - 20:30
  if (state.timeMinutes < 8 * 60 || state.timeMinutes > 20.5 * 60) return;

  const maxQueue = 3 + state.apprentices.length + (state.ownedFurniture.includes('coffee_corner') ? 1 : 0);
  if (state.shopQueue.length >= maxQueue) return;

  state.dailyCustomerCooldown -= dtGameMin;
  if (state.dailyCustomerCooldown > 0) return;

  const unlocked = getUnlockedServices(state);
  const weighted = unlocked.map((s) => ({ s, d: getServiceDemandFactor(state, s.id) }));
  const totalWeight = weighted.reduce((a, b) => a + b.d, 0);
  const avgDemand = totalWeight / Math.max(1, unlocked.length);

  // Cooldown inversely proportional to average demand
  state.dailyCustomerCooldown = Math.max(18, Math.round(52 / Math.max(0.2, avgDemand)));

  if (Math.random() > Math.min(0.92, avgDemand * 0.65)) {
    return;
  }

  let pick = Math.random() * totalWeight;
  let chosen = unlocked[0];
  for (const w of weighted) {
    pick -= w.d;
    if (pick <= 0) {
      chosen = w.s;
      break;
    }
  }

  const price = state.servicePrices[chosen.id] ?? chosen.marketPrice;
  const car = CUSTOMER_CARS[Math.floor(Math.random() * CUSTOMER_CARS.length)];
  const cName = CUSTOMER_NAMES[Math.floor(Math.random() * CUSTOMER_NAMES.length)];
  const patienceBonus = state.ownedFurniture.includes('coffee_corner') ? 30 : 0;

  const job: CustomerJob = {
    id: `job_${Date.now()}_${Math.floor(Math.random() * 999)}`,
    customerName: cName,
    carName: car.name,
    carColor: car.color,
    serviceId: chosen.id,
    quotedPrice: price,
    patience: 100 + patienceBonus,
    maxPatience: 100 + patienceBonus,
    progress: 0,
    requiredMinutes: chosen.baseMinutes,
    started: false,
  };
  state.shopQueue.push(job);
  if (state.currentScene === 'repair_shop') {
    notify(`Yeni müşteri: ${cName} (${chosen.name} - ${price} TL)`, 'info');
  }
}

export function ensureWelcomeCustomer(state: GameState, notify: NotifyFn) {
  if (state.shopQueue.length > 0) return;
  if (state.timeMinutes < 7 * 60 || state.timeMinutes > 21 * 60) return;
  if (state.todayStats.jobsCompleted === 0 && !state.scenarioFlags['welcomed_day_' + state.totalDays]) {
    state.scenarioFlags['welcomed_day_' + state.totalDays] = true;
    const price = state.servicePrices['oil_change'] ?? 520;
    state.shopQueue.push({
      id: `job_welcome_${Date.now()}`,
      customerName: 'Kadir Abi',
      carName: 'Vadi Star',
      carColor: '#4b86b4',
      serviceId: 'oil_change',
      quotedPrice: price,
      patience: 120,
      maxPatience: 120,
      progress: 0,
      requiredMinutes: 35,
      started: false,
    });
    notify(`İlk müşteri geldi! Kadir Abi (Yağ Değişimi - ${price} TL) tamir alanında bekliyor!`, 'good');
  }
}

export function checkMilestones(
  state: GameState,
  notify: NotifyFn,
  onCelebrate?: (text: string) => void
) {
  for (const m of MILESTONES) {
    const flag = `done_${m.id}`;
    if (state.scenarioFlags[flag]) continue;
    if (m.isComplete(state)) {
      state.scenarioFlags[flag] = true;
      state.money += m.rewardMoney;
      grantXp(state, m.rewardXp, notify);
      audio.levelUp();
      notify(`🎯 HEDEF TAMAMLANDI: ${m.title}! (+${m.rewardMoney} TL, +${m.rewardXp} XP)`, 'good');
      onCelebrate?.(`🎯 +${m.rewardMoney} TL!`);
      break;
    }
  }
}

export function performCustomerJob(
  state: GameState,
  jobId: string,
  notify: NotifyFn,
  qualityMult = 1.0
): boolean {
  const idx = state.shopQueue.findIndex((j) => j.id === jobId);
  if (idx === -1) return false;
  const job = state.shopQueue[idx];
  const service = SERVICE_MAP[job.serviceId];
  if (!service) return false;

  // Check required parts
  for (const [pid, qty] of Object.entries(service.parts)) {
    if ((state.parts[pid] || 0) < qty) {
      notify(`Eksik parça: ${PART_MAP[pid]?.name ?? pid}! Önce telefon veya PC’den sipariş ver.`, 'bad');
      return false;
    }
  }

  const energyCost = getEffectiveEnergyCost(state, service.energyCost);
  if (state.energy < energyCost) {
    notify('Çok yorgunsun! Bir şeyler ye ya da evde uyu.', 'warn');
    return false;
  }

  // Consume parts & energy & advance time scaled by work speed
  for (const [pid, qty] of Object.entries(service.parts)) {
    state.parts[pid] = (state.parts[pid] || 0) - qty;
  }

  const speed = getEffectiveWorkSpeed(state);
  const actualMinutes = Math.max(10, Math.round(service.baseMinutes / speed));

  state.energy = Math.max(0, state.energy - energyCost);
  state.hunger = Math.max(0, state.hunger - Math.round(actualMinutes * 0.16));
  state.timeMinutes += actualMinutes;

  // Craft tip from apprentices + Interactive Mini-Game Perfect Quality Bonus!
  const craftTotal = state.apprentices.reduce((s, a) => s + a.craft, 0);
  const appTip = craftTotal > 0 ? Math.round((job.quotedPrice * craftTotal * 0.012) / 5) * 5 : 0;
  const miniTip =
    qualityMult > 1.0 ? Math.round((job.quotedPrice * (qualityMult - 1.0)) / 5) * 5 : 0;
  const tip = appTip + miniTip;
  const earned = job.quotedPrice + tip;
  const xpEarned = Math.round(service.xpReward * (qualityMult > 1.2 ? 1.3 : qualityMult > 1.05 ? 1.12 : 1.0));

  state.money += earned;
  state.todayStats.incomeJobs += earned;
  state.todayStats.jobsCompleted += 1;
  state.reputation = Math.min(100, state.reputation + (qualityMult >= 1.2 ? 2 : 1));
  state.shopQueue.splice(idx, 1);

  // Train apprentices (Intelligence = faster leveling!)
  for (const app of state.apprentices) {
    const appXp = Math.round(xpEarned * (0.45 + app.intelligence * 0.11));
    app.xp += appXp;
    const needed = 85 * app.level;
    if (app.xp >= needed) {
      app.xp -= needed;
      app.level += 1;
      app.speed = Math.min(10, app.speed + (Math.random() < 0.65 ? 1 : 0));
      app.craft = Math.min(10, app.craft + (Math.random() < 0.65 ? 1 : 0));
      notify(`Çırağın ${app.name} Seviye ${app.level} oldu!`, 'good');
    }
  }

  audio.wrench();
  setTimeout(() => audio.cash(), 180);
  grantXp(state, xpEarned, notify);
  notify(
    `${job.customerName} teslim edildi! +${earned} TL${tip > 0 ? ` (+${tip} TL bahşiş!)` : ''} • +${xpEarned} XP (${actualMinutes} dk)`,
    'good'
  );
  return true;
}

export function buyFurniture(
  state: GameState,
  furnitureId: string,
  notify: NotifyFn,
  source: 'store' | 'online' = 'online'
): boolean {
  const f = FURNITURE_MAP[furnitureId];
  if (!f) return false;
  if (!state.cargoBoxes) state.cargoBoxes = [];
  if (
    state.ownedFurniture.includes(furnitureId) ||
    state.cargoBoxes.some((b) => b.itemKind === 'shop' && b.itemId === furnitureId && !b.opened)
  ) {
    notify('Bu ekipmana zaten sahipsin veya kargoda!', 'info');
    return false;
  }
  if (state.level < f.minLevel) {
    notify(`Bunun için Seviye ${f.minLevel} olmalısın.`, 'warn');
    return false;
  }
  if (state.money < f.price) {
    notify('Yetersiz bakiye!', 'bad');
    return false;
  }
  state.money -= f.price;
  audio.cash();

  const isPortable = f.slot === 'computer' || f.slot === 'decor';
  if (source === 'store' && isPortable) {
    state.ownedFurniture.push(furnitureId);
    notify(`🛍 ${f.name} hemen teslim alındı ve dükkanına kuruldu!`, 'good');
    return true;
  }
  const waitDays = source === 'store' ? 1 : 2;
  state.cargoBoxes.push({
    id: `cargo_f_${Date.now()}_${Math.floor(Math.random() * 999)}`,
    itemKind: 'shop',
    itemId: furnitureId,
    name: f.name,
    arrivalDay: state.totalDays + waitDays,
    delivered: false,
    opened: false,
    source: source === 'store' ? 'store_heavy' : 'online',
  });
  notify(
    source === 'store'
      ? `📦 ${f.name} büyük ekipman! Yarın sabah kargo kutusuyla teslim edilecek.`
      : `📦 ${f.name} online sipariş edildi! Kargo 2 gün içinde teslim edilecek.`,
    'good'
  );
  return true;
}

export function hireApprentice(state: GameState, templateId: string, notify: NotifyFn): boolean {
  const tpl = APPRENTICE_POOL.find((a) => a.id === templateId);
  if (!tpl) return false;
  if (state.apprentices.some((a) => a.id === templateId)) {
    notify('Bu çırak zaten seninle çalışıyor!', 'info');
    return false;
  }
  if (state.apprentices.length >= 2) {
    notify('Dükkanda en fazla 2 çırak çalıştırabilirsin.', 'warn');
    return false;
  }
  if (state.money < tpl.hireFee) {
    notify(`İşe alım ücreti (${tpl.hireFee} TL) için paran yetmiyor.`, 'bad');
    return false;
  }
  state.money -= tpl.hireFee;
  const app: ApprenticeState = {
    ...tpl,
    level: 1,
    xp: 0,
    hiredDay: state.totalDays,
    morale: 90,
    x: 5 + state.apprentices.length * 7,
    y: 7,
  };
  state.apprentices.push(app);
  audio.cash();
  notify(`${tpl.name} işe alındı! Günlük masraf: ${tpl.dailyWage + tpl.dailyFoodCost} TL`, 'good');
  return true;
}

export function fireApprentice(state: GameState, id: string, notify: NotifyFn) {
  const idx = state.apprentices.findIndex((a) => a.id === id);
  if (idx === -1) return;
  const [removed] = state.apprentices.splice(idx, 1);
  notify(`${removed.name} ile yollar ayrıldı.`, 'info');
}

/**
 * Restore next stage of Grandpa's Tofaş Doğan SLX in Home Garage
 */
export function restoreHeritageDogan(state: GameState, notify: NotifyFn): boolean {
  const dogan = state.vehicles.find((v) => v.isHeritage);
  if (!dogan) return false;
  const curStage = dogan.heritageStage ?? 0;
  if (curStage >= 6) {
    notify('Dedenin Doğan SLX’i zaten tamamen restore edildi! Gurur verici!', 'good');
    return false;
  }
  const nextDef = HERITAGE_STAGES[curStage];
  if (state.level < nextDef.minLevel) {
    notify(`Bu aşama için Seviye ${nextDef.minLevel} olmalısın!`, 'warn');
    return false;
  }
  for (const [pid, qty] of Object.entries(nextDef.parts)) {
    if ((state.parts[pid] || 0) < qty) {
      notify(`Eksik parça: ${PART_MAP[pid]?.name ?? pid}`, 'bad');
      return false;
    }
  }
  if (state.energy < nextDef.energyCost) {
    notify('Çok yorgunsun! Evde dinlenip öyle devam et.', 'warn');
    return false;
  }

  for (const [pid, qty] of Object.entries(nextDef.parts)) {
    state.parts[pid] = (state.parts[pid] || 0) - qty;
  }
  state.energy = Math.max(0, state.energy - nextDef.energyCost);
  state.hunger = Math.max(0, state.hunger - 12);
  state.timeMinutes += nextDef.minutes;
  dogan.heritageStage = curStage + 1;
  dogan.condition = Math.min(100, 12 + dogan.heritageStage * 15);
  if (dogan.heritageStage === 5) {
    dogan.fuel = 25;
    dogan.parkedScene = 'home_yard';
    notify('EFSANE! Doğan SLX’in motoru çalıştı! Artık evin önünde SÜREBİLİRSİN!', 'good');
  } else if (dogan.heritageStage === 6) {
    dogan.condition = 100;
    dogan.maxSpeed = 340;
    dogan.accel = 420;
    dogan.mods.push('SLX Özel Modifiye');
    notify('DEDENİN YADİGARI DOĞAN SLX SIFIRDAN DOĞDU! Artık sokakların kralı!', 'good');
  } else {
    notify(`Doğan SLX Aşama ${dogan.heritageStage}/6 tamamlandı!`, 'good');
  }
  audio.wrench();
  grantXp(state, nextDef.xpReward, notify);
  return true;
}

/**
 * Repair or modify an owned vehicle (at home garage workbench or repair shop)
 */
export function repairOwnedVehicle(
  state: GameState,
  vehicleUid: string,
  notify: NotifyFn
): boolean {
  const v = state.vehicles.find((x) => x.uid === vehicleUid);
  if (!v) return false;
  if (v.isHeritage && (v.heritageStage ?? 0) < 5) {
    notify('Önce Doğan SLX’in restorasyon aşamalarını tamamla!', 'warn');
    return false;
  }
  if (v.condition >= 98) {
    notify('Bu aracın kondisyonu zaten harika durumda.', 'info');
    return false;
  }
  const partId = v.condition < 55 ? 'body_kit_parts' : 'brake_pad';
  if ((state.parts[partId] || 0) < 1) {
    notify(`Tamir için 1x ${PART_MAP[partId].name} gerekiyor.`, 'bad');
    return false;
  }
  if (state.energy < 14) {
    notify('Çok yorgunsun!', 'warn');
    return false;
  }
  state.parts[partId] -= 1;
  state.energy = Math.max(0, state.energy - 14);
  state.timeMinutes += 45;
  const gain = Math.min(100 - v.condition, 24 + state.level * 3);
  v.condition = Math.min(100, v.condition + gain);
  v.investedCost += PART_MAP[partId].basePrice;
  audio.wrench();
  grantXp(state, 30, notify);
  notify(`${v.name} onarıldı! Kondisyon: %${Math.round(v.condition)}`, 'good');
  return true;
}

export function modifyOwnedVehicle(state: GameState, vehicleUid: string, notify: NotifyFn): boolean {
  const v = state.vehicles.find((x) => x.uid === vehicleUid);
  if (!v) return false;
  if (state.level < 5) {
    notify('Modifiye yapabilmek için Seviye 5 olmalısın!', 'warn');
    return false;
  }
  if (v.mods.length >= 2) {
    notify('Bu araç zaten maksimum modifiye seviyesinde!', 'info');
    return false;
  }
  if ((state.parts['tuning_kit'] || 0) < 1) {
    notify('Modifiye için 1x Performans Modifiye Kiti gerekiyor.', 'bad');
    return false;
  }
  if (state.energy < 18) {
    notify('Çok yorgunsun!', 'warn');
    return false;
  }
  state.parts['tuning_kit'] -= 1;
  state.energy = Math.max(0, state.energy - 18);
  state.timeMinutes += 60;
  v.maxSpeed += 26;
  v.accel += 45;
  v.investedCost += PART_MAP['tuning_kit'].basePrice;
  const modLabel = v.mods.length === 0 ? 'Spor Egzoz & Yazılım' : 'Turbo & Spor Süspansiyon';
  v.mods.push(modLabel);
  audio.wrench();
  grantXp(state, 75, notify);
  notify(`${v.name} modifiye edildi: ${modLabel}! Hız & değer arttı!`, 'good');
  return true;
}

export function buyUsedCar(state: GameState, listingId: string, notify: NotifyFn): boolean {
  const idx = state.usedMarket.findIndex((u) => u.id === listingId);
  if (idx === -1) return false;
  const u = state.usedMarket[idx];
  if (state.money < u.price) {
    notify('Bu araç için yeterli paran yok!', 'bad');
    return false;
  }
  const model = CAR_MODEL_MAP[u.modelId];
  if (!model) return false;
  state.money -= u.price;
  const owned: OwnedVehicle = {
    uid: `veh_${Date.now()}_${Math.floor(Math.random() * 999)}`,
    modelId: model.id,
    name: u.name,
    category: model.category,
    color: u.color,
    condition: u.condition,
    fuel: Math.round(model.maxFuel * 0.4),
    maxFuel: model.maxFuel,
    maxSpeed: model.maxSpeed,
    accel: model.accel,
    handling: model.handling,
    purchasePrice: u.price,
    investedCost: 0,
    mods: [],
    forSale: false,
    askingPrice: Math.round(u.price * 1.25),
    daysListed: 0,
    parkedScene: 'home_yard',
  };
  state.vehicles.push(owned);
  state.usedMarket.splice(idx, 1);
  audio.cash();
  notify(`${owned.name} satın alındı! Evin önünde veya dükkanda tamir edip satabilirsin.`, 'good');
  return true;
}

export function buyNewCarOnline(state: GameState, modelId: string, notify: NotifyFn): boolean {
  const model = CAR_MODEL_MAP[modelId];
  if (!model) return false;
  if (state.money < model.newPrice) {
    notify('Sıfır araç için yeterli paran yok!', 'bad');
    return false;
  }
  state.money -= model.newPrice;
  const owned: OwnedVehicle = {
    uid: `veh_new_${Date.now()}`,
    modelId: model.id,
    name: `${model.name} (Sıfır)`,
    category: model.category,
    color: model.colors[0],
    condition: 100,
    fuel: model.maxFuel,
    maxFuel: model.maxFuel,
    maxSpeed: model.maxSpeed,
    accel: model.accel,
    handling: model.handling,
    purchasePrice: model.newPrice,
    investedCost: 0,
    mods: [],
    forSale: false,
    askingPrice: Math.round(model.newPrice * 0.95),
    daysListed: 0,
    parkedScene: 'home_yard',
  };
  state.vehicles.push(owned);
  audio.cash();
  notify(`Sıfır ${model.name} evin önüne teslim edildi! Hayırlı olsun!`, 'good');
  return true;
}

export function estimateCarFairValue(state: GameState, v: OwnedVehicle): number {
  const model = CAR_MODEL_MAP[v.modelId];
  if (!model) return 5000;
  const demand = state.carDemand[v.category] ?? 1.0;
  const condFactor = 0.42 + (v.condition / 100) * 0.78;
  const modBonus = v.mods.length * 4200;
  return Math.round(((model.baseUsedPrice * condFactor + modBonus) * demand) / 100) * 100;
}

export function listCarForSale(
  state: GameState,
  vehicleUid: string,
  askingPrice: number,
  notify: NotifyFn
) {
  const v = state.vehicles.find((x) => x.uid === vehicleUid);
  if (!v) return;
  if (v.isHeritage) {
    notify('Dedenin yadigarı Doğan SLX satılamaz! O ailenin hatırası.', 'warn');
    return;
  }
  if (state.drivingVehicleUid === v.uid) {
    state.drivingVehicleUid = null;
  }
  v.forSale = true;
  v.askingPrice = Math.max(500, Math.round(askingPrice / 100) * 100);
  v.daysListed = 0;
  v.pendingOffer = undefined;
  notify(`${v.name} ${v.askingPrice.toLocaleString('tr-TR')} TL fiyatla satışa çıkarıldı.`, 'info');
}

export function acceptCarOffer(state: GameState, vehicleUid: string, notify: NotifyFn) {
  const idx = state.vehicles.findIndex((x) => x.uid === vehicleUid);
  if (idx === -1) return;
  const v = state.vehicles[idx];
  if (!v.pendingOffer) return;
  const amount = v.pendingOffer.amount;
  const profit = amount - (v.purchasePrice + v.investedCost);
  state.money += amount;
  state.todayStats.incomeSales += amount;
  state.vehicles.splice(idx, 1);
  audio.cash();
  grantXp(state, 40, notify);
  notify(
    `${v.name} ${amount.toLocaleString('tr-TR')} TL’ye satıldı! (${profit >= 0 ? '+' : ''}${profit.toLocaleString('tr-TR')} TL net kâr/zarar)`,
    profit >= 0 ? 'good' : 'warn'
  );
}

export function refuelVehicle(state: GameState, vehicleUid: string, liters: number, notify: NotifyFn) {
  const v = state.vehicles.find((x) => x.uid === vehicleUid);
  if (!v) return;
  const needed = Math.max(0, v.maxFuel - v.fuel);
  const actual = Math.min(needed, liters);
  if (actual < 0.5) {
    notify('Depo zaten dolu!', 'info');
    return;
  }
  const cost = Math.round(actual * state.fuelPricePerLiter);
  if (state.money < cost) {
    notify(`Yetersiz bakiye! (${cost} TL gerekiyor)`, 'bad');
    return;
  }
  state.money -= cost;
  state.todayStats.expenseFoodFuel += cost;
  v.fuel = Math.min(v.maxFuel, v.fuel + actual);
  audio.cash();
  notify(`${v.name} için ${actual.toFixed(1)}L yakıt alındı (-${cost} TL).`, 'good');
}

export function buyFoodItem(state: GameState, foodId: string, eatNow: boolean, notify: NotifyFn) {
  const f = FOOD_MAP[foodId];
  if (!f) return;
  if (state.money < f.price) {
    notify('Yetersiz bakiye!', 'bad');
    return;
  }
  state.money -= f.price;
  state.todayStats.expenseFoodFuel += f.price;
  if (eatNow) {
    state.energy = Math.min(state.maxEnergy, state.energy + f.energy);
    state.hunger = Math.min(100, state.hunger + f.hunger);
    audio.eat();
    notify(`${f.name} yedin! +${f.energy} Enerji, +${f.hunger} Tokluk`, 'good');
  } else {
    state.pantry[foodId] = (state.pantry[foodId] || 0) + 1;
    audio.cash();
    notify(`${f.name} çantana/mutfağına eklendi (-${f.price} TL).`, 'good');
  }
}

export function cookOrEatPantry(state: GameState, foodId: string, notify: NotifyFn) {
  const f = FOOD_MAP[foodId];
  if (!f) return;
  if (f.source === 'recipe' && f.ingredients) {
    for (const [ing, qty] of Object.entries(f.ingredients)) {
      if ((state.pantry[ing] || 0) < qty) {
        notify(`Eksik malzeme: ${FOOD_MAP[ing]?.name ?? ing}`, 'bad');
        return;
      }
    }
    for (const [ing, qty] of Object.entries(f.ingredients)) {
      state.pantry[ing] -= qty;
    }
    state.timeMinutes += 20;
    state.energy = Math.min(state.maxEnergy, state.energy + f.energy);
    state.hunger = Math.min(100, state.hunger + f.hunger);
    audio.eat();
    notify(`Evde mis gibi ${f.name} pişirip yedin! +${f.energy} Enerji, +${f.hunger} Tokluk`, 'good');
  } else {
    if ((state.pantry[foodId] || 0) < 1) {
      notify('Elinde bu yiyecekten kalmadı.', 'warn');
      return;
    }
    if (f.energy === 0 && f.hunger === 0) {
      notify('Bu malzemeyi çiğ yiyemezsin, evdeki ocakta pişirmelisin!', 'warn');
      return;
    }
    state.pantry[foodId] -= 1;
    state.energy = Math.min(state.maxEnergy, state.energy + f.energy);
    state.hunger = Math.min(100, state.hunger + f.hunger);
    audio.eat();
    notify(`${f.name} tükettin! +${f.energy} Enerji, +${f.hunger} Tokluk`, 'good');
  }
}

export function getNpcPositionAtTime(npc: NpcDef, timeMinutes: number): NpcScheduleEntry {
  for (const entry of npc.schedule) {
    if (timeMinutes >= entry.startMin && timeMinutes < entry.endMin) {
      return entry;
    }
  }
  return npc.schedule[npc.schedule.length - 1];
}

export function getPendingScenarioForNpc(state: GameState, npcId: string): ScenarioQuest | null {
  for (const sc of SCENARIOS) {
    if (state.completedScenarios.includes(sc.id)) continue;
    if (sc.giverNpcId !== npcId) continue;
    if (sc.triggerMinLevel && state.level < sc.triggerMinLevel) continue;
    if (sc.triggerDay && state.totalDays < sc.triggerDay) continue;
    return sc;
  }
  return null;
}

export function getNpcsInScene(state: GameState, sceneId: SceneId) {
  return NPCS.map((npc) => ({
    npc,
    sched: getNpcPositionAtTime(npc, state.timeMinutes),
  })).filter((x) => x.sched.scene === sceneId);
}

/**
 * End current day, calculate fixed expenses, generate car buyer offers, rotate market & season.
 */
export function sleepAndAdvanceDay(state: GameState, passedOut: boolean, notify: NotifyFn) {
  const rent = SHOP_DAILY_RENT + SHOP_DAILY_UTILITIES;
  const appCost = state.apprentices.reduce((sum, a) => sum + a.dailyWage + a.dailyFoodCost, 0);

  // Commercial Businesses: Passive income/loss + AI turnover + Vacant rent drops!
  let bizNetTotal = 0;
  const totalFriendship = Object.values(state.npcFriendship || {}).reduce((a, b) => a + b, 0);
  const friendMult = 1 + Math.min(0.35, totalFriendship * 0.006);

  for (const slot of state.businesses || []) {
    if (slot.status === 'ai_open') {
      // AI shops that struggle can go bankrupt and become vacant!
      if (Math.random() < 0.14) {
        slot.status = 'vacant';
        slot.daysVacant = 1;
        slot.dailyRent = slot.baseRent;
        notify(`📢 ${slot.aiName ?? slot.name} iş yapamayıp kapattı! Dükkan artık kiralanabilir.`, 'info');
      }
    } else if (slot.status === 'vacant') {
      slot.daysVacant += 1;
      // Unrented vacant shops steadily drop rent down to 50% of base rent!
      const dropFactor = Math.max(0.5, 1 - slot.daysVacant * 0.08);
      slot.dailyRent = Math.round((slot.baseRent * dropFactor) / 10) * 10;
    } else if (
      (slot.status === 'player_rented' || slot.status === 'player_owned') &&
      slot.businessType
    ) {
      const info = BUSINESS_TYPE_INFO[slot.businessType];
      const synergy = info.synergy[slot.district] ?? 0.8;
      const noise = 0.85 + Math.random() * 0.3;
      const gross = Math.round(info.baseRevenue * synergy * friendMult * noise);
      const upkeep = slot.status === 'player_rented' ? slot.dailyRent + 90 : 90;
      const net = gross - upkeep;
      slot.lastDailyProfit = net;
      bizNetTotal += net;
    }
  }

  state.money += bizNetTotal;
  state.money -= rent + appCost;
  if (passedOut) {
    state.money -= 150; // emergency ride home penalty
  }

  state.lastReport = {
    day: state.day,
    season: state.season,
    year: state.year,
    incomeJobs: state.todayStats.incomeJobs,
    incomeSales: state.todayStats.incomeSales,
    incomeRaces: state.todayStats.incomeRaces,
    incomeBusinesses: bizNetTotal,
    expenseParts: state.todayStats.expenseParts,
    expenseRent: rent,
    expenseApprentices: appCost,
    expenseFoodFuel: state.todayStats.expenseFoodFuel,
    jobsCompleted: state.todayStats.jobsCompleted,
    passedOut,
  };

  // Advance calendar
  const nextDate = getNextDayDate(state);
  const seasonChanged = nextDate.season !== state.season;
  state.day = nextDate.day;
  state.season = nextDate.season;
  state.year = nextDate.year;
  state.totalDays += 1;
  state.timeMinutes = passedOut ? START_DAY_MINUTE + 90 : START_DAY_MINUTE;
  state.energy = passedOut ? Math.round(state.maxEnergy * 0.65) : state.maxEnergy;
  state.hunger = Math.max(45, state.hunger - 20);
  state.currentScene = 'home_interior';
  state.playerX = 4 * 32;
  state.playerY = 5 * 32;
  state.drivingVehicleUid = null;
  state.shopQueue = [];
  state.dailyCustomerCooldown = 18;
  state.npcGiftedToday = {};

  // Deliver Cargo Boxes that reached arrivalDay!
  let deliveredCount = 0;
  for (const box of state.cargoBoxes || []) {
    if (!box.delivered && !box.opened && state.totalDays >= box.arrivalDay) {
      box.delivered = true;
      deliveredCount += 1;
    }
  }
  if (deliveredCount > 0) {
    notify(`📦 ${deliveredCount} adet kargo kutun kapına geldi! Kutuya tıklayıp istediğin yerde aç!`, 'good');
  }

  // Refresh Daily Junkyard 3 random salvageable parts & Hurdacı Rıza's stock!
  state.scrapNodes = generateDailyScrapNodes(state.totalDays);
  state.junkDealerStock = generateJunkDealerStock(state.totalDays);

  // Shift economy every 2 days or on season change
  if (state.totalDays % 2 === 0 || seasonChanged) {
    state.carDemand = rollCarDemand(state.season);
    state.rivalPrices = rollRivalPrices();
    state.fuelPricePerLiter = Math.round(39 + Math.random() * 12);
  }
  state.usedMarket = generateUsedMarket(state.totalDays);

  // Process listed cars for sale -> offers depend heavily on carDemand!
  for (const v of state.vehicles) {
    if (!v.forSale) continue;
    v.daysListed += 1;
    const demand = state.carDemand[v.category] ?? 1.0;
    const fairVal = estimateCarFairValue(state, v);
    const priceRatio = v.askingPrice / Math.max(1000, fairVal);

    // If demand is low or asking price is too high, very low chance of getting an offer (elinde kalma riski!)
    const offerChance = Math.max(0.08, Math.min(0.88, demand * 0.62 - (priceRatio - 1) * 0.7));
    if (Math.random() < offerChance) {
      const buyer = CUSTOMER_NAMES[Math.floor(Math.random() * CUSTOMER_NAMES.length)];
      // Low demand buyers lowball harshly!
      const haggle = demand < 0.85 ? 0.72 + Math.random() * 0.16 : 0.88 + Math.random() * 0.15;
      const offerAmt = Math.round((Math.min(v.askingPrice, fairVal * 1.12) * haggle) / 100) * 100;
      v.pendingOffer = {
        buyerName: buyer,
        amount: offerAmt,
        message:
          demand < 0.85
            ? 'Bu kasaya şu an talep çok düşük, en fazla bu kadar veririm.'
            : 'Araç hoşuma gitti, nakit hazırım!',
        expiresDay: state.totalDays + 2,
      };
    } else if (v.pendingOffer && v.pendingOffer.expiresDay <= state.totalDays) {
      v.pendingOffer = undefined;
    }
  }

  // Deliver overnight orders
  checkPendingOrders(state, notify);

  // Roll tonight's street race
  state.nightRace = rollNightRace();

  // Reset daily stats
  state.todayStats = {
    incomeJobs: 0,
    incomeSales: 0,
    incomeRaces: 0,
    expenseParts: 0,
    expenseFoodFuel: 0,
    jobsCompleted: 0,
  };

  saveGame(state);
}

export function getDemandLabel(mult: number): { text: string; color: string } {
  if (mult >= 1.28) return { text: 'PATLAMA 🔥', color: '#45d46e' };
  if (mult >= 1.08) return { text: 'Yüksek ↑', color: '#8ad445' };
  if (mult >= 0.88) return { text: 'Normal →', color: '#e6c85c' };
  if (mult >= 0.7) return { text: 'Düşük ↓', color: '#e07b38' };
  return { text: 'ÇÖKÜŞ ⚠ (Elde Kalabilir!)', color: '#e04238' };
}

// =============================================================================
// MEGA EXPANSION SIMULATION SYSTEMS:
// Gifts, Commercial Businesses, Junkyard Salvage, Tuner Mod Shops, Barber & Clothes
// =============================================================================

export function giveGiftToNpc(
  state: GameState,
  npc: NpcDef,
  itemId: string,
  notify: NotifyFn
): { ok: boolean; reactionText: string } {
  if (!state.npcGiftedToday) state.npcGiftedToday = {};
  if (state.npcGiftedToday[npc.id]) {
    notify(`${npc.name} bugün zaten hediyesini aldı, yarın tekrar dene!`, 'info');
    return { ok: false, reactionText: '' };
  }
  const giftDef = GIFT_CATALOG.find((g) => g.id === itemId);
  if (!giftDef) return { ok: false, reactionText: '' };
  const store = giftDef.source === 'pantry' ? state.pantry : state.parts;
  if ((store[itemId] || 0) < 1) {
    notify(`Çantanda ${giftDef.name} yok!`, 'bad');
    return { ok: false, reactionText: '' };
  }
  store[itemId] -= 1;
  state.npcGiftedToday[npc.id] = true;

  let delta = 1;
  let reactionText = 'Çok düşüncelisin, teşekkür ederim!';
  if (npc.lovedGifts?.includes(itemId)) {
    delta = 4;
    reactionText = `VAY BE! ${giftDef.name} en sevdiğim şeydir! Seni tüm mahalleye öveceğim! ♥♥`;
    audio.levelUp();
  } else if (npc.likedGifts?.includes(itemId)) {
    delta = 2;
    reactionText = `Ne güzel bir sürpriz! ${giftDef.name} çok hoşuma gitti, sağ olasın! ♥`;
    audio.cash();
  } else if (npc.dislikedGifts?.includes(itemId)) {
    delta = -1;
    reactionText = `Hımm... ${giftDef.name} pek bana göre değil ama yine de sağ ol.`;
    audio.click();
  } else {
    audio.click();
  }

  state.npcFriendship[npc.id] = Math.max(0, (state.npcFriendship[npc.id] || 0) + delta);
  if (delta >= 2) {
    state.reputation = Math.min(100, state.reputation + 1);
  }
  notify(
    `${npc.name}: ${delta >= 4 ? 'BAYILDI (+4 ♥)' : delta >= 2 ? 'SEVİNDİ (+2 ♥)' : delta > 0 ? 'Teşekkür etti (+1 ♥)' : 'Pek beğenmedi (-1)'}`,
    delta >= 2 ? 'good' : delta < 0 ? 'warn' : 'info'
  );
  return { ok: true, reactionText };
}

export function openCommercialBusiness(
  state: GameState,
  slotId: string,
  businessType: BusinessType,
  mode: 'rent' | 'buy',
  notify: NotifyFn
): boolean {
  const slot = (state.businesses || []).find((b) => b.id === slotId);
  if (!slot || slot.status !== 'vacant') {
    notify('Bu dükkan şu an kiralanamaz!', 'warn');
    return false;
  }
  const info = BUSINESS_TYPE_INFO[businessType];
  const upfront = mode === 'buy' ? slot.buyPrice + info.setupCost : slot.dailyRent * 3 + info.setupCost;
  if (state.money < upfront) {
    notify(`Yetersiz bakiye! Gereken: ${upfront.toLocaleString('tr-TR')} TL`, 'bad');
    return false;
  }
  state.money -= upfront;
  slot.status = mode === 'buy' ? 'player_owned' : 'player_rented';
  slot.businessType = businessType;
  slot.daysVacant = 0;
  audio.levelUp();
  const syn = info.synergy[slot.district];
  notify(
    `🏢 ${info.name} açıldı! (${mode === 'buy' ? 'Mülk Sahibi' : `Kira: ${slot.dailyRent} TL/gün`}) ${syn < 0.5 ? '⚠ UYARI: Konum bu iş için zayıf!' : '🔥 Konum harika!'}`,
    syn < 0.5 ? 'warn' : 'good'
  );
  return true;
}

export function closeCommercialBusiness(state: GameState, slotId: string, notify: NotifyFn) {
  const slot = (state.businesses || []).find((b) => b.id === slotId);
  if (!slot) return;
  if (slot.status === 'player_owned') {
    const refund = Math.round(slot.buyPrice * 0.72);
    state.money += refund;
    notify(`${slot.name} satıldı (+${refund.toLocaleString('tr-TR')} TL).`, 'info');
  } else {
    notify(`${slot.name} kira sözleşmesi feshedildi.`, 'info');
  }
  slot.status = 'vacant';
  slot.businessType = undefined;
  slot.daysVacant = 1;
  slot.lastDailyProfit = undefined;
}

export function salvageScrapNode(
  state: GameState,
  nodeId: string,
  bonusQuality: number,
  notify: NotifyFn
): boolean {
  const node = (state.scrapNodes || []).find((n) => n.id === nodeId && !n.salvaged);
  if (!node) return false;
  if (state.energy < 6) {
    notify('Çok yorgunsun! Hurda sökmek için biraz dinlen.', 'warn');
    return false;
  }
  node.salvaged = true;
  state.energy = Math.max(0, state.energy - 6);
  state.timeMinutes += 15;
  const finalCond = Math.min(98, Math.round(node.condition + (bonusQuality > 1.15 ? 8 : 0)));
  if (!state.usedParts) state.usedParts = [];
  state.usedParts.push({
    uid: `up_${Date.now()}_${Math.floor(Math.random() * 999)}`,
    partId: node.partId,
    condition: finalCond,
  });
  audio.wrench();
  grantXp(state, 20, notify);
  notify(
    `♻️ Hurdalıktan bulundu: ${PART_MAP[node.partId]?.name ?? node.partId} (Kondisyon %${finalCond})! Garajda kullanabilir veya satabilirsin.`,
    'good'
  );
  return true;
}

export function buyJunkPart(state: GameState, junkId: string, notify: NotifyFn): boolean {
  const idx = (state.junkDealerStock || []).findIndex((j) => j.id === junkId);
  if (idx === -1) return false;
  const item = state.junkDealerStock![idx];
  if (state.money < item.price) {
    notify('Yetersiz bakiye!', 'bad');
    return false;
  }
  state.money -= item.price;
  if (!state.usedParts) state.usedParts = [];
  state.usedParts.push({
    uid: `up_b_${Date.now()}_${Math.floor(Math.random() * 999)}`,
    partId: item.partId,
    condition: item.condition,
  });
  state.junkDealerStock!.splice(idx, 1);
  audio.cash();
  notify(
    `♻️ Hurdacı Rıza’dan alındı: ${PART_MAP[item.partId]?.name} (%${item.condition}) -${item.price} TL`,
    'good'
  );
  return true;
}

export function sellUsedPart(
  state: GameState,
  usedPartUid: string,
  shopMultiplier: number,
  notify: NotifyFn
): boolean {
  const idx = (state.usedParts || []).findIndex((u) => u.uid === usedPartUid);
  if (idx === -1) return false;
  const item = state.usedParts![idx];
  const base = PART_MAP[item.partId]?.basePrice ?? 300;
  const payout = Math.max(30, Math.round((base * (0.2 + (item.condition / 100) * 0.55) * shopMultiplier) / 5) * 5);
  state.money += payout;
  state.todayStats.incomeSales += payout;
  state.usedParts!.splice(idx, 1);
  audio.cash();
  notify(`💰 Çıkma ${PART_MAP[item.partId]?.name} (%${item.condition}) satıldı! +${payout} TL`, 'good');
  return true;
}

export function repairVehicleWithUsedPart(
  state: GameState,
  vehicleUid: string,
  usedPartUid: string,
  notify: NotifyFn
): boolean {
  const v = state.vehicles.find((x) => x.uid === vehicleUid);
  const idx = (state.usedParts || []).findIndex((u) => u.uid === usedPartUid);
  if (!v || idx === -1) return false;
  if (state.energy < 10) {
    notify('Çok yorgunsun!', 'warn');
    return false;
  }
  const part = state.usedParts![idx];
  state.usedParts!.splice(idx, 1);
  state.energy = Math.max(0, state.energy - 10);
  state.timeMinutes += 35;
  const gain = Math.max(8, Math.round(8 + (part.condition / 100) * 28));
  v.condition = Math.min(100, v.condition + gain);
  audio.wrench();
  grantXp(state, 24, notify);
  notify(
    `🔧 Çıkma ${PART_MAP[part.partId]?.name} (%${part.condition}) ile ${v.name} onarıldı! (+%${gain} kondisyon)`,
    'good'
  );
  return true;
}

export function applyTunerShopMod(
  state: GameState,
  vehicleUid: string,
  shopKind: 'paint' | 'body' | 'neon' | 'engine',
  itemId: string,
  notify: NotifyFn
): boolean {
  const v = state.vehicles.find((x) => x.uid === vehicleUid);
  if (!v) return false;
  if (!v.tunerMods) v.tunerMods = {};

  if (shopKind === 'paint') {
    const item = TUNER_PAINT_CATALOG.find((x) => x.id === itemId);
    if (!item) return false;
    if (state.money < item.price) return notify('Yetersiz bakiye!', 'bad'), false;
    state.money -= item.price;
    v.color = item.color;
    v.tunerMods.paintColor = item.color;
    v.tunerMods.stripeColor = item.stripe;
    v.investedCost += item.price;
    if (!v.mods.includes(item.name)) v.mods.push(item.name);
    audio.cash();
    grantXp(state, 35, notify);
    notify(`🎨 ${v.name} yeni rengine boyandı: ${item.name}!`, 'good');
    return true;
  }

  if (shopKind === 'body') {
    const item = TUNER_BODY_CATALOG.find((x) => x.id === itemId);
    if (!item) return false;
    if (state.money < item.price) return notify('Yetersiz bakiye!', 'bad'), false;
    state.money -= item.price;
    if (item.key === 'bodykit') v.tunerMods.bodykit = item.value as 'street' | 'widebody';
    else if (item.key === 'wing') v.tunerMods.wing = item.value as 'lip' | 'gt_wing';
    else if (item.key === 'carbonHood') v.tunerMods.carbonHood = true;
    v.handling = Number((v.handling + item.handlingBonus).toFixed(2));
    v.investedCost += item.price;
    if (!v.mods.includes(item.name)) v.mods.push(item.name);
    audio.wrench();
    grantXp(state, 45, notify);
    notify(`🛡 ${v.name} kaporta güncellendi: ${item.name}!`, 'good');
    return true;
  }

  if (shopKind === 'neon') {
    const item = TUNER_NEON_CATALOG.find((x) => x.id === itemId);
    if (!item) return false;
    if (state.money < item.price) return notify('Yetersiz bakiye!', 'bad'), false;
    state.money -= item.price;
    if (item.key === 'underglow') v.tunerMods.underglow = item.value as string;
    else if (item.key === 'xenon') v.tunerMods.xenon = true;
    else if (item.key === 'subwoofer') {
      v.tunerMods.subwoofer = true;
      state.reputation = Math.min(100, state.reputation + 2);
    }
    v.investedCost += item.price;
    if (!v.mods.includes(item.name)) v.mods.push(item.name);
    audio.levelUp();
    grantXp(state, 40, notify);
    notify(`💡 ${v.name} ışık & ses takıldı: ${item.name}!`, 'good');
    return true;
  }

  if (shopKind === 'engine') {
    const item = TUNER_ENGINE_CATALOG.find((x) => x.id === itemId);
    if (!item) return false;
    if (v.tunerMods[item.key]) {
      notify('Bu motor yükseltmesi zaten takılı!', 'info');
      return false;
    }
    if (state.money < item.price) return notify('Yetersiz bakiye!', 'bad'), false;
    state.money -= item.price;
    v.tunerMods[item.key] = true;
    v.maxSpeed += item.speed;
    v.accel += item.accel;
    if ('handling' in item && item.handling) v.handling = Number((v.handling + item.handling).toFixed(2));
    v.investedCost += item.price;
    if (!v.mods.includes(item.name)) v.mods.push(item.name);
    audio.wrench();
    grantXp(state, 70, notify);
    notify(`🔥 ${v.name} güçlendirildi: ${item.name}! (+${item.speed} hız)`, 'good');
    return true;
  }

  return false;
}

export function buyOrEquipClothes(state: GameState, outfitId: string, notify: NotifyFn): boolean {
  const item = CLOTHES_CATALOG.find((c) => c.id === outfitId);
  if (!item) return false;
  if (!state.appearance) state.appearance = createDefaultAppearance();
  if (!state.ownedClothes) state.ownedClothes = ['outfit_mechanic'];
  const owned = state.ownedClothes.includes(outfitId);
  if (!owned) {
    if (state.money < item.price) {
      notify('Yetersiz bakiye!', 'bad');
      return false;
    }
    state.money -= item.price;
    state.ownedClothes.push(outfitId);
    if (outfitId === 'outfit_boss') state.reputation = Math.min(100, state.reputation + 2);
    audio.cash();
  } else {
    audio.click();
  }
  state.appearance.shirtColor = item.shirt;
  state.appearance.pantsColor = item.pants;
  state.appearance.hatStyle = item.hat;
  notify(`👕 ${item.name} giyildi!`, 'good');
  return true;
}

export function buyOrEquipShoes(state: GameState, shoeId: string, notify: NotifyFn): boolean {
  const item = SHOES_CATALOG.find((c) => c.id === shoeId);
  if (!item) return false;
  if (!state.appearance) state.appearance = createDefaultAppearance();
  if (!state.ownedShoes) state.ownedShoes = ['shoe_boot'];
  const owned = state.ownedShoes.includes(shoeId);
  if (!owned) {
    if (state.money < item.price) {
      notify('Yetersiz bakiye!', 'bad');
      return false;
    }
    state.money -= item.price;
    state.ownedShoes.push(shoeId);
    audio.cash();
  } else {
    audio.click();
  }
  state.appearance.shoeColor = item.color;
  state.appearance.walkSpeedBonus = item.speedBonus;
  notify(`👟 ${item.name} giyildi! (Yürüme Hızı +${item.speedBonus})`, 'good');
  return true;
}

export function applyBarberService(
  state: GameState,
  opts: {
    hairStyle?: 'short' | 'spiky' | 'long' | 'fade' | 'bald';
    hairColor?: string;
    beardStyle?: 'none' | 'stubble' | 'mustache' | 'full_beard';
    hatOff?: boolean;
  },
  notify: NotifyFn
): boolean {
  if (!state.appearance) state.appearance = createDefaultAppearance();
  let cost = 0;
  if (opts.hairStyle) {
    cost = BARBER_HAIR_STYLES.find((h) => h.id === opts.hairStyle)?.price ?? 150;
  } else if (opts.hairColor) {
    cost = 140;
  } else if (opts.beardStyle) {
    cost = BARBER_BEARD_STYLES.find((b) => b.id === opts.beardStyle)?.price ?? 100;
  }
  if (state.money < cost) {
    notify('Berber ücreti için paran yetmiyor!', 'bad');
    return false;
  }
  state.money -= cost;
  if (opts.hairStyle) {
    state.appearance.hairStyle = opts.hairStyle;
    state.appearance.hatStyle = 'none'; // Take off cap so new haircut shines!
  }
  if (opts.hairColor) {
    state.appearance.hairColor = opts.hairColor;
    state.appearance.hatStyle = 'none';
  }
  if (opts.beardStyle) {
    state.appearance.beardStyle = opts.beardStyle;
  }
  if (opts.hatOff) state.appearance.hatStyle = 'none';
  audio.cash();
  notify(`💈 Sıhhatler olsun! Yeni stilin harika oldu (-${cost} TL).`, 'good');
  return true;
}
