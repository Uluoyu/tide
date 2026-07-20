import {
  type AreaMap,
  carveWarpOpenings,
  collectTidalCells,
  createTerrain,
  fillRect,
  stampPoints,
} from '../areaMap';
import { warpsForRegion } from '../passages';

// 退潮海床 Ebb Seabed — 探索(仅低潮开放)。露出的海床、发光晶点、古代残片、洞口。
// 只在退潮经"退潮门"进入;涨潮会被冲回海滩。

export function build(): AreaMap {
  const width = 52;
  const height = 36;
  const g = createTerrain(width, height, 'seabed');

  // 北缘为岸礁(留两处退潮门开口),其余三边深水
  fillRect(g, 'rock', 0, 0, width - 1, 0);
  fillRect(g, 'deep', 0, 1, 0, height - 1);
  fillRect(g, 'deep', width - 1, 1, width - 1, height - 1);
  fillRect(g, 'deep', 0, height - 1, width - 1, height - 1);

  // 恒为水的潮池(退潮也留一汪)
  fillRect(g, 'water', 26, 15, 32, 19);
  fillRect(g, 'water', 6, 24, 10, 27);

  // 礁石群
  stampPoints(g, 'rock', [[16, 8], [30, 10], [44, 14], [12, 20], [40, 24], [24, 27], [8, 31], [46, 30]]);
  // 发光晶点(残片/发光物的占位)
  stampPoints(g, 'crystal', [[20, 12], [34, 18], [46, 8], [14, 28], [36, 26]]);

  const warps = warpsForRegion('seabed');
  carveWarpOpenings(g, warps, 'seabed');

  return {
    name: '退潮海床',
    width,
    height,
    terrain: g,
    tidalCells: collectTidalCells(g),
    warps,
    playerSpawn: { x: 26, y: 4 },
    shorePoint: { x: 26, y: 4 },
  };
}
