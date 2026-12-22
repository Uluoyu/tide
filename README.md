# 潮汐镇 · Tidal Town

当前为 V3.0 规划的 **P2 · v0.1.0 完整的一天**。单机离线运行，主场景为 `Game.tscn`。从家门口出发，可以种田、赶海、制贝、下矿和捕捉，也可以提前睡觉。每天 06:00 开始，次日 02:00 强制结算。

![从标题到次日的实机画面](docs/p2.png)

## 运行

- Windows x64 本地构建位于 `build/TidalTown.exe`，双击运行。复制时带上同目录的 `TidalTown.pck`。构建产物不提交到 Git。
- 使用 **Godot 4.8.stable.official.6b1d9928d Standard** 和同版本导出模板。导入 `project.godot` 后按 F5 运行。可用本机 `.local/godot/Godot_v4.8-stable_win64.exe --editor --path .` 打开，编辑器和模板未加入版本控制。
- 系统字体优先使用微软雅黑。其他系统建议安装 Noto Sans CJK SC。

## 首日试玩

标题按 Enter 开始或继续。已有进度时，按 N 再确认可新开一局，下次保存时替换单档。移动用 WASD 或方向键，靠近目标按 E，工具自动匹配。玩到一半可以按 Esc 暂停，按 Q 再确认回标题。菜单及对话暂停计时。

1. **农场**　从门口向右走。靠近豆田按 E 翻土、播种、浇水。浇过水才会在跨日时成长，累计四天后收豆并留种。与芸姨对话按 E 听完，获得旧潮灵贝、潮泡、一次性结晶和配方。Esc 取消不会消耗回应。
2. **浅滩**　从农场南侧去海边。首日 09:20～11:00、16:40～18:20 低潮，在岸上按 T 可等到下一次低潮。每窗捡三枚贝壳，到岸上制贝台消耗三枚贝壳和一颗结晶制作两枚潮灵贝。回涨淹没脚下会送回岸边，每窗至多损失一个当日仍持有的贝壳。
3. **矿洞**　回农场向东。左侧回程梯附近有每日再生的结晶，另有两处铜矿。靠近右侧石砾仔按 E 挑战。没有清醒伙伴时仍可采矿。
4. **战斗**　左右选招，E 出招，Q 投贝，Esc 尝试逃跑，F 切速，空格跳过动画。回合补时一分钟。投贝前先用浪花削弱，注意剩余生命和捕获率。投贝失败后可以逃走补给。击倒或捕捉后当天不再刷新。伙伴倒下后自动由下一位清醒伙伴接替，队伍满六只时无法投贝。
5. **回家**　找芸姨听首捕回应，或直接进小屋，走到左边的床旁按 E 两次确认睡觉。次日保留尚未说完的回应。睡觉会治疗全队，全灭后可找芸姨给首发急救。丢光种子且没有在田作物时，也可向她领取一颗种子。

B 打开背包，Tab 在背包和队伍图鉴间切换。F5 在地表和屋内保存，矿洞与战斗中禁用。睡觉或昏倒时自动保存次日 06:00 的状态。正式存档位于 `user://day/slot_01.json`，Windows 默认目录为 `%APPDATA%/Godot/app_userdata/潮汐镇/day/`。轮换保留三份备份，版本 1 的码头存档在单独的 `user://saves/` 目录中，原入口仍可读取。

## 开发验证入口

在编辑器中运行 `scenes/main/Showcase.tscn` 可重访 [P1 五个临时样板](docs/p1.png)。数字键 1～5 或 Tab 切换，R 重置，0 返回 P0 码头。这些快捷键只在独立样板中有效。

真人计时试玩使用下列可选入口，世界种子为 42，独立存档。进入可移动状态后开始计时，包含菜单与对话时间，到结算面板出现为止。选择下一步意图后在 `output/playtests/` 写入本机 JSON，Esc 跳过记录。正式版不包含该入口。

~~~powershell
& ./.local/godot/Godot_v4.8-stable_win64_console.exe --path . --script res://dev/playtest.gd
~~~

## 验证与素材重建

基础验证需要 Python 3.12+ 标准库。脚本依次查找 `GODOT` 环境变量、本机项目内的 Windows 控制台版、PATH 中的 `godot`。使用本机项目内引擎时，验证脚本在 `.local/appdata` 下隔离数据，从 `Godot/export_templates/4.8.stable/` 读取模板。使用外部引擎时按默认位置安装模板。

```powershell
python tools/check.py
python tools/check.py --visual --windows
```

第一条适用于无图形环境，执行数据、导入、规则、存档、可达性与交互检查。第二条使用桌面渲染输出 `output/` 截图，导出 Windows x64 包并在 Windows 上执行短时无头启动，也可独立使用其中一个参数。检查失败返回非零。受限 Windows 沙箱会报告证书库读取失败，脚本保留该条诊断，离线游戏功能无需联网。

[P2 验收记录](docs/p2.md) 列出复现种子、测试范围和待验证项。素材已经入库。使用 Pillow 12.3.0 运行 `python tools/studies.py` 重建 P1 素材，运行 `python tools/day_art.py` 重建 P2 小屋与石砾仔，`python tools/pixel_pipeline.py` 重建 P0 码头及共享角色。重建后再执行验证。参考 [美术样板与操作记录](assets/art-bible/README.md) 和 [完整开发计划](./《潮汐镇》完整游戏设计与开发总文档.md#sec-42)。

| 路径 | 职责 |
|---|---|
| `scenes/main/Game.tscn` | 正式入口、单档、场景、交互与跨日保存 |
| `scenes/main/Showcase.tscn` | P1 样板切换和重置 |
| `scenes/main/Main.tscn` | P0 码头及存档回归场景 |
| `scenes/world/`、`scenes/battle/` | 地图绘制、行走边界、交互、战斗表现与样板 |
| `scenes/ui/`、`assets/ui/` | 共享绘制、字体主题、光照着色器 |
| `src/time/`、`src/simulation/` | 水线、潮窗、时间推进、命令回放和存档状态 |
| `autoload/`、`data/` | 会话、存档 I/O 和配置。由场景实例化，当前未注册全局单例 |
| `dev/`、`tests/` | 截图与自动验证，发布包排除 |
