export interface TouchInputState {
  dx: number; // -1..1
  dy: number; // -1..1
  active: boolean;
}

export class TouchControls {
  private layer: HTMLElement;
  private knob!: HTMLDivElement;
  private base!: HTMLDivElement;
  private touchId: number | null = null;
  public state: TouchInputState = { dx: 0, dy: 0, active: false };

  constructor(callbacks: {
    onInteract: () => void;
    onMount: () => void;
    onMap: () => void;
    onPhone: () => void;
  }) {
    this.layer = document.getElementById('touch-layer')!;
    this.layer.innerHTML = `
      <div class="touch-joystick-base" id="tj-base">
        <div class="touch-joystick-knob" id="tj-knob"></div>
      </div>
      <div class="touch-actions">
        <button class="touch-btn" id="tb-t-map">🗺<br/>Harita</button>
        <button class="touch-btn" id="tb-t-phone">📱<br/>Tel</button>
        <button class="touch-btn" id="tb-t-mount">🛵<br/>Bin/İn</button>
        <button class="touch-btn primary" id="tb-t-act">✋<br/>Etkileş</button>
      </div>
    `;

    this.base = this.layer.querySelector('#tj-base')!;
    this.knob = this.layer.querySelector('#tj-knob')!;

    this.base.addEventListener('touchstart', (e) => this.onStart(e), { passive: false });
    this.base.addEventListener('touchmove', (e) => this.onMove(e), { passive: false });
    this.base.addEventListener('touchend', (e) => this.onEnd(e), { passive: false });
    this.base.addEventListener('touchcancel', (e) => this.onEnd(e), { passive: false });

    // Mouse fallback for desktop testing when user toggles touch controls
    let mouseDown = false;
    this.base.addEventListener('mousedown', (e) => {
      mouseDown = true;
      this.updateStick(e.clientX, e.clientY);
    });
    window.addEventListener('mousemove', (e) => {
      if (mouseDown) this.updateStick(e.clientX, e.clientY);
    });
    window.addEventListener('mouseup', () => {
      if (mouseDown) {
        mouseDown = false;
        this.resetStick();
      }
    });

    const bindTap = (id: string, fn: () => void) => {
      const el = this.layer.querySelector(id)!;
      el.addEventListener(
        'touchstart',
        (e) => {
          e.preventDefault();
          fn();
        },
        { passive: false }
      );
      el.addEventListener('click', (e) => {
        e.preventDefault();
        fn();
      });
    };

    bindTap('#tb-t-act', callbacks.onInteract);
    bindTap('#tb-t-mount', callbacks.onMount);
    bindTap('#tb-t-map', callbacks.onMap);
    bindTap('#tb-t-phone', callbacks.onPhone);
  }

  public isTouchDevice(): boolean {
    return (
      'ontouchstart' in window ||
      navigator.maxTouchPoints > 0 ||
      window.matchMedia('(pointer: coarse)').matches
    );
  }

  public setVisible(visible: boolean) {
    this.layer.classList.toggle('hidden', !visible);
  }

  private onStart(e: TouchEvent) {
    e.preventDefault();
    const t = e.changedTouches[0];
    this.touchId = t.identifier;
    this.updateStick(t.clientX, t.clientY);
  }

  private onMove(e: TouchEvent) {
    e.preventDefault();
    for (let i = 0; i < e.changedTouches.length; i++) {
      const t = e.changedTouches[i];
      if (t.identifier === this.touchId) {
        this.updateStick(t.clientX, t.clientY);
        break;
      }
    }
  }

  private onEnd(e: TouchEvent) {
    for (let i = 0; i < e.changedTouches.length; i++) {
      if (e.changedTouches[i].identifier === this.touchId) {
        this.touchId = null;
        this.resetStick();
        break;
      }
    }
  }

  private updateStick(clientX: number, clientY: number) {
    const rect = this.base.getBoundingClientRect();
    const cx = rect.left + rect.width / 2;
    const cy = rect.top + rect.height / 2;
    const maxR = rect.width * 0.36;
    let dx = clientX - cx;
    let dy = clientY - cy;
    const dist = Math.hypot(dx, dy);
    if (dist > maxR) {
      dx = (dx / dist) * maxR;
      dy = (dy / dist) * maxR;
    }
    this.knob.style.transform = `translate(${dx}px, ${dy}px)`;
    this.state.dx = dx / maxR;
    this.state.dy = dy / maxR;
    this.state.active = dist > 6;
  }

  private resetStick() {
    this.knob.style.transform = 'translate(0px, 0px)';
    this.state.dx = 0;
    this.state.dy = 0;
    this.state.active = false;
  }
}
