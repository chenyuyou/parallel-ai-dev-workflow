# 快速上手：AI 效率工作流（Linux Mint T460）

> 目标：**30 分钟从「装了一堆工具」到「每天顺手用」**。
> 打开方式：终端敲 **`start`**（= `glow -p ~/Documents/快速上手-AI效率工作流.md`）。
> 配合阅读：`guide`（工具总览与 local-tools）、`guide2`（新装工具逐个教程）。

---

## 0. 一页速查（先抄这张）

### 打开 AI 工作台

| 场景 | 命令 | 得到什么 |
|---|---|---|
| 本地桌面（Zellij） | `zai` | 两栏各半：左 `codex`、右 `agy`（+ `shell` 标签） |
| 本地桌面（Zellij） | `zaip` | 左 58% `agy` 实施 / 右 42% `codex-review` 只读审稿 |
| tmux（桌面或 SSH 都行） | `ai-tmux` | 三窗格 `claude` / `codex` / `agy` |
| 只要一个 AI | `zai 名字` / `ai-tmux ~/proj claude` | 自定义会话名 / 单个工具 |

### 离开与回来

| 工具 | 后台分离（不杀任务） | 查看会话 | 回来 | 彻底结束 |
|---|---|---|---|---|
| Zellij | `Ctrl-o` 再按 `d` | `zellij ls` | `zellij attach 名字` | `Ctrl-q` 或 `zellij delete-session --force 名字` |
| tmux | `Ctrl-a` `d` | `tmux ls` | `tmux attach -t 名字` | `tmux kill-session -t 名字` |

### 常用快捷键

| 想做什么 | Zellij | tmux |
|---|---|---|
| 切窗格焦点 | `Ctrl-p` 然后 `h/j/k/l` | `Ctrl-a` 然后 `h/j/k/l` |
| 新窗格 | `Ctrl-p` 然后 `n`（右分 `r` / 下分 `d`） | `Ctrl-a` `\|`（左右）/ `Ctrl-a` `-`（上下） |
| 全屏当前窗格 | `Ctrl-p` 然后 `f` | `Ctrl-a` `z` |
| 关窗格 | `Ctrl-p` 然后 `x` | `Ctrl-a` `x` |
| 新标签 / 新窗口 | `Ctrl-t` 然后 `n` | `Ctrl-a` `c` |
| 切标签 | `Ctrl-t` 然后 `h` / `l` 或 `1` `2` | `Alt+←/→` |
| 调大小 | `Ctrl-n` 然后 `h/j/k/l` | `Ctrl-a` 然后方向键（按住可连续） |
| 滚动 / 搜索 | `Ctrl-s` 然后 `j/k` 滚，`s` 搜 | `Ctrl-a` `[` 进入复制模式（`/` 搜、`v` 选、`y` 复制） |
| 弹窗终端 / 看 README | — | `Ctrl-a` `e` / `Ctrl-a` `g` |
| 模糊切换/杀窗口 | — | `Ctrl-a` `F`（tmux-fzf） |
| 保存 / 恢复会话 | 自动后台常驻 | `Ctrl-a` `Ctrl-s` / `Ctrl-a` `Ctrl-r`（每 10 分钟也自动存） |

### 日常命令

| 想做什么 | 命令 |
|---|---|
| 搜索历史命令 | `Ctrl-R`（atuin） |
| 找文件插入命令行 | `Ctrl-T`（fzf） |
| 目录/中文补全（自动弹出） | 输入 `cd ` 候选自动列出（中文可直接打 `论` 过滤）→ `Tab`/`Shift+Tab` 进菜单 → `↓`/`↑` 移动 → `Enter` 直接执行（zsh-autocomplete） |
| 跳目录 | `z 关键字` / `zi` |
| 看漂亮目录 | `ll` / `la` / `lt` / `eza --icons --tree` |
| 看 Markdown | `glow -p 文件.md` |
| 图片 OCR | `ocr 图片.png` |
| 更新所有非 apt 工具 | `local-tools update`（每周一 03:00 也会自动跑） |
| 看工具状态 / 日志 | `local-tools list` / `local-tools log` |
| 查命令示例 | `tldr 命令名`（更新缓存用 `tldr-update`） |
| Python 项目依赖 | 统一用 uv：`uv init` / `uv add 包` / `uv run 脚本.py` / `uv venv`（不用系统 pip） |

---

## 1. 5 分钟走通第一条工作流

**① 打开终端 → 敲 `start` 确认能看本教程。** 若提示 command not found：关掉重开一个终端（或 `source ~/.zshrc`）。

**② 建一个练习目录并进入：**
```bash
mkdir -p ~/demo-ai && cd ~/demo-ai
```

**③ 启动 Zellij 两栏工作台：**
```bash
zai
```
- 第一次会看到 Zellij 的 Welcome 页：直接回车确认（想避免编辑器按键冲突可先勾选第一项；或 `Ctrl+C` 跳过）。
- 界面：左边是 `codex`，右边是 `agy`。默认焦点在左栏。
- 试一下：按 `Ctrl-p` 再按 `l` → 焦点跳到右边的 agy；按 `Ctrl-p` 再按 `h` 跳回来。
- 在左栏随便输入一句让 codex 干点活，比如"列出当前目录内容并解释"；看它跑的时候，切到右栏让 agy 做别的事。

**④ 让它转到后台，再回来：**
- `Ctrl-o` 然后按 `d` → 回到普通 shell，Zellij 会话还在后台跑。
- `zellij ls` 看到 `ai-demo`；`zellij attach ai-demo` 回来了。
- 玩完：在里面按 `Ctrl-q` 结束会话（或 `zellij delete-session --force ai-demo`）。

**⑤ 体验 tmux 版本（可选）：**
```bash
ai-tmux ~/demo-ai
```
三个窗格分别跑 `claude`、`codex`、`agy`；`Ctrl-a h/j/k/l` 切窗格，`Ctrl-a d` 分离，`tmux attach -t ai-demo` 回来。

> 结论：**桌面本地优先用 Zellij（`zai`/`zaip`），SSH 到服务器/需要 tmux 生态时用 tmux（`ai-tmux`）**。两套可以同时开，互不干扰。

### 1.1 Tab 补全：输入就弹候选，Enter 直接执行（zsh-autocomplete）

> 当前 Mint 的 zsh 用 **zsh-autocomplete**（旧的 fzf-tab 已停用）。它属于 shell 层，Ghostty / tmux / Zellij 里都一样生效；前提是**终端启动的必须是 zsh**。

**0）前提：Ghostty 要启动 zsh（本机已修好）**

- 之前桌面会话的环境变量 `SHELL` 还是旧的 `/bin/bash`，Ghostty 默认优先读 `$SHELL`，所以它启动的是 bash，zsh 配置全都没加载。
- 已修复：`~/.config/ghostty/config` 顶部加了 `command = /usr/bin/zsh`；`~/.zshrc` 加了 `export SHELL=/usr/bin/zsh`。
- 改完后按 `Ctrl+Shift+,` 重载配置，或**重启 Ghostty**；已经在跑的旧标签页敲 `exec zsh` 切到 zsh。
- 在 Ghostty 里验证：
  ```bash
  echo "$TERM / $SHELL"   # 应显示：xterm-ghostty / /usr/bin/zsh
  bindkey '^I'            # 应显示："^I" menu-select
  ```

**1）用法：以选中中文目录 `论文/` 为例**

假设当前目录下有 `notes/`、`数据/`、`论文/`：

| 步骤 | 你做什么 | 屏幕发生什么 |
|---|---|---|
| ① | 输入 `cd `（空格，先别按别的键） | 下方**自动列出** `notes/ 数据/ 论文/`（不用按 Tab） |
| ② | 可选：继续打字过滤，比如 `cd 论` | 候选自动收敛为 `论文/`（中文直接打） |
| ③ | 按 `Tab`（或 `Shift+Tab`） | 进入补全菜单（menu-select），当前候选高亮 |
| ④ | 按 `↓`/`↑` 移动（菜单里 `Tab`/`Shift+Tab` 也行） | 高亮跟着移动（`Shift+Tab` 反向） |
| ⑤ | 按 `Enter` | **直接执行** `cd 论文/`，进入目录 |

- 不按 Tab 也可以：候选自动显示时直接按 `↓` 会进入候选列表（zsh-autocomplete 默认），再 `Enter` 执行。
- 菜单里 `Ctrl+Space` 加选多个候选；`Esc` 取消退出菜单。
- 同样适用于命令、文件名：`git `、`ls `、`python `、`glo`→`glow` 等都会自动弹候选。
- 不冲突的旧快捷键仍然有效：`Ctrl-T` 用 fzf 找文件；`Ctrl-R` 用 atuin 搜历史命令。
- 想换回 fzf-tab：按 `~/.zshrc` 里的注释切换（取消 fzf-tab 与 fzf completion.zsh 的注释，注释掉 zsh-autocomplete 那几行），然后 `exec zsh`。

**3 秒自检（在 Ghostty 里）**

```bash
echo "$TERM / $SHELL"   # xterm-ghostty / /usr/bin/zsh
bindkey '^I'            # "^I" menu-select
cd                      # 候选自动出现在下方 → Tab → ↓ → Enter
```
若不弹候选：确认上面两条输出；旧标签页先 `exec zsh`；仍不对就看文末「故障速查」。

---

## 2. Zellij 手册（本机主力）

### 2.1 两个布局

| 命令 | 布局文件 | 窗格 | 适合 |
|---|---|---|---|
| `zai [会话名]` | `~/.config/zellij/layouts/zai.kdl` | 左 `codex` 50% / 右 `agy` 50% + `shell` 标签 | 两个通用 AI 并行干活 |
| `zaip [会话名]` | `~/.config/zellij/layouts/ai-pair.kdl`（原样保留） | 左 58% `agy` 实施 / 右 42% `codex-review` 只读审稿 + `shell` 标签 | 一写一读审稿闭环 |

- 会话名默认 `ai-<当前目录名>`（`zai`）/ `pair-<目录名>`（`zaip`）；再次执行同名会直接进入已有会话。
- `shell` 标签：`Ctrl-t` 然后 `l` 切过去，用来跑测试、`git diff`、临时命令；`Ctrl-t` 然后 `h` 回来。
- 想改布局（比例、命令、加第 3 栏）：编辑对应 `.kdl`，例如 `pane size="60%" name="codex" command="codex"`。改完新开会话生效。

### 2.2 按键：Zellij 是「先按模式键，再按动作键」

| 第一步（进入模式） | 第二步 | 作用 |
|---|---|---|
| `Ctrl-p` 窗格 | `h j k l` / 方向键 | 切焦点 |
| | `n` / `r` / `d` | 新窗格 / 右分 / 下分 |
| | `x` / `f` | 关闭 / 全屏切换 |
| | `a` / `w` / `e` | 新浮动窗格 / 显示隐藏浮动窗格 / 嵌入或弹出 |
| | `c` / `z` | 重命名窗格 / 开关边框 |
| `Ctrl-t` 标签 | `n` / `x` / `r` | 新标签 / 关标签 / 重命名 |
| | `h` `l` 或 `j` `k` | 上一个 / 下一个标签 |
| | `1` `2` | 直接跳到第 N 个标签 |
| `Ctrl-n` 调整大小 | `h j k l` | 把当前窗格边框往对应方向挪 |
| `Ctrl-h` 移动 | `h j k l` / `n` `p` | 移动窗格位置 / 前后交换 |
| `Ctrl-s` 滚动 | `j` `k`、`Ctrl-f` `Ctrl-b` | 行 / 整页滚动；`s` 搜索（`n`/`p` 下一个/上一个）；`c` 复制上一条命令输出；`e` 用编辑器打开回滚内容 |
| `Ctrl-o` 会话 | `d` | **分离（任务继续后台跑）** |
| | `w` | 会话管理器（浮动窗口，可看/切/删） |
| | `r` | 重命名会话 |
| `Ctrl-g` | — | 如果界面被锁住，按它解锁回正常模式 |
| `Esc` | — | 取消当前模式 |

> 记不住没关系：Zellij 底部状态栏会实时显示当前模式可用的按键。

### 2.3 会话管理

```bash
zellij ls                         # 列出会话
zellij attach ai-demo             # 回来
zellij delete-session --force ai-demo   # 强制删掉某个会话
```
- `Ctrl-q` 直接退出并结束当前会话（有任务在跑时用 `Ctrl-o` `d` 分离更安全）。
- 别在 Zellij 里再套 Zellij（嵌套）—— 要开新会话先 `Ctrl-o` `d` 出来。

### 2.4 提醒与桌面通知

`ai-alert` 已经挂在 Claude Code 的 Notification/Stop 钩子和 Codex 的 notify 上：在 Zellij 的窗格里跑 AI 时，需要授权或完成会弹 **Cinnamon 桌面通知**（Zellij 没有 tmux 那种窗口橙色高亮，那是 tmux 专属）。AGY 没有 hook，可手动 `ai-alert agy "完成"`。

---

## 3. tmux 手册（SSH / 服务器主力，本机也能用）

- **前缀键 `Ctrl-a`**（不是默认的 Ctrl-b）。
- `ai-tmux` / `ai-tmux ~/proj` / `ai-tmux ~/proj claude` / `ai-tmux -n 客户A ~/proj claude codex` / `ai-tmux -d ~/proj`（后台创建）。
- 在 tmux 里执行 `ai-tmux` 会 `switch-client` 直接切会话，不会报嵌套。
- 插件已装：resurrect + continuum（每 10 分钟自动保存、重启自动恢复布局/目录/屏幕内容；旧 AI 会话恢复后需重新 `claude -c` / `codex resume --last` / `agy -c` 接着聊）、tmux-fzf（`Ctrl-a F` 模糊切/杀窗口、会话）、弹窗（`Ctrl-a e` 终端、`Ctrl-a g` 看 README、`Ctrl-a t` btop）。
- 复制：`Ctrl-a [` 进入 vi 复制模式，`v` 选择、`y` 复制到系统剪贴板（鼠标选中复制也会自动进剪贴板）。
- 状态栏窗口名变橙 = `ai-alert` 在提醒你（切回该窗口自动恢复）。

---

## 4. AI 三件套：谁干什么、怎么配合

### 4.1 常用命令

| 工具 | 启动 | 继续上一段 | 单次提问（不交互） | 规划/只读 | 其他常用 |
|---|---|---|---|---|---|
| **claude** | `claude` | `claude -c` | `claude -p "问题"` | `claude --permission-mode plan` | `claude -r`（选历史会话）、`claude -w 功能A`（独立 worktree）、`claude --bg "任务"`（后台；`claude agents` / `attach` / `logs` / `stop`） |
| **codex** | `codex` | `codex resume --last`（或 `codex resume` 选择） | `codex exec "任务"` | `codex-review`（本机包装：只读沙箱启动） | `codex review`（非交互审查）、`codex --worktree`、`codex fork --last`、`codex agents`、`codex doctor` |
| **agy** | `agy` | `agy -c` | `agy -p "任务"` | `agy --mode plan "任务"` | `agy -r 会话ID`、`agy --effort high`、`agy usage`（额度）、`agy conversations`、`agy models`、`agy mcp` |

- 交互里只记两个：`/help` 看全部斜杠命令；`/clear` 换话题（省 context），`/compact` 压缩长对话。
- 项目根放 `CLAUDE.md` / `AGENTS.md` 写项目约定（技术栈、测试命令、不要改的目录），每次自动加载。
- 账号/供应商切换用 **cc-switch**（托盘/界面）。Claude 的配置由 cc-switch 管理（走本地代理 127.0.0.1:15721）——**不要手改 `~/.claude/settings.json` 里的 env**。
- agy 报 `User location is not supported` = 出口 IP 被 Google 地区限制，换 Clash 节点。

### 4.2 四个高效套路

1. **一写一读（`zaip` 布局）**：左边 `agy` 改代码，右边 `codex-review` 只读审查；把审稿输出落盘到 `.review/round-N.md` 再让 agy 按意见修（完整 SOP 见仓库 `AI多任务并行工作流指南.md`）。
2. **两个通用 agent 并行（`zai` 布局）**：同一个问题分别丢给 `codex` 和 `agy`，比较结果取长补短；或一个写代码一个写测试/文档。
3. **同仓库并行不撞车**：每个 agent 用独立 `git worktree`（`claude -w 名字` / `codex --worktree` / 仓库里的 `ai-task`）；别让两个 agent 同时改同一目录。
4. **长任务 + 提醒**：把任务丢进窗格后 `Ctrl-o` `d` 分离去干别的，完成/要授权时桌面通知会叫你；或在 Claude 里 `claude --bg` 后台跑，`claude logs` 看进度。

### 4.3 省钱省 quota

- 简单问题用 `-p` 单次；换话题 `/clear`；长对话 `/compact`。
- `agy usage` 看额度；按需在 cc-switch 切换供应商。
- 先 `plan` 再动手，减少返工（也减少 token）。

---

## 5. 文档 / 写作 / 科研工具速查（已装）

| 想做什么 | 命令 / 工具 |
|---|---|
| Markdown 写稿 → docx + PDF | `md2office 报告.md`（`--pptx` 生成幻灯片；`--no-pdf` 只生成 Office 文件） |
| 看 Markdown | `glow -p 文件.md`（终端）；或 `mdview 文件.md`（生成 HTML 在 Chrome 只读打开，带目录） |
| 双击 `.md` | 默认用 MarkText 打开（专用 Markdown 编辑器）；右键「打开方式」可选 Zettlr / mdview / xed |
| Markdown 选择打开方式 | `mdopen 文件.md`（弹框选 MarkText / Zettlr / mdview / xed；「默认编辑器」直接调 xed） |
| 图片 OCR | `ocr 图片.png` |
| 扫描 PDF 加可搜索文字层 | `ocrmypdf -l chi_sim+eng --deskew --rotate-pages --skip-text 输入.pdf 输出.pdf` |
| 读 PDF（键盘流） | `zathura 文件.pdf`（`s` 适宽、`/` 搜、`n` 下一个、`Ctrl+r` 反色） |
| PDF 合并/拆页/旋转 | `pdfarranger a.pdf b.pdf` |
| Office 文档 | LibreOffice / ONLYOFFICE（开始菜单）；`md2office 文件.pptx --pdf` 单独转 PDF |
| LaTeX | `xelatex` / `latexmk` / TeX Live 全套已装（含中文支持、biber） |
| 音视频 | `ffmpeg -i 输入 ...`（截取/抽音频/压缩，详见 `guide2` 第 3 章） |
| 写长文/笔记 | MarkText、Zettlr（已装 Flatpak）；详见下节建议 |

---

## 6. 每周维护 & 故障速查

### 每周自动更新
- `local-tools-update.timer` 每周一 03:00 调用 `user-update`：先 `local-tools update`，再 `flatpak update --user -y --noninteractive`（MarkText/Zettlr/Obsidian）；任一项失败会写日志并弹桌面通知（`notify-send`）。错过开机后补跑，输出追加到 `~/.local/share/local-tools/local-tools.log`。
- 启用的工具：glow、atuin、fzf-tab、zsh-autocomplete、codex、claude、cc-switch、agy、uv、lazygit、zellij（node 停用）。
- 手动查：`local-tools list`、`local-tools log`、`~/.local/share/local-tools/local-tools.log`、`journalctl --user -u local-tools-update -n 30`；立即跑一次：`systemctl --user start local-tools-update.service`。
- 换新机器：复制 `scripts/mint-tools/{user-update,systemd/,recipes/,enabled.conf}` 后按 `工具与AI效率指南.md`「迁移到新 Ubuntu 机器」清单操作。
- npm 工具（claude/codex）下载大，更新可能跑 10 多分钟属正常。

### 故障速查

| 现象 | 解决 |
|---|---|
| `zai` / `zaip` 提示 command not found | 重开终端，或 `source ~/.zshrc` |
| `zai` 进入的是旧布局 | 确认 `~/.config/zellij/layouts/zai.kdl` 存在；新开会话才读布局 |
| Zellij 界面卡在某个模式 | `Esc` 取消；`Ctrl-g` 解锁 |
| 想从头删掉 Zellij 会话 | `zellij delete-session --force 会话名` |
| tmux 里 AI 提醒不亮窗口 | 确认 AI 是在 tmux 窗格里启动的（`echo $TMUX_PANE` 非空）；在 Zellij 里只弹桌面通知 |
| agy 提示未登录/地区不支持 | 在桌面终端里登录；地区问题换 Clash 节点 |
| Claude 认证报错 | cc-switch 是否在运行（代理端口 15721）、当前选中的供应商 |
| `tldr --update` 报 invalid Zip | 用 `tldr-update` |
| 终端图标变方块 | 重开终端；Ghostty 可恢复 `~/.config/ghostty/config.bak-2026-12-20` |
| 更新后某个 CLI 版本怪 | `local-tools update 名字` 重跑；`local-tools log` 看错 |
| Ghostty 里 `echo $SHELL` 显示 /bin/bash、补全不生效 | 桌面会话的 `SHELL` 仍是旧的 /bin/bash：Ghostty 配置已加 `command = /usr/bin/zsh`，`~/.zshrc` 已 `export SHELL=/usr/bin/zsh`；按 `Ctrl+Shift+,` 重载配置或重启 Ghostty，旧标签页 `exec zsh` |

---

## 7. 接下来读什么

- **`guide`**：整套工具与 local-tools 的完整参考、AI 协作细节、文件地图。
- **`guide2`**：Flameshot / CopyQ / Zathura / OCRmyPDF / ffmpeg / uv / shellcheck / delta / lazygit / restic 的上手 + 4 周练习。
- **GitHub 仓库 `chenyuyou/parallel-ai-dev-workflow`**：多任务并行工作流完整 SOP、`ai-pair.kdl`、`zai.kdl`、`scripts/mint-tools/`（本机脚本存档）、macOS cmux 教程。
