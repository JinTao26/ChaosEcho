#!/usr/bin/env bash
# 准备生成型资源：启动图标、程序化音效 / BGM、中文字体（首次克隆或 CI 中运行）
set -e
cd "$(dirname "$0")/.."
python3 tools/gen_icons.py
python3 tools/gen_sfx.py
mkdir -p assets/fonts
if [ ! -f assets/fonts/ZCOOLKuaiLe-Regular.ttf ]; then
  curl -fsSL -o assets/fonts/ZCOOLKuaiLe-Regular.ttf \
    "https://github.com/google/fonts/raw/main/ofl/zcoolkuaile/ZCOOLKuaiLe-Regular.ttf" \
  || curl -fsSL -o assets/fonts/ZCOOLKuaiLe-Regular.ttf \
    "https://cdn.jsdelivr.net/gh/google/fonts@main/ofl/zcoolkuaile/ZCOOLKuaiLe-Regular.ttf"
fi
