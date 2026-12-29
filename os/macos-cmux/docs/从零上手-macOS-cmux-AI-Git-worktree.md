# 从零上手：macOS `cmux` + AI（`agy` / `codex` / `claude`）+ Git/worktree 完整教程

> 面向场景：**macOS 本地科研与开发为主 + SSH 连接 Linux 远程服务器 + 多 Agent 并行**。
> 每一步都写清楚：**在做什么 / 为什么 / 具体命令或快捷键 / 常见坑**。
> 特点：本地端 **免费开源（GPL-3.0）**，不需要付费订阅云主机，也不需要额外再装 Ghostty 或本地 tmux。
> 配套工具（`lazygit` / `delta` / `uv` / `fzf` / `zoxide` / `rg` / `glow`）的深入用法可配合阅读：[macOS-cmux配套工具集安装与实战教程.md](./macOS-cmux配套工具集安装与实战教程.md)。

---

## 第 0 步：先建立正确的心智模型

### 0.1 最简单的日常起步（不要一上来就搞复杂）

新课题、单任务时，根本不需要拆一堆分屏或建 worktree，真实起点就三步：

```text
1. 在 cmux 里按 ⌘N 新建一个 Workspace（左侧栏多一行）
2. mkdir my-research && cd my-research
3. 运行 agy → 直接让 agy 帮你 git init、搭项目、写代码、提交
```

只有当你真正需要 **“右边同时开 `codex` 审稿”** 时，才按 **`⌘D`** 拆左右分屏；只有当你真正需要 **“同一个 Git 仓库同时干两件事”** 时，才用 **`git worktree`**。

### 0.2 `cmux` 的三层结构（和 `tmux` 一一对应）

`cmux` 专门为并行监督多个 AI Agent 设计，结构非常直观：

| `cmux` 概念 | 对应 Linux `tmux` | 对应你脑子里的什么 | 实际例子 |
| :--- | :--- | :--- | :--- |
| **Workspace**（左侧栏每一行） | Session | **一个课题 / 一个并行任务 / 一个远端任务** | `paper-sim`、`fix-plot`、`gpu-exp1` |
| **Split Pane**（工作区内的分屏） | Pane | **同一任务里需要同时盯着的两三块** | 左 `agy` 实施 ｜ 右 `codex-review` 审稿 |
| **Surface / Tab**（单个窗格内的标签页） | Window | **同一块区域里切着看的辅助工具** | 右半边里切 `codex-review` / `lazygit` / `shell` / 内置浏览器 |

### 0.3 为什么 Mac 本地只装 `cmux` 就够了？

- **不用再装 `Ghostty`**：`cmux` 底层就是 Ghostty 的渲染引擎（`libghostty`，原生 Swift/AppKit + Metal），速度一样快，还直接读取同一份 `~/.config/ghostty/config`。
- **Mac 本地不用再套 `tmux`**：分屏、侧边栏任务切换、通知提醒全由 `cmux` 原生接管（远端 Linux 服务器才需要 `tmux` 用来防 SSH 断线）。
- **完全免费使用全部本地功能**：`cmux` 付费档卖的是官方托管的 Cloud VM；你跑本地科研 + 连自己的 Linux 服务器，开源免费版功能 100% 完整。

---

## 第 1 步：安装与一次性配置（5 分钟）

### 1.1 安装 `cmux` 与 Nerd Font 字体

```bash
# 1. 安装 cmux
brew tap manaflow-ai/cmux
brew install --cask cmux

# 2. 安装等宽编程字体（防止 lazygit / 状态栏图标显示方框）
brew install --cask font-jetbrains-mono-nerd-font
```

### 1.2 启用 `cmux` 命令行工具

1. 打开 `cmux`；
2. 按 **`⌘⇧P`** 打开命令面板；
3. 输入并执行 **`Shell Command: Install 'cmux' in PATH`**。

在终端里验证：
```bash
which cmux
```
有路径输出即成功。

### 1.3 配置底层渲染与复制手感：`~/.config/ghostty/config`

`cmux` 直接读取 Ghostty 的配置文件：

```bash
mkdir -p ~/.config/ghostty
```

将下面内容写入 `~/.config/ghostty/config`：

```ini
# ~/.config/ghostty/config

# 字体与边距
font-family = "JetBrainsMono Nerd Font"
font-size = 13
window-padding-x = 8
window-padding-y = 8
confirm-close-surface = false

# 通知：允许本地 CLI 和远端 tmux(allow-passthrough) 点亮 cmux 通知环
desktop-notifications = true

# 复制：鼠标划选即自动进系统剪贴板（如果不习惯，删掉这行改用 Cmd+C）
copy-on-select = clipboard

# Mac 键盘习惯：把 Option 当 Alt，支持 Option+B / Option+F 命令行按词跳转
macos-option-as-alt = true
```

保存后，在 `cmux` 里按 **`⌘⇧,`** 立即生效（不用重启）。

### 1.4 准备只读审稿命令 `codex-review` 与全局忽略 `.review/`

```bash
# 1. 安装本仓库的只读审稿包装脚本（防止审稿时误改业务代码）
mkdir -p ~/.local/bin
cp ./scripts/codex-review ~/.local/bin/codex-review
chmod +x ~/.local/bin/codex-review

# 2. 全局忽略 .review/ 与 .DS_Store（不覆盖你原有的 core.excludesfile）
IGNORE_FILE="$(git config --global --get core.excludesfile || echo "$HOME/.config/git/ignore")"
mkdir -p "$(dirname "$IGNORE_FILE")"
touch "$IGNORE_FILE"
grep -qxF '.review/' "$IGNORE_FILE" || echo '.review/' >> "$IGNORE_FILE"
grep -qxF '.DS_Store' "$IGNORE_FILE" || echo '.DS_Store' >> "$IGNORE_FILE"
```

确认 `~/.zshrc` 中包含 `export PATH="$HOME/.local/bin:$PATH"`，然后执行 `source ~/.zshrc`。

---

## 第 2 步：核心快捷键与复制粘贴（先记这 12 个键就够）

### 2.1 高频快捷键速查表

| 分类 | 动作 | 快捷键 | 场景 |
| :--- | :--- | :--- | :--- |
| **Workspace（左侧栏）** | 新建 Workspace | **`⌘N`** | 开一个新课题 / 新并行任务 |
| | 关闭 Workspace | **`⌘⇧W`** | 做完清理 |
| | 秒切第 1～9 个 Workspace | **`⌘1` ～ `⌘9`** | 多任务间零延迟切换 |
| | 上/下一个 Workspace | **`⌃⌘[` / `⌃⌘]`** | 顺次浏览任务 |
| | 显示/隐藏左侧栏 | **`⌘B`** | 屏幕小时临时隐藏 |
| **Split Pane（分屏）** | 向右分屏（左右双栏） | **`⌘D`** | **最常用**：左 `agy` + 右 `codex-review` |
| | 向下分屏（上下分屏） | **`⌘⇧D`** | 底下切一条跑测试/日志 |
| | 窗格间切换焦点 | **`⌥⌘` + 方向键** | 在 `agy` 和 `codex-review` 之间来回切 |
| | 均分窗格尺寸 | **`⌘⇧E`** | 拖歪了快速还原 |
| **Surface（窗格内标签）** | 在当前窗格新建标签页 | **`⌘T`** | 右侧窗格里挂一个 `shell` / `lazygit` |
| | 切换当前窗格内标签页 | **`⌘[` / `⌘]`** 或 `⌃1`～`⌃9` | 在审稿窗格和 `lazygit` 间切换 |
| **通知（多 Agent 核心）** | **跳到最新未读提醒** | **`⌘⇧U`** | **核心神键**：谁跑完/等你确认直接跳过去 |
| | 打开通知历史面板 | **`⌘⇧I`** | 一次扫完所有 Agent 提醒 |
| **通用** | 命令面板 / 重载配置 | **`⌘⇧P`** / **`⌘⇧,`** | 忘掉任何功能时按 `⌘⇧P` 搜 |

### 2.2 复制粘贴 3 种姿势（丝滑无痛）

1. **复制本地文字**：鼠标直接划选（已开 `copy-on-select = clipboard`，松手即复制），或按 **`⌘C`**；粘贴按 **`⌘V`**。
2. **粘贴截图给 AI（科研报错/公式/论文图表极好用）**：
   - 先用 macOS 截屏到剪贴板（**`⌃⇧⌘4`**）；
   - 在本地 `cmux` 的 `agy` / `codex` / `claude` 窗格里直接按 **`⌘V`**，会自动落临时图片并传给 Agent。
3. **SSH 连进 Linux 远端 `tmux` 时复制**：
   - 如果远端 `tmux` 开了 `mouse on`，直接拖选会被 `tmux` 截获；
   - **解法**：**按住 `Option`（⌥）键再用鼠标拖选**，即可绕过远端 `tmux` 直接走 Mac 原生复制（同时如果远端用了本仓库最新的 `scripts/tmux.conf`，不按 `Option` 直接拖选松手也会通过 OSC 52 同步回 Mac 剪贴板）。

---

## 第 3 步：单项目起步（让 AI 帮你初始化一切）

假设你刚拿到一个新科研点子：

```bash
# 1. ⌘N 新建一个 Workspace，建文件夹进去
mkdir -p ~/research/game-sim && cd ~/research/game-sim

# 2. 启动 agy
agy
```

直接对 `agy` 说：
```text
请帮我初始化当前目录：
1. git init 并创建合理的 Python .gitignore
2. 用 uv init --python 3.12 初始化项目，添加 numpy、scipy、matplotlib、pytest
3. 写一个最小可运行的仿真骨架和一条 pytest 测试，跑通后做第一次 git commit
```

> **核心理念**：Git 初始化、脚手架、依赖配置全交给 `agy` 做；你不需要背一堆前置命令，先把项目跑起来。

---

## 第 4 步：同一任务双 Agent 协作（左 `agy` 实施 + 右 `codex-review` 审稿）

当你要做一个认真、不能出错的改动时，按 **`⌘D`** 把当前 Workspace 拆成左右双栏：
- **左栏（唯一写入者）**：`agy`
- **右栏（只读审稿人）**：输入 `codex-review` 启动
- **右栏加一个辅助 Surface（可选）**：在右栏按 **`⌘T`** 开一个新标签页，专门跑 `git add -N .`、`lazygit`（别名 `lg`）和 `glow -p`（别名 `review`），用 `⌘[` / `⌘]` 在审稿窗格和 shell 之间切换。

### 标准 5 步闭环

1. **干净起点**：确保开工前 `git status` 干净（或刚建好独立分支/worktree）。
2. **左栏 `agy` 实施并停手**：
   - `agy` 改完代码并跑通 `uv run pytest` 后，**让 `agy` 停手，不再继续改文件**（保证审稿期间工作区是静止的）。
   - 如果新建了尚未追踪的文件，在辅助 Surface 跑一句：
     ```bash
     git add -N .
     ```
     *(让新建文件也能完整出现在 `git diff` 中，同时不提前暂存。)*
3. **右栏 `codex-review` 独立只读审稿（不喂 `agy` 的自我总结，防止锚定）**：
   直接给右栏发审稿 Prompt：
   ```text
   请以只读审稿人身份审查当前工作区的全部改动（自行运行 git status 和 git diff，不要修改任何代码）。

   任务目标：<一句话说明本次改动要达成什么>

   请按 [P0 阻断] / [P1 重要] / [P2 建议] 分级输出问题：
   - 每条必须附「文件路径:行号 + 触发场景/证据 + 最小修改建议」
   - 科研/数值代码请额外核查：公式符号、维度、边界/除零、随机种子与可复现性
   - 若无 P0/P1 直接给 PASS，不要硬凑问题。
   ```
4. **左栏 `agy` 核验并修复（不盲从）**：
   把 `codex-review` 给出的 P0/P1 条目（或保存的 `.review/round-1.md`）交给左栏 `agy`：
   ```text
   请逐条对照实际代码核实以下审稿意见：
   1. 成立的 P0/P1 直接修复并重跑测试；
   2. 你认为审稿人误判的条目不要盲改，先给出代码证据说明理由；
   3. 修复完成后汇报改动与测试结果。
   ```
5. **右栏复审 + `lazygit` 验收提交**：
   - 切到右栏（`⌥⌘→`）让 `codex-review` 看最新 `git diff` 复审确认 `PASS`；
   - 在辅助 Surface 敲 `lg`（`lazygit`）扫一眼所有高亮 Diff，确认无误按 `c` 提交。

> **什么时候请 `claude` 出场？**
> 当 `agy` 和 `codex` 对某个公式推导或架构设计意见相左、僵持不下时，在右栏按 `⌘T` 新开一个 Surface 跑 `claude`，把原始代码和双方观点丢给它做第三视角仲裁。

---

## 第 5 步：多项目并行与 `git worktree` 实战

### 5.1 多个不同课题并行（最简单）

- 课题 A 占 Workspace 1（`⌘1`），课题 B 占 Workspace 2（`⌘2`），课题 C 占 Workspace 3（`⌘3`）。
- 左侧栏会自动显示每个 Workspace 的目录名和当前 Git 分支；
- 哪边跑完或卡在授权确认，窗格会亮**通知环**、侧边栏高亮，按 **`⌘⇧U`** 直接跳过去处理，处理完继续放着跑——彻底告别挨个窗口轮询。

### 5.2 同一个仓库同时干两件事（必须用 `git worktree`）

**铁律**：绝对不要在同一个目录开两个 `agy` 同时改代码。
- **同一任务里的 `agy` + `codex-review`**：**共享同一个 worktree**；
- **同一仓库里的不同并行任务**：**各自独占一个 worktree + 独立分支**。

```text
~/research/game-sim              (main 分支，保持干净，只做合并与基线)
~/worktrees/game-sim-algo        (分支 task/algo   ｜ Workspace 1：左 agy + 右 codex-review)
~/worktrees/game-sim-plot        (分支 task/plot   ｜ Workspace 2：左 agy + 右 codex-review)
```

### 5.3 一键启停函数：`cmux-task` / `cmux-task-done`

把下面函数加到 `~/.zshrc`（若已按配套教程加过可跳过）：

```zsh
cmux-task() {
  local task_name="$1"
  local use_wt="${2:-}"
  local base_ref="${3:-HEAD}"
  if [[ -z "$task_name" ]]; then
    echo "用法: cmux-task <task-name> [--worktree [base-branch]]"
    return 1
  fi

  local agy_cmd="${AGY_CMD:-agy}"
  local review_cmd="${CODE_REVIEW_CMD:-codex-review}"
  local target_dir="$(pwd)"

  if [[ "$use_wt" == "--worktree" ]]; then
    local repo_root="$(git rev-parse --show-toplevel)"
    local repo_name="$(basename "$repo_root")"
    local wt_root="${AI_WT_ROOT:-$HOME/worktrees}"
    mkdir -p "$wt_root"
    target_dir="${wt_root}/${repo_name}-${task_name}"
    if [[ ! -d "$target_dir" ]]; then
      git -C "$repo_root" worktree add -b "task/${task_name}" "$target_dir" "$base_ref"
      [[ -f "${repo_root}/.env" ]] && ln -sf "${repo_root}/.env" "${target_dir}/.env"
    fi
  fi

  cmux new-workspace
  cd "$target_dir"
  cmux new-split right --command "cd '$target_dir' && ${review_cmd}"
  eval "$agy_cmd"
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
  local wt_root="${AI_WT_ROOT:-$HOME/worktrees}"
  local target_dir="${wt_root}/${repo_name}-${task_name}"
  local branch_name="task/${task_name}"

  if [[ -d "$target_dir" ]] && [[ -n "$(git -C "$target_dir" status --porcelain)" ]]; then
    echo "错误：${target_dir} 还有未提交改动，请先提交或清理！"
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

**日常使用只需 3 条命令**：
```bash
# 1. 在主仓库开一个隔离并行任务（自动建 worktree + 新 Workspace + 左 agy / 右 codex-review）
cd ~/research/game-sim
cmux-task algo --worktree main

# 2. 如果是 Python 项目，在新 worktree 跑一次 uv sync（2 秒硬链接复用缓存建好 .venv）
uv sync

# 3. 审稿通过、回到主仓库合并后一键清场
cd ~/research/game-sim
git merge --no-ff task/algo
cmux-task-done algo
```

---

## 第 6 步：在 `cmux` 里统一管理远程 Linux 服务器（SSH + 远端 `tmux`）

不要把本地任务和远端服务器割裂在两个软件里——直接在 `cmux` 左侧栏里给每个远端任务开一个 Workspace。

### 6.1 配置 `~/.ssh/config`（秒连 + 防掉线）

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

### 6.2 连接远端并打通“跑完点亮 Mac 通知环”

1. 在 `cmux` 里按 **`⌘N`** 开一个 Workspace，连入服务器并挂载/新建远端 `tmux`：
   ```bash
   ssh -t gpu-box 'tmux attach -t ai-exp1 || tmux new -s ai-exp1'
   ```
   *(如果服务器上已装本仓库 `scripts/ai-task`，直接连上去跑 `ai-task exp1 --worktree main` 即可。)*
2. 确认服务器 `~/.tmux.conf` 里已包含本仓库 `scripts/tmux.conf` 的关键两行：
   ```tmux
   set -g allow-passthrough on
   set -g set-clipboard on
   ```
3. 在服务器跑耗时实验时，在命令后接一句通知函数（把 `notify_local` 放进服务器 `~/.bashrc`）：
   ```bash
   python train.py --epochs 200; notify_local "gpu-box" "200轮训练完成"
   ```
   **效果**：哪怕你正在 Mac 本地写论文、完全切在 Workspace 1，远端实验一跑完，Workspace 3 就会亮起通知环，按 **`⌘⇧U`** 立刻跳过去看结果；哪怕中间 Mac 合盖断网，远端 `tmux` 里的进程也丝毫不受影响，打开盖子重连 `tmux attach` 原地复活。

---

## 第 7 步：科研加分技能与工具协同

### 7.1 用 `cmux` 命令行主动发提醒

跑本地耗时脚本（比如 10 分钟仿真）时，在末尾串一句 `cmux notify`：
```bash
uv run python sweep.py && cmux notify --title "仿真完成" --body "sweep.py 已输出全部结果"
```

### 7.2 内置浏览器窗格

做交互式图表、看本地预览服务（如 `jupyter` / `streamlit` / 网页文档 / `extras/tmux-three-layers.html`）时，可以直接在 `cmux` 里打开内置浏览器窗格（按 `⌘⇧P` 搜索 Browser），不用切出窗口，必要时也能让 Agent 直接验收页面效果。

### 7.3 和你本机已装工具的黄金分工

你本机已经装齐了 `lazygit`、`delta`、`fzf`、`zoxide`、`rg`、`glow`、`uv`、`Obsidian`、`VS Code`：
- **80% 时间留在 `cmux`**：`agy`、`codex-review`、`claude`、SSH 远端实验、`lg`（`lazygit`）、`uv run`、`review`（`glow -p`）、`z`（`zoxide`）、`Ctrl+R`（`fzf`）。
- **Obsidian**：集中写研究笔记、论文提纲和文献阅读记录。
- **VS Code**：只在需要看生成的实验图片/PDF/大表格时敲 `code .` 打开，看完就关。

*(上述 7 个 CLI 搭档的详细配置脚本与用法见 [macOS-cmux配套工具集安装与实战教程.md](./macOS-cmux配套工具集安装与实战教程.md)。)*

---

## 第 8 步：高频踩坑速查 & 第一周上手清单

### 8.1 常见坑排查

| 问题 | 原因 | 解决办法 |
| :--- | :--- | :--- |
| `cmux` 命令提示 `command not found` | 未把 CLI 装进 PATH | 打开 `cmux` → `⌘⇧P` → `Shell Command: Install 'cmux' in PATH` |
| 改了 `~/.config/ghostty/config` 没生效 | 未重载配置 | 在 `cmux` 里按 **`⌘⇧,`** |
| 连进远端 `tmux` 后鼠标拖选复制不了 | 远端 `tmux` 开了 `mouse on` | **按住 `Option`（⌥）键再用鼠标拖选**，即可直接走 Mac 原生复制 |
| 新建 worktree 后跑 Python 报缺库 | `.venv` 未被 Git 追踪 | 在新 worktree 目录运行 `uv sync`（2 秒复用全局缓存建好独立环境） |
| 同一仓库建第二个 worktree 时 Git 报错 `already checked out` | 两个 worktree 不能同时检出同一个分支 | 用 `-b task/<新任务名>` 给每个 worktree 建独立分支 |
| `codex-review` 漏审了新建的文件 | 未追踪文件不会出现在 `git diff` | 审稿前跑一句 `git add -N .` |
| 远端 `tmux` 通知没触发 Mac 提醒环 | 未开透传或服务器 `tmux < 3.2` | 升级远端 `tmux >= 3.2`，确认远端 `.tmux.conf` 有 `set -g allow-passthrough on` |

### 8.2 第一周渐进上手清单（不用一天全学完）

- **Day 1**：装好 `cmux` + 字体 + `~/.config/ghostty/config`，只用 `⌘N`、`⌘D`、`⌥⌘方向键`、`⌘1~9` 替代原来的终端，感受划选复制和 `⌘V` 粘贴截图。
- **Day 2**：在单个项目里用 `⌘D` 跑通一次 **左 `agy` 实施 + 右 `codex-review` 审稿**，并用 `lg`（`lazygit`）扫一眼 Diff 后提交。
- **Day 3**：在 `cmux` 左侧栏开一个 Workspace 配好 SSH + 远端 `tmux`，体验「本地科研 + 远端算力同一个窗口切换 + `⌘⇧U` 跳提醒」。
- **Day 4+**：真正遇到「同一个课题要同时开两条实验线」时，再启用 `cmux-task <name> --worktree main` 与 `cmux-task-done`。
