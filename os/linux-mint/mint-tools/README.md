# mint-tools — Linux Mint 本机工具栈配套脚本

本目录是 Linux Mint/Ubuntu 的用户级配置示例，不是运行主工作流脚本的前置条件。软件配方、Flatpak 清单和 systemd 定时更新会按本机配置执行；迁移到新机器前，请先审阅启用列表与定时器设置。通用 tmux/Git worktree 工作流见仓库根目录 README。

配套文档：根目录的 [工具与AI效率指南.md](../../../docs/工具与AI效率指南.md) 和 [新装工具入门教程.md](../../../docs/新装工具入门教程.md)。

## 内容

| 文件 | 作用 |
|---|---|
| `local-tools` | 非 apt 用户级软件管家：`list / update / install / remove / enable / disable / new / log` |
| `user-update` | 每周自动更新入口：`local-tools update` + `flatpak update --user`，失败时写日志并 `notify-send` 通知 |
| `systemd/local-tools-update.service` / `.timer` | systemd 用户定时器（每周一 03:00，`Persistent=true`），输出追加到 `local-tools.log` |
| `pack-config.sh` | 打包本机配置为迁移包 `local-tools-config-YYYY-MM-DD.tar.gz`（默认输出 `~/Downloads`） |
| `migrate-install.sh` | 迁移包内的 `install.sh` 模板：在新机器部署配置/定时器，可选 `--install-software` 安装全部软件 |
| `recipes/*.sh` | local-tools 配方：glow、atuin、fzf-tab、zsh-autocomplete、codex、claude、cc-switch、agy、node、uv、lazygit、zellij（`node.sh` 升级时会保留并重装 npm 全局包） |
| `enabled.conf` | 每周自动更新的启用列表（本机基线：claude/codex/agy/cc-switch/atuin/fzf-tab/glow/lazygit/uv/zellij/zsh-autocomplete；`node` 默认停用） |
| `ai-tmux` | 为项目目录创建/进入 AI 工作会话（claude / codex / agy 各占一个窗格） |
| `ai-alert` | AI CLI 完成或需要授权时提醒：tmux 窗口高亮 + 状态栏消息 + 桌面通知 |
| `md-popup` | tmux `prefix g` 弹窗里用 glow 预览当前目录 README.md / 第一个 .md |
| `mdopen` | `.md` 打开方式选择器（zenity）：MarkText / Zettlr / mdview / xed；「默认编辑器」直接调 xed，不会递归回 mdopen |
| `tldr-update` | 手动更新 tealdeer 页面缓存（绕过 `tldr --update` 的 zip 解压失败问题） |
| `tmux.conf` | 增强版 tmux 配置：Ctrl-a 前缀、插件（resurrect/continuum/tmux-fzf）、弹窗、AI 提醒高亮（`status-interval 5` 保证提醒刷新及时） |
| `ghostty-config` | Ghostty 完整配置（Linux Mint/X11）：字体、主题、复制粘贴、桌面通知、Ctrl+Enter/F11、`super+ctrl+方向键` 分屏切换 |
| `codex-config.toml` | Codex 配置模板：`notify` 接 `ai-alert`、默认模型/推理强度、`agent_conductor` MCP、project trust 示例 |
| `claude-settings.local.json` | Claude Code 设置模板：隐私开关（`DISABLE_TELEMETRY` 等）+ 钩子（Notification / Stop → ai-alert） |
| [`../dotfiles/`](../dotfiles/README.md) | Shell 配置模板：`zshrc` / `zshenv` / `profile` / `bashrc`（两台 Mint 机器取并集后的版本） |

## 包含的软件

本机（2026-12-24）纳入每周自动更新的软件：

- **`local-tools` 用户级 CLI 工具（11 项）**：`agy`、`atuin`、`cc-switch`、`claude`（npm）、`codex`（npm）、`fzf-tab`、`glow`、`lazygit`、`uv`、`zellij`、`zsh-autocomplete`。
  - 另有 `node`（Node.js 22 LTS）已安装但**停用**，不自动更新；`local-tools enable node` 可加入。
- **Flatpak 用户级应用（3 项）**：MarkText（`com.github.marktext.marktext`）、Zettlr（`com.zettlr.Zettlr`）、Obsidian（`md.obsidian.Obsidian`），由 `user-update` 中的 `flatpak update --user -y --noninteractive` 更新。
- 不在范围内：apt 软件（由 `mintupdate` + `unattended-upgrades`）、自写脚本（`ai-tmux`、`ai-alert`、`md-popup`、`tldr-update` 等）。

各配方对应的更新方式见 `recipes/*.sh`；软件清单以 `~/.config/local-tools/enabled.conf` 为准，增删软件用 `local-tools install/remove/enable/disable`。

## 安装

```bash
mkdir -p ~/.local/bin ~/.config/local-tools/recipes
cp local-tools user-update ai-tmux ai-alert md-popup mdopen tldr-update ~/.local/bin/
chmod +x ~/.local/bin/{local-tools,user-update,ai-tmux,ai-alert,md-popup,mdopen,tldr-update}
cp recipes/*.sh ~/.config/local-tools/recipes/
[ -e ~/.config/local-tools/enabled.conf ] || cp enabled.conf ~/.config/local-tools/enabled.conf

# 每周自动更新（每周一 03:00 跑 local-tools update + flatpak update --user；失败弹桌面通知）
mkdir -p ~/.config/systemd/user
cp systemd/local-tools-update.service systemd/local-tools-update.timer ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable --now local-tools-update.timer

# tmux 配置（先备份已有配置）与插件
cp tmux.conf ~/.tmux.conf
mkdir -p ~/.tmux/plugins
for r in tmux-plugins/tpm tmux-plugins/tmux-resurrect tmux-plugins/tmux-continuum sainnhe/tmux-fzf; do
  git clone --depth 1 "https://github.com/$r.git" ~/.tmux/plugins/${r#*/}
done

# Ghostty 配置（先备份已有配置；改完用 ghostty +validate-config 校验）
mkdir -p ~/.config/ghostty
cp ghostty-config ~/.config/ghostty/config

# local-tools：按需安装并启用（会加入 enabled.conf，被每周自动更新覆盖）
local-tools install glow
local-tools install uv
# … 其余参考 `local-tools list`

# Claude Code 设置（隐私开关 + hooks；没有该文件可直接复制为 settings.local.json；
# 若已有 settings.json/settings.local.json，请只合并 env 中的隐私项与 hooks 字段，
# 不要覆盖已有的代理地址/模型映射）
mkdir -p ~/.claude
cp claude-settings.local.json ~/.claude/settings.local.json
# 若你的 Claude Code 不展开 $HOME，请把文件里的 $HOME 换成绝对路径（如 /home/你的用户名）
# 验证：jq '.hooks' ~/.claude/settings.json（或 settings.local.json）应能看到 Notification/Stop

# Shell 配置模板（zshrc / zshenv / profile / bashrc，详见 ../dotfiles/README.md）
cp ../dotfiles/zshrc ../dotfiles/zshenv ../dotfiles/profile ../dotfiles/bashrc ~/
```

Codex 配置模板见 [`codex-config.toml`](./codex-config.toml)（`notify`、模型、MCP、project trust 示例）；
复制到 `~/.codex/config.toml` 后把 `/home/你的用户名` 换成实际路径，原有 `[projects.*]` 条目保留即可。

## 打包迁移（本机 → 新机器）

```bash
# 在已配置好的机器上打包（默认输出 ~/Downloads/local-tools-config-YYYY-MM-DD.tar.gz）
scripts/mint-tools/pack-config.sh
scripts/mint-tools/pack-config.sh --out /path/to/dir   # 指定输出目录

# 在新机器上
tar xzf local-tools-config-YYYY-MM-DD.tar.gz && cd local-tools-config-YYYY-MM-DD
./install.sh --dry-run
./install.sh --install-software   # 部署配置 + 安装 enabled.conf 里的工具 + flatpak 应用
```

打包内容：`local-tools`、`user-update`、`recipes/*.sh`、`enabled.conf`、systemd 单元、Flatpak 应用清单、`MANIFEST.txt`（版本快照）与 `install.sh`。不含软件二进制本体（新机器按配方安装最新版）。

## 依赖

- `bash`、`curl`、`python3`、`git`
- `tmux` >= 3.4（弹窗用 `display-popup`；Ubuntu 24.04 / Mint 22 自带 3.4）
- `fzf`、`xclip`、`libnotify-bin`（`notify-send`）
- `uv` 配方依赖 `python3`（解析 GitHub release JSON）
