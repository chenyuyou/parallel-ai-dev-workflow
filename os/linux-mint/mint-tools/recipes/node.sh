DESC="Node.js 22 LTS（nodejs.org tarball，谨慎启用）"
KIND=custom
DEST="$HOME/.local/node"

recipe_installed() { [ -x "$HOME/.local/node/bin/node" ]; }
recipe_version() { "$HOME/.local/node/bin/node" -v 2>/dev/null; }
recipe_update() {
  local base latest tmp
  base=$(curl -fsSL --max-time 20 https://nodejs.org/dist/latest-v22.x/SHASUMS256.txt | awk '/linux-x64\.tar\.xz$/{print $2; exit}')
  [ -n "$base" ] || { err "获取 Node 版本失败"; return 1; }
  latest="${base#node-}"; latest="${latest%-linux-x64.tar.xz}"
  if [ -x "$HOME/.local/node/bin/node" ] && [ "$("$HOME/.local/node/bin/node" -v 2>/dev/null)" = "v$latest" ]; then
    say "$NAME 已是最新（v$latest）"; return 0
  fi
  say "下载 Node v$latest …"
  tmp=$(mktemp -d) || return 1
  curl -fsSL --max-time 600 -o "$tmp/n.txz" "https://nodejs.org/dist/latest-v22.x/$base" || { rm -rf "$tmp"; err "下载失败"; return 1; }
  tar xJf "$tmp/n.txz" -C "$tmp" || { rm -rf "$tmp"; err "解压失败"; return 1; }
  rm -rf "$HOME/.local/node"
  mv "$tmp"/node-*-linux-x64 "$HOME/.local/node"
  rm -rf "$tmp"
  ln -sf "$HOME/.local/node/bin/node" "$HOME/.local/bin/node"
  ln -sf "$HOME/.local/node/bin/npm"  "$HOME/.local/bin/npm"
  ln -sf "$HOME/.local/node/bin/npx"  "$HOME/.local/bin/npx"
  say "Node 已更新到 v$latest"
}
recipe_remove() {
  rm -rf "$HOME/.local/node"; rm -f "$HOME/.local/bin/node" "$HOME/.local/bin/npm" "$HOME/.local/bin/npx"
  say "node 已移除（依赖它的 codex/claude 将不可用）"
}
