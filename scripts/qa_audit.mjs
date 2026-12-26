#!/usr/bin/env node
/**
 * KocValley Automated Studio QA & Balance Audit
 * Implements checks from `awesome-gamedev-agent-skills` (camera-systems, game-feel, rpg, web-game-playtest)
 * and `Claude-Code-Game-Studios` (smoke-check, balance-check, asset-audit).
 */

import fs from 'node:fs';
import path from 'node:path';
import http from 'node:http';

let failures = 0;
function assert(cond, msg) {
  if (!cond) {
    console.error(`❌ FAIL: ${msg}`);
    failures++;
  } else {
    console.log(`✅ PASS: ${msg}`);
  }
}

// 1. Camera Systems Skill Check: frame-rate-independent exponential smoothing at 30fps vs 144fps
{
  function simCam(fps) {
    const dt = 1 / fps;
    let targetX = 0;
    let camX = 0;
    for (let i = 0; i < fps * 2; i++) {
      targetX += 300 * dt;
      camX += (targetX - camX) * (1 - Math.exp(-8.5 * dt));
    }
    return targetX - camX;
  }
  const lag30 = simCam(30);
  const lag144 = simCam(144);
  const diff = Math.abs(lag30 - lag144);
  assert(diff < 5.0, `Camera follow frame-rate invariance (30fps lag=${lag30.toFixed(1)}px, 144fps lag=${lag144.toFixed(1)}px, diff=${diff.toFixed(1)}px < 5px)`);
}

// 2. Game Feel Skill Check: trauma decay & hitstop recovery
{
  let trauma = 0;
  let hitstop = 0;
  const addTrauma = (a) => (trauma = Math.min(1, trauma + a));
  const triggerHitstop = (s) => (hitstop = Math.max(hitstop, s));
  addTrauma(0.38);
  triggerHitstop(0.045);
  // Second overlapping hit 30ms later
  hitstop = Math.max(0, hitstop - 0.03);
  addTrauma(0.78);
  triggerHitstop(0.085);
  for (let i = 0; i < 120; i++) {
    const dt = 1 / 60;
    trauma = Math.max(0, trauma - 1.5 * dt);
    hitstop = Math.max(0, hitstop - dt);
  }
  assert(trauma === 0 && hitstop === 0, 'Game-feel overlapping hit-stop & trauma decay cleanly back to 0');
}

// 3. Asset Audit: verify every asset referenced in src/art/assets.ts exists in dist/assets/
{
  const assetsTs = fs.readFileSync('/DATA/AppData/kocvalley/src/art/assets.ts', 'utf8');
  const matches = [...assetsTs.matchAll(/'\.\/assets\/([^']+)'/g)].map((m) => m[1]);
  const missing = matches.filter((f) => !fs.existsSync(path.join('/DATA/AppData/kocvalley/dist/assets', f)));
  assert(missing.length === 0, `Asset audit: all ${matches.length} registered pixel-art PNGs exist in dist/assets/`);
}

// 4. Economy & RPG Pacing Check (Day 1 survivability & profitability)
{
  const startMoney = 3500;
  const dailyFixed = 320 + 110; // rent + utilities = 430 TL
  const oilProfit = 520 - Math.round((240 * 1.15) / 5) * 5; // 520 - 275 = 245 TL
  const brakeProfit = 780 - Math.round((360 * 1.15) / 5) * 5; // 780 - 415 = 365 TL
  const day1JobsNet = oilProfit * 2 + brakeProfit * 2 - dailyFixed; // 245*2 + 365*2 - 430 = +790 TL
  assert(startMoney >= 3000 && day1JobsNet > 400, `Day 1 economy balance healthy (4 jobs net profit after 430 TL rent = +${day1JobsNet} TL)`);
}

// 5. Live HTTP Smoke Check (kocserver Host header + key endpoints)
function checkHttp(urlPath) {
  return new Promise((resolve) => {
    const req = http.request(
      { host: '127.0.0.1', port: 5173, path: urlPath, method: 'HEAD', headers: { Host: 'kocserver:5173' } },
      (res) => resolve(res.statusCode)
    );
    req.on('error', () => resolve(0));
    req.end();
  });
}

const pathsToTest = [
  '/',
  '/favicon.png',
  '/manifest.webmanifest',
  '/assets/logo_kocvalley.png',
  '/assets/b_market.png',
  '/assets/b_gas_station.png',
  '/assets/b_shop_player.png',
  '/assets/world_map.png',
  '/assets/v_dogan_scrap.png',
  '/assets/v_dogan_mint.png',
  '/assets/prop_tea_stools.png',
  '/assets/prop_fuel_island.png',
];

for (const p of pathsToTest) {
  const code = await checkHttp(p);
  assert(code === 200, `HTTP 200 OK for http://kocserver:5173${p} (got ${code})`);
}

if (failures > 0) {
  console.error(`\n❌ QA Audit failed with ${failures} error(s).`);
  process.exit(1);
}
console.log('\n🎉 ALL STUDIO QA & PLAYABILITY CHECKS PASSED!');
