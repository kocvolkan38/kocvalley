/**
 * Studio Game Feel ("Juice") & Smooth Camera Rig
 * Guided by `awesome-gamedev-agent-skills` (disciplines/game-feel & disciplines/camera-systems):
 * - Exponential frame-rate-independent camera follow: 1 - Math.exp(-rate * dt)
 * - Eased driving look-ahead so roads & traffic are visible ahead at speed
 * - Decaying trauma^2 screen shake with accessibility toggle (reduceMotion)
 * - Overlapping-safe hit-stop freeze frames (real-time shake decay preserved)
 * - Floating world text popups (+520 TL, MÜKEMMEL!, +30 XP, ♥)
 * - Smooth warm scene transition fade
 */

import { easeOutBack } from './easings';

export type FeedbackTier = 'small' | 'medium' | 'large';

export interface FloatingPopup {
  x: number;
  y: number;
  text: string;
  color: string;
  life: number;
  maxLife: number;
  scale: number;
}

export class CameraAndJuice {
  // Smooth camera state
  public camX = 0;
  public camY = 0;
  private lookX = 0;
  private lookY = 0;
  private initialized = false;

  // Game-feel trauma & hit-stop
  public trauma = 0;
  public hitstopTimer = 0;
  private shakeClock = 0;
  public reduceMotion = false;

  // Scene fade overlay (0 = transparent, 1 = opaque warm dark)
  public fadeAlpha = 0;
  private fadeSpeed = 4.2;

  // Floating world popups
  public popups: FloatingPopup[] = [];

  public snapTo(targetX: number, targetY: number, camW: number, camH: number, mapW: number, mapH: number) {
    this.lookX = 0;
    this.lookY = 0;
    const clamped = this.clampCam(targetX - camW / 2, targetY - camH / 2, camW, camH, mapW, mapH);
    this.camX = clamped.x;
    this.camY = clamped.y;
    this.initialized = true;
    this.trauma = 0;
    this.hitstopTimer = 0;
    this.fadeAlpha = 0.85; // crisp fade-in after scene change
  }

  public feedback(tier: FeedbackTier) {
    if (tier === 'small') {
      this.addTrauma(0.14);
    } else if (tier === 'medium') {
      this.addTrauma(0.38);
      this.triggerHitstop(0.045);
    } else {
      this.addTrauma(0.78);
      this.triggerHitstop(0.085);
    }
  }

  public addTrauma(amount: number) {
    if (this.reduceMotion) amount *= 0.2;
    this.trauma = Math.min(1, this.trauma + Math.max(0, amount));
  }

  public triggerHitstop(seconds: number) {
    if (this.reduceMotion) return;
    this.hitstopTimer = Math.max(this.hitstopTimer, seconds);
  }

  public spawnPopup(x: number, y: number, text: string, color = '#ffe566', scale = 1) {
    this.popups.push({
      x,
      y,
      text,
      color,
      life: 1.25,
      maxLife: 1.25,
      scale,
    });
  }

  /**
   * Advances real-time juice timers (shake decay, hit-stop, fade, popups).
   * Returns true if simulation should freeze this frame for hit-stop.
   */
  public tickRealTime(dt: number): boolean {
    if (this.fadeAlpha > 0) {
      this.fadeAlpha = Math.max(0, this.fadeAlpha - this.fadeSpeed * dt);
    }

    if (this.trauma > 0) {
      this.trauma = Math.max(0, this.trauma - 1.5 * dt);
      this.shakeClock += dt * 36;
    }

    for (let i = this.popups.length - 1; i >= 0; i--) {
      const p = this.popups[i];
      p.y -= 24 * dt;
      p.life -= dt;
      if (p.life <= 0) this.popups.splice(i, 1);
    }

    if (this.hitstopTimer > 0) {
      this.hitstopTimer = Math.max(0, this.hitstopTimer - dt);
      return true;
    }
    return false;
  }

  public updateCamera(
    targetX: number,
    targetY: number,
    velX: number,
    velY: number,
    camW: number,
    camH: number,
    mapW: number,
    mapH: number,
    dt: number
  ) {
    // Eased look-ahead when moving/driving fast
    const desiredLookX = this.reduceMotion ? 0 : Math.max(-68, Math.min(68, velX * 0.24));
    const desiredLookY = this.reduceMotion ? 0 : Math.max(-54, Math.min(54, velY * 0.24));
    const lookAlpha = 1 - Math.exp(-4.5 * dt);
    this.lookX += (desiredLookX - this.lookX) * lookAlpha;
    this.lookY += (desiredLookY - this.lookY) * lookAlpha;

    const goal = this.clampCam(
      targetX + this.lookX - camW / 2,
      targetY + this.lookY - camH / 2,
      camW,
      camH,
      mapW,
      mapH
    );

    if (!this.initialized) {
      this.camX = goal.x;
      this.camY = goal.y;
      this.initialized = true;
      return;
    }

    // Frame-rate-independent exponential smoothing (camera-systems skill)
    const followAlpha = 1 - Math.exp(-8.5 * dt);
    this.camX += (goal.x - this.camX) * followAlpha;
    this.camY += (goal.y - this.camY) * followAlpha;
  }

  public getShakeOffset(): { ox: number; oy: number } {
    if (this.trauma <= 0.001) return { ox: 0, oy: 0 };
    const s = this.trauma * this.trauma * 9.5;
    return {
      ox: Math.sin(this.shakeClock * 1.7) * s,
      oy: Math.sin(this.shakeClock * 2.3) * s * 0.85,
    };
  }

  public renderPopups(ctx: CanvasRenderingContext2D) {
    for (const p of this.popups) {
      const t = 1 - p.life / p.maxLife;
      const alpha = p.life < 0.35 ? p.life / 0.35 : 1;
      const pop = t < 0.22 ? 0.55 + easeOutBack(t / 0.22) * 0.45 : 1.0;
      ctx.save();
      ctx.globalAlpha = Math.max(0, Math.min(1, alpha));
      ctx.font = `bold ${Math.round(12 * p.scale * pop)}px monospace`;
      ctx.textAlign = 'center';
      ctx.lineWidth = 3;
      ctx.strokeStyle = '#26160e';
      ctx.strokeText(p.text, p.x, p.y);
      ctx.fillStyle = p.color;
      ctx.fillText(p.text, p.x, p.y);
      ctx.restore();
    }
  }

  public renderFade(ctx: CanvasRenderingContext2D, vw: number, vh: number) {
    if (this.fadeAlpha <= 0.01) return;
    ctx.fillStyle = `rgba(22, 15, 11, ${this.fadeAlpha.toFixed(3)})`;
    ctx.fillRect(0, 0, vw, vh);
  }

  private clampCam(x: number, y: number, camW: number, camH: number, mapW: number, mapH: number) {
    const cx = mapW > camW ? Math.max(0, Math.min(mapW - camW, x)) : -(camW - mapW) / 2;
    const cy = mapH > camH ? Math.max(0, Math.min(mapH - camH, y)) : -(camH - mapH) / 2;
    return { x: cx, y: cy };
  }
}
