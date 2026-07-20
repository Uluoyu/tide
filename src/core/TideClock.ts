import { bus, TideEvents, type MoonPhase, type TidePhase, type TideSnapshot } from './eventBus';
import { CYCLES_PER_DAY, TIDE_DURATIONS } from './constants';

// 潮汐镇 Tidewater — 潮汐时钟
// 设计文档 §2 核心循环 + §12 TideClock。单机/联机共享的"时间真理";加速版便于观察。

const PHASE_ORDER: TidePhase[] = ['high', 'ebbing', 'low', 'flooding'];
const MOON_ORDER: MoonPhase[] = ['new', 'waxing', 'full', 'waning'];

export class TideClock {
  phase: TidePhase = 'high';
  private elapsedInPhase = 0;
  private cycleCount = 0;

  get phaseProgress(): number {
    const dur = TIDE_DURATIONS[this.phase];
    return dur > 0 ? Math.min(this.elapsedInPhase / dur, 1) : 0;
  }

  get day(): number {
    return Math.floor(this.cycleCount / CYCLES_PER_DAY) + 1;
  }

  get moonPhase(): MoonPhase {
    return MOON_ORDER[(this.day - 1) % MOON_ORDER.length];
  }

  get isSpringTide(): boolean {
    return this.moonPhase === 'full';
  }

  snapshot(): TideSnapshot {
    return {
      day: this.day,
      moonPhase: this.moonPhase,
      phase: this.phase,
      phaseProgress: this.phaseProgress,
      isSpringTide: this.isSpringTide,
    };
  }

  update(deltaMs: number): void {
    this.elapsedInPhase += deltaMs;

    let changed = false;
    let guard = 0;
    while (this.elapsedInPhase >= TIDE_DURATIONS[this.phase] && guard++ < 16) {
      this.elapsedInPhase -= TIDE_DURATIONS[this.phase];
      const nextIndex = (PHASE_ORDER.indexOf(this.phase) + 1) % PHASE_ORDER.length;
      if (nextIndex === 0) this.cycleCount++;
      this.phase = PHASE_ORDER[nextIndex];
      changed = true;
    }

    if (changed) bus.emit(TideEvents.PHASE, this.snapshot());
    bus.emit(TideEvents.TICK, this.snapshot());
  }
}

/** 全局单例:跨区域持久(AreaScene 切区时不重置潮汐)。由 AreaScene.update 驱动。 */
export const tideClock = new TideClock();
