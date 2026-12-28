# parallel-ai-dev-workflow

> **Mac 本地 + Linux 桌面 + Linux 服务器** 三端多任务并行 AI 开发工作流指南，以及 **`agy` 实施 + `codex` 审稿**（辅以 `claude` 仲裁）双 Agent 协作闭环 SOP。

## 从这里开始

先按你的目标选入口，避免在多篇长文之间来回找：

| 你的情况 | 建议入口 |
|---|---|
| 第一次接触终端分屏、Git 和 worktree | [从零上手教程](./从零上手-Ghostty-tmux-AI-Git-worktree.md)，再看 [快速上手](./快速上手-AI效率工作流.md) |
| 想按天练习 Ghostty + tmux 来服务学术与 AI 工作 | [Ghostty + tmux 学术 AI 练习计划](./Ghostty-tmux-学术AI练习计划.md)（每天 15–20 分钟，含验收标准） |
| 想搞懂这些工具底层怎么配合 | [工具实现原理：从终端到 AI 工作流](./工具实现原理-从终端到AI工作流.md)（PTY、Ghostty、zsh、tmux、Git worktree、脚本与 systemd） |
| 已会 Git，想搭建多 Agent 工作流 | [AI 多任务并行工作流指南](./AI多任务并行工作流指南.md) |
| 只想运行仓库脚本 | 先执行 `scripts/ai-doctor`，再看下面脚本说明 |
| 配置 Linux Mint 个人工具栈或迁移机器 | [Mint 工具集安装教程](./Linux-Mint配套工具集安装与实战教程.md) 和 [mint-tools README](./scripts/mint-tools/README.md) |
| 查看两台机器（T460 / Air-14）各自的配置与修复、或新手走一遍「agy 写 + codex 审」 | [多机配置与修复记录](./多机配置与修复记录.md)、[Air-14 本机原始修复记录](./本机配置修复记录.md)、[双 AI 协作上手指南](./双AI协作-写与审-上手指南.md) |
| 刚上手 `ai-task` / `ai-tmux` 等命令，想知道不同场景该用哪条 | [ai 命令分场景使用指南](./ai-命令分场景使用指南.md) |
| 只想了解工具选择与日常配置 | [工具与 AI 效率指南](./工具与AI效率指南.md) |

本仓库分为两层：根目录指南和 `scripts/` 中的 tmux / Git worktree 工作流可独立复用；`scripts/mint-tools/`、Mint 工具栈文档和迁移包脚本是 Linux Mint/Ubuntu 用户级配置示例，包含特定发行版、软件源和个人偏好。迁移配置前请先检查其中的启用软件清单和 systemd 定时器。

### 脚本快速检查

```bash
scripts/ai-doctor                 # 查看常用依赖、Git 状态和 worktree
scripts/ai-doctor task            # 只检查 ai-task 的 tmux 依赖
scripts/check-scripts             # bash -n；安装 ShellCheck 后也会执行静态检查
```

`ai-task <name> --worktree` 创建隔离分支与 worktree；`.env` 默认不共享，需要时明确加 `--link-env`。`ai-task-done <name>` 先列出清理范围，必须加 `--yes` 才会实际关闭会话和移除 worktree；它会拒绝清理有未提交内容的任务 worktree。

```bash
AI_WT_ROOT="$HOME/worktrees" scripts/ai-task demo --worktree
scripts/ai-task demo --worktree --link-env
scripts/ai-task-done demo --yes
```

> 刚接触 tmux / worktree 的新手建议先看：**[从零上手-Ghostty-tmux-AI-Git-worktree.md](./从零上手-Ghostty-tmux-AI-Git-worktree.md)**（按「建文件夹 → tmux → 让 AI 建 Git 仓库 → Git 基础 → worktree」的顺序，含替代命令）。
> macOS 配套工具安装实战请看：**[macOS-cmux配套工具集安装与实战教程.md](./macOS-cmux配套工具集安装与实战教程.md)**（`cmux` + `lazygit` + `delta` + `uv` + `fzf`/`zoxide`/`rg`/`glow` + SSH/`mosh` 全流程）。
> Linux Mint 配套工具安装实战请看：**[Linux-Mint配套工具集安装与实战教程.md](./Linux-Mint配套工具集安装与实战教程.md)**（方案 A：`apt` 底座 + 官方最新版二进制/源 + X11 `xclip`/`notify-send` + 本仓库 `scripts/` 全流程）。
> Linux Mint 本机日常工具栈与 AI 效率总览：**[工具与AI效率指南.md](./工具与AI效率指南.md)**（`local-tools` 非 apt 软件管家、zsh/atuin/fzf-tab/zoxide、tmux 插件与 `ai-tmux`/`ai-alert`、Claude/Codex/AGY 协作套路）。
> 新装工具动手教程：**[新装工具入门教程.md](./新装工具入门教程.md)**（Flameshot、CopyQ、Zathura、PDF Arranger、OCRmyPDF、ffmpeg、Nerd Font、uv、shellcheck、tldr、git-delta、lazygit、restic，附 4 周练习计划）。
> 上述两文配套脚本：**[scripts/mint-tools/](./scripts/mint-tools/)**（`local-tools` 管家 + 配方、`user-update` 每周自动更新入口、`systemd/` 定时器单元、`ai-tmux`、`ai-alert`、`md-popup`、`tldr-update`、增强版 `tmux.conf`）。
> 工具原理：**[工具实现原理-从终端到AI工作流.md](./工具实现原理-从终端到AI工作流.md)**（PTY/终端模拟器/shell/tmux client-server/Git worktree/自建脚本/systemd 自动更新，一图看懂）。
> 按天练习（学术 + AI 场景）：**[Ghostty-tmux-学术AI练习计划.md](./Ghostty-tmux-学术AI练习计划.md)**（6 天小练习 + 验收标准 + 速查表）。
> 30 分钟速成实践（推荐从这里开始）：**[快速上手-AI效率工作流.md](./快速上手-AI效率工作流.md)**（一页速查表、Zellij `zai`/`zaip` 与 tmux `ai-tmux` 工作流、Claude/Codex/AGY 三件套配合、故障速查）。
> 互动演示：`extras/tmux-three-layers.html`（浏览器打开，可操作 Session / Window / Pane）。

---

## 核心定位

当你同时推进多个项目或多个并行任务，并混用多个 CLI Coding Agent（`agy`、`codex`、`claude` 等）时，本指南系统解决三个高频痛点：

1. **多任务防混乱与防“盲切”**：按平台各取最优，不再挨个窗口轮询检查哪个 Agent 跑完或阻塞。
2. **同仓库并行不互相踩文件**：用 `git worktree` 隔离目录与分支，附带一键创建与安全清理脚本。
3. **双 Agent 协同开发同一任务**：坚持「**一写（`agy`）一读（`codex`）**」，以 `git diff` 与 `.review/` 审稿单作为客观交接界面，防止锚定偏差。

---

## 三端工具矩阵

| 环境 | 推荐组合 | 核心优势 |
| :--- | :--- | :--- |
| **macOS 本地** | **`cmux`**（首选） / `iTerm2`（`tmux -CC`） / `Ghostty` + `git worktree` | 原生 Metal 渲染、侧边栏任务总览、通知环 + `Cmd+Shift+U` 一键跳待处理窗格（重度 SSH 可选 `iTerm2` 原生映射远端 `tmux`） |
| **Linux 桌面** | **`Ghostty`** + **`Zellij`**（或 `tmux`）+ `git worktree` | GPU 加速终端 + 原生桌面通知 + KDL 声明式双栏布局（`ai-pair.kdl`） |
| **Linux 服务器** | **`tmux`** + `git worktree` | SSH 断线/合盖不丢任务、`allow-passthrough` 透传提醒回本地、支持 AI 模型非阻塞投递与巡检 |

---

## 文档目录速览

- [一、总体架构与三条铁律](./AI多任务并行工作流指南.md#一总体架构与三条铁律)
- [二、平台环境搭建与最小可用配置](./AI多任务并行工作流指南.md#二平台环境搭建与最小可用配置)
  - macOS（`cmux` / `iTerm2 tmux -CC` / `Ghostty` / `WezTerm`） / Linux 桌面 `Ghostty + Zellij` / Linux 服务器 `tmux` / SSH 保活与 AI 远程巡检
- [三、如何多个项目 / 多个任务同时进行](./AI多任务并行工作流指南.md#三如何多个项目--多个任务同时进行)
  - 跨项目统一控制面、`git worktree` 完整生命周期、三端一键启停脚本（`cmux-task`、`zj-task`、`ai-task` 及 `*-done`）
- [四、核心 SOP：`agy` 实施 + `codex` 审稿闭环](./AI多任务并行工作流指南.md#四核心-sop如何用-agy-实施--codex-审稿同一个任务)
  - 5 步协作闭环、3 套可直接复制的审稿 Prompt 模板、核验修复与增量复审
- [五、高频踩坑与排错速查](./AI多任务并行工作流指南.md#五高频踩坑与排错速查)
- [六、第一天上手检查清单](./AI多任务并行工作流指南.md#六第一天上手检查清单)

---

## 自动更新的软件（`local-tools` + Flatpak，每周一 03:00）

由 `scripts/mint-tools/user-update`（systemd 用户定时器 `local-tools-update.timer`）自动更新，无需 root；任一项失败会写日志并弹桌面通知。详见 [工具与AI效率指南.md](./工具与AI效率指南.md) 的「每周自动更新」与「迁移到新 Ubuntu 机器」两节。

### 用户级 CLI 工具（`local-tools`，11 项已启用）

| 软件 | 安装/更新方式 | 说明 |
|---|---|---|
| `agy` | 自定义（Google 官方 tarball） | Google Antigravity CLI |
| `atuin` | GitHub Release | Shell 历史搜索（Ctrl-R） |
| `cc-switch` | GitHub Release（AppImage） | Claude/Codex 账号与供应商切换 |
| `claude` | npm 全局包 `@anthropic-ai/claude-code` | Claude Code CLI |
| `codex` | npm 全局包 `@openai/codex` | OpenAI Codex CLI |
| `fzf-tab` | git 仓库 | zsh fzf 补全菜单（已停用，配置保留） |
| `glow` | GitHub Release | 终端 Markdown 渲染 |
| `lazygit` | GitHub Release | 终端 Git 界面 |
| `uv` | 自定义（Astral 官方 tarball） | Python 包与虚拟环境管理器 |
| `zellij` | GitHub Release（静态 musl） | 终端复用器 |
| `zsh-autocomplete` | git 仓库 | zsh 实时自动补全 |

另装有 **`node`**（Node.js 22 LTS，`~/.local/node`），**有意停用**不参与自动更新；需要时 `local-tools enable node` 再 `local-tools update node`。

### Flatpak 用户级应用（`flatpak update --user`，3 项）

| 应用 | 应用 ID |
|---|---|
| MarkText | `com.github.marktext.marktext` |
| Zettlr | `com.zettlr.Zettlr` |
| Obsidian | `md.obsidian.Obsidian` |

> 系统 apt 软件不在上述范围，由 Linux Mint 自带的 `mintupdate` + `unattended-upgrades` 管理；`ai-alert`、`ai-tmux`、`md2office`、`tldr-update` 等为本仓库/本机自写脚本，无上游版本。

---

## 本地优化版说明

本目录是基于上游 `chenyuyou/parallel-ai-dev-workflow`（main，2026-12-18 拉取）的本地修订版，改动见 [CHANGELOG.md](./CHANGELOG.md)：

- 明确审稿期的**冻结边界**，并补充 detached 快照审查模式（大改动推荐）；
- 审稿人 `codex` 用 `scripts/codex-review` 以**只读 sandbox** 启动，不再只靠 Prompt；
- 修正 `ai-task` 对 tmux `pane-base-index` 的隐式依赖（改用 `#{pane_id}`）；
- 修正 `.review/` 全局忽略可能覆盖已有 `core.excludesfile` 的问题；
- 修正多轮迭代里 `git commit -am` 漏掉 `git add -N` 新文件的坑；
- `ai-task-done` 一并清理审查快照 worktree；Zellij 会话检测兼容带后缀的输出；
- `scripts/` 目录提供可直接复制到 `~/.local/bin` 的脚本与配置；新增 `ai-review-save <task> <round>` 把只读 codex 窗格的审稿输出落盘为 `.review/round-N.md`。
