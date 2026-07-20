import {
  type AreaMap,
  carveWarpOpenings,
  collectTidalCells,
  createTerrain,
  fillRect,
  stampPoints,
} from '../areaMap';
import { warpsForRegion } from '../passages';

// 山顶 Summit — 俯瞰全镇。经北坡登山道上山;南侧观景台踩上去即"俯瞰潮汐镇"(展开世界地图)。

export function build(): AreaMap {
  const width = 44;
  const height = 34;
  const g = createTerrain(width, height, 'grass');

  // 崖壁边界(南侧留登山道开口)
  fillRect(g, 'cliff', 0, 0, width - 1, 0);
  fillRect(g, 'cliff', 0, height - 1, width - 1, height - 1);
  fillRect(g, 'cliff', 0, 0, 0, height - 1);
  fillRect(g, 'cliff', width - 1, 0, width - 1, height - 1);

  // 峰顶岩台 + 冰晶
  fillRect(g, 'rock', 17, 4, 26, 10);
  stampPoints(g, 'crystal', [[20, 5], [23, 8], [21, 12], [3, 6], [40, 7]]);
  stampPoints(g, 'tree', [[5, 16], [38, 15], [8, 24], [36, 24], [6, 10]]);

  // 观景台(南缘平台)+ 上山小路
  fillRect(g, 'plaza', 12, 27, 33, 30);
  fillRect(g, 'path', 15, 24, 17, 33); // 登山道接观景台
  stampPoints(g, 'crystal', [[33, 27]]); // 观景望远镜(占位)

  const warps = warpsForRegion('summit');
  carveWarpOpenings(g, warps, 'summit');

  return {
    name: '山顶',
    width,
    height,
    terrain: g,
    tidalCells: collectTidalCells(g),
    warps,
    playerSpawn: { x: 16, y: 30 },
    shorePoint: { x: 16, y: 30 },
    overlook: { x: 27, y: 28, w: 6, h: 2 }, // 观景区 → 俯瞰全镇
  };
}
