# 潮汐镇 · Tidal Town

当前为 V3.0 规划的 **P1 可交互视觉样板**。从海风农场开始，数字键 1～5 或 Tab 切换场景，R 重置当前样板，0 返回保留了读写存档的 P0 码头。切换时重新布置样板，不会把浇水、拾贝或战斗结果写入码头存档。

![五个场景与战斗图对照](docs/p1.png)

## 运行

- Windows x64 本地构建位于 `build/TidalTown.exe`，双击运行。复制时带上同目录的 `TidalTown.pck`。构建产物不提交到 Git。
- 使用 **Godot 4.8.stable.official.6b1d9928d Standard** 和同版本导出模板。导入 `project.godot` 后按 F5 运行。可用本机 `.local/godot/Godot_v4.8-stable_win64.exe --editor --path .` 打开，编辑器和模板未加入版本控制。
- 系统字体优先使用微软雅黑。其他系统建议安装 Noto Sans CJK SC。

## 试玩路线

地表和矿洞用 WASD 或方向键移动，靠近目标按 E。时间和物品为固定的样板状态，仅浅滩随时间推进。

| 按键 | 场景 | 操作 |
|---|---|---|
| 1 | 清晨农场 | 从门前向右走到六株豆苗旁，按 E 浇水。绕到树后查看树冠遮挡 |
| 2 | 月牙浅滩 | 走向贝壳按 E 拾取。T 快进到涨潮，再按 T 每次推进 10 分钟，脚下被淹会自动回岸。高潮后按 T 重试 |
| 3 | 夜间灯塔街 | 在路灯旁按 E 和芸姨对话，E 或 Esc 收起。穿过屋后检查遮挡 |
| 4 | 山崖矿洞 | L 开关提灯，E 敲矿。向右靠近潮灵按 E 进入战斗，左侧梯子可回农场 |
| 5 | 战斗 | 左右键选招，E 出招，Q 投贝，F 切换 1× / 3×，空格跳过动画。C 更换伙伴，V 切换行走帧与战斗图，Esc 返回矿洞 |
| 0 | 原始码头 | E 查看潮汐牌，F5 保存、F9 读取。按 1～5 返回样板 |

**战斗对照**　按右键选第二招，按 E，等动画结束再按 Q。样板规定野生潮灵生命值不高于一半时捕获成功，便于重复比较画面。尚未接入正式概率判定、敌方回合、成长及跨场景库存。

码头存档在 `user://saves/slot_01.json`。Windows 默认对应 `%APPDATA%/Godot/app_userdata/潮汐镇/saves/`。轮换保留三份备份。测试使用 `user://p0_tests/`。

## 验证与素材重建

基础验证需要 Python 3.12+ 标准库。脚本依次查找 `GODOT` 环境变量、本机项目内的 Windows 控制台版、PATH 中的 `godot`。使用本机项目内引擎时，验证脚本在 `.local/appdata` 下隔离数据，从 `Godot/export_templates/4.8.stable/` 读取模板。使用外部引擎时按默认位置安装模板。

```powershell
python tools/check.py
python tools/check.py --visual --windows
```

第一条适用于无图形环境，执行数据、导入、规则、存档、可达性与交互检查。第二条使用桌面渲染输出 `output/` 截图，导出 Windows x64 包并在 Windows 上执行短时无头启动，也可独立使用其中一个参数。检查失败返回非零。受限 Windows 沙箱会报告证书库读取失败，脚本保留该条诊断，离线游戏功能无需联网。

素材已经入库。使用 Pillow 12.3.0 运行 `python tools/studies.py` 重建 P1 素材，`python tools/pixel_pipeline.py` 重建 P0 码头及共享角色。重建后再执行验证。参考 [美术样板与操作记录](assets/art-bible/README.md) 和 [完整开发计划](./《潮汐镇》完整游戏设计与开发总文档.md#sec-42)。

| 路径 | 职责 |
|---|---|
| `scenes/main/Showcase.tscn` | 默认入口，样板切换和重置 |
| `scenes/main/Main.tscn` | P0 码头及存档回归场景 |
| `scenes/world/`、`scenes/battle/` | 手工物件、行走边界、交互、临时战斗演示 |
| `scenes/ui/`、`assets/ui/` | 共享绘制、字体主题、光照着色器 |
| `src/time/`、`src/simulation/` | 水线、潮窗、时间推进、命令回放和存档状态 |
| `autoload/`、`data/` | 会话、存档 I/O 和配置。由场景实例化，当前未注册全局单例 |
| `dev/`、`tests/` | 截图与自动验证，发布包排除 |
