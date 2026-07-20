import {
  type AreaMap,
  carveWarpOpenings,
  collectTidalCells,
  createTerrain,
  fillRect,
  stampPoints,
} from '../areaMap';
import { warpsForRegion } from '../passages';

// 旧港 Old Harbor — 门户。码头栈桥、系缆桩、来访商船;渡船口(锁,点亮灯塔后通远岛)。
// 西接海滩(沙桥),北经崖道到灯塔崖。

export function build(): AreaMap {
  const width = 40;
  const height = 32;
  const g = createTerrain(width, height, 'sand');

  // 崖壁边界(南侧留渡船口)
  fillRect(g, 'cliff', 0, 0, width - 1, 0);
  fillRect(g, 'cliff', 0, 0, 0, height - 1);
  fillRect(g, 'cliff', width - 1, 0, width - 1, height - 1);

  // 港湾水域
  fillRect(g, 'water', 3, 20, width - 4, 29);
  // 木栈码头(伸入港湾直到渡船口)
  fillRect(g, 'dock', 18, 10, 21, height - 1);
  // 港务小屋 + 桶
  fillRect(g, 'building', 5, 5, 9, 7);
  stampPoints(g, 'rock', [[11, 6], [13, 6], [30, 8]]);

  // 走道(西门 → 码头)
  fillRect(g, 'path', 1, 15, 18, 17);

  const warps = warpsForRegion('harbor');
  carveWarpOpenings(g, warps, 'harbor');

  return {
    name: '旧港',
    width,
    height,
    terrain: g,
    tidalCells: collectTidalCells(g),
    warps,
    playerSpawn: { x: 5, y: 16 },
    shorePoint: { x: 5, y: 16 },
  };
}
