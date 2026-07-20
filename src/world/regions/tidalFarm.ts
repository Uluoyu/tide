import {
  type AreaMap,
  carveWarpOpenings,
  collectTidalCells,
  createTerrain,
  fillRect,
  stampPoints,
} from '../areaMap';
import { warpsForRegion } from '../passages';

// 潮间带海田 Tidal Farm — 经营核心。北岸有棚屋,中部潮汐养殖田(高潮淹没·低潮打理),
// 南侧"退潮门"通海床。东接镇中心。

export function build(): AreaMap {
  const width = 44;
  const height = 34;
  const g = createTerrain(width, height, 'grass');

  // 崖壁边界(南侧留潮间带开口)
  fillRect(g, 'cliff', 0, 0, width - 1, 0);
  fillRect(g, 'cliff', 0, 0, 0, height - 1);
  fillRect(g, 'cliff', width - 1, 0, width - 1, height - 1);

  // 工具棚
  fillRect(g, 'building', 5, 3, 9, 5);
  stampPoints(g, 'tree', [[36, 4], [3, 8], [38, 9]]);

  // 潮汐养殖田
  fillRect(g, 'farm_plot', 9, 11, 34, 23);

  // 南侧潮间带(退潮门所在)
  fillRect(g, 'tidal_flat', 1, 25, 42, height - 1);

  // 走道:横向(通东门)+ 纵向(下潮间带)
  fillRect(g, 'path', 1, 15, 42, 17);
  fillRect(g, 'path', 21, 6, 23, 24);

  const warps = warpsForRegion('tidalFarm');
  carveWarpOpenings(g, warps, 'tidalFarm');

  return {
    name: '潮间带海田',
    width,
    height,
    terrain: g,
    tidalCells: collectTidalCells(g),
    warps,
    playerSpawn: { x: 36, y: 16 },
    shorePoint: { x: 36, y: 8 },
  };
}
