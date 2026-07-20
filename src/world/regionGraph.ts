import type { AreaMap } from './areaMap';
import type { RegionId } from './ids';
import { build as buildBeach } from './regions/beach';
import { build as buildCave } from './regions/cave';
import { build as buildHarbor } from './regions/harbor';
import { build as buildLighthouse } from './regions/lighthousePt';
import { build as buildNorthwood } from './regions/northwood';
import { build as buildSeabed } from './regions/seabed';
import { build as buildSummit } from './regions/summit';
import { build as buildTidalFarm } from './regions/tidalFarm';
import { build as buildTown } from './regions/town';

// 潮汐镇 Tidewater — 区域注册表
// warp/小地图/世界地图的元数据唯一真源。worldPos 对应 docs/map-design.md 的世界坐标表。

export interface RegionMeta {
  id: RegionId;
  name: string;
  worldPos: { col: number; row: number }; // 世界地图排布
  build?: () => AreaMap; // 未建成的区域(远岛)无 build
  locked?: boolean;
}

export const REGIONS: Record<RegionId, RegionMeta> = {
  summit: { id: 'summit', name: '山顶', worldPos: { col: 1, row: -1 }, build: buildSummit },
  northwood: { id: 'northwood', name: '北坡林居', worldPos: { col: 1, row: 0 }, build: buildNorthwood },
  tidalFarm: { id: 'tidalFarm', name: '潮间带海田', worldPos: { col: 0, row: 1 }, build: buildTidalFarm },
  town: { id: 'town', name: '镇中心广场', worldPos: { col: 1, row: 1 }, build: buildTown },
  lighthousePt: { id: 'lighthousePt', name: '灯塔崖', worldPos: { col: 2, row: 1 }, build: buildLighthouse },
  beach: { id: 'beach', name: '月牙海滩', worldPos: { col: 1, row: 2 }, build: buildBeach },
  harbor: { id: 'harbor', name: '旧港', worldPos: { col: 2, row: 2 }, build: buildHarbor },
  seabed: { id: 'seabed', name: '退潮海床', worldPos: { col: 1, row: 3 }, build: buildSeabed },
  mistyIsle: { id: 'mistyIsle', name: '雾外远岛', worldPos: { col: 2, row: 3 }, locked: true },
  cave: { id: 'cave', name: '海蚀洞', worldPos: { col: 1, row: 4 }, build: buildCave },
};

export const REGION_LIST: RegionMeta[] = Object.values(REGIONS);

/** 构建某区域的地图(远岛未建成会抛错)。 */
export function buildRegion(id: RegionId): AreaMap {
  const meta = REGIONS[id];
  if (!meta.build) throw new Error(`区域 ${id} 尚未建成`);
  return meta.build();
}

export function regionName(id: RegionId): string {
  return REGIONS[id]?.name ?? id;
}
