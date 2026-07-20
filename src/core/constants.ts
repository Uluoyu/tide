// 潮汐镇 Tidewater — 全局常量
// 占位阶段的调参入口;换真实素材/正式玩法时按需调整。

/** 单个瓦片边长(像素)。像素风 16×16。 */
export const TILE = 16;

/** 逻辑画布尺寸(Scale.FIT 基准);镜头再放大 CAMERA_ZOOM 倍。 */
export const GAME_W = 960;
export const GAME_H = 540;

/** 镜头放大倍数。 */
export const CAMERA_ZOOM = 2;

/** 玩家移动速度(像素/秒)。 */
export const PLAYER_SPEED = 96;

/**
 * 潮汐相位时长(毫秒)。设计文档 §2:涨潮 ~70% / 退潮 ~30%,每天两个退潮窗口。
 * 加速版:一个完整循环 ~62s,便于立刻看到涨退切换与"退潮门"开关。
 */
export const TIDE_DURATIONS = {
  high: 30_000,
  ebbing: 6_000,
  low: 20_000,
  flooding: 6_000,
} as const;

/** 一天含两个退潮窗口 → 两个潮汐循环记为一天。 */
export const CYCLES_PER_DAY = 2;

// —— 分区 / 通道 ——
/** 切区淡入淡出时长(ms)。 */
export const WARP_FADE_MS = 260;
/** 切区后忽略传送重叠的冷却(ms),避免落点又触发反向传送。 */
export const WARP_COOLDOWN_MS = 550;

// —— 小地图 / 世界地图 ——
export const MINIMAP = { w: 150, h: 116, pad: 10 } as const;
/** 键位。 */
export const KEY_MINIMAP = 'N';
export const KEY_WORLDMAP = 'M';
