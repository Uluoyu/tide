import Phaser from 'phaser';
import { GAME_H, KEY_MINIMAP, KEY_WORLDMAP } from '../core/constants';
import {
  bus,
  TideEvents,
  WorldEvents,
  type RegionChangedPayload,
  type TidePhase,
  type TideSnapshot,
  type ToastPayload,
} from '../core/eventBus';
import { tideClock } from '../core/TideClock';
import type { RegionId } from '../world/ids';
import type { AreaScene } from '../scenes/AreaScene';
import { Minimap } from './Minimap';
import { TideIndicator } from './TideIndicator';
import { WorldMap } from './WorldMap';

// 潮汐镇 Tidewater — HUD 场景
// 装载潮汐指示器 + 角落小地图 + 全屏世界地图,并处理输入与浮层提示。

export class HudScene extends Phaser.Scene {
  private minimap!: Minimap;
  private worldMap!: WorldMap;
  private toastText!: Phaser.GameObjects.Text;
  private phase: TidePhase = 'high';

  constructor() {
    super('HudScene');
  }

  create(): void {
    this.phase = tideClock.phase;
    new TideIndicator(this);
    this.minimap = new Minimap(this);
    this.worldMap = new WorldMap(this);

    this.add.text(12, GAME_H - 22, 'WASD/方向键 移动 · N 小地图 · M 世界地图', {
      fontFamily: 'monospace',
      fontSize: '12px',
      color: '#7f97a3',
    });

    this.toastText = this.add
      .text(this.scale.width / 2, GAME_H - 60, '', {
        fontFamily: 'monospace',
        fontSize: '14px',
        color: '#ffe08a',
        backgroundColor: '#0b1c2ccc',
        padding: { x: 10, y: 5 },
      })
      .setOrigin(0.5, 0.5)
      .setAlpha(0)
      .setDepth(3500);

    const kb = this.input.keyboard!;
    kb.on(`keydown-${KEY_MINIMAP}`, () => this.minimap.toggle());
    kb.on(`keydown-${KEY_WORLDMAP}`, () => this.worldMap.toggle());
    kb.on('keydown-ESC', () => this.worldMap.hide());

    bus.on(TideEvents.TICK, this.onTick, this);
    bus.on(TideEvents.PHASE, this.onPhaseChange, this);
    bus.on(WorldEvents.REGION, this.onRegion, this);
    bus.on(WorldEvents.TOAST, this.onToast, this);
    bus.on(WorldEvents.OVERLOOK, this.onOverlook, this);
    this.events.once(Phaser.Scenes.Events.SHUTDOWN, () => {
      bus.off(TideEvents.TICK, this.onTick, this);
      bus.off(TideEvents.PHASE, this.onPhaseChange, this);
      bus.off(WorldEvents.REGION, this.onRegion, this);
      bus.off(WorldEvents.TOAST, this.onToast, this);
      bus.off(WorldEvents.OVERLOOK, this.onOverlook, this);
    });

    // 初次同步(HudScene 启动晚于 AreaScene 首次 loadRegion)
    const area = this.area();
    if (area?.currentAreaMap) {
      this.minimap.setRegion(area.currentAreaMap, this.phase === 'low');
      this.worldMap.setContext(area.currentRegionId, this.phase);
    }
  }

  private area(): AreaScene | undefined {
    return this.scene.get('AreaScene') as AreaScene | undefined;
  }

  private onTick(s: TideSnapshot): void {
    this.phase = s.phase;
  }

  private onPhaseChange(s: TideSnapshot): void {
    this.phase = s.phase;
    const area = this.area();
    if (area?.currentAreaMap) {
      this.minimap.setRegion(area.currentAreaMap, s.phase === 'low');
      this.worldMap.setContext(area.currentRegionId, s.phase);
    }
  }

  private onRegion(p: RegionChangedPayload): void {
    const area = this.area();
    if (area?.currentAreaMap) {
      this.minimap.setRegion(area.currentAreaMap, this.phase === 'low');
      this.worldMap.setContext(p.regionId as RegionId, this.phase);
    }
  }

  private onToast(p: ToastPayload): void {
    this.toastText.setText(p.text).setAlpha(1);
    this.tweens.killTweensOf(this.toastText);
    this.tweens.add({ targets: this.toastText, alpha: 0, delay: 1200, duration: 600 });
  }

  private onOverlook(): void {
    if (!this.worldMap.visible) this.worldMap.show();
  }

  update(): void {
    const area = this.area();
    if (area?.currentAreaMap) this.minimap.update(area.getPlayerTile(), this.phase);
  }
}
