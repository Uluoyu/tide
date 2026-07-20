import {
  type AreaMap,
  carveWarpOpenings,
  collectTidalCells,
  createTerrain,
  fillRect,
  stampPoints,
} from '../areaMap';
import { warpsForRegion } from '../passages';

// 灯塔崖 Lighthouse Point — 进度 / 剧情。废弃灯塔立于岩台,崖顶迷雾观测点(守望者「汐」苏醒处)。
// 西接镇中心,南经崖道到旧港。

export function build(): AreaMap {
  const width = 40;
  const height = 34;
  const g = createTerrain(width, height, 'grass');

  // 崖壁边界
  fillRect(g, 'cliff', 0, 0, width - 1, 0);
  fillRect(g, 'cliff', 0, height - 1, width - 1, height - 1);
  fillRect(g, 'cliff', 0, 0, 0, height - 1);
  fillRect(g, 'cliff', width - 1, 0, width - 1, height - 1);

  // 岩台 + 灯塔
  fillRect(g, 'rock', 15, 3, 24, 11);
  fillRect(g, 'lighthouse', 19, 5, 20, 7);

  // 崖顶迷雾观测(装饰)
  stampPoints(g, 'fog', [[6, 29], [9, 30], [30, 29], [33, 30], [4, 5], [35, 6]]);
  stampPoints(g, 'tree', [[7, 22], [32, 22]]);

  // 走道:横向(通西门)+ 纵向(下崖道到南门)
  fillRect(g, 'path', 1, 15, 22, 17);
  fillRect(g, 'path', 19, 12, 21, 33);

  const warps = warpsForRegion('lighthousePt');
  carveWarpOpenings(g, warps, 'lighthousePt');

  return {
    name: '灯塔崖',
    width,
    height,
    terrain: g,
    tidalCells: collectTidalCells(g),
    warps,
    playerSpawn: { x: 5, y: 17 },
    shorePoint: { x: 5, y: 20 },
  };
}
