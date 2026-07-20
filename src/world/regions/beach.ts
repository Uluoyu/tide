import {
  type AreaMap,
  carveWarpOpenings,
  collectTidalCells,
  createTerrain,
  fillRect,
  stampPoints,
} from '../areaMap';
import { warpsForRegion } from '../passages';

// 月牙海滩 Crescent Beach — 过渡枢纽。沙滩、潮池、漂流物;北接镇中心(石阶)、东接旧港(沙桥),
// 南侧"退潮门"通海床。

export function build(): AreaMap {
  const width = 48;
  const height = 32;
  const g = createTerrain(width, height, 'sand');

  // 崖壁边界(南侧留潮间带开口)
  fillRect(g, 'cliff', 0, 0, width - 1, 0);
  fillRect(g, 'cliff', 0, 0, 0, height - 1);
  fillRect(g, 'cliff', width - 1, 0, width - 1, height - 1);

  // 南侧潮间带(退潮门所在)
  fillRect(g, 'tidal_flat', 1, 26, width - 1, height - 1);

  // 潮池(恒为水,障碍)
  stampPoints(g, 'water', [[8, 20], [9, 20], [9, 21], [38, 22], [39, 22], [39, 23]]);
  // 礁石 / 漂流木
  stampPoints(g, 'rock', [[6, 8], [41, 10], [15, 22], [30, 23], [20, 12]]);

  const warps = warpsForRegion('beach');
  carveWarpOpenings(g, warps, 'beach');

  return {
    name: '月牙海滩',
    width,
    height,
    terrain: g,
    tidalCells: collectTidalCells(g),
    warps,
    playerSpawn: { x: 24, y: 10 },
    shorePoint: { x: 24, y: 10 }, // 涨潮从海床冲回岸的落点
  };
}
