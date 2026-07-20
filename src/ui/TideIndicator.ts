import Phaser from 'phaser';
import { GAME_W } from '../core/constants';
import { bus, TideEvents, type MoonPhase, type TidePhase, type TideSnapshot } from '../core/eventBus';

// 潮汐镇 Tidewater — 潮汐指示器(HUD 组件,由 HudScene 装载)
// 设计文档 §2:柔和的潮汐指示器 + 倒计时。

const PHASE_LABEL: Record<TidePhase, string> = { high: '涨潮', ebbing: '退去中', low: '退潮', flooding: '涨回中' };
const PHASE_HINT: Record<TidePhase, string> = {
  high: '地面生活 · 打理小镇',
  ebbing: '潮水正在退去…',
  low: '海床开放 · 下海探索',
  flooding: '潮水回来了 · 该回岸了',
};
const PHASE_COLOR: Record<TidePhase, number> = { high: 0x3f8fb0, ebbing: 0x5aa0a8, low: 0xcbb277, flooding: 0xd98a5b };
const MOON_LABEL: Record<MoonPhase, string> = { new: '新月', waxing: '盈月', full: '满月', waning: '亏月' };

const BAR_W = 260;
const BAR_H = 10;

export class TideIndicator {
  private bar: Phaser.GameObjects.Graphics;
  private dayText: Phaser.GameObjects.Text;
  private phaseText: Phaser.GameObjects.Text;
  private hintText: Phaser.GameObjects.Text;
  private barX: number;
  private barY = 60;

  constructor(scene: Phaser.Scene) {
    const cx = GAME_W / 2;
    this.barX = cx - BAR_W / 2;

    const panel = scene.add.graphics();
    panel.fillStyle(0x0b1c2c, 0.55);
    panel.fillRoundedRect(cx - 170, 8, 340, 74, 10);

    const base = { fontFamily: 'monospace', color: '#eaf2f5' } as const;
    this.dayText = scene.add.text(cx, 18, '', { ...base, fontSize: '15px' }).setOrigin(0.5, 0);
    this.phaseText = scene.add.text(cx, 36, '', { ...base, fontSize: '13px', color: '#bfe0e8' }).setOrigin(0.5, 0);
    this.hintText = scene.add.text(cx, 74, '', { ...base, fontSize: '11px', color: '#9fb3bd' }).setOrigin(0.5, 0);
    this.bar = scene.add.graphics();

    bus.on(TideEvents.TICK, this.onTick, this);
    scene.events.once(Phaser.Scenes.Events.SHUTDOWN, () => bus.off(TideEvents.TICK, this.onTick, this));
  }

  private onTick(s: TideSnapshot): void {
    this.dayText.setText(`第 ${s.day} 天 · ${MOON_LABEL[s.moonPhase]}${s.isSpringTide ? ' · 大潮' : ''}`);
    this.phaseText.setText(PHASE_LABEL[s.phase]);
    this.hintText.setText(PHASE_HINT[s.phase]);

    this.bar.clear();
    this.bar.fillStyle(0x123243, 1);
    this.bar.fillRoundedRect(this.barX, this.barY, BAR_W, BAR_H, 5);
    const w = Math.max(2, Math.round(BAR_W * s.phaseProgress));
    this.bar.fillStyle(PHASE_COLOR[s.phase], 1);
    this.bar.fillRoundedRect(this.barX, this.barY, w, BAR_H, 5);
    this.bar.lineStyle(1, 0x2a4a5c, 1);
    this.bar.strokeRoundedRect(this.barX, this.barY, BAR_W, BAR_H, 5);
  }
}
