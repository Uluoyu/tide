// 潮汐镇 Tidewater — 区域 id
// 放在叶子模块,避免 regionGraph ↔ passages ↔ regions 之间的循环依赖。

export type RegionId =
  | 'town' // 镇中心广场
  | 'northwood' // 北坡林居
  | 'tidalFarm' // 潮间带海田
  | 'lighthousePt' // 灯塔崖
  | 'beach' // 月牙海滩
  | 'harbor' // 旧港
  | 'seabed' // 退潮海床
  | 'cave' // 海蚀洞
  | 'summit' // 山顶(俯瞰全镇)
  | 'mistyIsle'; // 雾外远岛(锁)
