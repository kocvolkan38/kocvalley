import { SceneId } from '../types';

class RetroAudio {
  private ctx: AudioContext | null = null;
  private noiseBuf: AudioBuffer | null = null;
  private ambientTimer = 0;
  private trafficCooldown = 0;
  private musicTimer = 0;
  private musicStep = 0;
  public muted = false;
  public musicMuted = false;

  private ensure(): AudioContext | null {
    if (this.muted) return null;
    if (!this.ctx) {
      const AC =
        window.AudioContext ||
        (window as unknown as { webkitAudioContext: typeof AudioContext }).webkitAudioContext;
      if (!AC) return null;
      this.ctx = new AC();
    }
    if (this.ctx.state === 'suspended') {
      this.ctx.resume().catch(() => {});
    }
    if (!this.noiseBuf && this.ctx) {
      const sr = this.ctx.sampleRate;
      const buf = this.ctx.createBuffer(1, sr * 2, sr);
      const data = buf.getChannelData(0);
      let b0 = 0;
      let b1 = 0;
      let b2 = 0;
      for (let i = 0; i < data.length; i++) {
        const w = Math.random() * 2 - 1;
        b0 = 0.997 * b0 + w * 0.029;
        b1 = 0.985 * b1 + w * 0.032;
        b2 = 0.95 * b2 + w * 0.048;
        data[i] = (b0 + b1 + b2 + w * 0.05) * 0.45;
      }
      this.noiseBuf = buf;
    }
    return this.ctx;
  }

  private tone(freq: number, dur: number, type: OscillatorType = 'square', vol = 0.06, delay = 0) {
    const ctx = this.ensure();
    if (!ctx) return;
    const now = ctx.currentTime + delay;
    const osc = ctx.createOscillator();
    const gain = ctx.createGain();
    osc.type = type;
    osc.frequency.setValueAtTime(freq, now);
    gain.gain.setValueAtTime(vol, now);
    gain.gain.exponentialRampToValueAtTime(0.001, now + dur);
    osc.connect(gain);
    gain.connect(ctx.destination);
    osc.start(now);
    osc.stop(now + dur);
  }

  private noiseBurst(dur: number, filterFreq: number, q: number, vol: number, delay = 0) {
    const ctx = this.ensure();
    if (!ctx || !this.noiseBuf) return;
    const now = ctx.currentTime + delay;
    const src = ctx.createBufferSource();
    src.buffer = this.noiseBuf;
    const filter = ctx.createBiquadFilter();
    filter.type = 'bandpass';
    filter.frequency.setValueAtTime(filterFreq, now);
    filter.Q.setValueAtTime(q, now);
    const gain = ctx.createGain();
    gain.gain.setValueAtTime(0.001, now);
    gain.gain.linearRampToValueAtTime(vol, now + Math.min(0.12, dur * 0.3));
    gain.gain.exponentialRampToValueAtTime(0.001, now + dur);
    src.connect(filter);
    filter.connect(gain);
    gain.connect(ctx.destination);
    src.start(now, Math.random() * 0.8, dur);
  }

  /**
   * Living location-aware ambient soundscape:
   * - Sanayi: distant impact wrench, metallic tool clinks, soft compressor puff
   * - Kasaba: gentle village birds, fountain trickle, warm cozy buzz
   * - Vadi / Ev: soft breeze, songbirds by day, crickets at night, river brook
   */
  public updateAmbient(scene: SceneId, isNight: boolean, dt: number, isRacing = false) {
    if (this.muted || !this.ctx || this.ctx.state !== 'running') return;
    if (this.trafficCooldown > 0) this.trafficCooldown -= dt;

    // Gentle BeepBox-inspired cozy Stardew chiptune background arpeggio loop!
    if (!this.musicMuted) {
      this.musicTimer -= dt;
      if (this.musicTimer <= 0) {
        const dayNotes = [261.6, 329.6, 392.0, 493.9, 440.0, 392.0, 329.6, 293.7];
        const nightNotes = [220.0, 261.6, 329.6, 392.0, 329.6, 261.6, 246.9, 196.0];
        const raceNotes = [146.8, 174.6, 220.0, 293.7, 261.6, 220.0, 174.6, 164.8];
        const seq = isRacing ? raceNotes : isNight ? nightNotes : dayNotes;
        const freq = seq[this.musicStep % seq.length];
        this.musicStep += 1;
        this.musicTimer = isRacing ? 0.19 : isNight ? 0.85 : 0.62;
        this.tone(freq, isRacing ? 0.14 : 0.45, isRacing ? 'sawtooth' : 'triangle', isRacing ? 0.018 : 0.011);
      }
    }

    this.ambientTimer -= dt;
    if (this.ambientTimer > 0) return;

    if (
      scene === 'industrial_zone' ||
      scene === 'repair_shop' ||
      scene === 'rival_hasan' ||
      scene === 'rival_simsek'
    ) {
      this.ambientTimer = 2.6 + Math.random() * 3.4;
      const roll = Math.random();
      if (roll < 0.36) {
        // Distant pneumatic air-ratchet wrench: bzz-tktk
        this.tone(185, 0.06, 'sawtooth', 0.018, 0);
        this.tone(215, 0.06, 'sawtooth', 0.018, 0.08);
        this.tone(195, 0.08, 'sawtooth', 0.016, 0.16);
      } else if (roll < 0.68) {
        // Metallic hammer/wrench clink
        this.tone(740 + Math.random() * 240, 0.09, 'triangle', 0.016, 0);
        this.tone(1120 + Math.random() * 180, 0.06, 'sine', 0.012, 0.05);
      } else {
        // Air compressor gentle hiss
        this.noiseBurst(0.55, 1900, 1.2, 0.022);
      }
    } else if (scene === 'town_center') {
      this.ambientTimer = 2.4 + Math.random() * 3.0;
      const roll = Math.random();
      if (!isNight && roll < 0.45) {
        // Cheerful village songbird chirp
        const base = 1350 + Math.random() * 450;
        this.tone(base, 0.07, 'sine', 0.015, 0);
        this.tone(base * 1.22, 0.09, 'sine', 0.015, 0.08);
      } else if (roll < 0.78) {
        // Gentle plaza fountain / cozy town breeze
        this.noiseBurst(0.95, 950, 0.8, 0.018);
      } else if (isNight) {
        // Soft town night cricket
        this.tone(3200, 0.04, 'sine', 0.009, 0);
        this.tone(3200, 0.04, 'sine', 0.009, 0.07);
      }
    } else if (scene === 'valley_highway' || scene === 'home_yard') {
      this.ambientTimer = 2.2 + Math.random() * 2.8;
      if (isNight) {
        // Cozy nighttime valley crickets + soft breeze
        this.tone(3100, 0.05, 'sine', 0.012, 0);
        this.tone(3150, 0.05, 'sine', 0.012, 0.07);
        this.tone(3100, 0.05, 'sine', 0.01, 0.14);
        if (Math.random() < 0.4) this.noiseBurst(1.1, 600, 0.7, 0.015);
      } else {
        const roll = Math.random();
        if (roll < 0.55) {
          // Melodic Stardew nature birdsong
          const f = 1480 + Math.random() * 520;
          this.tone(f, 0.07, 'sine', 0.016, 0);
          this.tone(f * 1.18, 0.08, 'sine', 0.016, 0.09);
          this.tone(f * 0.94, 0.1, 'sine', 0.013, 0.19);
        } else {
          // Soft valley wind & babbling river brook
          this.noiseBurst(1.2, 720, 0.65, 0.02);
        }
      }
    } else {
      this.ambientTimer = 3.0;
    }
  }

  /** Subtle car pass-by whoosh & engine rumble when ambient traffic drives near the player */
  public playTrafficPass(proximity01: number) {
    if (this.muted || this.trafficCooldown > 0 || !this.ctx || this.ctx.state !== 'running') return;
    this.trafficCooldown = 1.65;
    const vol = Math.max(0.008, Math.min(0.045, proximity01 * 0.042));
    this.noiseBurst(0.65, 340 + proximity01 * 220, 1.0, vol);
    this.tone(72 + proximity01 * 24, 0.35, 'triangle', vol * 0.55);
  }

  public playPetSound(kind: 'cat' | 'dog') {
    if (kind === 'cat') {
      // Cute rising-falling meow
      this.tone(620, 0.09, 'triangle', 0.06, 0);
      this.tone(820, 0.12, 'triangle', 0.06, 0.08);
      this.tone(540, 0.12, 'triangle', 0.04, 0.18);
    } else {
      // Friendly playful double woof
      this.tone(240, 0.08, 'sawtooth', 0.05, 0);
      this.tone(180, 0.09, 'sawtooth', 0.04, 0.06);
      this.tone(260, 0.08, 'sawtooth', 0.05, 0.18);
    }
  }

  click() {
    this.tone(540, 0.05, 'square', 0.04);
  }

  cash() {
    this.tone(880, 0.08, 'triangle', 0.08, 0);
    this.tone(1174, 0.14, 'triangle', 0.09, 0.07);
  }

  wrench() {
    this.tone(320, 0.06, 'sawtooth', 0.05, 0);
    this.tone(460, 0.07, 'square', 0.04, 0.08);
  }

  levelUp() {
    const notes = [523, 659, 784, 1046];
    notes.forEach((n, i) => this.tone(n, 0.14, 'triangle', 0.09, i * 0.09));
  }

  engineStart() {
    this.tone(95, 0.15, 'sawtooth', 0.06, 0);
    this.tone(135, 0.22, 'sawtooth', 0.06, 0.12);
  }

  crash() {
    this.tone(85, 0.18, 'sawtooth', 0.1, 0);
    this.tone(55, 0.2, 'square', 0.08, 0.05);
  }

  eat() {
    this.tone(420, 0.06, 'triangle', 0.06, 0);
    this.tone(520, 0.06, 'triangle', 0.06, 0.08);
    this.tone(620, 0.08, 'triangle', 0.06, 0.16);
  }

  door() {
    this.tone(240, 0.07, 'triangle', 0.05, 0);
    this.tone(310, 0.08, 'triangle', 0.05, 0.06);
  }

  raceBeep(go = false) {
    this.tone(go ? 980 : 440, go ? 0.25 : 0.12, 'square', 0.08);
  }
}

export const audio = new RetroAudio();
