import type { RegionId } from './ids';
import { Tile } from './tileset';
import type { Rect, Warp } from './warp';

// 潮汐镇 Tidewater — 区域地图(所有分区共享的类型与工具)
// 只描述"每格是什么地形";渲染成什么 tile、是否碰撞由 terrainToTile 决定。

export type Terrain =
  // 恒定
  | 'grass' | 'path' | 'sand' | 'plaza' | 'dock' | 'stairs' | 'plank_bridge'
  | 'rock' | 'cliff' | 'building' | 'lighthouse' | 'tree' | 'berry'
  | 'water' | 'deep' | 'fog' | 'pond' | 'cave_floor' | 'crystal'
  // 随潮汐切换
  | 'tidal_flat' | 'farm_plot' | 'seabed' | 'cave';

export type TerrainGrid = Terrain[][]; // [y][x]

export interface AreaMap {
  name: string;
  width: number;
  height: number;
  terrain: TerrainGrid;
  tidalCells: Array<{ x: number; y: number }>;
  warps: Warp[];
  playerSpawn: { x: number; y: number };
  shorePoint: { x: number; y: number }; // 涨潮把潮间带上的玩家冲回这里
  overlook?: Rect; // 观景区:踩上去俯瞰全镇(展开世界地图)。仅山顶等设置。
}

const TIDAL_TERRAINS = new Set<Terrain>(['tidal_flat', 'farm_plot', 'seabed', 'cave']);

export function isTidalTerrain(t: Terrain): boolean {
  return TIDAL_TERRAINS.has(t);
}

/** 地形 → tile 索引。exposed = 当前是否退潮露出。 */
export function terrainToTile(t: Terrain, exposed: boolean): number {
  switch (t) {
    case 'grass': return Tile.GRASS;
    case 'path': return Tile.PATH;
    case 'sand': return Tile.SAND;
    case 'plaza': return Tile.PLAZA;
    case 'dock': return Tile.DOCK;
    case 'stairs': return Tile.STAIRS;
    case 'plank_bridge': return Tile.PLANK_BRIDGE;
    case 'rock': return Tile.ROCK;
    case 'cliff': return Tile.CLIFF;
    case 'building': return Tile.BUILDING;
    case 'lighthouse': return Tile.LIGHTHOUSE;
    case 'tree': return Tile.TREE;
    case 'berry': return Tile.BERRY;
    case 'water': return Tile.WATER_MID;
    case 'deep': return Tile.WATER_DEEP;
    case 'fog': return Tile.FOG;
    case 'pond': return Tile.POND;
    case 'cave_floor': return Tile.CAVE_FLOOR;
    case 'crystal': return Tile.CRYSTAL;
    case 'tidal_flat': return exposed ? Tile.WET_FLAT : Tile.WATER_SHALLOW;
    case 'farm_plot': return exposed ? Tile.FARM_SOIL : Tile.WATER_SHALLOW;
    case 'seabed': return exposed ? Tile.SEABED : Tile.WATER_MID;
    case 'cave': return exposed ? Tile.CAVE : Tile.WATER_MID;
  }
}

// —— 网格构建助手 ——

export function createTerrain(width: number, height: number, base: Terrain): TerrainGrid {
  return Array.from({ length: height }, () => Array.from({ length: width }, () => base));
}

export function setTile(grid: TerrainGrid, x: number, y: number, t: Terrain): void {
  if (y >= 0 && y < grid.length && x >= 0 && x < grid[0].length) grid[y][x] = t;
}

export function fillRect(grid: TerrainGrid, t: Terrain, x0: number, y0: number, x1: number, y1: number): void {
  for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) setTile(grid, x, y, t);
}

export function stampPoints(grid: TerrainGrid, t: Terrain, pts: Array<[number, number]>): void {
  for (const [x, y] of pts) setTile(grid, x, y, t);
}

export function collectTidalCells(grid: TerrainGrid): Array<{ x: number; y: number }> {
  const out: Array<{ x: number; y: number }> = [];
  for (let y = 0; y < grid.length; y++)
    for (let x = 0; x < grid[0].length; x++) if (isTidalTerrain(grid[y][x])) out.push({ x, y });
  return out;
}

/** 在每个传送门位置打通开口(边界打洞 + 落点可达),按通道类型选地形。 */
export function carveWarpOpenings(grid: TerrainGrid, warps: Warp[], regionId: RegionId): void {
  for (const w of warps) {
    let t: Terrain = 'path';
    if (w.kind === 'tide') t = 'tidal_flat';
    else if (w.kind === 'cave') t = regionId === 'cave' ? 'cave_floor' : 'cave';
    else if (w.kind === 'ferry') t = 'dock';
    fillRect(grid, t, w.rect.x, w.rect.y, w.rect.x + w.rect.w - 1, w.rect.y + w.rect.h - 1);
  }
}
