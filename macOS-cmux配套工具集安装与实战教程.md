# macOS `cmux` + 科研多 Agent 配套工具集：安装与实战教程

> 面向场景：**macOS 本地科研开发 + SSH 连接 Linux 远程服务器 + 多 CLI Agent 并行（`agy` 实施 / `codex` 审稿 / `claude` 备用）**。
> 目标：**10 分钟装完配好，每个工具只学最值钱的 20% 高频动作**，最后用一个真实科研多任务场景把整套工具串起来。

---

## 一、全景图：为什么配这套工具？

| 层级 | 工具 | 一句话作用 | 替代关系 |
| :--- | :--- | :--- | :--- |
| **主控制台** | **`cmux`** | 管本地多任务 Workspace、左右分屏、通知环 `⌘⇧U` 跳待处理 Agent、统一收口 SSH 窗口 | 替代 Warp / 系统终端 |
| **Git 审稿与隔离** | **`git worktree`** + **`lazygit`** + **`delta`** | `worktree` 隔离同仓并行任务；`lazygit` 可视化扫改动/回退；`delta` 美化 `git diff` | 替代手敲一堆繁琐 `git` 命令 |
| **科研 Python 环境** | **`uv`**（可与 `conda` 共存） | 极速创建隔离 Python 环境，开新 worktree 几秒装好依赖且复用全局缓存 | 替代缓慢的 `pip` + `venv` |
| **终端效率四小件** | **`zoxide`** + **`fzf`** + **`ripgrep`** + **`glow`** | 秒跳目录 / 模糊搜历史命令 / 极速搜代码文本 / 终端漂亮看 Markdown | 替代 `cd` / 上方向键 / `grep` / `cat` |
| **远程 Linux 保活** | 远端 **`tmux`** + `~/.ssh/config` + 可选 **`mosh`** | 断网/合盖不丢远端训练和 Agent；SSH 连接复用秒连；透传通知回 Mac | 替代裸 SSH（一断就杀进程） |
| **图形化补充** | **Obsidian** + **VS Code**（或 **Zed**） | Obsidian 写科研笔记和文档；VS Code 只在看大图、大 Diff、LaTeX/PDF 预览时打开 | 不拿重型 IDE 管多 Agent |

---

## 二、第一步：10 分钟一次性安装（macOS）

确保已安装 Homebrew（若没有，先执行 [brew.sh](https://brew.sh) 的官方安装脚本）。

### 2.1 安装 `cmux` 与 Nerd Font 字体

> 装 Nerd Font 是为了让 `lazygit`、状态栏、目录树图标正常显示，不出现方框乱码。

```bash
# 1. 安装 cmux
brew tap manaflow-ai/cmux
brew install --cask cmux

# 2. 安装等宽编程字体（含图标）
brew install --cask font-jetbrains-mono-nerd-font
```

安装完成后打开一次 `cmux`：
- 按 **`⌘⇧P`** 打开命令面板，运行 **`Shell Command: Install 'cmux' in PATH`**，让 `cmux` 命令在终端中全局可用。

### 2.2 一条命令安装全部 CLI 搭档

```bash
brew install lazygit git-delta fzf zoxide ripgrep glow uv
```

可选安装（按需）：
```bash
# 经常在弱网/频繁切换 Wi-Fi 环境下连 Linux 服务器，建议加装 mosh（服务器端也要装）
brew install mosh

# 图形化补充：科研笔记与代码/图表/PDF 预览
brew install --cask obsidian visual-studio-code
```

### 2.3 安装只读审稿包装脚本 `codex-review`（配合本仓库 SOP）

本仓库 [scripts/codex-review](./scripts/codex-review) 提供了一个只读沙箱包装器，防止审稿人 `codex` 误改业务代码：

```bash
mkdir -p ~/.local/bin
cp ./scripts/codex-review ~/.local/bin/codex-review
chmod +x ~/.local/bin/codex-review
```

*(注：不同版本的 `codex` CLI 只读参数可能略有差异，首次使用前可执行 `codex --help` 核对 `-s read-only` 参数是否匹配。)*

---

## 三、第二步：一次性配置（直接复制可用）

### 3.1 `cmux` 底层渲染配置：`~/.config/ghostty/config`

`cmux` 底层基于 `libghostty`，直接读取 Ghostty 的配置文件。新建或编辑 `~/.config/ghostty/config`：

```bash
mkdir -p ~/.config/ghostty
```

写入以下内容：

```ini
# ~/.config/ghostty/config

# 字体与排版（与刚才装的 Nerd Font 对应）
font-family = "JetBrainsMono Nerd Font"
font-size = 13
window-padding-x = 8
window-padding-y = 8
confirm-close-surface = false

# 通知：允许本地 CLI 与远端 tmux(allow-passthrough) 触发提醒环/桌面横幅
desktop-notifications = true

# 复制体验：划选文字自动进系统剪贴板（不习惯可删掉这行，改用 Cmd+C）
copy-on-select = clipboard

# Mac 键盘习惯：让 Option 键作为 Alt，支持 Option+B / Option+F 命令行按词跳转
macos-option-as-alt = true
```

保存后，在 `cmux` 中按 **`⌘⇧,`** 即可立即热重载配置。

---

### 3.2 Shell 配置：`~/.zshrc`

把下面这段追加到 `~/.zshrc` 末尾（如果你之前没配过这些工具）：

```zsh
# ========= 基础 PATH =========
export PATH="$HOME/.local/bin:$PATH"

# ========= 终端效率小件初始化 =========
# fzf（支持 Ctrl+R 模糊搜历史命令、Ctrl+T 搜文件、Alt+C 切目录）
command -v fzf >/dev/null 2>&1 && source <(fzf --zsh)

# zoxide（用 z <关键字> 秒跳去过的任意课题/项目目录）
command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init zsh)"

# 顺手别名
alias lg='lazygit'
alias review='glow -p'   # 例如：review .review/round-1.md

# ========= cmux 一键启停多任务工作区（含 worktree + 左 agy / 右 codex-review） =========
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
  local review_dir="${wt_root}/${repo_name}-${task_name}-review"
  local branch_name="task/${task_name}"

  if [[ -d "$target_dir" ]] && [[ -n "$(git -C "$target_dir" status --porcelain)" ]]; then
    echo "错误：${target_dir} 还有未提交改动，请先提交或清理！"
    return 1
  fi

  for dir in "$target_dir" "$review_dir"; do
    if [[ -d "$dir" ]]; then
      git -C "$repo_root" worktree remove "$dir"
    fi
  done
  git -C "$repo_root" worktree prune

  if [[ "$keep_branch" != "--keep-branch" ]] && git -C "$repo_root" show-ref --verify --quiet "refs/heads/${branch_name}"; then
    git -C "$repo_root" branch -d "$branch_name"
  fi
}
```

使配置生效：
```bash
source ~/.zshrc
```

---

### 3.3 Git 美化与全局忽略：`~/.gitconfig`

启用 `delta` 作为默认 Diff 渲染器，并配置全局忽略 `.review/`（不覆盖已有自定义 `excludesfile`）：

```bash
# 1. 配置 delta（语法高亮 + 行号 + 并排对比）
git config --global core.pager delta
git config --global interactive.diffFilter "delta --color-only"
git config --global delta.navigate true
git config --global delta.line-numbers true
git config --global delta.side-by-side true
git config --global merge.conflictstyle zdiff3

# 2. 安全全局忽略 .review/ 和 .DS_Store（写入 Git 默认全局忽略文件）
IGNORE_FILE="$(git config --global --get core.excludesfile || echo "$HOME/.config/git/ignore")"
mkdir -p "$(dirname "$IGNORE_FILE")"
touch "$IGNORE_FILE"
grep -qxF '.review/' "$IGNORE_FILE" || echo '.review/' >> "$IGNORE_FILE"
grep -qxF '.DS_Store' "$IGNORE_FILE" || echo '.DS_Store' >> "$IGNORE_FILE"
```

验证效果：在任意有改动的 Git 仓库里运行 `git diff`，应立刻看到带行号和左右对比的高亮界面（按 `n`/`N` 在文件间跳转，`q` 退出）。

---

### 3.4 Mac → Linux 服务器 SSH 保活与剪贴板打通

1. **Mac 端 `~/.ssh/config`**（把 `gpu-box` 换成你的服务器别名）：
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
   确保权限正确：`chmod 600 ~/.ssh/config`。

2. **Linux 服务器端 `~/.tmux.conf`**（可直接复制本仓库 [scripts/tmux.conf](./scripts/tmux.conf)）：
   确认包含下面两行，这样远端 `tmux` 既能把通知透传给 Mac `cmux`，也能同步剪贴板：
   ```tmux
   set -g set-clipboard on
   set -g allow-passthrough on
   ```

---

## 四、第三步：每个工具怎么用？（只学最核心的 20%）

### 4.1 `cmux`：日常操控与复制粘贴

| 操作 | 快捷键 / 用法 | 说明 |
| :--- | :--- | :--- |
| 跳到下一个有提醒的 Agent | **`⌘⇧U`** | 哪个窗格的 `agy`/`codex` 跑完或等你拍板，直接秒跳 |
| 命令面板 | **`⌘⇧P`** | 忘掉任何操作时搜一下就行 |
| 热重载 Ghostty 配置 | **`⌘⇧,`** | 改完 `~/.config/ghostty/config` 立刻生效 |
| 复制文字 | 鼠标划选（已开自动复制）或 **`⌘C`** | 和 Mac 原生应用一致 |
| 粘贴截图给 AI | 先截屏到剪贴板（`⌃⇧⌘4`），再按 **`⌘V`** | 科研报错截图、论文公式截图直接喂给 `agy`/`codex`/`claude` |
| **在远端 `tmux` 里原生复制** | **按住 `Option`（⌥）键 + 鼠标拖选** | 绕过远端 `tmux` 的鼠标拦截，直接用 Mac 剪贴板复制 |

**推荐用法**：
- 左侧栏：**一个课题 / 并行任务 = 一个 Workspace**；
- 远程服务器同样在 `cmux` 里单开 Workspace 执行 `ssh -t gpu-box 'tmux attach -t ai-exp1'`，这样本地任务和远程实验都在同一列侧边栏里监控。

---

### 4.2 `lazygit` + `delta`：验收 `agy` 改动的神器

当 `agy` 改完十几个文件，直接敲 `git diff` 翻屏很累；在 `cmux` 底部或临时窗格敲 **`lg`** 打开 `lazygit`：

| 按键 | 作用 | 科研/AI 场景用途 |
| :--- | :--- | :--- |
| `↑` / `↓` | 切换文件（右侧实时显示 `delta` 高亮 Diff） | 10 秒扫完 `agy` 改了哪些文件 |
| `Space` | 暂存 / 取消暂存当前文件 | 挑出确认没问题的改动先暂存 |
| `Enter` | 进入单文件逐块（hunk）模式，再按 `Space` 只暂存其中一块 | `agy` 顺手改了无关行时，只保留你要的那几行 |
| `d` | 丢弃未暂存的修改（会弹窗确认） | 一键回退 `agy` 改坏的某个文件 |
| `c` | 写 commit message 提交 | 审稿通过后干净提交 |
| `w` | 打开 **Worktree 管理面板** | 查看/切换/删除当前仓库的所有 worktree |
| `P` / `p` | 推送（Push）/ 拉取（Pull） | 同步 GitHub |
| `?` / `q` | 查看全部快捷键 / 退出 | 忘键位随时按 `?` |

---

### 4.3 `uv`：科研 Python 环境与 `git worktree` 绝配

传统 `conda` / `pip` 在你每开一个 `git worktree` 时重装环境很慢；**`uv`** 靠全局硬链接缓存，新建 worktree 恢复完整依赖往往只要 **1～3 秒**：

```bash
# 1. 新建一个科研代码项目（自动生成 pyproject.toml 和 .venv）
mkdir my-sim && cd my-sim
uv init --python 3.12

# 2. 添加科研依赖（比 pip 快 10~100 倍，并自动锁定版本到 uv.lock）
uv add numpy scipy matplotlib pandas pytest

# 3. 运行脚本或测试（自动使用项目 .venv，不用手动 source activate！）
uv run python simulate.py
uv run pytest

# 4. 关键：当你新建一个 git worktree 时，在 worktree 目录只需一行：
uv sync
# 几秒钟就建好独立的 .venv，且磁盘几乎不重复占空间（硬链接复用缓存）！
```

> **如果已有 `requirements.txt` 或老项目用 `conda`**：
> - `uv` 完全不和 `conda` 冲突；老项目继续用 `conda activate xxx`，新项目直接用 `uv`；
> - 也可以在 `conda` 环境里用 `uv pip install -r requirements.txt` 享受 10 倍装包速度。

---

### 4.4 效率四小件：`zoxide`、`fzf`、`ripgrep`、`glow`

这四个不需要背手册，记住各自 **1 个动作** 就回本：

1. **`zoxide`（替代深层 `cd`）**
   ```bash
   # 只要你以前 cd 去过 ~/Desktop/parochial_altruism_game，以后在任何地方只需：
   z parochial
   # 想交互式模糊挑目录（自动调用 fzf）：
   zi
   ```
2. **`fzf`（模糊搜索一切）**
   - **`Ctrl+R`**：模糊搜索你以前敲过的所有命令（再也不用疯狂按上方向键找那条复杂的 `ssh` 或实验参数命令）；
   - **`Ctrl+T`**：在当前目录模糊挑文件路径，直接插到光标处。
3. **`ripgrep (rg)`（极速全文搜代码/论文）**
   ```bash
   rg "learning_rate"               # 当前项目秒搜（自动忽略 .git、.venv、node_modules）
   rg -g "*.py" "def solve"         # 只搜 Python 文件
   rg -i "nash equilibrium" *.md    # 忽略大小写搜 Markdown/论文草稿
   ```
4. **`glow`（终端直接漂亮阅读 Markdown）**
   ```bash
   # 在 cmux 窗格里直接读 codex 落盘的审稿报告或项目文档（支持翻页、标题/代码块高亮）
   glow -p .review/round-1.md
   # 用前面配好的别名更短：
   review .review/round-1.md
   ```

---

### 4.5 SSH / `mosh` + 远端 Linux `tmux`

1. **常规连接（稳定 Wi-Fi / 有线网）**：
   ```bash
   # 直接连上并进入/创建远端任务会话
   ssh -t gpu-box 'tmux attach -t ai-exp1 || tmux new -s ai-exp1'
   ```
   或连上去后直接运行本仓库的 `ai-task exp1 --worktree`。
2. **经常合盖、换宿舍/实验室 Wi-Fi（用 `mosh`）**：
   - 服务器端需安装 `mosh`（Ubuntu: `sudo apt install mosh`）并放行 UDP `60000:61000`；
   - 连接命令：
     ```bash
     mosh gpu-box -- tmux new -A -s ai-exp1
     ```
   - 效果：合盖一小时后再打开 Mac，终端无需重连、直接继续打字；如果学校/公司防火墙封了 UDP，退回普通 `ssh` + `ControlMaster` + 远端 `tmux` 照样稳。

---

### 4.6 Obsidian + VS Code：明确分工，不互相抢活

- **`cmux`（80% 时间留在这里）**：所有 `agy`、`codex-review`、`claude`、SSH 远端实验、`lazygit`、`uv run` 测试。
- **Obsidian**：把你的研究笔记文件夹或文档仓库当 Vault 打开，写论文提纲、实验记录、阅读笔记（纯本地 `.md`，随时也可以让 `agy` 直接帮你整理）。
- **VS Code / Zed**：只在需要看 **实验生成的图片/PDF/Notebook**、或者审超大改动想点鼠标跳定义时，在当前目录敲一句 `code .` 打开，看完就关。

---

## 五、第四步：真实科研场景 15 分钟串联演练

假设你今天要同时干三件事：
1. **本地课题 A**：在仓库 `sim-lab` 里做一个新模型分支（`agy` 写代码 + `codex-review` 审稿）；
2. **本地课题 B**：同一个仓库里顺手修一个画图脚本的 Bug（用 `git worktree` 隔离）；
3. **Linux 算力机 `gpu-box`**：跑一个 2 小时的参数扫描实验。

**实际操作流水线（全部在一个 `cmux` 窗口里完成）：**

```bash
# 1. 秒跳到课题仓库（zoxide）
z sim-lab

# 2. 开任务 1：自动建 worktree + 左 agy / 右 codex-review
cmux-task model-v2 --worktree main
# 在新工作区里同步 Python 环境（uv，约 2 秒）
uv sync
# 左窗格给 agy 下达任务，开始实施

# 3. 切回主仓开任务 2（同仓并行，完全隔离不互踩）
cmux-task fix-plot --worktree main
# 左窗格让 agy 修画图脚本

# 4. 再开一个 Workspace 连远程服务器跑实验
cmux new-workspace
ssh -t gpu-box 'ai-task sweep-lr --worktree main'
# 跑起训练脚本后，在后面顺手接一句：; notify_local "gpu-box" "参数扫描已完成"
```

**接下来进入“事件驱动”节奏（不再轮询盯屏）：**
1. 哪个任务亮提醒环，就按 **`⌘⇧U`** 跳过去；
2. 任务 1 的 `agy` 跑完测试并停手后，先跑 `git add -N .`，切到右窗格让 `codex-review` 审 `git diff`（大改动可参考主指南采用 detached 快照审查）；
3. 审稿报告落盘到 `.review/round-1.md` 后，敲 `review .review/round-1.md`（`glow`）快速扫一眼，再让左窗格 `agy` 核验并修复 P0/P1；
4. 复审 `PASS` 后，敲 **`lg`**（`lazygit`）最后一眼扫完所有改动、按 `c` 提交；
5. 回到主仓库合并分支并一键清场：
   ```bash
   z sim-lab
   git merge --no-ff task/model-v2
   cmux-task-done model-v2
   ```

---

## 六、常见问题排查速查

| 问题 | 原因 | 解决方法 |
| :--- | :--- | :--- |
| `lazygit` 或状态栏里出现方框 `□` 乱码 | 终端未加载 Nerd Font | 确认已执行 `brew install --cask font-jetbrains-mono-nerd-font` 且 `~/.config/ghostty/config` 字体名拼写正确，按 `⌘⇧,` 重载 |
| 在 `cmux` 里鼠标划选没自动复制 | 未开启 `copy-on-select` 或未重载 | 检查 `~/.config/ghostty/config` 含 `copy-on-select = clipboard` 并按 `⌘⇧,` 重载 |
| 连进 Linux `tmux` 后鼠标拖选复制不了 | 远端 `tmux` 开了 `mouse on` 拦截了拖拽 | **按住 `Option`（⌥）键再拖选**即可走 Mac 原生复制；同时在远端 `~/.tmux.conf` 开启 `set -g set-clipboard on` |
| `mosh gpu-box` 卡住连不上 | 服务器防火墙未开放 UDP 60000-61000 | 开放 UDP 端口，或直接改用 `ssh`（已配 `ControlMaster` + 远端 `tmux` 一样稳） |
| 新建 `git worktree` 后跑 Python 报缺包 | `.venv` 未被 Git 追踪，不会自动出现在新目录 | 在新 worktree 目录执行 `uv sync`（2 秒复用缓存重建）；如果是 `conda` 环境直接 `conda activate` 即可 |
| 敲 `z` 或 `Ctrl+R` 没反应 | `~/.zshrc` 未重新加载 | 执行 `source ~/.zshrc` 或新开一个终端窗格 |
| `cmux` 命令行报 `command not found` | 未把 `cmux` CLI 安装到 PATH | 在 `cmux` 内按 `⌘⇧P` 执行 `Shell Command: Install 'cmux' in PATH` |
