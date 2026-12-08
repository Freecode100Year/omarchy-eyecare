# 大字护眼 · omarchy-eyecare

给 [Omarchy](https://omarchy.org) 4.6 及以上版本用的大字护眼工具：字体放大、鼠标指针放大、三套护眼主题、暖色护眼、黑白和色盲辅助、清晰模式、放大镜，设置乱了一键复原。全部用菜单点选，不用记命令。

![羊皮纸阅读主题配色](themes/eyecare-paper/preview.png)

## 安装

在 Omarchy 里按 `SUPER + Enter` 打开终端，粘贴这一行，回车：

```bash
curl -fsSL https://raw.githubusercontent.com/Freecode100Year/omarchy-eyecare/main/install.sh | bash
```

连不上 GitHub 时用 GitLab：

```bash
curl -fsSL https://gitlab.com/sj9292008133/omarchy-eyecare/-/raw/main/install.sh | bash
```

装好后右上角会弹出提示。它不改你自己的配置文件（`~/.config/hypr/` 下的文件一个都不动）。

## 怎么用

| 快捷键 | 作用 |
|---|---|
| `SUPER + ALT + E` | 打开护眼菜单 |
| `SUPER + ALT + Z` | 放大镜：1.5 倍 → 2 倍 → 3 倍 → 关闭 |
| `SUPER + 滚轮向上` / `向下` | 放大 / 缩小整个屏幕（1 倍、1.25、1.6、2、3、4 倍，和 Omarchy 的 `SUPER + /` 一样） |
| `SUPER + ALT + BACKSPACE` | 一键复原：所有设置回到 Omarchy 原样 |

`SUPER` 就是键盘上的 Windows 键。

菜单里有：

- 字体大小：小 11、默认 12、大 14、很大 16、特大 18、最大 20。顶部状态栏、菜单、通知、普通软件和终端一起变。
- 鼠标指针大小：24（默认）、32、48、64、96、128。
- 护眼主题：
  - 纯黑 OLED：纯黑背景，OLED 屏上黑色部分完全不发光
  - 羊皮纸阅读：米黄底、深棕字，长时间看字不累
  - 黑底黄字高对比度：最清楚，适合视力不好的人
  - 恢复原来的主题
- 暖色护眼：柔和 4500K、暖 3500K、很暖 2700K，或者自动（晚上 8 点到早上 7 点）。数字越小越暖、蓝光越少。重启电脑后设置还在。
- 黑白、护眼绿与色盲辅助：
  - 黑白：全灰阶
  - 护眼绿：整屏变成柔和的淡绿色单色。原来的颜色（包括红、蓝、紫）都按亮度变成绿色，白底会变成淡绿纸色，长时间看最舒服
  - 纯绿：只保留绿色通道，红、蓝、紫光完全不发出来。更彻底，屏幕也更绿
  - 红色盲 / 绿色盲 / 蓝色盲辅助：色盲辅助不是模拟色盲，而是把分不清的颜色差别挪到能看清的颜色上
- 清晰模式：去掉毛玻璃和半透明，当前窗口边框加粗，其他窗口稍微变暗，一眼看出在用哪个窗口。
- 放大镜：放大鼠标周围的区域，跟着鼠标走。
- SUPER + 滚轮缩放屏幕：开 / 关。Omarchy 原来用 SUPER + 滚轮切换工作区，装了护眼工具后改成缩放屏幕；关掉就恢复切换工作区（工作区仍可以用 SUPER + 数字键切换）。
- 一键复原。

三套主题的文字颜色都按无障碍标准 WCAG 2.2 检查过：正文和背景的对比度在 12:1 到 20:1 之间（标准要求 7:1），彩色文字至少 5.5:1（标准要求 4.5:1）。

## 命令行

```bash
eyecare text 16              # 字体大小 9–20，eyecare text reset 恢复
eyecare cursor 64            # 鼠标指针 24 32 48 64 96 128
eyecare theme paper          # oled / paper / contrast / restore
eyecare night auto           # off / 4500 / 3500 / 2700 / auto
eyecare filter green 0.8     # off / gray / green / puregreen / protan / deutan / tritan，后面是强度 0.1–1.0
eyecare clarity on           # on / off
eyecare zoom 2               # 1 / 1.5 / 2 / 3 / cycle
eyecare wheel off            # SUPER + 滚轮缩放屏幕：on / off
eyecare reset                # 一键复原
eyecare status               # 看现在的设置
eyecare uninstall            # 卸载，所有设置恢复原样
```

## 它改了哪些地方

全部放在 Omarchy 预留的位置，卸载时全部删掉：

| 位置 | 内容 |
|---|---|
| `~/.local/share/omarchy-eyecare/` | 程序本身 |
| `~/.local/bin/eyecare` | 命令 |
| `~/.config/omarchy/themes/eyecare-*` | 三套主题 |
| `~/.local/state/omarchy/toggles/hypr/eyecare-*.lua` | 快捷键、滚轮缩放、鼠标大小、滤镜、清晰模式、暖色开机启动（Omarchy 会自动读取这个文件夹） |
| `~/.local/state/omarchy-eyecare/` | 设置记录、原来的主题名、滤镜文件 |
| `~/.config/hypr/hyprsunset.conf` | 只在打开暖色护眼时改写，原来的文件先备份，关闭暖色或复原时还原 |

字体大小用的是 Omarchy 自带的 `omarchy display text size`，暖色用的是 Omarchy 自带的 hyprsunset，滤镜用的是 Hyprland 的屏幕着色器（screen shader）。

## 说明

- 护眼绿是淡绿色单色：白底会变成淡绿纸色，颜色都按亮度变绿，最舒服；纯绿会真正去掉红、蓝、紫，但屏幕更绿更亮。两种都可以调低强度，比如 `eyecare filter green 0.6`。
- 截图和录屏里看不到暖色效果（hyprsunset 的特点），但能看到黑白、护眼绿和色盲滤镜。
- Omarchy 自带的 `SUPER + CTRL + Z` 放大和 `SUPER + CTRL + ALT + Z` 复原也照常能用。
- 屏幕缩放会被 Omarchy 记住，重启后还在；「一键复原」不改屏幕缩放，用 SUPER + 滚轮向下或 `SUPER + ALT + /` 缩回去。
- 浏览器里的字用 `Ctrl` + `+` / `Ctrl` + `-` 调。
- 软件已经打开的，有的要关掉重开才会换成大鼠标或大字。

## 开发

```bash
python3 tests/make_themes.py   # 生成三套主题并检查对比度、背景分辨率
bash tests/cli_test.sh         # 在模拟的 Omarchy 环境里测试所有命令（需要 glslangValidator 才检查着色器）
omarchy agent look theme themes/eyecare-paper   # Omarchy 4.6 的主题检查器：配色、可读性和背景
```

主题检查器会提示背景是纯色（std dev 0.000）：这是故意的，护眼主题不放照片和纹理。

MIT 许可证。
