# 异界：混沌回响 — Chaos Echo v0.2

俯视角 2D 卡通动作肉鸽（Godot 4.3）。全部美术由 Godot 绘图 API 程序化绘制，音效与背景音乐由 `tools/gen_sfx.py` 合成，无需外部素材包。

## v0.2 更新内容

**界面与反馈全面重做**
- 全新矢量字体、圆角卡通面板、统一配色：标题页 / 战斗 HUD / 暂停 / 强化选卡 / 结算五个界面全部重画。
- 反馈升级：伤害飘字、击退、受击震屏、顿帧、白闪、粒子、扩散圆环、雷链、屏幕受伤红晕，以及 18 个合成音效 + 循环 BGM（可在标题页右上角开关）。
- 卡通美术重绘：玩家（兜帽 + 披风 + 三把武器的可视化枪械）、小焰宠物、史莱姆 / 蝙蝠 / 术士 / 岩石巨人四种敌人 + 精英金冠，场景含草地、石阵、水池、睡莲、可破坏木箱与炸药桶。

**交互全面重做**
- 手机：左半屏任意位置按下即出现动态摇杆；右半屏按住拖动矄准并开火（不拖动时自动矄准最近的敌人）；右下四个大圆按钮：闪避（带冷却环）、混沌脉冲、换武器、元素切换。
- PC：WASD 移动、鼠标矄准、左键攻击（空格也可）、1/2/3 换武器、Q/Tab 换元素、E/Shift 闪避、R/F 脉冲、Esc/P 暂停。
- 暂停页 / 结算页 / 强化卡片均可直接点击或触屏点选；Android 返回键 = 暂停/返回。

**玩法与肉鸽成长**
- 5 波敌人 + 第 6 波 Boss「熔核巨人」：环形弹幕、二阶段矄准连射 + 熔岩落点预警 + 召唤史莱姆；冰霜攻击累积「冷却」可触发 2.8 秒虚弱（伤害 +50%）。
- 每清完一波三选一肉鸽强化，共 17 种（火力、射速、多重弹幕、穿透、爆裂、追踪、弹射闪电、火/冰/雷附魔、疾风、强健、生命汲取、幼龙成长、混沌核心、幸运星、冲刺冲击）。
- 元素反应：火焰灼烧、冰霜减速→冻结、雷电麻痹；融化 / 熄灭伤害加成；雷系子弹落入水池触发「水域导电」范围电击；炸药桶可连锁引爆、木箱有概率掉落回血心。

## 运行（桌面）

Godot 4.3，导入本目录 `project.godot`，按 F5。首次克隆后先运行 `bash tools/fetch_assets.sh` 生成图标 / 音效并下载字体。

## 运行（Android）

安装 `ChaosEcho_v0.2_arm64_debug.apk`（arm64-v8a，Android 5.0+，debug 签名）。

## 导出 APK

```bash
# 需要：Godot 4.3 + Android 导出模板 4.3.stable + Android SDK（build-tools 34）+ JDK 17
bash tools/fetch_assets.sh     # 图标 / 音效 / 字体
bash tools/gen_sfx.py  # 已包含在 fetch_assets.sh 中
godot --headless --path . --import
godot --headless --path . --export-debug "Android" build/ChaosEcho.apk
```

Android SDK / JDK / debug keystore 在编辑器设置 `export/android/*` 中配置；`project.godot` 已打开 `textures/vram_compression/import_etc2_astc`。包名 `com.jintao26.chaosecho`，仅 arm64-v8a。

## 开发自检

```bash
godot --path . --rendering-driver opengl3 -- --autotest=/tmp/shots --fixed-fps 60
```

会依次运行标题→战斗→暂停→强化选卡→Boss→胜利/失败流程并输出截图，仅开发使用。

## 结构

- `scenes/main.tscn` → `scripts/game.gd`：状态机、输入抽象层（触屏/键鼠）、战斗与波次逻辑
- `scripts/ground.gd`：静态场景绘制
- `scripts/world_view.gd`：角色 / 敌人 / Boss / 粒子等动态绘制
- `scripts/hud.gd`：标题、HUD、触屏控件、选卡、暂停、结算
- `scripts/audio.gd`：`Sfx` autoload，16 路轮询音效播放
- `tools/gen_sfx.py`、`tools/gen_icons.py`、`tools/fetch_assets.sh`：资源生成与下载
- `assets/fonts/ZCOOLKuaiLe-Regular.ttf`：站酷快乐体（SIL Open Font License 1.1，由 fetch_assets.sh 下载）

## 说明

单机垂直切片：随机地牢房间、多区域、多角色/宠物选择与局外成长尚未实现，完整设定见项目定位文档。
