import Phaser from 'phaser';
import { GAME_H, GAME_W } from './core/constants';
import { BootScene } from './scenes/BootScene';
import { AreaScene } from './scenes/AreaScene';
import { HudScene } from './ui/HudScene';

// 潮汐镇 Tidewater — 入口
// Phaser 接管 #game 里的 <canvas>;像素风、FIT 缩放、Arcade 物理。
// 场景:Boot(生成占位纹理)→ AreaScene(承载所有分区)+ HudScene(HUD 叠加)。

const config: Phaser.Types.Core.GameConfig = {
  type: Phaser.AUTO,
  parent: 'game',
  backgroundColor: '#0b1c2c',
  pixelArt: true,
  roundPixels: true,
  scale: {
    mode: Phaser.Scale.FIT,
    autoCenter: Phaser.Scale.CENTER_BOTH,
    width: GAME_W,
    height: GAME_H,
  },
  physics: {
    default: 'arcade',
    arcade: { debug: false },
  },
  scene: [BootScene, AreaScene, HudScene],
};

// eslint-disable-next-line no-new
new Phaser.Game(config);
