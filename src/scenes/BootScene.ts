import Phaser from 'phaser';
import { generatePlayerTexture } from '../entities/Player';
import { generateTilesetTexture } from '../world/tileset';

// 潮汐镇 Tidewater — 引导场景
// 生成占位纹理(tileset + 玩家),随后进入区域场景(默认镇中心)。
// 接入真实素材时,这里改成 this.load.image(...) 预加载即可。

export class BootScene extends Phaser.Scene {
  constructor() {
    super('BootScene');
  }

  create(): void {
    generateTilesetTexture(this);
    generatePlayerTexture(this);
    this.scene.start('AreaScene', { region: 'town' });
  }
}
