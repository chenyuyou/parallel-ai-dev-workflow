# 多任务并行 AI 开发工作流指南（Mac + Linux 桌面 + Linux 服务器｜`agy` 实施 + `codex` 审稿）

> 本文档面向 **macOS 本地 + Linux 桌面工作站 + Linux 远程服务器** 混合开发场景，核心解决两个问题：
> 1. **如何稳定、清晰地同时推进多个项目或多个并行任务**（不混乱、不互踩文件、断线不丢进度、少“盲切”）。
> 2. **如何让 `agy` 实施与 `codex` 审稿高效协作同一个任务**（职责清晰、低摩擦交接、防锚定偏差、可复现收尾）。

---

## 一、总体架构与三条铁律

### 1.1 分平台最优工具拓扑

不必强求三端用同一套表层工具，按平台优势各取最优：

```text
┌─────────────────────────────────────────────────────────────────────────┐
│ 控制台 A：macOS 本地 ── cmux（原生多 Agent 控制台 + 通知环 Cmd+Shift+U）  │
│  ├─ Workspace 1：本地项目 / worktree（左 agy ｜ 右 codex）                │
│  └─ Workspace 2：SSH -> Linux 服务器（attach 到 tmux session）            │
├─────────────────────────────────────────────────────────────────────────┤
│ 控制台 B：Linux 桌面 ── Ghostty + Zellij（顺手布局）或 tmux（统一手感）    │
│  ├─ Tab / Session 1：本地项目 / worktree（左 agy ｜ 右 codex）            │
│  └─ Tab / Session 2：SSH -> Linux 服务器（OSC 通知穿透触发桌面横幅）      │
└────────────────────────────────────┬────────────────────────────────────┘
                                     │ SSH（本地交互 / AI 模型远程执行）
                                     ▼
┌─────────────────────────────────────────────────────────────────────────┐
│ Linux 远程服务器（持久执行底座）：tmux + git worktree                      │
│  ├─ tmux session: ai-feat1     (worktree 1 ｜ 左 agy ｜ 右 codex)        │
│  ├─ tmux session: ai-fix2      (worktree 2 ｜ 左 agy ｜ 右 codex)        │
│  └─ tmux session: exp-gpu-run  (后台长跑实验 / AI 模型非阻塞投递)          │
│     ↑ 断网/合盖/重启本地终端都不中断；allow-passthrough 透传提醒回桌面     │
└─────────────────────────────────────────────────────────────────────────┘
```

### 1.2 三条核心铁律

1. **一任务一目录**：跨项目天然隔离；**同一仓库同时做多个任务，必须使用 `git worktree`**，绝不让两个 `agy` 在同一个目录同时改文件。
2. **一任务一写一读**：同一任务里，**`agy` 是唯一写入者（Writer），`codex` 是只读审稿人（Reviewer）**。防止两个 Agent 同时修改同一份代码互相覆盖。
   - “只读”不能只写在 Prompt 里：审稿人必须用**只读沙箱**启动（见 3.3 的 `codex-review` 包装器）。
   - **冻结边界**：审稿开始到结束期间，写入者必须停手；要么让 `agy` 保持静默（同目录轻量模式），要么 `agy` 提交后继续干、审稿人看 detached 快照（快照模式，见 3.2）。
3. **用 Git 和文件交接，不用肉眼复制粘贴**：`agy` 改完留工作区改动，`codex` 直接审 `git diff`（并把长审稿意见落盘到 `.review/`），干净、准确、省 token。

---

## 二、平台环境搭建与最小可用配置

### 2.1 macOS 本地终端选型与详细配置（`cmux` 主力｜`iTerm2` / `Ghostty` / `WezTerm` 备选）

macOS 上适合多 Agent（`agy`、`codex`、`claude`）+ SSH 远程服务器的终端主要有四款，先看选型对照：

| 工具 | 定位 | 最适合你的场景 | 与本工作流的配合 |
| :--- | :--- | :--- | :--- |
| **`cmux`**（**首选**） | 基于 `libghostty` 的原生多 Agent 控制台 | **本地科研/开发多任务并行 + 兼顾 SSH 连服务器** | 左侧栏统一管本地任务和远程 `tmux` 会话，通知环 + `Cmd+Shift+U` 告别盲切 |
| **`iTerm2`**（**重度 SSH 备选**） | macOS 最成熟的全功能终端 | **重度在 Linux 服务器 `tmux` 里干活，不想背 `tmux` 快捷键** | `tmux -CC` 把远端 `tmux` 映射成 Mac 原生 Tab/分屏；Triggers 关键字弹窗提醒 |
| **`Ghostty`**（**极简备选**） | 原生 Metal GPU 极速终端 | 偏好零侧边栏极简界面、想和 Linux 桌面共享同一套配置 | 共用 `~/.config/ghostty/config`，原生 `Shift+Enter` 多行输入，可套 `Zellij`/`tmux` |
| **`WezTerm`**（**代码控备选**） | Rust + Lua 脚本化终端与复用器 | 喜欢用代码把工作区布局写进 dotfiles、跨 Mac/Linux 同步 | 用 `~/.wezterm.lua` 自定义一键双栏布局 |

> **一句话决策（本地科研 + SSH 远程 + 多 Agent）**：主力直接装 **`cmux`**；只有当你发现自己 80% 时间都在远程 Linux `tmux` 窗格里切来切去、且不想记 `Ctrl-b` 时，再额外备一个 **`iTerm2`** 跑 `tmux -CC`。

---

#### 路线 A（主力首选）：`cmux` 完整安装与配置

1. **安装与启用 CLI**：
   ```bash
   brew tap manaflow-ai/cmux
   brew install --cask cmux
   ```
   打开 `cmux` 后，按 `⌘⇧P`（Command Palette）运行 **`Shell Command: Install 'cmux' in PATH`**，即可在任意终端里调用 `cmux` CLI。

2. **共享底层渲染配置（`~/.config/ghostty/config`）**：
   `cmux` 直接读取本机的 Ghostty 配置文件（同时也能和你 Linux 桌面的 `Ghostty` 共用一份配置）：
   ```ini
   # ~/.config/ghostty/config
   font-family = "JetBrainsMono Nerd Font"
   font-size = 13
   window-padding-x = 8
   window-padding-y = 8
   confirm-close-surface = false

   # 允许 OSC 9 / OSC 777 触发通知（兼容本地 CLI 与远端 tmux allow-passthrough）
   desktop-notifications = true

   # 让 Option 键在终端里作为 Alt（方便命令行 Option+B/F 跳转单词）
   macos-option-as-alt = true
   ```

3. **核心工作流用法（本地课题 + 远程实验统一收口）**：
   - **左侧垂直栏**：每个科研课题或独立任务建一个 Workspace（自动显示目录、Git 分支、监听端口与最新提醒摘要）。
     - 本地课题：用本文 3.3 节的 `cmux-task <name> --worktree` 一键开左 `agy` + 右 `codex`。
     - 远程服务器：单独建一个 Workspace 跑 `ssh -t gpu-box 'tmux attach -t ai-xxx'`；远端 `tmux` 配好 `allow-passthrough on` 后，服务器上的 `notify_local` 会直接点亮 Mac 端 `cmux` 的提醒环。
   - **高频快捷键与 CLI**：
     - **`⌘⇧U`（`Cmd+Shift+U`）**：一键跳到下一个有新通知 / 等待授权确认的窗格（核心防盲切快捷键）。
     - 常用 CLI（适合嵌入脚本或 Agent 钩子）：
       ```bash
       cmux new-workspace
       cmux new-split right
       cmux new-split down --command "codex-review"
       cmux notify --title "任务完成" --body "agy 已完成本轮修改，可交给 codex 审稿"
       ```
   - **加分项**：自带内置浏览器窗格，写网页可视化、看本地文档/图表服务（如 Jupyter/Streamlit/本地预览）时无需切出终端，也能给 Agent 直接自测。

---

#### 路线 B（重度 SSH 连 Linux `tmux` 备选）：`iTerm2` + `tmux -CC`

```bash
brew install --cask iterm2
```

1. **杀手锏：`tmux -CC`（Control Mode）**
   连远程 Linux 服务器时，不用普通 `tmux attach`，改用：
   ```bash
   ssh -t gpu-box 'tmux -CC new -A -s ai-demo'
   ```
   - 远端服务器的 `tmux` 窗口和分屏会**直接映射成 macOS 原生 Tab 和原生分屏**；
   - 直接用 Mac 原生 `⌘D`（左右分屏）、`⌘⇧D`（上下分屏）、`⌘T`（新建远端窗口）、鼠标滚轮和 `⌘C` 复制，**完全不用背 `Ctrl-b` 和 copy-mode**；
   - 合盖断网或关闭 iTerm2，远端 `tmux` 里的 `agy` / `codex` / 训练脚本照常运行，重连后原样恢复全部原生窗格。
   - *(小建议：在 iTerm2 `Settings → General → tmux` 里勾选 “Open tmux windows as tabs in existing window”，避免每次连上来弹一堆独立窗口。)*

2. **AI 专属提效设置**：
   - **Triggers 自动提醒**：`Settings → Profiles → Advanced → Triggers → Edit`，添加正则（例如 `Approval needed|CHANGES_REQUESTED|PASS|WAITING`），Action 选 `Post Notification`，即使某些 CLI 不支持 OSC 也能在后台弹出 macOS 系统通知。
   - **Profiles 视觉隔离**：为 `gpu-box` 建一个独立 Profile（加右上角 Badge 如 `GPU-SERVER` 或微调背景色），一眼区分本地与远端，防止误删本地/远端文件。

---

#### 路线 C（极简轻量 / 与 Linux 桌面 100% 同手感）：`Ghostty`

```bash
brew install --cask ghostty
```

- 直接复用上面的 `~/.config/ghostty/config`；原生支持 `Shift+Enter` 多行输入（给 `agy`/`codex`/`claude` 写结构化长 Prompt 非常顺手），原生支持桌面通知与极速 Metal 分屏（`⌘D` / `⌘⇧D`）。
- 如果想要更强的会话恢复或声明式双栏布局，可以直接在 Mac 版 `Ghostty` 里装本地 `Zellij` 或 `tmux`，完全复用本文的 `ai-pair.kdl` / `zj-task` 或 `ai-task`。

---

#### 路线 D（Lua 代码化配置）：`WezTerm`

```bash
brew install --cask wezterm
```

- 全部配置与快捷键写在 `~/.wezterm.lua`，适合习惯把分屏布局、SSH 域和主题全部写成代码并跨 macOS / Linux 同步的用户。

---

### 2.2 Linux 本地桌面：`Ghostty` + `Zellij`（或 `tmux`）

Linux 桌面没有 `cmux`，最优替代是 **底层同源的 GPU 终端 `Ghostty`**，配合两种复用层路线二选一：
- **路线 A（现代顺手、不想背老快捷键）**：`Ghostty` + **`Zellij`**（声明式 KDL 布局模板、开箱会话自动复活、底部快捷键提示）。
- **路线 B（和 Linux 服务器肌肉记忆完全一致）**：`Ghostty` + **`tmux`**（直接复用下面 2.3 节的 `.tmux.conf` 和 3.3 节的 `ai-task` 脚本）。
- *(可选图形化补充：如果你偏好点鼠标看多分支可视化 Diff 审稿，Linux 桌面可额外安装 **Paradev（原 Superset）**。)*

#### 1. 安装 `Ghostty` 并开启桌面通知

```bash
# Arch Linux
sudo pacman -S ghostty

# Ubuntu / Debian（推荐 Flatpak，或使用社区 deb 安装脚本）
flatpak install flathub com.mitchellh.ghostty
```

写入 `~/.config/ghostty/config`：

```ini
font-family = "JetBrainsMono Nerd Font"
font-size = 13
window-padding-x = 8
window-padding-y = 8
confirm-close-surface = false

# 关键：允许终端 OSC 9 / OSC 777 触发 Linux 原生桌面横幅（GNOME / KDE / dunst / mako）
desktop-notifications = true
```

验证桌面通知是否打通（运行后应弹出系统通知横幅）：
```bash
printf '\033]9;Ghostty 通知测试成功\033\\'
```

> 本地长任务或脚本结束时，既可以直接发上面的 OSC 9，也可以直接用 `notify-send "任务完成" "agy 已完成修改，待 codex 审稿"`（需安装 `libnotify-bin` / `libnotify`）。

#### 2. 如果选 `Zellij`：一键「左 `agy` ｜ 右 `codex`」KDL 布局模板

安装 `Zellij`（Arch: `sudo pacman -S zellij`；Ubuntu 可用 `cargo install --locked zellij` 或从 GitHub Releases 下单二进制放入 `~/.local/bin/`），然后新建布局文件 `~/.config/zellij/layouts/ai-pair.kdl`：

```kdl
layout {
    default_tab_template {
        children
        pane size=1 borderless=true {
            plugin location="zellij:compact-bar"
        }
    }

    tab name="work" focus=true {
        pane split_direction="vertical" {
            // 左侧 58%：agy 实施（默认焦点）
            pane size="58%" name="agy-impl" command="agy" focus=true
            // 右侧 42%：codex 审稿
            pane size="42%" name="codex-review" command="codex-review"
        }
    }

    // 独立 tab 跑测试 / git diff / 临时 claude
    tab name="shell" {
        pane name="shell"
    }
}
```

使用方式：
- 在任意项目目录执行 `zellij --new-session-with-layout ai-pair --session ai-demo` 即可拉起整套双栏工作区。
- 常用键位：`Ctrl+p`（窗格操作）、`Ctrl+t`（Tab 操作）、`Ctrl+o`（Session 管理与脱离）、**`Ctrl+g`（切换 Locked 模式——当 `agy` / `codex` / `nvim` 快捷键和 Zellij 冲突时按一下即可把所有按键透传给内部程序）**。

---

### 2.3 Linux 服务器：`tmux` 极简顺手配置

将以下配置保存到 Linux 服务器的 `~/.tmux.conf`（需 `tmux >= 3.2`，可用 `tmux -V` 检查）：

```tmux
# ========= 基础手感 =========
# 鼠标支持（滚轮翻历史、点击切窗格、拖拽调边框）
set -g mouse on
# 大历史缓冲，方便回看 Agent 长输出
set -g history-limit 50000
# 复制模式里按 y 直接把选中内容写入系统剪贴板（X11 需 xclip；Wayland 换 wl-copy）
# 另外：开启 mouse 后，按住 Shift 拖选才会走终端自己的选区复制
bind -T copy-mode-vi y send -X copy-pipe-and-cancel "xclip -selection clipboard -i"

# 窗口/窗格编号从 1 开始，更符合键盘布局
set -g base-index 1
setw -g pane-base-index 1
set -g renumber-windows on
# 真彩色支持（保证 agy / codex / claude TUI 正常渲染）
set -g default-terminal "tmux-256color"
set -ag terminal-overrides ",xterm-256color:RGB,xterm-ghostty:RGB"
# 消除 Esc 延迟
set -sg escape-time 10

# ========= 顺手快捷键 =========
# 可选：如果嫌 Ctrl-b 难按，取消下面三行注释改为 Ctrl-a
# unbind C-b
# set -g prefix C-a
# bind C-a send-prefix

# 用 | 和 - 直观分屏，并继承当前目录
bind | split-window -h -c "#{pane_current_path}"
bind - split-window -v -c "#{pane_current_path}"
# 新建窗口继承当前目录
bind c new-window -c "#{pane_current_path}"
# 快速重载配置
bind r source-file ~/.tmux.conf \; display-message "tmux config reloaded"

# ========= 多任务通知透传（关键） =========
# 允许远端 CLI 的 OSC 通知穿透 tmux 到 Mac 的 cmux / Ghostty
set -g allow-passthrough on
set -ga update-environment TERM_PROGRAM
# 监控后台窗口动静，在状态栏提示
setw -g monitor-activity on
set -g visual-activity off

# ========= 简洁状态栏 =========
set -g status-interval 5
set -g status-left-length 40
set -g status-left "[#S] "
set -g status-right "%m-%d %H:%M"
```

生效方式：
```bash
tmux source-file ~/.tmux.conf
```

#### 从 Linux 服务器的 tmux 内主动向本地桌面（Mac `cmux` / Linux `Ghostty`）发提醒

把下面函数加到 Linux 服务器的 `~/.bashrc` 或 `~/.zshrc` 中，任何长命令/脚本跑完后调用 `notify_local "任务名" "已完成"`，就会穿透 SSH + tmux 直接点亮 Mac `cmux` 的提醒环或弹出 Linux `Ghostty` 桌面通知：

```bash
notify_local() {
  local title="${1:-Linux Server}"
  local body="${2:-Task finished}"
  if [ -n "$TMUX" ]; then
    local pane_tty
    pane_tty=$(tmux display-message -p '#{pane_tty}')
    printf '\ePtmux;\e\e]777;notify;%s;%s\a\e\\' "$title" "$body" > "$pane_tty"
  else
    printf '\e]777;notify;%s;%s\a' "$title" "$body"
  fi
}
```

---

### 2.4 本地（Mac / Linux 桌面）→ Linux 服务器的 SSH 保活与提速配置

在 Mac 或 Linux 桌面本地的 `~/.ssh/config` 中添加（以服务器别名 `gpu-box` 为例）：

```sshconfig
Host gpu-box
  HostName <你的服务器IP或域名>
  User <你的用户名>
  # 连接复用：后续再开 SSH 秒连，也方便 AI 模型/脚本频繁访问
  ControlMaster auto
  ControlPath ~/.ssh/cm-%r@%h:%p
  ControlPersist 10m
  # 心跳保活，防止空闲断线
  ServerAliveInterval 30
  ServerAliveCountMax 4
```

> **提示**：如果你经常在弱网/频繁切换 Wi-Fi 环境下连服务器，可以在两端安装 `mosh`，配合服务器上的 `tmux` 基本实现“永不断线”。

---

### 2.5 当「AI 模型 / 自动化工具」通过 SSH 访问 Linux 服务器时

你提到不仅人会通过 SSH 连服务器，**AI 模型（或本地 Agent）也会通过 SSH 访问 Linux**。为了让“人”和“AI”共享同一个现场、不互相踩脚，建议遵守以下约定：

| 任务类型 | 推荐执行方式 | 原因 |
| :--- | :--- | :--- |
| 短命令（查看日志、`git status`、快速单测） | 直接非交互 SSH：`ssh gpu-box 'cd /path && ...'` | 立即返回退出码与输出，干净无残留 |
| 长任务（模型训练、编译、远程跑代码、后台服务） | **先丢进命名 `tmux` session**，绝不阻塞单条 SSH | 防止 SSH 超时中断导致任务被杀；你人随时能 `tmux attach` 接管现场 |

**AI 模型远程投递与巡检标准命令：**
```bash
# 1. 后台创建命名 session 并运行任务（不阻塞）
ssh gpu-box 'tmux new-session -d -s exp-train "cd ~/proj && python train.py; exec bash"'

# 2. AI 随时无侵入抓取最新 80 行输出（不需要 attach）
ssh gpu-box 'tmux capture-pane -t exp-train -p -S -80'

# 3. 检查哪些 session 正在运行
ssh gpu-box 'tmux list-sessions'
```

这样一来，AI 模型可以自己投递并轮询结果，你本人也可以随时在 Mac 的 `cmux` 里 `ssh -t gpu-box 'tmux attach -t exp-train'` 直接看现场甚至接手操作。

---

## 三、如何多个项目 / 多个任务同时进行

### 3.1 场景 A：同时推进多个不同项目（Project A / B / C）

- **在 Mac 本地**：每个项目在 `cmux` 建一个独立 Workspace，命名清楚（如 `paper-sim`、`web-tool`）。
- **在 Linux 服务器**：每个项目一个独立 `tmux session`（如 `projA`、`projB`）。
  - 常用快捷键：
    - `prefix + s`：打开树状 Session 列表，方向键实时预览每个项目所有窗格，回车秒切。
    - `prefix + d`：优雅脱离当前 Session（后台继续跑）。
    - `prefix + z`：临时全屏当前窗格，再按一次还原（看长 Diff 或长日志极好用）。
- **最佳实践（把本地和远程统一到同一个控制面）**：
  - 在 Mac 的 `cmux` 左侧栏里，Workspace 1～2 放本地项目，Workspace 3～4 分别跑 `ssh -t gpu-box 'tmux attach -t projA'` 和 `ssh -t gpu-box 'tmux attach -t projB'`。
  - **效果**：无论任务跑在 Mac 还是 Linux，你在眼前看到的都是同一份垂直任务清单，哪里完成提醒就 `Cmd+Shift+U` 切过去处理。

---

### 3.2 场景 B：同一个仓库同时做多个任务（`git worktree` 完整实战）

如果你要在一个仓库里同时做「任务 1：重构算法」和「任务 2：修数据解析 Bug」，**绝对不要在同一个目录开两个 `agy`**。正确做法是用 `git worktree` 为每个任务检出独立目录和独立分支（共享同一个 `.git` 对象库，秒级创建，不重复克隆）。

#### 1. 先理清边界：什么时候共享 worktree，什么时候分 worktree？
- **同一个任务里的 `agy`（写）和 `codex`（审）**：有两种模式，按任务大小选——
  - **模式 A：同目录轻量模式**（`ai-task` 默认）。两者共享同一个 worktree，`codex` 直接审工作区的 `git diff`。**前提是进入审稿后 `agy` 必须停手**，直到 `codex` 给出报告；否则 `codex` 读到的是改到一半的中间状态，审稿结论不可复现。
  - **模式 B：快照审查模式**（大改动 / 长时间迭代推荐）。`agy` 提交一个检查点，`codex` 在独立 detached worktree 里审 `git diff main...HEAD`（固定 commit 的快照）；审稿期间 `agy` 可以继续干下一阶段，互不干扰。命令见 3.2 第 5 步。
- **同一个仓库里的不同并行任务（任务 1 vs 任务 2）**：**各自独占一个 worktree + 独立分支**，互不干扰。

```text
~/projects/myrepo              (main 分支，保持干净，只做合并/基线)
~/worktrees/myrepo-algo        (分支 task/algo   ｜ 左 agy + 右 codex)
~/worktrees/myrepo-parser      (分支 task/parser ｜ 左 agy + 右 codex)
```

#### 2. 完整生命周期命令（创建 → 补环境 → 同步主分支 → 合并清理）

```bash
# 1) 创建并行任务的 worktree + 新分支（统一放到 ~/worktrees/，不污染主目录）
mkdir -p ~/worktrees
cd ~/projects/myrepo
git worktree add -b task/algo ~/worktrees/myrepo-algo main
git worktree add -b task/parser ~/worktrees/myrepo-parser main

# 2) 查看当前所有活跃的 worktree 及其分支
git worktree list

# 3) 如需共享未纳入 Git 的本地文件（如 .env、大数据集、本地配置），用软链接而不是拷贝
ln -s ~/projects/myrepo/.env ~/worktrees/myrepo-algo/.env
ln -s ~/projects/myrepo/data ~/worktrees/myrepo-algo/data
# 注：Python 环境优先复用同一个 conda / uv / 公共 venv；若依赖不同再单独建 venv

# 4) 当 main 分支被其他任务合并更新后，在当前 worktree 内同步最新代码（二选一）
cd ~/worktrees/myrepo-algo
git rebase main          # 推荐：提交历史线性干净
# 或 git merge main      # 冲突多、不想改写历史时用

# 5) 任务审稿通过后，回到主仓库合并并彻底清理
cd ~/projects/myrepo
git checkout main
git merge --no-ff task/algo            # 或推送分支走 PR 合并
git worktree remove ~/worktrees/myrepo-algo
git branch -d task/algo
git worktree prune                     # 清理残留的无效 worktree 元数据
```

**快照审查模式（模式 B）的额外命令：**

```bash
# agy 在 ~/worktrees/myrepo-algo 提交检查点后，创建只读快照（detached HEAD）
git -C ~/projects/myrepo worktree add --detach ~/worktrees/myrepo-algo-review task/algo

# 在快照目录里让 codex 审：git diff main...HEAD
cd ~/worktrees/myrepo-algo-review

# agy 之后又提交了新检查点，刷新快照
git -C ~/worktrees/myrepo-algo-review checkout --detach task/algo

# 收尾时一起删除
git -C ~/projects/myrepo worktree remove --force ~/worktrees/myrepo-algo-review
```

#### 3. 使用 `git worktree` 的 4 个常见坑
- **同一分支不能被两个 worktree 同时检出**：Git 会直接报错（保护机制），所以每个 worktree 必须开独立分支（例如 `task/<任务名>`）。
- **主仓库尽量一直停在 `main`（或只读状态）**：不要一边在主仓库直接写代码、一边把 `main` 当作 worktree 合并目标，容易切分支冲突。
- **未追踪的大文件不会自动带过去**：`.env`、模型权重、数据集等默认不在新 worktree 里，按上面第 3 步用 `ln -s` 链接过去（注意：只读共享没问题，如果是会写入的输出目录请各写各的）。
- **手动 `rm -rf` 删目录后会留残渣**：永远优先用 `git worktree remove <路径>`；如果已经手动删了目录，跑一次 `git worktree prune` 清理 Git 记录。

---

### 3.3 一键启停脚本：自动建/清 worktree + 拉起「左 `agy` ｜ 右 `codex`」

#### Linux 服务器版：`ai-task`（启动）与 `ai-task-done`（收尾清理）

0. **`~/.local/bin/codex-review`**（只读审稿包装器，`chmod +x`）：

```bash
#!/usr/bin/env bash
# 只读审稿用的 codex 包装器；只读沙箱参数请按你安装的 codex 版本用 `codex --help` 校准
exec codex -s read-only "$@"
```

1. **`~/.local/bin/ai-task`**（`chmod +x ~/.local/bin/ai-task`）：

```bash
#!/usr/bin/env bash
set -euo pipefail

# 用法：
#   1) 新建独立项目任务（在当前目录直接起 session）：
#      ai-task <任务名>
#   2) 基于当前 Git 仓库新建隔离 worktree + 分支并起 session：
#      ai-task <任务名> --worktree [基准分支，默认当前 HEAD]
#
# 环境变量：
#   AI_WT_ROOT        worktree 根目录（默认 ~/worktrees）
#   AGY_CMD           实施者启动命令（默认 agy）
#   CODE_REVIEW_CMD   审稿人启动命令（默认 codex-review，见下方只读包装器）

if [ $# -lt 1 ]; then
  echo "用法: ai-task <task-name> [--worktree [base-branch]]"
  exit 1
fi

TASK_NAME="$1"
USE_WT="${2:-}"
BASE_REF="${3:-HEAD}"
SESSION_NAME="ai-${TASK_NAME}"
TARGET_DIR="$(pwd)"
WT_ROOT="${AI_WT_ROOT:-${HOME}/worktrees}"
AGY_CMD="${AGY_CMD:-agy}"
CODE_REVIEW_CMD="${CODE_REVIEW_CMD:-codex-review}"

if [ "$USE_WT" = "--worktree" ]; then
  REPO_ROOT="$(git rev-parse --show-toplevel)"
  REPO_NAME="$(basename "$REPO_ROOT")"
  mkdir -p "$WT_ROOT"
  TARGET_DIR="${WT_ROOT}/${REPO_NAME}-${TASK_NAME}"
  BRANCH_NAME="task/${TASK_NAME}"

  if [ ! -d "$TARGET_DIR" ]; then
    git -C "$REPO_ROOT" worktree add -b "$BRANCH_NAME" "$TARGET_DIR" "$BASE_REF"
    # 如果主仓存在 .env，自动软链接过去（按需增删其他共享只读文件）
    [ -f "${REPO_ROOT}/.env" ] && ln -sf "${REPO_ROOT}/.env" "${TARGET_DIR}/.env"
  fi
fi

if tmux has-session -t "$SESSION_NAME" 2>/dev/null; then
  echo "Session ${SESSION_NAME} 已存在，直接进入..."
  # 在 tmux 里调用时用 switch-client 切换；在普通终端里才 attach
if [ -n "${TMUX:-}" ]; then
  tmux switch-client -t "$SESSION_NAME"
else
  exec tmux attach -t "$SESSION_NAME"
fi
fi

# 创建主窗口：左 58% 跑 agy（实施），右 42% 跑 codex（审稿）
# 用 #{pane_id} 定位窗格，不依赖用户的 pane-base-index 配置
tmux new-session -d -s "$SESSION_NAME" -n "work" -c "$TARGET_DIR"
LEFT_PANE="$(tmux list-panes -t "${SESSION_NAME}:work" -F '#{pane_id}' | head -n1)"
RIGHT_PANE="$(tmux split-window -h -p 42 -t "$LEFT_PANE" -P -F '#{pane_id}' -c "$TARGET_DIR")"

# 审稿人默认用只读包装器启动：Prompt 里的“不要改代码”只是建议，沙箱才是边界
tmux send-keys -t "$LEFT_PANE" "$AGY_CMD" C-m
tmux send-keys -t "$RIGHT_PANE" "$CODE_REVIEW_CMD" C-m

# 再开一个独立的 shell 窗口专门跑测试 / git 操作 / 临时 claude
tmux new-window -t "$SESSION_NAME" -n "shell" -c "$TARGET_DIR"
tmux select-window -t "${SESSION_NAME}:work"
tmux select-pane -t "$LEFT_PANE"

# 在 tmux 里调用时用 switch-client 切换；在普通终端里才 attach
if [ -n "${TMUX:-}" ]; then
  tmux switch-client -t "$SESSION_NAME"
else
  exec tmux attach -t "$SESSION_NAME"
fi
```

2. **`~/.local/bin/ai-task-done`**（任务合并完成后，一键关 `tmux` + 删 worktree + 安全删已合入分支）：

```bash
#!/usr/bin/env bash
set -euo pipefail

# 用法（在主仓库目录下运行）：
#   ai-task-done <任务名> [--keep-branch]

if [ $# -lt 1 ]; then
  echo "用法: ai-task-done <task-name> [--keep-branch]"
  exit 1
fi

TASK_NAME="$1"
KEEP_BRANCH="${2:-}"
SESSION_NAME="ai-${TASK_NAME}"
REPO_ROOT="$(git rev-parse --show-toplevel)"
REPO_NAME="$(basename "$REPO_ROOT")"
WT_ROOT="${AI_WT_ROOT:-${HOME}/worktrees}"
TARGET_DIR="${WT_ROOT}/${REPO_NAME}-${TASK_NAME}"
REVIEW_DIR="${WT_ROOT}/${REPO_NAME}-${TASK_NAME}-review"
BRANCH_NAME="task/${TASK_NAME}"

# 1. 先检查 worktree 是否有未提交改动，防止误删
if [ -d "$TARGET_DIR" ] && [ -n "$(git -C "$TARGET_DIR" status --porcelain)" ]; then
  echo "错误：${TARGET_DIR} 还有未提交的改动，请先提交或清理后再执行！"
  exit 1
fi

# 2. 关闭对应 tmux session
if tmux has-session -t "$SESSION_NAME" 2>/dev/null; then
  tmux kill-session -t "$SESSION_NAME"
  echo "已关闭 tmux session: ${SESSION_NAME}"
fi

# 3. 移除只读审查快照（可能带未跟踪的审稿文件，强制删）与任务 worktree
if [ -d "$REVIEW_DIR" ]; then
  git -C "$REPO_ROOT" worktree remove --force "$REVIEW_DIR"
  echo "已移除审查快照: ${REVIEW_DIR}"
fi
if [ -d "$TARGET_DIR" ]; then
  git -C "$REPO_ROOT" worktree remove "$TARGET_DIR"
  echo "已移除 worktree: ${TARGET_DIR}"
fi
git -C "$REPO_ROOT" worktree prune

# 4. 默认只安全删除已合并的分支（-d，未合并时会拒绝删除）
if [ "$KEEP_BRANCH" != "--keep-branch" ] && git -C "$REPO_ROOT" show-ref --verify --quiet "refs/heads/${BRANCH_NAME}"; then
  git -C "$REPO_ROOT" branch -d "$BRANCH_NAME"
  echo "已删除分支: ${BRANCH_NAME}"
fi
```

#### Mac 本地版：`cmux` 配合 worktree 快速启停

在 Mac 的 `~/.zshrc` 中添加 `cmux-task`（建 worktree + 开双窗格）与 `cmux-task-done`（安全清理 worktree 与分支）：

```zsh
cmux-task() {
  local task_name="$1"
  local use_wt="${2:-}"
  local base_ref="${3:-HEAD}"
  if [[ -z "$task_name" ]]; then
    echo "用法: cmux-task <task-name> [--worktree [base-branch]]"
    return 1
  fi

  local target_dir="$(pwd)"
  if [[ "$use_wt" == "--worktree" ]]; then
    local repo_root="$(git rev-parse --show-toplevel)"
    local repo_name="$(basename "$repo_root")"
    mkdir -p "$HOME/worktrees"
    target_dir="$HOME/worktrees/${repo_name}-${task_name}"
    if [[ ! -d "$target_dir" ]]; then
      git -C "$repo_root" worktree add -b "task/${task_name}" "$target_dir" "$base_ref"
      [[ -f "${repo_root}/.env" ]] && ln -sf "${repo_root}/.env" "${target_dir}/.env"
    fi
  fi

  cmux new-workspace
  # 在当前新工作区进入目标目录启动 agy，并向右分屏启动 codex
  cd "$target_dir"
  cmux new-split right --command "cd '$target_dir' && codex-review"
  agy
}

cmux-task-done() {
  local task_name="$1"
  local keep_branch="${2:-}"
  if [[ -z "$task_name" ]]; then
    echo "用法: cmux-task-done <task-name> [--keep-branch]"
    return 1
  fi

  local repo_root="$(git rev-parse --show-toplevel)"
  local repo_name="$(basename "$repo_root")"
  local target_dir="$HOME/worktrees/${repo_name}-${task_name}"
  local branch_name="task/${task_name}"

  if [[ -d "$target_dir" ]] && [[ -n "$(git -C "$target_dir" status --porcelain)" ]]; then
    echo "错误：${target_dir} 还有未提交的改动，请先提交或清理！"
    return 1
  fi

  if [[ -d "$target_dir" ]]; then
    git -C "$repo_root" worktree remove "$target_dir"
    git -C "$repo_root" worktree prune
  fi
  if [[ "$keep_branch" != "--keep-branch" ]] && git -C "$repo_root" show-ref --verify --quiet "refs/heads/${branch_name}"; then
    git -C "$repo_root" branch -d "$branch_name"
  fi
}
```

#### Linux 本地桌面版（`Zellij` 路线）：`zj-task` 与 `zj-task-done`

> 如果你在 Linux 桌面选的是 **`Ghostty + tmux`**，直接复用上面 Linux 服务器版的 `ai-task` / `ai-task-done` 即可；如果选的是 **`Ghostty + Zellij`**，把下面两个函数加到 `~/.bashrc` 或 `~/.zshrc`：

```bash
zj-task() {
  local task_name="$1"
  local use_wt="${2:-}"
  local base_ref="${3:-HEAD}"
  if [ -z "$task_name" ]; then
    echo "用法: zj-task <task-name> [--worktree [base-branch]]"
    return 1
  fi

  local session_name="ai-${task_name}"
  local target_dir="$(pwd)"
  if [ "$use_wt" = "--worktree" ]; then
    local repo_root="$(git rev-parse --show-toplevel)"
    local repo_name="$(basename "$repo_root")"
    mkdir -p "$HOME/worktrees"
    target_dir="$HOME/worktrees/${repo_name}-${task_name}"
    if [ ! -d "$target_dir" ]; then
      git -C "$repo_root" worktree add -b "task/${task_name}" "$target_dir" "$base_ref"
      [ -f "${repo_root}/.env" ] && ln -sf "${repo_root}/.env" "${target_dir}/.env"
    fi
  fi

  # 若同名 session 已存在则直接进入，否则按 ai-pair.kdl 布局创建
  if zellij list-sessions --no-formatting 2>/dev/null | awk '{print $1}' | grep -qx "$session_name"; then
    zellij attach "$session_name"
  else
    (cd "$target_dir" && zellij --session "$session_name" --new-session-with-layout ai-pair)
  fi
}

zj-task-done() {
  local task_name="$1"
  local keep_branch="${2:-}"
  if [ -z "$task_name" ]; then
    echo "用法: zj-task-done <task-name> [--keep-branch]"
    return 1
  fi

  local session_name="ai-${task_name}"
  local repo_root="$(git rev-parse --show-toplevel)"
  local repo_name="$(basename "$repo_root")"
  local target_dir="$HOME/worktrees/${repo_name}-${task_name}"
  local branch_name="task/${task_name}"

  if [ -d "$target_dir" ] && [ -n "$(git -C "$target_dir" status --porcelain)" ]; then
    echo "错误：${target_dir} 还有未提交的改动，请先提交或清理！"
    return 1
  fi

  zellij delete-session --force "$session_name" 2>/dev/null || true
  if [ -d "$target_dir" ]; then
    git -C "$repo_root" worktree remove "$target_dir"
    git -C "$repo_root" worktree prune
  fi
  if [ "$keep_branch" != "--keep-branch" ] && git -C "$repo_root" show-ref --verify --quiet "refs/heads/${branch_name}"; then
    git -C "$repo_root" branch -d "$branch_name"
  fi
}
```

### 3.4 多任务并发的健康上限

- **高互动开发任务（需要你审稿和拍板）**：建议同时保持 **2～4 个**。再多的话瓶颈不在 AI，而在你切换上下文的大脑带宽。
- **后台长跑任务（训练、批量跑实验、纯调研）**：可以挂在 Linux `tmux` 里多跑几个，靠通知回调驱动，不占主注意力。
- **及时清场**：任务合入后立刻 `tmux kill-session` + `git worktree remove`，保持侧边栏/会话列表永远只剩“真正在推进的任务”。

---

## 四、核心 SOP：如何用 `agy` 实施 + `codex` 审稿同一个任务

这是整个工作流最值钱的部分。记住一个核心原则：

> **不要让 `agy` 和 `codex` 靠你人肉来回复制长对话；让它们以「同一个工作目录 + Git Diff + `.review/` 审稿单」作为客观事实接口。**

### 4.1 一次性准备：全局忽略 `.review/` 目录

为了避免审稿过程产生的临时文件被误提交进仓库，在 Mac 和 Linux 上都执行一次：

```bash
# 不要直接覆盖已有的 core.excludesfile：优先追加到已配置的文件，
# 没配置时使用 Git 默认读取的 XDG ignore 文件
EXCL="$(git config --global --get core.excludesfile || true)"
EXCL="${EXCL:-${XDG_CONFIG_HOME:-$HOME/.config}/git/ignore}"
mkdir -p "$(dirname "$EXCL")"
grep -qxF '.review/' "$EXCL" 2>/dev/null || echo '.review/' >> "$EXCL"
echo "已确保 .review/ 被忽略: $EXCL"
```

---

### 4.2 标准 5 步协作闭环

每个任务空间内固定布局：**左窗格 = `agy`（实施者）**，**右窗格 = `codex`（审稿人）**，两者位于**同一个目录 / 同一个 worktree**。

```text
Step 0: 干净基线 (git status clean 或新 worktree)
   │
   ▼
Step 1: [左 agy] 理解需求 -> 写方案/改代码 -> 跑测试自检
   │     (可选：大改动前先让 codex 审一遍方案再动手)
   ▼
Step 2: 冻结本轮快照 (agy 停手 + git add -N . 让新文件进入 diff；大改动也可提交后走快照模式)
   │
   ▼
Step 3: [右 codex] 只读审稿 git diff -> 输出分级问题（随后 ai-review-save 落盘到 .review/round-1.md）
   │     (不喂 agy 的解释废话，防止锚定偏差！)
   ▼
Step 4: [左 agy] 读 .review/round-1.md -> 逐条核实 -> 修复合理项 / 反驳误判项 -> 复测
   │
   ▼
Step 5: [右 codex] 复审最新 diff -> 确认 P0/P1 清零、无回归 -> 提交合并 & 清理 worktree
```

---

### 4.3 每一步的具体做法与可直接复制的 Prompt 模板

#### Step 0：保证干净起点
开工前确认 `git status` 是干净的（或刚用 `git worktree add` 切出新分支）。这样后面每一轮 `git diff` 里的每一行都属于当前任务，不会混进无关改动。

#### Step 1：左窗格 `agy` 实施
- 复杂任务先让 `agy` 列出修改计划（涉及哪些文件、核心思路、验收测试怎么跑），你确认后再改代码。
- `agy` 改完并跑通测试后，**先停在工作区，不要急着 push**。
- **关键小技巧**：如果本轮新建了尚未追踪的文件，`git diff` 默认看不到它们。在审稿前顺手执行一句（或让 `agy` 执行）：
  ```bash
  git add -N .
  ```
  （`-N` 即 `--intent-to-add`，不会真正暂存内容，但能让 `git diff` 完整包含所有新建文件！）

#### Step 2：冻结 + 右窗格 `codex` 独立审稿（核心技巧：冻结边界 + 防锚定）

**冻结检查（同目录模式必做）**：进入这一步后不要再给左窗格 `agy` 发任何任务，等 `codex` 输出报告后再继续；如果 `agy` 还在跑长任务，就先等它结束，或改用 3.2 的快照审查模式（`agy` 提交检查点，`codex` 看 detached 快照）。

- **千万不要**把 `agy` 的“我做得很好、我改了 XYZ”的总结直接贴给 `codex`——那会严重锚定审稿人的判断。
- 直接让 `codex` **独立看代码和 `git diff`**，并明确声明**只读审稿、不直接改业务代码**。`codex` 本身由 `codex-review` 包装器以只读沙箱启动，Prompt 约束只是第二道保险。
- 快照模式（模式 B）下，`agy` 提交检查点后：
  ```bash
  git -C ~/projects/myrepo worktree add --detach ~/worktrees/myrepo-algo-review task/algo
  # 在快照目录的 codex 里审 git diff main...HEAD
  # 刷新：git -C ~/worktrees/myrepo-algo-review checkout --detach task/algo
  ```

##### 模板 A：日常快速审稿（小改动直接终端看结果）
```text
请作为严格的代码审稿人，审查当前工作区的全部改动（请自行运行 git status 和 git diff 查看，不要修改任何业务代码）。

任务目标：<一句话写明本次要解决什么问题>

请重点检查：
1. 逻辑正确性与边界条件（空值、并发、异常路径、回归风险）
2. 是否真正满足任务目标，有没有遗漏调用方或测试
3. 过度设计、死代码或隐藏副作用

输出格式：
- 按 [P0 阻断] / [P1 重要] / [P2 建议] 分级列出问题
- 每条必须给出「文件路径:行号 + 触发场景/证据 + 最小修改建议」
- 如果没有 P0/P1，直接给 LGTM，不要硬凑问题。
```

##### 模板 B：正式/大改动审稿（落盘到 `.review/`，零复制交接给 `agy`）
```text
请以只读审稿人身份审查当前分支/工作区相对于基准分支的全部改动（自行检查 git status、git diff 及相关上下文文件；全程不得修改、创建或删除任何文件）。

任务目标与验收标准：<简述目标与关键约束>

请把结构化审稿报告直接输出在终端（你处于只读沙箱，不能写文件），包含：
1. 总体结论（PASS / CHANGES_REQUESTED）
2. [P0] 必须修复的正确性/安全/数据损坏问题
3. [P1] 应当修复的边界缺陷、性能隐患或测试缺口
4. [P2] 可选优化建议
5. 验证清单（哪些测试已覆盖，哪些关键路径还缺验证）

要求：每条问题必须基于你实际读到的代码行号和证据，不臆测未读代码。
```

> 输出完后，在任意 shell 窗格（或新终端）运行 `ai-review-save <任务名> 1`，把右侧审稿窗格的输出保存为任务 worktree 下的 `.review/round-1.md`，供 `agy` 读取。`codex-review` 是只读沙箱，无法自己落盘，这一步就是“零复制交接”的落盘动作。

##### 模板 C：科研计算 / 算法 / 数值实验专项审稿
```text
请只读审查当前 git diff 中的算法与实验代码（不要修改任何文件），把报告直接输出在终端（随后用 ai-review-save 落盘到 .review/round-1.md）。

重点核查：
1. 数学公式、符号、正负号、维度与单位是否与代码实现一致
2. 数值稳定性（除零、溢出、浮点误差、收敛判据）与守恒/极限情形
3. 随机种子、数据泄漏、参数硬编码与可复现性
4. 实验脚本的保存路径、覆盖风险与耗时异常

按 [P0]/[P1]/[P2] 分级并标注精确文件路径与行号。
```

#### Step 3：左窗格 `agy` 消化审稿并修复（带核验，不盲从）
先在 shell 窗格执行 `ai-review-save <任务名> 1`（或对应轮次数字）把审稿输出落盘到 `.review/round-1.md`，然后在左窗格给 `agy` 发一条极短指令：

```text
请阅读 .review/round-1.md 中的审稿意见：
1. 逐条对照实际代码核实；不要盲从，先判断每条问题是否成立。
2. 对成立的 P0 和 P1 问题直接修复，并补充/重跑相关测试。
3. 对你认为属于审稿人误判或不在本次范围内的条目，在回复中简短给出代码证据说明理由。
4. 完成后汇报：修复了哪些条目、保留争议的条目、测试结果。
```

> **为什么这一步要让 `agy` 先核实再改？**
> 审稿人偶尔也会看漏上下文导致误报。形成「`codex` 提证据 → `agy` 核验并修复或举证反驳 → 你做最终裁决」的三角制衡，代码质量比单模型高一个档次。

#### Step 4：多轮迭代的增量审稿技巧
如果改动需要修 2～3 轮：
- 第 1 轮审稿后，可以在修复前做一个检查点提交（`git add -A && git commit -m "wip: round 1 before fixes"`），修完后再提交（`git add -A && git commit -m "wip: fix round 1 review"`）。
  - 注意不要用 `git commit -am`：`git add -N .` 只是 intent-to-add，新建文件的内容不会被 `-a` 提交，必须先 `git add -A`。
- 第 2 轮审稿时，在右窗格直接对 `codex` 说：
  ```text
  请对照 .review/round-1.md，检查 git diff HEAD~1..HEAD（以及当前未提交改动）：
  1. 逐条确认上一轮的 P0/P1 是否真正解决；
  2. 检查修复本身是否引入了新回归；
  3. 如有残留问题直接把报告输出在终端（随后用 ai-review-save <任务名> 2 落盘为 .review/round-2.md），否则输出 PASS。
  ```
- 最终合并前用 `git rebase -i` 或 `git merge --squash` 把多个 `wip:` 整理成一条干净提交即可。

#### Step 5：何时请 `claude` 出场？
不需要每个任务都上三个模型，把 `claude` 留给三个高价值时刻：
1. **仲裁僵局**：`agy` 和 `codex` 对某个设计/Bug 各执一词时，开临时窗格让 `claude` 独立看原始代码和两边论点做第三视角裁决。
2. **前置拆解 / 写文档**：在 `agy` 写代码前做需求澄清、架构设计或长文档润色。
3. **跨任务分担**：当某个大任务拆出一条完全独立的分支任务时，单开一个 worktree 交给 `claude` 并行跑。

---

## 五、高频踩坑与排错速查

| 现象 / 痛点 | 根因 | 解决办法 |
| :--- | :--- | :--- |
| 两个任务互相覆盖文件、`git status` 乱成一团 | 在同一目录开了多个 Agent | 同仓多任务一律走 `git worktree add` |
| `codex` 说“没看到你新建的文件” | 未追踪文件不会出现在 `git diff` 中 | 审稿前跑 `git add -N .`，或提醒 `codex` 先看 `git status` |
| `codex` 审稿时顺手改了代码，把 `agy` 的现场搞乱 | 只靠 Prompt 约束，没有技术边界 | 用 3.3 的 `codex-review` 包装器，审稿人一律以只读 sandbox 启动（`codex -s read-only`，按版本校准） |
| `codex` 审到一半 `agy` 还在改文件，审稿结论没法复现 | 同目录模式下没有真正冻结 | 审稿期间让 `agy` 停手；大改动改用 detached 快照模式审 commit |
| tmux 里选中的文字复制不到系统 / 选不到 | tmux 开启 mouse 后捕获了鼠标，且 tmux 有自己的复制缓冲 | 按住 Shift 拖选用终端选区；或 `prefix + [` 进复制模式选择后按 `y`（已配置 `copy-pipe` 写 `xclip`，Wayland 换 `wl-copy`） |
| `.review/round-1.md` 不小心被提交进 Git 历史 | 未忽略临时目录 | 将 `.review/` 写入 `~/.gitignore_global` |
| SSH 断网后服务器上跑了一半的 `agy` 被杀掉 | 没进 `tmux` 直接在裸 SSH 里跑 | 养成习惯：任何远程工作先 `tmux attach` / `ai-task` 再干活 |
| 远程 `tmux` 里的完成通知没在本地弹出来 | 未开启透传或 `tmux` 版本低于 3.2 | 升级 `tmux >= 3.2`，确认 `.tmux.conf` 有 `set -g allow-passthrough on`，Linux 桌面 `Ghostty` 开启 `desktop-notifications = true` |
| Linux 桌面用 `Zellij` 时，快捷键和 `agy`/`codex` 冲突 | Zellij 截获了 `Ctrl+*` 按键 | 按 **`Ctrl+g`** 切换进 Locked 模式把按键透传给内部程序，需切窗格时再按一次 `Ctrl+g` |
| `tmux` 里颜色怪异或 TUI 界面错位 | `TERM` 未启用真彩色 | 按 2.3 节配置 `tmux-256color` 与 `terminal-overrides` |

---

## 六、第一天上手检查清单

1. **Mac 端**：首选安装 `cmux`（按 2.1 节开启 `cmux` CLI 并写好共享的 `~/.config/ghostty/config`；重度 SSH 党可备 `iTerm2` 用 `tmux -CC`），配置 `~/.ssh/config`（带 `ControlMaster` 和保活），全局忽略 `.review/`。
2. **Linux 桌面端**：安装 `Ghostty` 并开启 `desktop-notifications = true`；选 `Zellij` 则放入 `ai-pair.kdl`（审稿窗格用 `codex-review`）+ `zj-task`/`zj-task-done`，选 `tmux` 则直接复用下方服务器配置，同样全局忽略 `.review/`。
3. **Linux 服务器端**：写入本文 2.3 节的 `~/.tmux.conf`，放入 `codex-review`、`ai-task` / `ai-task-done`、`ai-review-save` 脚本并加执行权限，全局忽略 `.review/`。
4. **跑通第一个双人闭环**：
   - 开一个测试任务（Mac 用 `cmux-task`，Linux 桌面用 `zj-task` 或 `ai-task`，远程服务器用 `ai-task demo --worktree`）；
   - 左边让 `agy` 做一个小改动并跑 `git add -N .`；
   - 右边用模板 B 让 `codex` 审稿并在终端输出，再在 shell 窗格运行 `ai-review-save <任务名> 1` 落盘到 `.review/round-1.md`；
   - 左边让 `agy` 读 `.review/round-1.md` 修复，右边复审通过后合并，并用对应 `*-done` 命令清理 worktree。

跑通这一遍之后，你再同时开 3 个项目或 3 个并行任务，就会非常稳、非常清爽。
