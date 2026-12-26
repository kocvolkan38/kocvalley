import { SPRITES, preloadPixelAssets } from '../art/assets';
import {
  TILE,
  drawAutoRoadDetails,
  drawPixelBuilding,
  drawShopFurniture,
  getCharacterSprite,
  getPetSprite,
  getTileSprite,
  getTreeSprite,
  getVehicleSprite,
} from '../art/pixelArt';
import { BUSINESS_TYPE_INFO, CAR_MODEL_MAP, PASSOUT_MINUTE, SEASON_INFO } from '../data/catalog';
import { createInitialState, getShopBonuses, loadGame, saveGame } from '../state/gameState';
import {
  ActiveRaceState,
  Direction,
  ExteriorSceneId,
  GameState,
  OwnedVehicle,
  SceneId,
  TunerMods,
} from '../types';
import { launchRepairMinigame } from '../ui/repairMinigame';
import { TouchControls } from '../ui/touchControls';
import { UiManager } from '../ui/uiManager';
import { InteractableZone, SCENES, ScenePortal, WORLD_MAP_NODES, isPointSolid } from '../world/scenes';
import { audio } from './audio';
import { CameraAndJuice } from './juice';
import {
  checkMilestones,
  checkPendingOrders,
  ensureWelcomeCustomer,
  getNpcsInScene,
  getPendingScenarioForNpc,
  grantXp,
  maybeSpawnCustomer,
  salvageScrapNode,
  sleepAndAdvanceDay,
} from './simulation';

interface Particle {
  x: number;
  y: number;
  vx: number;
  vy: number;
  size: number;
  color: string;
  life: number;
  maxLife?: number;
  world?: boolean;
}

interface NpcRuntime {
  scene: SceneId;
  x: number;
  y: number;
  targetX: number;
  targetY: number;
  dir: Direction;
  walkPhase: number;
  pauseTimer: number;
  moving: boolean;
}

interface Critter {
  x: number;
  y: number;
  vx: number;
  vy: number;
  color: string;
  phase: number;
}

interface TrafficCar {
  scene: SceneId;
  pathIdx: number;
  wpIdx: number;
  x: number;
  y: number;
  angle: number;
  speed: number;
  maxSpeed: number;
  category: 'sedan' | 'suv' | 'classic' | 'sport' | 'commercial' | 'economy';
  variant?: 'taxi' | 'pickup' | 'van' | 'hatchback' | 'classic_coupe';
  color: string;
  braking: boolean;
}

interface SidewalkPedestrian {
  scene: SceneId;
  routeIdx: number;
  wpIdx: number;
  forward: boolean;
  x: number;
  y: number;
  dir: Direction;
  walkPhase: number;
  pauseTimer: number;
  shirt: string;
  pants: string;
  hair: string;
  skin: string;
}

interface RoamingPet {
  id: string;
  name: string;
  kind: 'cat' | 'dog';
  coat: string;
  scene: SceneId;
  homeX: number;
  homeY: number;
  x: number;
  y: number;
  targetX: number;
  targetY: number;
  dir: 'left' | 'right';
  animPhase: number;
  sitTimer: number;
  sitting: boolean;
  petCooldown: number;
}

export class KocValleyGame {
  private canvas: HTMLCanvasElement;
  private ctx: CanvasRenderingContext2D;
  private state: GameState;
  private ui: UiManager;
  private touch: TouchControls;

  private keys = new Set<string>();
  private lastTs = 0;
  private walkAnim = 0;
  private isPlayerMoving = false;
  private isBraking = false;
  private footstepTimer = 0;
  private exhaustTimer = 0;
  private chimneyTimer = 0;
  private hudTimer = 0;
  private portalCooldown = 0;
  private prevSceneBeforeMap: SceneId = 'home_yard';

  private weatherParticles: Particle[] = [];
  private worldParticles: Particle[] = [];
  private critters: Critter[] = [];
  private npcRuntime = new Map<string, NpcRuntime>();
  private trafficCars: TrafficCar[] = [];
  private pedestrians: SidewalkPedestrian[] = [];
  private pets: RoamingPet[] = [];
  private livingWorldScene: SceneId | null = null;
  private juice = new CameraAndJuice();
  private playerVelX = 0;
  private playerVelY = 0;

  private activeRace: ActiveRaceState | null = null;
  private raceNotifyShownTonight = false;
  private arrangeMode = false;
  private selectedArrangeItemId: string | null = null;

  constructor() {
    this.canvas = document.getElementById('game-canvas') as HTMLCanvasElement;
    this.ctx = this.canvas.getContext('2d')!;
    this.state = loadGame() ?? createInitialState();
    audio.muted = this.state.soundMuted;
    audio.musicMuted = Boolean(this.state.musicMuted);
    document.body.classList.toggle('accessible-font', Boolean(this.state.highContrastFont));

    this.ui = new UiManager({
      getState: () => this.state,
      setState: (s) => {
        this.state = s;
        this.ui.updateHud();
      },
      toggleMap: () => this.toggleWorldMap(),
      toggleMount: () => this.toggleVehicleMount(),
      sleepNow: () => this.triggerSleep(false),
      onStartNewGame: () => {
        this.state = createInitialState();
        saveGame(this.state);
        this.npcRuntime.clear();
        this.ui.updateHud();
        this.ui.notify(
          'KoçVadisi’ne hoş geldin! Scooterına binip (F) doğudaki Sanayi Bölgesi’ndeki dükkanına gidebilirsin.',
          'good'
        );
        this.refreshTouchVisibility();
      },
      onContinueGame: () => {
        const saved = loadGame();
        if (saved) this.state = saved;
        audio.muted = this.state.soundMuted;
        this.ui.updateHud();
        this.ui.notify(
          `Hoş geldin! Yıl ${this.state.year}, ${SEASON_INFO[this.state.season].name} ${this.state.day}`,
          'info'
        );
        this.refreshTouchVisibility();
      },
      isRaceRunning: () => this.activeRace !== null,
      getRaceBanner: () => this.getRaceBannerText(),
      getPromptText: () => this.getNearbyPrompt()?.text ?? null,
      triggerPromptAction: () => this.handleInteract(),
      refreshTouchVisibility: () => this.refreshTouchVisibility(),
      onJuiceFeedback: (tier, popupText, color) => {
        this.juice.feedback(tier);
        if (popupText) {
          this.juice.spawnPopup(this.state.playerX, this.state.playerY - 34, popupText, color ?? '#ffe566', 1.15);
        }
      },
      isReduceMotion: () => this.juice.reduceMotion,
      toggleReduceMotion: () => {
        this.juice.reduceMotion = !this.juice.reduceMotion;
      },
      isArrangeMode: () => this.arrangeMode,
      toggleArrangeMode: () => this.toggleArrangeMode(),
    });

    this.touch = new TouchControls({
      onInteract: () => this.handleInteract(),
      onMount: () => this.toggleVehicleMount(),
      onMap: () => this.toggleWorldMap(),
      onPhone: () => {
        if (!this.ui.showTitleScreen) {
          this.ui.phoneApp = 'home';
          this.ui.openModal('phone', 'home');
        }
      },
    });

    this.bindInputs();
    this.resize();
    window.addEventListener('resize', () => this.resize());
    this.initAmbientSystems();
    this.populateLivingWorld(this.state.currentScene);
    this.refreshTouchVisibility();
    preloadPixelAssets();

    requestAnimationFrame((ts) => this.loop(ts));
  }

  private refreshTouchVisibility() {
    const show =
      !this.ui.showTitleScreen &&
      !this.ui.isBlockingInput() &&
      this.state.currentScene !== 'world_map' &&
      (this.touch.isTouchDevice() || this.state.forceTouchControls);
    this.touch.setVisible(show);
  }

  private resize() {
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    this.canvas.width = Math.floor(window.innerWidth * dpr);
    this.canvas.height = Math.floor(window.innerHeight * dpr);
    this.ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    this.ctx.imageSmoothingEnabled = false;
  }

  private bindInputs() {
    window.addEventListener('keydown', (e) => {
      const k = e.key.toLowerCase();
      this.keys.add(k);

      if (this.ui.showTitleScreen) return;

      if (k === 'escape') {
        if (this.ui.activeModal) {
          this.ui.closeModal();
          this.refreshTouchVisibility();
        } else if (this.ui.activeDialogue) {
          this.ui.advanceDialogue();
          this.refreshTouchVisibility();
        } else if (this.state.currentScene === 'world_map') {
          this.toggleWorldMap();
        }
        return;
      }

      if (this.ui.activeDialogue && (k === 'e' || k === 'enter' || k === ' ')) {
        e.preventDefault();
        this.ui.advanceDialogue();
        this.refreshTouchVisibility();
        return;
      }

      if (this.ui.activeModal) return;

      if (k === 'e' || k === 'enter') {
        this.handleInteract();
      } else if (k === 'f') {
        this.toggleVehicleMount();
      } else if (k === 'm') {
        this.toggleWorldMap();
      } else if (k === 'p') {
        this.ui.phoneApp = 'home';
        this.ui.openModal('phone', 'home');
        this.refreshTouchVisibility();
      } else if (k === 'i') {
        this.ui.openModal('inventory', 'parts');
        this.refreshTouchVisibility();
      } else if (k === 'b') {
        this.toggleArrangeMode();
      }
    });

    window.addEventListener('keyup', (e) => {
      this.keys.delete(e.key.toLowerCase());
    });

    this.canvas.addEventListener('pointerdown', (e) => {
      if (this.ui.showTitleScreen || this.ui.isBlockingInput()) return;
      if (this.state.currentScene === 'world_map') {
        this.handleWorldMapClick(e.clientX, e.clientY);
      } else if (this.arrangeMode) {
        this.handleArrangeClick(e.clientX, e.clientY);
      }
    });
  }

  private toggleArrangeMode() {
    const sc = this.state.currentScene;
    if (sc !== 'home_interior' && sc !== 'home_garage' && sc !== 'repair_shop') {
      this.arrangeMode = false;
      this.selectedArrangeItemId = null;
      return;
    }
    this.arrangeMode = !this.arrangeMode;
    this.selectedArrangeItemId = null;
    audio.click();
    this.ui.notify(
      this.arrangeMode
        ? '📐 Yerleştirme Modu AÇIK! Taşımak istediğin eşyaya tıkla, sonra yeni yerine tıkla!'
        : '📐 Yerleştirme Modu kapatıldı.',
      'info'
    );
    this.ui.updateHud();
  }

  private getMovableItemsInScene(sceneId: SceneId): Array<{ id: string; label: string; tx: number; ty: number }> {
    const s = this.state;
    const pos = s.placedPositions || {};
    const list: Array<{ id: string; label: string; tx: number; ty: number }> = [];
    if (sceneId === 'home_interior') {
      const defaults: Record<string, [number, number, string]> = {
        home_toaster: [8.85, 2.05, 'Tost Makinesi'],
        home_espresso: [10.9, 1.85, 'Kahve Makinesi'],
        home_oven: [11.6, 4.1, 'Ankastre Fırın'],
        home_bookshelf: [3.7, 1.8, 'Kitaplık'],
        home_aquarium: [3.4, 7.7, 'Akvaryum'],
        home_big_tv: [1.3, 5.8, 'Akıllı TV'],
        home_luxury_sofa: [4.5, 2.1, 'Köşe Koltuk'],
      };
      for (const id of s.ownedHomeItems || []) {
        const custom = pos[id];
        const def = defaults[id];
        if (custom && custom.scene === sceneId) list.push({ id, label: def?.[2] ?? id, tx: custom.x, ty: custom.y });
        else if (def) list.push({ id, label: def[2], tx: def[0], ty: def[1] });
      }
    } else if (sceneId === 'repair_shop') {
      const bonuses = getShopBonuses(s);
      for (const f of bonuses.activeFurniture) {
        const custom = pos[f.id];
        list.push({
          id: f.id,
          label: f.name,
          tx: custom && custom.scene === sceneId ? custom.x : f.tileX,
          ty: custom && custom.scene === sceneId ? custom.y : f.tileY,
        });
      }
    }
    // Also allow any item moved specifically into home_garage or current room via cargo box!
    for (const [id, p] of Object.entries(pos)) {
      if (p.scene === sceneId && !list.some((x) => x.id === id)) {
        list.push({ id, label: id, tx: p.x, ty: p.y });
      }
    }
    return list;
  }

  private handleArrangeClick(clientX: number, clientY: number) {
    const vw = window.innerWidth;
    const zoom = vw < 700 ? 1.15 : 1.5;
    const wx = clientX / zoom + this.juice.camX;
    const wy = clientY / zoom + this.juice.camY;
    const tx = Number((wx / TILE).toFixed(1));
    const ty = Number((wy / TILE).toFixed(1));
    const scene = SCENES[this.state.currentScene];
    const items = this.getMovableItemsInScene(this.state.currentScene);

    if (!this.selectedArrangeItemId) {
      let best: { id: string; label: string; d: number } | null = null;
      for (const it of items) {
        const d = Math.hypot(it.tx - tx, it.ty - ty);
        if (d < 2.2 && (!best || d < best.d)) best = { id: it.id, label: it.label, d };
      }
      if (best) {
        this.selectedArrangeItemId = best.id;
        audio.click();
        this.ui.notify(`✋ "${best.label}" seçildi! Yeni konumuna tıkla.`, 'good');
      } else {
        this.ui.notify('Taşımak için sahip olduğun bir eşyanın üzerine tıkla!', 'info');
      }
    } else {
      const clampedX = Math.max(1.2, Math.min(scene.width - 2.4, tx));
      const clampedY = Math.max(2.0, Math.min(scene.height - 2.2, ty));
      if (!this.state.placedPositions) this.state.placedPositions = {};
      this.state.placedPositions[this.selectedArrangeItemId] = {
        scene: this.state.currentScene,
        x: clampedX,
        y: clampedY,
      };
      audio.wrench();
      this.ui.notify('📐 Eşya yeni yerine taşındı!', 'good');
      this.selectedArrangeItemId = null;
      saveGame(this.state);
    }
  }

  private initAmbientSystems() {
    this.weatherParticles = [];
    for (let i = 0; i < 48; i++) {
      this.weatherParticles.push({
        x: Math.random() * 1400,
        y: Math.random() * 900,
        vx: -14 - Math.random() * 18,
        vy: 18 + Math.random() * 26,
        size: 3 + Math.floor(Math.random() * 3),
        color: '#ffffff',
        life: 1,
      });
    }
    // Butterflies (day) / Fireflies (night)
    this.critters = [];
    const cols = ['#ffd24c', '#ff94c2', '#8ce6ff', '#fff4a3'];
    for (let i = 0; i < 12; i++) {
      this.critters.push({
        x: 120 + Math.random() * 760,
        y: 120 + Math.random() * 480,
        vx: (Math.random() - 0.5) * 24,
        vy: (Math.random() - 0.5) * 18,
        color: cols[i % cols.length],
        phase: Math.random() * Math.PI * 2,
      });
    }
  }

  private toggleWorldMap() {
    if (this.activeRace) {
      this.ui.notify('Yarış sırasında harita açılamaz!', 'warn');
      return;
    }
    audio.click();
    if (this.state.currentScene === 'world_map') {
      this.state.currentScene = this.prevSceneBeforeMap;
    } else {
      this.prevSceneBeforeMap = this.state.currentScene;
      this.state.currentScene = 'world_map';
    }
    this.ui.updateHud();
    this.refreshTouchVisibility();
  }

  private handleWorldMapClick(clientX: number, clientY: number) {
    const w = window.innerWidth;
    const h = window.innerHeight;
    const mapW = Math.min(760, w - 32);
    const mapH = Math.min(460, h - 130);
    const ox = (w - mapW) / 2;
    const oy = (h - mapH) / 2;

    if (clientX >= ox + mapW - 95 && clientX <= ox + mapW - 8 && clientY >= oy + 8 && clientY <= oy + 40) {
      this.toggleWorldMap();
      return;
    }

    for (const node of WORLD_MAP_NODES) {
      const nx = ox + node.rx * mapW;
      const ny = oy + node.ry * mapH;
      if (Math.hypot(clientX - nx, clientY - ny) <= 46) {
        this.fastTravelTo(node.scene, node.spawnX, node.spawnY);
        return;
      }
    }
  }

  private fastTravelTo(target: ExteriorSceneId, tx: number, ty: number) {
    const isDriving = this.state.drivingVehicleUid !== null;
    if (isDriving) {
      const veh = this.state.vehicles.find((v) => v.uid === this.state.drivingVehicleUid);
      if (veh) {
        if (veh.fuel < 1.5) {
          this.ui.notify('Benzin çok düşük! Yürüyerek git veya yakıt doldur.', 'warn');
        } else {
          veh.fuel = Math.max(0, veh.fuel - 1.8);
          veh.parkedScene = target;
        }
      }
      this.state.timeMinutes += 12;
    } else {
      this.state.timeMinutes += 25;
      this.state.energy = Math.max(0, this.state.energy - 3);
    }

    this.state.currentScene = target;
    this.state.playerX = tx * TILE;
    this.state.playerY = ty * TILE;
    this.worldParticles = [];
    this.portalCooldown = 0.6;
    this.snapCameraNow();
    audio.door();
    this.ui.notify(`${SCENES[target].name} bölgesine ulaştın.`, 'info');
    this.ui.updateHud();
    this.refreshTouchVisibility();
  }

  private getDrivableVehicleNearby(): OwnedVehicle | null {
    const s = this.state;
    const scene = SCENES[s.currentScene];
    if (!scene.isExterior) return null;
    const drivables = s.vehicles.filter(
      (v) => !v.forSale && (!v.isHeritage || (v.heritageStage ?? 0) >= 5)
    );
    return drivables.find((v) => v.parkedScene === s.currentScene) ?? drivables[0] ?? null;
  }

  private toggleVehicleMount() {
    if (this.ui.isBlockingInput() || this.state.currentScene === 'world_map') return;
    if (this.activeRace) {
      this.ui.notify('Yarış sırasında araçtan inemezsin!', 'warn');
      return;
    }
    const scene = SCENES[this.state.currentScene];
    if (!scene.isExterior) {
      this.ui.notify('Bina içinde araç kullanamazsın! Dışarı çık.', 'warn');
      return;
    }

    if (this.state.drivingVehicleUid) {
      const veh = this.state.vehicles.find((v) => v.uid === this.state.drivingVehicleUid);
      if (veh) veh.parkedScene = this.state.currentScene;
      this.state.drivingVehicleUid = null;
      this.state.vehicleSpeed = 0;
      audio.click();
      this.ui.notify('Araçtan indin.', 'info');
      this.ui.updateHud();
      return;
    }

    const veh = this.getDrivableVehicleNearby();
    if (!veh) {
      this.ui.notify('Sürülebilir bir aracın yok!', 'warn');
      return;
    }
    veh.parkedScene = this.state.currentScene;
    this.state.drivingVehicleUid = veh.uid;
    this.state.vehicleSpeed = 0;
    audio.engineStart();
    this.ui.notify(`${veh.name} çalıştırıldı! (Yakıt: ${veh.fuel.toFixed(1)}/${veh.maxFuel}L)`, 'good');
    this.ui.updateHud();
  }

  private getNpcWorldPos(npcId: string, defaultTileX: number, defaultTileY: number) {
    const rt = this.npcRuntime.get(npcId);
    if (rt && rt.scene === this.state.currentScene) {
      return { x: rt.x, y: rt.y };
    }
    return { x: defaultTileX * TILE + 16, y: defaultTileY * TILE + 16 };
  }

  private getNearbyPrompt(): { text: string; run: () => void } | null {
    const s = this.state;
    if (s.currentScene === 'world_map' || this.activeRace) return null;
    const scene = SCENES[s.currentScene];
    const px = s.playerX;
    const py = s.playerY;

    // 1. Night Street Race Start Point
    if (
      scene.isExterior &&
      s.timeMinutes >= 21 * 60 &&
      !s.nightRace.completedTonight &&
      s.nightRace.scene === s.currentScene
    ) {
      const sx = s.nightRace.startX * TILE + TILE / 2;
      const sy = s.nightRace.startY * TILE + TILE / 2;
      if (Math.hypot(px - sx, py - sy) < 68) {
        return {
          text: `🏁 Gece Yarışına Katıl (${s.nightRace.entryFee} TL giriş • ${s.nightRace.prizeMoney} TL ödül) [E]`,
          run: () => this.startStreetRace(),
        };
      }
    }

    // 2. Doors
    for (const p of scene.portals) {
      if (p.autoTrigger) continue;
      const cx = (p.x + p.w / 2) * TILE;
      const cy = (p.y + p.h / 2) * TILE;
      if (Math.hypot(px - cx, py - cy) < 54) {
        return { text: `🚪 ${p.label} [E]`, run: () => this.enterPortal(p) };
      }
    }

    // 3. Interactables
    for (const iz of scene.interactables) {
      const cx = (iz.x + iz.w / 2) * TILE;
      const cy = (iz.y + iz.h / 2) * TILE;
      if (Math.hypot(px - cx, py - cy) < Math.max(iz.w, iz.h) * TILE * 0.65 + 26) {
        return { text: `✋ ${iz.label}`, run: () => this.triggerInteractable(iz) };
      }
    }

    // 4. Patrolling NPCs
    const npcs = getNpcsInScene(s, s.currentScene);
    for (const { npc, sched } of npcs) {
      const pos = this.getNpcWorldPos(npc.id, sched.x, sched.y);
      if (Math.hypot(px - pos.x, py - pos.y) < 56) {
        const hasQuest = getPendingScenarioForNpc(s, npc.id) !== null;
        return {
          text: `💬 ${npc.name} ile Konuş${hasQuest ? ' (!)' : ''} [E]`,
          run: () => {
            // Turn NPC to face player!
            const rt = this.npcRuntime.get(npc.id);
            if (rt) {
              const dx = px - rt.x;
              const dy = py - rt.y;
              rt.dir = Math.abs(dx) > Math.abs(dy) ? (dx < 0 ? 'left' : 'right') : dy < 0 ? 'up' : 'down';
              rt.moving = false;
              rt.pauseTimer = 3.0;
            }
            this.ui.openNpcDialogue(npc);
            this.refreshTouchVisibility();
          },
        };
      }
    }

    // 5. Delivered Cargo Boxes outside home or inside Home/Garage/Shop
    const deliveredBoxes = (s.cargoBoxes || []).filter((b) => b.delivered && !b.opened);
    if (deliveredBoxes.length > 0 && s.currentScene === 'home_yard') {
      if (Math.hypot(px - 7.8 * TILE, py - 8.2 * TILE) < 56) {
        return {
          text: `📦 Gelen Kargo Kutusu (${deliveredBoxes.length} adet) — Aç [E]`,
          run: () => {
            this.ui.openModal('cargo_box');
            this.refreshTouchVisibility();
          },
        };
      }
    }

    // 6. Junkyard Daily 3 Salvageable Parts!
    if (s.currentScene === 'hurdalik') {
      for (const node of s.scrapNodes || []) {
        if (node.salvaged) continue;
        const sx = node.x * TILE + 16;
        const sy = node.y * TILE + 16;
        if (Math.hypot(px - sx, py - sy) < 56) {
          return {
            text: `♻️ Hurdadan Parça Sök (Kondisyon ~%${node.condition}) [E]`,
            run: () => {
              launchRepairMinigame({
                title: 'Hurdalık Parça Sökümü',
                subtitle: 'Paslı civataları hızlıca sök ve parçayı çıkar!',
                sweetSpotBonus: 0.08,
                kind: 'salvage',
                onComplete: (res) => {
                  if (salvageScrapNode(s, node.id, res.bonusMult, this.ui.notify)) {
                    this.juice.feedback('medium');
                    this.juice.spawnPopup(sx, sy - 24, '♻️ Çıkma Parça!', '#7df9ff', 1.15);
                    this.ui.updateHud();
                  }
                },
                onCancel: () => {},
              });
            },
          };
        }
      }
    }

    // 7. Cozy Roaming Cats & Dogs (pettable!)
    for (const pet of this.pets) {
      if (pet.scene !== s.currentScene) continue;
      if (Math.hypot(px - pet.x, py - pet.y) < 46) {
        return {
          text: `🐾 ${pet.name}’i Sev (${pet.kind === 'cat' ? 'Kedi' : 'Köpek'}) [E]`,
          run: () => this.petAnimal(pet),
        };
      }
    }

    return null;
  }

  private handleInteract() {
    if (this.ui.showTitleScreen || this.ui.activeModal) return;
    if (this.ui.activeDialogue) {
      this.ui.advanceDialogue();
      this.refreshTouchVisibility();
      return;
    }
    const near = this.getNearbyPrompt();
    if (near) near.run();
  }

  private enterPortal(p: ScenePortal) {
    if (this.activeRace) return;
    if (this.state.drivingVehicleUid && !p.allowVehicle) {
      const veh = this.state.vehicles.find((v) => v.uid === this.state.drivingVehicleUid);
      if (veh) veh.parkedScene = this.state.currentScene;
      this.state.drivingVehicleUid = null;
      this.state.vehicleSpeed = 0;
    }
    if (this.state.drivingVehicleUid && p.allowVehicle) {
      const veh = this.state.vehicles.find((v) => v.uid === this.state.drivingVehicleUid);
      if (veh) veh.parkedScene = p.targetScene;
    }

    this.state.currentScene = p.targetScene;
    this.state.playerX = p.targetX * TILE + TILE / 2;
    this.state.playerY = p.targetY * TILE + TILE / 2;
    this.arrangeMode = false;
    this.selectedArrangeItemId = null;
    this.worldParticles = [];
    this.portalCooldown = 0.55;
    if (p.targetScene === 'home_garage') {
      this.state.scenarioFlags['visited_garage'] = true;
    }
    if (p.targetScene === 'repair_shop') {
      ensureWelcomeCustomer(this.state, this.ui.notify);
    }
    this.snapCameraNow();
    audio.door();
    this.ui.updateHud();
  }

  private snapCameraNow() {
    const scene = SCENES[this.state.currentScene];
    const vw = window.innerWidth;
    const vh = window.innerHeight;
    const zoom = vw < 700 ? 1.15 : 1.5;
    this.juice.snapTo(
      this.state.playerX,
      this.state.playerY,
      vw / zoom,
      vh / zoom,
      scene.width * TILE,
      scene.height * TILE
    );
  }

  private triggerInteractable(iz: InteractableZone) {
    switch (iz.action) {
      case 'sleep':
        this.triggerSleep(false);
        break;
      case 'open_map':
        this.toggleWorldMap();
        break;
      case 'gas_shop':
        this.ui.openModal('fuel_pump');
        break;
      case 'business_slot':
        this.ui.selectedBusinessSlotId = iz.businessSlotId ?? null;
        this.ui.openModal('business_slot');
        break;
      default:
        this.ui.openModal(iz.action);
        break;
    }
    this.refreshTouchVisibility();
  }

  private triggerSleep(passedOut: boolean) {
    this.activeRace = null;
    this.raceNotifyShownTonight = false;
    sleepAndAdvanceDay(this.state, passedOut, this.ui.notify);
    this.ui.openModal('daily_report');
    this.ui.updateHud();
    this.refreshTouchVisibility();
  }

  private startStreetRace() {
    const s = this.state;
    if (!s.drivingVehicleUid) {
      this.ui.notify('Yarışa katılmak için önce bir araca veya scootera bin (F)!', 'warn');
      return;
    }
    const veh = s.vehicles.find((v) => v.uid === s.drivingVehicleUid)!;
    if (veh.fuel < 4) {
      this.ui.notify('Benzin çok az! Önce KoçPetrol’den yakıt doldur!', 'bad');
      return;
    }
    if (s.money < s.nightRace.entryFee) {
      this.ui.notify(`Yarış giriş ücreti (${s.nightRace.entryFee} TL) için paran yetmiyor!`, 'bad');
      return;
    }

    s.money -= s.nightRace.entryFee;
    s.playerX = s.nightRace.startX * TILE + TILE / 2;
    s.playerY = s.nightRace.startY * TILE + TILE / 2;
    s.vehicleAngle = 0;
    s.vehicleSpeed = 0;

    const sx = s.nightRace.startX * TILE + TILE / 2;
    const sy = s.nightRace.startY * TILE + TILE / 2;

    this.activeRace = {
      running: true,
      countdown: 3.0,
      checkpointIndex: 0,
      elapsedSec: 0,
      rivals: [
        {
          name: 'Emre GT',
          color: '#e02f2f',
          x: sx,
          y: sy - 26,
          angle: 0,
          speed: 0,
          maxSpeed: 235 + s.level * 12,
          checkpointIndex: 0,
          finished: false,
          finishTime: 0,
        },
        {
          name: 'Gece Şahini',
          color: '#2e86de',
          x: sx,
          y: sy + 26,
          angle: 0,
          speed: 0,
          maxSpeed: 215 + s.level * 10,
          checkpointIndex: 0,
          finished: false,
          finishTime: 0,
        },
      ],
      playerFinished: false,
      playerFinishTime: 0,
    };

    audio.raceBeep(false);
    this.ui.notify(`🏁 ${s.nightRace.routeName} başlıyor! Sarı kontrol noktalarından geçip bitişe ulaş!`, 'warn');
    this.ui.updateHud();
  }

  private getRaceBannerText(): string | null {
    const r = this.activeRace;
    if (!r) return null;
    if (r.countdown > 0) return `🏁 HAZIRLAN! ${Math.ceil(r.countdown)}...`;
    const totalCp = this.state.nightRace.checkpoints.length;
    const targetTxt =
      r.checkpointIndex < totalCp
        ? `Kontrol Noktası ${r.checkpointIndex + 1}/${totalCp}`
        : '🏁 BİTİŞ ÇİZGİSİNE SÜR!';
    return `🏁 ${this.state.nightRace.routeName} • ${targetTxt} • ${r.elapsedSec.toFixed(1)}s`;
  }

  private updateRace(dt: number) {
    const r = this.activeRace;
    if (!r) return;
    const nr = this.state.nightRace;

    if (r.countdown > 0) {
      const prev = Math.ceil(r.countdown);
      r.countdown -= dt;
      const cur = Math.ceil(r.countdown);
      if (cur !== prev && cur > 0) audio.raceBeep(false);
      if (r.countdown <= 0) {
        r.countdown = 0;
        audio.raceBeep(true);
      }
      return;
    }

    r.elapsedSec += dt;

    const target =
      r.checkpointIndex < nr.checkpoints.length
        ? nr.checkpoints[r.checkpointIndex]
        : { x: nr.finishX, y: nr.finishY };
    const tx = target.x * TILE + TILE / 2;
    const ty = target.y * TILE + TILE / 2;

    if (Math.hypot(this.state.playerX - tx, this.state.playerY - ty) < 56) {
      r.checkpointIndex += 1;
      audio.click();
      if (r.checkpointIndex > nr.checkpoints.length) {
        r.playerFinished = true;
        r.playerFinishTime = r.elapsedSec;
        const place = r.rivals.filter((rv) => rv.finished).length + 1;
        nr.completedTonight = true;
        this.activeRace = null;

        if (place === 1) {
          this.state.money += nr.prizeMoney;
          this.state.todayStats.incomeRaces += nr.prizeMoney;
          this.state.reputation = Math.min(100, this.state.reputation + 5);
          grantXp(this.state, 95, this.ui.notify);
          audio.levelUp();
          this.ui.notify(`🏆 1. OLDUN! +${nr.prizeMoney} TL yarış ödülü ve +95 XP kazandın!`, 'good');
        } else if (place === 2) {
          const cons = Math.round(nr.prizeMoney * 0.45);
          this.state.money += cons;
          this.state.todayStats.incomeRaces += cons;
          grantXp(this.state, 45, this.ui.notify);
          audio.cash();
          this.ui.notify(`🥈 2. oldun! Teselli ödülü +${cons} TL kazandın.`, 'info');
        } else {
          grantXp(this.state, 20, this.ui.notify);
          this.ui.notify('3. oldun! Aracını tamir edip modifiye ederek tekrar dene!', 'warn');
        }
        this.state.energy = Math.max(0, this.state.energy - 12);
        this.ui.updateHud();
        return;
      }
    }

    for (const rv of r.rivals) {
      if (rv.finished) continue;
      const cp =
        rv.checkpointIndex < nr.checkpoints.length
          ? nr.checkpoints[rv.checkpointIndex]
          : { x: nr.finishX, y: nr.finishY };
      const rtx = cp.x * TILE + TILE / 2;
      const rty = cp.y * TILE + TILE / 2;
      const dx = rtx - rv.x;
      const dy = rty - rv.y;
      const dist = Math.hypot(dx, dy);
      if (dist < 42) {
        rv.checkpointIndex += 1;
        if (rv.checkpointIndex > nr.checkpoints.length) {
          rv.finished = true;
          rv.finishTime = r.elapsedSec;
        }
      } else {
        rv.angle = Math.atan2(dy, dx);
        rv.speed = Math.min(rv.maxSpeed, rv.speed + 220 * dt);
        rv.x += Math.cos(rv.angle) * rv.speed * dt;
        rv.y += Math.sin(rv.angle) * rv.speed * dt;
      }
    }
  }

  private updateLivingNpcs(dt: number) {
    const s = this.state;
    const scene = SCENES[s.currentScene];
    const npcs = getNpcsInScene(s, s.currentScene);

    for (const { npc, sched } of npcs) {
      const homeX = sched.x * TILE + 16;
      const homeY = sched.y * TILE + 16;
      let rt = this.npcRuntime.get(npc.id);
      if (!rt || rt.scene !== s.currentScene) {
        rt = {
          scene: s.currentScene,
          x: homeX,
          y: homeY,
          targetX: homeX,
          targetY: homeY,
          dir: 'down',
          walkPhase: 0,
          pauseTimer: 1.5 + Math.random() * 2.5,
          moving: false,
        };
        this.npcRuntime.set(npc.id, rt);
      }

      // Memo stays near his street cart, shopkeepers patrol gently near counters
      const maxPatrol = npc.id === 'memo_satici' ? 20 : scene.isExterior ? 54 : 32;

      if (rt.pauseTimer > 0) {
        rt.pauseTimer -= dt;
        rt.moving = false;
        if (rt.pauseTimer <= 0) {
          const ang = Math.random() * Math.PI * 2;
          const dist = 16 + Math.random() * maxPatrol;
          const candX = homeX + Math.cos(ang) * dist;
          const candY = homeY + Math.sin(ang) * dist;
          if (!isPointSolid(scene, candX, candY, 10)) {
            rt.targetX = candX;
            rt.targetY = candY;
          } else {
            rt.pauseTimer = 1.5;
          }
        }
      } else {
        const dx = rt.targetX - rt.x;
        const dy = rt.targetY - rt.y;
        const dist = Math.hypot(dx, dy);
        if (dist < 4) {
          rt.moving = false;
          rt.pauseTimer = 2.0 + Math.random() * 3.0;
        } else {
          const speed = 38;
          const nx = rt.x + (dx / dist) * speed * dt;
          const ny = rt.y + (dy / dist) * speed * dt;
          if (!isPointSolid(scene, nx, ny, 9)) {
            rt.x = nx;
            rt.y = ny;
            rt.moving = true;
            rt.walkPhase += dt * 7;
            rt.dir = Math.abs(dx) > Math.abs(dy) ? (dx < 0 ? 'left' : 'right') : dy < 0 ? 'up' : 'down';
          } else {
            rt.moving = false;
            rt.pauseTimer = 1.8;
          }
        }
      }
    }
  }

  private loop(ts: number) {
    const dt = Math.min(0.05, (ts - (this.lastTs || ts)) / 1000);
    this.lastTs = ts;

    this.update(dt);
    this.render();

    requestAnimationFrame((t) => this.loop(t));
  }

  private update(dt: number) {
    if (this.ui.showTitleScreen) return;
    const s = this.state;

    // Real-time game feel (shake decay, fade, floating popups, hit-stop)
    const frozenByHitstop = this.juice.tickRealTime(dt);
    if (frozenByHitstop) return;

    if (this.portalCooldown > 0) this.portalCooldown -= dt;

    if (!this.ui.isBlockingInput() && s.currentScene !== 'world_map') {
      const dtMin = dt * 1.45;
      s.timeMinutes += dtMin;
      s.hunger = Math.max(0, s.hunger - dtMin * 0.042);

      if (s.timeMinutes >= 21 * 60 && !this.raceNotifyShownTonight && !s.nightRace.completedTonight) {
        this.raceNotifyShownTonight = true;
        s.nightRace.active = true;
        this.ui.notify(
          `🏁 GECE SOKAK YARIŞI BAŞLADI! Bölge: ${SCENES[s.nightRace.scene].name} (Haritaya bak: M)`,
          'warn'
        );
      }

      checkPendingOrders(s, this.ui.notify);
      maybeSpawnCustomer(s, dtMin, this.ui.notify);

      for (let i = s.shopQueue.length - 1; i >= 0; i--) {
        s.shopQueue[i].patience -= dtMin * 0.28;
        if (s.shopQueue[i].patience <= 0) {
          const left = s.shopQueue.splice(i, 1)[0];
          s.reputation = Math.max(0, s.reputation - 1);
          if (s.currentScene === 'repair_shop') {
            this.ui.notify(`${left.customerName} beklemekten sıkılıp rakip dükkana gitti!`, 'warn');
          }
        }
      }

      if (s.timeMinutes >= PASSOUT_MINUTE) {
        this.triggerSleep(true);
        return;
      }

      if (!this.activeRace || this.activeRace.countdown <= 0) {
        this.updateMovement(dt);
      }
      if (this.activeRace) {
        this.updateRace(dt);
      }
      this.updateLivingNpcs(dt);
      this.updateLivingWorld(dt);
      checkMilestones(s, this.ui.notify, (txt) => {
        this.juice.feedback('large');
        this.juice.spawnPopup(s.playerX, s.playerY - 38, txt, '#7df9ff', 1.2);
      });
    }

    // Update smooth exponential camera follow with look-ahead
    if (s.currentScene !== 'world_map') {
      const scene = SCENES[s.currentScene];
      const vw = window.innerWidth;
      const vh = window.innerHeight;
      const zoom = vw < 700 ? 1.15 : 1.5;
      this.juice.updateCamera(
        s.playerX,
        s.playerY,
        this.playerVelX,
        this.playerVelY,
        vw / zoom,
        vh / zoom,
        scene.width * TILE,
        scene.height * TILE,
        dt
      );
    }

    const isNightNow = s.timeMinutes >= 19.5 * 60;
    audio.updateAmbient(s.currentScene, isNightNow, dt, this.activeRace !== null);
    this.updateAmbientAnimations(dt);

    this.hudTimer += dt;
    if (this.hudTimer >= 0.2) {
      this.hudTimer = 0;
      this.ui.updateHud();
    }
  }

  private updateMovement(dt: number) {
    const s = this.state;
    const scene = SCENES[s.currentScene];

    let ix = 0;
    let iy = 0;
    if (this.keys.has('w') || this.keys.has('arrowup')) iy -= 1;
    if (this.keys.has('s') || this.keys.has('arrowdown')) iy += 1;
    if (this.keys.has('a') || this.keys.has('arrowleft')) ix -= 1;
    if (this.keys.has('d') || this.keys.has('arrowright')) ix += 1;

    if (this.touch.state.active) {
      ix = this.touch.state.dx;
      iy = this.touch.state.dy;
    }

    const mag = Math.hypot(ix, iy);
    if (mag > 1) {
      ix /= mag;
      iy /= mag;
    }

    if (s.drivingVehicleUid && scene.isExterior) {
      this.isPlayerMoving = false;
      const veh = s.vehicles.find((v) => v.uid === s.drivingVehicleUid);
      if (!veh) {
        s.drivingVehicleUid = null;
        return;
      }
      const model = CAR_MODEL_MAP[veh.modelId];
      const condMult = 0.55 + (veh.condition / 100) * 0.45;
      const fuelMult = veh.fuel <= 0.1 ? 0.25 : 1.0;
      const nosActive = Boolean(veh.tunerMods?.nos && this.keys.has('shift') && veh.fuel > 0.2 && mag > 0.12);
      const effMaxSpeed = veh.maxSpeed * condMult * fuelMult * (nosActive ? 1.35 : 1.0);

      let sharpTurn = false;
      if (mag > 0.12) {
        this.isBraking = false;
        const targetAngle = Math.atan2(iy, ix);
        let diff = targetAngle - s.vehicleAngle;
        while (diff > Math.PI) diff -= Math.PI * 2;
        while (diff < -Math.PI) diff += Math.PI * 2;
        if (Math.abs(diff) > 0.7 && s.vehicleSpeed > 105) sharpTurn = true;
        s.vehicleAngle += diff * Math.min(1, veh.handling * 2.4 * dt);
        s.vehicleSpeed = Math.min(effMaxSpeed, s.vehicleSpeed + veh.accel * (nosActive ? 1.65 : 1.0) * dt);
      } else {
        this.isBraking = s.vehicleSpeed > 15;
        s.vehicleSpeed = Math.max(0, s.vehicleSpeed - 380 * dt);
      }

      if (nosActive) {
        const tailX = s.playerX - Math.cos(s.vehicleAngle) * 28;
        const tailY = s.playerY - Math.sin(s.vehicleAngle) * 28;
        this.worldParticles.push({
          x: tailX + (Math.random() - 0.5) * 5,
          y: tailY + (Math.random() - 0.5) * 5,
          vx: -Math.cos(s.vehicleAngle) * 75,
          vy: -Math.sin(s.vehicleAngle) * 75,
          size: 7,
          color: Math.random() < 0.5 ? '#36f5ff' : '#4a7dff',
          life: 0.26,
          maxLife: 0.26,
          world: true,
        });
      }

      const vx = Math.cos(s.vehicleAngle) * s.vehicleSpeed * dt;
      const vy = Math.sin(s.vehicleAngle) * s.vehicleSpeed * dt;
      this.playerVelX = Math.cos(s.vehicleAngle) * s.vehicleSpeed;
      this.playerVelY = Math.sin(s.vehicleAngle) * s.vehicleSpeed;
      const nx = s.playerX + vx;
      const ny = s.playerY + vy;

      let collided = false;
      if (!isPointSolid(scene, nx, s.playerY, 12)) s.playerX = nx;
      else collided = true;
      if (!isPointSolid(scene, s.playerX, ny, 12)) s.playerY = ny;
      else collided = true;

      const distMoved = Math.hypot(vx, vy);
      if (distMoved > 0.2 && veh.fuel > 0) {
        veh.fuel = Math.max(0, veh.fuel - (distMoved / 100) * (model?.fuelBurn ?? 0.9) * 0.28);
      }

      // Realistic exhaust puffs & sharp-turn tire dust!
      this.exhaustTimer -= dt;
      if (this.exhaustTimer <= 0) {
        this.exhaustTimer = s.vehicleSpeed > 40 ? 0.08 : 0.28;
        const tailX = s.playerX - Math.cos(s.vehicleAngle) * 26;
        const tailY = s.playerY - Math.sin(s.vehicleAngle) * 26;
        const damagedSmoke = veh.condition < 48;
        this.worldParticles.push({
          x: tailX + (Math.random() - 0.5) * 4,
          y: tailY + (Math.random() - 0.5) * 4,
          vx: -Math.cos(s.vehicleAngle) * 18 + (Math.random() - 0.5) * 10,
          vy: -Math.sin(s.vehicleAngle) * 18 - 8,
          size: damagedSmoke ? 6 : 4,
          color: damagedSmoke ? 'rgba(62, 52, 46, 0.72)' : 'rgba(215, 222, 230, 0.55)',
          life: 0.55,
          maxLife: 0.55,
          world: true,
        });
      }
      if (sharpTurn) {
        this.worldParticles.push({
          x: s.playerX - Math.cos(s.vehicleAngle) * 14,
          y: s.playerY - Math.sin(s.vehicleAngle) * 14,
          vx: (Math.random() - 0.5) * 25,
          vy: (Math.random() - 0.5) * 25,
          size: 5,
          color: 'rgba(196, 178, 145, 0.65)',
          life: 0.4,
          maxLife: 0.4,
          world: true,
        });
      }

      if (collided && s.vehicleSpeed > 95) {
        const dmg = Math.min(14, Math.round((s.vehicleSpeed - 85) * 0.055));
        veh.condition = Math.max(5, veh.condition - dmg);
        s.vehicleSpeed *= 0.25;
        audio.crash();
        this.juice.feedback('medium');
        this.juice.spawnPopup(s.playerX, s.playerY - 24, `💥 -%${dmg} Hasar`, '#ff6b6b', 1.05);
        this.spawnSparks(s.playerX, s.playerY);
        this.ui.notify(`💥 Çarpışma! ${veh.name} hasar aldı (-%${dmg} kondisyon)`, 'bad');
      }
    } else {
      const sprinting = this.keys.has('shift') && s.energy > 5;
      const shoeBonus = s.appearance?.walkSpeedBonus ?? 0;
      const walkSpeed = ((s.hunger < 15 ? 96 : 142) + shoeBonus) * (sprinting ? 1.32 : 1.0);
      if (mag > 0.08) {
        this.isPlayerMoving = true;
        this.walkAnim += dt * (sprinting ? 15 : 11);
        this.playerVelX = ix * walkSpeed;
        this.playerVelY = iy * walkSpeed;
        if (Math.abs(ix) > Math.abs(iy)) s.playerDir = ix < 0 ? 'left' : 'right';
        else s.playerDir = iy < 0 ? 'up' : 'down';

        const nx = s.playerX + ix * walkSpeed * dt;
        const ny = s.playerY + iy * walkSpeed * dt;
        if (!isPointSolid(scene, nx, s.playerY, 9)) s.playerX = nx;
        if (!isPointSolid(scene, s.playerX, ny, 9)) s.playerY = ny;

        // Soft Stardew footstep dust puffs!
        this.footstepTimer -= dt;
        if (this.footstepTimer <= 0 && scene.isExterior) {
          this.footstepTimer = sprinting ? 0.16 : 0.24;
          this.worldParticles.push({
            x: s.playerX + (Math.random() - 0.5) * 6,
            y: s.playerY + 12,
            vx: -ix * 14 + (Math.random() - 0.5) * 8,
            vy: -6 - Math.random() * 6,
            size: sprinting ? 5 : 4,
            color: 'rgba(222, 206, 175, 0.58)',
            life: 0.35,
            maxLife: 0.35,
            world: true,
          });
        }
      } else {
        this.isPlayerMoving = false;
        this.playerVelX = 0;
        this.playerVelY = 0;
        this.walkAnim = 0;
      }
    }

    if (this.portalCooldown <= 0 && !this.activeRace) {
      const ptx = s.playerX / TILE;
      const pty = s.playerY / TILE;
      for (const p of scene.portals) {
        if (!p.autoTrigger) continue;
        if (ptx >= p.x && ptx <= p.x + p.w && pty >= p.y && pty <= p.y + p.h) {
          this.enterPortal(p);
          break;
        }
      }
    }
  }

  private petAnimal(pet: RoamingPet) {
    audio.playPetSound(pet.kind);
    pet.sitting = true;
    pet.sitTimer = 4.5;
    for (let i = 0; i < 5; i++) {
      this.worldParticles.push({
        x: pet.x + (Math.random() - 0.5) * 14,
        y: pet.y - 12,
        vx: (Math.random() - 0.5) * 12,
        vy: -20 - Math.random() * 14,
        size: 5,
        color: '#ff6b8b',
        life: 0.9,
        maxLife: 0.9,
        world: true,
      });
    }
    if (pet.petCooldown <= 0) {
      pet.petCooldown = 30;
      this.state.energy = Math.min(this.state.maxEnergy, this.state.energy + 2);
      this.juice.feedback('small');
      this.juice.spawnPopup(pet.x, pet.y - 20, '♥ +2 Enerji', '#ff85a2', 1.0);
      this.ui.notify(
        pet.kind === 'cat'
          ? `🐱 ${pet.name} mırıldanarak bacağına sürtündü! (+2 Enerji)`
          : `🐶 ${pet.name} kuyruğunu sallayarak sevindi! (+2 Enerji)`,
        'good'
      );
      this.ui.updateHud();
    } else {
      this.ui.notify(
        pet.kind === 'cat' ? `🐱 ${pet.name}: Miyav~` : `🐶 ${pet.name}: Hav hav!`,
        'info'
      );
    }
  }

  private populateLivingWorld(sceneId: SceneId) {
    this.livingWorldScene = sceneId;
    this.trafficCars = [];
    this.pedestrians = [];
    this.pets = [];

    const scene = SCENES[sceneId];
    if (!scene.isExterior) return;

    // 1. Spawn Diverse Ambient Traffic Cars (Taxis, Pickups, Vans, Hatchbacks, Sedans, SUVs, Classics!)
    const presets: Array<{
      category: TrafficCar['category'];
      variant?: TrafficCar['variant'];
      color: string;
      speed: number;
    }> = [
      { category: 'sedan', variant: 'taxi', color: '#f5c22c', speed: 108 },
      { category: 'commercial', variant: 'pickup', color: '#3c6e9c', speed: 94 },
      { category: 'economy', variant: 'hatchback', color: '#d9483b', speed: 104 },
      { category: 'commercial', variant: 'van', color: '#f0f3f7', speed: 90 },
      { category: 'suv', color: '#355c3c', speed: 100 },
      { category: 'classic', variant: 'classic_coupe', color: '#2b6cb0', speed: 112 },
      { category: 'sedan', color: '#e6e8eb', speed: 102 },
      { category: 'sport', color: '#f0b829', speed: 122 },
    ];
    const paths = scene.trafficPaths ?? [];
    paths.forEach((path, pIdx) => {
      if (path.length < 2) return;
      const carsOnPath = sceneId === 'home_yard' ? 1 : 2;
      for (let i = 0; i < carsOnPath; i++) {
        const wpStart = (i * Math.floor(path.length / carsOnPath)) % path.length;
        const p0 = path[wpStart];
        const p1 = path[(wpStart + 1) % path.length];
        const pr = presets[(pIdx * 3 + i * 2 + sceneId.length) % presets.length];
        this.trafficCars.push({
          scene: sceneId,
          pathIdx: pIdx,
          wpIdx: (wpStart + 1) % path.length,
          x: p0.x * TILE,
          y: p0.y * TILE,
          angle: Math.atan2(p1.y - p0.y, p1.x - p0.x),
          speed: pr.speed * 0.8,
          maxSpeed: pr.speed,
          category: pr.category,
          variant: pr.variant,
          color: pr.color,
          braking: false,
        });
      }
    });

    // 2. Spawn Sidewalk Pedestrians strolling through town & sanayi!
    const pedLooks = [
      { shirt: '#d96b43', pants: '#364152', hair: '#3b281e', skin: '#edc09c' },
      { shirt: '#498c63', pants: '#2f3542', hair: '#5c422c', skin: '#e6b892' },
      { shirt: '#6c5ce7', pants: '#2d3436', hair: '#1e1a18', skin: '#f2c9a8' },
      { shirt: '#e0a438', pants: '#3c4a5e', hair: '#8c6239', skin: '#dfb18c' },
      { shirt: '#c44569', pants: '#303952', hair: '#2c1e18', skin: '#f0c6a4' },
    ];
    const routes = scene.sidewalkRoutes ?? [];
    routes.forEach((route, rIdx) => {
      if (route.length < 2) return;
      const look = pedLooks[rIdx % pedLooks.length];
      this.pedestrians.push({
        scene: sceneId,
        routeIdx: rIdx,
        wpIdx: 1,
        forward: true,
        x: route[0].x * TILE + 16,
        y: route[0].y * TILE + 16,
        dir: 'right',
        walkPhase: Math.random() * 8,
        pauseTimer: 0,
        ...look,
      });
    });

    // 3. Spawn Cute Roaming Village Cats & Dogs (coordinates matched to grand Stardew-scale maps!)
    const petPresets: Record<string, Array<{ name: string; kind: 'cat' | 'dog'; coat: string; tx: number; ty: number }>> = {
      home_yard: [
        { name: 'Tekir', kind: 'cat', coat: '#d9843b', tx: 8, ty: 9.2 },
        { name: 'Karabaş', kind: 'dog', coat: '#c99754', tx: 13, ty: 17.0 },
        { name: 'Pati', kind: 'cat', coat: '#e8e2d5', tx: 26, ty: 10.0 },
      ],
      town_center: [
        { name: 'Pamuk', kind: 'cat', coat: '#e8e2d5', tx: 18, ty: 16.5 },
        { name: 'Boncuk', kind: 'cat', coat: '#3c3a3e', tx: 33, ty: 9.0 },
        { name: 'Çomar', kind: 'dog', coat: '#9c6638', tx: 30, ty: 25.5 },
        { name: 'Tarçın', kind: 'dog', coat: '#c97b38', tx: 10, ty: 25.5 },
      ],
      industrial_zone: [
        { name: 'Paslı', kind: 'cat', coat: '#c76f34', tx: 5, ty: 11.4 },
        { name: 'Bozkurt', kind: 'dog', coat: '#7d6956', tx: 16, ty: 21.0 },
        { name: 'Duman', kind: 'cat', coat: '#707882', tx: 34, ty: 11.4 },
      ],
      valley_highway: [
        { name: 'Fındık', kind: 'dog', coat: '#d49a52', tx: 14, ty: 23.0 },
        { name: 'Mırnav', kind: 'cat', coat: '#b87644', tx: 31, ty: 6.2 },
        { name: 'Badem', kind: 'dog', coat: '#b57b42', tx: 31, ty: 23.0 },
      ],
    };
    const list = petPresets[sceneId] ?? [];
    list.forEach((p, idx) => {
      this.pets.push({
        id: `pet_${sceneId}_${idx}`,
        name: p.name,
        kind: p.kind,
        coat: p.coat,
        scene: sceneId,
        homeX: p.tx * TILE,
        homeY: p.ty * TILE,
        x: p.tx * TILE,
        y: p.ty * TILE,
        targetX: p.tx * TILE,
        targetY: p.ty * TILE,
        dir: idx % 2 === 0 ? 'right' : 'left',
        animPhase: Math.random() * 4,
        sitTimer: 1.5 + Math.random() * 3,
        sitting: false,
        petCooldown: 0,
      });
    });
  }

  private updateLivingWorld(dt: number) {
    const s = this.state;
    const scene = SCENES[s.currentScene];
    if (this.livingWorldScene !== s.currentScene) {
      this.populateLivingWorld(s.currentScene);
    }
    if (!scene.isExterior) return;

    // 1. Update Ambient Traffic Cars
    const paths = scene.trafficPaths ?? [];
    for (const car of this.trafficCars) {
      const path = paths[car.pathIdx];
      if (!path || path.length < 2) continue;
      const wp = path[car.wpIdx];
      const tx = wp.x * TILE;
      const ty = wp.y * TILE;
      const dx = tx - car.x;
      const dy = ty - car.y;
      const dist = Math.hypot(dx, dy);

      if (dist < 18) {
        car.wpIdx = (car.wpIdx + 1) % path.length;
      }

      const desiredAngle = Math.atan2(dy, dx);
      let diff = desiredAngle - car.angle;
      while (diff > Math.PI) diff -= Math.PI * 2;
      while (diff < -Math.PI) diff += Math.PI * 2;
      car.angle += diff * Math.min(1, 7.5 * dt);

      // Zero-deadlock forward-lane cone check! Only brakes for obstacles IN OUR OWN LANE directly ahead!
      const fx = Math.cos(car.angle);
      const fy = Math.sin(car.angle);
      const pdx = s.playerX - car.x;
      const pdy = s.playerY - car.y;
      const pFwd = pdx * fx + pdy * fy;
      const pLat = Math.abs(-pdx * fy + pdy * fx);
      let blocked = pFwd > 14 && pFwd < 78 && pLat < 26;

      if (!blocked) {
        for (const other of this.trafficCars) {
          if (other === car) continue;
          // Ignore cars moving in the opposite lane so traffic NEVER deadlocks head-to-head!
          const sameDir = Math.cos(other.angle - car.angle) > 0.35;
          if (!sameDir) continue;
          const odx = other.x - car.x;
          const ody = other.y - car.y;
          const oFwd = odx * fx + ody * fy;
          const oLat = Math.abs(-odx * fy + ody * fx);
          if (oFwd > 10 && oFwd < 84 && oLat < 24) {
            blocked = true;
            break;
          }
        }
      }

      car.braking = blocked;
      if (blocked) {
        car.speed = Math.max(0, car.speed - 280 * dt);
      } else {
        car.speed = Math.min(car.maxSpeed, car.speed + 120 * dt);
      }

      car.x += Math.cos(car.angle) * car.speed * dt;
      car.y += Math.sin(car.angle) * car.speed * dt;

      // Traffic pass-by sound when driving past the player!
      const dToPlayer = Math.hypot(car.x - s.playerX, car.y - s.playerY);
      if (dToPlayer < 165 && car.speed > 55) {
        audio.playTrafficPass(1 - dToPlayer / 165);
      }
    }

    // 2. Update Sidewalk Pedestrians
    const routes = scene.sidewalkRoutes ?? [];
    for (const ped of this.pedestrians) {
      const route = routes[ped.routeIdx];
      if (!route || route.length < 2) continue;
      if (ped.pauseTimer > 0) {
        ped.pauseTimer -= dt;
        continue;
      }
      const wp = route[ped.wpIdx];
      const tx = wp.x * TILE + 16;
      const ty = wp.y * TILE + 16;
      const dx = tx - ped.x;
      const dy = ty - ped.y;
      const dist = Math.hypot(dx, dy);
      if (dist < 6) {
        ped.pauseTimer = 0.8 + Math.random() * 2.0;
        if (ped.forward) {
          if (ped.wpIdx + 1 < route.length) ped.wpIdx += 1;
          else {
            ped.forward = false;
            ped.wpIdx -= 1;
          }
        } else {
          if (ped.wpIdx - 1 >= 0) ped.wpIdx -= 1;
          else {
            ped.forward = true;
            ped.wpIdx += 1;
          }
        }
      } else {
        const spd = 44;
        ped.x += (dx / dist) * spd * dt;
        ped.y += (dy / dist) * spd * dt;
        ped.walkPhase += dt * 9.5;
        ped.dir = Math.abs(dx) > Math.abs(dy) ? (dx < 0 ? 'left' : 'right') : dy < 0 ? 'up' : 'down';
      }
    }

    // 3. Update Roaming Village Cats & Dogs!
    for (const pet of this.pets) {
      if (pet.petCooldown > 0) pet.petCooldown -= dt;
      pet.animPhase += dt * (pet.sitting ? 2.5 : 7.5);
      if (pet.sitTimer > 0) {
        pet.sitTimer -= dt;
        pet.sitting = true;
        if (pet.sitTimer <= 0) {
          pet.sitting = false;
          const ang = Math.random() * Math.PI * 2;
          const dist = 28 + Math.random() * 68;
          const cx = pet.homeX + Math.cos(ang) * dist;
          const cy = pet.homeY + Math.sin(ang) * dist;
          const tx = Math.floor(cx / TILE);
          const ty = Math.floor(cy / TILE);
          const onRoad =
            ty >= 0 && ty < scene.height && tx >= 0 && tx < scene.width && scene.tiles[ty][tx] === 'road';
          if (!onRoad && !isPointSolid(scene, cx, cy, 8)) {
            pet.targetX = cx;
            pet.targetY = cy;
          } else {
            pet.sitTimer = 2.0;
          }
        }
      } else {
        const dx = pet.targetX - pet.x;
        const dy = pet.targetY - pet.y;
        const dist = Math.hypot(dx, dy);
        if (dist < 4) {
          pet.sitting = true;
          pet.sitTimer = 2.5 + Math.random() * 3.8;
        } else {
          const spd = pet.kind === 'dog' ? 46 : 36;
          const nx = pet.x + (dx / dist) * spd * dt;
          const ny = pet.y + (dy / dist) * spd * dt;
          if (!isPointSolid(scene, nx, ny, 7)) {
            pet.x = nx;
            pet.y = ny;
            pet.dir = dx < 0 ? 'left' : 'right';
          } else {
            pet.sitTimer = 2.0;
          }
        }
      }
    }
  }

  private spawnSparks(x: number, y: number) {
    for (let i = 0; i < 14; i++) {
      const a = Math.random() * Math.PI * 2;
      const sp = 50 + Math.random() * 115;
      this.worldParticles.push({
        x,
        y,
        vx: Math.cos(a) * sp,
        vy: Math.sin(a) * sp,
        size: 3,
        color: Math.random() < 0.5 ? '#ffd43b' : '#ff6b35',
        life: 0.45,
        maxLife: 0.45,
        world: true,
      });
    }
  }

  private updateAmbientAnimations(dt: number) {
    const s = this.state;
    const scene = SCENES[s.currentScene];
    const w = window.innerWidth;
    const h = window.innerHeight;

    // Seasonal screen weather
    for (const p of this.weatherParticles) {
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      if (p.x < 0) p.x = w;
      if (p.y > h) {
        p.y = -8;
        p.x = Math.random() * w;
      }
      p.color =
        s.season === 'winter'
          ? '#ffffff'
          : s.season === 'autumn'
          ? '#d96b27'
          : s.season === 'spring'
          ? '#ffc2d9'
          : 'transparent';
    }

    // Chimney smoke & Town Fountain spray droplets
    if (scene.isExterior) {
      this.chimneyTimer -= dt;
      if (this.chimneyTimer <= 0) {
        this.chimneyTimer = 0.45;
        for (const b of scene.buildings) {
          if (!b.hasChimney) continue;
          this.worldParticles.push({
            x: (b.x + b.w - 1.2) * TILE,
            y: b.y * TILE - 10,
            vx: 8 + Math.random() * 8,
            vy: -16 - Math.random() * 8,
            size: 6,
            color: 'rgba(235, 235, 240, 0.52)',
            life: 1.8,
            maxLife: 1.8,
            world: true,
          });
        }
        if (scene.id === 'town_center') {
          for (let i = 0; i < 3; i++) {
            this.worldParticles.push({
              x: 32.0 * TILE + (Math.random() - 0.5) * 6,
              y: 16.5 * TILE,
              vx: (Math.random() - 0.5) * 28,
              vy: -22 - Math.random() * 14,
              size: 3,
              color: '#d4f6ff',
              life: 0.48,
              maxLife: 0.48,
              world: true,
            });
          }
        }
      }

      // Fluttering butterflies (day) & glowing fireflies (night)
      for (const c of this.critters) {
        c.phase += dt * 4.5;
        c.vx += (Math.random() - 0.5) * 40 * dt;
        c.vy += (Math.random() - 0.5) * 40 * dt;
        const spd = Math.hypot(c.vx, c.vy);
        if (spd > 28) {
          c.vx = (c.vx / spd) * 28;
          c.vy = (c.vy / spd) * 28;
        }
        c.x += c.vx * dt;
        c.y += (c.vy + Math.sin(c.phase) * 12) * dt;
        if (c.x < 40) c.x = scene.width * TILE - 50;
        if (c.x > scene.width * TILE - 40) c.x = 50;
        if (c.y < 40) c.y = scene.height * TILE - 50;
        if (c.y > scene.height * TILE - 40) c.y = 50;
      }
    }

    // Update world particles
    for (let i = this.worldParticles.length - 1; i >= 0; i--) {
      const p = this.worldParticles[i];
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.life -= dt;
      if (p.life <= 0) this.worldParticles.splice(i, 1);
    }
  }

  private render() {
    const ctx = this.ctx;
    const vw = window.innerWidth;
    const vh = window.innerHeight;
    ctx.imageSmoothingEnabled = false;

    if (this.state.currentScene === 'world_map') {
      this.renderWorldMap(ctx, vw, vh);
      return;
    }

    const s = this.state;
    const scene = SCENES[s.currentScene];
    const now = performance.now();
    const isNight = s.timeMinutes >= 19.5 * 60;
    const zoom = vw < 700 ? 1.15 : 1.5;

    ctx.fillStyle = '#181412';
    ctx.fillRect(0, 0, vw, vh);

    const shake = this.juice.getShakeOffset();
    const camX = this.juice.camX + shake.ox;
    const camY = this.juice.camY + shake.oy;

    ctx.save();
    ctx.scale(zoom, zoom);
    ctx.translate(-Math.round(camX), -Math.round(camY));

    // 1. Base Tiles + Neighbor-Aware Auto-Tiled Asphalt Roads!
    const waterFrame = Math.floor(now / 420) % 3;
    for (let y = 0; y < scene.height; y++) {
      for (let x = 0; x < scene.width; x++) {
        const t = scene.tiles[y][x];
        const variant = t === 'water' ? waterFrame : (x * 7 + y * 13) % 8;
        const spr = getTileSprite(t, s.season, variant);
        ctx.drawImage(spr, x * TILE, y * TILE, TILE, TILE);
        if (t === 'road' || t === 'road_h' || t === 'road_v') {
          drawAutoRoadDetails(ctx, scene.tiles, x, y);
        }
      }
    }

    // 2. Interior props & floor decals
    this.renderInteriorProps(ctx, scene.id);

    // 3. Exterior ground markings (Used Car Lot border, Sanayi oil spots, Town Fountain base)
    this.renderExteriorGround(ctx, scene.id, now);

    // 4. Night street race start/finish/checkpoint floor markings
    if (scene.isExterior && s.nightRace.scene === s.currentScene && s.timeMinutes >= 21 * 60) {
      this.renderStreetRaceOverlay(ctx);
    }

    // 5. Y-SORTED RENDER QUEUE (Buildings, Props, Trees, Lamps, Parked Cars, NPCs, Apprentices, Player!)
    // True Stardew Valley depth sorting so characters walk naturally in front of & behind objects!
    const drawList: Array<{ sortY: number; draw: () => void }> = [];

    // Buildings
    const hasNeon = s.ownedFurniture.includes('neon_sign');
    for (const b of scene.buildings) {
      let dynLabel = b.label;
      let dynNeon = Boolean(b.isPlayerShop && hasNeon);
      if (b.businessSlotId) {
        const slot = (s.businesses || []).find((x) => x.id === b.businessSlotId);
        if (slot) {
          if (slot.status === 'vacant') dynLabel = `KİRALIK (${slot.dailyRent}₺)`;
          else if (slot.status === 'ai_open') dynLabel = slot.aiName?.split(' (')[0].toUpperCase() || b.label;
          else if (slot.businessType) {
            dynLabel = `★ ${BUSINESS_TYPE_INFO[slot.businessType].name.split(' ')[0].toUpperCase()}`;
            dynNeon = true;
          }
        }
      }
      if (b.label.includes('NEON')) dynNeon = true;

      drawList.push({
        sortY: (b.y + b.h) * TILE - 4,
        draw: () =>
          drawPixelBuilding(ctx, b.x * TILE, b.y * TILE, b.w, b.h, {
            roofColor: b.roofColor,
            wallColor: b.wallColor,
            label: dynLabel,
            doorTileX: b.doorTileX,
            hasGarageDoor: b.hasGarageDoor,
            isNight,
            neonSign: dynNeon,
          }),
      });
    }

    // Town fountain (centered in the massive 64x44 town square!)
    if (scene.id === 'town_center' && SPRITES.p_fountain) {
      drawList.push({
        sortY: 17.8 * TILE,
        draw: () => ctx.drawImage(SPRITES.p_fountain!, 30.9 * TILE, 15.8 * TILE, 72, 60),
      });
    }

    // Delivered Cargo Boxes sitting outside home door!
    const deliveredBoxes = (s.cargoBoxes || []).filter((b) => b.delivered && !b.opened);
    if (scene.id === 'home_yard' && deliveredBoxes.length > 0 && SPRITES.prop_cargo_box) {
      drawList.push({
        sortY: 8.6 * TILE,
        draw: () => {
          ctx.drawImage(SPRITES.prop_cargo_box!, 7.3 * TILE, 7.7 * TILE, 34, 34);
          ctx.fillStyle = '#ffe566';
          ctx.font = 'bold 9px monospace';
          ctx.textAlign = 'center';
          ctx.fillText(`📦 KARGO (${deliveredBoxes.length})`, 7.8 * TILE, 7.6 * TILE);
        },
      });
    }

    // Junkyard 3 Daily Salvageable Part Nodes!
    if (scene.id === 'hurdalik') {
      for (const node of s.scrapNodes || []) {
        if (node.salvaged) continue;
        const nx = node.x * TILE;
        const ny = node.y * TILE;
        drawList.push({
          sortY: ny + 26,
          draw: () => {
            if (SPRITES.prop_scrap_pile) ctx.drawImage(SPRITES.prop_scrap_pile, nx - 12, ny - 6, 56, 40);
            const pulse = 0.55 + Math.sin(now / 220 + node.x) * 0.4;
            ctx.fillStyle = `rgba(255, 224, 92, ${pulse.toFixed(2)})`;
            ctx.beginPath();
            ctx.arc(nx + 16, ny + 8, 11, 0, Math.PI * 2);
            ctx.fill();
            ctx.fillStyle = '#261812';
            ctx.font = 'bold 11px monospace';
            ctx.textAlign = 'center';
            ctx.fillText('♻', nx + 16, ny + 12);
          },
        });
      }
    }

    // Night Street Race Meetups: Parked Modified 90s/2000s Tuner Cars + Street Racer NPCs!
    if (scene.isExterior && isNight && s.nightRace.scene === s.currentScene && !this.activeRace) {
      const sx = s.nightRace.startX * TILE;
      const sy = s.nightRace.startY * TILE;
      const meetCars = [
        { modelId: 'tuner_skyline', color: '#2b6ef0', neon: '#36f5ff', dx: -70, dy: -66, ang: 0.25 },
        { modelId: 'tuner_supra', color: '#f06c24', neon: '#ff42e2', dx: 76, dy: -66, ang: -0.25 },
        { modelId: 'tuner_rx7', color: '#d9342b', neon: '#3eff6b', dx: -68, dy: 72, ang: -0.2 },
        { modelId: 'tuner_s15', color: '#f5d138', neon: '#ff3838', dx: 74, dy: 72, ang: 0.2 },
      ];
      meetCars.forEach((mc, i) => {
        const cx = sx + mc.dx;
        const cy = sy + mc.dy;
        drawList.push({
          sortY: cy + 20,
          draw: () => {
            ctx.save();
            ctx.translate(cx, cy);
            ctx.rotate(mc.ang);
            this.drawTunerOverlaysUnder(ctx, 64, 36, { underglow: mc.neon, xenon: true }, true);
            const spr = getVehicleSprite('tuner', mc.color, { modelId: mc.modelId });
            ctx.drawImage(spr, -32, -18, 64, 36);
            this.drawTunerOverlaysOver(ctx, 64, 36, { wing: 'gt_wing', carbonHood: i % 2 === 0 });
            ctx.restore();
          },
        });
        // Street racer standing beside their modified tuner car!
        const rx = cx + (i % 2 === 0 ? -36 : 36);
        const ry = cy + 6;
        drawList.push({
          sortY: ry + 12,
          draw: () => {
            const rSpr = getCharacterSprite(
              i % 2 === 0 ? '#232836' : '#a82924',
              '#161820',
              i === 1 ? '#d9b44a' : '#1c1816',
              '#e6b994',
              i % 2 === 0 ? 'right' : 'left',
              Math.floor(now / 420 + i) % 8,
              false,
              false
            );
            ctx.drawImage(rSpr, rx - 15, ry - 26, 30, 40);
          },
        });
      });
    }

    // Landscaping & Sanayi Props (with gentle breeze sway for bushes & reeds!)
    for (const p of scene.props) {
      const img = SPRITES[p.sprite];
      if (!img) continue;
      const px0 = p.x * TILE;
      const py0 = p.y * TILE;
      drawList.push({
        sortY: py0 + p.h * 0.72,
        draw: () => {
          if (p.sway) {
            const swayPx = Math.sin(now / 650 + p.x * 1.3 + p.y) * 1.6;
            ctx.save();
            ctx.translate(px0 + p.w / 2, py0 + p.h);
            ctx.transform(1, 0, swayPx * 0.025, 1, 0, 0);
            ctx.drawImage(img, -p.w / 2, -p.h, p.w, p.h);
            ctx.restore();
          } else {
            ctx.drawImage(img, px0, py0, p.w, p.h);
          }
        },
      });
    }

    // Trees with gentle living wind sway!
    const treeSpr = getTreeSprite(s.season);
    for (const t of scene.trees) {
      const tx = t.x * TILE - 18;
      const ty = t.y * TILE - 46;
      drawList.push({
        sortY: (t.y + 1) * TILE,
        draw: () => {
          const sway = Math.sin(now / 820 + t.x * 0.9 + t.y * 0.7) * 0.028;
          ctx.save();
          ctx.translate(tx + 34, ty + 84);
          ctx.transform(1, 0, sway, 1, 0, 0);
          ctx.drawImage(treeSpr, -34, -84, 68, 88);
          ctx.restore();
        },
      });
    }

    // Ornate Street Lamps
    for (const l of scene.lamps) {
      const lx = l.x * TILE + 4;
      const ly = l.y * TILE - 22;
      drawList.push({
        sortY: (l.y + 0.85) * TILE,
        draw: () => {
          if (SPRITES.prop_lamp) {
            ctx.drawImage(SPRITES.prop_lamp, lx, ly, 24, 52);
          } else {
            ctx.fillStyle = '#2d323b';
            ctx.fillRect(lx + 10, ly, 4, 30);
          }
          if (isNight) {
            const flicker = 0.34 + Math.sin(now / 180 + l.x) * 0.04;
            const g = ctx.createRadialGradient(lx + 12, ly + 10, 4, lx + 12, ly + 10, 72);
            g.addColorStop(0, `rgba(255, 224, 130, ${flicker.toFixed(3)})`);
            g.addColorStop(1, 'rgba(255, 224, 130, 0)');
            ctx.fillStyle = g;
            ctx.fillRect(lx - 60, ly - 62, 144, 144);
          }
        },
      });
    }

    // Used Car Lot cars (grand Sanayi exhibition lot at x 31..49, y 19..25!)
    if (scene.id === 'industrial_zone') {
      s.usedMarket.slice(0, 5).forEach((u, i) => {
        const cx = (32.2 + i * 3.1) * TILE;
        const cy = 20.6 * TILE;
        const spr = getVehicleSprite(u.category, u.color, {
          damaged: u.condition < 55,
          modelId: u.modelId,
        });
        const isBig = u.category === 'suv' || u.category === 'commercial';
        const cw = isBig ? 70 : 64;
        const ch = isBig ? 40 : 36;
        drawList.push({
          sortY: cy + 32,
          draw: () => {
            ctx.drawImage(spr, cx, cy, cw, ch);
            ctx.fillStyle = '#fff5a8';
            ctx.fillRect(cx + 34, cy + 9, 12, 7);
            ctx.fillStyle = '#a82424';
            ctx.fillRect(cx + 36, cy + 11, 8, 3);
          },
        });
      });
    }

    // Parked player vehicles (golden balanced proportions!)
    if (scene.isExterior) {
      const parked = s.vehicles.filter(
        (v) =>
          v.parkedScene === s.currentScene &&
          v.uid !== s.drivingVehicleUid &&
          !v.forSale &&
          (!v.isHeritage || (v.heritageStage ?? 0) >= 5)
      );
      parked.forEach((v, idx) => {
        const px = ((scene.parkSpot?.x ?? 10) + idx * 2.5) * TILE;
        const py = (scene.parkSpot?.y ?? 10) * TILE;
        const spr = getVehicleSprite(v.category, v.color, {
          isHeritage: v.isHeritage,
          heritageStage: v.heritageStage,
          damaged: v.condition < 50,
          headlights: false,
          modelId: v.modelId,
        });
        const isBig = v.category === 'suv' || v.category === 'commercial';
        const drawW = v.category === 'scooter' ? 42 : isBig ? 70 : 64;
        const drawH = v.category === 'scooter' ? 24 : isBig ? 40 : 36;
        drawList.push({
          sortY: py + drawH * 0.4,
          draw: () => ctx.drawImage(spr, px - drawW / 2, py - drawH / 2, drawW, drawH),
        });
      });
    }

    // Living Patrolling NPCs (crisp Stardew 30x40 scale so cars & buildings feel grand!)
    const npcs = getNpcsInScene(s, s.currentScene);
    for (const { npc, sched } of npcs) {
      const rt = this.npcRuntime.get(npc.id);
      const nx = rt && rt.scene === s.currentScene ? rt.x : sched.x * TILE + 16;
      const ny = rt && rt.scene === s.currentScene ? rt.y : sched.y * TILE + 16;
      const dir: Direction = rt ? rt.dir : 'down';
      const moving = rt ? rt.moving : false;
      const frame = moving ? Math.floor(rt!.walkPhase) : Math.floor(now / 540 + nx) % 8;

      drawList.push({
        sortY: ny + 12,
        draw: () => {
          const spr = getCharacterSprite(
            npc.shirtColor,
            npc.pantsColor,
            npc.hairColor,
            npc.skinColor,
            dir,
            frame,
            false,
            moving
          );
          ctx.drawImage(spr, nx - 15, ny - 26, 30, 40);
          ctx.fillStyle = 'rgba(30,20,14,0.78)';
          ctx.fillRect(nx - 28, ny - 38, 56, 11);
          ctx.fillStyle = '#ffefc7';
          ctx.font = 'bold 8px monospace';
          ctx.textAlign = 'center';
          ctx.fillText(npc.name, nx, ny - 30);

          if (getPendingScenarioForNpc(s, npc.id)) {
            const bounce = Math.sin(now / 220) * 3;
            ctx.fillStyle = '#ffd43b';
            ctx.font = 'bold 15px monospace';
            ctx.fillText('!', nx, ny - 42 + bounce);
          }
        },
      });

      if (npc.id === 'memo_satici' && scene.isExterior && SPRITES.p_food_cart) {
        const cx = sched.x * TILE + 28;
        const cy = sched.y * TILE - 6;
        drawList.push({
          sortY: cy + 38,
          draw: () => ctx.drawImage(SPRITES.p_food_cart!, cx, cy, 48, 44),
        });
      }
    }

    // Ambient Traffic Cars cruising the 4-tile wide avenues (golden balanced 64x36 / 70x40 scale!)
    for (const car of this.trafficCars) {
      if (car.scene !== s.currentScene) continue;
      const spr = getVehicleSprite(car.category, car.color, {
        headlights: isNight,
        variant: car.variant,
      });
      const isBig = car.category === 'suv' || car.category === 'commercial';
      const cw = isBig ? 70 : 64;
      const ch = isBig ? 40 : 36;
      drawList.push({
        sortY: car.y + 16,
        draw: () => {
          ctx.save();
          ctx.translate(car.x, car.y);
          ctx.rotate(car.angle);
          if (isNight) {
            const grad = ctx.createRadialGradient(28, 0, 5, 84, 0, 76);
            grad.addColorStop(0, 'rgba(255, 245, 185, 0.45)');
            grad.addColorStop(1, 'rgba(255, 245, 185, 0)');
            ctx.fillStyle = grad;
            ctx.beginPath();
            ctx.moveTo(22, -10);
            ctx.lineTo(118, -44);
            ctx.lineTo(118, 44);
            ctx.lineTo(22, 10);
            ctx.closePath();
            ctx.fill();
          }
          ctx.drawImage(spr, -cw / 2, -ch / 2, cw, ch);
          if (car.braking) {
            ctx.fillStyle = 'rgba(255, 45, 45, 0.88)';
            ctx.fillRect(-cw / 2 - 2, -ch / 2 + 5, 4, 7);
            ctx.fillRect(-cw / 2 - 2, ch / 2 - 12, 4, 7);
          }
          ctx.restore();
        },
      });
    }

    // Strolling Sidewalk Pedestrians (30x40 scale)
    for (const ped of this.pedestrians) {
      if (ped.scene !== s.currentScene) continue;
      const moving = ped.pauseTimer <= 0;
      const frame = moving ? Math.floor(ped.walkPhase) : Math.floor(now / 620 + ped.x) % 8;
      drawList.push({
        sortY: ped.y + 12,
        draw: () => {
          const spr = getCharacterSprite(
            ped.shirt,
            ped.pants,
            ped.hair,
            ped.skin,
            ped.dir,
            frame,
            false,
            moving
          );
          ctx.drawImage(spr, ped.x - 15, ped.y - 26, 30, 40);
        },
      });
    }

    // Adorable Roaming Cats & Dogs (26x23 scale)
    for (const pet of this.pets) {
      if (pet.scene !== s.currentScene) continue;
      const spr = getPetSprite(pet.kind, pet.coat, pet.dir, Math.floor(pet.animPhase), pet.sitting);
      drawList.push({
        sortY: pet.y + 6,
        draw: () => {
          ctx.drawImage(spr, pet.x - 13, pet.y - 14, 26, 23);
        },
      });
    }

    // Hired Apprentices inside Repair Shop (30x40 scale)
    if (s.currentScene === 'repair_shop') {
      s.apprentices.forEach((app, idx) => {
        const ax = (5 + idx * 7) * TILE + 16;
        const ay = 6 * TILE + 16;
        const frame = Math.floor(now / 320 + idx) % 8;
        drawList.push({
          sortY: ay + 12,
          draw: () => {
            const spr = getCharacterSprite(
              app.shirtColor,
              '#29323d',
              app.hairColor,
              '#e8bd98',
              'down',
              frame,
              false,
              true
            );
            ctx.drawImage(spr, ax - 15, ay - 26, 30, 40);
            ctx.fillStyle = 'rgba(25,45,70,0.85)';
            ctx.fillRect(ax - 32, ay - 38, 64, 11);
            ctx.fillStyle = '#9ee6ff';
            ctx.font = 'bold 8px monospace';
            ctx.textAlign = 'center';
            ctx.fillText(`Çırak Sv.${app.level}`, ax, ay - 30);
          },
        });
      });
    }

    // Player or Driven Vehicle (golden balanced 64x36 / 70x40 car scale & 30x40 character scale!)
    if (s.drivingVehicleUid && scene.isExterior) {
      const veh = s.vehicles.find((v) => v.uid === s.drivingVehicleUid)!;
      const spr = getVehicleSprite(veh.category, veh.color, {
        isHeritage: veh.isHeritage,
        heritageStage: veh.heritageStage,
        damaged: veh.condition < 50,
        headlights: isNight,
        modelId: veh.modelId,
      });
      const isBig = veh.category === 'suv' || veh.category === 'commercial';
      const drawW = veh.category === 'scooter' ? 42 : isBig ? 70 : 64;
      const drawH = veh.category === 'scooter' ? 24 : isBig ? 40 : 36;
      const vib = Math.sin(now / 45) * (s.vehicleSpeed > 10 ? 0.9 : 0.45);

      drawList.push({
        sortY: s.playerY + 16,
        draw: () => {
          ctx.save();
          ctx.translate(s.playerX, s.playerY + vib);
          ctx.rotate(s.vehicleAngle);
          this.drawTunerOverlaysUnder(ctx, drawW, drawH, veh.tunerMods, isNight);
          if (isNight) {
            const xenon = Boolean(veh.tunerMods?.xenon);
            const grad = ctx.createRadialGradient(28, 0, 5, 92, 0, 88);
            grad.addColorStop(0, xenon ? 'rgba(180, 238, 255, 0.62)' : 'rgba(255, 245, 185, 0.5)');
            grad.addColorStop(1, xenon ? 'rgba(180, 238, 255, 0)' : 'rgba(255, 245, 185, 0)');
            ctx.fillStyle = grad;
            ctx.beginPath();
            ctx.moveTo(22, -10);
            ctx.lineTo(136, -48);
            ctx.lineTo(136, 48);
            ctx.lineTo(22, 10);
            ctx.closePath();
            ctx.fill();
          }
          ctx.drawImage(spr, -drawW / 2, -drawH / 2, drawW, drawH);
          this.drawTunerOverlaysOver(ctx, drawW, drawH, veh.tunerMods);
          if (this.isBraking && veh.category !== 'scooter') {
            ctx.fillStyle = 'rgba(255, 45, 45, 0.88)';
            ctx.fillRect(-drawW / 2 - 2, -drawH / 2 + 5, 4, 7);
            ctx.fillRect(-drawW / 2 - 2, drawH / 2 - 12, 4, 7);
          }
          ctx.restore();
        },
      });
    } else {
      const frame = this.isPlayerMoving ? Math.floor(this.walkAnim) : Math.floor(now / 520) % 8;
      const app = s.appearance;
      drawList.push({
        sortY: s.playerY + 12,
        draw: () => {
          const pSpr = getCharacterSprite(
            app?.shirtColor ?? '#2c6da8',
            app?.pantsColor ?? '#1f2d3d',
            app?.hairColor ?? '#2e2017',
            '#edc19c',
            s.playerDir,
            frame,
            true,
            this.isPlayerMoving,
            app
          );
          ctx.drawImage(pSpr, s.playerX - 15, s.playerY - 26, 30, 40);
        },
      });
    }

    // Execute Y-sorted draw queue!
    drawList.sort((a, b) => a.sortY - b.sortY);
    for (const item of drawList) item.draw();

    // 6. Overhead festive pennant flags across the grand Sanayi Used Car Lot!
    if (scene.id === 'industrial_zone') {
      const x1 = 31.2 * TILE;
      const x2 = 48.8 * TILE;
      const yBase = 18.9 * TILE;
      ctx.strokeStyle = '#3b2314';
      ctx.lineWidth = 1.5;
      ctx.beginPath();
      ctx.moveTo(x1, yBase);
      ctx.quadraticCurveTo((x1 + x2) / 2, yBase + 10, x2, yBase);
      ctx.stroke();
      const flagCols = ['#e63946', '#f4d35e', '#38a3a5', '#ff9f1c'];
      for (let i = 1; i <= 11; i++) {
        const t = i / 12;
        const fx = x1 + (x2 - x1) * t;
        const sag = 4 * t * (1 - t) * 10;
        const flutter = Math.sin(now / 260 + i) * 1.5;
        ctx.fillStyle = flagCols[i % flagCols.length];
        ctx.beginPath();
        ctx.moveTo(fx - 4, yBase + sag);
        ctx.lineTo(fx + 4, yBase + sag);
        ctx.lineTo(fx + flutter, yBase + sag + 8);
        ctx.closePath();
        ctx.fill();
      }
    }

    // 7. World Particles (chimney smoke, exhaust puffs, footstep dust, sparks, fountain spray)
    for (const p of this.worldParticles) {
      const alpha = p.maxLife ? Math.max(0, p.life / p.maxLife) : 1;
      ctx.save();
      ctx.globalAlpha = alpha;
      ctx.fillStyle = p.color;
      ctx.fillRect(p.x - p.size / 2, p.y - p.size / 2, p.size, p.size);
      ctx.restore();
    }

    // 8. Living Critters (Spring/Summer day butterflies OR warm night fireflies!)
    if (scene.isExterior && (s.season === 'spring' || s.season === 'summer')) {
      for (const c of this.critters) {
        if (isNight) {
          const glow = 0.45 + Math.sin(c.phase * 1.6) * 0.45;
          ctx.fillStyle = `rgba(255, 240, 120, ${glow.toFixed(2)})`;
          ctx.fillRect(c.x - 2, c.y - 2, 4, 4);
          ctx.fillStyle = `rgba(255, 240, 120, ${(glow * 0.3).toFixed(2)})`;
          ctx.fillRect(c.x - 5, c.y - 5, 10, 10);
        } else {
          const wing = Math.sin(c.phase * 3.5) > 0 ? 3 : 1;
          ctx.fillStyle = c.color;
          ctx.fillRect(c.x - wing, c.y, wing, 3);
          ctx.fillRect(c.x + 1, c.y, wing, 3);
        }
      }
    }

    // 9. Road exit directional signs + Interior interactive floating beacons + Floating Juice Popups!
    for (const p of scene.portals) {
      if (!p.autoTrigger) continue;
      ctx.fillStyle = 'rgba(30,20,14,0.78)';
      const rx = (p.x + p.w / 2) * TILE;
      const ry = (p.y + p.h / 2) * TILE;
      ctx.fillRect(rx - 56, ry - 9, 112, 16);
      ctx.fillStyle = '#ffe599';
      ctx.font = 'bold 9px monospace';
      ctx.textAlign = 'center';
      ctx.fillText(p.label, rx, ry + 2);
    }

    if (!scene.isExterior) {
      const bob = Math.sin(now / 260) * 3;
      for (const iz of scene.interactables) {
        const ix = (iz.x + iz.w / 2) * TILE;
        const iy = iz.y * TILE - 6 + bob;
        ctx.fillStyle = '#3b2314';
        ctx.beginPath();
        ctx.moveTo(ix - 7, iy - 7);
        ctx.lineTo(ix + 7, iy - 7);
        ctx.lineTo(ix, iy + 2);
        ctx.closePath();
        ctx.fill();
        ctx.fillStyle = '#ffd43b';
        ctx.beginPath();
        ctx.moveTo(ix - 5, iy - 6);
        ctx.lineTo(ix + 5, iy - 6);
        ctx.lineTo(ix, iy);
        ctx.closePath();
        ctx.fill();
      }
    }

    // Active Night Street Race directional arrow around player car!
    if (this.activeRace && this.activeRace.countdown <= 0) {
      const nr = s.nightRace;
      const target =
        this.activeRace.checkpointIndex < nr.checkpoints.length
          ? nr.checkpoints[this.activeRace.checkpointIndex]
          : { x: nr.finishX, y: nr.finishY };
      const ang = Math.atan2(target.y * TILE + 16 - s.playerY, target.x * TILE + 16 - s.playerX);
      const ax = s.playerX + Math.cos(ang) * 44;
      const ay = s.playerY + Math.sin(ang) * 44;
      ctx.save();
      ctx.translate(ax, ay);
      ctx.rotate(ang);
      ctx.fillStyle = '#ffd43b';
      ctx.strokeStyle = '#2b1912';
      ctx.lineWidth = 2;
      ctx.beginPath();
      ctx.moveTo(10, 0);
      ctx.lineTo(-6, -6);
      ctx.lineTo(-3, 0);
      ctx.lineTo(-6, 6);
      ctx.closePath();
      ctx.fill();
      ctx.stroke();
      ctx.restore();
    }

    this.juice.renderPopups(ctx);

    ctx.restore();

    // 10. Screen Weather Particles
    if (scene.isExterior && s.season !== 'summer') {
      for (const p of this.weatherParticles) {
        ctx.fillStyle = p.color;
        ctx.fillRect(p.x, p.y, p.size, p.size);
      }
    }

    // 11. Smooth Day / Night Ambient Lighting
    if (scene.isExterior) {
      const m = s.timeMinutes;
      let tint = '';
      if (m < 510) {
        const a = Math.max(0, (510 - m) / 90) * 0.16;
        tint = `rgba(255, 168, 92, ${a.toFixed(3)})`;
      } else if (m >= 1050 && m < 1200) {
        const a = ((m - 1050) / 150) * 0.28;
        tint = `rgba(235, 118, 48, ${a.toFixed(3)})`;
      } else if (m >= 1200) {
        const a = Math.min(0.54, 0.24 + ((m - 1200) / 180) * 0.30);
        tint = `rgba(14, 22, 54, ${a.toFixed(3)})`;
      }
      if (tint) {
        ctx.fillStyle = tint;
        ctx.fillRect(0, 0, vw, vh);
      }
    }

    // 12. Compact Corner Minimap (exterior scenes on desktop/tablet)
    if (scene.isExterior && vw >= 760 && !this.ui.showTitleScreen) {
      this.renderCornerMinimap(ctx, scene, vw, vh);
    }

    // 13. Arrange Mode visual helper banner!
    if (this.arrangeMode) {
      ctx.fillStyle = 'rgba(24, 16, 10, 0.88)';
      ctx.fillRect(vw / 2 - 230, 56, 460, 32);
      ctx.strokeStyle = '#ffd43b';
      ctx.lineWidth = 2;
      ctx.strokeRect(vw / 2 - 230, 56, 460, 32);
      ctx.fillStyle = '#ffe599';
      ctx.font = 'bold 12px monospace';
      ctx.textAlign = 'center';
      ctx.fillText(
        this.selectedArrangeItemId
          ? '📐 Yeni yerleştirmek istediğin yere TIKLA! (B: İptal)'
          : '📐 YERLEŞTİRME MODU: Taşımak istediğin eşyaya TIKLA! (B: Kapat)',
        vw / 2,
        76
      );
    }

    // 14. Smooth scene transition fade overlay
    this.juice.renderFade(ctx, vw, vh);
  }

  private drawTunerOverlaysUnder(
    ctx: CanvasRenderingContext2D,
    w: number,
    h: number,
    mods: TunerMods | undefined,
    isNight: boolean
  ) {
    if (!mods?.underglow) return;
    ctx.save();
    ctx.globalAlpha = isNight ? 0.65 : 0.28;
    ctx.fillStyle = mods.underglow;
    ctx.beginPath();
    ctx.ellipse(0, 0, w * 0.62, h * 0.72, 0, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();
  }

  private drawTunerOverlaysOver(
    ctx: CanvasRenderingContext2D,
    w: number,
    h: number,
    mods: TunerMods | undefined
  ) {
    if (!mods) return;
    if (mods.bodykit === 'widebody') {
      ctx.strokeStyle = '#1b1e26';
      ctx.lineWidth = 2;
      ctx.strokeRect(-w / 2 + 2, -h / 2 - 1, w - 4, h + 2);
    }
    if (mods.stripeColor) {
      ctx.fillStyle = mods.stripeColor;
      ctx.fillRect(-w / 2 + 6, -3, w - 12, 2);
      ctx.fillRect(-w / 2 + 6, 1, w - 12, 2);
    }
    if (mods.carbonHood) {
      ctx.fillStyle = 'rgba(28, 32, 42, 0.85)';
      ctx.fillRect(w * 0.14, -h * 0.34, w * 0.28, h * 0.68);
    }
    if (mods.wing === 'gt_wing') {
      ctx.fillStyle = '#14171f';
      ctx.fillRect(-w / 2 - 1, -h / 2 - 1, 5, h + 2);
      ctx.fillStyle = '#525b70';
      ctx.fillRect(-w / 2, -h / 2 + 1, 2, h - 2);
    } else if (mods.wing === 'lip') {
      ctx.fillStyle = '#1d222b';
      ctx.fillRect(-w / 2 + 1, -h / 2 + 4, 3, h - 8);
    }
  }

  private renderCornerMinimap(
    ctx: CanvasRenderingContext2D,
    scene: (typeof SCENES)[SceneId],
    vw: number,
    vh: number
  ) {
    const scale = scene.width > 40 ? 3 : 4;
    const mw = scene.width * scale;
    const mh = scene.height * scale;
    const ox = vw - mw - 14;
    const oy = vh - mh - 68;

    ctx.fillStyle = '#3b2314';
    ctx.fillRect(ox - 5, oy - 5, mw + 10, mh + 10);
    ctx.fillStyle = '#8c5933';
    ctx.fillRect(ox - 3, oy - 3, mw + 6, mh + 6);

    for (let y = 0; y < scene.height; y++) {
      for (let x = 0; x < scene.width; x++) {
        const t = scene.tiles[y][x];
        ctx.fillStyle =
          t === 'road' || t === 'road_h' || t === 'road_v'
            ? '#464b57'
            : t === 'water'
            ? '#388fc4'
            : t === 'sidewalk' || t === 'concrete'
            ? '#b5afa3'
            : '#6aa34a';
        ctx.fillRect(ox + x * scale, oy + y * scale, scale, scale);
      }
    }
    for (const b of scene.buildings) {
      ctx.fillStyle = b.isPlayerShop ? '#3882d6' : b.roofColor;
      ctx.fillRect(ox + b.x * scale, oy + b.y * scale, b.w * scale, b.h * scale);
    }
    // Traffic cars on minimap
    ctx.fillStyle = '#ff9f43';
    for (const c of this.trafficCars) {
      ctx.fillRect(ox + (c.x / TILE) * scale - 1, oy + (c.y / TILE) * scale - 1, 3, 3);
    }
    // Player pulsing white dot
    const px = ox + (this.state.playerX / TILE) * scale;
    const py = oy + (this.state.playerY / TILE) * scale;
    ctx.fillStyle = '#ffffff';
    ctx.fillRect(px - 2, py - 2, 5, 5);
    ctx.fillStyle = '#ff3838';
    ctx.fillRect(px - 1, py - 1, 3, 3);
  }

  /**
   * Completely redesigned, richly furnished & cluttered Stardew-style interiors!
   * Every single room is packed with rugs, sunlit windows, wall art, plants,
   * shelves, appliances, tools, counters, and properly scaled centerpiece cars!
   */
  private renderInteriorProps(ctx: CanvasRenderingContext2D, sceneId: SceneId) {
    const s = this.state;
    const drawS = (key: keyof typeof SPRITES, tx: number, ty: number, w: number, h: number) => {
      const img = SPRITES[key];
      if (img) ctx.drawImage(img, tx * TILE, ty * TILE, w, h);
    };

    const pos = s.placedPositions || {};
    const getPos = (id: string, defX: number, defY: number) => {
      const p = pos[id];
      return p && p.scene === sceneId ? { x: p.x, y: p.y } : { x: defX, y: defY };
    };

    if (sceneId === 'home_interior') {
      const owned = s.ownedHomeItems || [];
      drawS('in_window', 2.2, 0.5, 46, 38);
      drawS('in_poster', 5.2, 0.7, 38, 28);
      drawS('in_window', 7.3, 0.5, 46, 38);
      drawS('in_kilim_rug', 4.6, 5.2, 138, 92);
      drawS('f_bed', 1.5, 2.5, 68, 90);
      drawS('in_plant', 1.2, 7.6, 32, 46);
      drawS('in_plant', 11.8, 7.6, 32, 46);

      if (owned.includes('home_luxury_sofa')) {
        const p = getPos('home_luxury_sofa', 4.5, 2.1);
        drawS('home_luxury_sofa', p.x, p.y, 90, 46);
      } else {
        drawS('in_sofa', 4.8, 2.3, 82, 40);
      }
      if (owned.includes('home_big_tv')) {
        const p = getPos('home_big_tv', 1.3, 5.8);
        drawS('home_big_tv', p.x, p.y, 66, 48);
      } else {
        drawS('in_tv', 1.6, 6.0, 48, 48);
      }
      if (owned.includes('home_bookshelf')) {
        const p = getPos('home_bookshelf', 3.7, 1.8);
        drawS('home_bookshelf', p.x, p.y, 46, 50);
      }
      if (owned.includes('home_aquarium')) {
        const p = getPos('home_aquarium', 3.4, 7.7);
        drawS('home_aquarium', p.x, p.y, 62, 46);
      } else {
        drawS('prop_woodpile', 3.4, 8.2, 42, 28);
      }

      drawS('in_kitchen', 8.7, 1.9, 98, 52);
      drawS('in_fridge', 11.9, 1.6, 36, 56);
      if (owned.includes('home_toaster')) {
        const p = getPos('home_toaster', 8.85, 2.05);
        drawS('home_toaster', p.x, p.y, 24, 22);
      }
      if (owned.includes('home_espresso')) {
        const p = getPos('home_espresso', 10.9, 1.85);
        drawS('home_espresso', p.x, p.y, 22, 28);
      }
      if (owned.includes('home_oven')) {
        const p = getPos('home_oven', 11.6, 4.1);
        drawS('home_oven', p.x, p.y, 38, 40);
      }
      drawS('in_dining_table', 9.2, 5.5, 82, 56);
    } else if (sceneId === 'home_garage') {
      drawS('in_pegboard', 1.5, 0.5, 80, 44);
      drawS('in_poster', 5.8, 0.6, 44, 32);
      drawS('in_tire_rack', 8.2, 0.5, 72, 38);
      drawS('in_extinguisher', 11.7, 0.8, 22, 34);
      ctx.fillStyle = 'rgba(24, 28, 34, 0.34)';
      ctx.beginPath();
      ctx.ellipse(7 * TILE, 6 * TILE, 54, 24, 0.1, 0, Math.PI * 2);
      ctx.fill();
      drawS('in_workbench', 1.3, 1.9, 94, 44);
      drawS('in_parts_rack', 10.6, 1.8, 70, 56);
      drawS('prop_toolbox_cart', 1.4, 5.1, 38, 38);
      drawS('prop_barrels', 1.3, 7.3, 52, 40);
      drawS('prop_tires', 11.2, 5.0, 42, 40);
      drawS('prop_compressor', 11.4, 7.0, 36, 40);
      drawS('prop_car_jack', 9.4, 7.6, 42, 30);
      drawS('prop_cone', 4.3, 7.8, 20, 24);
      const dogan = s.vehicles.find((v) => v.isHeritage);
      if (dogan) {
        const spr = getVehicleSprite('classic', dogan.color, {
          isHeritage: true,
          heritageStage: dogan.heritageStage ?? 0,
          damaged: (dogan.heritageStage ?? 0) < 4,
        });
        ctx.drawImage(spr, 5.3 * TILE, 4.4 * TILE, 108, 62);
        ctx.fillStyle = 'rgba(38,24,18,0.88)';
        ctx.fillRect(5.1 * TILE, 3.3 * TILE, 128, 17);
        ctx.fillStyle = '#ffe599';
        ctx.font = 'bold 9px monospace';
        ctx.textAlign = 'center';
        ctx.fillText(`DOĞAN SLX (${dogan.heritageStage ?? 0}/6)`, 7.1 * TILE, 3.3 * TILE + 12);
      }
    } else if (sceneId === 'repair_shop') {
      drawS('in_window', 1.6, 0.4, 44, 36);
      drawS('in_pegboard', 4.2, 0.5, 76, 42);
      drawS('in_poster', 7.3, 0.6, 42, 30);
      drawS('in_tire_rack', 9.2, 0.5, 74, 38);
      drawS('in_pegboard', 12.2, 0.5, 76, 42);
      drawS('in_extinguisher', 15.8, 0.9, 22, 34);

      drawS('in_parts_rack', 15.0, 2.2, 68, 54);
      drawS('in_workbench', 14.3, 5.4, 84, 40);
      drawS('prop_tires', 15.4, 7.6, 44, 42);
      drawS('prop_barrels', 14.8, 9.6, 52, 40);
      drawS('prop_toolbox_cart', 5.2, 3.2, 36, 36);
      drawS('prop_compressor', 1.3, 5.6, 36, 40);
      drawS('prop_car_jack', 11.8, 7.8, 42, 30);
      drawS('prop_tea_stools', 4.8, 9.8, 48, 38);
      drawS('prop_cone', 6.4, 8.2, 20, 24);
      drawS('prop_cone', 11.4, 8.2, 20, 24);
      drawS('in_plant', 1.3, 9.6, 30, 42);

      ctx.fillStyle = 'rgba(24, 28, 34, 0.28)';
      ctx.beginPath();
      ctx.ellipse(9.1 * TILE, 6.2 * TILE, 64, 28, 0, 0, Math.PI * 2);
      ctx.fill();
      ctx.strokeStyle = '#e6b83c';
      ctx.lineWidth = 3;
      ctx.strokeRect(6.8 * TILE, 4.3 * TILE, 4.8 * TILE, 3.6 * TILE);

      const bonuses = getShopBonuses(s);
      for (const f of bonuses.activeFurniture) {
        const p = getPos(f.id, f.tileX, f.tileY);
        drawShopFurniture(ctx, f.id, p.x, p.y);
      }
      if (!s.ownedFurniture.includes('desk_basic') && !s.ownedFurniture.includes('desk_luxury')) {
        ctx.fillStyle = '#6e4726';
        ctx.fillRect(2 * TILE, 3.3 * TILE, 46, 24);
      }

      const frontJob = s.shopQueue[0];
      if (frontJob) {
        const spr = getVehicleSprite('sedan', frontJob.carColor, { damaged: true });
        ctx.drawImage(spr, 7.5 * TILE, 5.0 * TILE, 108, 62);
      }
    } else if (sceneId === 'market_interior') {
      drawS('in_cooler', 1.4, 0.9, 68, 56);
      drawS('in_cooler', 4.0, 0.9, 68, 56);
      drawS('in_window', 6.8, 0.5, 44, 36);
      drawS('in_cooler', 9.0, 0.9, 68, 56);
      drawS('in_extinguisher', 11.8, 1.0, 22, 34);
      drawS('in_checkout', 5.2, 2.8, 86, 40);
      drawS('in_market_shelf', 1.4, 4.2, 88, 46);
      drawS('in_market_shelf', 1.4, 6.4, 88, 46);
      drawS('in_market_shelf', 9.6, 4.2, 88, 46);
      drawS('in_market_shelf', 9.6, 6.4, 88, 46);
      drawS('in_plant', 4.6, 7.2, 28, 40);
      drawS('in_plant', 8.5, 7.2, 28, 40);
    } else if (sceneId === 'restaurant_interior') {
      drawS('in_window', 1.6, 0.5, 46, 38);
      drawS('in_poster', 4.2, 0.6, 40, 30);
      drawS('in_window', 7.2, 0.5, 46, 38);
      drawS('in_window', 11.4, 0.5, 46, 38);
      drawS('in_cooler', 1.4, 1.8, 62, 52);
      drawS('in_benmari', 5.2, 2.4, 132, 52);
      drawS('in_doner_grill', 12.6, 1.8, 50, 54);
      drawS('in_kitchen', 9.6, 1.7, 86, 46);
      drawS('in_lokanta_table', 1.8, 5.2, 74, 60);
      drawS('in_lokanta_table', 11.4, 5.2, 74, 60);
      drawS('in_lokanta_table', 2.2, 7.8, 74, 60);
      drawS('in_lokanta_table', 11.0, 7.8, 74, 60);
      drawS('in_plant', 5.8, 8.2, 30, 42);
      drawS('in_plant', 9.6, 8.2, 30, 42);
    } else if (sceneId === 'rival_hasan' || sceneId === 'rival_simsek') {
      drawS('in_pegboard', 1.6, 0.5, 76, 42);
      drawS('in_tire_rack', 6.0, 0.5, 72, 38);
      drawS('in_poster', 9.2, 0.6, 42, 30);
      drawS('in_extinguisher', 11.6, 0.9, 22, 34);
      drawS('in_parts_rack', 10.6, 2.0, 68, 54);
      drawS('in_workbench', 1.4, 2.2, 82, 38);
      drawS('prop_tires', 1.4, 5.8, 42, 40);
      drawS('prop_toolbox_cart', 11.2, 5.6, 38, 38);
      drawS('prop_barrels', 10.6, 7.2, 50, 38);
      drawS('prop_tea_stools', 2.2, 7.4, 46, 36);
      const spr = getVehicleSprite(
        sceneId === 'rival_simsek' ? 'sport' : 'sedan',
        sceneId === 'rival_hasan' ? '#3f5f85' : '#c9342c'
      );
      ctx.drawImage(spr, 6.5 * TILE, 4.6 * TILE, 106, 60);
      ctx.fillStyle = '#243326';
      ctx.fillRect(4.2 * TILE, 2.3 * TILE, 58, 34);
      ctx.strokeStyle = '#8c5933';
      ctx.lineWidth = 3;
      ctx.strokeRect(4.2 * TILE, 2.3 * TILE, 58, 34);
      ctx.fillStyle = '#ffefc7';
      ctx.font = 'bold 8px monospace';
      ctx.textAlign = 'center';
      ctx.fillText('FİYATLAR', 4.2 * TILE + 29, 2.3 * TILE + 20);
    } else if (sceneId === 'gas_station_shop') {
      drawS('in_cooler', 1.4, 1.0, 66, 54);
      drawS('in_cooler', 8.6, 1.0, 66, 54);
      drawS('in_checkout', 4.2, 2.4, 84, 38);
      drawS('in_market_shelf', 1.4, 4.6, 82, 44);
      drawS('in_parts_rack', 8.2, 4.4, 68, 52);
      drawS('in_plant', 4.2, 6.4, 28, 40);
      drawS('in_extinguisher', 7.3, 6.4, 22, 34);
    } else if (sceneId === 'barber_interior') {
      drawS('in_window', 2.0, 0.5, 44, 36);
      drawS('in_window', 8.0, 0.5, 44, 36);
      drawS('in_poster', 5.2, 0.6, 40, 30);
      drawS('in_checkout', 4.6, 2.2, 76, 36);
      drawS('in_sofa', 1.4, 6.4, 72, 36);
      drawS('in_plant', 9.6, 6.2, 30, 42);
    } else if (sceneId === 'clothes_interior' || sceneId === 'shoes_interior') {
      drawS('in_window', 2.0, 0.5, 44, 36);
      drawS('in_window', 8.0, 0.5, 44, 36);
      drawS('in_kilim_rug', 4.2, 4.6, 118, 76);
      drawS('in_checkout', 4.6, 2.2, 78, 36);
      drawS('in_market_shelf', 1.4, 4.0, 82, 44);
      drawS('in_market_shelf', 8.2, 4.0, 82, 44);
      drawS('in_plant', 1.4, 7.2, 28, 40);
      drawS('in_plant', 9.6, 7.2, 28, 40);
    } else if (sceneId === 'furniture_interior' || sceneId === 'appliances_interior') {
      drawS('in_window', 2.2, 0.5, 46, 38);
      drawS('in_window', 9.6, 0.5, 46, 38);
      drawS('in_checkout', 5.0, 2.2, 86, 38);
      if (sceneId === 'furniture_interior') {
        drawS('home_luxury_sofa', 1.5, 4.6, 86, 44);
        drawS('home_bookshelf', 9.5, 4.4, 48, 52);
        drawS('home_aquarium', 10.9, 4.6, 60, 44);
        drawS('in_kilim_rug', 5.0, 5.2, 126, 82);
      } else {
        drawS('in_fridge', 1.8, 4.2, 38, 56);
        drawS('home_oven', 3.4, 4.6, 40, 42);
        drawS('home_toaster', 9.6, 4.8, 28, 24);
        drawS('home_espresso', 10.8, 4.6, 26, 32);
        drawS('in_kitchen', 9.2, 6.2, 92, 48);
      }
    } else if (sceneId === 'parts_shop_interior') {
      drawS('in_pegboard', 2.0, 0.5, 76, 42);
      drawS('in_tire_rack', 8.0, 0.5, 74, 38);
      drawS('in_checkout', 5.0, 2.2, 86, 38);
      drawS('in_parts_rack', 1.5, 4.4, 72, 54);
      drawS('in_parts_rack', 9.8, 4.4, 72, 54);
      drawS('prop_tires', 1.6, 7.0, 40, 38);
      drawS('prop_barrels', 10.2, 7.0, 48, 38);
    } else if (
      sceneId === 'tuner_paint_interior' ||
      sceneId === 'tuner_body_interior' ||
      sceneId === 'tuner_neon_interior' ||
      sceneId === 'tuner_engine_interior'
    ) {
      drawS('in_pegboard', 2.0, 0.5, 76, 42);
      drawS('in_tire_rack', 8.0, 0.5, 74, 38);
      drawS('in_workbench', 1.4, 2.3, 82, 38);
      drawS('in_parts_rack', 10.2, 2.2, 72, 54);
      drawS('prop_toolbox_cart', 1.5, 6.4, 38, 38);
      drawS('prop_tires', 10.8, 6.4, 42, 40);
      const demoId =
        sceneId === 'tuner_paint_interior'
          ? 'tuner_skyline'
          : sceneId === 'tuner_body_interior'
          ? 'tuner_supra'
          : sceneId === 'tuner_neon_interior'
          ? 'tuner_rx7'
          : 'tuner_evo';
      const spr = getVehicleSprite('tuner', '#2b6ef0', { modelId: demoId });
      if (sceneId === 'tuner_neon_interior') {
        ctx.fillStyle = 'rgba(54, 245, 255, 0.45)';
        ctx.beginPath();
        ctx.ellipse(7.0 * TILE, 5.4 * TILE, 66, 36, 0, 0, Math.PI * 2);
        ctx.fill();
      }
      ctx.drawImage(spr, 5.2 * TILE, 4.4 * TILE, 108, 62);
    } else if (sceneId === 'junk_shack_interior') {
      drawS('in_pegboard', 2.0, 0.5, 76, 42);
      drawS('in_parts_rack', 8.4, 4.2, 70, 54);
      drawS('in_workbench', 1.4, 4.4, 80, 38);
      drawS('prop_barrels', 1.5, 6.8, 48, 38);
      drawS('prop_tires', 8.8, 6.8, 40, 38);
    }

    // Highlight movable items when in Arrange Mode!
    if (this.arrangeMode) {
      const items = this.getMovableItemsInScene(sceneId);
      for (const it of items) {
        const selected = this.selectedArrangeItemId === it.id;
        ctx.strokeStyle = selected ? '#36f5ff' : '#ffd43b';
        ctx.lineWidth = selected ? 3 : 2;
        ctx.strokeRect(it.tx * TILE - 4, it.ty * TILE - 4, 46, 40);
      }
    }
  }

  private renderExteriorGround(ctx: CanvasRenderingContext2D, sceneId: SceneId, _now: number) {
    if (sceneId === 'industrial_zone') {
      // Painted parking bay markings in front of mechanic workshops
      ctx.strokeStyle = 'rgba(240, 210, 90, 0.55)';
      ctx.lineWidth = 2;
      for (const bx of [6.2, 15.2, 25.2]) {
        ctx.strokeRect(bx * TILE, 9.2 * TILE, 2.6 * TILE, 2.3 * TILE);
      }
      // Subtle weathered oil stains on sanayi concrete
      ctx.fillStyle = 'rgba(28, 32, 40, 0.28)';
      ctx.beginPath();
      ctx.ellipse(7.5 * TILE, 10.6 * TILE, 16, 8, 0.2, 0, Math.PI * 2);
      ctx.ellipse(16.6 * TILE, 10.3 * TILE, 14, 7, -0.3, 0, Math.PI * 2);
      ctx.ellipse(10.5 * TILE, 16.5 * TILE, 18, 9, 0.1, 0, Math.PI * 2);
      ctx.fill();

      // Used Car Market lot boundary & painted sign (grand Sanayi lot x 31..49, y 19..25!)
      ctx.strokeStyle = '#f0be3c';
      ctx.lineWidth = 2;
      ctx.strokeRect(31.2 * TILE, 19.1 * TILE, 17.6 * TILE, 5.8 * TILE);
      ctx.fillStyle = '#261812';
      ctx.fillRect(36.0 * TILE, 18.3 * TILE, 152, 16);
      ctx.fillStyle = '#ffe599';
      ctx.font = 'bold 9px monospace';
      ctx.textAlign = 'center';
      ctx.fillText('İKİNCİ EL OTO PAZARI', 36.0 * TILE + 76, 18.3 * TILE + 11);
    }
  }

  private renderStreetRaceOverlay(ctx: CanvasRenderingContext2D) {
    const nr = this.state.nightRace;
    const pulse = 0.55 + Math.sin(performance.now() / 180) * 0.35;

    const sx = nr.startX * TILE;
    const sy = nr.startY * TILE;
    ctx.fillStyle = `rgba(255, 71, 87, ${pulse})`;
    ctx.fillRect(sx - 12, sy - 12, TILE + 24, TILE + 24);
    ctx.fillStyle = '#fff';
    ctx.font = 'bold 9px monospace';
    ctx.textAlign = 'center';
    ctx.fillText('START', sx + 16, sy + 18);

    const fx = nr.finishX * TILE;
    const fy = nr.finishY * TILE;
    ctx.fillStyle = `rgba(46, 213, 115, ${pulse})`;
    ctx.fillRect(fx - 12, fy - 12, TILE + 24, TILE + 24);
    ctx.fillStyle = '#fff';
    ctx.fillText('BİTİŞ', fx + 16, fy + 18);

    if (this.activeRace) {
      const r = this.activeRace;
      if (r.checkpointIndex < nr.checkpoints.length) {
        const cp = nr.checkpoints[r.checkpointIndex];
        ctx.strokeStyle = '#ffd43b';
        ctx.lineWidth = 4;
        ctx.beginPath();
        ctx.arc(cp.x * TILE + 16, cp.y * TILE + 16, 24 + pulse * 6, 0, Math.PI * 2);
        ctx.stroke();
      }
      for (const rv of r.rivals) {
        const spr = getVehicleSprite('sport', rv.color, { headlights: true });
        ctx.save();
        ctx.translate(rv.x, rv.y);
        ctx.rotate(rv.angle);
        ctx.drawImage(spr, -32, -18, 64, 36);
        ctx.restore();
      }
    }
  }

  private renderWorldMap(ctx: CanvasRenderingContext2D, vw: number, vh: number) {
    const s = this.state;
    ctx.fillStyle = '#231811';
    ctx.fillRect(0, 0, vw, vh);

    const mapW = Math.min(760, vw - 32);
    const mapH = Math.min(460, vh - 130);
    const ox = (vw - mapW) / 2;
    const oy = (vh - mapH) / 2;

    ctx.fillStyle = '#3b2314';
    ctx.fillRect(ox - 10, oy - 10, mapW + 20, mapH + 20);
    ctx.fillStyle = '#8c5933';
    ctx.fillRect(ox - 6, oy - 6, mapW + 12, mapH + 12);

    if (SPRITES.world_map) {
      ctx.drawImage(SPRITES.world_map, ox, oy, mapW, mapH);
    } else {
      ctx.fillStyle = SEASON_INFO[s.season].groundColor;
      ctx.fillRect(ox, oy, mapW, mapH);
    }

    ctx.fillStyle = '#3b2314';
    ctx.fillRect(ox + 10, oy + 10, 260, 34);
    ctx.fillStyle = '#ffefc7';
    ctx.font = 'bold 14px monospace';
    ctx.textAlign = 'left';
    ctx.fillText('🗺 KOÇVADİSİ HARİTASI', ox + 20, oy + 32);

    ctx.fillStyle = '#c44135';
    ctx.fillRect(ox + mapW - 92, oy + 10, 82, 30);
    ctx.fillStyle = '#fff';
    ctx.font = 'bold 12px monospace';
    ctx.textAlign = 'center';
    ctx.fillText('KAPAT (M)', ox + mapW - 51, oy + 29);

    const activeRegion = SCENES[this.prevSceneBeforeMap].isExterior
      ? this.prevSceneBeforeMap
      : this.prevSceneBeforeMap === 'home_interior' || this.prevSceneBeforeMap === 'home_garage'
      ? 'home_yard'
      : this.prevSceneBeforeMap === 'market_interior' ||
        this.prevSceneBeforeMap === 'restaurant_interior' ||
        this.prevSceneBeforeMap === 'barber_interior' ||
        this.prevSceneBeforeMap === 'clothes_interior' ||
        this.prevSceneBeforeMap === 'shoes_interior' ||
        this.prevSceneBeforeMap === 'furniture_interior' ||
        this.prevSceneBeforeMap === 'appliances_interior'
      ? 'town_center'
      : this.prevSceneBeforeMap === 'gas_station_shop'
      ? 'valley_highway'
      : this.prevSceneBeforeMap === 'junk_shack_interior'
      ? 'hurdalik'
      : 'industrial_zone';

    for (const node of WORLD_MAP_NODES) {
      const nx = ox + node.rx * mapW;
      const ny = oy + node.ry * mapH;

      ctx.fillStyle = '#261812';
      ctx.beginPath();
      ctx.arc(nx, ny, 24, 0, Math.PI * 2);
      ctx.fill();
      ctx.fillStyle = node.color;
      ctx.beginPath();
      ctx.arc(nx, ny, 20, 0, Math.PI * 2);
      ctx.fill();

      if (activeRegion === node.scene) {
        ctx.strokeStyle = '#fff';
        ctx.lineWidth = 4;
        ctx.stroke();
        ctx.fillStyle = '#fff';
        ctx.font = 'bold 10px monospace';
        ctx.fillText('SEN', nx, ny + 4);
      }

      if (s.timeMinutes >= 21 * 60 && !s.nightRace.completedTonight && s.nightRace.scene === node.scene) {
        const blink = Math.floor(performance.now() / 300) % 2 === 0;
        ctx.fillStyle = blink ? '#ff4757' : '#ffd43b';
        ctx.fillRect(nx - 42, ny - 44, 84, 16);
        ctx.fillStyle = '#111';
        ctx.font = 'bold 10px monospace';
        ctx.fillText('🏁 GECE YARIŞI!', nx, ny - 33);
      }

      ctx.fillStyle = 'rgba(38,24,18,0.9)';
      ctx.fillRect(nx - 78, ny + 28, 156, 30);
      ctx.fillStyle = '#ffefc7';
      ctx.font = 'bold 11px monospace';
      ctx.fillText(node.name, nx, ny + 41);
      ctx.fillStyle = '#d9c29e';
      ctx.font = '9px monospace';
      ctx.fillText('Hızlı gitmek için tıkla', nx, ny + 53);
    }
  }
}
