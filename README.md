# 异界：混沌回响 — Chaos Echo (Godot 4.3 Combat Demo)

俯视角 Roguelike 战斗原型。全部美术由 Godot 绘图 API 程序化绘制，无需素材包。
本仓库在原版 Demo 基础上补了 **Android 触屏适配** 与 **APK 导出配置**，同时保留键鼠操作。

## 运行（桌面）

1. Godot 4.3 或更新 4.x，Import 本目录的 `project.godot`。
2. 按 F5 运行。

操作：WASD 移动 · 鼠标瞄准 · 左键攻击（也可按住空格）· 1/2/3 换武器 · Q 换元素 · E 闪避 · R 混沌脉冲 · Enter 重开 · Esc 退出。

## 运行（Android）

触屏布局：左下方虚拟摇杆移动；右下「开火」按住连射（自动锁定最近的敌人或 Boss）；上方「闪避」「脉冲」；下方「换武器」「换元素」；游戏结束后点击屏幕中央的圆圈重新开始。

## 导出 APK

```bash
# 需要：Godot 4.3 + Android 导出模板（4.3.stable）+ Android SDK（build-tools 34）+ JDK 17
python3 tools/gen_icons.py            # 首次导出前生成启动图标
godot --headless --path . --export-debug "Android" build/ChaosEcho.apk
```

Android SDK 路径、JDK 路径、debug keystore 在编辑器设置 `export/android/*` 中配置；
`project.godot` 里已打开 `textures/vram_compression/import_etc2_astc`（Android 导出必需）。
`export_presets.cfg` 中包名为 `com.jintao26.chaosecho`，只导出 arm64-v8a。

## Demo 内容

俯视角战斗场景、三种武器（连发手枪 / 星火散射枪 / 雷鸣法杖）、四种元素模块（无属性 / 火焰 / 冰霜 / 雷电）、火焰幼龙宠物自动攻击、近战与远程敌人、炸药桶与导电水域的环境交互、击败 10 个敌人后出现的熔核巨人 Boss（两阶段攻击）、生命掉落、分数与战斗粒子。

## 说明

单机玩法原型，尚未实现联网、完整随机地牢与正式美术资产。移动端为触屏直玩版本，玩法与原版一致。
