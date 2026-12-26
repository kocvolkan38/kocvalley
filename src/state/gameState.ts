import {
  CAR_MODELS,
  CAR_MODEL_MAP,
  DAYS_PER_SEASON,
  FURNITURE_MAP,
  SERVICES,
  START_DAY_MINUTE,
} from '../data/catalog';
import {
  BusinessSlot,
  CarCategory,
  ExteriorSceneId,
  GameState,
  JunkDealerItem,
  OwnedVehicle,
  PlayerAppearance,
  ScrapNode,
  Season,
  StreetRaceEvent,
  UsedCarListing,
} from '../types';

export const SAVE_KEY = 'kocvalley_save_v1';

export const RACE_ROUTES: Array<{
  scene: ExteriorSceneId;
  routeName: string;
  entryFee: number;
  prizeMoney: number;
  startX: number;
  startY: number;
  checkpoints: { x: number; y: number }[];
  finishX: number;
  finishY: number;
}> = [
  {
    scene: 'valley_highway',
    routeName: 'Vadi Çevre Yolu Sprint',
    entryFee: 350,
    prizeMoney: 1850,
    startX: 10,
    startY: 18,
    checkpoints: [
      { x: 28, y: 18 },
      { x: 46, y: 18 },
      { x: 46, y: 9 },
      { x: 26, y: 9 },
    ],
    finishX: 10,
    finishY: 9,
  },
  {
    scene: 'industrial_zone',
    routeName: 'Sanayi Gece Drift Turu',
    entryFee: 450,
    prizeMoney: 2300,
    startX: 10,
    startY: 15,
    checkpoints: [
      { x: 32, y: 15 },
      { x: 54, y: 15 },
      { x: 54, y: 29 },
      { x: 30, y: 29 },
    ],
    finishX: 10,
    finishY: 29,
  },
  {
    scene: 'town_center',
    routeName: 'Kasaba Bulvarı Kaçışı',
    entryFee: 500,
    prizeMoney: 2600,
    startX: 10,
    startY: 22,
    checkpoints: [
      { x: 32, y: 22 },
      { x: 52, y: 22 },
      { x: 52, y: 12 },
      { x: 30, y: 12 },
    ],
    finishX: 10,
    finishY: 12,
  },
];

export function createDefaultAppearance(): PlayerAppearance {
  return {
    shirtColor: '#2c6da8',
    pantsColor: '#1f2d3d',
    shoeColor: '#693d22',
    hatStyle: 'cap_red',
    hairStyle: 'short',
    hairColor: '#2e2017',
    beardStyle: 'none',
    walkSpeedBonus: 0,
  };
}

export function createInitialBusinesses(): BusinessSlot[] {
  return [
    {
      id: 'biz_town_west',
      name: 'Kasaba Meydanı Köşe Dükkan',
      district: 'town_center',
      buildingLabelKey: 'KİRALIK DÜKKAN #1',
      baseRent: 280,
      dailyRent: 280,
      buyPrice: 18000,
      status: 'vacant',
      daysVacant: 1,
    },
    {
      id: 'biz_town_east',
      name: 'Kasaba Bulvar Dükkanı',
      district: 'town_center',
      buildingLabelKey: 'ÇİÇEK KAFE',
      baseRent: 320,
      dailyRent: 320,
      buyPrice: 22000,
      status: 'ai_open',
      aiName: 'Çiçek Kafe (Esnaf)',
      daysVacant: 0,
    },
    {
      id: 'biz_ind_1',
      name: 'Sanayi Giriş Atölyesi',
      district: 'industrial_zone',
      buildingLabelKey: 'KİRALIK ATÖLYE #1',
      baseRent: 360,
      dailyRent: 360,
      buyPrice: 26000,
      status: 'vacant',
      daysVacant: 2,
    },
    {
      id: 'biz_ind_2',
      name: 'Sanayi Doğu Garaj Dükkanı',
      district: 'industrial_zone',
      buildingLabelKey: 'YILDIZ ELEKTRİK',
      baseRent: 390,
      dailyRent: 390,
      buyPrice: 29000,
      status: 'ai_open',
      aiName: 'Yıldız Oto Elektrik (Esnaf)',
      daysVacant: 0,
    },
    {
      id: 'biz_valley_1',
      name: 'Vadi Yolu İstasyon Yanı',
      district: 'valley_highway',
      buildingLabelKey: 'KİRALIK YOL DÜKKANI',
      baseRent: 300,
      dailyRent: 300,
      buyPrice: 21000,
      status: 'vacant',
      daysVacant: 1,
    },
  ];
}

const SALVAGE_PART_IDS = [
  'motor_oil',
  'filter_kit',
  'brake_pad',
  'antifreeze_can',
  'battery_plugs',
  'tire_set',
  'clutch_kit',
  'suspension_kit',
  'body_kit_parts',
  'engine_parts',
];

const SCRAP_SPOTS = [
  { x: 10, y: 18 },
  { x: 18, y: 24 },
  { x: 26, y: 12 },
  { x: 33, y: 20 },
  { x: 39, y: 26 },
  { x: 42, y: 11 },
  { x: 15, y: 28 },
  { x: 29, y: 28 },
];

export function generateDailyScrapNodes(day: number): ScrapNode[] {
  const spots = [...SCRAP_SPOTS].sort(() => Math.random() - 0.5).slice(0, 3);
  return spots.map((sp, i) => ({
    id: `scrap_${day}_${i}_${Math.floor(Math.random() * 999)}`,
    x: sp.x,
    y: sp.y,
    partId: SALVAGE_PART_IDS[Math.floor(Math.random() * SALVAGE_PART_IDS.length)],
    condition: Math.floor(20 + Math.random() * 76), // 20..95%
    salvaged: false,
  }));
}

export function generateJunkDealerStock(day: number): JunkDealerItem[] {
  const items: JunkDealerItem[] = [];
  for (let i = 0; i < 6; i++) {
    const partId = SALVAGE_PART_IDS[Math.floor(Math.random() * SALVAGE_PART_IDS.length)];
    const condition = Math.floor(22 + Math.random() * 72);
    const base =
      partId === 'engine_parts'
        ? 2400
        : partId === 'suspension_kit'
        ? 1350
        : partId === 'clutch_kit'
        ? 1150
        : partId === 'body_kit_parts'
        ? 1100
        : partId === 'tire_set'
        ? 950
        : partId === 'battery_plugs'
        ? 680
        : partId === 'brake_pad'
        ? 360
        : 220;
    const price = Math.max(45, Math.round((base * (0.28 + (condition / 100) * 0.52)) / 5) * 5);
    items.push({
      id: `junk_${day}_${i}_${Math.floor(Math.random() * 999)}`,
      partId,
      condition,
      price,
    });
  }
  return items;
}

export function rollNightRace(): StreetRaceEvent {
  const r = RACE_ROUTES[Math.floor(Math.random() * RACE_ROUTES.length)];
  return {
    active: false,
    scene: r.scene,
    routeName: r.routeName,
    entryFee: r.entryFee,
    prizeMoney: r.prizeMoney,
    startX: r.startX,
    startY: r.startY,
    checkpoints: r.checkpoints,
    finishX: r.finishX,
    finishY: r.finishY,
    completedTonight: false,
  };
}

export function rollCarDemand(season: Season): Record<CarCategory, number> {
  const rand = (min: number, max: number) =>
    Number((min + Math.random() * (max - min)).toFixed(2));
  const base: Record<CarCategory, number> = {
    scooter: rand(0.85, 1.15),
    classic: rand(0.65, 1.38),
    economy: rand(0.8, 1.25),
    sedan: rand(0.7, 1.3),
    suv: rand(0.6, 1.3),
    sport: rand(0.55, 1.42),
    commercial: rand(0.75, 1.32),
    tuner: rand(0.8, 1.45),
  };
  if (season === 'winter') {
    base.suv = Math.min(1.45, Number((base.suv + 0.25).toFixed(2)));
    base.sport = Math.max(0.55, Number((base.sport - 0.18).toFixed(2)));
  } else if (season === 'summer') {
    base.sport = Math.min(1.45, Number((base.sport + 0.2).toFixed(2)));
    base.tuner = Math.min(1.48, Number((base.tuner + 0.22).toFixed(2)));
    base.classic = Math.min(1.42, Number((base.classic + 0.12).toFixed(2)));
  }
  return base;
}

export function generateUsedMarket(day: number): UsedCarListing[] {
  const sellables = CAR_MODELS.filter((m) => m.category !== 'scooter');
  const notes = [
    'İlk sahibinden, ufak tefek masraflı.',
    'Motor yürür iyi, kaporta boya ister.',
    'Acil nakit ihtiyacı nedeniyle satılık!',
    'Garaj arabası ama uzun süredir yatıyor.',
    'Gençten temiz kullanılmış, pazarlık sünnettir.',
    'Hasar kayıtlı, ustasına kelepir!',
  ];
  const issues = [
    'Frenler zayıf',
    'Radyatör sızıntısı var',
    'Baskı balata bitmek üzere',
    'Ön takım ses yapıyor',
    'Boyası solmuş',
  ];

  const count = 4 + (day % 2);
  const listings: UsedCarListing[] = [];
  for (let i = 0; i < count; i++) {
    const model = sellables[Math.floor(Math.random() * sellables.length)];
    const condition = Math.floor(22 + Math.random() * 64); // 22..85
    const condFactor = 0.48 + (condition / 100) * 0.65;
    const marketNoise = 0.85 + Math.random() * 0.32;
    const price = Math.round((model.baseUsedPrice * condFactor * marketNoise) / 100) * 100;
    listings.push({
      id: `used_${day}_${i}_${Math.floor(Math.random() * 9999)}`,
      modelId: model.id,
      name: model.name,
      category: model.category,
      color: model.colors[Math.floor(Math.random() * model.colors.length)],
      condition,
      km: Math.floor((65000 + Math.random() * 210000) / 1000) * 1000,
      price,
      sellerNote: notes[Math.floor(Math.random() * notes.length)],
      hiddenIssue: condition < 55 ? issues[Math.floor(Math.random() * issues.length)] : undefined,
    });
  }
  return listings;
}

export function rollRivalPrices(): { hasan: Record<string, number>; simsek: Record<string, number> } {
  const hasan: Record<string, number> = {};
  const simsek: Record<string, number> = {};
  for (const s of SERVICES) {
    hasan[s.id] = Math.round((s.marketPrice * (0.94 + Math.random() * 0.14)) / 10) * 10;
    simsek[s.id] = Math.round((s.marketPrice * (1.02 + Math.random() * 0.16)) / 10) * 10;
  }
  return { hasan, simsek };
}

export function createInitialState(): GameState {
  const servicePrices: Record<string, number> = {};
  for (const s of SERVICES) {
    servicePrices[s.id] = s.marketPrice;
  }

  const scooterModel = CAR_MODEL_MAP['scooter_50'];
  const doganModel = CAR_MODEL_MAP['dogan_slx'];

  const scooter: OwnedVehicle = {
    uid: 'veh_scooter_1',
    modelId: scooterModel.id,
    name: scooterModel.name,
    category: 'scooter',
    color: '#d94a38',
    condition: 92,
    fuel: 24,
    maxFuel: scooterModel.maxFuel,
    maxSpeed: scooterModel.maxSpeed,
    accel: scooterModel.accel,
    handling: scooterModel.handling,
    purchasePrice: 0,
    investedCost: 0,
    mods: [],
    forSale: false,
    askingPrice: 0,
    daysListed: 0,
    parkedScene: 'home_yard',
  };

  const dogan: OwnedVehicle = {
    uid: 'veh_dogan_heritage',
    modelId: doganModel.id,
    name: 'Tofaş Doğan SLX (Dede Mirası)',
    category: 'classic',
    color: '#b82925',
    isHeritage: true,
    heritageStage: 0,
    condition: 12,
    fuel: 5,
    maxFuel: doganModel.maxFuel,
    maxSpeed: doganModel.maxSpeed,
    accel: doganModel.accel,
    handling: doganModel.handling,
    purchasePrice: 0,
    investedCost: 0,
    mods: [],
    forSale: false,
    askingPrice: 0,
    daysListed: 0,
    parkedScene: 'home_garage',
  };

  return {
    version: 1,
    playerName: 'Genç Usta',
    shopName: 'Koç Oto Tamir',
    money: 3500, // küçük başlangıç bütçesi
    level: 1,
    xp: 0,
    reputation: 15,
    energy: 100,
    maxEnergy: 100,
    hunger: 85,
    day: 1,
    totalDays: 1,
    season: 'spring',
    year: 1,
    timeMinutes: START_DAY_MINUTE,
    currentScene: 'home_yard',
    playerX: 11 * 32,
    playerY: 11 * 32,
    playerDir: 'down',
    drivingVehicleUid: null,
    vehicleAngle: 0,
    vehicleSpeed: 0,

    parts: {
      motor_oil: 2,
      filter_kit: 2,
      brake_pad: 1,
      antifreeze_can: 2,
    },
    pantry: {
      egg: 2,
      tomato: 2,
      bread: 2,
      water: 2,
    },
    pendingOrders: [],

    servicePrices,
    rivalPrices: rollRivalPrices(),
    ownedFurniture: [],
    ownedHomeItems: [],
    shopQueue: [],
    activeJob: null,
    apprentices: [],
    dailyCustomerCooldown: 20,
    shopOpen: true,

    vehicles: [scooter, dogan],
    usedMarket: generateUsedMarket(1),
    carDemand: rollCarDemand('spring'),
    fuelPricePerLiter: 44,

    npcFriendship: {},
    npcGiftedToday: {},
    completedScenarios: [],
    activeScenarioId: null,
    scenarioFlags: {},

    appearance: createDefaultAppearance(),
    ownedClothes: ['outfit_mechanic'],
    ownedShoes: ['shoe_boot'],
    businesses: createInitialBusinesses(),
    cargoBoxes: [],
    placedPositions: {},
    scrapNodes: generateDailyScrapNodes(1),
    usedParts: [],
    junkDealerStock: generateJunkDealerStock(1),
    phoneTheme: 'blue',
    phoneWallpaper: 'sunset',

    nightRace: rollNightRace(),

    todayStats: {
      incomeJobs: 0,
      incomeSales: 0,
      incomeRaces: 0,
      expenseParts: 0,
      expenseFoodFuel: 0,
      jobsCompleted: 0,
    },
    lastReport: null,

    soundMuted: false,
    musicMuted: false,
    highContrastFont: false,
    forceTouchControls: false,
  };
}

export function saveGame(state: GameState): void {
  try {
    localStorage.setItem(SAVE_KEY, JSON.stringify(state));
  } catch (e) {
    console.warn('Kayıt yapılamadı:', e);
  }
}

export function loadGame(): GameState | null {
  try {
    const raw = localStorage.getItem(SAVE_KEY);
    if (!raw) return null;
    const parsed = JSON.parse(raw) as GameState;
    if (!parsed || typeof parsed.money !== 'number') return null;
    if (!Array.isArray(parsed.ownedHomeItems)) parsed.ownedHomeItems = [];
    if (parsed.carDemand && typeof parsed.carDemand.commercial !== 'number') {
      parsed.carDemand.commercial = 1.05;
    }
    if (parsed.carDemand && typeof parsed.carDemand.tuner !== 'number') {
      parsed.carDemand.tuner = 1.15;
    }
    if (!parsed.appearance) parsed.appearance = createDefaultAppearance();
    if (!Array.isArray(parsed.ownedClothes)) parsed.ownedClothes = ['outfit_mechanic'];
    if (!Array.isArray(parsed.ownedShoes)) parsed.ownedShoes = ['shoe_boot'];
    if (!Array.isArray(parsed.businesses) || parsed.businesses.length === 0) {
      parsed.businesses = createInitialBusinesses();
    }
    if (!Array.isArray(parsed.cargoBoxes)) parsed.cargoBoxes = [];
    if (!parsed.placedPositions) parsed.placedPositions = {};
    if (!Array.isArray(parsed.scrapNodes) || parsed.scrapNodes.length === 0) {
      parsed.scrapNodes = generateDailyScrapNodes(parsed.totalDays || 1);
    }
    if (!Array.isArray(parsed.usedParts)) parsed.usedParts = [];
    if (!Array.isArray(parsed.junkDealerStock) || parsed.junkDealerStock.length === 0) {
      parsed.junkDealerStock = generateJunkDealerStock(parsed.totalDays || 1);
    }
    if (!parsed.npcGiftedToday) parsed.npcGiftedToday = {};
    if (!parsed.phoneTheme) parsed.phoneTheme = 'blue';
    if (!parsed.phoneWallpaper) parsed.phoneWallpaper = 'sunset';
    return parsed;
  } catch {
    return null;
  }
}

export function getShopBonuses(state: GameState) {
  let speedBonus = 0;
  let prestigeBonus = 0;
  let partDiscount = 0;
  let negatesSeasonPenalty = false;
  let unlocksOnlinePC = false;
  let instantDelivery = false;

  // Keep highest tier per slot
  const bySlot = new Map<string, (typeof FURNITURE_MAP)[string]>();
  for (const id of state.ownedFurniture) {
    const def = FURNITURE_MAP[id];
    if (!def) continue;
    const prev = bySlot.get(def.slot);
    if (!prev || def.tier > prev.tier) {
      bySlot.set(def.slot, def);
    }
  }

  for (const def of bySlot.values()) {
    speedBonus += def.speedBonus;
    prestigeBonus += def.prestigeBonus;
    partDiscount = Math.max(partDiscount, def.partDiscount);
    if (def.negatesSeasonPenalty) negatesSeasonPenalty = true;
    if (def.unlocksOnlinePC) unlocksOnlinePC = true;
    if (def.instantDelivery) instantDelivery = true;
  }

  return {
    speedBonus,
    prestigeBonus,
    partDiscount,
    negatesSeasonPenalty,
    unlocksOnlinePC,
    instantDelivery,
    activeFurniture: Array.from(bySlot.values()),
  };
}

export function formatTime(minutes: number): string {
  const m = Math.floor(minutes) % (24 * 60);
  const hh = Math.floor(m / 60);
  const mm = m % 60;
  return `${String(hh).padStart(2, '0')}:${String(mm).padStart(2, '0')}`;
}

export function nextSeason(s: Season): { season: Season; newYear: boolean } {
  if (s === 'spring') return { season: 'summer', newYear: false };
  if (s === 'summer') return { season: 'autumn', newYear: false };
  if (s === 'autumn') return { season: 'winter', newYear: false };
  return { season: 'spring', newYear: true };
}

export function getNextDayDate(state: GameState) {
  let day = state.day + 1;
  let season = state.season;
  let year = state.year;
  if (day > DAYS_PER_SEASON) {
    day = 1;
    const ns = nextSeason(season);
    season = ns.season;
    if (ns.newYear) year += 1;
  }
  return { day, season, year };
}
