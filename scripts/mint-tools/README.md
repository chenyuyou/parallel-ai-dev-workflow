# mint-tools — Linux Mint 本机工具栈配套脚本

配套文档：根目录的 [工具与AI效率指南.md](../../工具与AI效率指南.md) 和 [新装工具入门教程.md](../../新装工具入门教程.md)。

## 内容

| 文件 | 作用 |
|---|---|
| `local-tools` | 非 apt 用户级软件管家：`list / update / install / remove / enable / disable / new / log` |
| `recipes/*.sh` | local-tools 配方：glow、atuin、fzf-tab、zsh-autocomplete、codex、claude、cc-switch、agy、node、uv、lazygit、zellij |
| `ai-tmux` | 为项目目录创建/进入 AI 工作会话（claude / codex / agy 各占一个窗格） |
| `ai-alert` | AI CLI 完成或需要授权时提醒：tmux 窗口高亮 + 状态栏消息 + 桌面通知 |
| `md-popup` | tmux `prefix g` 弹窗里用 glow 预览当前目录 README.md / 第一个 .md |
| `tldr-update` | 手动更新 tealdeer 页面缓存（绕过 `tldr --update` 的 zip 解压失败问题） |
| `tmux.conf` | 增强版 tmux 配置：Ctrl-a 前缀、插件（resurrect/continuum/tmux-fzf）、弹窗、AI 提醒高亮 |
| `claude-settings.local.json` | Claude Code 钩子示例（Notification / Stop → ai-alert） |

## 安装

```bash
mkdir -p ~/.local/bin ~/.config/local-tools/recipes
cp local-tools ai-tmux ai-alert md-popup tldr-update ~/.local/bin/
chmod +x ~/.local/bin/{local-tools,ai-tmux,ai-alert,md-popup,tldr-update}
cp recipes/*.sh ~/.config/local-tools/recipes/

# tmux 配置（先备份已有配置）与插件
cp tmux.conf ~/.tmux.conf
mkdir -p ~/.tmux/plugins
for r in tmux-plugins/tpm tmux-plugins/tmux-resurrect tmux-plugins/tmux-continuum sainnhe/tmux-fzf; do
  git clone --depth 1 "https://github.com/$r.git" ~/.tmux/plugins/${r#*/}
done

# local-tools：按需安装并启用（会加入每周自动更新）
local-tools install glow
local-tools install uv
# … 其余参考 `local-tools list`

# Claude Code hooks（没有该文件可直接复制；已有则手动合并 hooks 字段）
mkdir -p ~/.claude
cp claude-settings.local.json ~/.claude/settings.local.json
# 若你的 Claude Code 不展开 $HOME，请把文件里的 $HOME 换成绝对路径（如 /home/你的用户名）
```

Codex 的完成提醒：在 `~/.codex/config.toml` 最上方（任何 `[table]` 之前）加一行：

```toml
notify = ["/home/你的用户名/.local/bin/ai-alert", "codex"]
```

## 依赖

- `bash`、`curl`、`python3`、`git`
- `tmux` >= 3.4（弹窗用 `display-popup`；Ubuntu 24.04 / Mint 22 自带 3.4）
- `fzf`、`xclip`、`libnotify-bin`（`notify-send`）
- `uv` 配方依赖 `python3`（解析 GitHub release JSON）
