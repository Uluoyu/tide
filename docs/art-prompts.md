# 潮汐镇 Tidewater — 统一 AI 出图提示词表

> 目标:一套**风格统一**的 16×16 像素风素材,能直接替换游戏里的占位色块。
> 本表**工具无关(通用可移植)**:主风格锚点 + 逐素材提示词 + 回填说明。
> 每条素材都标注了它在游戏里对应的 **tile 索引 / 素材 id**,出图后按索引机械替换即可,
> **地图数据(tile 索引)完全不用改**。索引定义见 `src/world/tileset.ts`。

---

## 0. 怎么用(三步)

1. 复制下面的 **① 主风格锚点**,作为每条提示词的**前缀**(保证全套同一风格)。
2. 接上 **⑥–⑩** 里某个素材的**主体描述**,生成图片。
3. 按 **⑪ 切图 & 回填** 把成图降采样到 16×16、限定到统一调色板、按索引导出,丢进 `public/assets/`。

> ⚠️ 现实提醒(呼应设计文档 §8):AI 出像素瓦片**接缝**和**风格统一**是最大难点。
> 务必:统一锚点 + 固定调色板 + 固定风格参考(`--sref`/种子)+ 出图后人工降采样和限色。
> 地形类一定要开"无缝平铺",并用 3×3 平铺自检。

---

## ① 主风格锚点(STYLE ANCHOR，所有提示词的前缀)

```
cozy coastal pixel art, 16x16 tile sprite, top-down orthographic view,
limited palette of soft teal, warm sand, muted sea-green and weathered wood,
clean readable silhouette, subtle dithering, hard pixel edges, NO anti-aliasing,
consistent soft light from top-left, gentle nautical storybook mood,
inspired by Stardew Valley but original, flat even lighting
```

- **地形 tile 追加**:`seamless tileable in all directions, fills the entire 16x16 frame, no outer border, no drop shadow`
- **道具 / 角色追加**:`single centered object, transparent background, crisp 1px outline, tiny sprite, no ground shadow bleeding outside the sprite`

### 通用负面约束(Negative / 不要)

```
no text, no watermark, no signature, no gradient banding, no blur, no glow bloom,
no 3D render, no photorealism, no isometric, no perspective distortion,
no large drop shadow, no realistic proportions
```

---

## ② 统一调色板(必须锁定 · 与 `src/world/tileset.ts` 一致)

出图后把所有素材**量化到这套色**,是"看起来是一套"的关键。

| 用途 | HEX | 用途 | HEX |
|------|-----|------|-----|
| 草地 grass | `#6f9e5e` | 湿沙(退潮) wet-flat | `#cbb277` |
| 泥路 path | `#b98a56` | 海床 seabed | `#4f8377` |
| 沙滩 sand | `#e6d29a` | 礁石 rock | `#7d7d86` |
| 浅水 water-shallow | `#79c2d0` | 建筑 building | `#9c5a3c` |
| 海水 water-mid | `#3f8fb0` | 木栈 dock | `#8a5a30` |
| 深水 water-deep | `#245b78` | 农田土 farm-soil | `#6f4e30` |
| 迷雾 fog | `#aebfc9` | 石板广场 plaza | `#c9c3b0` |
| 灯塔红 lighthouse | `#d95b52` | 洞口黑 cave | `#24242c` |
| **灯光暖黄(点缀)** | `#ffe08a` | **玩家外套(点缀)** | `#3b6ea5` |

---

## ③ 工具适配注记(通用提示词 → 各工具)

- **Midjourney**:结尾加 `--tile`(地形无缝)`--ar 1:1 --s 50`(降风格化);全套用同一 `--sref <url/seed>` 锁风格,角色用 `--cref` 锁形象。MJ 出不了真 16px → 出大图后在 Aseprite 里**降采样 + 限色**。
- **Stable Diffusion / ComfyUI**:挂像素风模型/LoRA;地形勾选 **Tiling**;`Euler a`、CFG≈6;固定 `seed` 跑整套保持一致;出图后降到 16×16 并量化到 ② 调色板。
- **自然语言类(GPT-image / Gemini / Nano-Banana)**:把 ① 锚点 + ② 调色板 HEX **直接贴进提示词**,要求"flat colors strictly from this palette, transparent background, looks like a 16×16 pixel grid";出图后同样人工降采样限色。

---

## ④ 目标产物一览(出图后要得到的文件)

| 文件 | 内容 | 尺寸 |
|------|------|------|
| `tiles.png` | 16 个地形 tile **按索引 0→15 横向排列**成一条 | 256×16 |
| `player.png` | 玩家 idle + 四向行走精灵表 | 见 ⑨ |
| `structures.png` / 单图 | 灯塔、民居、商店、码头、商船 | 多尺寸 |
| `props.png` | 作物链 + 漂流物 + 残片等 | 16×16 网格 |
| `characters.png` | NPC、汐 | 16×24 网格 |
| `ui.png` | 潮汐条、月相、背包框、对话框 | 见 ⑩ |

---

## ⑥ 地形 tiles(核心,先做这批)

> 全部 **16×16、无缝平铺、填满整格、无阴影**。括号是游戏里的 **tile 索引**,决定它在 `tiles.png` 里的**位置**。

| 索引 | id | 主体提示词(接在锚点后) |
|------|-----|--------------------------|
| 0 | grass | `lush cozy grass turf, a few darker grass blades, base color #6f9e5e` |
| 1 | path | `packed dirt walking path, scattered tiny pebbles, base #b98a56` |
| 2 | sand | `fine beach sand, faint speckles, base #e6d29a` |
| 3 | water_shallow | `shallow shore water over pale sand, light teal #79c2d0, tiny gentle ripples` |
| 4 | water_mid | `calm sea water, teal-blue #3f8fb0, soft wave highlights` |
| 5 | water_deep | `deep sea water, dark blue #245b78, faint swell` |
| 6 | wet_flat | `wet exposed tidal sand at low tide, damp #cbb277, thin water-sheen streaks` |
| 7 | seabed | `exposed seabed floor at low tide, murky sea-green #4f8377, pebbles and a tiny starfish` |
| 8 | rock | `coastal grey boulder rock, cracks and moss fleck, #7d7d86` |
| 9 | building | `cottage roof-and-wall block, warm brown #9c5a3c (占位;正式用 ⑦ 的整间房精灵)` |
| 10 | dock | `weathered wooden dock planks with visible seams, #8a5a30, tileable lengthwise` |
| 11 | farm_soil | `tilled dark farm soil with furrow rows, #6f4e30` |
| 12 | lighthouse | `top-down base of a red-white lighthouse (占位;正式用 ⑦ 的整座灯塔)` |
| 13 | cave | `dark cave mouth set in coastal rock, black opening #24242c, rocky rim` |
| 14 | fog | `soft misty fog band drifting over the sea, hazy pale #aebfc9, translucent` |
| 15 | plaza | `stone plaza cobbles with seams, warm grey #c9c3b0` |

**平铺自检**:每张地形图放进画布 3×3 平铺,不应看到明显接缝或重复亮点。

---

## ⑦ 建筑(独立精灵,透明底;可多格,渲染时压在地形上)

> 建筑用**整间精灵**比逐 tile 更好看;它们最终盖在草地/沙地 tile 上。

- **废弃灯塔(核心)** `id: lighthouse_off` — `abandoned stone lighthouse tower, chipped red-white stripes, dark unlit glass lantern room, cracked, moss, small door at base` · ~32×64 · 设计文档 §3② 修塔前。
- **点亮灯塔** `id: lighthouse_on` — 同上但 `bright warm lantern glow #ffe08a radiating from the glass room, clean stripes` · 同尺寸 · 修好点亮后。
- **玩家小屋** `id: house_player` — `small cozy coastal cottage, warm brown wood walls #9c5a3c, teal shingle roof, round window, driftwood trim` · ~48×48。
- **杂货店** `id: shop_general` — `village general store, wider facade, hanging shop sign (blank), awning, crates by the door` · ~64×48。
- **邻居屋 ×2** `id: house_npc_a / _b` — `coastal cottage, slightly different roof color (muted green / faded blue) within palette` · ~48×48。
- **码头灯柱/系缆桩** `id: dock_post` — `wooden mooring post with rope, small lantern` · 16×32。
- **来访商船** `id: merchant_boat` — `small wooden sailboat, patched sail, top-down, gentle wake` · ~48×32 · 设计文档 §3 每日小惊喜的商船。

---

## ⑧ 道具与作物(16×16 网格,透明底)

**海田作物链(设计文档 §12,每种给 3 个生长阶段 seed→sprout→mature)**

| id | 提示词主体 |
|----|-----------|
| crop_seagrape | `cluster of sea grapes (green caviar seaweed), tiny translucent green bubbles` |
| crop_pearl_oyster | `pearl oyster shell, ridged, faint iridescent sheen, a pearl when mature` |
| crop_glow_algae | `bioluminescent algae strands, soft cyan glow #79c2d0 when mature` |
| crop_dye_conch | `spiral dye conch shell, warm coral-to-purple hue` |
| crop_jellyfish | `small glowing moon jellyfish, translucent dome, soft #ffe08a inner light` |

**漂流物 / 采集物 / 主线**

- `prop_driftwood` 漂流木、`prop_buoy` 浮标、`prop_barrel` 木桶、`prop_seashell` 贝壳、`prop_starfish` 海星、
- `prop_drift_bottle` **漂流瓶**(`corked glass bottle with a tiny rolled letter inside`,§3 每日小惊喜)、
- `prop_shard` **古代残片**(`glowing carved ancient stone fragment, faint runes, soft cyan glow`,§3③ 苏醒的海底,主线核心)、
- `prop_cave_crystal` 洞穴晶簇。

---

## ⑨ 角色(精灵表,透明底)

- **玩家** `id: player` — `young islander in a blue coat #3b6ea5, warm skin #f0c9a0, brown hair` ·
  精灵表:idle(1 帧)+ 四向行走(每向 3–4 帧),**每帧 16×24**,统一底线对齐。
- **邻居 NPC ×2** `id: npc_fisher / npc_grocer` — `village fisher in oilskin / friendly grocer in apron`,16×24,风格与玩家一致。
- **灯塔守望者「汐」** `id: xi` — `ethereal lighthouse spirit girl, pale teal hair with faint glow #79c2d0, soft translucent edge, calm gentle expression`,16×24 · 设计文档 §5,唤醒灯塔时苏醒的 AI 伙伴;出图带**微弱自发光**但不夸张。

---

## ⑩ UI(界面外壳,像素或矢量皆可,风格从简)

- `ui_tide_bar` 潮汐倒计时条框(细长圆角,海蓝→暖沙渐变分段)· ~260×12。
- `ui_moon` 月相图标 4 个:新月 / 盈月 / 满月 / 亏月 · 各 16×16。
- `ui_slot` 背包格子框(木质圆角)· 16×16 可平铺。
- `ui_dialog` 对话框九宫格(木框 + 半透明深蓝底 `#0b1c2c`)· 九宫可拉伸。
- `ui_cursor` 手型/水滴光标 · 16×16。

---

## ⑪ 切图 & 回填(把成图变成游戏素材)

1. **地形 → `tiles.png`**:16 张地形按 **索引 0→15 从左到右** 拼成 **256×16** 一条(顺序即 ⑥ 表)。
   放到 `public/assets/tiles.png`,再把 `src/scenes/BootScene.ts` 里的
   `generateTilesetTexture(this)` 换成 `this.load.image('tiles', 'assets/tiles.png')`(移到 `preload`)。
   因为**索引不变**,`src/world/townMap.ts` 的地图数据一行都不用改。
2. **降采样**:AI 出的大图 → Aseprite/Photopea 缩到 16×16(**最近邻**)→ **限色到 ② 调色板** → 导出 PNG(道具/角色**透明底**)。
3. **精灵表**:玩家/NPC/汐 按 **16×24** 等距切帧;作物按 16×16 三阶段横排;命名 `id_row_col`。
4. **平铺验证**:地形图在编辑器里 3×3 平铺检查接缝;不过关就回 ① 补 `seamless tileable`、重出。
5. **建筑/道具**:单图或打包成图集(`props.png` / `structures.png`),后续在场景里作为 sprite 叠加在地形上(本里程碑用色块占位,叠加逻辑留到"换素材"阶段实现)。

---

## ⑫ 建议出图顺序(先解锁"整镇看起来对")

1. **⑥ 地形 16 张**(先让地图整体成立)→ 2. **⑦ 灯塔 + 3–4 间房 + 码头** → 3. **⑨ 玩家** →
4. **⑧ 作物链 + 漂流瓶 + 残片** → 5. **⑨ NPC + 汐** → 6. **⑩ UI**。

> 出完第 1 批(地形)就能立刻把 `tiles.png` 换进游戏,看到"整个潮汐镇"从色块变成像素画——
> 这也是验证"风格统一 / 接缝可控"的第一个检查点。
