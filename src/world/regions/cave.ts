import {
  type AreaMap,
  carveWarpOpenings,
  collectTidalCells,
  createTerrain,
  fillRect,
  stampPoints,
} from '../areaMap';
import { warpsForRegion } from '../passages';

// 海蚀洞 Tide Cave — 迷你地牢。晶簇、深层残片、主线碎片。经海床洞口进入(受潮汐约束)。

export function build(): AreaMap {
  const width = 40;
  const height = 30;
  const g = createTerrain(width, height, 'cave_floor');

  // 岩壁边界
  fillRect(g, 'cliff', 0, 0, width - 1, 0);
  fillRect(g, 'cliff', 0, height - 1, width - 1, height - 1);
  fillRect(g, 'cliff', 0, 0, 0, height - 1);
  fillRect(g, 'cliff', width - 1, 0, width - 1, height - 1);

  // 地下水潭
  fillRect(g, 'water', 16, 10, 22, 14);

  // 岩柱 + 晶簇
  stampPoints(g, 'rock', [[14, 6], [26, 6], [12, 16], [28, 16], [20, 24]]);
  stampPoints(g, 'crystal', [[8, 8], [9, 8], [30, 10], [31, 10], [16, 20], [24, 22], [6, 24], [33, 22]]);

  const warps = warpsForRegion('cave');
  carveWarpOpenings(g, warps, 'cave');

  return {
    name: '海蚀洞',
    width,
    height,
    terrain: g,
    tidalCells: collectTidalCells(g),
    warps,
    playerSpawn: { x: 20, y: 26 },
    shorePoint: { x: 20, y: 26 },
  };
}
