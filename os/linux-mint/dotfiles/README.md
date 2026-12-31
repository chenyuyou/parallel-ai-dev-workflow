# Linux Mint dotfiles 模板（双机合并版）

来源：2026-12-31 将两台 Linux Mint 机器（Air-14、T460）的 shell 配置取并集后整理，供新机器快速复现。

| 文件 | 安装到 | 作用 |
|---|---|---|
| `zshrc` | `~/.zshrc` | zsh 主配置：PATH、历史、zoxide、zsh-autocomplete（打字即弹候选，Tab 进菜单）、fzf 键位、atuin（Ctrl-R）、zsh-syntax-highlighting、历史前缀搜索、`zai`/`zaip`（Zellij 布局）等；插件段用 `[[ -o zle && -t 0 && -t 1 ]]` 保护，避免非 TTY 子进程报错 |
| `zshenv` | `~/.zshenv` | 非交互 shell / SSH / AI 子进程的 PATH（`~/.local/bin`、`~/.local/node/bin`）、`EDITOR`/`VISUAL`、Claude Code 隐私开关 |
| `profile` | `~/.profile` | 登录 shell 下把 `~/.local/node/bin` 加入 PATH |
| `bashrc` | `~/.bashrc` | Mint 默认 bashrc + fzf 键位/补全、zoxide、git 分支提示符、增大历史（zsh 不可用时的兜底） |

## 安装

```bash
cd ~/parallel-ai-dev-workflow/os/linux-mint/dotfiles
cp zshrc   ~/.zshrc
cp zshenv  ~/.zshenv
cp profile ~/.profile
cp bashrc  ~/.bashrc
```

已有同名文件时先自行备份。

## 依赖

- apt：`zsh`、`zsh-syntax-highlighting`、`fzf`、`zoxide`
- local-tools：`zsh-autocomplete`、`fzf-tab`、`atuin`（见 `../mint-tools/enabled.conf`）
- 可选：`~/.bash_aliases`（`zshrc` 末尾会 `source` 它）；Zellij 布局 `zai.kdl` / `ai-pair.kdl` 已由 `../scripts/` 安装到 `~/.config/zellij/layouts/`

`zshrc` 里的别名 `guide` / `guide2` / `aiguide` / `gitguide` 指向 `~/Documents/` 下的文档（仓库里的 docs 可复制一份到那里），不需要可删掉。
