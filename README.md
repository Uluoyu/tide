# 潮汐镇 · Tidal Town

当前为 V3.0 规划的 **P0 工程骨架**。启动后进入一座可步行的小岛。靠近潮汐牌能看今天的两次低潮，打开面板时暂停计时。首日 09:20 进入低潮，11:00 开始涨潮，次日 02:00 自动跨日并保存。

![码头实拍](docs/harbor.png)

## 运行

- 本机已导出 Windows x64 版本，双击 `build/TidalTown.exe`。移动时保留同目录的 `TidalTown.pck`。构建产物不提交到 Git。
- 开发使用 Godot **4.8.stable.official.6b1d9928d Standard** 和同版本模板。用项目管理器导入根目录 `project.godot`，按 F6 运行主场景或 F5 运行项目。调试时存读档快捷键需让游戏窗口获得焦点。
- 若使用本机项目内的编辑器，运行 `.local/godot/Godot_v4.8-stable_win64.exe --editor --path .`。编辑器和模板均未加入版本控制。
- 界面使用系统中文字体，优先微软雅黑。其他系统需安装可用的中文字体，例如 Noto Sans CJK SC。

| 按键 | 操作 |
|---|---|
| WASD / 方向键 | 八方向移动 |
| E | 查看或收起潮汐牌，Esc 也可收起 |
| F5 / F9 | 手动存档 / 读取进度，新启动默认从第一天开始，按 F9 继续 |

存档在 `user://saves/slot_01.json`，Windows 默认对应 `%APPDATA%/Godot/app_userdata/潮汐镇/saves/`。保留三份轮换备份。主档损坏可从备份读取，下一次保存保留损坏副本。高版本主档拒绝覆盖。测试与截图使用独立的 `user://p0_tests/`。

## 一键验证

Python 3.12+，基础验证只依赖标准库。脚本先找环境变量 `GODOT` 指定的可执行文件，再查项目内的 Windows 控制台版和 PATH 中的 `godot`。使用项目内版本时，验证脚本将 Godot 数据目录隔离在 `.local/appdata`，从其中读取 `Godot/export_templates/4.8.stable/`。使用外部引擎时按默认位置安装模板。

```powershell
python tools/check.py
python tools/check.py --visual
python tools/check.py --windows
```

第一条适合无图形环境和 CI，执行配置校验、错误样例、Godot 导入、规则与实际主场景测试。`--visual` 需要桌面渲染，输出 `output/harbor.png`、`board.png`、`beach_low.png`。`--windows` 需要 Windows x64 导出模板，在 Windows 上另做短时无头启动。失败返回非零。受限 Windows 沙箱可能报告系统证书库不可读，脚本会打印该条诊断，离线检查不使用网络。

## 代码与资源

| 路径 | 职责 |
|---|---|
| `src/simulation/` | 状态快照、命令、时间推进和确定性回放，06:00 为第 0 分钟 |
| `src/time/` | 每日潮窗、固定首日与按天派生的潮汐随机流，窗口左闭右开 |
| `autoload/` | 主场景创建的会话对象、只读配置入口和存档 I/O。当前没有注册全局单例 |
| `scenes/main/` | 角色与相机画布、移动边界、交互、HUD 和持久化位置 |
| `data/` | 低潮配置和结构定义，校验脚本另检查相邻窗口的过渡时间 |
| `assets/` | 原创码头图、帧表、四向角色、来源清单和共享 Theme |
| `dev/`、`tests/` | 可复现的场景截图与原生测试，发布预设排除 |

素材已入库。需要重建时使用 Pillow 12.3.0 运行 `python tools/pixel_pipeline.py`，再执行验证。历史提交 `3f209e8` 的相对分钟、按天派生随机源、备份轮换设计保留。按新版命令模型重新实现，未沿用旧的信号驱动逻辑和低潮结束分钟判定。

当前采用 480×270 固定视口、整数缩放和 Compatibility，保证逻辑分辨率截图稳定。码头为单屏静态样板，低潮会更新 HUD，尚未改变岸线。完整日历月相、可采集海床、战斗、居民和五个视觉样板在后续阶段。详见[开发总文档](./《潮汐镇》完整游戏设计与开发总文档.md#sec-42)。
