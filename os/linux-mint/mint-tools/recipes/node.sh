DESC="Node.js 22 LTS（nodejs.org tarball，谨慎启用）"
KIND=custom
DEST="$HOME/.local/node"

recipe_installed() { [ -x "$HOME/.local/node/bin/node" ]; }
recipe_version() { "$HOME/.local/node/bin/node" -v 2>/dev/null; }
recipe_update() {
  local base latest tmp cur
  base=$(curl -fsSL --max-time 20 https://nodejs.org/dist/latest-v22.x/SHASUMS256.txt | awk '/linux-x64\.tar\.xz$/{print $2; exit}')
  [ -n "$base" ] || { err "获取 Node 版本失败"; return 1; }
  latest="${base#node-}"; latest="${latest%-linux-x64.tar.xz}"   # 形如 v22.24.0
  cur=""
  [ -x "$HOME/.local/node/bin/node" ] && cur=$("$HOME/.local/node/bin/node" -v 2>/dev/null)
  if [ "$cur" = "$latest" ]; then
    say "$NAME 已是最新（$latest）"; return 0
  fi

  # 记录当前 npm 全局包：升级会整体替换 ~/.local/node，需要装回去
  local -a pkgs=()
  if [ -n "$cur" ] && [ -x "$HOME/.local/node/bin/npm" ]; then
    mapfile -t pkgs < <("$HOME/.local/node/bin/npm" ls -g --depth=0 --json 2>/dev/null | python3 -c '
import json, sys
try:
    deps = json.load(sys.stdin).get("dependencies", {})
except Exception:
    deps = {}
for name, info in deps.items():
    if name in ("npm", "corepack"):
        continue
    print(name + "@" + (info.get("version") or "latest"))
')
  fi

  say "下载 Node $latest …"
  tmp=$(mktemp -d) || return 1
  if ! curl -fsSL --max-time 600 -o "$tmp/n.txz" "https://nodejs.org/dist/latest-v22.x/$base"; then
    rm -rf "$tmp"; err "下载失败"; return 1
  fi
  if ! tar xJf "$tmp/n.txz" -C "$tmp"; then
    rm -rf "$tmp"; err "解压失败"; return 1
  fi
  local newdir; newdir=$(find "$tmp" -maxdepth 1 -type d -name 'node-*-linux-x64' | head -1)
  if [ -z "$newdir" ] || [ ! -x "$newdir/bin/node" ]; then
    rm -rf "$tmp"; err "压缩包内容不完整"; return 1
  fi
  rm -rf "$HOME/.local/node"
  mv "$newdir" "$HOME/.local/node" || { rm -rf "$tmp"; err "安装新版本失败"; return 1; }
  rm -rf "$tmp"
  ln -sf "$HOME/.local/node/bin/node" "$HOME/.local/bin/node"
  ln -sf "$HOME/.local/node/bin/npm"  "$HOME/.local/bin/npm"
  ln -sf "$HOME/.local/node/bin/npx"  "$HOME/.local/bin/npx"

  if [ "${#pkgs[@]}" -gt 0 ]; then
    say "恢复 npm 全局包：${pkgs[*]}"
    if ! "$HOME/.local/node/bin/npm" install -g "${pkgs[@]}"; then
      err "npm 全局包恢复失败，请手动重装：${pkgs[*]}"; return 1
    fi
  fi
  say "Node 已更新到 $latest"
}
recipe_remove() {
  rm -rf "$HOME/.local/node"; rm -f "$HOME/.local/bin/node" "$HOME/.local/bin/npm" "$HOME/.local/bin/npx"
  say "node 已移除（依赖它的 codex/claude 将不可用）"
}
