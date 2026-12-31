# parallel-ai-dev-workflow

> **多系统 + 多机台**并行 AI 开发工作流与工具栈仓库：**通用方法论（`docs/`）**、**按操作系统分别定制的脚本与教程（`os/`）**、**按具体硬件归档的机台档案（`hosts/`）**三层分离，互不污染。

---

## 仓库三层结构

```text
parallel-ai-dev-workflow/
├── docs/                        # 【通用层】与 OS / 硬件无关的 AI 协作方法论、速查表与演示
│   ├── AI多任务并行工作流指南.md
│   ├── 双AI协作-写与审-上手指南.md
│   ├── ai-命令分场景使用指南.md
│   ├── 快速上手-AI效率工作流.md
│   ├── 工具与AI效率指南.md
│   ├── 工具实现原理-从终端到AI工作流.md
│   ├── 新装工具入门教程.md
│   ├── Ghostty-tmux-学术AI练习计划.md
│   ├── 速查表/                   # 可打印速查表（md / docx / pdf）
│   └── extras/                  # tmux 三层互动 HTML 演示
├── os/                          # 【系统层】按操作系统与终端栈分别定制
│   ├── common/                  # 跨平台共用：codex-review、check-scripts、tmux-server.conf
│   ├── macos-cmux/              # macOS + cmux 原生版（教程 + 4 个 cmux 原生脚本）
│   └── linux-mint/              # Linux Mint / Ubuntu + Ghostty + tmux 版（教程 + scripts + mint-tools + dotfiles）
└── hosts/                       # 【硬件层】绑定具体机型/硬件的驱动、内核参数与局域网配置
    ├── README.md                # 多机总览与共同配置基线
    ├── macbook-air/             # MacBook Air 主力机配置要点
    ├── lenovo-xiaoxin-air14-2021/ # 小新 Air 14 (Ryzen 5600U) 硬件排错与修复记录
    ├── thinkpad-t460/           # ThinkPad T460 旧机基线说明
    └── openwrt-router/          # iStoreOS / OpenClash 多机绕过三层方案
```

---

## 快速导航

### 1. 按学习目标（通用层 `docs/`）

| 你的目标 | 推荐文档 |
|---|---|
| 建立双 AI「左写右审」完整心智与实践 | [双AI协作-写与审-上手指南.md](./docs/双AI协作-写与审-上手指南.md) · [AI多任务并行工作流指南.md](./docs/AI多任务并行工作流指南.md) |
| 速查不同场景该敲哪条 `ai-*` 命令 | [ai-命令分场景使用指南.md](./docs/ai-命令分场景使用指南.md) · [速查表/](./docs/速查表/) |
| 快速上手整套效率工具链 | [快速上手-AI效率工作流.md](./docs/快速上手-AI效率工作流.md) · [工具与AI效率指南.md](./docs/工具与AI效率指南.md) |
| 理解终端/PTY/tmux/worktree 底层原理 | [工具实现原理-从终端到AI工作流.md](./docs/工具实现原理-从终端到AI工作流.md) · [互动演示](./docs/extras/tmux-three-layers.html) |
| 按天练习 Ghostty + tmux 学术 AI 流 | [Ghostty-tmux-学术AI练习计划.md](./docs/Ghostty-tmux-学术AI练习计划.md) · [新装工具入门教程.md](./docs/新装工具入门教程.md) |

### 2. 按操作系统选择（系统层 `os/`）

两套系统**命令接口保持一致、底层脚本各自独立定制**（不强行写跨平台 `if/else` 大杂烩）：

| 系统与终端栈 | 上手与安装教程 | 专属脚本目录 |
|---|---|---|
| **macOS + `cmux`** | [从零上手-macOS-cmux](./os/macos-cmux/docs/从零上手-macOS-cmux-AI-Git-worktree.md) · [macOS 配套工具集](./os/macos-cmux/docs/macOS-cmux配套工具集安装与实战教程.md) | [os/macos-cmux/scripts/](./os/macos-cmux/scripts/) |
| **Linux Mint / Ubuntu + `tmux`** | [从零上手-Ghostty-tmux](./os/linux-mint/docs/从零上手-Ghostty-tmux-AI-Git-worktree.md) · [Linux Mint 配套工具集](./os/linux-mint/docs/Linux-Mint配套工具集安装与实战教程.md) | [os/linux-mint/scripts/](./os/linux-mint/scripts/) · [mint-tools/](./os/linux-mint/mint-tools/) · [dotfiles/](./os/linux-mint/dotfiles/) |
| **通用 / 远端 Linux 服务器** | — | [os/common/](./os/common/)（`codex-review`、`check-scripts`、`tmux-server.conf`） |

### 3. 按具体硬件机台查看（硬件层 `hosts/`）

- 多机总览与共同基线：[hosts/README.md](./hosts/README.md)
- MacBook Air：[hosts/macbook-air/README.md](./hosts/macbook-air/README.md)
- Lenovo 小新 Air 14+ ACN 2021（Ryzen 5600U）：[hosts/lenovo-xiaoxin-air14-2021/README.md](./hosts/lenovo-xiaoxin-air14-2021/README.md)
- ThinkPad T460：[hosts/thinkpad-t460/README.md](./hosts/thinkpad-t460/README.md)
- OpenWrt / iStoreOS 软路由：[hosts/openwrt-router/README.md](./hosts/openwrt-router/README.md)

---

## `ai-task` 双端统一命令接口（支持按工具自动翻译参数）

Mac（`cmux` 版）和 Linux Mint（`tmux` 版）均支持指定「做事 AI」和「审查 AI」以及对应模型与推理强度，并按 CLI 原生语法自动加上审查角色的只读/规划边界：

| 工具 | 左侧「做事」实际命令 | 右侧「审查」实际命令（自动只读/plan） |
|---|---|---|
| **`agy`** | `agy [--model M] [--effort E]` | `agy --mode plan [--model M] [--effort E]` |
| **`claude`** | `claude [--model M] [--effort E]` | `claude --permission-mode plan [--model M] [--effort E]` |
| **`codex`** | `codex [-m M] [-c 'model_reasoning_effort="E"']` | `codex -s read-only [-m M] [-c 'model_reasoning_effort="E"']` |

```bash
# 全默认：左 agy，右 codex -s read-only
ai-task feat-x --worktree

# 紧凑写法 工具[:模型[@强度]]
ai-task feat-x --worktree --agent claude:sonnet@high --reviewer codex:gpt-6.3-astra@medium
ai-task feat-x --worktree --agent codex:gpt-6.2-sol --reviewer agy:gemini-4-neon-high

# 先预览拼装出的命令，不实际创建
ai-task feat-x --agent claude:sonnet@high --reviewer codex:gpt-6.3-astra@medium --dry-run

# 保存审稿（默认抓审稿窗格；加 --codex 直接输出纯净 Markdown）
ai-review-save feat-x 1
ai-review-save feat-x 1 --codex

# 清理任务（默认预览，加 --yes 执行）
ai-task-done feat-x
ai-task-done feat-x --yes
```

---

## 安装与校验

```bash
# 校验仓库内全部 shell 脚本、JSON 与 systemd 单元
./os/common/check-scripts

# macOS (cmux) 安装到 ~/.local/bin
cp os/common/codex-review os/macos-cmux/scripts/* ~/.local/bin/

# Linux Mint (tmux) 安装到 ~/.local/bin
cp os/common/codex-review os/linux-mint/scripts/ai-* ~/.local/bin/
```

变更历史见 [CHANGELOG.md](./CHANGELOG.md)。
