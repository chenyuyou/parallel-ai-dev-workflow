# T460 工具与 AI 效率指南

> 本文件在 `~/Documents/工具与AI效率指南.md`，随时用 `guide` 命令（= `glow -p` 分页查看）打开。
> 最后更新：2026-12-20

---

## 0. 一页速查

| 我想… | 命令 / 按键 |
|---|---|
| 更新所有非 apt 软件 | `local-tools update` |
| 看装了哪些用户级软件 | `local-tools list` |
| 装 / 删某个软件 | `local-tools install <名字>` / `local-tools remove <名字>` |
| 搜索历史命令 | `Ctrl-R`（atuin，模糊 + 上下文） |
| 在文件里模糊找文件 | `Ctrl-T`（fzf） |
| 目录/命令补全（含中文） | 直接输入 `cd ` 就自动列候选；`Tab`/`Shift+Tab` 进菜单，`↓`/`↑` 选，`Enter` 直接执行（zsh-autocomplete） |
| 跳目录 | `z 片段` / `zi`（zoxide） |
| 给项目开 AI 工作台 | `ai-tmux [目录] [工具…]` |
| tmux 切换/杀 会话窗口 | 前缀 `Ctrl-a` 再按 `F`（tmux-fzf） |
| tmux 里临时开终端 / 看 README | `Ctrl-a e` / `Ctrl-a g` |
| tmux 保存 / 恢复会话 | `Ctrl-a Ctrl-s` / `Ctrl-a Ctrl-r`（每 10 分钟也自动保存） |
| 看本指南 | `guide` |
| 学新装工具（Flameshot/OCRmyPDF/ffmpeg/uv/restic…） | `guide2` |
| 30 分钟速成：AI 工作流（Zellij/tmux/三件套） | `start` |

---

## 1. local-tools：非 apt 软件管家

apt 只管系统源里的软件；像 glow、atuin、fzf-tab、claude code、codex、agy、cc-switch 这些是用户级安装的，统一由 `local-tools` 管理（脚本在 `~/.local/bin/local-tools`）。

### 常用命令

```bash
local-tools list                        # 全部软件：启用●/停用○、是否已安装、版本、说明
local-tools update                      # 更新所有已启用的软件
local-tools update glow atuin           # 只更新指定的几个
local-tools install <名字>              # 安装（并自动加入启用列表）
local-tools remove <名字>               # 卸载（会问一次确认）
local-tools remove -y <名字>            # 不确认直接卸载
local-tools enable <名字>               # 加入"自动更新"列表（不安装）
local-tools disable <名字>              # 移出更新列表（不删除软件）
local-tools new <名字>                  # 生成一份新配方模板
local-tools log [行数]                  # 看更新日志
local-tools help
```

**enable/disable 和 install/remove 的区别**：`enable` 只是“要不要参与 `local-tools update`”，`install/remove` 才是真正装/删。

### 当前软件（已启用）

| 名字 | 类型 | 说明 |
|---|---|---|
| glow | GitHub release | 终端 Markdown 渲染（`glow 文件.md`、`glow -p` 分页） |
| atuin | GitHub release | shell 历史搜索（Ctrl-R） |
| zsh-autocomplete | git 仓库 | 实时自动弹出补全候选（输入即见；Tab/Shift-Tab 进菜单，方向键选，Enter 直接执行） |
| fzf-tab | git 仓库 | 旧的 fzf 补全菜单（已停用，配置保留在 `~/.zshrc` 注释里可切回） |
| codex | npm 全局包 | OpenAI Codex CLI |
| claude | npm 全局包 | Claude Code CLI |
| cc-switch | GitHub release（AppImage） | Claude/Codex 账号与供应商切换 |
| agy | 自定义（Google 官方 tarball） | Google Antigravity CLI |

另有 `node`（Node.js 22 LTS，自定义脚本），**默认停用**：`npm` 用它，但 `codex/claude` 换 node 版本影响面大，需要时 `local-tools enable node` 再更新。

### 文件位置

```
~/.config/local-tools/recipes/*.sh    配方（每种软件一个文件，可随意增删）
~/.config/local-tools/enabled.conf    启用列表（每行一个名字）
~/.local/share/local-tools/versions/  已更新到的版本记录（用来判断“已是最新”）
~/.local/share/local-tools/local-tools.log  更新日志
```

### 新增一个软件（三步）

1. 生成模板：`local-tools new lazygit`
2. 编辑 `~/.config/local-tools/recipes/lazygit.sh`。内置四种类型，按软件的发布方式选：

```bash
# ① GitHub Release 压缩包（最常用）
DESC="终端 Git 界面"
KIND=github_bin
REPO=jesseduffield/lazygit                              # GitHub owner/repo
ASSET='^lazygit_.*_Linux_x86_64\.tar\.gz$'              # 匹配 release 附件名的正则
FILE_NAME=lazygit                                       # 压缩包里的可执行文件名
DEST="$HOME/.local/bin/lazygit"                         # 最终安装位置

# ② git 仓库（克隆后 pull 更新）
KIND=git
REPO=owner/repo
DIR="$HOME/.local/share/xxx"

# ③ npm 全局包（npm install -g 包@latest）
KIND=npm
PKG='@scope/name'

# ④ 自定义：自己写 recipe_install / recipe_update / recipe_remove /
#    recipe_version / recipe_installed 函数（参考 recipes/agy.sh、node.sh）
```

3. 安装：`local-tools install lazygit`；以后想让它不参与自动更新：`local-tools disable lazygit`。

想删掉一个配方：直接 `rm ~/.config/local-tools/recipes/<名字>.sh`（软件本体用 `local-tools remove <名字>` 卸）。

### 每周自动更新（已启用）

systemd 用户定时器：**每周一 03:00** 调用 `~/.local/bin/user-update`，无需 root，依次执行：

1. `local-tools update` —— 全部已启用的用户级 CLI 工具；
2. `flatpak update --user -y --noninteractive` —— 用户级（`--user`）Flatpak 应用（本机为 MarkText、Zettlr、Obsidian）；系统级 Flatpak 应用不处理，日志里会提示；
3. 任一项失败：退出码 1，写日志，并用 `notify-send` 弹桌面通知「每周自动更新失败」（没有 `notify-send` 或不在图形会话时只写日志）。

`Persistent=true`（周一凌晨没开机则下次开机补跑）。全部输出（含报错、flatpak 输出）追加写入 `~/.local/share/local-tools/local-tools.log`，同时保留在 systemd journal。`flatpak` / `notify-send` 在别的机器上不存在时自动跳过，不影响 `local-tools` 更新。

日常查看 / 手动触发：

```bash
systemctl --user list-timers local-tools-update.timer   # 下次触发时间
local-tools log 30                                      # 最近更新记录
tail -n 50 ~/.local/share/local-tools/local-tools.log   # 含 flatpak 与失败信息
systemctl --user start local-tools-update.service       # 手动立即跑一次
journalctl --user -u local-tools-update -n 30           # 看 journal
```

两个单元文件与 `user-update` 已存档在仓库 `scripts/mint-tools/`（`user-update`、`systemd/local-tools-update.service`、`systemd/local-tools-update.timer`），新机器直接复制：

```bash
mkdir -p ~/.local/bin ~/.config/systemd/user
cp <仓库>/scripts/mint-tools/user-update ~/.local/bin/
cp <仓库>/scripts/mint-tools/systemd/local-tools-update.{service,timer} ~/.config/systemd/user/
chmod +x ~/.local/bin/user-update
systemctl --user daemon-reload
systemctl --user enable --now local-tools-update.timer
systemctl --user list-timers local-tools-update.timer  # 确认
```

等价的手写配置：

```bash
cat > ~/.config/systemd/user/local-tools-update.service <<'EOS'
[Unit]
Description=Update user-level tools (local-tools)
[Service]
Type=oneshot
ExecStart=%h/.local/bin/user-update
StandardOutput=append:%h/.local/share/local-tools/local-tools.log
StandardError=append:%h/.local/share/local-tools/local-tools.log
EOS
cat > ~/.config/systemd/user/local-tools-update.timer <<'EOS'
[Unit]
Description=Weekly local-tools update
[Timer]
OnCalendar=Mon 03:00
Persistent=true
[Install]
WantedBy=timers.target
EOS
```

**网络容错**：`local-tools` 与 `agy` 配方中的 `curl` 均带 `--retry 3 --retry-delay 5 --retry-all-errors`——GitHub API 查询或下载遇到瞬时网络/SSL 错误会自动重试 3 次（间隔 5 秒），不再一次抖动就整项失败。

### 迁移到新 Ubuntu 机器（复制本机软件配置）

在已配置好的机器上一键打包（推荐，省去手工挑选文件）：

```bash
scripts/mint-tools/pack-config.sh        # 生成 ~/Downloads/local-tools-config-YYYY-MM-DD.tar.gz
# 新机器：tar xzf ... && cd local-tools-config-YYYY-MM-DD && ./install.sh --install-software
```

手工方式需要带走的配置（都来自本机，或仓库 `scripts/mint-tools/`）：

```bash
# 1) local-tools 本体 + 自动更新入口
~/.local/bin/local-tools
~/.local/bin/user-update

# 2) 配方与启用列表（核心，决定"更新哪些软件、怎么更新"）
~/.config/local-tools/recipes/*.sh
~/.config/local-tools/enabled.conf

# 3) 定时器
~/.config/systemd/user/local-tools-update.service
~/.config/systemd/user/local-tools-update.timer
```

**不用带走**（新机器按配方重新安装即可，避免二进制/架构/路径问题）：

- `~/.local/bin/` 下各软件本体（atuin、glow、lazygit、zellij、cc-switch、agy、uv、fzf-tab 等）→ 用 `local-tools install <名字>` 装；
- `~/.local/node/`（Node 22 LTS）→ `local-tools install node`（装完保持未启用即可）；
- `~/.local/share/local-tools/versions/` 版本状态文件（删了最多重新下载一次，不影响正确性）。

**新机器上的步骤**：

```bash
# 先装好基础依赖（若没有）
sudo apt install curl git python3

# 复制上述文件（scp / 网盘 / git clone 仓库均可），然后：
chmod +x ~/.local/bin/local-tools ~/.local/bin/user-update

# 按启用列表逐个安装
for n in $(sed -e 's/#.*//' -e 's/[[:space:]]//g' ~/.config/local-tools/enabled.conf | grep -v '^$'); do
  local-tools install "$n"
done

# 启用定时器并立即验证一次
systemctl --user daemon-reload
systemctl --user enable --now local-tools-update.timer
systemctl --user start local-tools-update.service
tail -n 30 ~/.local/share/local-tools/local-tools.log
```

**Flatpak 应用**（不在 local-tools 里）：本机 3 个用户级应用，新机器装有 flatpak 时执行：

```bash
flatpak remote-add --user --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
flatpak install --user -y flathub com.github.marktext.marktext com.zettlr.Zettlr md.obsidian.Obsidian
```

之后每周定时器会自动更新它们。若新机器没有 `flatpak`，`user-update` 自动跳过。

---

## 1.5 Python 项目：统一使用 uv 管理（本机约定，2026-12-25 起）

**约定：以后所有新的 Python 项目（数据分析、论文代码、AI 脚本、爬虫等）统一用 `uv` 管理环境与依赖。**

- **系统 Python 由 apt 管理**（`/usr/bin/python3`，Python 3.12.3），带 PEP 668 `EXTERNALLY-MANAGED` 保护：不要用系统 `pip install` / `pip install --user` 装项目依赖，也不要用 apt 删改系统 Python
- **不用 pixi / conda / pyenv**（本机未安装）；uv（当前 0.14.0，`~/.local/bin/uv`，local-tools 管理）足够覆盖：项目环境、依赖锁定、Python 版本、CLI 工具
- **每个项目一个独立环境**：`pyproject.toml` + `uv.lock` + `.venv/`（把 `.venv/`、`.env` 加进 `.gitignore`，提交 `pyproject.toml` 与 `uv.lock`）
- **可复现**：换机器后 `uv sync` 就能还原同样的依赖；论文/分析代码的结果可追溯

### 标准用法

```bash
# 新项目（推荐：pyproject 方式）
mkdir -p ~/research/paper-2026 && cd ~/research/paper-2026
uv init --app .                 # 生成 pyproject.toml、main.py 等（已有文件时不会覆盖）
uv add numpy pandas matplotlib  # 添加依赖：写入 pyproject.toml + uv.lock，自动建 .venv
uv run python analysis.py       # 在项目环境中运行，不需要手动 activate
uv add --dev pytest ruff        # 开发/检查依赖

# 已有项目：单独建虚拟环境（venv 风格）
uv venv .venv                   # 默认用可用 Python；可加 --python 3.12 指定
source .venv/bin/activate       # 或直接用 uv run ...
uv pip install -r requirements.txt
uv pip list

# 单文件脚本：PEP 723 注释块声明依赖，uv run 自动准备环境
uv run fetch.py                 # 文件开头写 # /// script ... # dependencies = [...]

# 一次性工具 / 全局 CLI 工具（不污染项目与系统）
uvx ruff check .                # 临时运行
uv tool install yt-dlp          # 安装到 uv 工具目录（~/.local/share/uv/tools）
uv tool list
```

### 让 uv 管理 Python 版本（可选）

系统已有 3.12.3；如果项目需要指定版本或想完全脱离系统 Python：

```bash
uv python install 3.12          # 下载 uv 管理的独立 CPython
uv python list                  # 查看已装/可用的版本
uv venv --python 3.12 .venv     # 用指定版本创建环境
```

`uv python list` 目前只显示系统的 `/usr/bin/python3.12`，其他版本均为 `<download available>`；本机尚未用 uv 下载过独立 Python，也尚未安装 uv 工具。

### 给 AI 的约定

让 Claude Code / Codex / AGY 搭环境或跑 Python 时，明确要求：

- 用 `uv init` / `uv add` / `uv run` / `uv venv`，**不要** `pip install` 到系统或 `pip install --user`
- 新增依赖要更新 `pyproject.toml` 和 `uv.lock`；不要把 `.venv/` 提交进 Git
- 优先把可复现的依赖声明写进 `pyproject.toml`（或单文件脚本的 PEP 723 块），而不是只口头列包名

### AI 工具读取指令的位置（本机已配置）

把上面的约定写进各工具的**全局指令文件**，以后所有新项目都会自动遵守（2026-12-25 已写入，改前备份为 `*.bak-2026-12-25`）：

| 工具 | 全局指令文件 | 项目级文件（可选，用于覆盖版本等） |
|---|---|---|
| Claude Code | `~/.claude/CLAUDE.md` | 项目根目录 `CLAUDE.md` |
| AGY（Antigravity CLI） | `~/.gemini/GEMINI.md` | 项目根目录 `GEMINI.md`（或 `AGENTS.md`） |
| **Codex** | **`~/.codex/AGENTS.md`**（全局）；`~/AGENTS.md`（家目录通用） | 项目根目录 `AGENTS.md` |

**Codex 说明**：Codex CLI 启动时从 `~/.codex/AGENTS.md` 读取全局指令，当前工作目录（含项目根目录）的 `AGENTS.md` 追加/覆盖。本机把「Python 项目规范（uv）」写进了 `~/.codex/AGENTS.md`（第 58 行起）与 `~/AGENTS.md`，内容包括：统一用 `uv init`/`uv add`/`uv run`/`uv venv`，不用系统 pip，固定版本用 `uv python pin`，提交 `pyproject.toml` + `uv.lock`，不覆盖系统 `python3`。已运行的 Codex 会话不会热加载，重开新会话生效；某项目需要固定 3.13 等特殊规则时，在项目根目录放一个 `AGENTS.md` 即可。

详见 [新装工具入门教程.md](./新装工具入门教程.md) 的 uv 小节。

---

## 2. zsh 与命令行工具

### 按键

| 按键 | 作用 |
|---|---|
| `Ctrl-R` | atuin 历史搜索（模糊、按目录/时间过滤；`↑↓` 选，`Enter` 执行，`Tab` 改后再编辑） |
| `Ctrl-T` | fzf 文件选择（选中的路径插到命令行） |
| `Tab` / `Shift+Tab` | 进入补全菜单（menu-select）：输入 `cd ` 时候选已**自动列出**（中文可直接打，如 `cd 论` 过滤）；菜单内 `↓`/`↑`（或 `Tab`/`Shift+Tab`）移动、`Enter` 选中并**直接执行**、`Ctrl+Space` 加选（zsh-autocomplete） |
| 输入前缀后 `↑`/`↓` | 只搜索以当前输入开头的历史（`COMPLETE_IN_WORD` 光标可停在中间补全） |
| `Ctrl-X Ctrl-?` 等 | zsh 自带；`fzf-tab-debug` 在 `Ctrl-X .` |

#### 补全（zsh-autocomplete）与 Ghostty 启动 zsh

- **输入即弹候选**：打 `cd `（或 `git `、文件名等）会在下方自动列出候选；中文直接打过滤（`cd 论` → `论文/`）。
- **选目录/文件**：`Tab` 或 `Shift+Tab` 进入补全菜单（menu-select）→ `↓`/`↑`（或菜单里 `Tab`/`Shift+Tab`）移动 → `Enter` **选中并直接执行**（例：`cd ` → Tab → ↓↓ → Enter 直接进入 `论文/`）；`Ctrl+Space` 加选、`Esc` 取消。也可不按 Tab，自动弹候选时直接按 `↓` 进入列表。
- **配置位置**：`~/.zshrc` 中 `source ~/.local/share/zsh-plugins/zsh-autocomplete/zsh-autocomplete.plugin.zsh`（移除了 `compinit`），文件末尾：`bindkey '^I' menu-select`、`bindkey '^[[Z' menu-select`、`bindkey -M menuselect '^I' menu-complete`、`bindkey -M menuselect '^[[Z' reverse-menu-complete`、`bindkey -M menuselect '^M' .accept-line`；`~/.zshenv` 有 `skip_global_compinit=1`。local-tools 配方 `zsh-autocomplete` 负责更新。
- **fzf-tab 已停用**：它的三行配置和 `zsh-autocomplete` 的 source/bindkey 在 `~/.zshrc` 里互为注释，按注释取消/注释后 `exec zsh` 即可切回（`zsh-autosuggestions` 与 fzf 的 `completion.zsh` 同理）。
- **Ghostty 必须用 zsh 启动**：桌面会话的 `SHELL` 环境变量还是旧的 `/bin/bash`，Ghostty 默认先读 `$SHELL` 再查 passwd，所以曾启动 bash。已修复：`~/.config/ghostty/config` 顶部 `command = /usr/bin/zsh`，`~/.zshrc` 里 `export SHELL=/usr/bin/zsh`。改完按 `Ctrl+Shift+,` 重载或重启 Ghostty；旧标签页 `exec zsh`。验证：`echo "$TERM / $SHELL"` → `xterm-ghostty / /usr/bin/zsh`；`bindkey '^I'` → `"^I" menu-select`。

### 工具与别名

| 命令 | 实际工具 | 说明 |
|---|---|---|
| `ls` `ll` `la` `lt` | eza | 彩色列表、带 git 状态；`lt` 按修改时间 |
| `cat` / `bat` | bat（batcat 别名） | 语法高亮；配置在 `~/.config/bat/config` |
| `rg` | ripgrep | 配置在 `~/.config/ripgrep/config`：smart-case、含隐藏文件、忽略 node_modules/.git/__pycache__ |
| `fd` | fd-find（fdfind 别名） | 找文件，比 find 顺手 |
| `z 片段` / `zi` | zoxide | `z proj` 跳到最近常去的 `~/.../project`；`zi` 交互选 |
| `top` | btop | 资源监控（`htop` 也在） |
| `glow 文件.md` | glow | 终端渲染 Markdown；`glow -p` 分页 |
| `ocr 图片` | tesseract（chi_sim+eng） | 识别图片文字到剪贴板/终端 |
| `open 文件/链接` | xdg-open | 类似 macOS 的 open |
| `pbcopy` / `pbpaste` | xclip | 读写系统剪贴板（tmux `y` 复制也走 xclip） |
| `direnv` | direnv | 在项目目录放 `.envrc`（如 `export API_KEY=...`）进目录自动加载 |

atuin 数据在 `~/.atuin/data/history.db`（已导入 bash 历史）；zsh 新命令会自动记录。

---

## 3. tmux（为多 AI 并行而调）

tmux 已装（3.4），配置 `~/.tmux.conf`（旧版备份 `~/.tmux.conf.bak-2026-12-20`）。**前缀键是 `Ctrl-a`**（不是默认 Ctrl-b）。

### 按键表

| 按键 | 作用 |
|---|---|
| `Ctrl-a` `|` / `-` | 左右 / 上下分屏（都在当前目录） |
| `Ctrl-a` `c` | 新窗口（当前目录） |
| `Ctrl-a` `h j k l` 或方向键 | 切窗格 |
| `Alt+←` / `Alt+→` | 直接切上一个/下一个窗口（不用前缀） |
| `Ctrl-a` `z` | 当前窗格全屏/还原（内置） |
| `Ctrl-a` `S` | 新建命名会话；`Q` 关会话；`r` 重命名窗口；`d` 断开（内置） |
| `Ctrl-a` `x` | 关窗格（内置，会确认） |
| `Ctrl-a` `[` | 复制模式：`v` 开始选，`y` 复制到系统剪贴板（vim 键位） |
| `Ctrl-a` `e` | **弹窗终端**（当前目录，退出即关） |
| `Ctrl-a` `g` | **弹窗用 glow 看当前目录 README.md / 第一个 .md** |
| `Ctrl-a` `t` | 弹窗跑 btop |
| `Ctrl-a` `F` | **tmux-fzf 菜单**：fzf 切换/杀掉 会话、窗口、窗格（`Tab` 多选） |
| `Ctrl-a` `Ctrl-s` / `Ctrl-r` | resurrect：手动**保存** / **恢复**会话快照 |
| `Ctrl-a` `I` / `U` | TPM：安装 / 更新插件 |

### 已装插件（`~/.tmux/plugins/`，TPM 管理）

- **tpm** — 插件管理器（`~/.tmux.conf` 末尾 `set -g @plugin ...` 添加，`Ctrl-a I` 安装）
- **tmux-resurrect** + **tmux-continuum** — 会话持久化：每 10 分钟自动保存，tmux 服务器重启后自动恢复（重开窗口、窗格布局、各窗格工作目录、最近屏幕内容）。快照在 `~/.local/share/tmux/resurrect/`。AI 工具本身不会被自动重启，恢复的是 shell 和布局（需重新输入 `claude`/`codex`/`agy`，或 `codex resume --last`、`claude -c`、`agy -c` 接着聊）。
- **tmux-fzf** — `Ctrl-a F` 模糊管理一切；依赖 fzf
- 窗口活动/响铃高亮：`monitor-activity`、`monitor-bell` 已开，后台窗格有输出或响铃时窗口名变色提示

### ai-tmux：一键 AI 工作台

```bash
ai-tmux                          # 当前目录：开 3 个窗格 claude / codex / agy
ai-tmux ~/proj                   # 指定项目目录（会话名 ai-<目录名>）
ai-tmux ~/proj claude            # 只开一个 claude（全屏）
ai-tmux -n 客户A ~/proj claude codex   # 自定义会话名 + 工具
ai-tmux -d ~/proj                # 后台创建不进入，打印会话名
```

- 在 tmux 里执行会 `switch-client` 切过去，不会嵌套；在普通终端里执行会 `attach`
- 同一目录/会话名再次执行会直接进入已有会话，不会重复创建
- 配合 `Ctrl-a h/j/k/l` 在三个 agent 间切换，`Ctrl-a z` 临时放大某一个

### ai-alert：AI 需要你时提醒

已经接好两个自动钩子：

- **Claude Code**：`~/.claude/settings.local.json` 里的 `Notification`（需要你授权/输入）和 `Stop`（回合结束）钩子 → 调 `ai-alert claude`
- **Codex**：`~/.codex/config.toml` 的 `notify = ["/home/<用户名>/.local/bin/ai-alert", "codex"]`（回合完成时触发）

触发效果：① tmux 状态栏弹出 `🔔 codex · …` 消息 ② 对应**窗口名高亮橙色**（切回该窗口自动恢复）③ 桌面通知（Cinnamon 右上角）。这样三个 agent 并行时不需要一直盯着，谁完成/要授权了一目了然。

AGY 目前没有找到官方 hook 配置项，可在它跑完后手动：`ai-alert agy "agy 任务完成"`。

手动测试：
```bash
echo '{"hook_event_name":"Notification","message":"测试提醒"}' | ai-alert claude
ai-alert codex '{"type":"agent-turn-complete","last-assistant-message":"测试完成"}'
```
注意：cc-switch 切换供应商时可能重写 `~/.codex/config.toml`；若提醒失效，检查 `notify = [...]` 那一行还在不在。

### Zellij（可选体验，2026-12-20 装上）

- 安装：local-tools 配方 `zellij`（v0.46.1，静态二进制），与 tmux 互不影响——tmux 仍是默认、SSH 和服务器主力。
- 布局：`~/.config/zellij/layouts/ai-pair.kdl`（来自 parallel-ai-dev-workflow 仓库）—— `work` 标签左 58% 跑 `agy`、右 42% 跑 `codex-review`；`shell` 标签是空 shell。
- 两种布局：
  - `zai`：**两栏各半**，左 `codex` 50% / 右 `agy` 50%，`scripts/zai.kdl`，文件在 `~/.config/zellij/layouts/zai.kdl`
  - `ai-pair`（保留不变）：左 `agy` 实施 / 右 `codex-review` 审稿，`scripts/ai-pair.kdl`
- 启动：在项目目录执行 `zai`（两栏 codex|agy）或 `zaip`（原 ai-pair）（zsh 函数；会话名默认 `ai-<目录名>` / `pair-<目录名>`，也可 `zai 名字` / `zaip 名字`；已有同名会话则直接进入），等价于 `zellij --session 名字 --new-session-with-layout zai|ai-pair`。
- 离开 / 回来：`Ctrl-o` 再按 `d` 分离（后台继续跑）；`zellij ls` 看会话，`zellij attach 名字` 回来；`Ctrl-q` 结束会话。
- 默认按键：`Ctrl-p` 窗格（`n` 新窗格 / `x` 关闭 / `f` 全屏 / `hjkl` 切换 / `d` `r` 下分·右分）、`Ctrl-t` 标签（`n` 新建 / `x` 关闭 / `h` `l` 切换）、`Ctrl-n` 调整大小、`Ctrl-s` 滚动/搜索、`Ctrl-o` 会话、`Ctrl-g` 解锁。首次启动出现 Welcome 设置页，回车确认（可勾选“避免编辑器按键冲突”）或 `Ctrl+C` 跳过。
- 桌面通知：Zellij 没有内置通知环；`ai-alert` 钩子仍会弹 Cinnamon 桌面通知（不在 tmux 里所以不做窗口高亮）。

---

---

## 4. AI 工具高效用法

当前已装：`claude`（Claude Code）、`codex`（OpenAI Codex CLI）、`agy`（Google Antigravity CLI），以及 `cc-switch`（账号/供应商切换）。Claude 的 API 走本机 `127.0.0.1:15721` 代理，由 cc-switch 管理——**不要手改 `~/.claude/settings.json` 里的 env**，要换账号/供应商在 cc-switch 界面里切。

### 4.1 Claude Code

```bash
claude                       # 进入当前项目的交互会话
claude -c                    # 继续最近一次会话
claude -r                    # 从历史会话里选一个恢复（/resume 同效）
claude -p "解释这个函数"      # 单次非交互，适合脚本/管道
claude --permission-mode plan  # 只读规划模式：只分析不改文件，先看方案
claude -w 功能A              # 在独立 git worktree 里干活（并行不撞车）
claude --bg "跑一遍测试并修复"  # 后台会话；claude agents 列表 / attach / logs / stop / rm
```

交互内常用：`/help` 看全部斜杠命令；`/clear` 清空上下文开新话题；`/compact` 压缩长对话省 token；项目根放 `CLAUDE.md` 写项目约定（技术栈、测试命令、禁区），每次自动加载。

### 4.2 Codex

```bash
codex                        # 进入交互会话
codex resume --last          # 继续最近一次会话
codex resume                 # 从列表选历史会话
codex exec "任务描述"         # 非交互执行（别名 codex e）
codex review                 # 非交互代码审查
codex --worktree             # 在受管 git worktree 里打开会话
codex fork --last            # 从上次会话分叉一个新会话（试不同方案）
codex agents                 # 会话/agent 管理界面
codex doctor                 # 诊断安装、登录、配置
```

配置在 `~/.codex/config.toml`（模型、推理强度、MCP 工具、notify 提醒）。模型复杂任务可提高 reasoning effort；cc-switch 可切换 OpenAI 账号/供应商。

### 4.3 AGY（Antigravity CLI）

```bash
agy                          # 交互会话
agy -c                       # 继续最近一次会话
agy -r <会话ID>              # 恢复指定会话（agy conversations list 查看）
agy -p "任务描述"             # 单次非交互
agy --mode plan "任务"        # 只读规划模式（accept-edits / auto / plan）
agy --effort high            # 推理强度 none|low|medium|high|xhigh|max
agy usage                    # 看账号额度用量
agy conversations            # 管理保存的会话（list/clean/compact）
agy models                   # 列出可用模型
agy mcp / agy plugin         # 管理 MCP 与插件
```

⚠️ agy 之前出现过 `User location is not supported`：那是出口 IP 被 Google 地区限制，换 Clash 节点（避开港澳/共享机场节点）即可，不是软件问题。

### 4.4 让三个工具配合的高效套路

1. **一项目一会话**：`cd ~/proj && ai-tmux` → claude / codex / agy 各占一窗格，同一目录互不干扰（`Ctrl-a h/j/k/l` 切换）。
2. **同一问题三选一**：三个窗格喂同一个需求，比较谁方案/代码更好；把胜出的结论复制给另一个工具实现或审查。
3. **交叉审查**：Claude 写完，切到 codex 窗格 `codex review`；反之亦然。自己写东西时，`git diff > /tmp/d.txt` 然后让任意一个工具读 `/tmp/d.txt` 审查。
4. **同一仓库并行改代码**：不要让两个 agent 同时改同一个工作区，用 `claude -w` / `codex --worktree` 各开一个 worktree，完后自己合并。
5. **先规划后动手**：大改动先 `claude --permission-mode plan` 或 `agy --mode plan`，方案满意再执行；每个可运行的小步就 `git commit`，方便回滚。
6. **长任务放后台 + 提醒**：`claude --bg ...`，或者就在 tmux 窗格里跑然后切去干别的；ai-alert 会在完成/需授权时高亮窗口 + 桌面通知。
7. **窗格间传内容**：`Ctrl-a [` 进复制模式，`v` 选中 `y` 复制到系统剪贴板，在另一窗格 `pbpaste` 或粘贴（`Ctrl-Shift-V`）即可。文件比粘贴更可靠：让一个工具把结果写到 `out.md`，另一个直接读文件。
8. **省 token / 省额度**：换话题用 `/clear`，长对话用 `/compact`；简单查询用 `-p` 单次；用 `agy usage` 关注配额，按需在 cc-switch 切换供应商。
9. **安全**：`--dangerously-skip-permissions` / `--dangerously-bypass-approvals-and-sandbox` 只在你完全信任的隔离环境用；把 API key 放 `.envrc`（direnv）或 cc-switch，不要写进 prompt 或仓库。

### 4.5 常见问题排查

| 现象 | 排查 |
|---|---|
| `local-tools update` 某个失败 | `local-tools log` 看原因（网络/限流，稍后重试）；设置 `GITHUB_TOKEN` 可避免 GitHub API 匿名限流 |
| tmux 提醒不高亮 | 工具必须是在 tmux 会话里启动的；`echo $TMUX_PANE` 非空；见上文手动测试 |
| Claude 认证/连接报错 | 看 cc-switch 是否在运行（代理端口 15721）、当前选中的供应商 |
| agy 地区不支持 | 换 Clash 出口节点 |
| tmux 重开没恢复会话 | 确认 `~/.tmux/plugins/tmux-resurrect` 存在；`Ctrl-a Ctrl-r` 手动恢复 |

---

## 5. 文件地图

| 路径 | 内容 |
|---|---|
| `~/.local/bin/` | 用户级可执行：local-tools、ai-tmux、ai-alert、md-popup、glow、atuin、claude、codex、agy、cc-switch.AppImage … |
| `~/.config/local-tools/` | local-tools 配方与启用列表 |
| `~/.local/share/local-tools/` | 版本记录与日志 |
| `~/.local/node/` | Node.js 22（npm/codex/claude 依赖） |
| `~/.zshrc`、`~/.bash_aliases`、`~/.inputrc` | shell 配置 |
| `~/.config/bat/`、`~/.config/ripgrep/` | bat、rg 配置 |
| `~/.tmux.conf`、`~/.tmux/plugins/` | tmux 配置与插件 |
| `~/.local/share/tmux/resurrect/` | tmux 会话快照 |
| `~/.claude/settings.local.json`、`~/.claude/settings.json` | Claude 钩子（本地） / cc-switch 管理的环境 |
| `~/.codex/config.toml` | Codex 配置（含 notify 提醒） |
| `~/.config/autostart/`、`~/.xprofile` | 自启动与输入法环境 |

---

## 6. 新装工具入门教程

2026-12-20 新装的一批工具——Flameshot、CopyQ、Zathura、PDF Arranger、OCRmyPDF、ffmpeg、JetBrainsMono Nerd Font、uv、shellcheck、git-delta、lazygit、tldr、restic——的上手教程与 4 周练习计划在独立文件：

- 命令 **`guide2`** 打开（`~/Documents/新装工具入门教程.md`）

---

## 7. 快速上手上车

想最快跑起来、少看长文：命令 **`start`** 打开《快速上手：AI 效率工作流》（`~/Documents/快速上手-AI效率工作流.md`）——一页速查表 + 5 分钟走通第一条 `zai` 工作流 + AI 三件套配合套路 + 故障速查。
