import type { RegionId } from './ids';

// 潮汐镇 Tidewater — 通道 / 传送门类型

/** 通道开启条件。缺省 = 常通。 */
export type WarpGate = 'low-tide' | 'lighthouse';

/** 通道类型(影响表现与小地图图标)。 */
export type WarpKind = 'edge' | 'tide' | 'cave' | 'ferry';

export interface Rect {
  x: number;
  y: number;
  w: number;
  h: number;
}

/** 一个可触发的传送门(某区域内的一块区域 → 目标区域的落点)。 */
export interface Warp {
  rect: Rect; // 本区内的触发范围(瓦片)
  to: RegionId; // 目标区域
  entry: { x: number; y: number }; // 到达目标区域后的落点(瓦片)
  gate?: WarpGate; // 开启条件
  kind: WarpKind;
  label: string; // 通道名(小地图/提示用)
}
