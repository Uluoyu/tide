import Phaser from 'phaser';
import { TILE } from '../core/constants';

// 潮汐镇 Tidewater — 占位 tileset
// 地图 = 「tile 索引数据」+「tileset 贴图」两层。占位用程序化纯色贴图跑通;
// AI 出图后只换贴图(保持 16 格顺序),map 数据与索引不动。索引 ↔ docs/art-prompts.md。

/** tile 索引注册表(= tileset 贴图里从左到右的格子顺序)。 */
export const Tile = {
  GRASS: 0,
  PATH: 1,
  SAND: 2,
  WATER_SHALLOW: 3,
  WATER_MID: 4,
  WATER_DEEP: 5,
  WET_FLAT: 6,
  SEABED: 7,
  ROCK: 8,
  BUILDING: 9,
  DOCK: 10,
  FARM_SOIL: 11,
  LIGHTHOUSE: 12,
  CAVE: 13,
  FOG: 14,
  PLAZA: 15,
  // —— 分区扩充 ——
  STAIRS: 16,
  PLANK_BRIDGE: 17,
  CLIFF: 18,
  TREE: 19,
  BERRY: 20,
  POND: 21,
  CAVE_FLOOR: 22,
  CRYSTAL: 23,
} as const;

export type TileIndex = (typeof Tile)[keyof typeof Tile];

export const TILE_COUNT = 24;
export const TILESET_KEY = 'tiles';

/** 统一海边松弛调色板(与 docs/art-prompts.md 的 palette 一致)。 */
export const TILE_COLORS: Record<number, string> = {
  [Tile.GRASS]: '#6f9e5e',
  [Tile.PATH]: '#b98a56',
  [Tile.SAND]: '#e6d29a',
  [Tile.WATER_SHALLOW]: '#79c2d0',
  [Tile.WATER_MID]: '#3f8fb0',
  [Tile.WATER_DEEP]: '#245b78',
  [Tile.WET_FLAT]: '#cbb277',
  [Tile.SEABED]: '#4f8377',
  [Tile.ROCK]: '#7d7d86',
  [Tile.BUILDING]: '#9c5a3c',
  [Tile.DOCK]: '#8a5a30',
  [Tile.FARM_SOIL]: '#6f4e30',
  [Tile.LIGHTHOUSE]: '#d95b52',
  [Tile.CAVE]: '#24242c',
  [Tile.FOG]: '#aebfc9',
  [Tile.PLAZA]: '#c9c3b0',
  [Tile.STAIRS]: '#b0a48c',
  [Tile.PLANK_BRIDGE]: '#a9773f',
  [Tile.CLIFF]: '#5c5c66',
  [Tile.TREE]: '#3f6b3a',
  [Tile.BERRY]: '#6f9e5e',
  [Tile.POND]: '#4a86a8',
  [Tile.CAVE_FLOOR]: '#3a3540',
  [Tile.CRYSTAL]: '#8fd0d6',
};

/** 可行走的 tile 索引;其余一律参与碰撞。潮汐把潮间带/海床在两组间切换。 */
export const WALKABLE_INDICES: number[] = [
  Tile.GRASS,
  Tile.PATH,
  Tile.SAND,
  Tile.WET_FLAT,
  Tile.SEABED,
  Tile.DOCK,
  Tile.FARM_SOIL,
  Tile.CAVE,
  Tile.PLAZA,
  Tile.STAIRS,
  Tile.PLANK_BRIDGE,
  Tile.CAVE_FLOOR,
];

function shade(hex: string, amt: number): string {
  const n = parseInt(hex.slice(1), 16);
  const clamp = (c: number) => Math.max(0, Math.min(255, Math.round(c + amt * 255)));
  const r = clamp((n >> 16) & 255);
  const g = clamp((n >> 8) & 255);
  const b = clamp(n & 255);
  return `rgb(${r},${g},${b})`;
}

function drawDetail(ctx: CanvasRenderingContext2D, index: number, ox: number, color: string): void {
  const dark = shade(color, -0.16);
  const darker = shade(color, -0.28);
  const light = shade(color, 0.16);
  const px = (x: number, y: number, w: number, h: number, fill: string) => {
    ctx.fillStyle = fill;
    ctx.fillRect(ox + x, y, w, h);
  };

  switch (index) {
    case Tile.GRASS:
      px(3, 4, 1, 2, dark); px(9, 7, 1, 2, dark); px(12, 11, 1, 2, dark); px(6, 12, 1, 2, dark);
      break;
    case Tile.PATH:
      px(4, 5, 2, 1, dark); px(10, 9, 2, 1, dark); px(7, 12, 2, 1, dark);
      break;
    case Tile.SAND:
      px(4, 6, 1, 1, dark); px(11, 4, 1, 1, dark); px(8, 11, 1, 1, dark);
      break;
    case Tile.PLAZA:
      px(0, 8, 16, 1, dark); px(8, 0, 1, 8, dark); px(4, 9, 1, 7, dark); px(12, 9, 1, 7, dark);
      break;
    case Tile.WATER_SHALLOW:
    case Tile.WATER_MID:
    case Tile.WATER_DEEP:
    case Tile.POND:
      px(3, 5, 5, 1, light); px(9, 10, 4, 1, light);
      break;
    case Tile.WET_FLAT:
      px(2, 6, 6, 1, dark); px(9, 11, 5, 1, dark);
      break;
    case Tile.SEABED:
      px(4, 5, 2, 2, dark); px(10, 9, 2, 2, dark); px(7, 12, 1, 1, light);
      break;
    case Tile.ROCK:
      px(4, 5, 3, 3, darker); px(9, 9, 3, 2, darker); px(5, 11, 2, 1, light);
      break;
    case Tile.CLIFF:
      px(2, 3, 4, 5, darker); px(8, 6, 5, 6, darker); px(3, 12, 3, 2, dark); px(10, 2, 2, 2, dark);
      break;
    case Tile.BUILDING:
      px(1, 1, 14, 6, dark); px(6, 9, 4, 6, darker); px(2, 9, 2, 2, light); px(12, 9, 2, 2, light);
      break;
    case Tile.DOCK:
      px(0, 3, 16, 1, darker); px(0, 8, 16, 1, darker); px(0, 13, 16, 1, darker);
      break;
    case Tile.PLANK_BRIDGE:
      px(0, 2, 16, 1, darker); px(0, 8, 16, 1, darker); px(0, 14, 16, 1, darker);
      px(1, 0, 1, 16, dark); px(14, 0, 1, 16, dark); // 栏杆
      break;
    case Tile.STAIRS:
      px(0, 3, 16, 1, dark); px(0, 7, 16, 1, dark); px(0, 11, 16, 1, dark); px(0, 15, 16, 1, darker);
      break;
    case Tile.FARM_SOIL:
      px(3, 1, 1, 14, dark); px(8, 1, 1, 14, dark); px(13, 1, 1, 14, dark);
      break;
    case Tile.LIGHTHOUSE:
      px(3, 5, 10, 3, 'rgb(240,240,236)'); px(3, 11, 10, 3, 'rgb(240,240,236)'); px(5, 1, 6, 3, '#ffe08a');
      break;
    case Tile.CAVE:
      px(0, 0, 16, 16, shade('#7d7d86', -0.1)); px(3, 4, 10, 11, '#0e0e14');
      break;
    case Tile.CAVE_FLOOR:
      px(4, 5, 2, 2, light); px(10, 9, 2, 2, light); px(7, 12, 1, 1, dark);
      break;
    case Tile.CRYSTAL:
      px(0, 0, 16, 16, '#2b2b33'); px(6, 2, 3, 10, '#bfeef2'); px(4, 7, 8, 3, color); px(9, 5, 2, 7, light);
      break;
    case Tile.TREE:
      px(6, 12, 4, 4, '#5a3b2a'); // 树干
      px(3, 2, 10, 9, darker); px(4, 1, 8, 3, light); px(2, 6, 3, 3, dark); px(11, 6, 3, 3, dark);
      break;
    case Tile.BERRY:
      px(3, 4, 10, 9, dark); px(5, 6, 2, 2, '#d1495b'); px(9, 8, 2, 2, '#d1495b'); px(7, 11, 2, 2, '#d1495b');
      break;
    case Tile.FOG:
      px(2, 3, 4, 1, light); px(8, 7, 5, 1, light); px(4, 11, 6, 1, light);
      break;
  }
}

/** 生成占位 tileset 纹理:一条横向 TILE_COUNT 格的贴图(每格 16×16)。 */
export function generateTilesetTexture(scene: Phaser.Scene, key: string = TILESET_KEY): void {
  if (scene.textures.exists(key)) return;
  const tex = scene.textures.createCanvas(key, TILE_COUNT * TILE, TILE);
  if (!tex) return;
  const ctx = tex.context;

  for (let i = 0; i < TILE_COUNT; i++) {
    const ox = i * TILE;
    const color = TILE_COLORS[i] ?? '#ff00ff';
    ctx.fillStyle = color;
    ctx.fillRect(ox, 0, TILE, TILE);
    drawDetail(ctx, i, ox, color);
    ctx.fillStyle = shade(color, 0.1);
    ctx.fillRect(ox, 0, TILE, 1);
    ctx.fillRect(ox, 0, 1, TILE);
    ctx.fillStyle = shade(color, -0.14);
    ctx.fillRect(ox, TILE - 1, TILE, 1);
    ctx.fillRect(ox + TILE - 1, 0, 1, TILE);
  }

  tex.refresh();
}
