# 本地优化说明（相对上游 main）

## 2026-12-31

### 双机配置取并集 + 模板入库
- 新增 `os/linux-mint/dotfiles/`：`zshrc` / `zshenv` / `profile` / `bashrc`（Air-14 与 T460 合并后的版本）及安装说明。
- 新增 `os/linux-mint/mint-tools/codex-config.toml`：`notify = ai-alert`、默认模型/推理强度、`agent_conductor` MCP、project trust 示例。
- `claude-settings.local.json` 升级为完整模板：加入四个隐私开关（`DISABLE_TELEMETRY` 等）并保留 hooks；`mint-tools/README.md` 补充合并说明。
- 双机同步：T460 采用 Air-14 的 `.zshrc` / `.zshenv` / `.profile`，Air-14 采用 T460 的增强 `.bashrc` 与 Codex 配置（含 `go-bridge` MCP）；T460 补充 Claude 隐私开关与 test 仓库 trust；两台统一运行 `local-tools update`，工具版本完全一致。
- T460 的 `wifi-stability-monitor`（未跟踪）仍待在 T460 在线后提交。
- `recipes/agy.sh`：更新/移除时清理 agy 自更新留下的 `agy.<时间戳>.old`（每个约 360MB）。

## 2026-12-29

### tmux 鼠标粘贴与 Ghostty 统一
- `os/linux-mint/mint-tools/tmux.conf`：tmux `mouse on` 下右键改为「有选区复制、无选区粘贴系统剪贴板」，中键改为粘贴系统剪贴板（此前右键只弹 tmux 菜单、中键只粘 tmux 内部 buffer）；鼠标被窗格程序捕获时仍透传统一处理。
- 统一日常操作：选中即复制 + `Ctrl+Shift+V`（或 `Shift+Insert`）粘贴，Ghostty/tmux 内外一致。

### `ai-tmux` 多工具改为左右并列
- `ai-tmux . agy claude` 原来是上下两个窗格（`split-window` 默认纵向 + `tiled` 在两窗格时按上下排布）；改为 `split-window -h` + `even-horizontal`，两个或更多工具都左右并列。

### 修复 `ai-task` 首次启动 tmux 时客户端被自动恢复切走
- 现象：T460 在 tmux server 未运行时执行 `ai-task new --worktree`，看起来只打开了旧的 `paper` 会话、右侧审查窗格“没打开”；实际新会话 `ai-new` 已正确创建双栏（左 `agy`、右 `codex -s read-only`）。
- 根因：`tmux new-session -d` 首次启动 server 后，`tmux-continuum` 约 1 秒自动恢复上次快照并执行 `tmux-resurrect` 的 `restore_state` → `switch-client -t paper`，把刚 attach 到 `ai-new` 的客户端切回旧会话。
- 修复（`os/linux-mint/scripts/ai-task`）：记录调用前 server 是否已运行；若本次是首次启动且将要 attach，先等待自动恢复流程（`continuum_restore.sh` / `restore.sh`）结束，再 attach 到新会话。

### 本机配置回写仓库（Air-14 → `os/linux-mint/mint-tools/`）
- `recipes/node.sh`：采纳本机更安全的版本——升级前记录 `npm ls -g` 全局包（claude/codex 等），替换 `~/.local/node` 后自动重装，并校验解压目录完整、失败时清理临时目录，避免升级 Node 冲掉 npm 全局包。
- 新增 `ghostty-config`：把 Air-14 实际使用并通过 `ghostty +validate-config` 的完整 Ghostty 配置（字体、Catppuccin Mocha、`copy-on-select = both`、右键复制/粘贴、`Shift+Insert`、`command = /usr/bin/zsh`、Ctrl+Enter/F11、`super+ctrl+方向键` 分屏切换）纳入仓库；`Linux-Mint配套工具集安装与实战教程.md` 3.1 节改为直接引用该文件，不再内嵌精简旧版。
- 新增 `enabled.conf`：本机 `~/.config/local-tools/enabled.conf` 基线（11 项启用、`node` 停用），README 安装步骤补充复制（不覆盖已有文件）。
- 修正 Linux Mint 教程中重组后残留的旧路径（`scripts/` → `os/linux-mint/scripts/`、`os/common/codex-review`、`os/linux-mint/mint-tools/tmux.conf`），3.3 节改为链接桌面版 `mint-tools/tmux.conf`（原先误链到服务器版 `tmux-server.conf`）。
- 本机同步：`~/.tmux.conf` 的 `status-interval` 由 15 改为仓库版的 5，`ai-alert` 状态栏提醒刷新更及时；其余脚本已与仓库一致。
- `mint-tools/README.md` 补充 Claude Code hooks 的合并说明（已有 `settings.json` 时只合并 `hooks` 字段，不覆盖 env/模型配置）。

### 仓库按「通用 / 系统 / 硬件」三层重组
- 新增 `docs/`（通用方法论、速查表与互动演示）、`os/`（按操作系统与终端栈拆分：`common/`、`macos-cmux/`、`linux-mint/`）、`hosts/`（按具体硬件机台归档：`macbook-air/`、`lenovo-xiaoxin-air14-2021/`、`thinkpad-t460/`、`openwrt-router/`）。
- 全部原有文档与脚本使用 `git mv` 迁移以完整保留 Git 历史；回收 Mac 本地未提交的《从零上手-macOS-cmux-AI-Git-worktree.md》至 `os/macos-cmux/docs/`。
- 明确区分两份 `tmux.conf`：`os/common/tmux-server.conf`（极简服务器/SSH 版）与 `os/linux-mint/mint-tools/tmux.conf`（Linux Mint 桌面全功能版）。
- 更新 `os/common/check-scripts` 覆盖整个 `os/` 目录，并批量修正全仓库 Markdown 相对链接。

### 双端 `ai-task` 套件升级（各自独立定制、统一命令接口）
- **macOS (`os/macos-cmux/scripts/`)**：全新 `cmux` 原生版 `ai-task`、`ai-task-done`、`ai-review-save`、`ai-doctor`（不依赖 `tmux`），支持 cmux 工作区/双栏/命名标签/侧边栏状态/`read-screen` 抓屏与 `cmux markdown open` 预览，状态文件存于 `~/.local/state/ai-task/` 不污染仓库。
- **Linux Mint (`os/linux-mint/scripts/`)**：升级 `tmux` 版 `ai-task` 与 `ai-review-save`，通过 `@review_pane` 精确捕获审稿窗格、修复 `tmux 3.4` 无 TTY 下的 `-l 42%` 分屏尺寸问题，并同步修复 `mint-tools/tldr-update` 首次运行缺缓存目录 Bug。
- **按工具自动翻译参数**：双端 `ai-task` 均支持 `--agent <工具[:模型[@强度]]>`、`--reviewer <工具[:模型[@强度]]>` 及 `--dry-run`，自动针对 `agy`（`--mode plan`）、`claude`（`--permission-mode plan`）、`codex`（`-s read-only` / `-m` / `-c model_reasoning_effort=...`）拼装原生参数。

---

## 2026-12-28：多机配置与修复记录（Air-14 新机）
- 新增 [ai-命令分场景使用指南.md](./docs/ai-命令分场景使用指南.md)：按「已有 Git 项目正式任务 / 临时小改 / 通用多 AI 工作台 / 全新项目 / 回到已有任务 / 审稿保存 / 收尾清理 / 检查提醒」分场景说明 `ai-task`、`ai-tmux`、`ai-review-save`、`ai-task-done`、`ai-alert`、`ai-doctor` 的用法与内部逻辑（worktree、tmux 会话、`.review`、安全清理），README 入口表增加链接。
- 新增 [多机配置与修复记录.md](./hosts/README.md)：明确仓库管理的两台 Linux Mint 机器（T460 旧机、Air-14 = 小新 Air 14+ ACN 2021），分「共同配置」与「各机器专属」记录。
  - 共同：Git 身份与 `.review/` 忽略、双 AI 协作脚本、zsh-autocomplete 段错误修复、Ghostty 快捷键（Ctrl+Enter / 分屏改绑 `Super+Ctrl+方向键`）与滚动倍率、libinput 触摸板滚动持久化（必须写 `Driver "libinput"`）。
  - Air-14 专属：合盖不休眠（EC 查询 0x21 UCSI 事件立即唤醒 s2idle → `acpi.ec_no_wakeup=1`）、Wi-Fi AX200 偶发不枚举（`pcie_aspm=off`）、电池 `Long_Life` 与 `battery-mode`、主机名改为 `Air-14`、触摸板 Xorg 配置笔误导致 lightdm 无法启动的修复。
  - T460：原有配置沿用原文档基线；补充「需要同步到 T460 的修复」——同样存在 Cinnamon 工作区快捷键与 Ghostty 分屏冲突、Ctrl+Enter 全屏与 Claude Code 冲突，给出了应加入 `~/.config/ghostty/config` 的具体配置。
- 新增 [双AI协作-写与审-上手指南.md](./docs/双AI协作-写与审-上手指南.md)：`agy` 写 + `codex-review` 审的逐步操作、原理、tmux/zellij/Ghostty 分屏方案与故障速查；README 入口表增加对应链接。
- 同步 [本机配置修复记录.md](./hosts/lenovo-xiaoxin-air14-2021/README.md)：Air-14 本机原始修复记录（含未分层的排查过程与时间线），与「多机配置与修复记录」互为详略。
- 新增 USB-A 口无法从 U 盘启动（USB-C 可）的排查记录：定性为 BIOS/UEFI 固件阶段问题（两个 xHCI 控制器 04:00.3 / 04:00.4、USB-C 经 EC/PD），列出 Fast Boot / USB Boot / F12 启动菜单 / 冷启动 / BIOS 更新等待验证步骤；尚未改动任何配置。补充主板电源芯片维修史的可能影响与验证方法。
- 新增 Air-14 硬件体检结论（2026-12-28，只读）：无新的影响使用的软硬件不匹配；记录各项良性固件/内核提示、已确认正常的硬件（温度、音频、无线、背光、电池健康度 84.2% 等）与残留项（UCSI 未绑定驱动、AX200 偶发枚举）。

## 2026-12-25：入口整理与脚本安全加固
- README 增加按使用目标选择的入口，并说明通用工作流与 Mint/Ubuntu 个人配置的边界。
- 新增 `scripts/ai-doctor` 检查依赖、Git 状态和已登记 worktree；新增 `scripts/check-scripts` 运行 Bash 语法检查，并在可用时调用 ShellCheck。
- 加固 `ai-task`：校验任务名与参数、检测 tmux/Git 依赖、避免踩已有路径或分支；`.env` 不再默认软链接，需显式传 `--link-env`。
- 加固 `ai-task-done`：先输出清理预览，要求 `--yes` 才执行；保留未提交内容检查，并验证审查快照确实是当前仓库登记的 worktree。
- 复核修正：`check-scripts` 只匹配 shell 文件并对 `recipes/*.sh` 使用宽松 ShellCheck 规则；任务名不再允许点号（避免 tmux 会话名替换与 Git 分支名非法）；`ai-task-done` 从 linked worktree 运行也能定位主仓库；无参数返回非零，未合并分支保留时给出提示。
- Linux 指南改为引用仓库内维护脚本，避免教程副本过期；同步更新 Mint 和从零上手教程中的安装、`.env` 和清理说明。

## 1. 审稿冻结边界（核心修订）
- 原文 Step 2 写“冻结本轮快照”，实际只执行了 `git add -N .`，并没有冻结任何东西：`agy` 继续运行/编辑时，`codex` 审到的是中间状态，审稿结论不可复现。
- 修订：在“三条铁律”和 Step 2 明确两种模式——
  - **同目录轻量模式**：审稿开始到结束，`agy` 必须停手；
  - **快照审查模式**：`agy` 提交检查点，`codex` 在 detached worktree 中审 `git diff main...HEAD`，审稿期间 `agy` 可继续推进。
- 3.2 增加快照模式完整命令；`ai-task-done` 一并清理 `<repo>-<task>-review` 快照目录。

## 2. 审稿人只读沙箱
- 新增 `scripts/codex-review`：`exec codex -s read-only "$@"`，作为审稿人的默认启动命令。
- `ai-task`、Zellij 布局 `ai-pair.kdl`、`cmux-task` 统一改用它；Prompt 里的“不要改代码”降级为第二道保险。
- 参数请以 `codex --help` 为准（不同版本可能不同）。

## 3. 脚本健壮性
- `ai-task` 改用 `tmux split-window -P -F '#{pane_id}'` 获取窗格 id，不再假设 `pane-base-index 1`。
- 支持环境变量 `AI_WT_ROOT`、`AGY_CMD`、`CODE_REVIEW_CMD` 覆盖默认值。
- `zj-task` 会话存在性检测改为对 `zellij list-sessions --no-formatting` 取首列比较，避免 `-s` 输出带状态后缀导致匹配失败。
- `ai-task-done` 清理流程补充 review worktree 与 `worktree prune`。

## 4. Git 使用细节
- `.review/` 全局忽略：不再无条件覆盖已有的 `core.excludesfile`；未配置时写入 Git 默认读取的 `~/.config/git/ignore`，并做幂等追加。
- Step 4 多轮迭代：`git commit -am` 改为 `git add -A && git commit -m`，避免 `git add -N`（intent-to-add）的新文件内容漏提交。
- 排错表新增“审稿中途 agy 还在改”“tmux 复制选不中/剪贴板不通”条目。

## 5. 杂项
- 新增 `scripts/`：可直接复制到 `~/.local/bin` 的 `codex-review`、`ai-task`、`ai-task-done`，以及 `tmux.conf`、`ai-pair.kdl`。
- 补充 MIT LICENSE。

## 6. 只读审稿与 `.review/` 交接的闭环
- `codex-review` 在只读沙箱中无法自己写 `.review/round-N.md`，新增 `scripts/ai-review-save <task> <round>`：`tmux capture-pane` 抓取审稿窗格输出并保存到任务 worktree 的 `.review/`。
- 模板 B/C 与多轮复审改为“在终端输出报告”，随后由 `ai-review-save` 落盘，`agy` 仍从 `.review/round-N.md` 读取。

## 7. `ai-task` 在 tmux 内调用
- 在已有 tmux 会话内运行 `ai-task` 时改用 `tmux switch-client`，避免 `attach` 报 “sessions should be nested with care”；普通终端下仍 `exec tmux attach`。

## 8. 新增新手教程与互动演示
- 新增 `从零上手-Ghostty-tmux-AI-Git-worktree.md`：修正学习顺序（先文件夹 → tmux → 让 AI `git init`，再 Git 基础，最后 worktree），含每一步讲解、通俗 worktree 比喻与替代命令。
- 新增 `extras/tmux-three-layers.html`：Chrome 可交互的 Session / Window / Pane 演示页。

## 9. 补全 macOS 终端选型与详细配置
- 扩写 2.1 节，补齐 `cmux`（共享 `~/.config/ghostty/config` 与远程 `tmux` 通知联动）、`iTerm2`（`tmux -CC` 原生映射远端窗格 + Triggers 提醒 + Profiles 隔离）、`Ghostty`、`WezTerm` 四种方案的对比与配置。
- 同步更新 `README.md` 工具矩阵与首日检查清单。

## 10. 新增双端配套工具集教程并根治 Linux Mint `tmux` 复制粘贴体验
- 新增 `macOS-cmux配套工具集安装与实战教程.md` 与 `Linux-Mint配套工具集安装与实战教程.md`（方案 A：`apt` 底座 + 官方最新版），覆盖 `lazygit`、`git-delta`、`uv`、`zoxide`、`fzf`（含 Mint 22 旧版 0.44 避坑）、`ripgrep`、`glow`、`xclip`、`libnotify-bin`、`mosh` 及完整科研演练闭环。
- 升级 `scripts/tmux.conf`：补齐 `setw -g mode-keys vi`、`set -g set-clipboard on` 与 `MouseDragEnd1Pane` 自动写入 X11 剪贴板（分屏不串竖线、松手即复制，且在无 DISPLAY 的远端 SSH 服务器自动兼容 OSC 52）。
- 同步更新 `README.md` 顶部导航入口。

## 11. 新增 Linux Mint 本机工具栈文档与 mint-tools 脚本
- 新增 `工具与AI效率指南.md`：T460 / Linux Mint 日常工具栈——`local-tools` 非 apt 软件管家（配方机制、增删软件）、zsh/atuin/fzf-tab/zoxide/bat/ripgrep 等按键与小工具、tmux 3.4 插件（resurrect/continuum/tmux-fzf）与弹窗、`ai-tmux`/`ai-alert` 多 Agent 工作台与提醒、`claude`/`codex`/`agy` 常用命令与协作套路。
- 新增 `新装工具入门教程.md`：Flameshot、CopyQ、Zathura、PDF Arranger、OCRmyPDF、ffmpeg、JetBrainsMono Nerd Font、uv、shellcheck、tldr（含 `tldr-update` 替代更新）、git-delta、lazygit、restic 的上手教程与 4 周练习计划。
- 新增 `scripts/mint-tools/`：`local-tools` 及配方（glow、atuin、fzf-tab、codex、claude、cc-switch、agy、node、uv、lazygit）、`ai-tmux`、`ai-alert`、`md-popup`、`tldr-update`、增强版 `tmux.conf`、Claude hooks 示例与安装说明。

## 12. 可选体验：Zellij
- `scripts/mint-tools/recipes/zellij.sh`：Zellij 0.46.1 静态 musl 包配方（`local-tools install zellij`）。
- `工具与AI效率指南.md` 新增「Zellij（可选体验）」：复用仓库 `scripts/ai-pair.kdl` 布局（左 `agy` / 右 `codex-review`），`zai` 一键启停，与 tmux 共存。

## 13. Zellij 三栏布局 `ai-trio.kdl`
- 新增 `scripts/ai-trio.kdl`（同步安装到 `~/.config/zellij/layouts/ai-trio.kdl`）：`agents` 标签三栏并排 `claude` / `codex` / `agy`，另有 `shell` 标签，对应 tmux 的 `ai-tmux`。
- 配合 zsh 函数 `zai3 [会话名]` 一键启动；`工具与AI效率指南.md` 的 Zellij 小节更新为 `ai-pair`（`zai`）/ `ai-trio`（`zai3`）两种布局。
- 调整（同日）：`ai-trio.kdl` 由三栏改为**两栏**——左 `codex` 50%、右 `agy` 50%（去掉 `claude`）；`zai3` 命令与文件名保持不变。
- 布局改名为 `zai`：`scripts/ai-trio.kdl` → `scripts/zai.kdl`（布局名 `zai`），zsh 函数 `zai` 直接启动两栏 `codex` | `agy`；原 `ai-pair` 布局与 `scripts/ai-pair.kdl` 保持不变，改用 `zaip` 函数启动。

## 14. 快速上手教程（AI 效率工作流）
- 新增 `快速上手-AI效率工作流.md`：一页速查表（打开工作台 / 离开回来 / 快捷键 / 日常命令）、5 分钟走通 `zai` 两栏 Zellij 工作流、Zellij 手册（`zai`/`zaip`、模式按键、会话管理、提醒）、tmux 手册、Claude/Codex/AGY 命令对照与四个协作套路、文档工具速查、每周维护与故障排查。
- `工具与AI效率指南.md` 顶部速查表与第 7 节、`README.md` 顶部导航加入入口。
- 2026-12-20：fzf-tab 增加 `zstyle ':fzf-tab:*' accept-line enter`——补全菜单里 Enter 选中后直接执行命令（此前只补全到命令行，需再按一次 Enter）；指南/快速上手同步说明 Tab/Shift-Tab 移动、Ctrl+Space 多选。
- 2026-12-20：zsh 补全从 fzf-tab 切换为 `zsh-autocomplete`（新增 git 配方 `zsh-autocomplete.sh`）：输入 `cd ` 即自动弹出候选；`Tab`/`Shift+Tab` 进菜单（`menu-select`），方向键移动，`Enter` 直接执行（`menuselect` 绑定 `.accept-line`）；`~/.zshenv` 加 `skip_global_compinit=1`、移除 `compinit`、停用 fzf 的 completion.zsh 与 zsh-autosuggestions；fzf-tab 配置保留为注释，随时可切回。PTY 实测中文目录 `cd ` → Tab → ↓↓ → Enter 直接进入 `论文/`。
- 2026-12-20：修复 Ghostty 实际启动 bash 的问题（桌面会话 `SHELL=/bin/bash` 为切换 zsh 前的旧环境）：`~/.config/ghostty/config` 加 `command = /usr/bin/zsh`，`~/.zshrc` 加 `export SHELL=/usr/bin/zsh`；PTY 验证（SHELL=/bin/bash + Ghostty zsh 集成注入）自动弹出 / Tab 菜单 / Enter 执行均正常。
- 2026-12-20：教程补全 Tab 补全章节——《快速上手》新增「1.1 Tab 补全：输入就弹候选，Enter 直接执行」（Ghostty 启动 zsh 前提、中文目录 `cd 论` 过滤步骤表、3 秒自检）；《工具与AI效率指南》zsh 按键表后新增「补全（zsh-autocomplete）与 Ghostty 启动 zsh」小节（配置位置、fzf-tab 切回方法、验证命令）。

## 15. local-tools 自动更新加固（2026-12-24）
- 定时器改为**每周一 03:00**（原 10:00，避开白天正在使用 claude/codex/zellij 的时间），仍保留 `Persistent=true`（凌晨没开机则下次开机补跑）。
- `local-tools-update.service` 增加 `StandardOutput=append:` / `StandardError=append:`，更新输出（含报错）追加到 `~/.local/share/local-tools/local-tools.log`；原配置改为直接写入，`journalctl --user -u local-tools-update` 仍可查。
- `scripts/mint-tools/local-tools` 与 `recipes/agy.sh` 的所有 `curl` 调用加 `--retry 3 --retry-delay 5 --retry-all-errors`：解决 2026-12-21 自动更新时单个 `api.github.com` SSL 握手失败（`curl: (35)`）导致 `atuin` 失败、整个 service 退出码 1 的问题。
- 同步更新 `工具与AI效率指南.md`（「每周自动更新（已启用）」小节）与 `快速上手-AI效率工作流.md`（速查表、每周维护节：03:00、日志文件、启用列表补齐 zsh-autocomplete、手动触发命令）。

## 16. 自动更新加入 Flatpak 与失败通知，并整理迁移清单（2026-12-24）
- 新增 `scripts/mint-tools/user-update`（安装到 `~/.local/bin/user-update`）：每周自动更新入口，依次执行 `local-tools update` 和 `flatpak update --user -y --noninteractive`；任一项失败则退出码 1，写日志并 `notify-send -u critical` 弹桌面通知「每周自动更新失败」。没有 flatpak / notify-send 时自动跳过；存在系统级 flatpak 应用时仅在日志里提示（不处理，保持无需 root）。
- `local-tools-update.service` 的 `ExecStart` 改为 `%h/.local/bin/user-update`（仍保留 `StandardOutput/Error=append:` 到 `local-tools.log`）。
- 仓库新增 `scripts/mint-tools/systemd/local-tools-update.{service,timer}` 存档；`scripts/mint-tools/README.md` 补充安装步骤与文件说明。
- `工具与AI效率指南.md`：「每周自动更新」小节改写为三层流程 + 通知说明；新增「迁移到新 Ubuntu 机器（复制本机软件配置）」清单（需带走的配置、按配方重装的软件、Flatpak 应用、新机器初始化命令）。`快速上手-AI效率工作流.md` 同步。
- 2026-12-24 手动触发验证：`systemctl --user start local-tools-update.service` 退出码 0；local-tools 11 项全成功，flatpak 更新了 Obsidian 的 app 与 Locale runtime，日志追加 34 行。
- `README.md` 新增「自动更新的软件」清单（11 项 local-tools 工具 + node 停用说明 + 3 个 Flatpak 应用）；`scripts/mint-tools/README.md` 新增「包含的软件」小节。

## 17. 配置打包迁移脚本（2026-12-24）
- 新增 `scripts/mint-tools/pack-config.sh`：打包本机 `local-tools` / `user-update`、`recipes/*.sh`、`enabled.conf`、systemd 单元与 Flatpak 用户级应用清单，生成 `local-tools-config-YYYY-MM-DD/{...,install.sh,README.md,MANIFEST.txt}` 及同名 `.tar.gz`（默认输出 `~/Downloads`，`--out DIR` 可改）。
- 新增 `scripts/mint-tools/migrate-install.sh`（打包时复制为 `install.sh`）：在新机器部署配置并启用定时器；`--install-software` 安装 enabled.conf 内全部工具与 flatpak 应用，`--no-systemd` / `--dry-run` 可选；已存在文件自动备份 `*.bak-时间戳`。
- `MANIFEST.txt` 自动记录打包时间、主机、`local-tools list` 版本快照与 flatpak 应用；`工具与AI效率指南.md` 迁移小节与 `scripts/mint-tools/README.md` 补充打包用法。

## 18. 新增 Ghostty + tmux 学术 AI 练习计划（2026-12-25）
- 新增 `Ghostty-tmux-学术AI练习计划.md`：按天安排 6 个小练习（会话脱离/回来 → 窗口与分屏 → 学术工作台 → `ai-tmux` 与提醒 → Git/worktree → 综合演练），每步带命令、验收标准和 tmux 命令/按键对照表。
- README「从这里开始」与文档入口补充该计划。

## 19. 新增工具实现原理文档（2026-12-25）
- 新增 `工具实现原理-从终端到AI工作流.md`：从进程/PTY 讲起，解释 Ghostty 终端模拟器、zsh shell、tmux client-server 与 session/window/pane、命令/按键/内部命令的对应、Git worktree、`ai-tmux`/`ai-alert`/`ai-task`/`ai-task-done`/`ai-review-save`/`ai-doctor`/`check-scripts` 的实现逻辑、`local-tools` + systemd 定时器 + Flatpak 更新链路，以及常见疑惑速答。
- README 入口表与文档链接补充该原理篇。

## 20. mdopen 归档与 Markdown 默认打开方式（2026-12-25）
- 新增 `scripts/mint-tools/mdopen`：将本机 `.md` 打开方式选择器归档进仓库；修复选择「仅用默认编辑器」时 `xdg-open` 再次调用 `mdopen` 的递归问题，改为直接调用 `xed`。
- 本机默认 `.md` 打开方式设为 `mdview.desktop`（pandoc 转 HTML 后在默认浏览器只读打开，带目录）；`mdopen` 保留为右键「打开方式」/命令行选择器。
- 文档同步：`快速上手-AI效率工作流.md`、`从零上手-Ghostty-tmux-AI-Git-worktree.md`、`scripts/mint-tools/README.md`。

## 21. Markdown 双击默认改为 MarkText（2026-12-25）
- 本机 `text/markdown` / `text/x-markdown` 默认程序由 `mdview.desktop` 改为 `com.github.marktext.marktext.desktop`（MarkText 专用 Markdown 编辑器；其 Flatpak 入口带 `%F`，双击可将文件传入）。
- `mdview` 保留为命令行只读渲染（pandoc 转 HTML 后在浏览器打开，带目录）；`mdopen` 作为右键/命令行选择器保留。
- 同步 `从零上手-Ghostty-tmux-AI-Git-worktree.md`、`快速上手-AI效率工作流.md` 说明。

## 22. 记录 Python 项目统一使用 uv 的约定（2026-12-25）
- `工具与AI效率指南.md` 新增「1.5 Python 项目：统一使用 uv 管理（本机约定）」：说明系统 Python 3.12.3 由 apt 管理并有 PEP 668 保护，不用 pixi/conda，所有新项目用 `uv init`/`uv add`/`uv run`/`uv venv`，提交 `pyproject.toml` + `uv.lock`，并给出给 AI 的约定。
- `新装工具入门教程.md` uv 小节和 `快速上手-AI效率工作流.md` 速查表同步该约定；`~/Documents` 下阅读版同步更新。

## 23. 原理篇补充 Python/uv 分工与 AI 指令配置（2026-12-25）
- `工具实现原理-从终端到AI工作流.md` 新增「7.5 Python 环境：系统 Python 与 uv 的分工」：两套 Python 的边界、为什么不全局替换 `python3`、按项目固定版本的方法，以及 Claude/AGY/Codex 全局指令文件对照表。
- 本机 `~/.claude/CLAUDE.md`、`~/.gemini/GEMINI.md`、`~/.codex/AGENTS.md`、`~/AGENTS.md` 写入「Python 项目规范（uv）」。

## 24. 文档补充 Codex 指令配置位置（2026-12-25）
- `工具与AI效率指南.md` 第 1.5 节补充「AI 工具读取指令的位置」：Claude `~/.claude/CLAUDE.md`、AGY `~/.gemini/GEMINI.md`、Codex `~/.codex/AGENTS.md` + `~/AGENTS.md` + 项目 `AGENTS.md`，以及 Codex 已写入 uv 规范、备份文件和重启生效说明。
- `工具实现原理-从终端到AI工作流.md` 第 7.5 节补充 Codex 配置细节：`~/.codex/config.toml` 只放运行配置（notify 等），指令规则统一放 `AGENTS.md`。
