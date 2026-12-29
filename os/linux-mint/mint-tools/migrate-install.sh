#!/usr/bin/env bash
# 在目标机器上安装本打包的 local-tools 配置与每周自动更新定时器
# 用法：
#   ./install.sh                 仅部署配置并启用定时器（默认）
#   ./install.sh --install-software  同时安装 enabled.conf 里的工具与 flatpak 应用
#   ./install.sh --no-systemd    不操作 systemd（只复制文件）
#   ./install.sh --dry-run       只打印将执行的操作
set -u

BASE="$(cd "$(dirname "$0")" && pwd)"
INSTALL_SOFTWARE=0; NO_SYSTEMD=0; DRY=0
for a in "$@"; do
  case "$a" in
    --install-software) INSTALL_SOFTWARE=1 ;;
    --no-systemd) NO_SYSTEMD=1 ;;
    --dry-run) DRY=1 ;;
    -h|--help) sed -n '2,8p' "$0"; exit 0 ;;
    *) echo "未知参数: $a（--help 查看用法）" >&2; exit 2 ;;
  esac
done
STAMP="$(date +%Y%m%d-%H%M%S)"
export PATH="$HOME/.local/bin:$HOME/.local/node/bin:$PATH"

copy() { # src dst
  local src="$1" dst="$2"
  if [ "$DRY" = 1 ]; then
    if [ -e "$dst" ] && ! cmp -s "$src" "$dst"; then echo "[dry] 备份 $dst -> $dst.bak-$STAMP"; fi
    echo "[dry] 复制 $src -> $dst"
    return 0
  fi
  mkdir -p "$(dirname "$dst")"
  if [ -e "$dst" ] && ! cmp -s "$src" "$dst"; then
    cp -p "$dst" "$dst.bak-$STAMP"
    echo "备份 $dst -> $dst.bak-$STAMP"
  fi
  cp -p "$src" "$dst"
}

echo "== 1. 部署脚本 =="
copy "$BASE/home/.local/bin/local-tools" "$HOME/.local/bin/local-tools"
copy "$BASE/home/.local/bin/user-update" "$HOME/.local/bin/user-update"
if [ "$DRY" = 1 ]; then
  echo "[dry] chmod 755 $HOME/.local/bin/local-tools $HOME/.local/bin/user-update"
else
  chmod 755 "$HOME/.local/bin/local-tools" "$HOME/.local/bin/user-update"
fi

echo "== 2. 部署配方与启用列表 =="
for f in "$BASE"/home/.config/local-tools/recipes/*.sh; do
  copy "$f" "$HOME/.config/local-tools/recipes/$(basename "$f")"
done
copy "$BASE/home/.config/local-tools/enabled.conf" "$HOME/.config/local-tools/enabled.conf"

echo "== 3. 部署 systemd 用户定时器 =="
copy "$BASE/home/.config/systemd/user/local-tools-update.service" "$HOME/.config/systemd/user/local-tools-update.service"
copy "$BASE/home/.config/systemd/user/local-tools-update.timer" "$HOME/.config/systemd/user/local-tools-update.timer"
if [ "$NO_SYSTEMD" = 0 ]; then
  if [ "$DRY" = 1 ]; then
    echo "[dry] systemctl --user daemon-reload"
    echo "[dry] systemctl --user enable --now local-tools-update.timer"
  else
    systemctl --user daemon-reload || echo "警告: systemctl --user daemon-reload 失败（请在图形会话/登录后重试）"
    systemctl --user enable --now local-tools-update.timer || echo "警告: 启用定时器失败（请在图形会话/登录后重试）"
  fi
else
  echo "已跳过 systemd 操作（--no-systemd）"
fi

if [ "$INSTALL_SOFTWARE" = 1 ]; then
  echo "== 4. 安装 enabled.conf 中的工具 =="
  tools="$(sed -e 's/#.*//' -e 's/[[:space:]]//g' "$BASE/home/.config/local-tools/enabled.conf" | grep -v '^$' || true)"
  for n in $tools; do
    if [ "$DRY" = 1 ]; then echo "[dry] local-tools install $n"; else local-tools install "$n" || echo "警告: 安装 $n 失败，可稍后重试 local-tools install $n"; fi
  done
  echo "== 5. 安装 Flatpak 用户级应用 =="
  if command -v flatpak >/dev/null 2>&1; then
    apps="$(grep -v '^[[:space:]]*#' "$BASE/flatpak-apps.txt" 2>/dev/null | grep -v '^[[:space:]]*$' || true)"
    if [ -n "$apps" ]; then
      if [ "$DRY" = 1 ]; then
        echo "[dry] flatpak remote-add --user --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo"
        for id in $apps; do echo "[dry] flatpak install --user -y flathub $id"; done
      else
        flatpak remote-add --user --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo || true
        for id in $apps; do flatpak install --user -y flathub "$id" || echo "警告: 安装 flatpak 应用 $id 失败"; done
      fi
    fi
  else
    echo "目标机未安装 flatpak，跳过（安装 flatpak 后可手动安装 flatpak-apps.txt 中的应用）"
  fi
fi

echo
echo "完成。验证："
echo "  local-tools list"
echo "  systemctl --user list-timers local-tools-update.timer"
echo "  systemctl --user start local-tools-update.service   # 立即跑一次"
echo "  tail -n 30 ~/.local/share/local-tools/local-tools.log"
[ "$INSTALL_SOFTWARE" = 0 ] && echo "提示：软件本体尚未安装，运行 local-tools install <名字>，或重新执行 ./install.sh --install-software"
exit 0
