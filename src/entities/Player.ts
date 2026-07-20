import Phaser from 'phaser';
import { PLAYER_SPEED } from '../core/constants';

// 潮汐镇 Tidewater — 玩家
// 占位:一个暖色小人精灵。WASD / 方向键移动,对角线归一化,与实心 tile 碰撞。

export const PLAYER_TEXTURE = 'player';

export class Player extends Phaser.Physics.Arcade.Sprite {
  private cursors: Phaser.Types.Input.Keyboard.CursorKeys;
  private keys: Record<string, Phaser.Input.Keyboard.Key>;

  constructor(scene: Phaser.Scene, x: number, y: number) {
    super(scene, x, y, PLAYER_TEXTURE);
    scene.add.existing(this);
    scene.physics.add.existing(this);

    this.setCollideWorldBounds(true);
    this.setDepth(10);

    const body = this.body as Phaser.Physics.Arcade.Body;
    body.setSize(10, 9);
    body.setOffset(1, 7); // 脚部碰撞盒 → 视觉更贴地

    const kb = scene.input.keyboard!;
    this.cursors = kb.createCursorKeys();
    this.keys = kb.addKeys('W,A,S,D') as Record<string, Phaser.Input.Keyboard.Key>;
  }

  update(): void {
    const left = this.cursors.left.isDown || this.keys.A.isDown;
    const right = this.cursors.right.isDown || this.keys.D.isDown;
    const up = this.cursors.up.isDown || this.keys.W.isDown;
    const down = this.cursors.down.isDown || this.keys.S.isDown;

    let vx = (right ? 1 : 0) - (left ? 1 : 0);
    let vy = (down ? 1 : 0) - (up ? 1 : 0);
    if (vx !== 0 && vy !== 0) {
      const inv = 1 / Math.SQRT2; // 对角线不加速
      vx *= inv;
      vy *= inv;
    }
    this.setVelocity(vx * PLAYER_SPEED, vy * PLAYER_SPEED);
  }
}

/** 生成占位玩家纹理(12×16 暖色小人)。在 BootScene 调用一次。 */
export function generatePlayerTexture(scene: Phaser.Scene, key: string = PLAYER_TEXTURE): void {
  if (scene.textures.exists(key)) return;
  const tex = scene.textures.createCanvas(key, 12, 16);
  if (!tex) return;
  const ctx = tex.context;
  const rect = (x: number, y: number, w: number, h: number, c: string) => {
    ctx.fillStyle = c;
    ctx.fillRect(x, y, w, h);
  };
  // 影子
  rect(2, 14, 8, 2, 'rgba(0,0,0,0.25)');
  // 身体(外套)
  rect(2, 7, 8, 7, '#3b6ea5');
  // 头
  rect(3, 2, 6, 5, '#f0c9a0');
  // 头发
  rect(3, 1, 6, 2, '#5a3b2a');
  // 眼睛
  rect(4, 4, 1, 1, '#2a2a2a');
  rect(7, 4, 1, 1, '#2a2a2a');
  // 腿
  rect(3, 13, 2, 2, '#2c4a6a');
  rect(7, 13, 2, 2, '#2c4a6a');
  tex.refresh();
}
