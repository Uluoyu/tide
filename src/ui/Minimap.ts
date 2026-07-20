import Phaser from 'phaser';
import { GAME_W, MINIMAP } from '../core/constants';
import { type TidePhase } from '../core/eventBus';
import { worldState } from '../core/worldState';
import { type AreaMap, terrainToTile } from '../world/areaMap';
import { regionName } from '../world/regionGraph';
import { TILE_COLORS } from '../world/tileset';

// 潮汐镇 Tidewater — 角落小地图(HUD 组件)
// 当前区域轮廓 + 玩家点 + 出口标记(退潮门随潮汐变色 / 渡船上锁)。设计文档见 map-design.md §四A。

function hexToNum(hex: string): number {
  return parseInt(hex.slice(1), 16);
}

export class Minimap {
  private scene: Phaser.Scene;
  private root: Phaser.GameObjects.Container;
  private schematic: Phaser.GameObjects.Graphics;
  private dynamic: Phaser.GameObjects.Graphics;
  private title: Phaser.GameObjects.Text;
  private exitTexts: Phaser.GameObjects.Text[] = [];

  private area?: AreaMap;
  private ox = 0;
  private oy = 0;
  private scale = 1;

  private readonly panelX = GAME_W - MINIMAP.w - MINIMAP.pad;
  private readonly panelY = MINIMAP.pad;
  private readonly cx0 = GAME_W - MINIMAP.w - MINIMAP.pad + 6;
  private readonly cy0 = MINIMAP.pad + 18;
  private readonly cw = MINIMAP.w - 12;
  private readonly ch = MINIMAP.h - 24;

  constructor(scene: Phaser.Scene) {
    this.scene = scene;
    this.root = scene.add.container(0, 0).setDepth(1000);

    const panel = scene.add.graphics();
    panel.fillStyle(0x0b1c2c, 0.62);
    panel.fillRoundedRect(this.panelX, this.panelY, MINIMAP.w, MINIMAP.h, 8);
    panel.lineStyle(1, 0x2a4a5c, 1);
    panel.strokeRoundedRect(this.panelX, this.panelY, MINIMAP.w, MINIMAP.h, 8);

    this.title = scene.add.text(this.panelX + 8, this.panelY + 4, '', {
      fontFamily: 'monospace',
      fontSize: '11px',
      color: '#bfe0e8',
    });
    this.schematic = scene.add.graphics();
    this.dynamic = scene.add.graphics();

    this.root.add([panel, this.title, this.schematic, this.dynamic]);
  }

  setRegion(area: AreaMap, exposed: boolean): void {
    this.area = area;
    this.title.setText(`小地图 · ${area.name}`);

    this.scale = Math.min(this.cw / area.width, this.ch / area.height);
    const mapW = area.width * this.scale;
    const mapH = area.height * this.scale;
    this.ox = this.cx0 + (this.cw - mapW) / 2;
    this.oy = this.cy0 + (this.ch - mapH) / 2;

    // 地形轮廓
    this.schematic.clear();
    const s = Math.ceil(this.scale);
    for (let y = 0; y < area.height; y++) {
      for (let x = 0; x < area.width; x++) {
        const color = TILE_COLORS[terrainToTile(area.terrain[y][x], exposed)] ?? '#000000';
        this.schematic.fillStyle(hexToNum(color), 1);
        this.schematic.fillRect(this.ox + x * this.scale, this.oy + y * this.scale, s, s);
      }
    }

    // 出口名(邻区)
    this.exitTexts.forEach((t) => t.destroy());
    this.exitTexts = [];
    for (const w of area.warps) {
      const mx = this.ox + (w.rect.x + w.rect.w / 2) * this.scale;
      const my = this.oy + (w.rect.y + w.rect.h / 2) * this.scale;
      const label = w.to === 'mistyIsle' ? '远岛' : regionName(w.to);
      const txt = this.scene.add
        .text(Phaser.Math.Clamp(mx, this.panelX + 4, this.panelX + MINIMAP.w - 28), Phaser.Math.Clamp(my - 5, this.panelY + 16, this.panelY + MINIMAP.h - 12), label, {
          fontFamily: 'monospace',
          fontSize: '9px',
          color: '#dce8ec',
        })
        .setOrigin(0.5, 0.5);
      this.exitTexts.push(txt);
      this.root.add(txt);
    }
  }

  update(playerTile: { x: number; y: number }, phase: TidePhase): void {
    if (!this.area) return;
    this.dynamic.clear();

    // 出口标记
    for (const w of this.area.warps) {
      const mx = this.ox + (w.rect.x + w.rect.w / 2) * this.scale;
      const my = this.oy + (w.rect.y + w.rect.h / 2) * this.scale;
      let color = 0xffffff;
      if (w.kind === 'tide') color = phase === 'low' ? 0xffe08a : 0x3f8fb0;
      else if (w.kind === 'ferry') color = worldState.lighthouseLit ? 0xffe08a : 0x6b7280;
      this.dynamic.fillStyle(color, 1);
      this.dynamic.fillCircle(mx, my, 3);
      this.dynamic.lineStyle(1, 0x0b1c2c, 0.8);
      this.dynamic.strokeCircle(mx, my, 3);
    }

    // 玩家点
    const px = this.ox + (playerTile.x + 0.5) * this.scale;
    const py = this.oy + (playerTile.y + 0.5) * this.scale;
    this.dynamic.fillStyle(0xff5a5a, 1);
    this.dynamic.fillCircle(px, py, 2.6);
    this.dynamic.lineStyle(1, 0xffffff, 0.9);
    this.dynamic.strokeCircle(px, py, 2.6);
  }

  toggle(): void {
    this.root.setVisible(!this.root.visible);
  }
}
