import type { RegionId } from './ids';
import type { Rect, Warp, WarpGate, WarpKind } from './warp';

// 潮汐镇 Tidewater — 通道中央表
// 所有分区连接**只在这里定义一次**,两端 rect/entry/gate 集中管理 → 互通性天然一致,不会漂移。
// 见 docs/map-design.md 第三节。坐标单位=瓦片。

interface PassageEnd {
  region: RegionId;
  rect: Rect; // 本端的触发范围
  entry: { x: number; y: number }; // 从对端过来时,在本区的落点
  gate?: WarpGate; // 从本端离开的开启条件(缺省常通)
}

interface Passage {
  kind: WarpKind;
  label: string;
  a: PassageEnd;
  b: PassageEnd;
}

const PASSAGES: Passage[] = [
  {
    kind: 'edge', label: '林间小路',
    a: { region: 'town', rect: { x: 20, y: 0, w: 4, h: 2 }, entry: { x: 22, y: 4 } },
    b: { region: 'northwood', rect: { x: 20, y: 30, w: 4, h: 2 }, entry: { x: 22, y: 27 } },
  },
  {
    kind: 'edge', label: '登山道',
    a: { region: 'northwood', rect: { x: 14, y: 0, w: 4, h: 2 }, entry: { x: 16, y: 4 } },
    b: { region: 'summit', rect: { x: 14, y: 32, w: 4, h: 2 }, entry: { x: 16, y: 30 } },
  },
  {
    kind: 'edge', label: '田间路',
    a: { region: 'town', rect: { x: 0, y: 14, w: 2, h: 4 }, entry: { x: 4, y: 16 } },
    b: { region: 'tidalFarm', rect: { x: 42, y: 15, w: 2, h: 4 }, entry: { x: 40, y: 17 } },
  },
  {
    kind: 'edge', label: '海崖栈道',
    a: { region: 'town', rect: { x: 42, y: 14, w: 2, h: 4 }, entry: { x: 40, y: 16 } },
    b: { region: 'lighthousePt', rect: { x: 0, y: 15, w: 2, h: 4 }, entry: { x: 4, y: 17 } },
  },
  {
    kind: 'edge', label: '石阶',
    a: { region: 'town', rect: { x: 20, y: 30, w: 4, h: 2 }, entry: { x: 22, y: 27 } },
    b: { region: 'beach', rect: { x: 22, y: 0, w: 4, h: 2 }, entry: { x: 24, y: 4 } },
  },
  {
    kind: 'edge', label: '沙桥',
    a: { region: 'beach', rect: { x: 46, y: 14, w: 2, h: 4 }, entry: { x: 44, y: 16 } },
    b: { region: 'harbor', rect: { x: 0, y: 14, w: 2, h: 4 }, entry: { x: 4, y: 16 } },
  },
  {
    kind: 'edge', label: '崖道',
    a: { region: 'lighthousePt', rect: { x: 18, y: 32, w: 4, h: 2 }, entry: { x: 20, y: 29 } },
    b: { region: 'harbor', rect: { x: 18, y: 0, w: 4, h: 2 }, entry: { x: 20, y: 4 } },
  },
  {
    kind: 'tide', label: '退潮门·滩',
    a: { region: 'beach', rect: { x: 22, y: 30, w: 4, h: 2 }, entry: { x: 24, y: 27 }, gate: 'low-tide' },
    b: { region: 'seabed', rect: { x: 24, y: 0, w: 4, h: 2 }, entry: { x: 26, y: 4 } },
  },
  {
    kind: 'tide', label: '退潮门·田',
    a: { region: 'tidalFarm', rect: { x: 20, y: 32, w: 4, h: 2 }, entry: { x: 22, y: 29 }, gate: 'low-tide' },
    b: { region: 'seabed', rect: { x: 10, y: 0, w: 4, h: 2 }, entry: { x: 12, y: 4 } },
  },
  {
    kind: 'cave', label: '洞口',
    a: { region: 'seabed', rect: { x: 38, y: 30, w: 3, h: 3 }, entry: { x: 39, y: 27 } },
    b: { region: 'cave', rect: { x: 18, y: 0, w: 4, h: 2 }, entry: { x: 20, y: 26 } },
  },
  {
    kind: 'ferry', label: '渡船',
    a: { region: 'harbor', rect: { x: 17, y: 30, w: 6, h: 2 }, entry: { x: 20, y: 27 }, gate: 'lighthouse' },
    b: { region: 'mistyIsle', rect: { x: 0, y: 0, w: 0, h: 0 }, entry: { x: 0, y: 0 } },
  },
];

/** 取某区域的所有传送门(从中央表推导,保证与邻区互通)。 */
export function warpsForRegion(id: RegionId): Warp[] {
  const warps: Warp[] = [];
  for (const p of PASSAGES) {
    if (p.a.region === id) {
      warps.push({ rect: p.a.rect, to: p.b.region, entry: p.b.entry, gate: p.a.gate, kind: p.kind, label: p.label });
    }
    if (p.b.region === id) {
      warps.push({ rect: p.b.rect, to: p.a.region, entry: p.a.entry, gate: p.b.gate, kind: p.kind, label: p.label });
    }
  }
  return warps;
}

/** 世界地图用:全部通道(去掉未建成的远岛端)。 */
export function allPassages(): Array<{ from: RegionId; to: RegionId; kind: WarpKind; gate?: WarpGate }> {
  return PASSAGES.map((p) => ({ from: p.a.region, to: p.b.region, kind: p.kind, gate: p.a.gate }));
}
