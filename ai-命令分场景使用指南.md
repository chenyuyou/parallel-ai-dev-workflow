# AI 命令分场景使用指南（ai-task / ai-tmux / ai-review-save / ai-task-done / ai-alert / ai-doctor）

> 适用机器：Air-14（Linux Mint，tmux + agy + codex-review 已安装，`ai-doctor all` 6 项全绿）
> 相关文档：`AI多任务并行工作流指南.md`（完整 SOP）、`工具与AI效率指南.md`（工具总览）、`快速上手-AI效率工作流.md`（含 Zellij 的 `zai`/`zaip`）
> 本文件只讲 tmux 系列的 `ai-*` 命令。

---

## 0. 30 秒速查表

| 你的情况 | 命令 | 会新建什么 | 不会新建什么 |
|---|---|---|---|
| 已有 Git 项目，正式开发任务（推荐） | `cd 项目 && ai-task <任务名> --worktree` | worktree 文件夹、`task/<任务名>` 分支、tmux 会话 `ai-<任务名>` | 不需要你手动建文件夹 |
| 已有 Git 项目，临时小改 | `cd 项目 && ai-task <任务名>` | 仅 tmux 会话 `ai-<任务名>` | 不建文件夹、不建分支 |
| 已有项目（Git/非 Git），通用多 AI 工作台 | `cd 项目 && ai-tmux` | 仅 tmux 会话 `ai-<目录名>` | 不建文件夹、不建分支 |
| 全新项目，正式开发 | `mkdir` → `cd` → `git init` → 首次提交 → `ai-task <任务名> --worktree` | Git 仓库 + worktree + 分支 + tmux 会话 | — |
| 全新非代码目录，只想用 AI | `mkdir` → `cd` → `ai-tmux` | 仅 tmux 会话 | 不要求 Git |
| 回到已有任务 | `tmux attach -t ai-<任务名>` 或回原项目再执行 `ai-task <任务名> --worktree` | 不新建 | — |
| 保存右侧审稿输出 | `ai-review-save <任务名> <轮次>` | `<任务worktree>/.review/round-<轮次>.md` | — |
| 任务结束清理 | `ai-task-done <任务名>` 预览；`ai-task-done <任务名> --yes` 执行 | 删除 worktree / 审稿快照 / tmux 会话 / 已合并分支 | — |
| 检查依赖与环境 | `ai-doctor all` | 无 | — |
| 提醒/通知 | `ai-alert ...`（平时由 hooks 自动触发） | 无 | — |

**最小记忆口诀：**

- 要隔离任务 → `cd 已有仓库 && ai-task <名字> --worktree`
- 临时在当前目录干 → `cd 已有仓库 && ai-task <名字>`
- 只想开多个 AI 窗口 → `cd 已有项目 && ai-tmux`
- 新建项目先 `git init` + 首次提交，再 `ai-task --worktree`
- 回到旧任务 → `tmux attach -t ai-<名字>`
- 做完清理 → `ai-task-done <名字>` 再 `--yes`

---

## 1. 先理解核心概念

### 1.1 tmux 会话

`ai-task` / `ai-tmux` 都是**创建一个 tmux 会话并自动 attach 进去**，不是简单开一个终端窗口。

- 分离（任务继续在后台跑）：`Ctrl-a` 然后按 `d`
- 查看所有会话：`tmux ls`
- 重新进入：`tmux attach -t <会话名>`
- tmux 前缀键是 **`Ctrl-a`**，不是默认的 `Ctrl-b`

### 1.2 Git worktree 是什么

`ai-task <名字> --worktree` **不是** `git init` 一个新仓库，也**不是** clone，而是给已有仓库开一个 linked worktree：

```
~/parallel-ai-dev-workflow/                  主仓库（当前分支不变）
~/worktrees/parallel-ai-dev-workflow-demo/   任务 worktree（分支 task/demo）
    └─ .git                                   一个文件，指向主仓库 .git/worktrees/...
```

逻辑：
- 新文件夹是一个**完全正常的 Git 工作区**：可以 `git status`、`git diff`、`git add`、`git commit`
- 和主仓库**共享提交历史、远程地址、对象库**，不复制整个仓库
- 工作区隔离：任务里的未提交改动只在任务 worktree，主仓库不受影响
- 未跟踪文件默认不会带过去（如 `.env`）；需要共享时用 `--link-env` 建软链接
- 多个任务各自一个 worktree + 各自分支 `task/<名字>`，可以并行不互相踩文件
- 任务完成提交后，需要自己合并回主分支（`git merge task/demo` 等）

### 1.3 `ai-task` 做了哪些事

在任意 Git 仓库（或其 worktree）里执行 `ai-task <任务名> [选项]`：

1. 校验任务名：只能包含字母、数字、`_`、`-`，最长 64 字符
2. 如果会话 `ai-<任务名>` 已存在 → 直接 attach（或 switch-client），不重复创建
3. 若带 `--worktree`：
   - 找到主仓库根目录和仓库名 `<repo>`
   - `WT_ROOT=${AI_WT_ROOT:-~/worktrees}`
   - 目标目录：`$WT_ROOT/<repo>-<任务名>`
   - 分支：`task/<任务名>`
   - 以 `HEAD`（或 `--worktree <基准分支>` 指定的分支）为基准创建 worktree
   - 目标目录已存在且是登记的 worktree 且分支一致 → 复用；否则报错
   - 如果带 `--link-env`：把主仓库 `.env` 软链接到任务目录（已有 `.env` 则不覆盖，报错）
4. 创建 tmux 会话 `ai-<任务名>`：
   - 窗口 `work`，标题/窗格：左 `agy`（实施），右 42% `codex-review`（只读审稿）
   - 新窗口 `shell`，工作目录相同（用来跑测试、`git diff`、`ai-review-save`）
5. attach 到该会话

可覆盖的环境变量：

```bash
AGY_CMD=claude ai-task demo --worktree      # 左侧实施者改用 claude
CODE_REVIEW_CMD=codex-review ai-task demo   # 右侧审稿命令（默认 codex-review）
AI_WT_ROOT=/data/worktrees ai-task demo --worktree  # worktree 根目录，默认 ~/worktrees
```

### 1.4 `ai-task` 与 `ai-tmux` 的区别

| | `ai-task` | `ai-tmux` |
|---|---|---|
| 目的 | 一个**代码任务**的双 AI 协作 | 一个**目录级别**的通用多 AI 工作台 |
| 需要 Git？ | `--worktree` 需要；不加不需要 | 不需要 |
| 是否建分支/worktree | `--worktree` 会建；默认不建 | 不建 |
| 默认窗格 | 左 `agy` + 右 `codex-review` | `claude` / `codex` / `agy` 三窗格（可自定义） |
| 会话名 | `ai-<任务名>` | `ai-<目录名>` 或 `-n` 指定 |
| 收尾 | `ai-review-save` + `ai-task-done` | `tmux kill-session -t <会话名>` |

> 另外 `zai` / `zaip` 是 **Zellij** 版的两栏布局（不是 tmux），见 `快速上手-AI效率工作流.md`，不要和本文命令混用。

---

## 2. 场景 1：已有 Git 项目，正式开发任务（推荐 `--worktree`）

### 适用
- 要改代码、需要独立分支、可能要跑多轮审稿、或同时开多个任务
- 希望审稿人看到干净的 `git diff`

### 命令

```bash
cd ~/parallel-ai-dev-workflow
git status                 # 建议工作区干净，新 worktree 默认基于当前 HEAD
ai-doctor all              # 可选，确认依赖/查看已有 worktree
ai-task demo --worktree
```

常用变体：

```bash
ai-task demo --worktree main            # 基于 main 创建
ai-task demo --worktree origin/main     # 基于远程 main 创建
ai-task demo --worktree --link-env      # 额外把主仓 .env 软链进任务目录
AGY_CMD=claude ai-task demo --worktree  # 左窗格改用 Claude Code
```

### 逻辑解释

- 为什么推荐 worktree：主仓库不动，任务在 `~/worktrees/<repo>-demo` + 分支 `task/demo` 中完成；即使同时开其他任务也不会抢同一个工作目录。
- 为什么基于 HEAD：保证审稿时 `git diff` 里只有本任务改动；开工前工作区越干净，diff 越可信。
- 为什么 `.env` 默认不共享：避免任务里的 AI 误改/误删共享配置；需要时明确加 `--link-env`。
- 如果当前目录不是 Git 仓库，`--worktree` 会报错；如果目标分支 `task/demo` 已存在但 worktree 不存在，也会报错，需要用新的任务名或先检查 `git worktree list`。
- 如果 tmux 会话 `ai-demo` 已存在，再执行 `ai-task demo --worktree` 会直接进入旧会话。

### 任务内怎么用

```text
窗口 work：
  左窗格  agy           → 改代码、跑测试
  右窗格  codex-review  → 只读审查（不能改文件）
窗口 shell：
  跑 git status / git diff / pytest / ai-review-save ...
```

常用按键：
- 切窗格：`Ctrl-a` 然后方向键 / `h j k l`
- 切窗口：`Ctrl-a n`（或 `Ctrl-a 0` / `Ctrl-a 1`）
- 临时离开：`Ctrl-a d`
- 回来：`tmux attach -t ai-demo`，或回原项目执行 `ai-task demo --worktree`

### 任务收尾

```bash
cd ~/parallel-ai-dev-workflow
ai-task-done demo          # 只预览清理范围
ai-task-done demo --yes    # 确认后执行：关 tmux、删 worktree/review 快照、删已合并的 task/demo 分支
ai-task-done demo --yes --keep-branch   # 保留分支
```

逻辑：`ai-task-done` 会先检查：
- 任务 worktree 有未提交/未跟踪文件 → 拒绝清理（先提交或清理干净）
- 审查快照目录 `<repo>-<task>-review` → 强制移除（执行前确认里面没有要保留的文件）
- 分支只在能安全删除（已合并）时才删；未合并则保留并提示

---

## 3. 场景 2：已有 Git 项目，临时小改（不加 `--worktree`）

### 适用
- 只改一两处、不需要独立分支、不想创建 worktree

### 命令

```bash
cd ~/parallel-ai-dev-workflow
ai-task quickfix
```

逻辑：
- 只在**当前目录**创建 tmux 会话 `ai-quickfix`，不会新建文件夹、不会建分支
- 左右仍是 `agy` 和 `codex-review`，共用当前目录
- 风险和约束：两个 AI 在同一工作目录；**不要同时开多个这类任务**，否则所有 AI 改的是同一份文件，diff 和结果会互相污染；审稿时左侧必须停手
- 因为没有独立分支，改动会直接落在当前分支的工作区里

---

## 4. 场景 3：已有项目，通用多 AI 工作台（`ai-tmux`）

### 适用
- 只想同时开 `claude` / `codex` / `agy` 聊天、写文档、探索代码
- 不涉及任务分支、不需要 worktree
- 目录不是 Git 仓库也可以

### 命令

```bash
cd ~/你的项目
ai-tmux                                # 当前目录，默认 claude + codex + agy 三窗格
ai-tmux ~/proj                         # 指定目录，会话名 ai-proj
ai-tmux ~/proj claude                  # 只开 claude（单窗格）
ai-tmux ~/proj claude codex            # 指定多个工具
ai-tmux -n 客户A ~/proj claude codex   # 自定义会话名
ai-tmux -d ~/proj                      # 后台创建不进入，打印「会话名 + 目录」
```

逻辑：
- 会话名默认 `ai-<目录名>`（特殊字符会被替换成 `-`），同样支持在 tmux 内 `switch-client` 不嵌套
- 每个工具占一个窗格，`tiled` 布局；工作目录都是指定目录
- 不创建分支、不做隔离；改动直接落在目录里
- 收尾：`tmux kill-session -t ai-<目录名>`（或 `tmux kill-session -t 自定义名`）

---

## 5. 场景 4：全新项目

### 4.1 要用 Git 管理、正式任务

```bash
mkdir -p ~/myproj && cd ~/myproj
git init
git commit --allow-empty -m "init"   # 必须先有一次提交，HEAD 才存在
ai-task first-task --worktree
```

逻辑：`git worktree add ... HEAD` 需要一个有效提交作基准；空仓库没有 HEAD，所以必须先空提交/首次提交。

结果：
- 任务目录 `~/worktrees/myproj-first-task/`
- 分支 `task/first-task`
- tmux 会话 `ai-first-task`

### 4.2 不打算用 Git，只想 AI 协作写文档/代码

```bash
mkdir -p ~/notes && cd ~/notes
ai-tmux
```

不要求 Git；没有 worktree/分支隔离。若仍想用 `ai-task` 也行，不加 `--worktree` 即可（同样只建 tmux 会话）。

---

## 6. 场景 5：查看/回到已有任务

```bash
tmux ls                      # 列出所有会话，如 ai-demo、ai-proj
tmux attach -t ai-demo       # 直接回到会话
```

或者回主仓库再执行同一条创建命令（检测到会话已存在会直接进入）：

```bash
cd ~/parallel-ai-dev-workflow
ai-task demo --worktree
```

特殊情况：tmux 会话被意外关掉/机器重启后，worktree 还在：

```bash
cd ~/parallel-ai-dev-workflow
ai-task demo --worktree      # 会复用已存在的 worktree 和分支 task/demo，重新建会话
```

不要在主仓库执行不加 `--worktree` 的 `ai-task demo` 来“恢复任务”，那会在主仓库当前分支另开会话，而不是进入任务 worktree。

---

## 7. 场景 6：任务内审稿闭环（`ai-review-save`）

标准 5 步闭环（同目录和 worktree 都适用）：

1. **左窗格 `agy` 实施**：改代码、跑测试
2. **冻结边界**：审稿期间左侧停手；用 `git add -N .` 让新建的未跟踪文件也进入 `git diff`
3. **右窗格 `codex-review` 审稿**：只读沙箱，让它审查 `git diff`，在终端输出分级问题（不要喂 `agy` 的自我总结，避免锚定）
4. **保存审稿**：
   ```bash
   ai-review-save demo 1
   ```
   它把右侧窗格最近 2000 行 capture 到：
   `~/worktrees/<repo>-demo/.review/round-1.md`
   （`.review/` 在全局 gitignore 里，不会污染提交）
5. **左窗格 `agy` 修复**：让 `agy` 读 `.review/round-1.md`，逐条核实、修复合理项、对误判给出证据；需要第二轮再 `ai-review-save demo 2`

注意：
- `ai-review-save` 要在**主仓库或任务 worktree** 里运行（它用 `git rev-parse --show-toplevel` 找仓库名，再定位 `~/worktrees/<repo>-<任务名>`）
- 它抓的是 tmux 会话 `ai-<任务名>` 的中 `work` 窗口第 2 个窗格（右侧审稿窗格），所以必须保证会话仍在运行
- `codex-review` 是只读的，不能自己写文件；`ai-review-save` 就是“零复制交接”的落盘动作

---

## 8. 场景 7：清理/收尾（`ai-task-done`）

```bash
cd ~/parallel-ai-dev-workflow
ai-task-done demo              # 1) 先预览将会清理什么（不会执行）
ai-task-done demo --yes        # 2) 确认后执行
ai-task-done demo --yes --keep-branch   # 保留分支
```

清理内容：
- 关闭 tmux 会话 `ai-demo`
- 移除任务 worktree `~/worktrees/<repo>-demo`
- 强制移除审查快照目录 `~/worktrees/<repo>-demo-review`
- 尝试安全删除已合并的分支 `task/demo`（未合并则保留并提示）

安全规则：
- 任务 worktree 有未提交或未跟踪内容 → 直接报错停止，不会删
- 必须在主仓库或任务 worktree 内运行
- 不加 `--yes` 永远只预览

---

## 9. 场景 8：检查、提醒与单独启动

### `ai-doctor`

```bash
ai-doctor              # 全部检查
ai-doctor task         # 只查 tmux
ai-doctor worktree     # 只查 git
```

检查 `git / tmux / agy / codex / codex-review / shellcheck` 是否在 PATH，并显示当前 Git 仓库状态和 worktree 列表。当前 Air-14 结果：6 项可用、0 缺失。

### `ai-alert`

自动挂载：
- Claude Code：`~/.claude/settings.json` 的 `Notification` / `Stop` hooks 调用 `ai-alert claude`
- Codex：`~/.codex/config.toml` 的 `notify` 调用 `ai-alert codex`

手动用法/测试：

```bash
ai-alert agy "任务完成"
ai-alert codex '{"type":"agent-turn-complete","last-assistant-message":"完成"}'
echo '{"hook_event_name":"Notification","message":"测试提醒"}' | ai-alert claude
```

行为：
- 在 tmux 中：当前窗格显示消息 + 窗口状态栏变橙色高亮
- 在桌面：Cinnamon 桌面通知（需要 `DISPLAY` / `DBUS_SESSION_BUS_ADDRESS`）
- 不在 tmux 里时只弹桌面通知（Zellij 里同理，无窗口高亮）

### 单独开某个 AI

不一定非用 `ai-*`：

```bash
claude                 # Claude Code 交互
claude -c              # 继续上个会话
agy                    # Antigravity
codex                  # Codex
codex-review           # 只读 Codex
```

如果只想在某个目录开一个指定工具，用 `ai-tmux ~/proj claude` 也行。

---

## 10. 常见错误与排查

| 现象/报错 | 原因 | 处理 |
|---|---|---|
| `错误：任务名仅可包含英文字母、数字、下划线和短横线` | 任务名含中文/点号/斜杠等 | 用 `fix-login`、`feat_wifi` 这类名字 |
| `--worktree` 报 `当前目录不在 Git 仓库内` | 还没进入 Git 项目 | 先 `cd` 到仓库；或去掉 `--worktree` |
| 新项目 `--worktree` 失败 | 仓库还没有任何 commit | `git commit --allow-empty -m init` 后再试 |
| `分支 task/xxx 已存在，但目标 worktree 不存在` | 之前创建过/残留分支 | `git worktree list` 检查；换任务名，或手动清理旧分支 |
| `目标路径已存在但不是此仓库登记的 worktree` | `~/worktrees/<repo>-<task>` 被别的目录占用 | 换任务名或检查该目录 |
| 再运行 `ai-task demo` 没重新创建 | 会话 `ai-demo` 已存在，脚本直接 attach | 正常行为；想重建先 `ai-task-done demo --yes` 或 `tmux kill-session -t ai-demo` |
| `ai-task-done` 报有未提交/未跟踪内容 | 任务 worktree 不干净 | 先 `git -C ~/worktrees/<repo>-<task> status` 处理/提交，再清理 |
| `ai-review-save` 找不到审稿窗格 | 会话不在运行 / 任务名写错 | `tmux ls` 确认 `ai-<任务名>` 存在，或回原项目 `ai-task <任务名> --worktree` 重新进入 |
| `ai-review-save` 保存到了主仓库而不是 worktree | 任务 worktree 不存在（名字错或已清理） | 确认 `~/worktrees/<repo>-<task>` 存在；脚本找不到时会退到当前仓库根 |
| 两个 AI 同时改同一文件 | 用了同一目录/普通模式开多个会话 | 正式任务一律用 `--worktree`，一个任务一个 worktree |
| 关掉终端后任务没了 | 直接在 tmux 外或直接退出？ | 养成习惯：在 tmux 会话里跑任务，离开用 `Ctrl-a d` 分离；`tmux ls` 查看 |

---

## 11. 命令与参数完整速查

```text
ai-task <任务名> [--worktree [基准分支]] [--link-env]
  默认：当前目录开 tmux 会话 ai-<任务名>（左 agy / 右 codex-review + shell 窗口）
  --worktree：创建 ~/worktrees/<repo>-<任务名>，分支 task/<任务名>，基准默认 HEAD
  --link-env：仅 worktree 模式；把主仓 .env 软链到任务目录
  环境变量：AI_WT_ROOT（默认 ~/worktrees）、AGY_CMD（默认 agy）、CODE_REVIEW_CMD（默认 codex-review）

ai-tmux [-d] [-n 会话名] [目录] [工具 …]
  默认：当前目录，claude / codex / agy 三窗格，会话名 ai-<目录名>
  -d：后台创建不进入；-n：指定会话名；目录可选；工具可指定 1 个或多个

ai-review-save <任务名> <轮次>
  在会话 ai-<任务名> 的 work 窗口第 2 窗格保存最近 2000 行到：
  <任务 worktree>/.review/round-<轮次>.md

ai-task-done <任务名> [--keep-branch] [--yes]
  预览/清理会话、任务 worktree、审查快照目录、已合并分支
  --keep-branch：保留分支；--yes：真正执行

ai-doctor [all|task|worktree]

ai-alert <tool> [消息文本…]
ai-alert <tool> '<json>'
↑ 平时由 Claude Code hooks / Codex notify 自动调用
```

tmux 常用按键（前缀 `Ctrl-a`）：

| 操作 | 按键 |
|---|---|
| 切窗格 | `Ctrl-a` + 方向键 / `h j k l` |
| 切窗口 | `Ctrl-a n` / `Ctrl-a 0` `Ctrl-a 1` |
| 分离（后台继续） | `Ctrl-a d` |
| 全屏当前窗格 | `Ctrl-a z` |
| 关闭当前窗格 | `Ctrl-a x` |
| 新窗口 | `Ctrl-a c` |
| 滚动/复制模式 | `Ctrl-a [` |

---

## 12. 推荐的标准一天流程

```bash
# 早上：进入项目，开一个任务
cd ~/parallel-ai-dev-workflow
git status
ai-task fix-something --worktree

# 在 tmux 里：
#   左 agy 实施 → shell 里 git add -N . → 右 codex-review 审稿
#   shell 里：ai-review-save fix-something 1
#   左 agy：阅读 .review/round-1.md 并修复
#   （可选 round 2）
#   Ctrl-a d 分离去干别的；ai-alert 会提醒

# 回来
tmux attach -t ai-fix-something
# 或 cd ~/parallel-ai-dev-workflow && ai-task fix-something --worktree

# 提交合并后收尾
cd ~/parallel-ai-dev-workflow
ai-task-done fix-something          # 预览
ai-task-done fix-something --yes    # 执行
```
