DESC="CC Switch（GitHub release AppImage）"
KIND=github_bin
REPO=farion1231/cc-switch
ASSET='^CC-Switch-v.*-Linux-x86_64\.AppImage$'
DEST="$HOME/.local/bin/cc-switch.AppImage"

# 该 AppImage 没有 --version（会写 crash.log），版本只看 state 文件
recipe_version() { cat "$STATE_DIR/$NAME" 2>/dev/null; }
