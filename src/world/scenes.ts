import { SpriteRegistry } from '../art/assets';
import { TILE } from '../art/pixelArt';
import { ExteriorSceneId, SceneId } from '../types';

export interface SolidRect {
  x: number; // world px
  y: number;
  w: number;
  h: number;
}

export interface ScenePortal {
  x: number;
  y: number;
  w: number;
  h: number;
  targetScene: SceneId;
  targetX: number;
  targetY: number;
  label: string;
  autoTrigger?: boolean;
  allowVehicle?: boolean;
}

export interface InteractableZone {
  id: string;
  x: number;
  y: number;
  w: number;
  h: number;
  label: string;
  businessSlotId?: string;
  action:
    | 'sleep'
    | 'cook'
    | 'fridge'
    | 'heritage_car'
    | 'home_workbench'
    | 'shop_workbay'
    | 'shop_desk'
    | 'shop_customize'
    | 'apprentice_board'
    | 'used_car_market'
    | 'market_shop'
    | 'restaurant_menu'
    | 'fuel_pump'
    | 'gas_shop'
    | 'rival_prices_hasan'
    | 'rival_prices_simsek'
    | 'open_map'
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
    | 'business_slot';
}

export interface BuildingProp {
  x: number;
  y: number;
  w: number;
  h: number;
  roofColor: string;
  wallColor: string;
  label: string;
  doorTileX: number;
  hasGarageDoor?: boolean;
  isPlayerShop?: boolean;
  hasChimney?: boolean;
  businessSlotId?: string;
}

export interface SceneProp {
  sprite: keyof SpriteRegistry;
  x: number; // tile x
  y: number; // tile y
  w: number; // draw width px
  h: number; // draw height px
  solid?: boolean;
  sway?: boolean;
}

export interface SceneDef {
  id: SceneId;
  name: string;
  isExterior: boolean;
  width: number;
  height: number;
  tiles: string[][];
  solid: boolean[][];
  solidRects: SolidRect[];
  portals: ScenePortal[];
  interactables: InteractableZone[];
  buildings: BuildingProp[];
  trees: { x: number; y: number }[];
  lamps: { x: number; y: number }[];
  props: SceneProp[];
  trafficPaths?: Array<{ x: number; y: number }[]>;
  sidewalkRoutes?: Array<{ x: number; y: number }[]>;
  parkSpot?: { x: number; y: number };
}

function createGrid(w: number, h: number, fill: string): string[][] {
  return Array.from({ length: h }, () => Array.from({ length: w }, () => fill));
}

function createSolid(w: number, h: number, border = true): boolean[][] {
  return Array.from({ length: h }, (_, y) =>
    Array.from({ length: w }, (_, x) =>
      border ? x === 0 || y === 0 || x === w - 1 || y === h - 1 : false
    )
  );
}

function fillRect(grid: string[][], x: number, y: number, w: number, h: number, val: string) {
  for (let iy = y; iy < y + h; iy++) {
    if (iy < 0 || iy >= grid.length) continue;
    for (let ix = x; ix < x + w; ix++) {
      if (ix < 0 || ix >= grid[0].length) continue;
      grid[iy][ix] = val;
    }
  }
}

function setSolidRect(solid: boolean[][], x: number, y: number, w: number, h: number, val: boolean) {
  for (let iy = y; iy < y + h; iy++) {
    if (iy < 0 || iy >= solid.length) continue;
    for (let ix = x; ix < x + w; ix++) {
      if (ix < 0 || ix >= solid[0].length) continue;
      solid[iy][ix] = val;
    }
  }
}

/**
 * STRICT FULL-FOOTPRINT BUILDING COLLISION!
 * Blocks every tile AND adds a pixel-exact SolidRect matching drawPixelBuilding's visual walls
 * so the player & vehicles can NEVER clip into any building from any side!
 * Doors are interacted with cleanly from the front doormat (y = b.y + b.h).
 */
function addBuildingSolid(solid: boolean[][], solidRects: SolidRect[], b: BuildingProp) {
  setSolidRect(solid, b.x, b.y, b.w, b.h, true);
  solidRects.push({
    x: b.x * TILE - 6,
    y: b.y * TILE - 10,
    w: b.w * TILE + 12,
    h: b.h * TILE + 10,
  });
}

function buildPropColliders(
  props: SceneProp[],
  trees: { x: number; y: number }[],
  lamps: { x: number; y: number }[],
  tiles: string[][]
): SolidRect[] {
  const rects: SolidRect[] = [];
  const walkableSprites = new Set<keyof SpriteRegistry>([
    'prop_cone',
    'prop_reeds',
    'prop_pier',
    'prop_car_jack',
  ]);

  for (const p of props) {
    if (walkableSprites.has(p.sprite)) continue;
    if (p.solid === false && p.sprite === 'prop_flowerbed') continue;
    const tx = Math.floor(p.x);
    const ty = Math.floor(p.y);
    if (ty >= 0 && ty < tiles.length && tx >= 0 && tx < tiles[0].length && tiles[ty][tx] === 'road') {
      continue;
    }
    const padX = Math.max(3, p.w * 0.12);
    const baseH = Math.max(12, p.h * 0.56);
    rects.push({
      x: p.x * TILE + padX,
      y: p.y * TILE + (p.h - baseH),
      w: Math.max(10, p.w - padX * 2),
      h: baseH - 2,
    });
  }

  for (const t of trees) {
    rects.push({ x: t.x * TILE + 6, y: t.y * TILE + 12, w: 20, h: 22 });
  }

  for (const l of lamps) {
    rects.push({ x: l.x * TILE + 10, y: l.y * TILE + 14, w: 12, h: 14 });
  }

  return rects;
}

function sanitizeLamps(lamps: { x: number; y: number }[], tiles: string[][]) {
  return lamps.filter((l) => {
    const tx = Math.floor(l.x);
    const ty = Math.floor(l.y);
    if (ty < 0 || ty >= tiles.length || tx < 0 || tx >= tiles[0].length) return false;
    return tiles[ty][tx] !== 'road';
  });
}

function rectTile(tx: number, ty: number, tw: number, th: number): SolidRect {
  return { x: tx * TILE, y: ty * TILE, w: tw * TILE, h: th * TILE };
}

// =============================================================================
// 1. HOME YARD (42x28 Stardew Homestead & Quiet Neighborhood)
// =============================================================================
function buildHomeYard(): SceneDef {
  const w = 42;
  const h = 28;
  const tiles = createGrid(w, h, 'grass');
  const solid = createSolid(w, h, true);
  const solidRects: SolidRect[] = [];

  fillRect(tiles, 4, 8, 14, 3, 'dirt');
  fillRect(tiles, 10, 7, 6, 4, 'concrete');
  fillRect(tiles, 3, 11, 10, 5, 'dirt');
  fillRect(tiles, 25, 9, 12, 2, 'sidewalk');

  fillRect(tiles, 4, 19, 8, 4, 'water');
  setSolidRect(solid, 4, 19, 8, 4, true);

  fillRect(tiles, 16, 12, w - 16, 4, 'road');
  fillRect(tiles, 18, 0, 4, 16, 'road');

  setSolidRect(solid, w - 1, 12, 1, 4, false);
  setSolidRect(solid, 18, 0, 4, 1, false);

  fillRect(tiles, 1, 1, 16, 1, 'fence');
  setSolidRect(solid, 1, 1, 16, 1, true);
  fillRect(tiles, 1, h - 2, w - 2, 1, 'fence');
  setSolidRect(solid, 1, h - 2, w - 2, 1, true);

  const buildings: BuildingProp[] = [
    { x: 3, y: 2, w: 6, h: 5, roofColor: '#a64133', wallColor: '#e8d4b4', label: 'EVİM', doorTileX: 3, hasChimney: true },
    { x: 10, y: 2, w: 6, h: 5, roofColor: '#4e5d70', wallColor: '#c2c8d1', label: 'EV GARAJI', doorTileX: 3, hasGarageDoor: true },
    { x: 26, y: 3, w: 6, h: 5, roofColor: '#5c7348', wallColor: '#e8d9c0', label: 'KOMŞU EVİ', doorTileX: 3, hasChimney: true },
    { x: 31, y: 19, w: 6, h: 5, roofColor: '#5c7348', wallColor: '#e8d9c0', label: 'VADİ KONUT', doorTileX: 3 },
  ];
  buildings.forEach((b) => addBuildingSolid(solid, solidRects, b));

  const trees = [
    { x: 1, y: 3 }, { x: 1, y: 9 }, { x: 1, y: 15 }, { x: 1, y: 22 },
    { x: 14, y: 19 }, { x: 17, y: 23 }, { x: 22, y: 20 }, { x: 26, y: 23 },
    { x: 23, y: 3 }, { x: 34, y: 3 }, { x: 38, y: 7 }, { x: 39, y: 19 }, { x: 39, y: 24 },
  ];

  const lamps = sanitizeLamps(
    [
      { x: 16, y: 10 }, { x: 23, y: 10 }, { x: 29, y: 11 }, { x: 36, y: 11 },
      { x: 17, y: 16 }, { x: 25, y: 16 }, { x: 34, y: 16 }, { x: 17, y: 5 },
    ],
    tiles
  );

  const props: SceneProp[] = [
    { sprite: 'prop_veggie_patch', x: 3.3, y: 11.4, w: 68, h: 42, solid: true },
    { sprite: 'prop_veggie_patch', x: 6.2, y: 11.4, w: 68, h: 42, solid: true },
    { sprite: 'prop_well', x: 9.8, y: 12.2, w: 46, h: 50, solid: true },
    { sprite: 'prop_woodpile', x: 2.0, y: 7.4, w: 42, h: 28, solid: true },
    { sprite: 'prop_mailbox', x: 16.5, y: 9.5, w: 22, h: 34, solid: true },
    { sprite: 'prop_flowerbed', x: 3.2, y: 7.5, w: 48, h: 28 },
    { sprite: 'prop_flowerbed', x: 7.4, y: 7.5, w: 48, h: 28 },
    { sprite: 'prop_flowerbed', x: 26.4, y: 8.5, w: 48, h: 28 },
    { sprite: 'prop_bench', x: 12.2, y: 17.2, w: 48, h: 30, solid: true },
    { sprite: 'prop_bench', x: 25.5, y: 17.6, w: 48, h: 30, solid: true },
    { sprite: 'prop_notice_board', x: 23.0, y: 8.6, w: 42, h: 42, solid: true },
    { sprite: 'prop_pier', x: 6.5, y: 18.2, w: 54, h: 40 },
    { sprite: 'prop_reeds', x: 4.1, y: 18.2, w: 26, h: 30, sway: true },
    { sprite: 'prop_reeds', x: 10.6, y: 18.2, w: 26, h: 30, sway: true },
    { sprite: 'prop_planter_tree', x: 2.2, y: 7.0, w: 30, h: 40, solid: true },
    { sprite: 'prop_planter_tree', x: 24.8, y: 8.0, w: 30, h: 40, solid: true },
    { sprite: 'prop_bike', x: 8.8, y: 7.4, w: 38, h: 28, solid: true },
    { sprite: 'prop_signpost', x: 22.4, y: 10.4, w: 28, h: 38, solid: true },
    { sprite: 'prop_toolbox_cart', x: 15.2, y: 7.4, w: 28, h: 28, solid: true },
    { sprite: 'prop_rock', x: 2.4, y: 17.8, w: 34, h: 26, solid: true },
    { sprite: 'prop_bush', x: 23.2, y: 5.5, w: 34, h: 30, sway: true },
    { sprite: 'prop_bush', x: 33.0, y: 7.5, w: 34, h: 30, sway: true },
    { sprite: 'prop_bush', x: 12.8, y: 20.6, w: 34, h: 30, sway: true },
    { sprite: 'prop_trash_bin', x: 34.0, y: 10.2, w: 22, h: 28, solid: true },
  ];

  solidRects.push(...buildPropColliders(props, trees, lamps, tiles));

  return {
    id: 'home_yard',
    name: 'Ev Mahallesi',
    isExterior: true,
    width: w,
    height: h,
    tiles,
    solid,
    solidRects,
    buildings,
    trees,
    lamps,
    props,
    parkSpot: { x: 12, y: 9 },
    trafficPaths: [
      [
        { x: 19.1, y: 1.0 },
        { x: 19.1, y: 14.8 },
        { x: 40.5, y: 14.8 },
        { x: 40.5, y: 13.1 },
        { x: 20.9, y: 13.1 },
        { x: 20.9, y: 1.0 },
      ],
    ],
    sidewalkRoutes: [
      [{ x: 25.5, y: 9.8 }, { x: 35.5, y: 9.8 }],
      [{ x: 4.5, y: 9.4 }, { x: 15.0, y: 9.4 }],
    ],
    portals: [
      { x: 6, y: 7, w: 1, h: 1, targetScene: 'home_interior', targetX: 7, targetY: 9, label: 'Eve Gir' },
      { x: 13, y: 7, w: 1, h: 1, targetScene: 'home_garage', targetX: 7, targetY: 9, label: 'Garaja Gir (Doğan SLX)' },
      { x: 18, y: 0, w: 4, h: 1, targetScene: 'town_center', targetX: 3, targetY: 22, label: 'Kasaba Merkezi ↑', autoTrigger: true, allowVehicle: true },
      { x: w - 1, y: 12, w: 1, h: 4, targetScene: 'valley_highway', targetX: 2, targetY: 18, label: 'Vadi Çevre Yolu →', autoTrigger: true, allowVehicle: true },
    ],
    interactables: [
      { id: 'yard_map_sign', x: 22, y: 8, w: 3, h: 2, label: 'KoçVadisi Haritası (M)', action: 'open_map' },
    ],
  };
}

// =============================================================================
// 2. MASSIVE TOWN CENTER (64x44 Open-World Kasaba Merkezi + All Physical Shops!)
// =============================================================================
function buildTownCenter(): SceneDef {
  const w = 64;
  const h = 44;
  const tiles = createGrid(w, h, 'grass');
  const solid = createSolid(w, h, true);
  const solidRects: SolidRect[] = [];

  // Broad cobblestone commercial strips & Grand Town Square
  fillRect(tiles, 4, 8, 56, 2, 'sidewalk');
  fillRect(tiles, 10, 14, 44, 6, 'sidewalk'); // Massive Town Square!
  fillRect(tiles, 4, 24, 25, 3, 'sidewalk');
  fillRect(tiles, 35, 24, 25, 3, 'sidewalk');
  fillRect(tiles, 4, 34, 25, 3, 'sidewalk');
  fillRect(tiles, 35, 34, 25, 3, 'sidewalk');

  // Scenic Park Lake in SW
  fillRect(tiles, 4, 38, 12, 4, 'water');
  setSolidRect(solid, 4, 38, 12, 4, true);

  // 4-TILE WIDE PAVED BOULEVARDS (zero-deadlock traffic grid!)
  fillRect(tiles, 0, 20, w, 4, 'road');   // Main West-East Grand Boulevard
  fillRect(tiles, 6, 10, 52, 4, 'road');  // North Commercial Avenue
  fillRect(tiles, 6, 10, 4, 14, 'road');  // West Boulevard Connector
  fillRect(tiles, 54, 10, 4, 14, 'road'); // East Boulevard Connector
  fillRect(tiles, 30, 20, 4, 24, 'road'); // South Exit Avenue -> Valley Highway

  setSolidRect(solid, 0, 20, 1, 4, false);
  setSolidRect(solid, w - 1, 20, 1, 4, false);
  setSolidRect(solid, 30, h - 1, 4, 1, false);

  const buildings: BuildingProp[] = [
    // North Commercial Strip (y 3..7, door fronts at y=8)
    { x: 4, y: 3, w: 7, h: 5, roofColor: '#3a7d44', wallColor: '#f0e2c4', label: 'KOÇ MARKET', doorTileX: 3 },
    { x: 13, y: 3, w: 6, h: 5, roofColor: '#2c6da8', wallColor: '#f2f5fa', label: 'BERBER SALİH', doorTileX: 3 },
    { x: 21, y: 3, w: 7, h: 5, roofColor: '#b83c66', wallColor: '#f7e5ec', label: 'KIYAFET BUTİK', doorTileX: 3 },
    { x: 30, y: 3, w: 6, h: 5, roofColor: '#7a5230', wallColor: '#ebe0cf', label: 'AYAKKABI', doorTileX: 3 },
    { x: 38, y: 3, w: 8, h: 5, roofColor: '#5c4b3b', wallColor: '#ded3bd', label: 'MUHTARLIK', doorTileX: 4 },
    { x: 48, y: 3, w: 8, h: 5, roofColor: '#b84233', wallColor: '#f2d9b8', label: 'AYŞE LOKANTA', doorTileX: 4, hasChimney: true },

    // South Boulevard: Physical Furniture, Appliances, & 2 Commercial Rentable Slots! (y 28..32, door fronts at y=33)
    { x: 5, y: 28, w: 7, h: 5, roofColor: '#8c5933', wallColor: '#e8d4b4', label: 'MOBİLYA', doorTileX: 3 },
    { x: 14, y: 28, w: 7, h: 5, roofColor: '#2c5c8a', wallColor: '#edf2f7', label: 'BEYAZ EŞYA', doorTileX: 3 },
    { x: 23, y: 28, w: 6, h: 5, roofColor: '#666e7a', wallColor: '#d9d4c7', label: 'KİRALIK DÜKKAN #1', doorTileX: 3, businessSlotId: 'biz_town_west' },

    { x: 36, y: 28, w: 6, h: 5, roofColor: '#a64133', wallColor: '#f0dfc4', label: 'ÇİÇEK KAFE', doorTileX: 3, businessSlotId: 'biz_town_east' },
    { x: 44, y: 28, w: 6, h: 5, roofColor: '#5c7348', wallColor: '#e8d9c0', label: 'KASABA EVİ', doorTileX: 3, hasChimney: true },
    { x: 52, y: 28, w: 6, h: 5, roofColor: '#a64133', wallColor: '#e8d4b4', label: 'BAĞ EVİ', doorTileX: 3, hasChimney: true },
  ];
  buildings.forEach((b) => addBuildingSolid(solid, solidRects, b));

  // Central Fountain solid footprint
  setSolidRect(solid, 31, 16, 2, 2, true);

  const trees = [
    { x: 1, y: 3 }, { x: 2, y: 12 }, { x: 2, y: 17 }, { x: 59, y: 3 }, { x: 61, y: 10 }, { x: 60, y: 17 },
    { x: 1, y: 28 }, { x: 1, y: 35 }, { x: 18, y: 39 }, { x: 24, y: 39 }, { x: 37, y: 39 }, { x: 45, y: 39 }, { x: 55, y: 39 }, { x: 61, y: 30 }, { x: 61, y: 38 },
  ];

  const lamps = sanitizeLamps(
    [
      { x: 12, y: 14 }, { x: 22, y: 14 }, { x: 40, y: 14 }, { x: 50, y: 14 },
      { x: 12, y: 19 }, { x: 24, y: 19 }, { x: 38, y: 19 }, { x: 50, y: 19 },
      { x: 10, y: 24 }, { x: 22, y: 24 }, { x: 38, y: 24 }, { x: 50, y: 24 },
      { x: 59, y: 19 }, { x: 4, y: 19 },
    ],
    tiles
  );

  const props: SceneProp[] = [
    { sprite: 'prop_flowerbed', x: 15.0, y: 15.0, w: 52, h: 30, solid: true },
    { sprite: 'prop_flowerbed', x: 22.0, y: 15.0, w: 52, h: 30, solid: true },
    { sprite: 'prop_flowerbed', x: 37.0, y: 15.0, w: 52, h: 30, solid: true },
    { sprite: 'prop_flowerbed', x: 44.0, y: 15.0, w: 52, h: 30, solid: true },
    { sprite: 'prop_bench', x: 15.5, y: 17.6, w: 48, h: 30, solid: true },
    { sprite: 'prop_bench', x: 24.5, y: 17.6, w: 48, h: 30, solid: true },
    { sprite: 'prop_bench', x: 37.5, y: 17.6, w: 48, h: 30, solid: true },
    { sprite: 'prop_bench', x: 46.5, y: 17.6, w: 48, h: 30, solid: true },
    { sprite: 'prop_notice_board', x: 28.0, y: 14.8, w: 42, h: 42, solid: true },
    { sprite: 'prop_trash_bin', x: 13.5, y: 17.6, w: 22, h: 28, solid: true },
    { sprite: 'prop_trash_bin', x: 51.0, y: 17.6, w: 22, h: 28, solid: true },
    { sprite: 'prop_planter_tree', x: 11.0, y: 15.2, w: 30, h: 40, solid: true },
    { sprite: 'prop_planter_tree', x: 52.0, y: 15.2, w: 30, h: 40, solid: true },
    { sprite: 'prop_bike', x: 19.5, y: 17.6, w: 38, h: 28, solid: true },
    { sprite: 'prop_atm', x: 36.8, y: 7.4, w: 28, h: 42, solid: true },
    { sprite: 'prop_cafe_table', x: 56.8, y: 7.6, w: 52, h: 50, solid: true },
    { sprite: 'prop_bus_stop', x: 6.5, y: 24.1, w: 72, h: 52, solid: true },
    { sprite: 'prop_kiosk', x: 16.0, y: 24.2, w: 48, h: 48, solid: true },
    { sprite: 'prop_signpost', x: 34.8, y: 24.1, w: 28, h: 38, solid: true },
    { sprite: 'prop_bench', x: 40.0, y: 24.6, w: 48, h: 30, solid: true },
    { sprite: 'prop_bench', x: 50.0, y: 24.6, w: 48, h: 30, solid: true },
    { sprite: 'prop_pier', x: 8.0, y: 37.3, w: 56, h: 40 },
    { sprite: 'prop_reeds', x: 4.5, y: 37.3, w: 26, h: 30, sway: true },
    { sprite: 'prop_reeds', x: 14.5, y: 37.3, w: 26, h: 30, sway: true },
    { sprite: 'prop_well', x: 48.0, y: 38.0, w: 44, h: 48, solid: true },
    { sprite: 'prop_hydrant', x: 10.6, y: 19.0, w: 20, h: 28, solid: true },
    { sprite: 'prop_hydrant', x: 53.0, y: 19.0, w: 20, h: 28, solid: true },
    { sprite: 'prop_bush', x: 4.2, y: 13.0, w: 34, h: 30, sway: true },
    { sprite: 'prop_bush', x: 59.0, y: 13.0, w: 34, h: 30, sway: true },
  ];

  solidRects.push(...buildPropColliders(props, trees, lamps, tiles));

  return {
    id: 'town_center',
    name: 'Kasaba Merkezi',
    isExterior: true,
    width: w,
    height: h,
    tiles,
    solid,
    solidRects,
    buildings,
    trees,
    lamps,
    props,
    parkSpot: { x: 35, y: 18 },
    trafficPaths: [
      [
        { x: 7.0, y: 22.8 },
        { x: 56.8, y: 22.8 },
        { x: 56.8, y: 11.0 },
        { x: 7.0, y: 11.0 },
      ],
      [
        { x: 55.0, y: 21.1 },
        { x: 8.9, y: 21.1 },
        { x: 8.9, y: 12.9 },
        { x: 55.0, y: 12.9 },
      ],
    ],
    sidewalkRoutes: [
      [{ x: 6.0, y: 9.0 }, { x: 55.0, y: 9.0 }],
      [{ x: 12.0, y: 16.5 }, { x: 29.0, y: 16.5 }],
      [{ x: 35.0, y: 16.5 }, { x: 51.0, y: 16.5 }],
      [{ x: 6.0, y: 34.5 }, { x: 28.0, y: 34.5 }],
      [{ x: 36.0, y: 34.5 }, { x: 56.0, y: 34.5 }],
    ],
    portals: [
      { x: 7, y: 8, w: 1, h: 1, targetScene: 'market_interior', targetX: 7, targetY: 8, label: 'Koç Market’e Gir' },
      { x: 16, y: 8, w: 1, h: 1, targetScene: 'barber_interior', targetX: 6, targetY: 8, label: 'Berber Salih’e Gir 💈' },
      { x: 24, y: 8, w: 1, h: 1, targetScene: 'clothes_interior', targetX: 6, targetY: 8, label: 'Kıyafet Butiğine Gir 👕' },
      { x: 33, y: 8, w: 1, h: 1, targetScene: 'shoes_interior', targetX: 6, targetY: 8, label: 'Ayakkabı Dükkanına Gir 👟' },
      { x: 52, y: 8, w: 1, h: 1, targetScene: 'restaurant_interior', targetX: 8, targetY: 9, label: 'Ayşe Lokantasına Gir' },
      { x: 8, y: 33, w: 1, h: 1, targetScene: 'furniture_interior', targetX: 6, targetY: 8, label: 'Mobilya Mağazasına Gir 🛋' },
      { x: 17, y: 33, w: 1, h: 1, targetScene: 'appliances_interior', targetX: 6, targetY: 8, label: 'Beyaz Eşya & Mutfak Mağazası 🍳' },

      { x: 0, y: 20, w: 1, h: 4, targetScene: 'home_yard', targetX: 19, targetY: 2, label: '← Ev Mahallesi', autoTrigger: true, allowVehicle: true },
      { x: w - 1, y: 20, w: 1, h: 4, targetScene: 'industrial_zone', targetX: 2, targetY: 15, label: 'Sanayi Bölgesi →', autoTrigger: true, allowVehicle: true },
      { x: 30, y: h - 1, w: 4, h: 1, targetScene: 'valley_highway', targetX: 26, targetY: 2, label: 'Vadi Yolu & Benzinlik ↓', autoTrigger: true, allowVehicle: true },
    ],
    interactables: [
      { id: 'town_map_board', x: 28, y: 14, w: 2, h: 2, label: 'Kasaba Haritası (M)', action: 'open_map' },
      { id: 'slot_town_west', x: 25, y: 33, w: 2, h: 2, label: 'Ticari Dükkan / Kirala-Satın Al (E)', action: 'business_slot', businessSlotId: 'biz_town_west' },
      { id: 'slot_town_east', x: 38, y: 33, w: 2, h: 2, label: 'Ticari Dükkan / İşletme (E)', action: 'business_slot', businessSlotId: 'biz_town_east' },
    ],
  };
}

// =============================================================================
// 3. MASSIVE INDUSTRIAL ZONE & TUNER ROW (66x44!)
// =============================================================================
function buildIndustrialZone(): SceneDef {
  const w = 66;
  const h = 44;
  const tiles = createGrid(w, h, 'concrete');
  const solid = createSolid(w, h, true);
  const solidRects: SolidRect[] = [];

  fillRect(tiles, 0, 0, w, 2, 'grass');
  fillRect(tiles, 0, h - 3, w, 3, 'grass');
  fillRect(tiles, 1, 1, w - 2, 1, 'fence');
  setSolidRect(solid, 1, 1, w - 2, 1, true);

  // 4-TILE WIDE SANAYI RING + EAST EXIT TO HURDALIK!
  fillRect(tiles, 0, 13, w, 4, 'road');   // Main Sanayi Avenue (West -> Town, East -> Hurdalık!)
  fillRect(tiles, 6, 27, 54, 4, 'road');  // Lower Tuner Street Avenue
  fillRect(tiles, 6, 13, 4, 18, 'road');  // West Connector
  fillRect(tiles, 56, 13, 4, 18, 'road'); // East Connector
  fillRect(tiles, 30, 27, 4, 17, 'road'); // South Exit -> Valley Highway

  // Center Island: Used Car Exhibition Lot
  fillRect(tiles, 31, 19, 18, 6, 'sidewalk');

  setSolidRect(solid, 0, 13, 1, 4, false);
  setSolidRect(solid, w - 1, 13, 1, 4, false);
  setSolidRect(solid, 30, h - 1, 4, 1, false);

  const buildings: BuildingProp[] = [
    // North Main Mechanic & Parts Row (y 4..9, door fronts at y=10)
    { x: 3, y: 4, w: 8, h: 6, roofColor: '#2d5c8a', wallColor: '#d9ccb8', label: 'KOÇ OTO TAMİR', doorTileX: 4, hasGarageDoor: true, isPlayerShop: true },
    { x: 13, y: 4, w: 7, h: 6, roofColor: '#695240', wallColor: '#c9b8a1', label: 'HASAN OTO', doorTileX: 3, hasGarageDoor: true },
    { x: 22, y: 4, w: 8, h: 6, roofColor: '#9e2e2a', wallColor: '#cfd4dc', label: 'ŞİMŞEK SERVİS', doorTileX: 4, hasGarageDoor: true },
    { x: 32, y: 4, w: 8, h: 6, roofColor: '#d97724', wallColor: '#e6e0d5', label: 'PARÇACI TARIK', doorTileX: 4, hasGarageDoor: true },
    { x: 42, y: 4, w: 7, h: 6, roofColor: '#666e7a', wallColor: '#d9d4c7', label: 'KİRALIK ATÖLYE #1', doorTileX: 3, businessSlotId: 'biz_ind_1' },
    { x: 51, y: 4, w: 7, h: 6, roofColor: '#2e6b63', wallColor: '#d9d4c7', label: 'YILDIZ ELEKTRİK', doorTileX: 3, businessSlotId: 'biz_ind_2' },

    // South 90s/2000s TUNER MODIFICATION ROW (4 SEPARATE SPECIALIST SHOPS! y 33..38, door fronts at y=39)
    { x: 4, y: 33, w: 7, h: 6, roofColor: '#8f2ea6', wallColor: '#ece4f2', label: 'BOYA ATÖLYESİ', doorTileX: 3, hasGarageDoor: true },
    { x: 14, y: 33, w: 7, h: 6, roofColor: '#3a506b', wallColor: '#dfe6ed', label: 'KAPORTA & BODY', doorTileX: 3, hasGarageDoor: true },
    { x: 38, y: 33, w: 8, h: 6, roofColor: '#1f1636', wallColor: '#2b2442', label: 'NEON & SES', doorTileX: 4, hasGarageDoor: true },
    { x: 49, y: 33, w: 8, h: 6, roofColor: '#b82525', wallColor: '#e3e6eb', label: 'MOTOR & TURBO', doorTileX: 4, hasGarageDoor: true },
  ];
  buildings.forEach((b) => addBuildingSolid(solid, solidRects, b));

  const trees = [
    { x: 1, y: 3 }, { x: 63, y: 3 },
    { x: 2, y: 40 }, { x: 24, y: 40 }, { x: 62, y: 40 },
  ];

  const lamps = sanitizeLamps(
    [
      { x: 5, y: 12 }, { x: 16, y: 12 }, { x: 27, y: 12 }, { x: 38, y: 12 }, { x: 49, y: 12 }, { x: 60, y: 12 },
      { x: 12, y: 17 }, { x: 24, y: 17 }, { x: 38, y: 17 }, { x: 52, y: 17 },
      { x: 12, y: 26 }, { x: 24, y: 26 }, { x: 38, y: 26 }, { x: 52, y: 26 },
      { x: 12, y: 31 }, { x: 46, y: 31 },
    ],
    tiles
  );

  const props: SceneProp[] = [
    { sprite: 'prop_tea_stools', x: 3.1, y: 10.6, w: 42, h: 34, solid: true },
    { sprite: 'prop_tires', x: 1.4, y: 10.2, w: 36, h: 34, solid: true },
    { sprite: 'prop_compressor', x: 10.4, y: 10.4, w: 30, h: 34, solid: true },
    { sprite: 'prop_notice_board', x: 11.5, y: 10.2, w: 42, h: 42, solid: true },
    { sprite: 'prop_barrels', x: 20.3, y: 10.4, w: 44, h: 34, solid: true },
    { sprite: 'prop_tires', x: 30.4, y: 10.4, w: 36, h: 34, solid: true },
    { sprite: 'prop_toolbox_cart', x: 40.4, y: 10.4, w: 30, h: 30, solid: true },
    { sprite: 'prop_barrels', x: 59.0, y: 10.2, w: 44, h: 34, solid: true },

    // Heavy Sanayi West Storage Island (x 11..28, y 19..25)
    { sprite: 'prop_dumpster', x: 11.5, y: 19.2, w: 52, h: 36, solid: true },
    { sprite: 'prop_dumpster', x: 14.0, y: 19.2, w: 52, h: 36, solid: true },
    { sprite: 'prop_barrels', x: 17.2, y: 19.2, w: 46, h: 36, solid: true },
    { sprite: 'prop_engine_pallet', x: 20.0, y: 19.2, w: 42, h: 32, solid: true },
    { sprite: 'prop_tires', x: 23.0, y: 19.2, w: 38, h: 36, solid: true },
    { sprite: 'prop_compressor', x: 26.0, y: 19.2, w: 32, h: 36, solid: true },
    { sprite: 'prop_tea_stools', x: 12.5, y: 23.0, w: 42, h: 34, solid: true },
    { sprite: 'prop_bench', x: 16.5, y: 23.2, w: 48, h: 30, solid: true },
    { sprite: 'prop_tires', x: 22.0, y: 23.0, w: 38, h: 36, solid: true },
    { sprite: 'prop_barrels', x: 25.5, y: 23.0, w: 44, h: 34, solid: true },

    { sprite: 'prop_signpost', x: 61.0, y: 17.5, w: 28, h: 38, solid: true },
    { sprite: 'prop_hydrant', x: 2.2, y: 12.1, w: 20, h: 28, solid: true },
    { sprite: 'prop_cone', x: 6.2, y: 12.0, w: 18, h: 22 },
    { sprite: 'prop_cone', x: 35.2, y: 12.0, w: 18, h: 22 },
  ];

  solidRects.push(...buildPropColliders(props, trees, lamps, tiles));

  return {
    id: 'industrial_zone',
    name: 'Sanayi & Modifiye Bölgesi',
    isExterior: true,
    width: w,
    height: h,
    tiles,
    solid,
    solidRects,
    buildings,
    trees,
    lamps,
    props,
    parkSpot: { x: 8, y: 11 },
    trafficPaths: [
      [
        { x: 7.0, y: 29.8 },
        { x: 58.8, y: 29.8 },
        { x: 58.8, y: 14.0 },
        { x: 7.0, y: 14.0 },
      ],
      [
        { x: 57.0, y: 28.1 },
        { x: 8.9, y: 28.1 },
        { x: 8.9, y: 15.9 },
        { x: 57.0, y: 15.9 },
      ],
    ],
    sidewalkRoutes: [
      [{ x: 4.5, y: 11.4 }, { x: 57.0, y: 11.4 }],
      [{ x: 32.0, y: 24.5 }, { x: 48.0, y: 24.5 }],
      [{ x: 6.0, y: 31.8 }, { x: 26.0, y: 31.8 }],
      [{ x: 38.0, y: 31.8 }, { x: 57.0, y: 31.8 }],
    ],
    portals: [
      { x: 7, y: 10, w: 1, h: 1, targetScene: 'repair_shop', targetX: 9, targetY: 11, label: 'Dükkanına Gir (Koç Oto)' },
      { x: 16, y: 10, w: 1, h: 1, targetScene: 'rival_hasan', targetX: 7, targetY: 8, label: 'Hasan Oto’ya Gir' },
      { x: 26, y: 10, w: 1, h: 1, targetScene: 'rival_simsek', targetX: 7, targetY: 8, label: 'Şimşek Servis’e Gir' },
      { x: 36, y: 10, w: 1, h: 1, targetScene: 'parts_shop_interior', targetX: 6, targetY: 8, label: 'Parçacı Tarık’a Gir (Anında Parça!)' },

      // 4 Separate 90s/2000s Tuner Mod Shops!
      { x: 7, y: 39, w: 1, h: 1, targetScene: 'tuner_paint_interior', targetX: 6, targetY: 8, label: 'Boya Atölyesine Gir 🎨' },
      { x: 17, y: 39, w: 1, h: 1, targetScene: 'tuner_body_interior', targetX: 6, targetY: 8, label: 'Kaporta & Bodykit’e Gir 🛡' },
      { x: 42, y: 39, w: 1, h: 1, targetScene: 'tuner_neon_interior', targetX: 6, targetY: 8, label: 'Neon & Ses Sistemine Gir 💡' },
      { x: 53, y: 39, w: 1, h: 1, targetScene: 'tuner_engine_interior', targetX: 6, targetY: 8, label: 'Motor & Turbo Atölyesine Gir 🔥' },

      { x: 0, y: 13, w: 1, h: 4, targetScene: 'town_center', targetX: 61, targetY: 22, label: '← Kasaba Merkezi', autoTrigger: true, allowVehicle: true },
      { x: w - 1, y: 13, w: 1, h: 4, targetScene: 'hurdalik', targetX: 2, targetY: 16, label: 'Hurdalık Bölgesi →', autoTrigger: true, allowVehicle: true },
      { x: 30, y: h - 1, w: 4, h: 1, targetScene: 'valley_highway', targetX: 54, targetY: 18, label: 'Vadi Yolu ↓', autoTrigger: true, allowVehicle: true },
    ],
    interactables: [
      { id: 'used_car_lot', x: 32, y: 19, w: 16, h: 5, label: 'İkinci El Oto Pazarı (E)', action: 'used_car_market' },
      { id: 'apprentice_board', x: 11, y: 10, w: 2, h: 2, label: 'Sanayi Çırak İlan Panosu (E)', action: 'apprentice_board' },
      { id: 'slot_ind_1', x: 44, y: 10, w: 2, h: 2, label: 'Kiralık Sanayi Atölyesi (E)', action: 'business_slot', businessSlotId: 'biz_ind_1' },
      { id: 'slot_ind_2', x: 53, y: 10, w: 2, h: 2, label: 'Sanayi Ticari Dükkan (E)', action: 'business_slot', businessSlotId: 'biz_ind_2' },
    ],
  };
}

// =============================================================================
// 4. EXPANDED VALLEY HIGHWAY & GAS STATION (58x38)
// =============================================================================
function buildValleyHighway(): SceneDef {
  const w = 58;
  const h = 38;
  const tiles = createGrid(w, h, 'grass');
  const solid = createSolid(w, h, true);
  const solidRects: SolidRect[] = [];

  fillRect(tiles, 0, 16, w, 4, 'road');   // Main East-West Valley Highway
  fillRect(tiles, 6, 7, 46, 4, 'road');   // Upper Scenic Bypass
  fillRect(tiles, 6, 7, 4, 13, 'road');   // West Connector
  fillRect(tiles, 48, 7, 4, 13, 'road');  // East Connector
  fillRect(tiles, 25, 0, 4, 20, 'road');  // North Connector -> Town Center

  fillRect(tiles, 30, 2, 22, 5, 'concrete');
  fillRect(tiles, 12, 22, 14, 3, 'dirt');
  fillRect(tiles, 32, 22, 14, 3, 'dirt');

  fillRect(tiles, 1, 30, w - 2, 5, 'water');
  setSolidRect(solid, 1, 30, w - 2, 5, true);

  setSolidRect(solid, 0, 16, 1, 4, false);
  setSolidRect(solid, 25, 0, 4, 1, false);
  setSolidRect(solid, w - 1, 16, 1, 4, false);

  const buildings: BuildingProp[] = [
    { x: 31, y: 1, w: 9, h: 4, roofColor: '#d99026', wallColor: '#edf2f7', label: 'KOÇPETROL', doorTileX: 4 },
    { x: 43, y: 1, w: 7, h: 4, roofColor: '#666e7a', wallColor: '#d9d4c7', label: 'KİRALIK YOL DÜKKANI', doorTileX: 3, businessSlotId: 'biz_valley_1' },
  ];
  buildings.forEach((b) => addBuildingSolid(solid, solidRects, b));

  const trees = [
    { x: 2, y: 2 }, { x: 6, y: 3 }, { x: 12, y: 2 }, { x: 18, y: 3 }, { x: 22, y: 2 },
    { x: 53, y: 2 }, { x: 55, y: 8 }, { x: 54, y: 12 }, { x: 2, y: 11 },
    { x: 14, y: 12 }, { x: 20, y: 13 }, { x: 33, y: 12 }, { x: 40, y: 13 },
    { x: 3, y: 23 }, { x: 8, y: 25 }, { x: 49, y: 23 }, { x: 54, y: 25 },
  ];

  const lamps = sanitizeLamps(
    [
      { x: 11, y: 15 }, { x: 21, y: 15 }, { x: 31, y: 15 }, { x: 42, y: 15 }, { x: 52, y: 15 },
      { x: 12, y: 20 }, { x: 26, y: 20 }, { x: 40, y: 20 },
      { x: 30, y: 6 }, { x: 42, y: 6 },
    ],
    tiles
  );

  const props: SceneProp[] = [
    { sprite: 'prop_fuel_island', x: 31.4, y: 5.2, w: 82, h: 46, solid: true },
    { sprite: 'prop_totem', x: 29.8, y: 4.8, w: 30, h: 56, solid: true },
    { sprite: 'prop_compressor', x: 40.2, y: 4.6, w: 30, h: 34, solid: true },
    { sprite: 'prop_trash_bin', x: 39.2, y: 5.4, w: 22, h: 28, solid: true },
    { sprite: 'prop_bench', x: 14.0, y: 22.8, w: 48, h: 30, solid: true },
    { sprite: 'prop_bench', x: 21.0, y: 22.8, w: 48, h: 30, solid: true },
    { sprite: 'prop_bench', x: 34.0, y: 22.8, w: 48, h: 30, solid: true },
    { sprite: 'prop_bench', x: 41.0, y: 22.8, w: 48, h: 30, solid: true },
    { sprite: 'prop_pier', x: 18.0, y: 29.3, w: 58, h: 42 },
    { sprite: 'prop_pier', x: 38.0, y: 29.3, w: 58, h: 42 },
    { sprite: 'prop_signpost', x: 23.6, y: 12.2, w: 28, h: 38, solid: true },
    { sprite: 'prop_rock', x: 5.5, y: 25.8, w: 34, h: 26, solid: true },
    { sprite: 'prop_rock', x: 28.4, y: 25.4, w: 34, h: 26, solid: true },
    { sprite: 'prop_reeds', x: 4.5, y: 29.2, w: 28, h: 32, sway: true },
    { sprite: 'prop_reeds', x: 14.0, y: 29.2, w: 28, h: 32, sway: true },
    { sprite: 'prop_reeds', x: 28.0, y: 29.2, w: 28, h: 32, sway: true },
    { sprite: 'prop_reeds', x: 46.0, y: 29.2, w: 28, h: 32, sway: true },
  ];

  solidRects.push(...buildPropColliders(props, trees, lamps, tiles));

  return {
    id: 'valley_highway',
    name: 'Vadi Yolu & Benzinlik',
    isExterior: true,
    width: w,
    height: h,
    tiles,
    solid,
    solidRects,
    buildings,
    trees,
    lamps,
    props,
    parkSpot: { x: 35, y: 6 },
    trafficPaths: [
      [
        { x: 7.0, y: 18.8 },
        { x: 50.8, y: 18.8 },
        { x: 50.8, y: 8.0 },
        { x: 7.0, y: 8.0 },
      ],
      [
        { x: 49.0, y: 17.1 },
        { x: 8.9, y: 17.1 },
        { x: 8.9, y: 9.9 },
        { x: 49.0, y: 9.9 },
      ],
    ],
    sidewalkRoutes: [
      [{ x: 13.0, y: 24.0 }, { x: 25.0, y: 24.0 }],
      [{ x: 33.0, y: 24.0 }, { x: 45.0, y: 24.0 }],
    ],
    portals: [
      { x: 35, y: 5, w: 1, h: 1, targetScene: 'gas_station_shop', targetX: 6, targetY: 7, label: 'Benzinlik Marketi' },
      { x: 0, y: 16, w: 1, h: 4, targetScene: 'home_yard', targetX: 39, targetY: 14, label: '← Ev Mahallesi', autoTrigger: true, allowVehicle: true },
      { x: 25, y: 0, w: 4, h: 1, targetScene: 'town_center', targetX: 31, targetY: 41, label: 'Kasaba Merkezi ↑', autoTrigger: true, allowVehicle: true },
      { x: w - 1, y: 16, w: 1, h: 4, targetScene: 'hurdalik', targetX: 2, targetY: 16, label: 'Hurdalık Bölgesi →', autoTrigger: true, allowVehicle: true },
    ],
    interactables: [
      { id: 'fuel_pump_main', x: 31, y: 5, w: 4, h: 2, label: 'Benzin Pompası (Yakıt Doldur - E)', action: 'fuel_pump' },
      { id: 'slot_valley_1', x: 45, y: 5, w: 2, h: 2, label: 'Vadi Yolu Kiralık Dükkan (E)', action: 'business_slot', businessSlotId: 'biz_valley_1' },
    ],
  };
}

// =============================================================================
// 5. BRAND-NEW SPRAWLING JUNKYARD REGION (HURDALIK - 52x36!)
// =============================================================================
function buildHurdalik(): SceneDef {
  const w = 52;
  const h = 36;
  const tiles = createGrid(w, h, 'dirt');
  const solid = createSolid(w, h, true);
  const solidRects: SolidRect[] = [];

  // Concrete entrance yard & dusty scrapyard lanes
  fillRect(tiles, 0, 14, 18, 4, 'road');
  fillRect(tiles, 6, 6, 12, 7, 'concrete');
  fillRect(tiles, 18, 15, 30, 3, 'concrete');
  fillRect(tiles, 24, 6, 3, 25, 'concrete');
  fillRect(tiles, 1, 1, w - 2, 1, 'fence');
  setSolidRect(solid, 1, 1, w - 2, 1, true);
  fillRect(tiles, 1, h - 2, w - 2, 1, 'fence');
  setSolidRect(solid, 1, h - 2, w - 2, 1, true);

  // Open west road back to Industrial Zone
  setSolidRect(solid, 0, 14, 1, 4, false);

  const buildings: BuildingProp[] = [
    { x: 7, y: 3, w: 7, h: 5, roofColor: '#6b472a', wallColor: '#8c6d53', label: 'HURDACI RIZA', doorTileX: 3 },
  ];
  buildings.forEach((b) => addBuildingSolid(solid, solidRects, b));

  const trees = [
    { x: 2, y: 4 }, { x: 48, y: 4 }, { x: 48, y: 30 }, { x: 3, y: 30 },
  ];

  const lamps = sanitizeLamps(
    [
      { x: 15, y: 12 }, { x: 23, y: 12 }, { x: 35, y: 12 }, { x: 15, y: 19 }, { x: 35, y: 19 },
    ],
    tiles
  );

  const props: SceneProp[] = [
    // Massive Crushed Car Stacks & Rust Piles across the sprawling scrapyard!
    { sprite: 'prop_scrap_stack', x: 18.0, y: 4.5, w: 96, h: 66, solid: true },
    { sprite: 'prop_scrap_stack', x: 29.0, y: 4.5, w: 96, h: 66, solid: true },
    { sprite: 'prop_scrap_stack', x: 37.0, y: 4.5, w: 96, h: 66, solid: true },
    { sprite: 'prop_scrap_stack', x: 6.0, y: 21.0, w: 96, h: 66, solid: true },
    { sprite: 'prop_scrap_stack', x: 13.0, y: 21.0, w: 96, h: 66, solid: true },
    { sprite: 'prop_scrap_stack', x: 30.0, y: 22.0, w: 96, h: 66, solid: true },
    { sprite: 'prop_scrap_stack', x: 41.0, y: 20.0, w: 96, h: 66, solid: true },
    { sprite: 'prop_scrap_stack', x: 32.0, y: 30.0, w: 96, h: 66, solid: true },

    { sprite: 'prop_scrap_pile', x: 15.0, y: 9.0, w: 68, h: 48, solid: true },
    { sprite: 'prop_scrap_pile', x: 31.0, y: 10.5, w: 68, h: 48, solid: true },
    { sprite: 'prop_scrap_pile', x: 44.0, y: 10.0, w: 68, h: 48, solid: true },
    { sprite: 'prop_scrap_pile', x: 7.0, y: 29.0, w: 68, h: 48, solid: true },
    { sprite: 'prop_scrap_pile', x: 21.0, y: 29.5, w: 68, h: 48, solid: true },
    { sprite: 'prop_scrap_pile', x: 43.0, y: 29.0, w: 68, h: 48, solid: true },

    { sprite: 'prop_barrels', x: 4.5, y: 7.5, w: 46, h: 36, solid: true },
    { sprite: 'prop_tires', x: 14.5, y: 6.5, w: 38, h: 36, solid: true },
    { sprite: 'prop_engine_pallet', x: 19.5, y: 10.5, w: 42, h: 32, solid: true },
    { sprite: 'prop_dumpster', x: 4.0, y: 19.0, w: 52, h: 36, solid: true },
    { sprite: 'prop_tires', x: 28.0, y: 19.0, w: 38, h: 36, solid: true },
    { sprite: 'prop_barrels', x: 37.0, y: 19.0, w: 46, h: 36, solid: true },
    { sprite: 'prop_rock', x: 11.0, y: 31.0, w: 36, h: 28, solid: true },
    { sprite: 'prop_signpost', x: 3.0, y: 12.2, w: 28, h: 38, solid: true },
  ];

  solidRects.push(...buildPropColliders(props, trees, lamps, tiles));

  return {
    id: 'hurdalik',
    name: 'KoçVadisi Hurdalığı',
    isExterior: true,
    width: w,
    height: h,
    tiles,
    solid,
    solidRects,
    buildings,
    trees,
    lamps,
    props,
    parkSpot: { x: 11, y: 11 },
    portals: [
      { x: 10, y: 8, w: 1, h: 1, targetScene: 'junk_shack_interior', targetX: 6, targetY: 8, label: 'Hurdacı Rıza’nın Kulübesi ♻️' },
      { x: 0, y: 14, w: 1, h: 4, targetScene: 'industrial_zone', targetX: 63, targetY: 15, label: '← Sanayi Bölgesi', autoTrigger: true, allowVehicle: true },
    ],
    interactables: [
      { id: 'junk_map_sign', x: 3, y: 12, w: 2, h: 2, label: 'KoçVadisi Haritası (M)', action: 'open_map' },
    ],
  };
}

function buildInterior(
  id: SceneId,
  name: string,
  w: number,
  h: number,
  floorTile: string,
  wallTile: string,
  exitPortal: ScenePortal,
  interactables: InteractableZone[],
  solidRects: SolidRect[]
): SceneDef {
  const tiles = createGrid(w, h, floorTile);
  const solid = createSolid(w, h, true);
  fillRect(tiles, 0, 0, w, 2, wallTile);
  setSolidRect(solid, 0, 0, w, 2, true);
  for (let y = 0; y < h; y++) {
    tiles[y][0] = wallTile;
    tiles[y][w - 1] = wallTile;
  }
  for (let x = 0; x < w; x++) {
    tiles[h - 1][x] = wallTile;
  }
  tiles[exitPortal.y][exitPortal.x] = 'door_mat';
  solid[exitPortal.y][exitPortal.x] = false;
  if (exitPortal.y + 1 < h) solid[exitPortal.y + 1][exitPortal.x] = false;

  return {
    id,
    name,
    isExterior: false,
    width: w,
    height: h,
    tiles,
    solid,
    solidRects,
    buildings: [],
    trees: [],
    lamps: [],
    props: [],
    portals: [exitPortal],
    interactables,
  };
}

export const SCENES: Record<SceneId, SceneDef> = {
  home_yard: buildHomeYard(),
  town_center: buildTownCenter(),
  industrial_zone: buildIndustrialZone(),
  valley_highway: buildValleyHighway(),
  hurdalik: buildHurdalik(),

  // === EXISTING INTERIORS ===
  home_interior: buildInterior(
    'home_interior',
    'Ev İçi',
    14,
    11,
    'wood_floor',
    'wall_wood',
    { x: 7, y: 9, w: 1, h: 2, targetScene: 'home_yard', targetX: 6, targetY: 8, label: 'Bahçeye Çık' },
    [
      { id: 'home_bed', x: 1.5, y: 2.5, w: 2.4, h: 3.0, label: 'Yatak (Uyu & Günü Bitir - E)', action: 'sleep' },
      { id: 'home_kitchen', x: 8.6, y: 2.0, w: 3.0, h: 2.2, label: 'Ocak & Mutfak Aletleri (Yemek Yap - E)', action: 'cook' },
      { id: 'home_fridge', x: 11.7, y: 2.0, w: 1.4, h: 2.2, label: 'Buzdolabı (Atıştırmalık & Stok - E)', action: 'fridge' },
    ],
    [
      rectTile(1.6, 2.8, 2.0, 2.3),
      rectTile(4.9, 2.5, 2.5, 1.0),
      rectTile(1.6, 6.2, 1.4, 1.2),
      rectTile(8.7, 2.0, 3.0, 1.4),
      rectTile(11.9, 2.0, 1.1, 1.3),
      rectTile(9.4, 5.8, 2.2, 1.3),
    ]
  ),
  home_garage: buildInterior(
    'home_garage',
    'Ev Garajı',
    14,
    11,
    'shop_floor',
    'wall_garage',
    { x: 7, y: 9, w: 1, h: 2, targetScene: 'home_yard', targetX: 13, targetY: 8, label: 'Bahçeye Çık' },
    [
      { id: 'dogan_spot', x: 5.0, y: 4.2, w: 4.2, h: 2.8, label: 'Dede Mirası Doğan SLX (Restorasyon - E)', action: 'heritage_car' },
      { id: 'home_bench', x: 1.5, y: 2.0, w: 3.0, h: 2.0, label: 'Ev Tamir Tezgahı (Araç Tamiri - E)', action: 'home_workbench' },
    ],
    [
      rectTile(1.3, 2.0, 2.9, 1.2),
      rectTile(10.6, 2.0, 2.1, 1.4),
      rectTile(1.4, 5.3, 1.1, 1.0),
      rectTile(1.3, 7.5, 1.5, 1.0),
      rectTile(11.2, 5.2, 1.3, 1.0),
      rectTile(11.4, 7.2, 1.1, 1.0),
      rectTile(5.3, 4.6, 3.4, 1.8),
    ]
  ),
  repair_shop: buildInterior(
    'repair_shop',
    'Koç Oto Tamir (Dükkanın)',
    18,
    13,
    'shop_floor',
    'wall_brick',
    { x: 9, y: 11, w: 1, h: 2, targetScene: 'industrial_zone', targetX: 7, targetY: 11, label: 'Sanayiye Çık' },
    [
      { id: 'work_bay', x: 7, y: 4, w: 5, h: 4, label: 'Tamir Alanı / Müşteri İşleri (E)', action: 'shop_workbay' },
      { id: 'office_desk', x: 2, y: 3, w: 3, h: 3, label: 'Fiyatlar, Parça Siparişi & Çıraklar (E)', action: 'shop_desk' },
      { id: 'deco_wall', x: 13, y: 3, w: 3, h: 3, label: 'Dükkan Özelleştirme & Ekipman (E)', action: 'shop_customize' },
    ],
    [
      rectTile(2.0, 3.1, 2.0, 1.1),
      rectTile(15.0, 2.2, 2.0, 1.5),
      rectTile(14.5, 5.5, 2.3, 1.1),
      rectTile(15.4, 7.8, 1.3, 1.1),
      rectTile(14.8, 9.8, 1.6, 1.0),
      rectTile(1.3, 5.8, 1.1, 1.0),
      rectTile(4.8, 9.9, 1.4, 1.0),
      rectTile(7.5, 5.0, 3.4, 1.8),
    ]
  ),
  market_interior: buildInterior(
    'market_interior',
    'Koç Market & Pazar',
    14,
    10,
    'tile_market',
    'wall_wood',
    { x: 7, y: 8, w: 1, h: 2, targetScene: 'town_center', targetX: 7, targetY: 9, label: 'Kasabaya Çık' },
    [{ id: 'market_counter', x: 5, y: 3, w: 4, h: 2, label: 'Market Alışverişi Yap (E)', action: 'market_shop' }],
    [
      rectTile(5.2, 2.9, 2.6, 1.0),
      rectTile(1.4, 4.4, 2.7, 1.1),
      rectTile(1.4, 6.6, 2.7, 1.1),
      rectTile(9.6, 4.4, 2.7, 1.1),
      rectTile(9.6, 6.6, 2.7, 1.1),
    ]
  ),
  restaurant_interior: buildInterior(
    'restaurant_interior',
    'KoçVadisi Lokantası',
    16,
    11,
    'tile_checker',
    'wall_brick',
    { x: 8, y: 9, w: 1, h: 2, targetScene: 'town_center', targetX: 52, targetY: 9, label: 'Kasabaya Çık' },
    [{ id: 'rest_counter', x: 5.5, y: 2.5, w: 4.5, h: 2.2, label: 'Lokanta Menüsü (Yemek Ye - E)', action: 'restaurant_menu' }],
    [
      rectTile(1.4, 2.0, 1.9, 1.4),
      rectTile(5.2, 2.5, 4.1, 1.4),
      rectTile(12.6, 2.0, 1.5, 1.5),
      rectTile(1.9, 5.4, 2.1, 1.6),
      rectTile(11.5, 5.4, 2.1, 1.6),
      rectTile(2.3, 8.0, 2.1, 1.6),
      rectTile(11.1, 8.0, 2.1, 1.6),
    ]
  ),
  rival_hasan: buildInterior(
    'rival_hasan',
    'Hasan Oto (Rakip Dükkan)',
    14,
    10,
    'shop_floor',
    'wall_brick',
    { x: 7, y: 8, w: 1, h: 2, targetScene: 'industrial_zone', targetX: 16, targetY: 11, label: 'Sanayiye Çık' },
    [{ id: 'hasan_board', x: 3.5, y: 2.5, w: 3, h: 2, label: 'Hasan Oto Fiyat Listesi (E)', action: 'rival_prices_hasan' }],
    [rectTile(1.4, 2.3, 2.5, 1.1), rectTile(10.6, 2.1, 2.1, 1.5), rectTile(6.5, 4.7, 3.4, 1.7), rectTile(1.4, 6.0, 1.3, 1.0)]
  ),
  rival_simsek: buildInterior(
    'rival_simsek',
    'Şimşek Servis (Rakip Dükkan)',
    14,
    10,
    'shop_floor',
    'wall_garage',
    { x: 7, y: 8, w: 1, h: 2, targetScene: 'industrial_zone', targetX: 26, targetY: 11, label: 'Sanayiye Çık' },
    [{ id: 'simsek_board', x: 3.5, y: 2.5, w: 3, h: 2, label: 'Şimşek Servis Fiyat Listesi (E)', action: 'rival_prices_simsek' }],
    [rectTile(1.4, 2.3, 2.5, 1.1), rectTile(10.6, 2.1, 2.1, 1.5), rectTile(6.5, 4.7, 3.4, 1.7), rectTile(1.4, 6.0, 1.3, 1.0)]
  ),
  gas_station_shop: buildInterior(
    'gas_station_shop',
    'KoçPetrol Market',
    12,
    9,
    'tile_market',
    'wall_garage',
    { x: 6, y: 7, w: 1, h: 2, targetScene: 'valley_highway', targetX: 35, targetY: 6, label: 'İstasyona Çık' },
    [{ id: 'gas_counter', x: 4, y: 2.5, w: 4, h: 2, label: 'Yakıt & Yol Marketi (E)', action: 'gas_shop' }],
    [rectTile(4.2, 2.5, 2.6, 1.0), rectTile(1.4, 4.8, 2.5, 1.1), rectTile(8.2, 4.6, 2.1, 1.3)]
  ),

  // === 11 BRAND-NEW PHYSICAL SPECIALTY SHOP INTERIORS ===
  barber_interior: buildInterior(
    'barber_interior',
    'Berber Salih (Saç & Sakal)',
    12,
    10,
    'tile_checker',
    'wall_wood',
    { x: 6, y: 8, w: 1, h: 2, targetScene: 'town_center', targetX: 16, targetY: 9, label: 'Kasabaya Çık' },
    [{ id: 'barber_chair', x: 4, y: 3, w: 4, h: 2.5, label: 'Berber Koltuğu (Saç & Sakal Değiştir - E)', action: 'barber_shop' }],
    [rectTile(1.5, 2.3, 2.2, 1.2), rectTile(8.5, 2.3, 2.2, 1.2)]
  ),
  clothes_interior: buildInterior(
    'clothes_interior',
    'Modacı Seda — Kıyafet Butiği',
    12,
    10,
    'wood_floor',
    'wall_wood',
    { x: 6, y: 8, w: 1, h: 2, targetScene: 'town_center', targetX: 24, targetY: 9, label: 'Kasabaya Çık' },
    [{ id: 'clothes_rack', x: 4, y: 3, w: 4, h: 2.5, label: 'Kıyafet Reyonu (Giyin & Satın Al - E)', action: 'clothes_shop' }],
    [rectTile(1.4, 4.2, 2.4, 1.2), rectTile(8.2, 4.2, 2.4, 1.2)]
  ),
  shoes_interior: buildInterior(
    'shoes_interior',
    'Koç Kundura & Spor Ayakkabı',
    12,
    10,
    'wood_floor',
    'wall_wood',
    { x: 6, y: 8, w: 1, h: 2, targetScene: 'town_center', targetX: 33, targetY: 9, label: 'Kasabaya Çık' },
    [{ id: 'shoes_rack', x: 4, y: 3, w: 4, h: 2.5, label: 'Ayakkabı Rafları (Hız Kazandıran Ayakkabılar - E)', action: 'shoes_shop' }],
    [rectTile(1.4, 4.2, 2.4, 1.2), rectTile(8.2, 4.2, 2.4, 1.2)]
  ),
  furniture_interior: buildInterior(
    'furniture_interior',
    'KoçVadisi Mobilya & Dekor Mağazası',
    14,
    10,
    'wood_floor',
    'wall_wood',
    { x: 6, y: 8, w: 1, h: 2, targetScene: 'town_center', targetX: 8, targetY: 34, label: 'Kasabaya Çık' },
    [{ id: 'furn_desk', x: 4.5, y: 3, w: 4.5, h: 2.5, label: 'Mobilya & Dükkan Ekipmanı Reyonu (E)', action: 'furniture_store' }],
    [rectTile(1.5, 4.8, 2.5, 1.2), rectTile(9.5, 4.8, 2.5, 1.2)]
  ),
  appliances_interior: buildInterior(
    'appliances_interior',
    'Beyaz Eşya & Mutfak Mağazası',
    14,
    10,
    'tile_market',
    'wall_garage',
    { x: 6, y: 8, w: 1, h: 2, targetScene: 'town_center', targetX: 17, targetY: 34, label: 'Kasabaya Çık' },
    [{ id: 'app_desk', x: 4.5, y: 3, w: 4.5, h: 2.5, label: 'Beyaz Eşya & Mutfak Aletleri (E)', action: 'appliances_store' }],
    [rectTile(1.5, 4.8, 2.5, 1.2), rectTile(9.5, 4.8, 2.5, 1.2)]
  ),
  parts_shop_interior: buildInterior(
    'parts_shop_interior',
    'Parçacı Tarık — Yedek Parça Deposu',
    14,
    10,
    'shop_floor',
    'wall_garage',
    { x: 6, y: 8, w: 1, h: 2, targetScene: 'industrial_zone', targetX: 36, targetY: 11, label: 'Sanayiye Çık' },
    [{ id: 'parts_counter', x: 4.5, y: 2.8, w: 4.5, h: 2.2, label: 'Anında Yedek Parça Al / Çıkma Parça Sat (E)', action: 'parts_store' }],
    [rectTile(1.5, 4.8, 2.4, 1.2), rectTile(9.6, 4.8, 2.4, 1.2)]
  ),
  tuner_paint_interior: buildInterior(
    'tuner_paint_interior',
    '90s Boya & Şerit Atölyesi 🎨',
    14,
    10,
    'shop_floor',
    'wall_brick',
    { x: 6, y: 8, w: 1, h: 2, targetScene: 'industrial_zone', targetX: 7, targetY: 40, label: 'Sanayiye Çık' },
    [{ id: 'paint_bay', x: 4.5, y: 3.2, w: 4.8, h: 2.8, label: 'Boya Kabini (Özel Renk & Yarış Şeridi - E)', action: 'tuner_paint' }],
    [rectTile(1.4, 2.5, 2.2, 1.2), rectTile(10.2, 2.5, 2.2, 1.2)]
  ),
  tuner_body_interior: buildInterior(
    'tuner_body_interior',
    'Kaporta, Widebody & Kanat Atölyesi 🛡',
    14,
    10,
    'shop_floor',
    'wall_garage',
    { x: 6, y: 8, w: 1, h: 2, targetScene: 'industrial_zone', targetX: 17, targetY: 40, label: 'Sanayiye Çık' },
    [{ id: 'body_bay', x: 4.5, y: 3.2, w: 4.8, h: 2.8, label: 'Bodykit, Karbon Kaput & GT Kanat (E)', action: 'tuner_body' }],
    [rectTile(1.4, 2.5, 2.2, 1.2), rectTile(10.2, 2.5, 2.2, 1.2)]
  ),
  tuner_neon_interior: buildInterior(
    'tuner_neon_interior',
    'Underground Neon, Xenon & Ses Sistemi 💡',
    14,
    10,
    'shop_floor',
    'wall_garage',
    { x: 6, y: 8, w: 1, h: 2, targetScene: 'industrial_zone', targetX: 42, targetY: 40, label: 'Sanayiye Çık' },
    [{ id: 'neon_bay', x: 4.5, y: 3.2, w: 4.8, h: 2.8, label: 'Alt Neon, Xenon Far & Subwoofer (E)', action: 'tuner_neon' }],
    [rectTile(1.4, 2.5, 2.2, 1.2), rectTile(10.2, 2.5, 2.2, 1.2)]
  ),
  tuner_engine_interior: buildInterior(
    'tuner_engine_interior',
    'Turbo Kaan — Motor, Turbo & NOS 🔥',
    14,
    10,
    'shop_floor',
    'wall_brick',
    { x: 6, y: 8, w: 1, h: 2, targetScene: 'industrial_zone', targetX: 53, targetY: 40, label: 'Sanayiye Çık' },
    [{ id: 'engine_bay', x: 4.5, y: 3.2, w: 4.8, h: 2.8, label: 'Twin-Turbo, Coilover, Egzoz & NOS (E)', action: 'tuner_engine' }],
    [rectTile(1.4, 2.5, 2.2, 1.2), rectTile(10.2, 2.5, 2.2, 1.2)]
  ),
  junk_shack_interior: buildInterior(
    'junk_shack_interior',
    'Hurdacı Rıza — Çıkma Parça Kulübesi ♻️',
    12,
    10,
    'wood_floor',
    'wall_wood',
    { x: 6, y: 8, w: 1, h: 2, targetScene: 'hurdalik', targetX: 10, targetY: 9, label: 'Hurdalığa Çık' },
    [{ id: 'junk_counter', x: 4, y: 3, w: 4, h: 2.2, label: 'Hurdacı Tezgahı (Çıkma Parça Al/Sat - E)', action: 'junk_dealer' }],
    [rectTile(1.4, 4.5, 2.2, 1.2), rectTile(8.4, 4.5, 2.2, 1.2)]
  ),

  world_map: {
    id: 'world_map',
    name: 'KoçVadisi Haritası',
    isExterior: false,
    width: 20,
    height: 14,
    tiles: createGrid(20, 14, 'grass'),
    solid: createSolid(20, 14, true),
    solidRects: [],
    portals: [],
    interactables: [],
    buildings: [],
    trees: [],
    lamps: [],
    props: [],
  },
};

export const WORLD_MAP_NODES: Array<{
  scene: ExteriorSceneId;
  name: string;
  desc: string;
  rx: number;
  ry: number;
  spawnX: number;
  spawnY: number;
  color: string;
}> = [
  { scene: 'home_yard', name: 'Ev Mahallesi', desc: 'Evin, Mutfak, Bahçe ve Doğan SLX Garajı', rx: 0.18, ry: 0.42, spawnX: 14, spawnY: 13, color: '#c4543e' },
  { scene: 'town_center', name: 'Kasaba Merkezi', desc: 'Market, Berber, Butik, Mobilya, Beyaz Eşya & Lokanta', rx: 0.46, ry: 0.25, spawnX: 30, spawnY: 22, color: '#4f9c54' },
  { scene: 'industrial_zone', name: 'Sanayi & Modifiye', desc: 'Koç Oto, Parçacı Tarık, Oto Pazarı & 4 Tuner Dükkanı', rx: 0.74, ry: 0.40, spawnX: 12, spawnY: 14, color: '#3b73ad' },
  { scene: 'valley_highway', name: 'Vadi Yolu & Benzinlik', desc: 'KoçPetrol Benzinlik, Nehir ve Gece Yarış Otoyolu', rx: 0.46, ry: 0.73, spawnX: 26, spawnY: 17, color: '#d99829' },
  { scene: 'hurdalik', name: 'Hurdalık Bölgesi', desc: 'Günlük 3 Rastgele Çıkma Parça & Hurdacı Rıza', rx: 0.84, ry: 0.72, spawnX: 12, spawnY: 15, color: '#8c5933' },
];

export function isPointSolid(scene: SceneDef, px: number, py: number, radius = 9): boolean {
  const checks = [
    [px - radius, py - radius],
    [px + radius, py - radius],
    [px - radius, py + radius],
    [px + radius, py + radius],
  ];
  for (const [cx, cy] of checks) {
    const tx = Math.floor(cx / TILE);
    const ty = Math.floor(cy / TILE);
    if (tx < 0 || ty < 0 || tx >= scene.width || ty >= scene.height) return true;
    if (scene.solid[ty][tx]) return true;
  }

  const pLeft = px - radius;
  const pRight = px + radius;
  const pTop = py - radius * 0.6;
  const pBottom = py + radius;
  for (const r of scene.solidRects) {
    if (pRight > r.x && pLeft < r.x + r.w && pBottom > r.y && pTop < r.y + r.h) {
      return true;
    }
  }
  return false;
}
