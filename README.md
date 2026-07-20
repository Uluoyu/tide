# 潮汐镇 Tidewater

一座会随潮水呼吸的海边小镇。涨潮时经营生活,退潮时探索苏醒的海底世界。可以一个人静静地玩,可以和朋友手忙脚乱地玩,也可以和 AI 守望者「汐」一起玩。

> 完整设计见 [潮汐镇-设计文档.md](./潮汐镇-设计文档.md)。

## 当前进度:阶段 0 — 项目骨架

- Vite + TypeScript + Phaser 3 脚手架
- 一座「星露谷式」小镇地图:中央灯塔地标,十字主路把中心连到四周的海田、居民区、码头/海滩(占位纹理程序化生成,零外部素材即可运行)
- 可移动玩家(`WASD` / 方向键,分轴移动 + 瓦片碰撞,相机跟随)
- 潮汐时钟:`涨潮 → 退去中 → 退潮 → 涨回中` 循环 + 顶部 HUD 指示条;退潮时海床变亮提示可探索

**验收**:`npm run dev` 后浏览器里能走动,能看到潮汐来回切换。

## 运行

```bash
npm install
npm run dev      # 开发服务器(HMR)
npm run build    # 类型检查 + 生产构建
npm run preview  # 预览生产构建
```

## 目录结构

```
src/
  config.ts          全局常量:瓦片尺寸、画布、潮汐节奏、占位调色板
  main.ts            Phaser 游戏实例入口
  core/
    TideClock.ts     潮汐时钟(单机/联机共享的"时间真理")
  world/
    textures.ts      程序化占位贴图(后期换 Tiled 瓦片集 / itch.io 素材包)
    TownMap.ts        小镇地图:网格布局、碰撞层、装饰物、潮汐视觉
  entities/
    Player.ts        玩家实体:输入、移动、碰撞
  scenes/
    TownScene.ts     主场景,把以上模块串起来
  ui/
    TideHud.ts        潮汐 HUD(Phaser 绘制,固定在相机上)
```

## 关于美术素材

阶段 0 的所有贴图都由 `world/textures.ts` 用 Phaser Graphics 程序化生成,**不依赖任何外部图片**,保证 clone 下来即可运行。

后续会提供小镇的 AI 提示词生成图片,再转换成 UI 素材:替换 `textures.ts`(或改为 Tiled 瓦片集加载),其余代码无需改动即可切换到正式美术。
