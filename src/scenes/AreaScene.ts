import Phaser from 'phaser';
import { CAMERA_ZOOM, TILE, WARP_COOLDOWN_MS, WARP_FADE_MS } from '../core/constants';
import { bus, TideEvents, WorldEvents, type TideSnapshot } from '../core/eventBus';
import { tideClock } from '../core/TideClock';
import { worldState } from '../core/worldState';
import { type AreaMap, isTidalTerrain, terrainToTile } from '../world/areaMap';
import type { RegionId } from '../world/ids';
import { buildRegion } from '../world/regionGraph';
import { TILESET_KEY, WALKABLE_INDICES } from '../world/tileset';
import type { Rect, Warp } from '../world/warp';
import { Player } from '../entities/Player';

// 潮汐镇 Tidewater — 区域场景(承载所有分区)
// 单场景实例内切换区域:loadRegion 重建 tilemap/碰撞/传送门,玩家与潮汐时钟跨区持久。

interface AreaSceneData {
  region?: RegionId;
  entry?: { x: number; y: number };
}

export class AreaScene extends Phaser.Scene {
  currentRegionId: RegionId = 'town';
  currentAreaMap!: AreaMap;

  private tilemap?: Phaser.Tilemaps.Tilemap;
  private layer?: Phaser.Tilemaps.TilemapLayer;
  private player?: Player;
  private tileCollider?: Phaser.Physics.Arcade.Collider;
  private warpZones: Phaser.GameObjects.Zone[] = [];
  private warpColliders: Phaser.Physics.Arcade.Collider[] = [];
  private exposed = false;
  private transitioning = false;
  private warpReadyAt = 0;
  private lastToastAt = 0;
  private lastOverlookAt = 0;

  constructor() {
    super('AreaScene');
  }

  create(data: AreaSceneData): void {
    bus.on(TideEvents.PHASE, this.onPhase, this);
    this.events.once(Phaser.Scenes.Events.SHUTDOWN, () => bus.off(TideEvents.PHASE, this.onPhase, this));

    this.scene.launch('HudScene');
    this.loadRegion(data.region ?? 'town', data.entry);
  }

  // —— 区域加载 ——
  private loadRegion(id: RegionId, entry?: { x: number; y: number }): void {
    // 拆除上一区域
    this.warpColliders.forEach((c) => c.destroy());
    this.warpZones.forEach((z) => z.destroy());
    this.tileCollider?.destroy();
    this.layer?.destroy();
    this.tilemap?.destroy();
    this.warpColliders = [];
    this.warpZones = [];

    const area = buildRegion(id);
    this.currentRegionId = id;
    this.currentAreaMap = area;
    this.exposed = tideClock.phase === 'low';

    const worldW = area.width * TILE;
    const worldH = area.height * TILE;

    // tilemap(用局部变量,避免 this.layer 的 undefined 收窄问题)
    const tilemap = this.make.tilemap({ tileWidth: TILE, tileHeight: TILE, width: area.width, height: area.height });
    const tileset = tilemap.addTilesetImage(TILESET_KEY, TILESET_KEY, TILE, TILE, 0, 0)!;
    const layer = tilemap.createBlankLayer('ground', tileset)!;
    this.tilemap = tilemap;
    this.layer = layer;
    for (let y = 0; y < area.height; y++)
      for (let x = 0; x < area.width; x++) layer.putTileAt(terrainToTile(area.terrain[y][x], this.exposed), x, y);
    layer.setCollisionByExclusion(WALKABLE_INDICES, true);

    // 玩家(首次创建,之后复用重定位)
    const spawn = entry ?? area.playerSpawn;
    const px = spawn.x * TILE + TILE / 2;
    const py = spawn.y * TILE + TILE / 2;
    let player = this.player;
    if (!player) {
      player = new Player(this, px, py);
      this.player = player;
    } else {
      player.setPosition(px, py);
      player.setVelocity(0, 0);
    }
    this.tileCollider = this.physics.add.collider(player, layer);

    // 世界 / 镜头
    this.physics.world.setBounds(0, 0, worldW, worldH);
    const cam = this.cameras.main;
    cam.setBounds(0, 0, worldW, worldH);
    cam.setZoom(CAMERA_ZOOM);
    cam.startFollow(player, true, 0.14, 0.14);

    // 传送门
    for (const warp of area.warps) this.addWarpZone(warp, player);
    if (area.overlook) this.addOverlookZone(area.overlook, player);

    worldState.visited.add(id);
    bus.emit(WorldEvents.REGION, { regionId: id });

    this.warpReadyAt = this.time.now + WARP_COOLDOWN_MS;
    cam.fadeIn(WARP_FADE_MS, 6, 14, 22);
  }

  private addWarpZone(warp: Warp, player: Player): void {
    const w = warp.rect.w * TILE;
    const h = warp.rect.h * TILE;
    const cx = warp.rect.x * TILE + w / 2;
    const cy = warp.rect.y * TILE + h / 2;
    const zone = this.add.zone(cx, cy, w, h);
    this.physics.add.existing(zone, true);
    this.warpZones.push(zone);
    const col = this.physics.add.overlap(player, zone, () => this.tryWarp(warp));
    this.warpColliders.push(col);
  }

  private addOverlookZone(rect: Rect, player: Player): void {
    const w = rect.w * TILE;
    const h = rect.h * TILE;
    const zone = this.add.zone(rect.x * TILE + w / 2, rect.y * TILE + h / 2, w, h);
    this.physics.add.existing(zone, true);
    this.warpZones.push(zone);
    const col = this.physics.add.overlap(player, zone, () => this.tryOverlook());
    this.warpColliders.push(col);
  }

  private tryOverlook(): void {
    if (this.time.now - this.lastOverlookAt < 900) return;
    this.lastOverlookAt = this.time.now;
    bus.emit(WorldEvents.OVERLOOK);
    bus.emit(WorldEvents.TOAST, { text: '在山顶俯瞰潮汐镇' });
  }

  private tryWarp(warp: Warp): void {
    if (this.transitioning || this.time.now < this.warpReadyAt) return;

    if (warp.gate === 'low-tide' && tideClock.phase !== 'low') {
      this.toast(`${warp.label} · 退潮时才露出`);
      return;
    }
    if (warp.gate === 'lighthouse' && !worldState.lighthouseLit) {
      this.toast(`${warp.label} · 需先点亮灯塔`);
      return;
    }

    this.transitioning = true;
    const cam = this.cameras.main;
    cam.fadeOut(WARP_FADE_MS, 6, 14, 22);
    cam.once(Phaser.Cameras.Scene2D.Events.FADE_OUT_COMPLETE, () => {
      this.loadRegion(warp.to, warp.entry);
      this.transitioning = false;
    });
  }

  // —— 潮汐 ——
  private onPhase(s: TideSnapshot): void {
    this.exposed = s.phase === 'low';
    const inDeep = this.currentRegionId === 'seabed' || this.currentRegionId === 'cave';

    // 涨潮:把深海区玩家温柔冲回海滩(不死亡 — 设计红线①)
    if (s.phase !== 'low' && inDeep && !this.transitioning) {
      this.transitioning = true;
      bus.emit(WorldEvents.TOAST, { text: '潮水回来了 · 回到岸边' });
      const cam = this.cameras.main;
      cam.fadeOut(WARP_FADE_MS, 6, 14, 22);
      cam.once(Phaser.Cameras.Scene2D.Events.FADE_OUT_COMPLETE, () => {
        this.loadRegion('beach');
        this.transitioning = false;
      });
      return;
    }

    const layer = this.layer;
    const area = this.currentAreaMap;
    if (!layer) return;
    for (const c of area.tidalCells) layer.putTileAt(terrainToTile(area.terrain[c.y][c.x], this.exposed), c.x, c.y);
    layer.setCollisionByExclusion(WALKABLE_INDICES, true);

    // 站在潮间带上被涨潮淹没 → 冲回本区岸点
    const player = this.player;
    if (!this.exposed && player) {
      const tx = Math.floor(player.x / TILE);
      const ty = Math.floor(player.y / TILE);
      const t = area.terrain[ty]?.[tx];
      if (t && isTidalTerrain(t)) {
        const sp = area.shorePoint;
        player.setPosition(sp.x * TILE + TILE / 2, sp.y * TILE + TILE / 2);
        player.setVelocity(0, 0);
        this.cameras.main.flash(280, 120, 180, 200);
      }
    }
  }

  private toast(text: string): void {
    if (this.time.now - this.lastToastAt < 1200) return;
    this.lastToastAt = this.time.now;
    bus.emit(WorldEvents.TOAST, { text });
  }

  /** 供小地图读取玩家所在瓦片。 */
  getPlayerTile(): { x: number; y: number } {
    return { x: Math.floor((this.player?.x ?? 0) / TILE), y: Math.floor((this.player?.y ?? 0) / TILE) };
  }

  update(_time: number, delta: number): void {
    tideClock.update(delta);
    this.player?.update();
  }
}
