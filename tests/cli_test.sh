#!/bin/bash
# Runs install.sh and every eyecare command against stub Omarchy / Hyprland programs
# in a throwaway HOME, and checks the files they write. No real desktop needed.
#   bash tests/cli_test.sh
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
export HOME="$T/home" XDG_STATE_HOME="$T/home/.local/state"
mkdir -p "$HOME" "$T/bin"
# install.sh requires Omarchy 4.6's Lua toggle config; give it a stub tree.
export OMARCHY_PATH="$T/omarchy"
mkdir -p "$OMARCHY_PATH/default/hypr"
: >"$OMARCHY_PATH/default/hypr/toggles.lua"
LOG="$T/calls.log"
fails=0

stub() { # stub <name> [body]
  printf '#!/bin/bash\necho "%s $*" >>"%s"\n%s\n' "$1" "$LOG" "${2:-}" >"$T/bin/$1"
  chmod +x "$T/bin/$1"
}
stub omarchy-theme-set "mkdir -p \"\$HOME/.local/state/omarchy/current\"; echo \"\$1\" >\"\$HOME/.local/state/omarchy/current/theme.name\""
stub omarchy-display-text-size
stub omarchy-restart-hyprctl
stub omarchy-restart-hyprsunset
stub omarchy-notification-send
# shellcheck disable=SC2016
stub omarchy-menu-select 'echo "${MENU_PICK:-}"'
stub hyprctl
stub hyprsunset
stub gsettings 'echo "'"'"'Adwaita'"'"'"'
stub uwsm-app
stub pgrep 'exit 0'
export PATH="$T/bin:$PATH"

ok() { echo "  ok   $1"; }
bad() { echo "  FAIL $1"; fails=$((fails + 1)); }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }
called() { grep -qF -- "$1" "$LOG"; }

TOG="$XDG_STATE_HOME/omarchy/toggles/hypr"
ST="$XDG_STATE_HOME/omarchy-eyecare"

echo "install"
mkdir -p "$XDG_STATE_HOME/omarchy/current" "$HOME/.config/hypr"
echo catppuccin >"$XDG_STATE_HOME/omarchy/current/theme.name"
printf 'profile {\n    time = 07:00\n    identity = true\n}\n' >"$HOME/.config/hypr/hyprsunset.conf"
cp "$HOME/.config/hypr/hyprsunset.conf" "$T/sunset.orig"
bash "$ROOT/install.sh" >/dev/null 2>&1
E="$HOME/.local/bin/eyecare"
check "eyecare linked" "[[ -x $E ]]"
check "3 themes copied" "[[ -f $HOME/.config/omarchy/themes/eyecare-oled/colors.toml && -f $HOME/.config/omarchy/themes/eyecare-paper/colors.toml && -f $HOME/.config/omarchy/themes/eyecare-contrast/colors.toml ]]"
check "keys installed with full path" "grep -q '$HOME/.local/share/omarchy-eyecare/bin/eyecare menu' $TOG/eyecare-keys.lua"
check "no placeholder left" "! grep -q @EYECARE@ $TOG/eyecare-keys.lua"
check "install refuses pre-4.6 Omarchy" "! OMARCHY_PATH=$T/no-omarchy bash $ROOT/install.sh >/dev/null 2>&1"

LUAC=""
if command -v luac5.4 >/dev/null; then LUAC=luac5.4; elif command -v luac >/dev/null; then LUAC=luac; fi
echo "wheel"
check "wheel scaling on after install" "grep -q 'mouse_up\", \"[^\"]*\", \"omarchy-hyprland-monitor-scaling up' $TOG/eyecare-wheel.lua && grep -q 'monitor-scaling down' $TOG/eyecare-wheel.lua"
if [[ -n $LUAC ]]; then
  check "wheel file valid Lua" "$LUAC -p $TOG/eyecare-wheel.lua"
  check "keys file valid Lua" "$LUAC -p $TOG/eyecare-keys.lua"
fi
$E wheel off >/dev/null; check "wheel off gives the wheel back" "[[ ! -f $TOG/eyecare-wheel.lua && \$(cat $ST/wheel) == off ]]"
bash "$ROOT/install.sh" >/dev/null 2>&1; check "reinstall keeps wheel off" "[[ ! -f $TOG/eyecare-wheel.lua ]]"
$E wheel on >/dev/null; check "wheel on again" "[[ -f $TOG/eyecare-wheel.lua ]]"
MENU_PICK="✓ SUPER+滚轮缩放屏幕（点一下关闭）" $E menu >/dev/null 2>&1; check "menu toggles wheel off" "[[ ! -f $TOG/eyecare-wheel.lua ]]"
$E wheel on >/dev/null

echo "text"
$E text 16 >/dev/null; check "text 16 calls omarchy" "called 'omarchy-display-text-size 16'"
$E text 25 >/dev/null 2>&1; check "text 25 refused" "! called 'omarchy-display-text-size 25'"
$E text 09 >/dev/null 2>&1; check "text 09 refused cleanly" "! called 'omarchy-display-text-size 09'"
$E text reset >/dev/null; check "text reset calls omarchy" "called 'omarchy-display-text-size reset' && [[ ! -f $ST/text ]]"

echo "cursor"
$E cursor 64 >/dev/null; check "cursor env file" "grep -q 'XCURSOR_SIZE\", \"64' $TOG/eyecare-cursor.lua"
check "cursor live" "called 'hyprctl setcursor Adwaita 64'"
$E cursor 24 >/dev/null; check "cursor 24 removes file" "[[ ! -f $TOG/eyecare-cursor.lua ]]"
$E cursor 50 >/dev/null 2>&1; check "cursor 50 refused" "! called 'hyprctl setcursor Adwaita 50'"

echo "theme"
$E theme contrast >/dev/null; check "theme set" "called 'omarchy-theme-set eyecare-contrast'"
check "previous theme saved" "[[ \$(cat $ST/previous-theme) == catppuccin ]]"
$E theme paper >/dev/null; check "previous theme kept across eyecare themes" "[[ \$(cat $ST/previous-theme) == catppuccin ]]"
$E theme restore >/dev/null; check "theme restored" "called 'omarchy-theme-set catppuccin'"

echo "night"
$E night 3500 >/dev/null; check "sunset conf written" "grep -q 'temperature = 3500' $HOME/.config/hypr/hyprsunset.conf"
check "original backed up" "cmp -s $ST/hyprsunset.conf.orig $T/sunset.orig"
check "autostart file" "grep -q hyprsunset $TOG/eyecare-night.lua"
$E night auto >/dev/null; check "auto has evening profile" "grep -q 'time = 20:00' $HOME/.config/hypr/hyprsunset.conf"
check "backup not overwritten" "cmp -s $ST/hyprsunset.conf.orig $T/sunset.orig"
$E night off >/dev/null; check "night off restores user file" "cmp -s $HOME/.config/hypr/hyprsunset.conf $T/sunset.orig"
check "night off removes autostart" "[[ ! -f $TOG/eyecare-night.lua ]]"

echo "filter"
for m in gray green puregreen protan deutan tritan; do
  $E filter $m >/dev/null
  check "filter $m shader file" "grep -q 'screen_shader = \"$ST/screen.frag\"' $TOG/eyecare-filter.lua && ! grep -q '@' $ST/screen.frag"
  if command -v glslangValidator >/dev/null; then
    check "filter $m compiles" "glslangValidator -S frag $ST/screen.frag >/dev/null 2>&1"
  fi
done
$E filter green >/dev/null; check "green defaults to full strength" "grep -q 'define MODE 5' $ST/screen.frag && grep -q 'define STRENGTH 1.0' $ST/screen.frag"
$E filter puregreen >/dev/null; check "puregreen defaults to full strength" "grep -q 'define MODE 6' $ST/screen.frag && grep -q 'define STRENGTH 1.0' $ST/screen.frag"
$E filter green 0.5 >/dev/null; check "green strength 0.5" "grep -q 'define MODE 5' $ST/screen.frag && grep -q 'define STRENGTH 0.5' $ST/screen.frag"
$E filter deutan 0.5 >/dev/null; check "strength 0.5" "grep -q 'define STRENGTH 0.5' $ST/screen.frag"
$E filter deutan 1 >/dev/null; check "strength 1 -> 1.0" "grep -q 'define STRENGTH 1.0' $ST/screen.frag"
$E filter deutan 2 >/dev/null 2>&1; check "strength 2 refused" "grep -q 'define STRENGTH 1.0' $ST/screen.frag"
$E filter off >/dev/null; check "filter off" "[[ ! -f $TOG/eyecare-filter.lua && ! -f $ST/screen.frag ]]"

echo "clarity / zoom"
$E clarity on >/dev/null; check "clarity file" "grep -q 'border_size = 4' $TOG/eyecare-clarity.lua"
$E clarity off >/dev/null; check "clarity off" "[[ ! -f $TOG/eyecare-clarity.lua && ! -f $ST/clarity ]]"
$E clarity on >/dev/null
$E zoom cycle >/dev/null; check "zoom 1.5" "[[ \$(cat $ST/zoom) == 1.5 ]] && called 'zoom_factor = 1.5'"
$E zoom cycle >/dev/null; $E zoom cycle >/dev/null; $E zoom cycle >/dev/null; check "zoom wraps to 1" "[[ \$(cat $ST/zoom) == 1 ]]"

echo "menu"
MENU_PICK="字体大小" $E menu >/dev/null 2>&1; check "menu opens text submenu" "called 'omarchy-menu-select 字体大小'"
MENU_PICK="黑白、护眼绿与色盲辅助" $E menu >/dev/null 2>&1; check "menu opens filter submenu" "called 'omarchy-menu-select 黑白、护眼绿与色盲辅助'"

echo "reset"
$E cursor 96 >/dev/null; $E filter gray >/dev/null; $E night 2700 >/dev/null; $E theme oled >/dev/null
$E reset >/dev/null
check "reset clears toggles" "[[ ! -f $TOG/eyecare-cursor.lua && ! -f $TOG/eyecare-filter.lua && ! -f $TOG/eyecare-clarity.lua && ! -f $TOG/eyecare-night.lua ]]"
check "reset keeps shortcuts" "[[ -f $TOG/eyecare-keys.lua ]]"
check "reset restores sunset file" "cmp -s $HOME/.config/hypr/hyprsunset.conf $T/sunset.orig"
check "reset restores theme" "[[ \$(cat $XDG_STATE_HOME/omarchy/current/theme.name) == catppuccin ]]"
check "reset text" "called 'omarchy-display-text-size reset'"

echo "help / status / version"
check "help omits shell options" "\$E help | grep -q 'eyecare reset' && ! \$E help | grep -q 'pipefail'"
check "version outputs semver" "\$E version | grep -qE '^omarchy-eyecare [0-9]+\.[0-9]+\.[0-9]+'"
check "status runs" "\$E status | grep -q 'omarchy-eyecare'"
check "unknown command exits 1" "! \$E no-such-cmd >/dev/null 2>&1"

echo "uninstall"
$E uninstall >/dev/null
check "keys and wheel removed" "[[ ! -f $TOG/eyecare-keys.lua && ! -f $TOG/eyecare-wheel.lua ]]"
check "themes removed" "[[ ! -d $HOME/.config/omarchy/themes/eyecare-oled ]]"
check "program removed" "[[ ! -e $HOME/.local/share/omarchy-eyecare && ! -e $HOME/.local/bin/eyecare ]]"

echo
if ((fails)); then echo "$fails 项失败 failed"; exit 1; fi
echo "全部通过 all passed"
