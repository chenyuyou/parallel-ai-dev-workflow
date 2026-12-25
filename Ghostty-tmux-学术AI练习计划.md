# Ghostty + tmux 学术 AI 练习计划

> 开始日期：2026-12-25（周五）｜每天 15–20 分钟，只练一个主题
> 目标：用 Ghostty + tmux 搭一个稳定的学术工作台（读文献 / 写论文 / 跑数据分析 / 和 AI 协作），关掉窗口也不丢现场。

## 先记住 3 件事

1. **Ghostty 是显示器，tmux 是工作台**：Ghostty 负责画窗口；tmux 在后台保存会话，关窗口、SSH 断开都不丢。
2. **本机 tmux 前缀键是 `Ctrl+a`**（已从默认的 Ctrl+b 改过）。按键写法：先按 `Ctrl+a`，松手，再按动作键。
3. **两种操作不要混**：
   - 在普通 shell 里输入的是 **tmux 命令**（如 `tmux new -s paper`、`tmux a -t paper`）
   - 进入 tmux 后按的是 **tmux 快捷键**（如 `Ctrl+a c`、`Ctrl+a d`），它们是键绑定，不是 shell 命令
   - 在 tmux 里按 `Ctrl+a :` 可以输入内部命令（如 `split-window -v`），等价于快捷键

### 常用 tmux 命令（在 shell 里输入）

| 想做什么 | 命令 |
|---|---|
| 新建命名会话 | `tmux new -s paper` |
| 列出会话 | `tmux ls` |
| 回到会话 | `tmux a -t paper` |
| 后台新建会话 | `tmux new -d -s paper` |
| 关闭会话 | `tmux kill-session -t paper` |

### 常用 tmux 快捷键（进入 tmux 后按，前缀 `Ctrl+a`）

| 按键 | 作用 |
|---|---|
| `Ctrl+a` 然后 `d` | 脱离（会话继续在后台跑） |
| `Ctrl+a` 然后 `c` | 新建窗口 |
| `Ctrl+a` 然后 `\|` / `-` | 竖分屏 / 横分屏 |
| `Ctrl+a` 然后 `h j k l` | 在窗格间切换（或鼠标点击） |
| `Ctrl+a` 然后 `z` | 放大/还原当前窗格 |
| `Ctrl+a` 然后 `r` | 给当前窗口改名 |
| `Ctrl+a` 然后 `S` / `Q` | 新建命名会话 / 关闭当前会话 |
| `Ctrl+a` 然后 `e` / `g` / `t` | 弹出终端 / glow 预览 Markdown / btop |
| `Ctrl+a` 然后 `F` | tmux-fzf 模糊切换会话/窗口/窗格 |
| `Ctrl+a` 然后 `[` | 进入复制模式（也可直接用鼠标拖选） |

---

## 第 1 天｜2026-12-25（周五）：会话的建立、离开、回来

**目标**：会 `new / detach / ls / attach`，知道关掉 Ghostty 也不会丢。

1. 打开 Ghostty，执行：
   ```bash
   mkdir -p ~/research/paper-demo && cd ~/research/paper-demo
   tmux new -s paper
   ```
2. 在 tmux 里：`Ctrl+a c` 新建窗口，`Ctrl+a r` 改名为 `write`；再建窗口 `ai`、`shell`。
3. 在 `ai` 窗口输入 `claude`，随便问一句，然后 `Ctrl+a d` 脱离。
4. 回到普通终端后：`tmux ls` 看到 `paper`；`tmux a -t paper` 回到现场，确认 Claude 还在。
5. 再 `Ctrl+a d` 脱离，尝试直接关掉 Ghostty 窗口再重新打开，`tmux a -t paper` 仍能回来。
6. `Ctrl+a S` 新建第二个会话 `notes`，`tmux ls` 看到两个会话。

**验收**：能说出 `tmux new -s`、`Ctrl+a d`、`tmux a -t` 的区别，并成功脱离/回来一次。

---

## 第 2 天｜2026-12-26（周六）：窗口、分屏、历史与复制

**目标**：不用鼠标也能切分屏，会用鼠标滚轮和复制。

1. 进入 `paper` 会话，`Ctrl+a |` 竖分屏、`Ctrl+a -` 横分屏，用 `Ctrl+a h/j/k/l` 切换；`Ctrl+a z` 放大/还原。
2. 在一个窗格里跑 `top` 或 `btop`，用 `Ctrl+a t` 弹窗看 btop，按 `q` 关闭。
3. 生成一个 Markdown 文件，按 `Ctrl+a g` 用 glow 预览；按 `Ctrl+a e` 弹出临时终端，`exit` 关闭。
4. 鼠标点击窗格、滚轮翻历史；鼠标拖选一段文字会自动进剪贴板（Ghostty `copy-on-select = both`）。
5. 按 `Ctrl+a [` 进入复制模式：方向键移动、`v` 开始选择、`y` 复制到系统剪贴板，`q` 退出。
6. `Ctrl+a F` 用 tmux-fzf 在窗口/窗格间切换一次。
7. 练习 `Ctrl+a Q`（会关闭当前会话，先在测试会话里试）：新建 `scratch` 会话再关闭它。

**验收**：不查表能完成 `竖分屏 → 切窗格 → 放大 → 预览 Markdown → 脱离 → 回来`。

---

## 第 3 天｜2026-12-27（周日）：搭一个学术工作台

**目标**：把“写 / AI / 终端”固定到三个窗口，形成自己的论文工作区。

```bash
mkdir -p ~/research/paper-2026 && cd ~/research/paper-2026
tmux new -s paper2026
```

1. 窗口 1 改名 `write`：打开你的写作工具或 `nvim notes.md` / `glow -p notes.md`。
2. 窗口 2 改名 `ai`：运行 `claude`（或 `codex`），让它帮你梳理大纲、读摘要、改一段文字。
3. 窗口 3 改名 `shell`：跑数据处理或编译（例如 `python script.py`、`Rscript analysis.R`、`xelatex paper.tex`）。
4. 在 `write` 窗口里用 `Ctrl+a |` 分一个窄窗格专门看 `glow -p notes.md`，左写右看。
5. 脱离（`Ctrl+a d`），重新打开 Ghostty 再 `tmux a -t paper2026`，确认三个窗口都在。
6. 把常用命令记进 `notes.md` 顶部，下次直接看。

**验收**：一个会话里同时完成“查资料（AI）+ 写笔记 + 跑命令”，中途关掉窗口也不丢。

---

## 第 4 天｜2026-12-28（周一）：用 `ai-tmux` 和 AI 协作

**目标**：一键起 AI 工作会话，利用提醒机制不用盯着 AI。

1. 看帮助：`ai-tmux -h`。
2. 在论文目录启动默认三窗格：
   ```bash
   ai-tmux ~/research/paper-2026
   ```
   默认会开 `claude`、`codex`、`agy` 三个窗格。
3. 只开一个 AI 窗格：`ai-tmux ~/research/paper-2026 claude`；再用 `Ctrl+a d` 脱离。
4. 在 tmux 里再运行 `ai-tmux` 会自动 `switch-client`，不会嵌套。
5. 让 AI 跑一个稍长的任务（例如“总结这 3 个文件的要点”），切到别的窗口做别的事；完成/请求授权时 `ai-alert` 会在 tmux 窗口高亮并弹桌面通知。
6. 用 `Ctrl+a F` 在多个会话之间切换，例如 `paper2026` 和 `notes`。

**验收**：能用 `ai-tmux` 创建/进入 AI 会话，能在 AI 工作时切走，收到提醒再回来。

---

## 第 5 天｜2026-12-29（周二）：Git 与 worktree 管理论文/实验版本

**目标**：论文或分析代码有版本可回滚，多个尝试互不干扰。

1. 在论文目录初始化仓库（若还没有）：
   ```bash
   cd ~/research/paper-2026
   git init -b main
   git add -A && git commit -m "init paper workspace"
   ```
2. 日常改动后提交：`git add -A && git commit -m "说明"`；看历史 `git log --oneline`。
3. 开一个并行尝试（不改动主目录）：
   ```bash
   ai-task demo --worktree
   ```
   它会创建 `~/worktrees/<仓库名>-demo` 和分支 `task/demo`；需要共享主仓库的 `.env` 时再加 `--link-env`。
4. 在 worktree 里改完并提交，确认没问题后回主仓库合并：
   ```bash
   git merge --no-ff task/demo
   ```
5. 清理（先预览，再执行）：
   ```bash
   ai-task-done demo
   ai-task-done demo --yes
   ```
6. 记住安全闸：任务 worktree 有未提交/未跟踪文件时 `ai-task-done` 会拒绝清理。

**验收**：能完成一次“初始化 → 提交 → worktree 尝试 → 合并 → 清理”。

---

## 第 6 天｜2026-12-30（周三）：综合演练与固定节奏

**目标**：不查文档独立走一遍完整学术流程。

1. 从零开始：新建论文目录 → `tmux new -s ...` → 三窗口（`write` / `ai` / `shell`）。
2. 让 AI 读一份摘要/笔记并给出提纲 → 写入 `notes.md` → `Ctrl+a g` 预览。
3. 跑一段数据分析/编译命令，中途 `Ctrl+a d` 脱离，关掉 Ghostty 再回来。
4. 提交一次 Git，开一个 worktree 做小改动，合并并清理。
5. 整理自己的速查卡：把实际最常用的 5 个快捷键写在 `notes.md` 末尾。
6. 以后每周：`local-tools update` 自动跑；需要时手动 `tmux a` 回到旧会话。

**验收**：以上流程不看本文件也能完成；知道自己遇到问题先查 `tmux ls`、`ai-doctor`、`start`/`guide` 文档。

---

## 每天结束的固定动作

```text
Ctrl+a d          # 脱离，让任务留在后台
tmux ls           # 确认会话还在
tmux a -t 名字    # 回来继续
```

## 遇到问题先查

- `tmux ls` 看有哪些会话
- `ai-doctor` 检查 tmux/git/AI 命令是否就绪
- 终端里 `start` 打开《快速上手-AI效率工作流》
- 终端里 `guide` 打开《工具与AI效率指南》
- 仓库文档：`从零上手-Ghostty-tmux-AI-Git-worktree.md`
