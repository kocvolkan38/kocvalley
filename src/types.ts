export type SceneId =
  | 'home_yard'
  | 'home_interior'
  | 'home_garage'
  | 'town_center'
  | 'industrial_zone'
  | 'valley_highway'
  | 'hurdalik'
  | 'repair_shop'
  | 'market_interior'
  | 'restaurant_interior'
  | 'rival_hasan'
  | 'rival_simsek'
  | 'gas_station_shop'
  | 'barber_interior'
  | 'clothes_interior'
  | 'shoes_interior'
  | 'furniture_interior'
  | 'appliances_interior'
  | 'parts_shop_interior'
  | 'tuner_paint_interior'
  | 'tuner_body_interior'
  | 'tuner_neon_interior'
  | 'tuner_engine_interior'
  | 'junk_shack_interior'
  | 'world_map';

export type ExteriorSceneId =
  | 'home_yard'
  | 'town_center'
  | 'industrial_zone'
  | 'valley_highway'
  | 'hurdalik';

export type Season = 'spring' | 'summer' | 'autumn' | 'winter';
export type Direction = 'down' | 'up' | 'left' | 'right';

export type CarCategory = 'scooter' | 'classic' | 'economy' | 'sedan' | 'suv' | 'sport' | 'commercial' | 'tuner';

export type PhoneTheme = 'blue' | 'amoled' | 'gold' | 'tuner';
export type PhoneWallpaper = 'sunset' | 'neon' | 'forest' | 'cyber' | 'wood' | 'dark';

export interface PlayerAppearance {
  shirtColor: string;
  pantsColor: string;
  shoeColor: string;
  hatStyle: 'cap_red' | 'cap_black' | 'beanie' | 'none';
  hairStyle: 'short' | 'spiky' | 'long' | 'fade' | 'bald';
  hairColor: string;
  beardStyle: 'none' | 'stubble' | 'mustache' | 'full_beard';
  walkSpeedBonus: number;
}

export interface TunerMods {
  paintColor?: string;
  stripeColor?: string | null;
  bodykit?: 'none' | 'street' | 'widebody';
  wing?: 'none' | 'lip' | 'gt_wing';
  carbonHood?: boolean;
  underglow?: string | null;
  xenon?: boolean;
  subwoofer?: boolean;
  turbo?: boolean;
  nos?: boolean;
  coilover?: boolean;
  exhaust?: boolean;
}

export type BusinessType =
  | 'oto_yikama'
  | 'oto_elektrik'
  | 'kafe_tost'
  | 'oto_galeri'
  | 'modifiye_studyo'
  | 'market_bufe';

export interface BusinessSlot {
  id: string;
  name: string;
  district: 'town_center' | 'industrial_zone' | 'valley_highway';
  buildingLabelKey: string;
  baseRent: number;
  dailyRent: number;
  buyPrice: number;
  status: 'ai_open' | 'vacant' | 'player_rented' | 'player_owned';
  aiName?: string;
  businessType?: BusinessType;
  daysVacant: number;
  lastDailyProfit?: number;
}

export interface CargoBox {
  id: string;
  itemKind: 'home' | 'shop';
  itemId: string;
  name: string;
  arrivalDay: number;
  delivered: boolean;
  opened: boolean;
  source: 'store_heavy' | 'online';
}

export interface ScrapNode {
  id: string;
  x: number;
  y: number;
  partId: string;
  condition: number; // 20..95
  salvaged: boolean;
}

export interface UsedPartItem {
  uid: string;
  partId: string;
  condition: number; // 20..95
}

export interface JunkDealerItem {
  id: string;
  partId: string;
  condition: number;
  price: number;
}

export interface PartDef {
  id: string;
  name: string;
  basePrice: number;
  category: 'maintenance' | 'mechanical' | 'tuning' | 'restoration';
  iconColor: string;
}

export interface ServiceDef {
  id: string;
  name: string;
  minLevel: number;
  isMod?: boolean;
  parts: Record<string, number>;
  marketPrice: number;
  baseMinutes: number; // in-game minutes
  energyCost: number;
  xpReward: number;
  description: string;
}

export interface FurnitureDef {
  id: string;
  name: string;
  price: number;
  minLevel: number;
  slot:
    | 'desk'
    | 'computer'
    | 'tools'
    | 'lift'
    | 'climate'
    | 'lounge'
    | 'decor';
  tier: number;
  speedBonus: number; // e.g. 0.15 = +15%
  prestigeBonus: number; // allows higher pricing without losing demand
  partDiscount: number; // e.g. 0.10 = 10% cheaper parts
  negatesSeasonPenalty?: boolean;
  unlocksOnlinePC?: boolean;
  instantDelivery?: boolean;
  description: string;
  tileX: number;
  tileY: number;
}

export interface HomeItemDef {
  id: string;
  name: string;
  price: number;
  kind: 'appliance' | 'decor';
  unlocksAppliance?: 'toaster' | 'oven' | 'espresso';
  maxEnergyBonus?: number;
  xpBonusPct?: number;
  isHeavy?: boolean;
  description: string;
}

export interface FoodItemDef {
  id: string;
  name: string;
  price: number;
  energy: number;
  hunger: number; // restores fullness (0..100)
  source: 'market' | 'recipe' | 'restaurant' | 'street_morning' | 'street_night';
  appliance?: 'stove' | 'toaster' | 'oven' | 'espresso';
  ingredients?: Record<string, number>;
  iconColor: string;
  description: string;
}

export interface ApprenticeTemplate {
  id: string;
  name: string;
  bio: string;
  shirtColor: string;
  hairColor: string;
  dailyWage: number;
  dailyFoodCost: number;
  hireFee: number;
  intelligence: number; // 1..10 -> XP rate
  craft: number; // 1..10 -> quality/tips/max job level
  speed: number; // 1..10 -> work speed
}

export interface ApprenticeState extends ApprenticeTemplate {
  level: number;
  xp: number;
  hiredDay: number;
  morale: number; // 0..100
  x: number;
  y: number;
}

export interface CarModelDef {
  id: string;
  name: string;
  brand: string;
  category: CarCategory;
  newPrice: number;
  baseUsedPrice: number;
  maxSpeed: number; // pixels/sec
  accel: number;
  handling: number;
  maxFuel: number;
  fuelBurn: number; // per 100px driven
  colors: string[];
  description: string;
}

export interface OwnedVehicle {
  uid: string;
  modelId: string;
  name: string;
  category: CarCategory;
  color: string;
  isHeritage?: boolean;
  heritageStage?: number; // 0 (scrap) to 6 (fully restored)
  condition: number; // 0..100
  fuel: number; // 0..maxFuel
  maxFuel: number;
  maxSpeed: number;
  accel: number;
  handling: number;
  purchasePrice: number;
  investedCost: number;
  mods: string[];
  tunerMods?: TunerMods;
  forSale: boolean;
  askingPrice: number;
  daysListed: number;
  pendingOffer?: {
    buyerName: string;
    amount: number;
    message: string;
    expiresDay: number;
  };
  parkedScene: SceneId;
}

export interface UsedCarListing {
  id: string;
  modelId: string;
  name: string;
  category: CarCategory;
  color: string;
  condition: number;
  km: number;
  price: number;
  sellerNote: string;
  hiddenIssue?: string;
}

export interface HeritageStageDef {
  stage: number;
  title: string;
  minLevel: number;
  parts: Record<string, number>;
  energyCost: number;
  minutes: number;
  xpReward: number;
  description: string;
}

export interface CustomerJob {
  id: string;
  customerName: string;
  carName: string;
  carColor: string;
  serviceId: string;
  quotedPrice: number;
  patience: number; // 0..100
  maxPatience: number;
  progress: number; // 0..100
  requiredMinutes: number;
  started: boolean;
  isHomeJob?: boolean;
  targetVehicleUid?: string;
}

export interface PendingOrder {
  id: string;
  partId: string;
  qty: number;
  cost: number;
  arrivalDay: number;
  arrivalMinute: number;
}

export interface NpcScheduleEntry {
  startMin: number;
  endMin: number;
  scene: SceneId;
  x: number;
  y: number;
  activity: string;
}

export interface NpcDef {
  id: string;
  name: string;
  role: string;
  shirtColor: string;
  pantsColor: string;
  hairColor: string;
  skinColor: string;
  dialogues: {
    morning: string[];
    day: string[];
    evening: string[];
    night: string[];
  };
  schedule: NpcScheduleEntry[];
  rivalShopId?: 'rival_hasan' | 'rival_simsek';
  vendorType?: 'street_morning' | 'street_night';
  lovedGifts?: string[];
  likedGifts?: string[];
  dislikedGifts?: string[];
}

export interface ScenarioQuest {
  id: string;
  title: string;
  giverNpcId: string;
  description: string;
  triggerMinLevel?: number;
  triggerDay?: number;
  dialogueLines: string[];
  rewardMoney?: number;
  rewardXp?: number;
  completed?: boolean;
}

export interface StreetRaceEvent {
  active: boolean;
  scene: ExteriorSceneId;
  routeName: string;
  entryFee: number;
  prizeMoney: number;
  startX: number;
  startY: number;
  checkpoints: { x: number; y: number }[];
  finishX: number;
  finishY: number;
  completedTonight: boolean;
}

export interface ActiveRaceState {
  running: boolean;
  countdown: number;
  checkpointIndex: number;
  elapsedSec: number;
  rivals: {
    name: string;
    color: string;
    x: number;
    y: number;
    angle: number;
    speed: number;
    maxSpeed: number;
    checkpointIndex: number;
    finished: boolean;
    finishTime: number;
  }[];
  playerFinished: boolean;
  playerFinishTime: number;
}

export interface DailyReport {
  day: number;
  season: Season;
  year: number;
  incomeJobs: number;
  incomeSales: number;
  incomeRaces: number;
  incomeBusinesses?: number;
  expenseParts: number;
  expenseRent: number;
  expenseApprentices: number;
  expenseFoodFuel: number;
  jobsCompleted: number;
  passedOut?: boolean;
}

export interface GameState {
  version: number;
  playerName: string;
  shopName: string;
  money: number;
  level: number;
  xp: number;
  reputation: number; // 0..100
  energy: number; // 0..100
  maxEnergy: number;
  hunger: number; // 0..100 (100 = tok, 0 = aç)
  day: number; // 1..14 per season
  totalDays: number;
  season: Season;
  year: number;
  timeMinutes: number; // 420 (07:00) .. 1560 (02:00)
  currentScene: SceneId;
  playerX: number;
  playerY: number;
  playerDir: Direction;
  drivingVehicleUid: string | null;
  vehicleAngle: number;
  vehicleSpeed: number;

  // Inventory
  parts: Record<string, number>;
  pantry: Record<string, number>; // groceries + snacks
  pendingOrders: PendingOrder[];

  // Shop
  servicePrices: Record<string, number>;
  rivalPrices: {
    hasan: Record<string, number>;
    simsek: Record<string, number>;
  };
  ownedFurniture: string[];
  ownedHomeItems: string[];
  shopQueue: CustomerJob[];
  activeJob: CustomerJob | null;
  apprentices: ApprenticeState[];
  dailyCustomerCooldown: number;
  shopOpen: boolean;

  // Vehicles & Car Market
  vehicles: OwnedVehicle[];
  usedMarket: UsedCarListing[];
  carDemand: Record<CarCategory, number>; // 0.55 (çöküş) .. 1.45 (patlama)
  fuelPricePerLiter: number;

  // NPCs & Extensible Scenarios
  npcFriendship: Record<string, number>;
  npcGiftedToday?: Record<string, boolean>;
  completedScenarios: string[];
  activeScenarioId: string | null;
  scenarioFlags: Record<string, boolean | number | string>;

  // Player Appearance & Wardrobe
  appearance?: PlayerAppearance;
  ownedClothes?: string[];
  ownedShoes?: string[];

  // Commercial Businesses (Rentable/Buyable Shops + AI Turnover)
  businesses?: BusinessSlot[];

  // Cargo Boxes & Free Interior Furniture Placement
  cargoBoxes?: CargoBox[];
  placedPositions?: Record<string, { scene: SceneId; x: number; y: number }>;

  // Junkyard Salvage & Variable-Condition Used Parts
  scrapNodes?: ScrapNode[];
  usedParts?: UsedPartItem[];
  junkDealerStock?: JunkDealerItem[];

  // Android Phone Customization
  phoneTheme?: PhoneTheme;
  phoneWallpaper?: PhoneWallpaper;

  // Street Race
  nightRace: StreetRaceEvent;

  // Accounting for today
  todayStats: {
    incomeJobs: number;
    incomeSales: number;
    incomeRaces: number;
    expenseParts: number;
    expenseFoodFuel: number;
    jobsCompleted: number;
  };
  lastReport: DailyReport | null;

  // Settings & Accessibility (gameaccessibilityguidelines.com)
  soundMuted: boolean;
  musicMuted?: boolean;
  highContrastFont?: boolean;
  forceTouchControls: boolean;
}
