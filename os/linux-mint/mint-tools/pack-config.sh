#!/usr/bin/env bash
# pack-config.sh — 打包本机的 local-tools 配置与自动更新定时器，便于迁移到其他机器
# 用法：pack-config.sh [--out DIR]   （默认 DIR=$HOME/Downloads）
# 产物：DIR/local-tools-config-YYYY-MM-DD/{install.sh,hello...} 与同名 .tar.gz
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
OUT_DIR="${HOME}/Downloads"
while [ $# -gt 0 ]; do
  case "$1" in
    --out) OUT_DIR="${2:?--out 需要目录}"; shift 2 ;;
    -h|--help) sed -n '2,6p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
done

export PATH="$HOME/.local/bin:$HOME/.local/node/bin:$PATH"
SRC_BIN="$HOME/.local/bin"
SRC_CFG="${XDG_CONFIG_HOME:-$HOME/.config}/local-tools"
SRC_UNIT="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
STAMP="$(date +%Y-%m-%d)"
NAME="local-tools-config-$STAMP"
DEST="$OUT_DIR/$NAME"

need() { [ -e "$1" ] || { echo "缺少 $1，请先在已安装 local-tools 的机器上运行" >&2; exit 1; }; }
for f in "$SRC_BIN/local-tools" "$SRC_BIN/user-update" "$SRC_CFG/enabled.conf" \
         "$SRC_UNIT/local-tools-update.service" "$SRC_UNIT/local-tools-update.timer" \
         "$SCRIPT_DIR/migrate-install.sh"; do need "$f"; done

rm -rf "$DEST"
mkdir -p "$DEST/home/.local/bin" "$DEST/home/.config/local-tools/recipes" "$DEST/home/.config/systemd/user"

cp -p "$SRC_BIN/local-tools" "$SRC_BIN/user-update" "$DEST/home/.local/bin/"
cp -p "$SRC_CFG/enabled.conf" "$DEST/home/.config/local-tools/"
cp -p "$SRC_CFG"/recipes/*.sh "$DEST/home/.config/local-tools/recipes/"
cp -p "$SRC_UNIT/local-tools-update.service" "$SRC_UNIT/local-tools-update.timer" "$DEST/home/.config/systemd/user/"
cp -p "$SCRIPT_DIR/migrate-install.sh" "$DEST/install.sh"
chmod 755 "$DEST/install.sh" "$DEST/home/.local/bin/local-tools" "$DEST/home/.local/bin/user-update"

# Flatpak 用户级应用清单
{
  echo "# 本机用户级 Flatpak 应用（应用 ID），迁移时可用："
  echo "#   flatpak remote-add --user --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo"
  echo "#   flatpak install --user -y flathub <id>"
  if command -v flatpak >/dev/null 2>&1; then
    flatpak list --user --app --columns=application 2>/dev/null || true
  fi
} > "$DEST/flatpak-apps.txt"

# MANIFEST：打包时的软件与版本快照
{
  echo "local-tools-config 打包清单"
  echo "打包时间: $(date '+%F %T')"
  OS_PRETTY="$(sed -n 's/^PRETTY_NAME=//p' /etc/os-release 2>/dev/null | tr -d '"')"
  echo "来源机器: $(hostname) (${OS_PRETTY:-Linux})"
  echo
  echo "文件："
  echo "  install.sh                                    一键部署脚本（--help）"
  echo "  enabled.conf                                  启用列表（决定自动更新哪些）"
  echo "  recipes/*.sh                                  $(find "$SRC_CFG/recipes" -maxdepth 1 -type f -name '*.sh' 2>/dev/null | wc -l) 个配方"
  echo "  home/.local/bin/local-tools                   软件管家"
  echo "  home/.local/bin/user-update                   每周更新入口（local-tools + flatpak + 失败通知）"
  echo "  home/.config/systemd/user/local-tools-update.service / .timer"
  echo "  flatpak-apps.txt                              用户级 Flatpak 应用 ID"
  echo
  echo "local-tools list（打包时）："
  local-tools list 2>/dev/null | sed 's/^/  /' || echo "  （unavailable）"
  echo
  echo "flatpak list --user --app:"
  if command -v flatpak >/dev/null 2>&1; then
    flatpak list --user --app --columns=application,name,version 2>/dev/null | sed 's/^/  /' || true
  fi
} > "$DEST/MANIFEST.txt"

cat > "$DEST/README.md" <<'EOR'
# local-tools 配置迁移包

从已配置的本机打包的用户级软件管理配置，用于快速迁移到其他 Ubuntu / Linux Mint 机器。

## 内容

| 路径 | 作用 |
|---|---|
| `install.sh` | 一键部署脚本（`--dry-run` / `--install-software` / `--no-systemd`） |
| `home/.local/bin/local-tools` | 非 apt 软件管家 |
| `home/.local/bin/user-update` | 每周自动更新入口：`local-tools update` + `flatpak update --user`，失败弹 `notify-send` |
| `home/.config/local-tools/recipes/*.sh` | 软件配方 |
| `home/.config/local-tools/enabled.conf` | 启用列表 |
| `home/.config/systemd/user/local-tools-update.{service,timer}` | 每周一 03:00 定时器（`Persistent=true`） |
| `flatpak-apps.txt` | 用户级 Flatpak 应用 ID |
| `MANIFEST.txt` | 打包时软件与版本清单 |

包含的软件见 `MANIFEST.txt`（`local-tools list` 输出）。软件二进制本体不打包，新机器按配方安装最新版。

## 在新机器上使用

```bash
tar xzf PACKNAME.tar.gz
cd PACKNAME
./install.sh --dry-run            # 预览
./install.sh                      # 仅部署配置并启用每周定时器
./install.sh --install-software   # 部署配置 + 安装全部软件本体（local-tools + flatpak）

# 可选：马上跑一次验证
systemctl --user start local-tools-update.service
tail -n 30 ~/.local/share/local-tools/local-tools.log
```

- 已存在的同名文件会先备份为 `*.bak-时间戳`，不会静默覆盖。
- 没有 `flatpak` / `notify-send` 的机器会自动跳过对应步骤，不影响 local-tools。
- 其余自写脚本（`ai-tmux`、`ai-alert`、`md-popup`、`tldr-update`、`md2office` 等）不在本包内，见仓库 `parallel-ai-dev-workflow`。
EOR
sed -i "s/PACKNAME/$NAME/g" "$DEST/README.md"

mkdir -p "$OUT_DIR"
tar czf "$OUT_DIR/$NAME.tar.gz" -C "$OUT_DIR" "$NAME"
echo "已生成：$DEST"
echo "已打包：$OUT_DIR/$NAME.tar.gz"
