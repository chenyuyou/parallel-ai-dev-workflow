# 工具实现原理：从终端到 AI 工作流

> 写给“会用命令，但不太清楚它们内部怎么配合”的读者。
> 读完这一篇，你应该能自己回答：为什么关了 Ghostty 任务还在？为什么 `Ctrl+a` 在普通终端里没用？`ai-task` 到底替我做了什么？

## 0. 一张总图

```
┌────────────────────────────── Ghostty 窗口（终端模拟器）──────────────────────────────┐
│  字体 / 颜色 / 剪贴板 / 通知 / 标签 / 分屏（每个标签或分屏 = 一个 PTY + 一个 shell）        │
│                                                                                      │
│   ┌─────────────────────── tmux client（占用一个 PTY）───────────────────────┐        │
│   │                      通过 Unix socket 连接后台 server                      │        │
│   └───────────────────────────────────┬─────────────────────────────────────┘        │
└───────────────────────────────────────│──────────────────────────────────────────────┘
                                        ▼
                       tmux server（后台常驻进程，不随窗口关闭而退出）
                       ├─ session "paper"
                       │    ├─ window "write"
                       │    │    ├─ pane 1: PTY ─ zsh ─ nvim notes.md
                       │    │    └─ pane 2: PTY ─ zsh ─ glow -p notes.md
                       │    ├─ window "ai"
                       │    │    └─ pane 1: PTY ─ zsh ─ claude
                       │    └─ window "shell"
                       │         └─ pane 1: PTY ─ zsh ─ python analysis.py
                       └─ session "notes"
                              └─ ...
```

自上而下的四层：

| 层 | 代表 | 负责什么 | 生命周期 |
|---|---|---|---|
| 终端模拟器 | Ghostty | 画字符、键盘、剪贴板、通知、标签/分屏 | 关窗口即结束 |
| 终端复用器 | tmux | 后台保存会话/窗口/窗格，可脱离/重连/脚本控制 | 后台 server 持续运行 |
| Shell | zsh | 解析命令行、启动程序、别名/补全/历史 | 随所属 PTY 结束 |
| 程序 | claude、codex、agy、python、git… | 真正的业务逻辑 | 随命令结束 |

---

## 1. 最底层：进程、标准输入输出与 PTY

你敲的每个命令（`claude`、`python`、`tmux`、`ls`）都会让系统创建一个**进程**。进程从标准输入读，向标准输出写。

终端不是直接“运行”进程的，它通过操作系统的 **PTY（伪终端）** 与 shell 通信：

```
键盘 ──► Ghostty ──► PTY master ──► PTY slave ──► zsh
屏幕 ◄── Ghostty ◄── PTY master ◄── PTY slave ◄── zsh 写出的字符
```

- 你按的键由终端模拟器写进 PTY，shell/程序从 PTY 读
- 程序写出的文字、颜色控制码写到 PTY，终端模拟器负责画成屏幕上的字符网格
- `Ctrl+C` 不是程序读到了字母 C，而是终端把 `SIGINT` 信号发给前台进程
- **一个 PTY 被关闭时，连接在它上面的进程收到 SIGHUP，通常会退出**

理解这一点，后面所有“为什么关窗口会/不会丢”都有答案了。

## 2. Ghostty：终端模拟器

Ghostty 是一个终端模拟器，负责：

- 字符网格渲染（字体、主题、中文回退字体、连字）
- 键盘输入、鼠标选择、复制粘贴
- 解析控制序列：颜色、光标移动、窗口标题、以及 **OSC 9 / OSC 777 桌面通知**
- 标签页（tab）和分屏（split）：每个标签/分屏都是一个独立的 PTY + shell

本机 `~/.config/ghostty/config` 里的配置都属于这一层：

| 配置 | 作用 |
|---|---|
| `command = /usr/bin/zsh` | 新开的 shell 用 zsh，不用桌面环境里旧的 `$SHELL` |
| `copy-on-select = both` | 鼠标选中文字即写入系统剪贴板 |
| `right-click-action = copy-or-paste` | 右键有选区复制、否则粘贴 |
| `desktop-notifications = true` | 允许程序通过 OSC 9/777 触发桌面通知 |
| `keybind = ctrl+shift+t=new_tab` 等 | 新建标签/分屏的快捷键 |

**关键局限**：Ghostty 的标签和分屏属于窗口，窗口一关，对应的 PTY 关闭，里面的进程结束。Ghostty 不做会话管理，也不能脱离/重连。

## 3. zsh：shell

Ghostty 默认启动 `/usr/bin/zsh`。zsh 的工作是：

1. 读取 `~/.zshrc`（别名、函数、提示符、插件）
2. 显示提示符，读取你输入的一整行命令
3. 解析命令行：管道 `|`、重定向 `>`、通配符、变量展开
4. `fork` 子进程并 `exec` 你指定的程序

本机与 zsh 相关的几个东西：

- **别名/函数**（`~/.zshrc`）：`guide`、`guide2`、`start`、`zai`、`zaip` 等，只是把长命令缩短
- **atuin**：通过 zsh 集成记录命令历史到 SQLite，`Ctrl+R` 时查询
- **zsh-autocomplete**：利用 zsh 的 ZLE（行编辑器）钩子，在你输入时自动列出候选
- **glow**：一个独立的 Markdown 渲染 CLI 程序，不是 shell 插件；`glow -p file.md` 只是把渲染结果写到终端
- **`claude` / `codex` / `agy`**：普通命令行程序（下面单独说）

注意：shell 里的 `|` 是**管道符号**，把上一个命令的输出交给下一个命令；tmux 里 `Ctrl+a` 之后再按 `|` 触发的是你在 `~/.tmux.conf` 里定义的**分屏键绑定**——同一个字符，在不同上下文里完全不同。

## 4. tmux：客户端/服务器架构

tmux 是使用终端里最常见的“多路复用器”。它不是简单的分屏工具，而是 **client-server 架构**：

### 4.1 server 与 client

- 第一次运行 `tmux` 时，如果后台还没有 tmux server，就会启动一个**后台守护进程**（一个用户通常只有一个）
- 你在 Ghostty 里看到的 `tmux` 进程是 **client**，它通过 Unix socket（典型路径 `/tmp/tmux-<uid>/default`）连接 server
- client 负责接收键盘、把屏幕尺寸告诉 server、把 server 发来的画面画到终端
- **会话、窗口、窗格、每个窗格里的进程都活在 server 里**

所以：

```
关闭 Ghostty 窗口 = 杀死 tmux client
                   ≠ 杀死 tmux server
                   ≠ 杀死 panes 里的进程
```

重新打开终端执行 `tmux a -t paper`，是创建新的 client 连回同一个 server，把之前的画面重绘出来。

### 4.2 session / window / pane

| 对象 | 含义 | 对应你的习惯 |
|---|---|---|
| session | 一个会话，可命名（如 `paper`、`ai-repo`） | 一个项目/论文/任务 |
| window | 会话里的一个页签，可命名（如 `write`、`ai`） | 一类工作 |
| pane | 窗口里的一个分屏；**每个 pane 有一个独立 PTY 和 shell** | 一个具体命令 |

每个 pane 的 shell 共享同一台机器的文件系统和用户，但它们是独立进程；pane 启动时的工作目录决定了 AI 工具默认能看到哪个目录。

### 4.3 命令、按键、内部命令

三种操作方式，最终都会变成 tmux server 的内部命令：

| 方式 | 在哪里用 | 例子 |
|---|---|---|
| tmux CLI 子命令 | 普通 shell 里 | `tmux new -s paper`、`tmux ls`、`tmux a -t paper`、`tmux kill-session -t paper` |
| 前缀键 + 动作键 | 进入 tmux 后的终端里 | `Ctrl+a` 然后 `c` = 新建窗口；`d` = 脱离；`|` = 竖分屏；`-` = 横分屏 |
| 内部命令提示符 | 进入 tmux 后 | `Ctrl+a :` 后输入 `new-window`、`split-window -v` |

要点：

- `Ctrl+a` 是本机 `~/.tmux.conf` 自定义的前缀键（默认是 `Ctrl+b`）。**先按前缀、松手、再按动作键**
- 这些按键只有在 tmux client 接管终端时才生效。在普通 zsh 行里，`Ctrl+a` 是光标到行首，`|` 是管道符
- 连按两次前缀键（`Ctrl+a Ctrl+a`）会把一个真正的 `Ctrl+a` 发给当前程序

`~/.tmux.conf` 里常见的配置原理：

- `bind | split-window -h`：定义一个键绑定，按下后 server 执行 `split-window -h`
- `set -g mouse on`：让 tmux 处理鼠标点击窗格和滚轮
- `set -g prefix C-a`：把前缀从 `Ctrl+b` 改成 `Ctrl+a`
- 插件（TPM 管理）：
  - `tmux-resurrect`：手动 `prefix C-s` 保存、`prefix C-r` 恢复布局
  - `tmux-continuum`：每 10 分钟自动保存，server 启动时自动恢复
  - `tmux-fzf`：`prefix F` 模糊切换会话/窗口/窗格

## 5. Git 与 worktree

Git 仓库的核心是 `.git/` 目录里的**对象库（提交、树、文件内容）**和**分支引用**。平时的工作目录只是把某个分支检出到磁盘，并配一个暂存区（index）和 HEAD。

普通仓库只有一个工作目录；`git worktree add` 可以再开一个**关联工作目录（linked worktree）**：

```
主仓库/
├── .git/                        共享的对象库、分支
│   └── worktrees/task-demo/     这个 worktree 的元数据
├── 你的文件（当前在 main）
└── ~/worktrees/我的仓库-demo/
    ├── .git（一个文本文件，指向主仓库的 worktrees/task-demo）
    └── 文件（检出 task/demo 分支）
```

效果：

- 同一个仓库可以**同时**检出不同分支到不同目录，互不踩文件
- 两个目录共享提交历史和对象库，合并回主线和平常一样 `git merge`
- 用完后 `git worktree remove` 删目录，`git worktree list` 查看状态

这对 AI 协作的意义：一个 AI 在 `~/worktrees/项目-experiment` 里改代码/写稿，你在主目录继续做别的，互不影响，最后再合并。

## 6. 自建脚本都做了什么

`~/.local/bin/` 和仓库 `scripts/` 里的工具都是 **Bash 脚本**，本质是把上面的基础命令组合起来，没有黑盒。

### `ai-tmux`（`scripts/mint-tools/ai-tmux`）

- 解析参数：目录、会话名、要启动的工具列表（默认 `claude codex agy`）
- 目录名生成会话名 `ai-<目录名>`（非字母数字转 `-`）
- `tmux has-session` 检查是否已有会话；没有就 `tmux new-session -d -s 会话 -n 工具1 -c 目录`
- 用 `tmux split-window` 把每个工具分到一个窗格，`select-layout tiled` 平铺
- `sleep 0.4` 等 shell 初始化，再 `tmux send-keys -t 窗格 "claude" C-m` 把命令敲进去
- 最后 `tmux attach`（不在 tmux 里）或 `tmux switch-client`（已在 tmux 里，避免嵌套）

所以它等于替你手动做完“新建会话 → 分屏 → 在每个窗格输入 claude/codex/agy → 进入会话”。

### `ai-alert`（`scripts/mint-tools/ai-alert`）

两条接线方式：

- **Claude Code hooks**：`~/.claude/settings.local.json` 配置了 `Notification`、`Stop` 事件时执行 `/home/cyy/.local/bin/ai-alert claude`；Claude Code 把事件 JSON 通过 stdin 传给它
- **Codex notify**：`~/.codex/config.toml` 顶部 `notify = ["/home/cyy/.local/bin/ai-alert", "codex"]`，Codex 回合完成时调用并传入 JSON

脚本逻辑：

1. 解析 JSON，取出事件类型和消息
2. 如果在 tmux 里：`tmux display-message -t $TMUX_PANE` 在状态栏显示消息，并用 `tmux set-option -w window-status-style` 把当前窗口状态栏改成橙色高亮
3. 如果桌面环境有 D-Bus/显示：调用 `notify-send` 弹桌面通知

它本身不监听文件、不轮询，只是被动地被 AI CLI 在特定事件时调用。

### `ai-task` / `ai-task-done`（`scripts/ai-task`、`scripts/ai-task-done`）

`ai-task <任务名> [--worktree [基准分支]] [--link-env]`：

1. 校验任务名（字母、数字、下划线、短横线）
2. `--worktree` 时：
   - 找到主仓库（`git worktree list --porcelain` 第一项；在 linked worktree 中运行也能定位主仓库）
   - `git worktree add -b task/<名字> ~/worktrees/<仓库>-<名字> <基准>` 创建目录和分支
   - 加 `--link-env` 才把主仓库 `.env` 软链接过去（默认不共享，避免泄露密钥）
3. 用 tmux 命令创建 `ai-<任务名>` 会话：左窗格启动 `agy`、右窗格启动 `codex-review`，再开一个 `shell` 窗口
4. 最后 attach/switch 进入会话

`codex-review` 的本质是一行：`exec codex -s read-only "$@"`，用只读沙箱启动 Codex。

`ai-task-done <任务名> [--keep-branch] [--yes]`：

1. 先检查目标目录是否是登记的 worktree，以及任务 worktree 是否有未提交/未跟踪内容（有则拒绝清理）
2. 打印“将清理哪些 worktree / 审查快照 / tmux 会话 / 分支”，**不带 `--yes` 只预览不执行**
3. 执行时：`tmux kill-session` 关会话，`git worktree remove`（审查快照带 `--force`）删目录，`git worktree prune`，最后 `git branch -d` 只安全删除已合并分支；未合并则保留并提示

### `ai-review-save`

- 用 `tmux list-panes` 找到 `ai-<任务名>` 会话的第二个窗格（Codex 审稿窗格）
- 用 `tmux capture-pane -p -S -2000` 抓取该窗格最近的历史文本，写入任务目录下的 `.review/round-<轮次>.md`

### `ai-doctor`、`check-scripts`

- `ai-doctor`：`command -v` 检查 git/tmux/AI 工具是否在 PATH；显示当前 Git 仓库状态和 `git worktree list`
- `check-scripts`：收集仓库里的 shell 脚本，跑 `bash -n`（语法检查）和 `shellcheck`（静态检查），并验证 JSON 和 systemd 单元文件存在

## 7. local-tools、systemd 与自动更新

### `local-tools`

- `~/.local/bin/local-tools` 是 Bash 脚本
- `~/.config/local-tools/recipes/*.sh` 是**被 `source` 加载的 shell 片段**，设置 `KIND=github_bin|git|npm|custom` 等变量，或定义 `recipe_update` 等函数
- `~/.config/local-tools/enabled.conf` 决定哪些配方参与 `local-tools update`
- 执行 `local-tools update` 时：逐个加载启用配方 → 下载/克隆/`npm install -g` → 安装到 `~/.local/bin` → 把版本号写到 `~/.local/share/local-tools/versions/<名字>` → 追加日志 `~/.local/share/local-tools/local-tools.log`
- 它没有常驻进程，只有被调用时才运行

### systemd 用户定时器

- `~/.config/systemd/user/local-tools-update.timer`：`OnCalendar=Mon 03:00`、`Persistent=true`
- `local-tools-update.service`：`Type=oneshot`，`ExecStart=%h/.local/bin/user-update`，并把 stdout/stderr `append` 到 `local-tools.log`
- 时间到了 systemd 启动 `.service` 执行脚本；`Persistent=true` 让关机错过的任务在下次开机补跑
- `systemctl --user daemon-reload` 让 systemd 重新读取修改过的单元文件
- `systemctl --user list-timers` 查看下次触发时间；`systemctl --user start local-tools-update.service` 手动跑一次

### `user-update`

Bash 脚本，顺序执行：

1. `local-tools update`
2. `flatpak update --user -y --noninteractive`（用户级 Flatpak 应用，如 MarkText/Zettlr/Obsidian）
3. 任一失败：退出码 1，写日志，`notify-send` 弹「每周自动更新失败」

Flatpak 应用安装在用户级仓库（`~/.local/share/flatpak`），更新不需要 root。

## 7.5 Python 环境：系统 Python 与 uv 的分工

本机有两套互不干扰的 Python 体系：

```
┌─ 系统 Python（apt）─────────────────────────────────────────────┐
│ /usr/bin/python3 → Python 3.12.3                                │
│ 依赖来自 /usr/lib/python3/dist-packages 与 ~/.local/lib/python3.12/... │
│ 使用者：md2office（#!/usr/bin/env python3）、local-tools、ai-alert、 │
│         系统脚本、systemd 用户服务                                │
│ 受 PEP 668 EXTERNALLY-MANAGED 保护，不允许直接 pip install 到系统 │
└─────────────────────────────────────────────────────────────────┘
┌─ 项目 Python（uv）──────────────────────────────────────────────┐
│ uv python install 下载的独立 CPython → ~/.local/share/uv/python/  │
│ 每个项目一个 .venv（基于 pyproject.toml + uv.lock + .python-version）│
│ 只在 `uv run ...`、`uv venv`、`uv sync`、`uv tool` 或显式        │
│ `source .venv/bin/activate` 后生效                               │
└─────────────────────────────────────────────────────────────────┘
```

- `python3` 默认解析到 `/usr/bin/python3`（apt）；`uv` 不会全局替换它
- `uv` 目前只用于按项目隔离环境与依赖，尚未下载独立 Python 版本、也未安装 `uv tool`
- **不要**把 `~/.local/bin/python3` 指向 uv 的 Python：`md2office` 等脚本的 `#!/usr/bin/env python3` 会找到 venv/uv Python，缺少 apt 里的 `python-docx`/`openpyxl`/`Pillow` 而报错
- 在项目里优先用 `uv run python ...`，不要长期 `source .venv/bin/activate` 改动整个 shell；若已激活，运行 `md2office` 前先 `deactivate` 或直接用 `/usr/bin/python3`

### 按项目使用不同 Python 版本

```bash
uv python install 3.12 3.13       # 安装 uv 管理的独立 CPython（不上覆盖系统）
cd ~/research/paper-a
uv python pin 3.13                # 写入项目 .python-version（提交到 Git）
uv init --app --python 3.13       # 新项目直接指定版本
uv add numpy pandas matplotlib    # 写入 pyproject.toml + uv.lock，生成 .venv
uv run python analysis.py         # 自动使用项目锁定的 Python 与环境
```

`uv python install 3.13 --default` / `uv python pin --global 3.13` 只影响 uv 自己创建环境时的默认版本，不会改 shell 的 `python3`。

### 让 AI 工具默认知道“用 uv”

AI CLI 启动时读取固定的指令文件，把 uv 约定写进这些文件的**全局版**即可覆盖所有新项目：

| 工具 | 全局指令文件 | 项目级文件（可选） |
|---|---|---|
| Claude Code | `~/.claude/CLAUDE.md` | 项目根目录 `CLAUDE.md` |
| AGY（Antigravity CLI） | `~/.gemini/GEMINI.md` | 项目根目录 `GEMINI.md`（或 `AGENTS.md`） |
| Codex | `~/.codex/AGENTS.md` | 项目根目录 `AGENTS.md` |

规则内容（本机已写入上述全局文件）：新建/运行 Python 项目一律 `uv init`/`uv add`/`uv run`/`uv venv`，不用系统 `pip install`，提交 `pyproject.toml` + `uv.lock`，`.venv/` 不入 Git。项目级文件只在某个项目需要额外覆盖（例如固定 3.13）时才需要。

**Codex 的配置细节**（本机 2026-12-25 已配置）：

- 全局指令：`~/.codex/AGENTS.md`（Codex CLI 每次启动读取；uv 规范在文件末尾「## Python 项目规范（uv，本机约定 2026-12-25）」）
- 家目录通用：`~/AGENTS.md`（家目录及其子目录下的项目可作为项目说明被发现）
- 项目级：项目根目录 `AGENTS.md`（可写版本要求等，与全局规则叠加）
- 改前备份：`~/.codex/AGENTS.md.bak-2026-12-25`、`~/AGENTS.md.bak-2026-12-25`
- 生效时机：新开的 Codex 会话；已运行的会话不会热加载
- `~/.codex/config.toml` 只管模型/通知等运行配置（如 `notify = ["/home/cyy/.local/bin/ai-alert", "codex"]`），**不放指令规则**；指令规则统一放 `AGENTS.md`

---

## 8. Claude Code / Codex / AGY 是什么

它们都是**普通命令行程序**，运行在某个 tmux pane 的 shell 里：

- 启动时读取当前工作目录、`~/.claude` / `~/.codex` 等配置
- 通过 HTTPS 调用远端模型服务，把模型返回的文本/工具调用显示在终端（TUI 用转义序列绘制）
- 需要时在本地执行工具：读写文件、运行 shell 命令、搜索代码等；是否允许由权限模式决定（`codex-review` 用 `-s read-only` 把 Codex 限制为只读）
- 它们和编辑器、zsh 的关系：不是插件，也不是常驻服务，而是你（或 `ai-tmux`）在某个 pane 里启动的进程

所以“在 AI pane 里让它改文件”，改的是**那个 pane 当前目录**下的文件；这也是为什么工作目录和 worktree 隔离很重要。

## 9. 常见疑惑速答

**Q：关了 Ghostty 为什么 AI 还在跑？**
A：因为 AI 进程在 tmux server 的 pane 的 PTY 里，不在 Ghostty 的 PTY 里；关窗口只杀掉了 tmux client。

**Q：Ghostty 已经能分屏，为什么还要 tmux？**
A：Ghostty 分屏属于窗口，关窗口就没了，也不能脚本化；tmux 的窗格在后台 server 里，能脱离/重连、SSH 远程用、可被 `ai-tmux`/`ai-task` 用命令自动创建和输入。两者是显示层与会话层的分工。

**Q：为什么 `Ctrl+a`、`-`、`|` 这些符号在普通终端里没反应？**
A：它们不是 shell 命令，是 tmux 在前缀键之后读取的键绑定；只有在 tmux client 里才生效。对应的内部命令是 `new-window`、`split-window -v`、`split-window -h` 等。

**Q：为什么 `.env` 默认不链接到 worktree？**
A：避免密钥文件被无意复制/暴露到新目录；需要时用 `--link-env` 明确选择。

**Q：怎么确认这些工具的依赖都在？**
A：`ai-doctor` 检查命令与 Git 状态；`scripts/check-scripts` 跑脚本语法和 ShellCheck。

---

## 延伸阅读

- [Ghostty-tmux-学术AI练习计划.md](./Ghostty-tmux-学术AI练习计划.md)：按天练习
- [从零上手-Ghostty-tmux-AI-Git-worktree.md](../os/linux-mint/docs/从零上手-Ghostty-tmux-AI-Git-worktree.md)：完整新手教程
- [AI多任务并行工作流指南.md](./AI多任务并行工作流指南.md)：多 Agent + worktree 协作 SOP
- [工具与AI效率指南.md](./工具与AI效率指南.md)：本机工具栈与 `local-tools` 用法
