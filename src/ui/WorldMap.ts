import Phaser from 'phaser';
import { GAME_H, GAME_W } from '../core/constants';
import { type TidePhase } from '../core/eventBus';
import { worldState } from '../core/worldState';
import type { RegionId } from '../world/ids';
import { allPassages } from '../world/passages';
import { REGION_LIST, REGIONS } from '../world/regionGraph';

// 潮汐镇 Tidewater — 全屏世界地图(HUD 组件,按 M)
// 9 区节点 + 通道连线 + 当前高亮 + 已到访/未访 + 远岛上锁。设计文档见 map-design.md §四B。

const CARD_W = 128;
const CARD_H = 38;

function nodePos(col: number, row: number): { x: number; y: number } {
  // row 从 -1(山顶)到 4;整体下移以容纳山顶节点。
  return { x: 280 + col * 200, y: 92 + (row + 1) * 74 };
}

export class WorldMap {
  private scene: Phaser.Scene;
  private root: Phaser.GameObjects.Container;
  private currentId: RegionId = 'town';
  private phase: TidePhase = 'high';

  constructor(scene: Phaser.Scene) {
    this.scene = scene;
    this.root = scene.add.container(0, 0).setDepth(3000).setVisible(false);
  }

  get visible(): boolean {
    return this.root.visible;
  }

  setContext(currentId: RegionId, phase: TidePhase): void {
    this.currentId = currentId;
    this.phase = phase;
    if (this.root.visible) this.refresh();
  }

  toggle(): void {
    if (this.root.visible) this.hide();
    else this.show();
  }

  show(): void {
    this.root.setVisible(true);
    this.refresh();
  }

  hide(): void {
    this.root.setVisible(false);
  }

  private refresh(): void {
    this.root.removeAll(true);

    const bg = this.scene.add.graphics();
    bg.fillStyle(0x06121c, 0.9);
    bg.fillRect(0, 0, GAME_W, GAME_H);
    this.root.add(bg);

    const title = this.scene.add
      .text(GAME_W / 2, 32, '潮汐镇 · 世界地图', { fontFamily: 'monospace', fontSize: '20px', color: '#eaf2f5' })
      .setOrigin(0.5, 0.5);
    const hint = this.scene.add
      .text(GAME_W / 2, 54, '按 M / Esc 关闭', { fontFamily: 'monospace', fontSize: '11px', color: '#9fb3bd' })
      .setOrigin(0.5, 0.5);
    this.root.add([title, hint]);

    // 通道连线(在节点之下)
    const lines = this.scene.add.graphics();
    for (const p of allPassages()) {
      const a = REGIONS[p.from].worldPos;
      const b = REGIONS[p.to].worldPos;
      const pa = nodePos(a.col, a.row);
      const pb = nodePos(b.col, b.row);
      let color = 0x4a6b78;
      let width = 2;
      if (p.kind === 'tide') color = this.phase === 'low' ? 0xcbb277 : 0x3f8fb0;
      else if (p.kind === 'ferry') {
        color = worldState.lighthouseLit ? 0xcbb277 : 0x555b66;
        width = 1;
      }
      lines.lineStyle(width, color, 1);
      lines.lineBetween(pa.x, pa.y, pb.x, pb.y);
      if (p.kind === 'ferry' && !worldState.lighthouseLit) {
        const lock = this.scene.add
          .text((pa.x + pb.x) / 2, (pa.y + pb.y) / 2, '锁', { fontFamily: 'monospace', fontSize: '11px', color: '#9aa2ac' })
          .setOrigin(0.5, 0.5);
        this.root.add(lock);
      }
    }
    this.root.add(lines);

    // 节点卡片
    for (const meta of REGION_LIST) {
      const pos = nodePos(meta.worldPos.col, meta.worldPos.row);
      const isCurrent = meta.id === this.currentId;
      const isLocked = !!meta.locked;
      const isVisited = worldState.visited.has(meta.id);

      const card = this.scene.add.graphics();
      const fill = isLocked ? 0x22262e : isVisited ? 0x14384a : 0x102431;
      card.fillStyle(fill, 0.96);
      card.fillRoundedRect(pos.x - CARD_W / 2, pos.y - CARD_H / 2, CARD_W, CARD_H, 8);
      card.lineStyle(isCurrent ? 2 : 1, isCurrent ? 0xffe08a : 0x2a4a5c, 1);
      card.strokeRoundedRect(pos.x - CARD_W / 2, pos.y - CARD_H / 2, CARD_W, CARD_H, 8);
      this.root.add(card);

      const nameColor = isLocked ? '#8a929c' : isCurrent ? '#ffe08a' : '#eaf2f5';
      const name = this.scene.add
        .text(pos.x, pos.y, meta.name + (isLocked ? ' 🔒' : ''), {
          fontFamily: 'monospace',
          fontSize: '12px',
          color: nameColor,
        })
        .setOrigin(0.5, 0.5);
      this.root.add(name);
    }

    // 图例
    const legend = this.scene.add
      .text(GAME_W / 2, GAME_H - 34, '边路  ·  退潮门(潮汐变色)  ·  渡船(点亮灯塔解锁)  ·  黄框=当前', {
        fontFamily: 'monospace',
        fontSize: '11px',
        color: '#9fb3bd',
      })
      .setOrigin(0.5, 0.5);
    this.root.add(legend);
  }
}
