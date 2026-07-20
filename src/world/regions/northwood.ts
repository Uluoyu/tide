import {
  type AreaMap,
  carveWarpOpenings,
  collectTidalCells,
  createTerrain,
  fillRect,
  stampPoints,
} from '../areaMap';
import { warpsForRegion } from '../passages';

// 北坡林居 Northwood — 居住 / 采集。树林、浆果、小池、NPC 小屋;南接镇中心。

export function build(): AreaMap {
  const width = 44;
  const height = 32;
  const g = createTerrain(width, height, 'grass');

  // 树林边界(南边留口通镇中心)
  fillRect(g, 'tree', 0, 0, width - 1, 1);
  fillRect(g, 'tree', 0, height - 1, width - 1, height - 1);
  fillRect(g, 'tree', 0, 0, 1, height - 1);
  fillRect(g, 'tree', width - 2, 0, width - 1, height - 1);

  // NPC 小屋 ×2
  fillRect(g, 'building', 8, 6, 12, 8);
  fillRect(g, 'building', 30, 7, 34, 9);

  // 小池塘
  fillRect(g, 'pond', 18, 5, 23, 8);

  // 林间树 / 浆果
  stampPoints(g, 'tree', [[6, 14], [10, 18], [34, 14], [37, 20], [15, 22], [28, 24], [8, 26]]);
  stampPoints(g, 'berry', [[13, 12], [26, 12], [16, 25], [33, 23], [5, 10]]);

  // 通往南口的小路
  fillRect(g, 'path', 21, 10, 23, 31);
  fillRect(g, 'path', 12, 16, 32, 17); // 横向林道
  fillRect(g, 'path', 15, 1, 17, 16); // 通北口(登山道 → 山顶)

  const warps = warpsForRegion('northwood');
  carveWarpOpenings(g, warps, 'northwood');

  return {
    name: '北坡林居',
    width,
    height,
    terrain: g,
    tidalCells: collectTidalCells(g),
    warps,
    playerSpawn: { x: 22, y: 22 },
    shorePoint: { x: 22, y: 22 },
  };
}
