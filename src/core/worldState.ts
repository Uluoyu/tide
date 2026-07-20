import type { RegionId } from '../world/ids';

// 潮汐镇 Tidewater — 全局世界状态(跨区持久,后续可并入存档)
// 单机优先;这里先做内存态,呼应设计文档"存种子/可复现"。

export const worldState = {
  /** 灯塔是否点亮 → 解锁旧港渡船通往远岛(设计文档 §3②)。 */
  lighthouseLit: false,
  /** 已到访过的区域(世界地图区分全彩/暗显)。 */
  visited: new Set<RegionId>(),
};
