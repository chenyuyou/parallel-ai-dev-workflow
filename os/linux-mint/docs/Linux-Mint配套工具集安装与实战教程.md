# Linux Mint 22.x（Ghostty + tmux）科研多 Agent 配套工具集：方案 A 安装与实战教程

> 适用环境：**Linux Mint 22.x（Ubuntu 24.04 底座，X11 Cinnamon，Bash）+ Ghostty + tmux + 本仓库 `os/linux-mint/` 脚本**。
> 安装策略：**方案 A（`apt` 底座 + 官方最新版二进制/源）**——干净、不引入额外包管理器，同时避开 Ubuntu 24.04 官方源里工具过旧的坑。
> 与 [macOS-cmux配套工具集安装与实战教程.md](../../macos-cmux/docs/macOS-cmux配套工具集安装与实战教程.md) 配套对应，两台机器的配置和习惯几乎完全一致。

---

## 一、全景图：Linux Mint 配套工具分工

| 层级 | 工具 | 一句话作用 | 备注 |
| :--- | :--- | :--- | :--- |
| **终端 + 会话层** | **`Ghostty`** + **`tmux`** | GPU 极速渲染 + 持久会话/分屏（同仓库双栏 `agy` / `codex-review`） | 对应 Mac 上的 `cmux` |
| **X11 系统胶水** | **`xclip`** + **`libnotify-bin`** | 打通 `tmux` ↔ X11 剪贴板；提供 `notify-send` 弹出 Cinnamon 原生通知 | Linux Mint X11 必装 |
| **Git 审稿与隔离** | **`git worktree`** + **`lazygit`** + **`delta`** | `worktree` 隔离同仓并行任务；`lazygit` 可视化扫改动/回退；`delta` 美化 `git diff` | 与 Mac 用法 100% 一致 |
| **科研 Python 环境** | **`uv`**（可与 `conda` 共存） | 极速隔离 Python 环境，开新 worktree 几秒复现依赖且复用硬链接缓存 | 替代缓慢的 `pip` + `venv` |
| **终端效率四小件** | **`zoxide`** + **`fzf`** + **`ripgrep`** + **`glow`** | 秒跳目录 / 模糊搜历史命令 / 极速搜代码 / 终端漂亮读 `.review/` 审稿报告 | 替代 `cd` / 上键 / `grep` / `cat` |
| **本仓库脚本** | `ai-task` / `ai-task-done` / `codex-review` / `ai-review-save` | 一键建/清 worktree + 拉起只读审稿窗格 + 抓取审稿输出落盘 | 见 `os/linux-mint/scripts/` |
| **远程服务器** | `~/.ssh/config` + 可选 **`mosh`** | SSH 连接复用秒连 + 弱网/休眠不断线 | 配合远端 `tmux` |
| **图形化补充** | **Obsidian** + **VS Code**（或 **Zed**） | Obsidian 写研究笔记；VS Code 只在看图/PDF/大 Diff 时打开 | 不拿重型 IDE 管多 Agent |

---

## 二、第一步：方案 A 一次性安装（10 分钟）

### 2.1 用 `apt` 安装稳定底座与 X11 胶水包

```bash
sudo apt update
sudo apt install -y curl wget unzip fontconfig git tmux ripgrep fzf xclip libnotify-bin mosh
```

*(假设你已装好 `Ghostty`；若未安装，可用 `flatpak install flathub com.mitchellh.ghostty` 或官方/社区 `.deb` 包。)*

### 2.2 安装 JetBrainsMono Nerd Font（防止 `lazygit` 与状态栏图标乱码）

```bash
mkdir -p ~/.local/share/fonts
curl -Lo /tmp/JetBrainsMono.zip "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip"
unzip -o /tmp/JetBrainsMono.zip -d ~/.local/share/fonts/JetBrainsMono
rm -f /tmp/JetBrainsMono.zip
fc-cache -fv
```

验证字体已注册：
```bash
fc-list | grep -i "JetBrainsMono Nerd Font" | head -n 3
```

### 2.3 从官方渠道安装最新版 CLI 搭档

```bash
# 1. uv（Python 科研环境与包管理，装到 ~/.local/bin）
curl -LsSf https://astral.sh/uv/install.sh | sh

# 2. zoxide（智能目录跳转，装到 ~/.local/bin）
curl -sS https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | bash

# 3. lazygit（GitHub 官方最新版二进制 -> /usr/local/bin）
LAZYGIT_VERSION=$(curl -s "https://api.github.com/repos/jesseduffield/lazygit/releases/latest" | grep -Po '"tag_name": *"v\K[^"]*')
curl -Lo /tmp/lazygit.tar.gz "https://github.com/jesseduffield/lazygit/releases/download/v${LAZYGIT_VERSION}/lazygit_${LAZYGIT_VERSION}_Linux_x86_64.tar.gz"
tar xf /tmp/lazygit.tar.gz -C /tmp lazygit
sudo install /tmp/lazygit -D -t /usr/local/bin/
rm -f /tmp/lazygit /tmp/lazygit.tar.gz

# 4. git-delta（GitHub 官方最新版 .deb）
DELTA_VERSION=$(curl -s "https://api.github.com/repos/dandavison/delta/releases/latest" | grep -Po '"tag_name": *"\K[^"]*')
curl -Lo /tmp/delta.deb "https://github.com/dandavison/delta/releases/download/${DELTA_VERSION}/git-delta_${DELTA_VERSION}_amd64.deb"
sudo dpkg -i /tmp/delta.deb
rm -f /tmp/delta.deb

# 5. glow（Charm 官方 apt 源，终端漂亮看 Markdown）
sudo mkdir -p /etc/apt/keyrings
curl -fsSL https://repo.charm.sh/apt/gpg.key | sudo gpg --dearmor -o /etc/apt/keyrings/charm.gpg
echo "deb [signed-by=/etc/apt/keyrings/charm.gpg] https://repo.charm.sh/apt/ * *" | sudo tee /etc/apt/sources.list.d/charm.list
sudo apt update && sudo apt install -y glow
```

### 2.4 安装本仓库脚本与 `tmux.conf`

在本仓库根目录执行：

```bash
mkdir -p ~/.local/bin
cp os/common/codex-review os/linux-mint/scripts/ai-task os/linux-mint/scripts/ai-task-done os/linux-mint/scripts/ai-doctor os/linux-mint/scripts/ai-review-save ~/.local/bin/
chmod +x ~/.local/bin/codex-review ~/.local/bin/ai-task ~/.local/bin/ai-task-done ~/.local/bin/ai-doctor ~/.local/bin/ai-review-save
ai-doctor

# 复制 tmux 配置（若已有 ~/.tmux.conf 请先备份）
cp os/linux-mint/mint-tools/tmux.conf ~/.tmux.conf
```

### 2.5 可选图形化工具

- **Obsidian**：在 Linux Mint 的「软件管理器」搜 Flatpak 版安装，或从官网下载 `.deb` 执行 `sudo dpkg -i obsidian_*.deb`。
- **VS Code**：从官网下载 `.deb` 安装（会自动配置官方 apt 更新源）。

### 2.6 一键验收安装结果

新开终端（或先执行 `export PATH="$HOME/.local/bin:$PATH"`）后运行：

```bash
for cmd in ghostty tmux lazygit delta glow zoxide rg fzf uv xclip notify-send ai-task codex-review; do
  printf "%-15s -> %s\n" "$cmd" "$(command -v "$cmd" || echo 'MISSING')"
done
```

全部显示路径即安装完成。

---

## 三、第二步：一次性配置（专为 Linux Mint Bash + X11 调校）

### 3.1 `Ghostty` 配置：`~/.config/ghostty/config`

```bash
mkdir -p ~/.config/ghostty
```

仓库维护的完整版在 [`os/linux-mint/mint-tools/ghostty-config`](../mint-tools/ghostty-config)，直接复制即可：

```bash
mkdir -p ~/.config/ghostty
cp os/linux-mint/mint-tools/ghostty-config ~/.config/ghostty/config
ghostty +validate-config
```

该配置在通用项（字体、主题 Catppuccin Mocha、内边距、`copy-on-select = both`、桌面通知、触摸板滚动、右键复制/粘贴、`Shift+Insert` 粘系统剪贴板）之外，还包含 Linux Mint/X11 的几条关键修复：

- `command = /usr/bin/zsh`：桌面会话继承的 `SHELL` 可能是旧 `/bin/bash`，避免 Ghostty 启动 bash；
- `ctrl+enter=unbind` + `f11=toggle_fullscreen`：把 Ctrl+Enter 让给 Claude Code；
- 分屏切换从 `ctrl+alt+方向键`（被 Cinnamon 工作区快捷键占用）改绑到 `super+ctrl+方向键`。

验证 Ghostty 桌面通知是否打通（右上角应弹 Cinnamon 横幅）：
```bash
printf '\033]9;Ghostty 桌面通知测试成功\033\\'
```

---

### 3.2 Shell 配置：`~/.bashrc`（避开 Mint 22 `fzf` 旧版坑）

> **关键避坑**：Linux Mint 22 通过 `apt` 安装的 `fzf` 是 0.44 版本，**不支持 `fzf --bash`**（那是 0.48+ 的参数）。必须按下面的写法加载系统自带的 `key-bindings.bash`（同时兼容新版 `fzf`）。

把以下内容追加到 `~/.bashrc` 末尾：

```bash
# ========= PATH =========
export PATH="$HOME/.local/bin:$PATH"

# ========= fzf（自动兼容 apt 0.44 版与新版） =========
if command -v fzf >/dev/null 2>&1; then
  if [ -f /usr/share/doc/fzf/examples/key-bindings.bash ]; then
    source /usr/share/doc/fzf/examples/key-bindings.bash
  elif fzf --bash >/dev/null 2>&1; then
    eval "$(fzf --bash)"
  fi
fi

# ========= zoxide（z 秒跳目录） =========
command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init bash)"

# ========= 顺手别名 =========
alias lg='lazygit'
alias review='glow -p'   # 例如：review .review/round-1.md

# ========= 长任务完成桌面弹窗（Cinnamon 原生横幅） =========
notify_done() {
  local title="${1:-任务完成}"
  local body="${2:-请切回终端查看结果}"
  if command -v notify-send >/dev/null 2>&1; then
    notify-send "$title" "$body"
  else
    printf '\033]9;%s: %s\033\\' "$title" "$body"
  fi
}
```

使配置生效：
```bash
source ~/.bashrc
```

---

### 3.3 `tmux` 剪贴板补强（已内置于 `os/linux-mint/mint-tools/tmux.conf`）

本仓库的 [os/linux-mint/mint-tools/tmux.conf](../mint-tools/tmux.conf) 已针对 Linux Mint X11 做好开箱即用的剪贴板配置，核心就靠这 4 行：

```tmux
setw -g mode-keys vi
set -g set-clipboard on
bind -T copy-mode-vi y send -X copy-pipe-and-cancel 'if [ -n "$DISPLAY" ] && command -v xclip >/dev/null 2>&1; then xclip -selection clipboard -i; else cat >/dev/null; fi'
bind -T copy-mode-vi MouseDragEnd1Pane send -X copy-pipe-and-cancel 'if [ -n "$DISPLAY" ] && command -v xclip >/dev/null 2>&1; then xclip -selection clipboard -i; else cat >/dev/null; fi'
```

- 在 Linux Mint X11 桌面：鼠标拖选松手（或在复制模式按 `y`）直接通过 `xclip` 写入系统剪贴板；
- 在无桌面的 Linux 远程服务器：自动静默走 `set-clipboard on` + `allow-passthrough on`（OSC 52 透传回本地）。

重载配置：
```bash
tmux source-file ~/.tmux.conf
```

---

### 3.4 Git 美化与全局忽略：`~/.gitconfig`

```bash
# 1. 启用 delta 高亮 + 行号 + 左右并排对比
git config --global core.pager delta
git config --global interactive.diffFilter "delta --color-only"
git config --global delta.navigate true
git config --global delta.line-numbers true
git config --global delta.side-by-side true
git config --global merge.conflictstyle zdiff3

# 2. 安全全局忽略 .review/（不覆盖已有 core.excludesfile）
IGNORE_FILE="$(git config --global --get core.excludesfile || echo "$HOME/.config/git/ignore")"
mkdir -p "$(dirname "$IGNORE_FILE")"
touch "$IGNORE_FILE"
grep -qxF '.review/' "$IGNORE_FILE" || echo '.review/' >> "$IGNORE_FILE"
```

---

### 3.5 SSH 连接远程算力服务器：`~/.ssh/config`

```sshconfig
Host gpu-box
  HostName <服务器IP或域名>
  User <你的用户名>
  ControlMaster auto
  ControlPath ~/.ssh/cm-%r@%h:%p
  ControlPersist 10m
  ServerAliveInterval 30
  ServerAliveCountMax 4
```

设置权限：`chmod 600 ~/.ssh/config`。

---

## 四、第三步：Linux Mint 高频用法速成

### 4.1 彻底解决 Linux Mint（`Ghostty` + `tmux`）复制粘贴的 4 大困境

Linux 桌面在终端里跑多窗格 AI CLI 时，复制粘贴通常有 4 个高频痛点；按上面的配置装完后，对应解法如下：

| 复制粘贴困境 | 根治做法 | 原理与效果 |
| :--- | :--- | :--- |
| **1. `tmux` 里拖选文字，松手后 `Ctrl+V` 贴不出来** | 直接用鼠标拖选后松手（已配 `MouseDragEnd1Pane` + `xclip`） | 松手即自动写入 X11 系统剪贴板，切到浏览器/Obsidian 直接 `Ctrl+V` |
| **2. 左右分屏复制时把竖线 `│` 和右边窗格一起复制进去** | **不要按 `Shift`，直接鼠标拖选**（或先 `Ctrl+b z` 临时全屏当前窗格） | `tmux` 知道窗格边界，只会选中当前这半边窗格内容，绝不串行；按住 `Shift` 拖选反而会走终端原生矩形选区 |
| **3. 习惯按 `Ctrl+C` 复制，结果误杀正在干活的 `agy`/`codex`** | **复制：划选松手即可，彻底不用按 `Ctrl+C`**；**粘贴：统一用 `Ctrl+Shift+V`**（或右键粘贴） | 把中断键 `Ctrl+C` 与复制粘贴彻底剥离 |
| **4. 几百行长日志拖到手酸 / 截屏想喂给 AI** | 长输出免手拖：`tmux capture-pane -p -S -200 \| xclip -selection clipboard -i` 或用 `ai-review-save` 落盘；**图片直接从文件管理器拖进 Ghostty 窗格** | 拖入图片会自动填入完整文件路径，`agy` / `codex` / `claude` 全部通吃 |

> **补充两种备用姿势**：
> - **跨屏键盘精确复制**：`Ctrl+b` 再按 `[` 进复制模式 → 方向键/`hjkl` 移动 → `Space` 起点 → **`y`** 写入 X11 剪贴板并退出。
> - **临时绕过 `tmux` 走 Ghostty 原生选区**：按住 **`Shift` + 鼠标拖选**（适合单窗格或已全屏时）。

### 4.2 桌面通知：不再傻等长任务

- **本地实验/构建提醒**：命令末尾串一句 `notify_done`：
  ```bash
  uv run python run_experiment.py && notify_done "仿真完成" "结果已保存到 outputs/"
  ```
- **远端 Linux 服务器提醒**：通过 SSH 进服务器 `tmux` 后，只要服务器开启了 `allow-passthrough on` 且你本地 Ghostty 开启了 `desktop-notifications = true`，远端调用 `notify_local "gpu-box" "训练完成"` 就能穿透 SSH 直接在 Mint 桌面弹出横幅。

### 4.3 `lazygit` + `delta` 验收 `agy` 改动

在项目或 worktree 目录敲 **`lg`** 打开 `lazygit`：
- `↑` / `↓`：快速浏览 `agy` 改动的文件列表（右侧自动用 `delta` 渲染高亮 Diff）；
- `Space`：暂存/取消暂存文件；`Enter` 进单文件可按块（hunk）只暂存部分修改；
- `d`：一键丢弃 `agy` 改坏的文件；
- `c`：提交；`w`：查看/切换/管理当前仓库的所有 `git worktree`；`q`：退出。

### 4.4 `uv` 配合 `git worktree` 秒建科研环境

```bash
# 新科研项目初始化
mkdir my-sim && cd my-sim
uv init --python 3.12
uv add numpy scipy matplotlib pandas pytest

# 运行代码/测试（自动用项目 .venv，不用手工激活）
uv run python main.py
uv run pytest

# 关键：用 ai-task 开新 worktree 后，进目录敲一行即可 2 秒同步出独立环境
uv sync
```

*(老项目继续用 `conda activate`，与 `uv` 互不冲突。)*

### 4.5 效率四小件日常肌肉记忆

- **`zoxide`**：`z <项目关键字>` 秒跳去过的任意目录；`zi` 配合 `fzf` 模糊挑目录。
- **`fzf`**：**`Ctrl+R`** 模糊搜索历史命令；**`Ctrl+T`** 模糊插入当前目录文件路径。
- **`ripgrep (rg)`**：`rg "关键词"` 全文秒搜代码（自动忽略 `.git`、`.venv`）；`rg -g "*.py" "def solve"` 限定文件类型。
- **`glow`**：`review .review/round-1.md`（即 `glow -p`）在终端内漂亮排版阅读审稿单和 README。

---

## 五、第四步：Linux Mint 真实科研 15 分钟串联演练

场景：在 Linux Mint 本机同时做「课题 A 新模型」和「课题 A 修画图 Bug」，并用本仓库 `os/linux-mint/scripts/` 完成 `agy` 实施 + `codex-review` 审稿闭环。

```bash
# 1. 秒跳到课题主仓库
z my-sim

# 2. 开任务 1（自动建 worktree + tmux session: ai-model-v2 + 左 agy / 右 codex-review）
ai-task model-v2 --worktree main

# 3. 切到 session 里的 shell 窗口（Ctrl+b 然后 2），同步 Python 环境
uv sync
# 切回双栏工作窗口（Ctrl+b 然后 1），在左窗格让 agy 实施

# 4. 同仓库再开任务 2（在 tmux 里直接执行 ai-task 会自动 switch-client，不会嵌套报错）
ai-task fix-plot --worktree main
```

**审稿与收尾闭环（完整用上全部工具）：**
1. 用 `Ctrl+b` 再按 `s` 在 `ai-model-v2` 和 `ai-fix-plot` 之间树状预览秒切；
2. 任务 1 的 `agy` 改完、跑通 `uv run pytest` 并停手后，先跑 `git add -N .`；
3. 切到右窗格，让只读的 `codex-review` 审 `git diff` 并直接在终端输出结构化报告；
4. 在 shell 窗口运行本仓库脚本把右窗格审稿报告落盘，并用 `glow` 快速扫一遍：
   ```bash
   ai-review-save model-v2 1
   review .review/round-1.md
   ```
5. 左窗格让 `agy` 读取 `.review/round-1.md` 核验修复，右窗格复审 `PASS`；
6. 敲 **`lg`**（`lazygit`）扫一眼最终 Diff 并按 `c` 提交；
7. 回到主仓合并分支，一键关闭 tmux + 清理 worktree：
   ```bash
   z my-sim
   git merge --no-ff task/model-v2
   ai-task-done model-v2       # 先预览将清理的资源
   ai-task-done model-v2 --yes # 确认后执行
   ```

---

## 六、Linux Mint 22.x 专属踩坑排查速查

| 现象 | 原因 | 解决办法 |
| :--- | :--- | :--- |
| `~/.bashrc` 报错 `unknown option: --bash` | Mint 22 `apt` 安装的 `fzf` 为 0.44 旧版 | 按本文 3.2 节改用 `source /usr/share/doc/fzf/examples/key-bindings.bash` |
| 敲 `uv`、`z`、`ai-task` 提示 `command not found` | `~/.local/bin` 未加入 `PATH` 或未重载 `~/.bashrc` | 确认 `~/.bashrc` 有 `export PATH="$HOME/.local/bin:$PATH"` 并执行 `source ~/.bashrc` |
| `tmux` 复制模式按 `y` 或鼠标拖选没进系统剪贴板 | 缺 `xclip` 或未更新到新版 `os/linux-mint/mint-tools/tmux.conf` | 确认已 `sudo apt install -y xclip`，并确保 `~/.tmux.conf` 含 `setw -g mode-keys vi`、`set -g set-clipboard on` 与 `MouseDragEnd1Pane` 绑定，然后 `tmux source-file ~/.tmux.conf` |
| 左右分屏复制时把中间竖线 `│` 一起复制进去了 | 按住了 `Shift` 走了终端原生矩形选区 | **不要按 `Shift`**，直接拖选走 `tmux` 单窗格选区（或先 `Ctrl+b z` 临时全屏当前窗格） |
| `lazygit` 界面出现方框 `□` 乱码 | 未装 Nerd Font 或缓存未刷新 | 按 2.2 节解压 `JetBrainsMono.zip` 到 `~/.local/share/fonts/` 并跑 `fc-cache -fv`，重启 Ghostty |
| `mosh gpu-box` 一直卡住连不上 | 服务器防火墙未开 UDP 60000-61000 | 开放 UDP 端口，或改用 `ssh -t gpu-box 'tmux attach'`（已配 `ControlMaster` 同样稳） |
| 新建 worktree 后跑 Python 报缺库 | `.venv` 不在 Git 追踪里 | 在新 worktree 目录执行 `uv sync`（2 秒硬链接复现） |
