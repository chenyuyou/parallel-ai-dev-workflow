# `ai-*` 命令速查表

> 位置：`~/.local/bin/`　｜　这些是 Shell 命令，不是快捷键；在终端直接输入运行。

**先记这条主线：** `ai-task` 开任务 → 左右窗格让 Agent 实施 / 审稿 → `ai-review-save` 存档 → `ai-task-done` 清理。

## 命令总览

| 命令 | 用途 | 常用写法 |
|---|---|---|
| `ai-tmux` | 为项目开启 / 进入多工具 AI 会话；默认 `claude`、`codex`、`agy` 三个窗格 | `ai-tmux`；`ai-tmux ~/proj`；`ai-tmux ~/proj claude`（只开一个）；`ai-tmux -n 客户A ~/proj claude codex`；`ai-tmux -d ~/proj`（后台创建） |
| `ai-task` | 开任务会话 `ai-<任务名>`：左侧实施（`agy`），右侧审稿（`codex-review`），另有一个 shell 窗口 | `ai-task fix-dns`；`ai-task fix-dns --worktree`；`ai-task fix-dns --worktree main`；`ai-task fix-dns --worktree --link-env` |
| `ai-review-save` | 把右侧审稿窗格最近输出保存为 `.review/round-<轮次>.md` | `ai-review-save fix-dns 1` |
| `ai-task-done` | 清理任务：worktree、review 快照、tmux 会话、已合并的 `task/<任务名>` 分支 | 先预览：`ai-task-done fix-dns`；再执行：`ai-task-done fix-dns --yes`；保留分支加 `--keep-branch` |
| `ai-doctor` | 检查依赖、git 状态与 worktree 配置 | `ai-doctor`（= `all`）；`ai-doctor task`；`ai-doctor worktree` |
| `ai-alert` | 提醒：tmux 窗口高亮 + 状态栏消息 + 桌面通知；通常由 Claude Code / Codex hooks 自动调用 | 手动示例：`ai-alert claude "需要你确认"` |

## `ai-tmux`：多工具工作会话

- 默认：当前目录，三个窗格分别启动 `claude` / `codex` / `agy`；会话名 `ai-<目录名>`。
- 自定义工具：`ai-tmux ~/proj claude codex`（工具列表在目录之后写）。
- `-n 会话名` 自定义会话名；`-d` 只后台创建并打印会话名；`-h` 看完整用法。
- 已在 tmux 内运行会自动 `switch-client` 切过去，不会嵌套；在 tmux 外用 `attach`。
- 会话已存在时会直接进入，不会重复创建。

## `ai-task`：隔离任务

- 默认不隔离，直接在当前目录启动 tmux 会话 `ai-<任务名>`；任务名只能含字母、数字、`_`、`-`。
- 加 `--worktree [基准分支]`：创建独立 worktree `~/worktrees/<仓库名>-<任务名>`，分支 `task/<任务名>`；默认基准为 `HEAD`，可指定如 `main`。
- 加 `--link-env`：worktree 模式下把主仓库 `.env` 软链接进去（默认不共享；目标 `.env` 已存在时不会覆盖）。
- 默认环境变量：`AI_WT_ROOT=~/worktrees`、`AGY_CMD=agy`、`CODE_REVIEW_CMD=codex-review`。

## 典型流程

```text
cd ~/proj
ai-doctor worktree                 # 开始前自检（可选）
ai-task fix-dns --worktree         # 创建隔离任务与 tmux 会话
#   → 左侧 agy 实施；右侧 codex-review 审稿；另有 shell 窗口
ai-review-save fix-dns 1           # 保存第 1 轮审稿到 .review/round-1.md
ai-task-done fix-dns               # 先看清理清单（不执行）
ai-task-done fix-dns --yes         # 确认后清理（建议先提交并合并分支）
```

> `ai-task-done` 安全边界：主任务 worktree 有未提交内容会拒绝清理；review 快照会被强制删除；只有已合并的分支才会被安全删除（`git branch -d`）。加 `--keep-branch` 可保留分支。
