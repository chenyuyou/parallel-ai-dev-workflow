# 双 AI 协作上手指南：一个写（agy），一个审（codex-review）

> 目标：在 **同一个仓库** 里，左窗格用 `agy` 写代码，右窗格用 `codex-review`（只读）审查，靠 `git diff` 和 `.review/round-N.md` 交接，不靠人肉复制长对话。
> 配套教程：`glow -p ~/Documents/快速上手-AI效率工作流.md`、`glow -p ~/Documents/工具与AI效率指南.md`。
> 完整仓库文档：`~/parallel-ai-dev-workflow/AI多任务并行工作流指南.md` 第四节。

---

## 一、原理：为什么是「一个终端窗口里开两个窗格」

要满足三件事：

1. **两个 AI 看同一个目录**：左边改了文件，右边必须能读到最新内容。所以两个窗格必须在同一个 Git 仓库目录里。
2. **审查方不能改代码**：`codex-review` 就是 `codex -s read-only` 的包装（只读沙箱），它想改也改不了。
3. **交接靠文件和 git diff**：左边写完后，右边自己跑 `git diff` 看改动、输出审稿报告；报告用 `ai-review-save` 存成 `.review/round-1.md`；左边去读这个文件改代码。避免把长对话粘来粘去，也避免审稿人被「我改得多好」的总结带偏（锚定偏差）。

为什么用 **tmux/zellij** 而不是 Ghostty 原生分屏：

- tmux/zellij 的窗格是**脚本可编程**的：`ai-task` 能用命令自动左右分屏、往左窗格输入 `agy`、往右窗格输入 `codex-review`；`ai-review-save` 能用 `tmux capture-pane` 自动把右窗格输出抓下来存文件。
- tmux 会话可以 **detach 后台运行**，关掉终端窗口也不丢；Ghostty 原生分屏关窗口就全没了。
- Ghostty 原生分屏适合临时/轻量手审。

### 术语对照

| 层 | 是什么 | 本机用的 |
|---|---|---|
| 终端窗口 | 画字、收键盘的窗口 | Ghostty（一个 tab 一个 Shell） |
| 多路复用器 | 在终端里管理「会话/窗口/窗格」，可后台运行 | tmux 或 zellij（二选一） |
| 窗格（pane） | 终端里左右/上下劈开的一块 | 左边 `agy`，右边 `codex-review` |
| `agy` | Google Antigravity CLI，**写**代码的 | 左窗格 |
| `codex-review` | `codex` 的只读包装，**审**代码的 | 右窗格 |

> tmux 和 zellij 只选一种跑这套流程。下面主推 **tmux 的 `ai-task`**（`ai-review-save` 只认 tmux），最后附 zellij 和 Ghostty 分屏的用法。

### 本机相关命令一览（都在 `~/.local/bin`）

| 命令 | 作用 |
|---|---|
| `ai-task <任务名> [--worktree [基准分支]] [--link-env]` | 启动 tmux 会话 `ai-<任务名>`：左 agy / 右 codex-review + shell 窗口；`--worktree` 建隔离 worktree 和 `task/<任务名>` 分支 |
| `ai-review-save <任务名> <轮次>` | 抓取右窗格最近 2000 行输出，存到 `.review/round-<轮次>.md` |
| `ai-task-done <任务名> [--keep-branch] [--yes]` | 清理：删 worktree、关 tmux 会话、尝试安全删分支（不加 `--yes` 只预览） |
| `codex-review` | `codex -s read-only` 只读审稿包装 |
| `zaip [会话名]` | zellij 布局 `ai-pair.kdl`：左 58% agy / 右 42% codex-review + shell 标签 |
| `zai [会话名]` | zellij 布局 `zai.kdl`：左 codex / 右 agy + shell 标签 |

---

## 二、准备（一次性）

确认 Git 身份已配置（本机已配好：`chenyuyou` / `chenyuyou@126.com`）：

```bash
git config --global user.name "chenyuyou"
git config --global user.email "chenyuyou@126.com"
```

确认 `.review/` 被全局忽略（本机已配好，写入 `~/.config/git/ignore`）：

```bash
EXCL="$(git config --global --get core.excludesfile || true)"
EXCL="${EXCL:-${XDG_CONFIG_HOME:-$HOME/.config}/git/ignore}"
mkdir -p "$(dirname "$EXCL")"
grep -qxF '.review/' "$EXCL" 2>/dev/null || echo '.review/' >> "$EXCL"
```

原理：`.review/` 里是审稿报告，不属于项目代码，忽略后不会污染 `git status` / `git diff`。

---

## 三、tmux 方案（推荐）：`ai-task`

### 第 1 步：建一个练手用的小仓库

```bash
mkdir -p ~/demo-ai && cd ~/demo-ai
git init
printf '# Demo\n\n一个小练习仓库。\n' > README.md
git add .
git commit -m "init: 初始化演示仓库"
git status
```

> 原理：SOP 全靠 `git diff` 比较「改了什么」，所以必须有一个**干净的提交基线**——之后 diff 出来的每一行才都属于本次任务。

### 第 2 步：启动双 AI 工作台

```bash
ai-task demo
```

回车后屏幕上下分两部分，底部有 tmux 状态栏（`work` 和 `shell` 两个窗口）。`ai-task` 内部做了：

1. 建 tmux 会话 `ai-demo`，窗口 `work`，工作目录 = 当前目录（`~/demo-ai`）；
2. `work` 里左右分屏：左 58% 自动输入 `agy` 回车，右 42% 自动输入 `codex-review` 回车；
3. 另建窗口 `shell`，留给普通 shell 命令；
4. 焦点放在左窗格。

> `agy` 第一次运行要登录/选模型，在左窗格里按提示做一次。

### 第 3 步：学会窗格间移动（tmux 快捷键）

tmux 快捷键 = 先按**前缀 `Ctrl-a`**，松开，再按一个键：

| 想做什么 | 按键 |
|---|---|
| 焦点到**左**窗格 | `Ctrl-a` 然后 `h` |
| 焦点到**右**窗格 | `Ctrl-a` 然后 `l` |
| 临时放大当前窗格（再按一次还原） | `Ctrl-a` 然后 `z` |
| 在 `work` / `shell` 窗口间切换 | `Alt+←` / `Alt+→` |
| 滚动查看输出 | `Ctrl-a` 然后 `[`，按 `q` 退出滚动 |
| 后台分离（detach），AI 继续跑 | `Ctrl-a` 然后 `d` |

detach 后回到普通 shell：`tmux ls` 看会话，`tmux attach -t ai-demo` 回来。

### 第 4 步：左边 agy 写代码

焦点在左窗格（不在就 `Ctrl-a h`），对 agy 说，例如：

```text
请在这个仓库里写一个 hello.py，包含 hello(name) 函数和一个对应的 test_hello.py 测试。
写完后运行测试确认通过，然后停手，不要 git commit。
```

等它干完、测试跑通。**此时先别让右边动**。

### 第 5 步：冻结 + 让 diff 能看见新文件

`Alt+→` 切到 `shell` 窗口，执行：

```bash
git status
git add -N .
git diff --stat
```

- **冻结**：右边审完之前不再给左边派新任务，否则右边可能读到写了一半的文件。
- **`git add -N .`**（intent-to-add）：新建文件默认不出现在 `git diff` 里；`-N` 不真正暂存内容，只让 git 把新文件纳入 `git diff` 显示。
- `git diff --stat` 确认改动范围对得上。

### 第 6 步：右边 codex 独立审查

`Alt+←` 回 `work` 窗口，`Ctrl-a l` 把焦点移到**右**窗格，对 codex-review 说：

```text
请作为严格的代码审稿人，审查当前工作区的全部改动（请自行运行 git status 和 git diff 查看，不要修改任何业务代码）。

任务目标：新增 hello.py 的 hello(name) 函数及测试。

请重点检查：
1. 逻辑正确性与边界条件（空值、异常路径）
2. 是否真正满足任务目标，有没有遗漏测试
3. 过度设计、死代码或隐藏副作用

输出格式：
- 按 [P0 阻断] / [P1 重要] / [P2 建议] 分级列出问题
- 每条给出「文件路径:行号 + 触发场景 + 最小修改建议」
- 如果没有 P0/P1，直接给 LGTM。
```

> **不要**把 agy 的「我做了什么」总结贴给 codex（锚定偏差）。只需给「任务目标」这一句，审稿人独立从 `git diff` 读原始事实。

等 codex 把报告输出在右窗格终端里。

### 第 7 步：把审稿报告落盘

切到 `shell` 窗口（`Alt+→`）执行：

```bash
ai-review-save demo 1
```

原理：`codex-review` 是只读沙箱，不能自己写文件；`ai-review-save` 用 `tmux capture-pane` 抓右窗格最近 2000 行文字，写到 `~/demo-ai/.review/round-1.md`（`.review/` 已被全局忽略）。这是「零复制交接」：左边 agy 直接读文件。

### 第 8 步：左边 agy 读报告并修（第二轮）

回左窗格（`Alt+←`，`Ctrl-a h`），对 agy 说：

```text
请阅读 .review/round-1.md，逐条核实：合理的就修复，误判的就说明理由，然后重跑测试，完成后停手。
```

修完后重复第 5～7 步：`git add -N .` → 右边 codex 复审（`请复审最新 git diff，确认 P0/P1 是否清零`）→ `ai-review-save demo 2`。直到 codex 给 LGTM。

### 第 9 步：收尾

练习可直接提交：`git add -A && git commit -m "feat: hello"`。

真正干活时推荐 **worktree 隔离模式**，不碰主工作目录：

```bash
cd ~/你的项目
ai-task fix-login --worktree
```

- `ai-task` 在 `~/worktrees/<仓库名>-fix-login` 建独立 worktree 和 `task/fix-login` 分支，两个窗格都在那个目录里干活，主仓库不受影响。
- 完成后在仓库里跑 `ai-task-done fix-login --yes`：检查任务 worktree 是否干净（有未提交内容会拒绝删）、关 tmux 会话 `ai-fix-login`、尝试安全删除已合并的 `task/fix-login` 分支。不加 `--yes` 只预览。
- 需要共享主仓 `.env` 时可加 `--link-env`（软链接）。

---

## 四、zellij 方案：`zaip` 一行起布局

本机已装好 `ai-pair.kdl`（左 agy 58% / 右 codex-review 42% + shell 标签）：

```bash
cd ~/demo-ai
zaip
```

- 快捷键：`Ctrl-p` 再按 `h`/`l` 切窗格；`Ctrl-p` `f` 放大窗格；`Ctrl-o` 再按 `d` 后台分离；`zellij attach 会话名` 回来；`Ctrl-q` 退出。
- 流程与第三节第 4～8 步完全一样。
- 唯一区别：`ai-review-save` 只认 tmux；用 zellij 时手动选中右窗格输出复制，粘贴到 `.review/round-1.md`（或鼠标选中复制）。

`zai` 是另一种布局：左 codex、右 agy（+ shell 标签），适合让 codex 写、agy 看，或两台 AI 各干各的。

---

## 五、Ghostty 原生分屏（临时/轻量）

不持久、脚本不认，但最简单：

1. 在仓库目录里开一个 Ghostty 窗口；
2. `Ctrl+Shift+O` 向右分屏（`Ctrl+Shift+E` 向下分屏）；
3. 左窗格敲 `agy`，`Super+Ctrl+→` 到右窗格敲 `codex-review`；
4. 按第三/四节流程手动做：写完停手 → `git add -N .` → 右边看 `git diff` 出报告 → 手工复制报告给左边。

> Ghostty 分屏快捷键说明：分屏焦点是 `Super+Ctrl+方向键`（已从默认的 `Ctrl+Alt+方向键` 改绑，因为后者被 Cinnamon 用来切工作区）；调大小 `Super+Ctrl+Shift+方向键`；上一/下一分屏 `Super+Ctrl+[` / `]`；放大还原 `Ctrl+Shift+Enter`；关闭分屏未绑键（可在 `~/.config/ghostty/config` 加 `keybind = ctrl+shift+x=close_surface`）。

---

## 六、一句话总结

```text
cd 仓库 → ai-task 名字（或 zaip）→ 左 agy 写、停手 → git add -N . → 右 codex-review 看 git diff 出报告
       → ai-review-save 名字 1 → 左 agy 读 .review/round-1.md 修 → 再复审 → LGTM → 提交 / ai-task-done
```

---

## 附：故障速查

| 现象 | 原因 / 处理 |
|---|---|
| `ai-review-save` 说找不到 tmux 会话 `ai-名字` | 任务不是用 `ai-task` 起的（比如 `zaip`/Ghostty 分屏），或任务名拼错；tmux 里用 `tmux ls` 看会话名 |
| 审稿报告里看不到新建文件 | 没先 `git add -N .`；补跑后再让 codex 复审 |
| 右窗格 codex 尝试改文件失败 | 正常，`codex-review` 是只读沙箱 |
| `tmux` 里按 `Ctrl-a` 没反应 | 确认焦点在 tmux 窗格内，且先在普通 `work`/`shell` 窗口内；滚动模式里要先按 `q` 退出 |
| 想离开又不想杀 AI | `Ctrl-a d` detach，之后 `tmux attach -t ai-名字` |
