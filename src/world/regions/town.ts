import {
  type AreaMap,
  carveWarpOpenings,
  collectTidalCells,
  createTerrain,
  fillRect,
  setTile,
  stampPoints,
} from '../areaMap';
import { warpsForRegion } from '../passages';

// 镇中心广场 Town Square — 枢纽。四向路口通往 北坡 / 海田 / 灯塔 / 海滩。

export function build(): AreaMap {
  const width = 44;
  const height = 32;
  const g = createTerrain(width, height, 'grass');

  // 崖壁边界
  fillRect(g, 'cliff', 0, 0, width - 1, 0);
  fillRect(g, 'cliff', 0, height - 1, width - 1, height - 1);
  fillRect(g, 'cliff', 0, 0, 0, height - 1);
  fillRect(g, 'cliff', width - 1, 0, width - 1, height - 1);

  // 中央石板广场
  fillRect(g, 'plaza', 16, 12, 27, 19);
  setTile(g, 25, 13, 'pond'); // 水井

  // 建筑
  fillRect(g, 'building', 7, 7, 11, 9); // 玩家家
  fillRect(g, 'building', 30, 6, 35, 8); // 杂货铺
  fillRect(g, 'building', 31, 20, 35, 22); // 邻宅

  // 树 / 浆果点缀
  stampPoints(g, 'tree', [[5, 20], [9, 24], [37, 12], [38, 25], [13, 4], [4, 11]]);
  stampPoints(g, 'berry', [[6, 14], [36, 18]]);

  // 十字主干道(连到四个 warp 车道:纵 x21-23、横 y15-17)
  fillRect(g, 'path', 21, 1, 23, 30);
  fillRect(g, 'path', 1, 15, 42, 17);

  const warps = warpsForRegion('town');
  carveWarpOpenings(g, warps, 'town');

  return {
    name: '镇中心广场',
    width,
    height,
    terrain: g,
    tidalCells: collectTidalCells(g),
    warps,
    playerSpawn: { x: 22, y: 20 },
    shorePoint: { x: 22, y: 20 },
  };
}
