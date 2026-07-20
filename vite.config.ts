import { defineConfig } from 'vite';

// 潮汐镇 Tidewater — Vite 配置
// 目标 es2020,适配 Phaser 3.90;开发服务器不自动打开浏览器。
export default defineConfig({
  server: {
    port: 5173,
    open: false,
  },
  build: {
    target: 'es2020',
    // Phaser 打包体积较大,提高警告阈值避免噪音
    chunkSizeWarningLimit: 2000,
  },
});
