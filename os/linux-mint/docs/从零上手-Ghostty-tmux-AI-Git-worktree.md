# 从零上手：Ghostty + tmux + AI + Git/worktree（重写版）

> 修正了上一版的学习顺序：**先有文件夹，进去开 tmux 和 AI，让 AI 帮你建 Git 仓库；Git 基础和 worktree 放到后面**。
> 每一步都说明：**在做什么 / 为什么 / 命令 / 替代方案**。
> 环境：Linux Mint 22.3（X11 Cinnamon），Ghostty 1.3.1，tmux 3.4，git，agy / codex / claude。

---

## 第 0 步：先建立正确的心智模型

### 0.1 日常真实流程

```text
mkdir 新项目 && cd 新项目
tmux new -s 项目名
claude / codex / agy
  → 在对话里让 AI 帮你 git init、写代码、提交
```

Git 仓库不是开工前必须手工准备的；对 AI 来说，"把当前目录初始化成 git 仓库"就是一句指令的事。

### 0.2 tmux 的三层和"任务"的对应

tmux 本身不知道"任务"是什么，它只有三层容器：

| tmux 概念 | 对应你脑子里的什么 | 例子 |
|---|---|---|
| **Session** | 一个项目 / 一个工作目录 | `myproj` |
| **Window** | 项目里的一个任务 / 视角 | `auth`、`fix-parser`、`docs` |
| **Pane** | 同一任务里同时看的几块 | 左 agy 写 / 右 codex 审；左 agent / 右测试日志 |

**约定**：一个项目一个 Session；Session 里一个任务一个 Window；只有需要"同时看两块"时才拆 Pane。

新项目、只有一个任务时，**1 Session、1 Window、1 Pane** 就是最常见状态，不用拆也不需要用 worktree。

### 0.3 三层各解决什么问题

- **Ghostty**：终端外壳，管标签页/分屏、字体、复制粘贴。关了窗口进程就结束。
- **tmux**：会话层，进程挂在 tmux 服务端，关窗口/断 SSH 不丢；在 tmux 内管理 window/pane。
- **Git**：文件版本层，记录历史、分支、合并。
- **git worktree**：给同一个 Git 仓库多开几个工作目录（后面第 5 步讲）。
- **AI**：agy 实施、codex 审稿、claude 备用。

---

## 第 1 步：Ghostty 基础

**在做什么**：在同一个 Ghostty 窗口里开多个标签页/分屏。它只是界面，不提供持久化。

| 操作 | 快捷键 |
|---|---|
| 新建 / 关闭标签 | `Ctrl+Shift+T` / `Ctrl+Shift+W` |
| 下一个 / 上一个标签 | `Ctrl+Tab` / `Ctrl+Shift+Tab` |
| 跳到第 1–8 个标签 | `Alt+1` … `Alt+8` |
| 搜索 | `Ctrl+Shift+F`，`Esc` 退出 |
| 重载配置 | `Ctrl+Shift+,` |

**复制粘贴**：拖选即复制（`copy-on-select = clipboard`），`Ctrl+Shift+V` 粘贴；`Ctrl+C` 是中断命令。

**替代**：临时问一句 AI，直接开个 Ghostty 标签跑，不必进 tmux；需要持久再用 tmux。

---

## 第 2 步：tmux 基础

### 2.1 启动与脱离

**在做什么**：`tmux new -s demo` 在后台启动 tmux 服务端，创建名为 `demo` 的会话并接入当前终端。之后所有进程挂在 tmux 服务端下，和 Ghostty 窗口解耦。

```bash
tmux new -s demo
```

进入后前缀键是 **`Ctrl+a`**（你的配置；tmux 默认是 `Ctrl+b`）。

| 按键 | 等价命令 | 作用 |
|---|---|---|
| `Ctrl+a c` | `tmux new-window` | 新建 Window |
| `Ctrl+a ,` | `tmux rename-window` | 重命名 Window |
| `Ctrl+a n` / `p` | `tmux next-window` / `previous-window` | 下一个 / 上一个 Window |
| `Ctrl+a w` | `tmux choose-window` | 列表选 Window |
| `Ctrl+a \|` / `-` | `tmux split-window -h` / `-v` | 左右 / 上下分 Pane |
| `Ctrl+a h/j/k/l` | `tmux select-pane -L/D/U/R` | 在 Pane 间移动焦点 |
| `Ctrl+a z` | `tmux resize-pane -Z` | 放大/还原当前 Pane |
| `Ctrl+a d` | `tmux detach-client` | 脱离（后台继续跑） |
| `Ctrl+a [` | `tmux copy-mode` | 复制模式，`q` 退出 |
| `Ctrl+a s` | `tmux choose-tree` | Session 列表切换 |

**练习**：`Ctrl+a c` 新建 Window → `Ctrl+a ,` 改名 → `Ctrl+a d` 脱离 → 外面 `tmux ls` 看到 `demo` → `tmux attach -t demo` 回来。

### 2.2 Window 和 Pane 的区别

- **Window = 标签页**：一次只显示一个 Window 的内容，切换时整屏替换，其他 Window 在后台继续跑。
- **Pane = 同一 Window 里的分屏**：同时可见、共享屏幕区域，各自是独立进程；切换焦点不会隐藏另一个。

```
Session: demo
├─ Window 1: work        ← 你眼前整块终端区域
│   ┌──────────────┬──────────────┐
│   │ Pane 1: agy  │ Pane 2: codex │  ← 同时可见
│   └──────────────┴──────────────┘
└─ Window 2: shell       ← 切过来后 work 的两个 Pane 隐藏（后台继续）
    ┌──────────────────────┐
    │ Pane 1: bash          │
    └──────────────────────┘
```

### 2.3 替代命令

| 想做的事 | 常用 | 替代/更好 |
|---|---|---|
| 新建会话 | `tmux new-session -s demo` | `tmux new -s demo` |
| 重新进入 | `tmux attach -t demo` | `tmux a -t demo` |
| tmux 内切会话 | `tmux attach -t other`（报嵌套错误） | `tmux switch-client -t other` 或 `Ctrl+a s` |
| 列出会话 | `tmux ls` | `tmux list-sessions` |
| 一次起好布局 | 手动分屏 | `tmuxinator`；或 `ai-task` 脚本 |
| 不需要持久 | Ghostty 标签/分屏 | 但没有 detach/远程恢复 |

---

## 第 3 步：新项目：文件夹 → tmux → 让 AI 建 Git 仓库

### 3.1 建文件夹、进 tmux、开 AI

**在做什么**：`mkdir` 建工作目录；`tmux new -s` 给它一个持久会话；启动 AI 工具。

```bash
mkdir -p ~/code/myproj
cd ~/code/myproj
tmux new -s myproj
claude        # 或 codex、agy
```

首次使用 Git 需要身份（只需一次）：

```bash
git config --global user.name "你的名字"
git config --global user.email "你的邮箱"
```

### 3.2 让 AI 初始化仓库并提交

在 AI 对话里输入：

```text
请把当前目录初始化为 Git 仓库（git init -b main），
创建一个 README.md 写项目简介，然后做第一个提交。
```

**在做什么**：AI 执行 `git init -b main`、写文件、`git add -A`、`git commit -m "init"`。之后你可以验证：

```bash
git status
git log --oneline
```

**为什么这样最省精力**：不用提前想仓库结构，AI 把初始化、`.gitignore`、README、首次提交一起做了；你在 tmux 里看着它执行，有确认提示就批准。

**替代**：手工敲同样的命令也可以；不想用 tmux 就直接在 Ghostty 标签里跑 AI，只是关窗口后会话丢失。

---

## 第 4 步：Git 基础（够用就好）

### 4.1 四个概念

- **仓库（repository）**：`.git/` 目录里的对象库（提交、文件快照）、分支引用、配置。唯一真相。
- **工作区（working tree）**：你眼前的文件目录。
- **暂存区（index）**：`git add` 之后、`git commit` 之前的候场区。
- **分支（branch）**：指向某个提交的可移动指针（书签）；`HEAD` 指向当前所在分支。

```text
工作区 --git add--> 暂存区 --git commit--> 提交（历史里的一个节点）
```

### 4.2 必会命令

```bash
git status -sb                 # 当前分支 + 改动概览
git add -A                     # 把所有改动（含新建文件）放入暂存区
git commit -m "说明"           # 生成一个提交
git log --oneline --graph      # 看历史
git diff                       # 工作区 vs 暂存区
git diff main...HEAD           # 当前分支相对 main 的全部差异（审稿用）
git switch -c task/x           # 新建并切到分支
git switch main                # 切回 main
git merge --no-ff task/x       # 把分支合入当前分支
git branch -d task/x           # 删除已合并分支
```

### 4.3 两个常见坑

- **`git commit -am` 不会包含新建文件**：`-a` 只处理已跟踪文件。有新文件要先 `git add -A`。
- **`git add -N .` 是 intent-to-add**：它让新文件出现在 `git diff` 里，但没有真正暂存内容；之后提交仍要先 `git add -A`。

### 4.4 替代

- `git init -b main` 比 `git init` 后改分支名直接。
- 看图形历史可装 `tig`，不装就用 `git log --oneline --graph`。
- 只做一个任务时，分支在同一个目录 `git switch -c` 就够，不需要 worktree（见下）。

---

## 第 5 步：git worktree —— 通俗讲解

### 5.1 它是什么（一个比方）

把 Git 仓库想成**一间工作室**：

- **`.git` 对象库和分支** = 工作室里的**图纸柜和总账本**：所有历史、所有版本的"零件"都在这，只有一份。
- **工作区（working tree）** = 一张**工作台**：摊开某个分支的文件，你在上面改、测试、提交。
- **平时 `git switch` 切分支** = 把同一张工作台上的东西收走，换上另一套。如果台上正摊着 AI 改了一半的代码，收走就乱了。
- **worktree** = **再搬一张工作台进同一间工作室**，两张台子各自摊开不同分支，图纸柜和账本还是共享的那一份。

```
          ┌─────────────── 同一个仓库（共享 .git） ───────────────┐
          │  对象库 / 分支 / 提交历史 / 配置                      │
          └───────┬───────────────────┬──────────────────────────┘
                  │                   │
        ┌─────────▼─────────┐ ┌───────▼───────────┐
        │ 主工作台（main）   │ │ 第二工作台（auth） │
        │ ~/code/myproj     │ │ ~/code/myproj-auth │
        │ 你的测试 / 基线    │ │ AI 在改功能       │
        └───────────────────┘ └───────────────────┘
```

### 5.2 为什么要有这个功能

Git 一个仓库默认只有一个工作区。没有 worktree 时，想同时处理两个分支只能：

- **`git stash` 暂存** → 切分支 → 干完切回来 → `stash pop`：来回折腾，容易冲突、忘东西；
- **`git clone` 再克隆一份**：对象库、分支、配置全复制一遍，两份之后还要 push/pull 同步，占磁盘也麻烦；
- **在一个目录里直接切分支**：正在被 AI 修改的未提交文件会被带到另一个分支或阻止切换。

worktree 的做法是：**同一份对象库和分支，挂多个工作区**。创建很快（秒级）、磁盘占用小、两边提交立刻互相可见，不需要同步，也不用 stash。

### 5.3 和 AI 结合的具体场景

**场景 A：AI 在改功能，你要在 main 上做事**

- AI 在 `~/code/myproj-auth`（分支 `task/auth`）里改登录逻辑、跑测试；
- 你在 `~/code/myproj`（`main`）里看主线、跑基准测试、修一个急 bug；
- 两边文件完全不重叠，AI 不会看到你的临时改动，你也不会打断它。
- 没有 worktree 的话，AI 占着唯一的工作目录，你只能等它或切分支打断它。

**场景 B：同一个仓库同时做两个任务**

- 任务 1：`task/auth` 在 `~/code/myproj-auth`，一个 tmux Window 跑 agent；
- 任务 2：`task/parser` 在 `~/code/myproj-parser`，另一个 Window 跑 agent；
- 两个 AI 同时改代码，互不踩文件；各自提交到各自分支，最后分别合并。

**场景 C：让 AI 做"高风险大改"，不行就扔**

- 新建一个 worktree 让 AI 大胆重构，主目录的 `main` 一直保持干净可用；
- 如果改坏了，直接 `git worktree remove` 丢掉那个工作台，主线毫无影响。

**场景 D：只读快照审查（冻结现场）**

- AI 写手提交一个检查点后，在 `--detach` 的 worktree 里检出那个 commit 给审稿 AI 看；
- 写手可以继续改下一阶段，审稿人看的仍是固定快照，结论可复现。

**什么时候不需要 worktree**：

- 新项目刚起步（先 `git init`）；
- 只有一个任务、顺序推进：在同一个目录 `git switch -c task/x` 就够；
- 只是写文档/笔记，没有并行分支需求。

### 5.4 生命周期命令

在已有仓库 `~/code/myproj` 里：

```bash
# 1) 新建一个 linked worktree + 新分支（目录放在主仓库旁边，避免嵌套）
git worktree add -b task/auth ../myproj-auth main

# 2) 查看所有 worktree 和它们检出的分支
git worktree list
# ~/code/myproj        abc123 [main]
# ~/code/myproj-auth   def456 [task/auth]

# 3) 在 worktree 里干活（或开 tmux window 跑 AI）
cd ../myproj-auth
# tmux 里：tmux new-window -n auth -c ~/code/myproj-auth 'claude'

# 4) 提交后，回到主目录合并
cd ~/code/myproj
git merge --no-ff task/auth

# 5) 清理：删 worktree → 删已合并分支
git worktree remove ../myproj-auth
git branch -d task/auth
git worktree prune        # 目录被手动删过时清理元数据
```

### 5.5 四个注意点

- **同一分支不能同时在两个 worktree 检出**（Git 会拒绝，这是保护）。
- **未跟踪文件不会带过去**：`.env`、`node_modules`、`.venv`、数据集等需要在新目录重新装/建软链接。
- **linked worktree 里的 `.git` 是一个文件**（写着 `gitdir: .../worktrees/xxx`），不是目录，不要删。
- **不要用 `rm -rf` 删 worktree 目录**：用 `git worktree remove`；手动删了就跑 `git worktree prune`。

### 5.6 和 tmux 的分工

- **worktree 管磁盘上的文件隔离**：每个任务一个目录、一个分支。
- **tmux 管界面上的显示**：一个项目一个 Session，一个任务一个 Window，任务内需要同时看两块就拆 Pane。
- 组合方式：`tmux new-window -n auth -c ~/code/myproj-auth 'claude'`，或者在 worktree 里启动后手动 `tmux split-window`。

---

## 第 6 步：agy 写 + codex 审（双 Agent 闭环）

现在再上双 agent 就顺了：仓库、分支、worktree 都懂了。

### 6.1 一键启动

```bash
cd ~/code/myproj
ai-task hello --worktree
```

**在做什么**：`ai-task` 内部等价于：

```bash
git worktree add -b task/hello ~/worktrees/myproj-hello HEAD
tmux new-session -d -s ai-hello -n work -c ~/worktrees/myproj-hello
# 左 Pane 跑 agy（可写）；右 Pane 跑 codex-review（只读沙箱）
# 再开一个 shell Window；切到 ai-hello 会话
```

结果：进入 `ai-hello` 会话；`work` Window 左 `agy` 右 `codex-review` 两个 Pane；`shell` Window 是普通 shell。

### 6.2 让 agy 写（左 Pane）

```text
在当前目录实现 hello.py，提供 add(a, b) 返回两数之和；
写 test_hello.py 验证 1+2=3 和 -1+1=0；
运行 python3 test_hello.py 通过后执行 git add -A && git commit -m "feat: add hello module"。
```

**在做什么**：改文件 → 跑测试 → 提交到 `task/hello`，给审稿一个固定快照。

### 6.3 让 codex 审（右 Pane）

```text
只读审查当前分支相对 main 的全部改动（git status、git diff main...HEAD）。
你处于只读沙箱：不要修改、创建或删除任何文件。
按 P0 / P1 / P2 分级，每条给出 文件:行号 + 触发场景 + 最小修复建议；没有 P0/P1 输出 LGTM。
```

**在做什么**：只读沙箱里的 codex 读 diff 和代码给出审查报告，不会碰文件。

### 6.4 审稿落盘

在 `shell` Window（`Ctrl+a 2`）：

```bash
ai-review-save hello 1      # 抓右侧 codex Pane 的输出 → .review/round-1.md
```

**更好的替代**（不依赖抓屏，推荐）：

```bash
cd ~/worktrees/myproj-hello
mkdir -p .review
codex exec -s read-only -o .review/round-1.md \
  "只读审查当前分支相对 main 的改动（git diff main...HEAD）。按 P0/P1/P2 分级；无 P0/P1 输出 LGTM。"
```

或 `codex review --base main > .review/round-1.md`。

### 6.5 agy 修复 + 复审

左 Pane：

```text
请阅读 .review/round-1.md 的审稿意见：
逐条对照代码核实（不要盲从）；成立的 P0/P1 修复并重跑测试；误判项给代码证据；
完成后 git add -A && git commit -m "fix: address review round 1"。
```

右 Pane 复审：

```text
对照 .review/round-1.md 和 git diff main...HEAD 复审：
确认 P0/P1 是否解决、是否引入回归；没问题输出 PASS，否则输出新问题（不要改文件）。
```

### 6.6 合并清理

切回主会话（`Ctrl+a s` 选主会话，或新终端 `tmux attach -t myproj`），在 `~/code/myproj`：

```bash
git merge --no-ff task/hello -m "merge: hello"
ai-task-done hello       # 先预览清理范围
ai-task-done hello --yes # 确认后执行
git worktree list
```

**在做什么**：合并分支；确认后关 `ai-hello` 会话、删干净的 worktree、尝试安全删除已合并分支。若任务 worktree 还有未提交或未跟踪内容，脚本会停止。

**替代**：手动等价三步：

```bash
tmux kill-session -t ai-hello
git worktree remove ~/worktrees/myproj-hello
git branch -d task/hello
```

---

## 第 7 步：日常速查

```bash
# 新项目
mkdir -p ~/code/proj && cd ~/code/proj
tmux new -s proj
claude                      # 让 AI git init + 写代码 + 提交

# 已有仓库，单任务
cd ~/code/proj
git switch -c task/x        # 或让 AI 建分支
claude                      # 在 tmux Window 里

# 已有仓库，并行任务
git worktree add -b task/y ../proj-y main
tmux new-window -n y -c ../proj-y 'claude'
# 或者一键：ai-task y --worktree

# 会话管理
tmux ls
tmux attach -t 名字
tmux switch-client -t 名字   # 已在 tmux 里时
tmux kill-session -t 名字

# worktree
git worktree list
git worktree remove ../proj-y
git worktree prune
```

**复制粘贴**：Ghostty 拖选即复制，`Ctrl+Shift+V` 粘贴；tmux 里 `Ctrl+a [` → `v` 选 → `y` 复制 → `Ctrl+a ]` 粘贴，`q` 退出；`Shift+拖选` 绕开 tmux 鼠标捕获。

**Markdown**：双击 `.md` 默认用 **MarkText**（专用 Markdown 编辑器）打开；右键「打开方式」可选 Zettlr / mdview / xed，或命令行 `mdopen 文件.md` 弹选择器。`mdview 文件.md` 仍可用（pandoc 转 HTML 后在浏览器只读查看，带目录）。切换双击默认：`xdg-mime default <MarkText 或 mdview>.desktop text/markdown text/x-markdown`。

---

## 命令与替代方案总表

| 场景 | 命令 | 替代 / 更好选择 |
|---|---|---|
| 多开终端 | Ghostty 标签 `Ctrl+Shift+T` | WezTerm / kitty；Warp 有块复制但无持久会话 |
| 持久会话 | `tmux new -s demo` | `tmux new-session -s demo`；tmuxinator；Zellij |
| 重进会话 | `tmux attach -t demo` | `tmux a -t demo`；tmux 内 `tmux switch-client -t demo` |
| 新项目 | `mkdir` + `tmux` + agent | 直接 Ghostty 标签跑 AI（不持久） |
| 初始化仓库 | 让 AI `git init -b main` | 自己敲 `git init -b main` |
| 单任务分支 | `git switch -c task/x` | 让 AI 建分支 |
| 并行任务 | `git worktree add -b task/x ../proj-x main` | `ai-task x --worktree` |
| 换实施者 | 默认 `agy` | `AGY_CMD=claude ai-task ...` |
| 只读审稿 | 右 Pane `codex-review` | `codex exec -s read-only -o .review/round-1.md "..."`；`codex review --base main` |
| 保存审稿 | `ai-review-save hello 1` | `codex exec -o` 直接落盘；`tmux pipe-pane` |
| 提交新文件 | `git add -A && git commit -m` | 不要用 `git commit -am` |
| 合并清理 | `git merge --no-ff` + `ai-task-done` | `git merge --squash`；手动 `worktree remove` + `branch -d` |
