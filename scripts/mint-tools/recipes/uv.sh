DESC="Python 包与虚拟环境管理器（Astral 官方 tarball）"
KIND=custom
DEST="$HOME/.local/bin/uv"
DEST2="$HOME/.local/bin/uvx"

recipe_installed() { [ -x "$DEST" ]; }
recipe_version() { "$DEST" --version 2>/dev/null | awk '{print $2}'; }
recipe_update() {
  local json picked tag url tmp
  json=$(gh_release astral-sh/uv) || { err "无法获取 uv release"; return 1; }
  picked=$(printf '%s' "$json" | gh_asset '^uv-x86_64-unknown-linux-gnu\.tar\.gz$') || { err "找不到 uv 资源"; return 1; }
  tag=$(printf '%s\n' "$picked" | sed -n 1p)
  url=$(printf '%s\n' "$picked" | sed -n 2p)
  if [ -x "$DEST" ] && [ "$(cat "$STATE_DIR/$NAME" 2>/dev/null)" = "$tag" ]; then
    say "$NAME 已是最新（$tag）"; return 0
  fi
  say "下载 $NAME $tag …"
  tmp=$(mktemp -d) || return 1
  if ! curl -fsSL --max-time 600 -o "$tmp/uv.tgz" "$url"; then rm -rf "$tmp"; err "uv 下载失败"; return 1; fi
  tar xzf "$tmp/uv.tgz" -C "$tmp" || { rm -rf "$tmp"; err "uv 解压失败"; return 1; }
  local b1 b2
  b1=$(find "$tmp" -type f -name uv | head -1)
  b2=$(find "$tmp" -type f -name uvx | head -1)
  [ -n "$b1" ] && [ -n "$b2" ] || { rm -rf "$tmp"; err "压缩包里找不到 uv/uvx"; return 1; }
  mkdir -p "$(dirname "$DEST")"
  install -m755 "$b1" "$DEST"
  install -m755 "$b2" "$DEST2"
  rm -rf "$tmp"
  printf '%s\n' "$tag" > "$STATE_DIR/$NAME"
  say "$NAME 已更新到 $tag"
}
recipe_remove() { rm -f "$DEST" "$DEST2" "$STATE_DIR/$NAME"; say "$NAME 已移除"; }
