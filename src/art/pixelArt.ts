import { SEASON_INFO } from '../data/catalog';
import { Direction, Season } from '../types';
import { SPRITES, getTintedVehicleImage } from './assets';

export const TILE = 32;

const cache = new Map<string, HTMLCanvasElement>();

function makeCanvas(w: number, h: number): [HTMLCanvasElement, CanvasRenderingContext2D] {
  const c = document.createElement('canvas');
  c.width = w;
  c.height = h;
  const ctx = c.getContext('2d')!;
  ctx.imageSmoothingEnabled = false;
  return [c, ctx];
}

function px(ctx: CanvasRenderingContext2D, x: number, y: number, w: number, h: number, color: string) {
  ctx.fillStyle = color;
  ctx.fillRect(Math.floor(x), Math.floor(y), Math.floor(w), Math.floor(h));
}

function hueShift(hex: string, lumDelta: number): string {
  const n = parseInt(hex.replace('#', ''), 16);
  const r = (n >> 16) & 255;
  const g = (n >> 8) & 255;
  const b = n & 255;
  const nr = Math.max(0, Math.min(255, Math.round(r + lumDelta * (lumDelta > 0 ? 1.06 : 1.12))));
  const ng = Math.max(0, Math.min(255, Math.round(g + lumDelta * 1.0)));
  const nb = Math.max(0, Math.min(255, Math.round(b + lumDelta * 0.72)));
  return `#${((1 << 24) + (nr << 16) + (ng << 8) + nb).toString(16).slice(1)}`;
}

/**
 * Rich Stardew-Valley 16x16 pixel-art tile generator with hue-shifted shading & 8 seasonal variants
 */
export function getTileSprite(tileType: string, season: Season, variant = 0): HTMLCanvasElement {
  const v = variant % 8;
  const key = `tile_v2_${tileType}_${season}_${v}`;
  const hit = cache.get(key);
  if (hit) return hit;

  const [c, ctx] = makeCanvas(16, 16);
  const s = SEASON_INFO[season];

  switch (tileType) {
    case 'grass': {
      const base = s.groundColor;
      const dark = hueShift(base, -16);
      const deep = hueShift(base, -28);
      const hi = hueShift(base, 16);
      px(ctx, 0, 0, 16, 16, base);

      // Soft organic dither patches
      if (v % 2 === 0) {
        px(ctx, 1, 2, 5, 3, hi);
        px(ctx, 9, 10, 5, 3, dark);
      } else {
        px(ctx, 8, 2, 6, 3, hi);
        px(ctx, 2, 11, 5, 3, dark);
      }

      // Stardew pixel grass blades (V-shaped 3px tufts)
      const blade = (bx: number, by: number) => {
        px(ctx, bx, by, 1, 2, deep);
        px(ctx, bx + 1, by + 1, 1, 1, dark);
        px(ctx, bx + 2, by, 1, 2, dark);
        px(ctx, bx + 1, by - 1, 1, 1, hi);
      };
      if (v === 0) {
        blade(2, 4);
        blade(10, 11);
      } else if (v === 1) {
        blade(11, 3);
        blade(4, 12);
      } else if (v === 2) {
        blade(6, 7);
        // Spring daisies / summer dandelions / autumn leaves / winter snow sparkles
        if (season === 'spring') {
          px(ctx, 2, 11, 3, 1, '#fff8e0');
          px(ctx, 3, 10, 1, 3, '#fff8e0');
          px(ctx, 3, 11, 1, 1, '#f0be3c');
          px(ctx, 12, 4, 2, 2, '#ffb5d1');
        } else if (season === 'summer') {
          px(ctx, 3, 10, 2, 2, '#ffe052');
          px(ctx, 11, 5, 2, 1, '#fff399');
        } else if (season === 'autumn') {
          px(ctx, 3, 11, 2, 1, '#d65a24');
          px(ctx, 4, 12, 1, 1, '#f0a22e');
          px(ctx, 11, 4, 2, 1, '#b83227');
        } else {
          px(ctx, 2, 9, 4, 2, '#eef7fc');
          px(ctx, 3, 11, 3, 1, '#a9c4d6');
          px(ctx, 11, 3, 2, 1, '#ffffff');
        }
      } else if (v === 3) {
        blade(3, 3);
        blade(11, 12);
        if (season === 'spring') {
          px(ctx, 10, 5, 2, 2, '#a3d9ff');
          px(ctx, 11, 5, 1, 1, '#ffffff');
        } else if (season === 'autumn') {
          px(ctx, 9, 5, 2, 2, '#e8932c');
        }
      } else if (v === 4) {
        blade(8, 5);
      } else if (v === 5) {
        blade(4, 9);
        blade(12, 6);
      } else if (v === 6 && season === 'winter') {
        px(ctx, 4, 5, 5, 2, '#ffffff');
        px(ctx, 5, 7, 4, 1, '#b3cde0');
      } else {
        blade(7, 11);
      }
      break;
    }

    case 'dirt': {
      px(ctx, 0, 0, 16, 16, '#cc9d62');
      px(ctx, 1, 2, 4, 2, '#dba96b');
      px(ctx, 10, 9, 4, 2, '#b5844a');
      // Small warm pebbles
      px(ctx, 3 + (v % 5), 11, 2, 2, '#996d3c');
      px(ctx, 3 + (v % 5), 11, 1, 1, '#e3ba82');
      px(ctx, 11 - (v % 4), 3, 2, 1, '#a87944');
      if (season === 'winter') {
        px(ctx, 0, 0, 16, 2, '#e1eef5');
        px(ctx, 2, 2, 5, 1, '#cde0eb');
      }
      break;
    }

    case 'road':
    case 'road_h':
    case 'road_v': {
      // Base asphalt surface only; curbs, shoulder lines, center dashes & crosswalks are drawn via neighbor-aware drawAutoRoadTile!
      px(ctx, 0, 0, 16, 16, '#464b57');
      px(ctx, (v * 3) % 13, (v * 5) % 13, 2, 1, '#3b404b');
      px(ctx, (v * 7 + 4) % 14, (v * 3 + 6) % 14, 1, 1, '#585e6e');
      px(ctx, (v * 5 + 9) % 14, (v * 7 + 2) % 14, 1, 1, '#353944');
      if (v === 3) {
        // subtle asphalt micro-crack
        px(ctx, 5, 4, 3, 1, '#333742');
        px(ctx, 7, 5, 2, 1, '#333742');
      }
      break;
    }

    case 'sidewalk': {
      // Cozy Stardew rounded cobblestone plaza
      px(ctx, 0, 0, 16, 16, '#877968'); // warm brown mortar
      const stones = [
        [1, 1, 6, 6, '#d4c6b0'],
        [8, 1, 7, 6, '#c7b8a1'],
        [1, 8, 4, 7, '#c2b29b'],
        [6, 8, 5, 7, '#d9cbb6'],
        [12, 8, 3, 7, '#c9b9a3'],
      ] as const;
      for (const [sx, sy, sw, sh, col] of stones) {
        px(ctx, sx, sy, sw, sh, col);
        px(ctx, sx, sy, sw, 1, hueShift(col, 16));
        px(ctx, sx, sy + sh - 1, sw, 1, hueShift(col, -16));
      }
      break;
    }

    case 'concrete': {
      px(ctx, 0, 0, 16, 16, '#8e949e');
      px(ctx, 0, 0, 16, 1, '#a7adb8');
      px(ctx, 0, 15, 16, 1, '#717782');
      px(ctx, 15, 0, 1, 16, '#717782');
      px(ctx, 3 + (v % 4), 5, 2, 1, '#7d838d');
      px(ctx, 10, 10 + (v % 3), 2, 1, '#a4aab5');
      break;
    }

    case 'wood_floor': {
      // Warm Stardew honey-oak floorboards with staggered joints & grain
      px(ctx, 0, 0, 16, 16, '#bd7f42');
      for (let row = 0; row < 4; row++) {
        const y = row * 4;
        const tone = row % 2 === 0 ? '#c48647' : '#b5763a';
        px(ctx, 0, y, 16, 3, tone);
        px(ctx, 0, y, 16, 1, hueShift(tone, 14));
        px(ctx, 0, y + 3, 16, 1, '#7a4a21');
        const joint = (row * 6 + 3) % 14;
        px(ctx, joint, y, 1, 4, '#7a4a21');
        px(ctx, (joint + 4) % 14, y + 1, 3, 1, '#d69958');
      }
      break;
    }

    case 'shop_floor': {
      // Industrial workshop epoxy concrete with subtle bevel & bolts
      px(ctx, 0, 0, 16, 16, '#6e7580');
      px(ctx, 0, 0, 16, 1, '#848c99');
      px(ctx, 0, 0, 1, 16, '#808894');
      px(ctx, 0, 15, 16, 1, '#525863');
      px(ctx, 15, 0, 1, 16, '#525863');
      if (v === 2) {
        px(ctx, 5, 6, 4, 3, '#4e545e');
        px(ctx, 6, 7, 2, 1, '#41464f');
      }
      break;
    }

    case 'tile_checker': {
      // Cozy lokanta warm cream & terracotta diamond/check tile
      px(ctx, 0, 0, 8, 8, '#f0e2c6');
      px(ctx, 8, 8, 8, 8, '#f0e2c6');
      px(ctx, 8, 0, 8, 8, '#c75946');
      px(ctx, 0, 8, 8, 8, '#c75946');
      px(ctx, 0, 0, 8, 1, '#fff5e0');
      px(ctx, 8, 8, 8, 1, '#fff5e0');
      px(ctx, 8, 0, 8, 1, '#de715d');
      px(ctx, 0, 8, 8, 1, '#de715d');
      break;
    }

    case 'tile_market': {
      px(ctx, 0, 0, 16, 16, '#e8ddc6');
      px(ctx, 0, 0, 8, 8, '#f2e8d3');
      px(ctx, 8, 8, 8, 8, '#f2e8d3');
      px(ctx, 0, 15, 16, 1, '#c4b69b');
      px(ctx, 15, 0, 1, 16, '#c4b69b');
      break;
    }

    case 'wall_wood': {
      px(ctx, 0, 0, 16, 16, '#754726');
      px(ctx, 0, 0, 16, 2, '#472814');
      px(ctx, 0, 2, 16, 9, '#8c5832');
      for (let x = 0; x < 16; x += 4) px(ctx, x, 2, 1, 9, '#6e4223');
      px(ctx, 0, 11, 16, 2, '#b87f49'); // warm wainscoting rail
      px(ctx, 0, 13, 16, 3, '#523018');
      break;
    }

    case 'wall_brick': {
      px(ctx, 0, 0, 16, 16, '#9c4e3b');
      for (let row = 0; row < 4; row++) {
        const y = row * 4;
        px(ctx, 0, y + 3, 16, 1, '#5e2c22');
        const off = (row % 2) * 4;
        px(ctx, off, y, 1, 3, '#5e2c22');
        px(ctx, (off + 8) % 16, y, 1, 3, '#5e2c22');
        px(ctx, (off + 2) % 14, y, 4, 1, '#b5634e');
      }
      px(ctx, 0, 14, 16, 2, '#3d1d17');
      break;
    }

    case 'wall_garage': {
      px(ctx, 0, 0, 16, 16, '#647080');
      px(ctx, 0, 0, 16, 2, '#3d4652');
      for (let y = 3; y < 12; y += 3) {
        px(ctx, 0, y, 16, 1, '#7c899c');
        px(ctx, 0, y + 1, 16, 1, '#525d6b');
      }
      px(ctx, 0, 12, 16, 2, '#e6b83c'); // yellow workshop baseboard stripe
      px(ctx, 0, 14, 16, 2, '#343c47');
      break;
    }

    case 'water': {
      const frame = v % 3;
      px(ctx, 0, 0, 16, 16, '#3384b8');
      px(ctx, 0, 0, 16, 4, '#2b73a3');
      const shift = frame * 3;
      px(ctx, (2 + shift) % 12, 4, 4, 1, '#85d4f7');
      px(ctx, (3 + shift) % 12, 4, 2, 1, '#d9f6ff');
      px(ctx, (9 - shift + 12) % 12, 10, 5, 1, '#6cc3eb');
      px(ctx, (4 + shift) % 12, 13, 3, 1, '#85d4f7');
      break;
    }

    case 'fence': {
      // Grass underneath + Stardew wooden picket fence
      const base = getTileSprite('grass', season, v);
      ctx.drawImage(base, 0, 0);
      px(ctx, 1, 2, 4, 13, '#3b2314');
      px(ctx, 2, 3, 2, 11, '#9e653a');
      px(ctx, 2, 3, 2, 2, '#c48652');
      px(ctx, 10, 2, 4, 13, '#3b2314');
      px(ctx, 11, 3, 2, 11, '#9e653a');
      px(ctx, 11, 3, 2, 2, '#c48652');
      px(ctx, 0, 5, 16, 3, '#3b2314');
      px(ctx, 0, 6, 16, 1, '#b57745');
      px(ctx, 0, 10, 16, 3, '#3b2314');
      px(ctx, 0, 11, 16, 1, '#a66b3c');
      break;
    }

    case 'door_mat': {
      px(ctx, 0, 0, 16, 16, '#6e4526');
      px(ctx, 1, 1, 14, 14, '#c78c4c');
      px(ctx, 2, 2, 12, 12, '#a86b36');
      px(ctx, 4, 4, 8, 8, '#d9a45c');
      px(ctx, 5, 5, 6, 6, '#9c5a33');
      break;
    }

    default: {
      px(ctx, 0, 0, 16, 16, '#555');
    }
  }

  cache.set(key, c);
  return c;
}

/**
 * True neighbor-aware auto-tiled asphalt road details:
 * - Outer concrete curbs ONLY where adjacent to non-road tiles
 * - Clean white road edge lines inside outer curbs
 * - Single crisp dashed yellow centerline ONLY on the geometric center of straight corridors
 * - Pedestrian zebra crosswalk stripes entering intersections & subtle manhole covers
 */
export function drawAutoRoadDetails(
  ctx: CanvasRenderingContext2D,
  tiles: string[][],
  x: number,
  y: number
) {
  const h = tiles.length;
  const w = tiles[0].length;
  const isR = (tx: number, ty: number) => {
    if (tx < 0 || ty < 0 || tx >= w || ty >= h) return true; // treat map edges as continuous road exit!
    const t = tiles[ty][tx];
    return t === 'road' || t === 'road_h' || t === 'road_v';
  };

  const n = isR(x, y - 1);
  const s = isR(x, y + 1);
  const l = isR(x - 1, y);
  const r = isR(x + 1, y);

  const px0 = x * TILE;
  const py0 = y * TILE;

  // 1. Concrete curbs & gutters strictly on outer edges
  if (!n) {
    ctx.fillStyle = '#c4cbd6';
    ctx.fillRect(px0, py0, TILE, 2);
    ctx.fillStyle = '#9aa2b0';
    ctx.fillRect(px0, py0 + 2, TILE, 3);
    ctx.fillStyle = '#2d313b';
    ctx.fillRect(px0, py0 + 5, TILE, 2);
    // White edge marking
    ctx.fillStyle = 'rgba(236, 240, 245, 0.58)';
    ctx.fillRect(px0, py0 + 8, TILE, 2);
  }
  if (!s) {
    ctx.fillStyle = '#a8b0bd';
    ctx.fillRect(px0, py0 + TILE - 5, TILE, 2);
    ctx.fillStyle = '#787f8c';
    ctx.fillRect(px0, py0 + TILE - 3, TILE, 3);
    ctx.fillStyle = '#2d313b';
    ctx.fillRect(px0, py0 + TILE - 6, TILE, 1);
    ctx.fillStyle = 'rgba(236, 240, 245, 0.58)';
    ctx.fillRect(px0, py0 + TILE - 9, TILE, 2);
  }
  if (!l) {
    ctx.fillStyle = '#c4cbd6';
    ctx.fillRect(px0, py0, 2, TILE);
    ctx.fillStyle = '#9aa2b0';
    ctx.fillRect(px0 + 2, py0, 3, TILE);
    ctx.fillStyle = '#2d313b';
    ctx.fillRect(px0 + 5, py0, 2, TILE);
    ctx.fillStyle = 'rgba(236, 240, 245, 0.58)';
    ctx.fillRect(px0 + 8, py0, 2, TILE);
  }
  if (!r) {
    ctx.fillStyle = '#a8b0bd';
    ctx.fillRect(px0 + TILE - 5, py0, 2, TILE);
    ctx.fillStyle = '#787f8c';
    ctx.fillRect(px0 + TILE - 3, py0, 3, TILE);
    ctx.fillStyle = '#2d313b';
    ctx.fillRect(px0 + TILE - 6, py0, 1, TILE);
    ctx.fillStyle = 'rgba(236, 240, 245, 0.58)';
    ctx.fillRect(px0 + TILE - 9, py0, 2, TILE);
  }

  // 2. Inner intersection corner curb caps (prevents jagged corners where perpendicular roads meet)
  const drawCornerCap = (cx: number, cy: number) => {
    ctx.fillStyle = '#b4bcc9';
    ctx.fillRect(cx, cy, 5, 5);
    ctx.fillStyle = '#2d313b';
    ctx.fillRect(cx + 1, cy + 1, 3, 3);
  };
  if (n && l && !isR(x - 1, y - 1)) drawCornerCap(px0, py0);
  if (n && r && !isR(x + 1, y - 1)) drawCornerCap(px0 + TILE - 5, py0);
  if (s && l && !isR(x - 1, y + 1)) drawCornerCap(px0, py0 + TILE - 5);
  if (s && r && !isR(x + 1, y + 1)) drawCornerCap(px0 + TILE - 5, py0 + TILE - 5);

  // 3. Single true centerline yellow dashes on BOTH 3-tile AND 4-tile straight corridors!
  const isHoriz4Center = n && s && l && r && !isR(x, y - 2) && isR(x, y + 2) && !isR(x, y + 3);
  const isVert4Center = n && s && l && r && !isR(x - 2, y) && isR(x + 2, y) && !isR(x + 3, y);
  const isHoriz3Center = n && s && l && r && !isR(x, y - 2) && !isR(x, y + 2);
  const isVert3Center = n && s && l && r && !isR(x - 2, y) && !isR(x + 2, y);

  const horizClear =
    (isHoriz3Center && !isR(x - 1, y - 2) && !isR(x + 1, y - 2) && !isR(x - 1, y + 2) && !isR(x + 1, y + 2)) ||
    (isHoriz4Center && !isR(x - 1, y - 2) && !isR(x + 1, y - 2) && !isR(x - 1, y + 3) && !isR(x + 1, y + 3));
  const vertClear =
    (isVert3Center && !isR(x - 2, y - 1) && !isR(x - 2, y + 1) && !isR(x + 2, y - 1) && !isR(x + 2, y + 1)) ||
    (isVert4Center && !isR(x - 2, y - 1) && !isR(x - 2, y + 1) && !isR(x + 3, y - 1) && !isR(x + 3, y + 1));

  if (horizClear && x % 2 === 0) {
    const cy = isHoriz4Center ? py0 + TILE - 2 : py0 + 14;
    ctx.fillStyle = '#e8c448';
    ctx.fillRect(px0 + 4, cy, 20, 4);
    ctx.fillStyle = '#fff099';
    ctx.fillRect(px0 + 4, cy, 20, 1);
  } else if (vertClear && y % 2 === 0) {
    const cx = isVert4Center ? px0 + TILE - 2 : px0 + 14;
    ctx.fillStyle = '#e8c448';
    ctx.fillRect(cx, py0 + 4, 4, 20);
    ctx.fillStyle = '#fff099';
    ctx.fillRect(cx, py0 + 4, 1, 20);
  }

  // 5. Occasional cast-iron storm drain / manhole cover for urban realism
  if (!n && (x * 7 + y * 11) % 13 === 0) {
    ctx.fillStyle = '#2d323b';
    ctx.fillRect(px0 + 10, py0 + 6, 12, 6);
    ctx.fillStyle = '#5c6473';
    for (let gx = 12; gx <= 19; gx += 3) ctx.fillRect(px0 + gx, py0 + 7, 1, 4);
  } else if (horizClear && (x * 13 + y * 5) % 19 === 0) {
    ctx.fillStyle = '#2f343e';
    ctx.beginPath();
    ctx.arc(px0 + 16, py0 + 24, 5, 0, Math.PI * 2);
    ctx.fill();
    ctx.strokeStyle = '#586070';
    ctx.lineWidth = 1;
    ctx.stroke();
  }
}

/**
 * Lush Stardew-style seasonal tree (uses high-detail PNG asset if loaded!)
 */
export function getTreeSprite(season: Season): HTMLImageElement | HTMLCanvasElement {
  const map: Record<Season, HTMLImageElement | undefined> = {
    spring: SPRITES.p_tree_spring,
    summer: SPRITES.p_tree_summer,
    autumn: SPRITES.p_tree_autumn,
    winter: SPRITES.p_tree_winter,
  };
  if (map[season]) return map[season]!;

  const key = `tree_fallback_${season}`;
  const hit = cache.get(key);
  if (hit) return hit;
  const [c, ctx] = makeCanvas(32, 40);
  px(ctx, 12, 24, 8, 13, '#6e4326');
  px(ctx, 6, 8, 20, 18, SEASON_INFO[season].foliageColor);
  cache.set(key, c);
  return c;
}

/**
 * Aesthetic Stardew-Valley-proportioned 24x32 pixel-art character sprite
 * Smooth 8-frame walk cycle with true scissors-stride legs & counter-swinging arms
 * on left/right profiles, natural alternating step depth on up/down, and idle eye-blink!
 */
export function getCharacterSprite(
  shirt: string,
  pants: string,
  hair: string,
  skin: string,
  dir: Direction,
  frame: number,
  isPlayer = false,
  isMoving = false,
  appearance?: {
    shoeColor?: string;
    hatStyle?: 'cap_red' | 'cap_black' | 'beanie' | 'none';
    hairStyle?: 'short' | 'spiky' | 'long' | 'fade' | 'bald';
    beardStyle?: 'none' | 'stubble' | 'mustache' | 'full_beard';
  }
): HTMLCanvasElement {
  const f = isMoving ? ((frame % 8) + 8) % 8 : ((frame % 8) + 8) % 8;
  const appKey = appearance
    ? `${appearance.shoeColor ?? ''}_${appearance.hatStyle ?? 'cap_red'}_${appearance.hairStyle ?? 'short'}_${appearance.beardStyle ?? 'none'}`
    : '';
  const key = `char24v4_${shirt}_${pants}_${hair}_${skin}_${dir}_${f}_${isPlayer ? 1 : 0}_${isMoving ? 1 : 0}_${appKey}`;
  const hit = cache.get(key);
  if (hit) return hit;

  const [c, ctx] = makeCanvas(24, 32);

  // Smooth 8-phase sine-inspired Stardew walk curve (no ugly stretching!)
  const bobTable = [0, -1, -1, 0, 0, -1, -1, 0];
  const strideX = [0, 2, 3, 2, 0, -2, -3, -2]; // horizontal foot offset for left/right profile
  const liftA = [0, -1, -1, 0, 0, 0, 0, 0];
  const liftB = [0, 0, 0, 0, 0, -1, -1, 0];
  const armSide = [0, -2, -3, -1, 0, 2, 3, 1];

  const bob = isMoving ? bobTable[f] : (f === 4 ? 1 : 0);
  const blinking = !isMoving && f === 7;

  const outline = '#2b1912';
  const outlineSoft = '#4a2e21';
  const skinHi = hueShift(skin, 18);
  const skinDark = hueShift(skin, -22);
  const hairHi = hueShift(hair, 30);
  const hairDark = hueShift(hair, -24);
  const shirtHi = hueShift(shirt, 22);
  const shirtDark = hueShift(shirt, -24);
  const pantsHi = hueShift(pants, 14);
  const pantsDark = hueShift(pants, -20);
  const shoeMain = appearance?.shoeColor || '#693d22';
  const shoeHi = hueShift(shoeMain, 22);
  const shoeDark = hueShift(shoeMain, -22);
  const hatStyle = isPlayer ? (appearance?.hatStyle ?? 'cap_red') : 'none';
  const hairStyle = appearance?.hairStyle ?? 'short';
  const beardStyle = appearance?.beardStyle ?? 'none';

  // Soft purple-tinted oval shadow grounded smoothly
  px(ctx, 6, 28, 12, 3, 'rgba(24,18,32,0.32)');
  px(ctx, 8, 27, 8, 4, 'rgba(24,18,32,0.20)');

  // --- LEGS & BOOTS (drawn cleanly under torso — true stride!) ---
  const drawBoot = (bx: number, by: number, shadeBack = false) => {
    px(ctx, bx, by, 4, 3, outline);
    px(ctx, bx + 1, by, 2, 2, shadeBack ? shoeDark : shoeMain);
    if (!shadeBack) px(ctx, bx + 1, by, 2, 1, shoeHi);
  };

  if (dir === 'left' || dir === 'right') {
    const flip = dir === 'left' ? -1 : 1;
    const sx = isMoving ? strideX[f] * flip : 0;
    const lyBack = 22 + (isMoving ? liftB[f] : 0);
    const lyFront = 22 + (isMoving ? liftA[f] : 0);

    // Back leg (darker for clear 3D depth)
    const backX = 10 - sx;
    px(ctx, backX, lyBack, 4, 6, outline);
    px(ctx, backX + 1, lyBack, 2, 5, pantsDark);
    drawBoot(backX + (sx > 0 ? 0 : -1 * flip), lyBack + 4, true);

    // Front leg
    const frontX = 10 + sx;
    px(ctx, frontX, lyFront, 4, 6, outline);
    px(ctx, frontX + 1, lyFront, 2, 5, pants);
    px(ctx, frontX + 1, lyFront, 1, 3, pantsHi);
    drawBoot(frontX + (flip > 0 ? 0 : -1), lyFront + 4, false);
  } else {
    // Up / Down smooth alternating contact step (fixed leg length, subtle vertical lift!)
    const lOff = isMoving ? (f === 1 || f === 2 ? -2 : f === 3 ? -1 : 0) : 0;
    const rOff = isMoving ? (f === 5 || f === 6 ? -2 : f === 7 ? -1 : 0) : 0;

    // Left leg
    px(ctx, 7, 22 + lOff, 4, 6, outline);
    px(ctx, 8, 22 + lOff, 2, 5, lOff < 0 ? pantsHi : pants);
    drawBoot(7, 26 + lOff, lOff === 0 && rOff < 0);

    // Right leg
    px(ctx, 13, 22 + rOff, 4, 6, outline);
    px(ctx, 14, 22 + rOff, 2, 5, rOff < 0 ? pantsHi : pants);
    drawBoot(13, 26 + rOff, rOff === 0 && lOff < 0);
  }

  // --- TORSO / SHIRT / OVERALLS ---
  const leanX = isMoving && (dir === 'left' || dir === 'right') ? (dir === 'right' ? 1 : -1) : 0;
  if (dir === 'left' || dir === 'right') {
    // Back arm (swings opposite front arm)
    const baX = 10 + leanX - (isMoving ? armSide[f] : 0);
    px(ctx, baX, 16 + bob, 3, 6, outline);
    px(ctx, baX + 1, 17 + bob, 1, 3, shirtDark);
    px(ctx, baX + 1, 20 + bob, 1, 2, skinDark);

    // Trim side torso silhouette
    px(ctx, 7 + leanX, 14 + bob, 10, 9, outline);
    px(ctx, 8 + leanX, 15 + bob, 8, 7, shirt);
    px(ctx, 9 + leanX, 15 + bob, 5, 3, shirtHi);
    px(ctx, 8 + leanX, 21 + bob, 8, 1, '#3d2415');
    if (isPlayer) {
      px(ctx, 10 + leanX, 15 + bob, 3, 5, '#3b7ec2');
      px(ctx, 11 + leanX, 18 + bob, 1, 1, '#f0be3c');
    }

    // Front swinging arm
    const faX = 10 + leanX + (isMoving ? armSide[f] : 0);
    px(ctx, faX, 16 + bob, 3, 6, outline);
    px(ctx, faX + 1, 17 + bob, 1, 3, shirtHi);
    px(ctx, faX + 1, 20 + bob, 1, 2, skin);
  } else {
    px(ctx, 6, 14 + bob, 12, 9, outline);
    px(ctx, 7, 15 + bob, 10, 7, shirt);
    px(ctx, 8, 15 + bob, 8, 3, shirtHi);
    px(ctx, 7, 20 + bob, 10, 2, shirtDark);

    if (isPlayer) {
      px(ctx, 9, 15 + bob, 6, 3, '#f5ebd8');
      px(ctx, 8, 15 + bob, 2, 5, '#3b7ec2');
      px(ctx, 14, 15 + bob, 2, 5, '#3b7ec2');
      px(ctx, 8, 18 + bob, 1, 1, '#f0be3c');
      px(ctx, 15, 18 + bob, 1, 1, '#f0be3c');
    } else {
      px(ctx, 10, 15 + bob, 4, 2, '#f5ebd8');
    }
    px(ctx, 7, 21 + bob, 10, 1, '#3d2415');
    px(ctx, 11, 21 + bob, 2, 1, '#f0be3c');

    // Graceful counter-swinging arms
    const swL = isMoving ? (f >= 1 && f <= 3 ? 1 : f >= 5 ? -1 : 0) : 0;
    const swR = -swL;
    px(ctx, 4, 15 + bob + swL, 3, 6, outline);
    px(ctx, 5, 16 + bob + swL, 1, 3, shirtDark);
    px(ctx, 5, 19 + bob + swL, 1, 2, skin);

    px(ctx, 17, 15 + bob + swR, 3, 6, outline);
    px(ctx, 18, 16 + bob + swR, 1, 3, shirtHi);
    px(ctx, 18, 19 + bob + swR, 1, 2, skin);
  }

  // --- EXPRESSIVE STARDEW HEAD ---
  const hx = leanX;
  px(ctx, 7 + hx, 2 + bob, 10, 1, outlineSoft);
  px(ctx, 6 + hx, 3 + bob, 12, 11, outline);
  px(ctx, 7 + hx, 4 + bob, 10, 9, skin);
  px(ctx, 8 + hx, 4 + bob, 7, 5, skinHi);
  px(ctx, 8 + hx, 12 + bob, 8, 1, skinDark);

  if (hatStyle === 'cap_red' || hatStyle === 'cap_black') {
    const capCol = hatStyle === 'cap_black' ? '#262933' : '#cc392b';
    const capHi = hatStyle === 'cap_black' ? '#464d5e' : '#f06354';
    const capBrim = hatStyle === 'cap_black' ? '#14171f' : '#8f2218';
    px(ctx, 6 + hx, 2 + bob, 12, 4, outline);
    px(ctx, 7 + hx, 2 + bob, 10, 4, capCol);
    px(ctx, 8 + hx, 3 + bob, 6, 2, capHi);
    if (dir === 'left') px(ctx, 4 + hx, 5 + bob, 5, 2, capBrim);
    else if (dir === 'right') px(ctx, 15 + hx, 5 + bob, 5, 2, capBrim);
    else px(ctx, 7 + hx, 5 + bob, 10, 1, capBrim);
  } else if (hatStyle === 'beanie') {
    px(ctx, 6 + hx, 1 + bob, 12, 5, outline);
    px(ctx, 7 + hx, 2 + bob, 10, 4, '#2d6b5e');
    px(ctx, 8 + hx, 2 + bob, 7, 2, '#47a38e');
    px(ctx, 7 + hx, 5 + bob, 10, 1, '#1d453d');
  } else if (hairStyle !== 'bald') {
    px(ctx, 6 + hx, 2 + bob, 12, 5, outline);
    px(ctx, 7 + hx, 3 + bob, 10, 4, hair);
    px(ctx, 8 + hx, 3 + bob, 7, 2, hairHi);
    if (hairStyle === 'spiky') {
      px(ctx, 7 + hx, 1 + bob, 2, 2, hair);
      px(ctx, 11 + hx, 1 + bob, 2, 2, hairHi);
      px(ctx, 15 + hx, 1 + bob, 2, 2, hair);
    } else if (hairStyle === 'long') {
      px(ctx, 6 + hx, 5 + bob, 2, 8, hairDark);
      px(ctx, 16 + hx, 5 + bob, 2, 8, hairDark);
    }
  }

  if (dir === 'up') {
    if (hairStyle !== 'bald') {
      px(ctx, 7 + hx, 5 + bob, 10, hairStyle === 'long' ? 10 : 8, hair);
      px(ctx, 8 + hx, 5 + bob, 7, 3, hairHi);
      px(ctx, 7 + hx, 11 + bob, 10, 2, hairDark);
    }
  } else if (dir === 'left') {
    if (hairStyle !== 'bald') {
      px(ctx, 11 + hx, 5 + bob, 6, hairStyle === 'long' ? 9 : 6, hair);
      px(ctx, 13 + hx, 6 + bob, 4, 5, hairDark);
    }
    if (!blinking) {
      px(ctx, 8 + hx, 7 + bob, 2, 3, '#241712');
      px(ctx, 8 + hx, 7 + bob, 1, 1, '#ffffff');
    } else {
      px(ctx, 8 + hx, 9 + bob, 2, 1, '#241712');
    }
    px(ctx, 9 + hx, 10 + bob, 2, 1, '#eb8686');
    if (beardStyle === 'mustache') px(ctx, 7 + hx, 10 + bob, 3, 1, hairDark);
    else if (beardStyle === 'stubble') px(ctx, 7 + hx, 11 + bob, 5, 2, hairDark);
    else if (beardStyle === 'full_beard') {
      px(ctx, 7 + hx, 10 + bob, 5, 4, hairDark);
      px(ctx, 8 + hx, 11 + bob, 3, 2, hair);
    }
  } else if (dir === 'right') {
    if (hairStyle !== 'bald') {
      px(ctx, 7 + hx, 5 + bob, 6, hairStyle === 'long' ? 9 : 6, hair);
      px(ctx, 7 + hx, 6 + bob, 4, 5, hairDark);
    }
    if (!blinking) {
      px(ctx, 14 + hx, 7 + bob, 2, 3, '#241712');
      px(ctx, 15 + hx, 7 + bob, 1, 1, '#ffffff');
    } else {
      px(ctx, 14 + hx, 9 + bob, 2, 1, '#241712');
    }
    px(ctx, 13 + hx, 10 + bob, 2, 1, '#eb8686');
    if (beardStyle === 'mustache') px(ctx, 14 + hx, 10 + bob, 3, 1, hairDark);
    else if (beardStyle === 'stubble') px(ctx, 12 + hx, 11 + bob, 5, 2, hairDark);
    else if (beardStyle === 'full_beard') {
      px(ctx, 12 + hx, 10 + bob, 5, 4, hairDark);
      px(ctx, 13 + hx, 11 + bob, 3, 2, hair);
    }
  } else {
    if (hairStyle !== 'bald') {
      px(ctx, 7 + hx, 5 + bob, 1, 4, hairDark);
      px(ctx, 16 + hx, 5 + bob, 1, 4, hairDark);
    }
    if (!blinking) {
      px(ctx, 9 + hx, 7 + bob, 2, 3, '#241712');
      px(ctx, 13 + hx, 7 + bob, 2, 3, '#241712');
      px(ctx, 9 + hx, 7 + bob, 1, 1, '#ffffff');
      px(ctx, 13 + hx, 7 + bob, 1, 1, '#ffffff');
    } else {
      px(ctx, 9 + hx, 9 + bob, 2, 1, '#241712');
      px(ctx, 13 + hx, 9 + bob, 2, 1, '#241712');
    }
    px(ctx, 8 + hx, 10 + bob, 1, 1, '#eb8686');
    px(ctx, 15 + hx, 10 + bob, 1, 1, '#eb8686');
    if (beardStyle === 'mustache') {
      px(ctx, 9 + hx, 10 + bob, 6, 1, hairDark);
    } else if (beardStyle === 'stubble') {
      px(ctx, 8 + hx, 11 + bob, 8, 2, hairDark);
    } else if (beardStyle === 'full_beard') {
      px(ctx, 8 + hx, 10 + bob, 8, 4, hairDark);
      px(ctx, 9 + hx, 11 + bob, 6, 2, hair);
    }
  }

  cache.set(key, c);
  return c;
}

/**
 * Adorable pixel-art roaming Village Cats & Dogs (20x18 logical pixels)
 * with animated stepping paws, wagging tails, and cozy sitting pose!
 */
export function getPetSprite(
  kind: 'cat' | 'dog',
  coat: string,
  dir: 'left' | 'right',
  frame: number,
  sitting: boolean
): HTMLCanvasElement {
  const f = sitting ? frame % 2 : frame % 4;
  const key = `pet_${kind}_${coat}_${dir}_${f}_${sitting ? 1 : 0}`;
  const hit = cache.get(key);
  if (hit) return hit;

  const [c, ctx] = makeCanvas(20, 18);
  const flip = dir === 'left';
  if (flip) {
    ctx.translate(20, 0);
    ctx.scale(-1, 1);
  }

  const outline = '#2b1912';
  const hi = hueShift(coat, 24);
  const dark = hueShift(coat, -26);

  // Ground shadow
  px(ctx, 4, 15, 12, 2, 'rgba(24,18,32,0.28)');

  const tailWag = f === 1 || f === 3 ? -1 : 0;
  const pawShift = sitting ? 0 : f === 1 ? 1 : f === 3 ? -1 : 0;

  if (kind === 'cat') {
    // Swishing curved tail
    px(ctx, 2, 6 + tailWag, 3, 5, outline);
    px(ctx, 3, 7 + tailWag, 1, 4, hi);
    // Body (curled taller when sitting)
    if (sitting) {
      px(ctx, 5, 8, 8, 8, outline);
      px(ctx, 6, 9, 6, 6, coat);
      px(ctx, 7, 9, 4, 3, hi);
    } else {
      px(ctx, 4, 9, 10, 6, outline);
      px(ctx, 5, 10, 8, 4, coat);
      px(ctx, 6, 10, 6, 2, hi);
      // Stepping paws
      px(ctx, 5 + pawShift, 14, 2, 3, outline);
      px(ctx, 11 - pawShift, 14, 2, 3, outline);
    }
    // Head + pointed ears
    px(ctx, 11, 5, 7, 6, outline);
    px(ctx, 12, 6, 5, 4, coat);
    px(ctx, 12, 4, 2, 2, outline);
    px(ctx, 15, 4, 2, 2, outline);
    px(ctx, 12, 5, 1, 1, '#f2a2b3'); // pink ear tip
    // Bright green/dark eye + tiny pink nose
    px(ctx, 15, 7, 1, 1, '#1c1512');
    px(ctx, 17, 8, 1, 1, '#f294a6');
  } else {
    // Dog: happy wagging tail
    px(ctx, 1, 7 + tailWag, 4, 3, outline);
    px(ctx, 2, 8 + tailWag, 2, 1, hi);
    // Sturdy dog body
    if (sitting) {
      px(ctx, 5, 7, 9, 9, outline);
      px(ctx, 6, 8, 7, 7, coat);
      px(ctx, 7, 8, 5, 3, hi);
      px(ctx, 11, 12, 2, 3, '#f5ebd8'); // chest fur
    } else {
      px(ctx, 4, 8, 11, 6, outline);
      px(ctx, 5, 9, 9, 4, coat);
      px(ctx, 6, 9, 7, 2, hi);
      px(ctx, 5 + pawShift, 13, 2, 4, outline);
      px(ctx, 6 + pawShift, 14, 1, 2, dark);
      px(ctx, 12 - pawShift, 13, 2, 4, outline);
      px(ctx, 12 - pawShift, 14, 1, 2, hi);
    }
    // Dog head + snout + floppy ear
    px(ctx, 12, 4, 7, 6, outline);
    px(ctx, 13, 5, 5, 4, coat);
    px(ctx, 17, 6, 3, 3, outline); // snout
    px(ctx, 17, 7, 2, 1, hi);
    px(ctx, 19, 6, 1, 1, '#1a1412'); // black nose
    px(ctx, 12, 6, 2, 4, dark); // floppy ear
    px(ctx, 15, 6, 1, 1, '#1c1512'); // eye
    // Red collar!
    px(ctx, 12, 9, 3, 1, '#d9342b');
  }

  cache.set(key, c);
  return c;
}

/**
 * Fallback dataURL portrait if PNG not loaded yet
 */
export function getPortraitDataUrl(
  shirt: string,
  hair: string,
  skin: string,
  accent = '#e8d5b5'
): string {
  const key = `portrait_fb_${shirt}_${hair}_${skin}`;
  let c = cache.get(key);
  if (!c) {
    const [canvas, ctx] = makeCanvas(24, 24);
    px(ctx, 0, 0, 24, 24, accent);
    px(ctx, 4, 17, 16, 7, shirt);
    px(ctx, 7, 5, 10, 10, skin);
    px(ctx, 6, 3, 12, 4, hair);
    px(ctx, 9, 9, 2, 2, '#241712');
    px(ctx, 13, 9, 2, 2, '#241712');
    cache.set(key, canvas);
    c = canvas;
  }
  return c.toDataURL();
}

/**
 * High-detail 12-vehicle pixel art sprite selector with dynamic color tinting!
 */
export function getVehicleSprite(
  category: string,
  color: string,
  opts?: {
    isHeritage?: boolean;
    heritageStage?: number;
    damaged?: boolean;
    headlights?: boolean;
    modelId?: string;
    variant?: 'taxi' | 'pickup' | 'van' | 'hatchback' | 'classic_coupe';
  }
): HTMLImageElement | HTMLCanvasElement {
  if (category === 'scooter' && SPRITES.v_scooter) return SPRITES.v_scooter;

  if (opts?.isHeritage) {
    const st = opts.heritageStage ?? 0;
    if (st < 3 && SPRITES.v_dogan_scrap) return SPRITES.v_dogan_scrap;
    if (st < 5 && SPRITES.v_dogan_mid) return SPRITES.v_dogan_mid;
    if (SPRITES.v_dogan_mint) return SPRITES.v_dogan_mint;
  }

  // Iconic 90s / 2000s Real Tuner Cars!
  if (opts?.modelId === 'tuner_skyline' && SPRITES.v_tuner_skyline) return SPRITES.v_tuner_skyline;
  if (opts?.modelId === 'tuner_supra' && SPRITES.v_tuner_supra) return SPRITES.v_tuner_supra;
  if (opts?.modelId === 'tuner_rx7' && SPRITES.v_tuner_rx7) return SPRITES.v_tuner_rx7;
  if (opts?.modelId === 'tuner_civic' && SPRITES.v_tuner_civic) return SPRITES.v_tuner_civic;
  if (opts?.modelId === 'tuner_evo' && SPRITES.v_tuner_evo) return SPRITES.v_tuner_evo;
  if (opts?.modelId === 'tuner_e36' && SPRITES.v_tuner_e36) return SPRITES.v_tuner_e36;
  if (opts?.modelId === 'tuner_s15' && SPRITES.v_tuner_s15) return SPRITES.v_tuner_s15;

  if (opts?.variant === 'taxi' && SPRITES.v_taxi) return SPRITES.v_taxi;
  if ((opts?.variant === 'pickup' || opts?.modelId === 'anadolu_pikap') && SPRITES.v_pickup) {
    return getTintedVehicleImage(SPRITES.v_pickup, color, 'pickup');
  }
  if ((opts?.variant === 'van' || opts?.modelId === 'kargo_van' || category === 'commercial') && SPRITES.v_van) {
    return getTintedVehicleImage(SPRITES.v_van, color, 'van');
  }
  if ((opts?.variant === 'classic_coupe' || opts?.modelId === 'yildiz_78') && SPRITES.v_classic_coupe) {
    return SPRITES.v_classic_coupe;
  }
  if ((opts?.variant === 'hatchback' || category === 'economy') && SPRITES.v_hatchback) {
    return getTintedVehicleImage(SPRITES.v_hatchback, color, 'hatchback');
  }
  if (category === 'sport' && SPRITES.v_sport) return SPRITES.v_sport;
  if (category === 'suv' && SPRITES.v_suv) {
    return getTintedVehicleImage(SPRITES.v_suv, color, 'suv');
  }
  if (SPRITES.v_sedan) {
    return getTintedVehicleImage(SPRITES.v_sedan, color, 'sedan');
  }

  const [c, ctx] = makeCanvas(40, 24);
  px(ctx, 2, 3, 36, 18, '#2b1912');
  px(ctx, 3, 4, 34, 16, color);
  return c;
}

/**
 * Draws a high-detail Stardew building PNG sprite aligned to its tile footprint,
 * plus an authentic wooden/neon hanging nameplate & warm night window glow!
 */
export function drawPixelBuilding(
  ctx: CanvasRenderingContext2D,
  x: number,
  y: number,
  wTiles: number,
  hTiles: number,
  opts: {
    roofColor: string;
    wallColor: string;
    label: string;
    doorTileX: number;
    hasGarageDoor?: boolean;
    isNight?: boolean;
    neonSign?: boolean;
  }
) {
  const w = wTiles * TILE;
  const h = hTiles * TILE;

  // Map building label to our detailed pixel-art building PNG
  let img: HTMLImageElement | undefined;
  const lbl = opts.label.toUpperCase();
  if (lbl.includes('KİRALIK') || lbl.includes('BOŞ DÜKKAN')) img = SPRITES.b_vacant;
  else if (lbl.includes('BERBER')) img = SPRITES.b_barber;
  else if (lbl.includes('KIYAFET') || lbl.includes('BUTİK') || lbl.includes('MODA')) img = SPRITES.b_clothes;
  else if (lbl.includes('AYAKKABI') || lbl.includes('KUNDU')) img = SPRITES.b_shoes;
  else if (lbl.includes('MOBİLYA')) img = SPRITES.b_furniture;
  else if (lbl.includes('BEYAZ EŞYA') || lbl.includes('MUTFAK')) img = SPRITES.b_appliances;
  else if (lbl.includes('PARÇA') || lbl.includes('YEDEK')) img = SPRITES.b_parts;
  else if (lbl.includes('BOYA')) img = SPRITES.b_tuner_paint;
  else if (lbl.includes('KAPORTA') || lbl.includes('BODY')) img = SPRITES.b_tuner_body;
  else if (lbl.includes('NEON') || lbl.includes('SES')) img = SPRITES.b_tuner_neon;
  else if (lbl.includes('MOTOR') || lbl.includes('TURBO')) img = SPRITES.b_tuner_engine;
  else if (lbl.includes('HURDA')) img = SPRITES.b_junk_shack;
  else if (lbl.includes('EVİM')) img = SPRITES.b_home;
  else if (lbl.includes('GARAJ')) img = SPRITES.b_garage;
  else if (lbl.includes('KOÇ OTO')) img = SPRITES.b_shop_player;
  else if (lbl.includes('HASAN') || lbl.includes('ŞİMŞEK')) img = SPRITES.b_shop_rival;
  else if (lbl.includes('MARKET') || lbl.includes('BÜFE')) img = SPRITES.b_market;
  else if (lbl.includes('LOKANTA') || lbl.includes('KAFE')) img = SPRITES.b_restaurant;
  else if (lbl.includes('MUHTAR')) img = SPRITES.b_townhall;
  else if (lbl.includes('PETROL')) img = SPRITES.b_gas_station;
  else if (lbl.includes('EV') || lbl.includes('KONUT') || lbl.includes('LOJMAN')) img = SPRITES.b_cottage ?? SPRITES.b_home;
  else if (lbl.includes('YIKAMA') || lbl.includes('ELEKTRİK') || lbl.includes('GALERİ') || lbl.includes('LASTİK')) img = SPRITES.b_shop_rival;

  // Soft purple-tinted ground drop shadow
  ctx.fillStyle = 'rgba(24, 18, 32, 0.30)';
  ctx.fillRect(x + 4, y + h - 6, w - 4, 12);

  if (img) {
    // Draw slightly grander so buildings & garage doors naturally tower over realistic-scaled cars!
    ctx.drawImage(img, x - 9, y - 20, w + 18, h + 22);
  } else {
    ctx.fillStyle = '#2b1912';
    ctx.fillRect(x, y, w, h);
    ctx.fillStyle = opts.wallColor;
    ctx.fillRect(x + 3, y + 20, w - 6, h - 23);
    ctx.fillStyle = opts.roofColor;
    ctx.fillRect(x - 2, y, w + 4, Math.floor(h * 0.45));
  }

  // Cozy Stardew wooden (or neon!) signboard centered cleanly along the roof eave
  const signW = Math.min(w - 6, Math.max(82, opts.label.length * 7 + 16));
  const signX = Math.floor(x + (w - signW) / 2);
  const signY = Math.floor(y + h * 0.34);

  ctx.fillStyle = opts.neonSign ? '#18122b' : '#3b2314';
  ctx.fillRect(signX - 2, signY - 2, signW + 4, 18);
  ctx.fillStyle = opts.neonSign ? '#2a1d4d' : '#f2dfc0';
  ctx.fillRect(signX, signY, signW, 14);
  if (opts.neonSign) {
    ctx.strokeStyle = '#ff6ef7';
    ctx.lineWidth = 2;
    ctx.strokeRect(signX - 1, signY - 1, signW + 2, 16);
  } else {
    // Brass corner rivets
    ctx.fillStyle = '#b87d32';
    ctx.fillRect(signX + 1, signY + 1, 2, 2);
    ctx.fillRect(signX + signW - 3, signY + 1, 2, 2);
  }

  ctx.fillStyle = opts.neonSign ? '#7df9ff' : '#331c0e';
  ctx.font = 'bold 9px monospace';
  ctx.textAlign = 'center';
  ctx.fillText(opts.label, signX + signW / 2, signY + 10);
}

/**
 * High-detail interior workshop furniture renderer
 */
export function drawShopFurniture(
  ctx: CanvasRenderingContext2D,
  furnitureId: string,
  tileX: number,
  tileY: number
) {
  const x = tileX * TILE;
  const y = tileY * TILE;

  if (furnitureId === 'hydraulic_lift' && SPRITES.f_lift) {
    ctx.drawImage(SPRITES.f_lift, x - 20, y - 24, 108, 102);
    return;
  }
  if (furnitureId === 'tool_cabinet' && SPRITES.f_cabinet) {
    ctx.drawImage(SPRITES.f_cabinet, x - 4, y - 14, 52, 56);
    return;
  }

  switch (furnitureId) {
    case 'desk_basic':
      ctx.fillStyle = 'rgba(24,18,32,0.28)';
      ctx.fillRect(x + 2, y + 26, 62, 6);
      ctx.fillStyle = '#2b1912';
      ctx.fillRect(x, y, 64, 30);
      ctx.fillStyle = '#a86c3b';
      ctx.fillRect(x + 2, y + 2, 60, 24);
      ctx.fillStyle = '#cc8d54';
      ctx.fillRect(x + 3, y + 3, 58, 9);
      // Ledger paper & mug
      ctx.fillStyle = '#f5ebd6';
      ctx.fillRect(x + 42, y + 6, 12, 14);
      ctx.fillStyle = '#5c3b23';
      ctx.fillRect(x + 44, y + 9, 8, 2);
      ctx.fillRect(x + 44, y + 13, 6, 2);
      // Wooden swivel chair
      ctx.fillStyle = '#2b1912';
      ctx.fillRect(x + 18, y + 30, 24, 16);
      ctx.fillStyle = '#754624';
      ctx.fillRect(x + 20, y + 32, 20, 12);
      break;
    case 'desk_luxury':
      ctx.fillStyle = 'rgba(24,18,32,0.32)';
      ctx.fillRect(x, y + 28, 70, 8);
      ctx.fillStyle = '#24140e';
      ctx.fillRect(x - 2, y - 2, 68, 34);
      ctx.fillStyle = '#5e2f1e';
      ctx.fillRect(x, y, 64, 28);
      ctx.fillStyle = '#82432c';
      ctx.fillRect(x + 2, y + 2, 60, 10);
      ctx.fillStyle = '#f0be3c';
      ctx.fillRect(x + 4, y + 22, 56, 3);
      // Executive leather chair
      ctx.fillStyle = '#1f161a';
      ctx.fillRect(x + 16, y + 32, 28, 20);
      ctx.fillStyle = '#472c36';
      ctx.fillRect(x + 19, y + 34, 22, 14);
      break;
    case 'pc_desktop':
      ctx.fillStyle = '#242830';
      ctx.fillRect(x + 6, y - 10, 26, 20);
      ctx.fillStyle = '#5cc7ff';
      ctx.fillRect(x + 8, y - 8, 22, 14);
      ctx.fillStyle = '#c4eeff';
      ctx.fillRect(x + 10, y - 6, 8, 3);
      ctx.fillStyle = '#d6dce3';
      ctx.fillRect(x + 8, y + 12, 22, 6);
      break;
    case 'laptop_pro':
      ctx.fillStyle = '#1a1d26';
      ctx.fillRect(x + 4, y - 8, 30, 18);
      ctx.fillStyle = '#3ef5b8';
      ctx.fillRect(x + 6, y - 6, 26, 13);
      ctx.fillStyle = '#183d35';
      ctx.fillRect(x + 8, y - 4, 22, 4);
      ctx.fillStyle = '#464d5e';
      ctx.fillRect(x + 2, y + 10, 34, 7);
      break;
    case 'shop_heater':
      ctx.fillStyle = '#242830';
      ctx.fillRect(x, y - 4, 40, 26);
      ctx.fillStyle = '#e6edf2';
      ctx.fillRect(x + 2, y - 2, 36, 20);
      ctx.fillStyle = '#38404d';
      ctx.fillRect(x + 6, y + 4, 28, 10);
      ctx.fillStyle = '#ff6b35';
      ctx.fillRect(x + 8, y + 7, 24, 4);
      break;
    case 'coffee_corner':
      ctx.fillStyle = '#2b1912';
      ctx.fillRect(x, y, 58, 28);
      ctx.fillStyle = '#b85335';
      ctx.fillRect(x + 3, y + 3, 52, 20);
      ctx.fillStyle = '#d46c4a';
      ctx.fillRect(x + 5, y + 5, 22, 14);
      ctx.fillRect(x + 30, y + 5, 22, 14);
      // Turkish tea semaver / coffee station
      ctx.fillStyle = '#2b1912';
      ctx.fillRect(x + 62, y + 2, 20, 24);
      ctx.fillStyle = '#d6dce3';
      ctx.fillRect(x + 64, y + 4, 16, 20);
      ctx.fillStyle = '#c4362c';
      ctx.fillRect(x + 67, y + 8, 10, 9);
      break;
    case 'neon_sign':
      ctx.fillStyle = '#19122b';
      ctx.fillRect(x - 26, y - 16, 118, 24);
      ctx.strokeStyle = '#ff52e5';
      ctx.lineWidth = 2;
      ctx.strokeRect(x - 26, y - 16, 118, 24);
      ctx.fillStyle = '#75f6ff';
      ctx.font = 'bold 10px monospace';
      ctx.textAlign = 'center';
      ctx.fillText('KOÇ OTO MODİFİYE', x + 33, y);
      break;
  }
}
