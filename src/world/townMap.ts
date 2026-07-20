// 潮汐镇 Tidewater — 兼容垫片
// 里程碑 1 的单场景 townMap 已升级为分区系统(见 world/areaMap.ts + world/regions/*)。
// 此文件仅为向后兼容保留:重导出共享类型与镇中心 builder。
export * from './areaMap';
export { build as buildTown } from './regions/town';
