import Phaser from 'phaser';

// 潮汐镇 Tidewater — 轻量事件总线
// core / 场景 / HUD 之间解耦通信。模块级单例。

export const bus = new Phaser.Events.EventEmitter();

/** 潮汐相位。设计文档 §12 TideClock.phase。 */
export type TidePhase = 'high' | 'ebbing' | 'low' | 'flooding';

/** 月相。 */
export type MoonPhase = 'new' | 'waxing' | 'full' | 'waning';

/** 潮汐时钟广播的快照。 */
export interface TideSnapshot {
  day: number;
  moonPhase: MoonPhase;
  phase: TidePhase;
  phaseProgress: number; // 0..1
  isSpringTide: boolean;
}

/** 切区广播。 */
export interface RegionChangedPayload {
  regionId: string;
}

/** HUD 浮层提示。 */
export interface ToastPayload {
  text: string;
}

export const TideEvents = {
  PHASE: 'tide:phase', // 相位切换一次(TideSnapshot)
  TICK: 'tide:tick', // 每帧刷新(TideSnapshot)
} as const;

export const WorldEvents = {
  REGION: 'region:changed', // 切区完成(RegionChangedPayload)
  TOAST: 'hud:toast', // 浮层提示(ToastPayload)
  OVERLOOK: 'hud:overlook', // 山顶俯瞰 → 展开世界地图(无载荷)
} as const;
