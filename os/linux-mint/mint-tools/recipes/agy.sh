DESC="Google Antigravity CLI（Google 官方 tarball）"
KIND=custom
DEST="$HOME/.local/bin/agy"

_agy_latest() {
  curl -fsSL --retry 3 --retry-delay 5 --retry-all-errors --max-time 20 "https://formulae.brew.sh/api/cask/antigravity-cli.json" | python3 -c '
import json,sys
v=json.load(sys.stdin)["version"].split(",")
print(v[0]+"-"+v[1] if len(v)>1 else v[0])
'
}
recipe_installed() { [ -x "$DEST" ]; }
recipe_version() { "$DEST" --version 2>/dev/null | head -1; }
recipe_update() {
  local vb url tmp
  vb=$(_agy_latest) || { err "无法获取 antigravity-cli 最新版本"; return 1; }
  if [ -x "$DEST" ] && [ "$(cat "$STATE_DIR/$NAME" 2>/dev/null)" = "$vb" ]; then
    say "$NAME 已是最新（${vb/-/+}）"; return 0
  fi
  url="https://storage.googleapis.com/antigravity-public/antigravity-cli/${vb}/linux-x64/cli_linux_x64.tar.gz"
  say "下载 $NAME ${vb/-/+} …"
  tmp=$(mktemp -d) || return 1
  if ! curl -fsSL --retry 3 --retry-delay 5 --retry-all-errors --max-time 600 -o "$tmp/a.tgz" "$url"; then rm -rf "$tmp"; err "下载失败"; return 1; fi
  tar xzf "$tmp/a.tgz" -C "$tmp" 2>/dev/null
  local bin; bin=$(find "$tmp" -type f -name antigravity | head -1)
  [ -n "$bin" ] || { rm -rf "$tmp"; err "压缩包里找不到 antigravity"; return 1; }
  mkdir -p "$(dirname "$DEST")"; install -m755 "$bin" "$DEST"
  rm -rf "$tmp"
  # agy 自带自更新会在可执行文件旁留下 agy.<时间戳>.old（每个约 360MB），更新时顺手清理
  rm -f "$DEST".*.old
  printf '%s\n' "$vb" > "$STATE_DIR/$NAME"
  say "$NAME 已更新到 ${vb/-/+}"
}
recipe_remove() { rm -f "$DEST" "$DEST".*.old "$STATE_DIR/$NAME"; say "$NAME 已移除"; }
