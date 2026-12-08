#!/bin/bash
# omarchy-eyecare installer · 大字护眼工具 安装
#
#   curl -fsSL https://raw.githubusercontent.com/Freecode100Year/omarchy-eyecare/main/install.sh | bash
#   curl -fsSL https://gitlab.com/sj9292008133/omarchy-eyecare/-/raw/main/install.sh | bash
#
# Installs into ~/.local/share/omarchy-eyecare, links ~/.local/bin/eyecare, copies the
# three eyecare themes to ~/.config/omarchy/themes/ and adds the shortcuts
# (SUPER + ALT + E menu, SUPER + ALT + BACKSPACE reset, SUPER + ALT + Z zoom,
# SUPER + mouse wheel screen scaling — `eyecare wheel off` gives the wheel back to Omarchy).
# Nothing in your own ~/.config/hypr files is edited. Remove with: eyecare uninstall
set -euo pipefail

REPO="https://github.com/Freecode100Year/omarchy-eyecare.git"
REPO_GITLAB="https://gitlab.com/sj9292008133/omarchy-eyecare.git"
APP_DIR="$HOME/.local/share/omarchy-eyecare"
TOGGLES="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy/toggles/hypr"
THEMES_DIR="$HOME/.config/omarchy/themes"

say() { printf '\e[32m==>\e[0m %s\n' "$*"; }
fail() { printf '\e[31m错误 Error:\e[0m %s\n' "$*" >&2; exit 1; }

command -v omarchy-theme-set >/dev/null || fail "这台电脑不是 Omarchy（没有找到 omarchy-theme-set）· this is not Omarchy"
command -v git >/dev/null || fail "需要 git · git is required"
# Omarchy 4.6 loads ~/.local/state/omarchy/toggles/hypr/*.lua; older versions
# would silently ignore the shortcuts and cursor/filter/night settings this
# tool writes there.
omarchy_path="${OMARCHY_PATH:-/usr/share/omarchy}"
[[ -f $omarchy_path/default/hypr/toggles.lua ]] ||
  fail "需要 Omarchy 4.6 或更新版本 · Omarchy 4.6+ is required (no Lua toggle config found)"

# Use the checkout this script sits in, or fetch / update the copy in ~/.local/share.
src="$(cd -- "$(dirname -- "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd)" || src=""
if [[ -n $src && -f $src/bin/eyecare && $src != "$APP_DIR" ]]; then
  say "从本地目录安装 Installing from $src"
  mkdir -p "$APP_DIR"
  cp -a "$src/." "$APP_DIR/"
elif [[ -d $APP_DIR/.git ]]; then
  say "更新 Updating $APP_DIR"
  git -C "$APP_DIR" pull -q --ff-only 2>/dev/null ||
    git -C "$APP_DIR" pull -q --ff-only "$REPO_GITLAB" main
else
  say "下载 Downloading $REPO"
  rm -rf "$APP_DIR"
  git clone -q --depth 1 "$REPO" "$APP_DIR" 2>/dev/null || git clone -q --depth 1 "$REPO_GITLAB" "$APP_DIR"
fi
chmod +x "$APP_DIR/bin/eyecare"

mkdir -p "$HOME/.local/bin"
ln -sfn "$APP_DIR/bin/eyecare" "$HOME/.local/bin/eyecare"

say "安装主题 Installing themes"
mkdir -p "$THEMES_DIR"
for t in "$APP_DIR"/themes/eyecare-*; do
  name="$(basename "$t")"
  rm -rf "${THEMES_DIR:?}/$name"
  cp -R "$t" "$THEMES_DIR/$name"
done

say "添加快捷键 Adding shortcuts"
mkdir -p "$TOGGLES"
sed "s#@EYECARE@#$APP_DIR/bin/eyecare#g" "$APP_DIR/hypr/eyecare-keys.lua" >"$TOGGLES/eyecare-keys.lua"
# SUPER + mouse wheel scales the screen, unless it was turned off before (eyecare wheel off).
if [[ $(cat "${XDG_STATE_HOME:-$HOME/.local/state}/omarchy-eyecare/wheel" 2>/dev/null || true) != off ]]; then
  "$APP_DIR/bin/eyecare" wheel on >/dev/null
fi
if command -v omarchy-restart-hyprctl >/dev/null; then omarchy-restart-hyprctl; else hyprctl reload >/dev/null 2>&1 || true; fi

if command -v omarchy-notification-send >/dev/null; then
  omarchy-notification-send -g 󰈈 "大字护眼工具已安装" "按 SUPER + ALT + E 打开菜单" >/dev/null 2>&1 || true
fi

cat <<'EOF'

  安装完成 · Installed

  SUPER + ALT + E           打开护眼菜单（字体、鼠标、主题、暖色、滤镜、放大镜）
  SUPER + ALT + Z           放大镜：1.5 倍 → 2 倍 → 3 倍 → 关闭
  SUPER + 滚轮上 / 下        放大 / 缩小整个屏幕（eyecare wheel off 可关闭）
  SUPER + ALT + BACKSPACE   一键复原，所有设置回到 Omarchy 原样

  命令行：eyecare help      卸载：eyecare uninstall
EOF
