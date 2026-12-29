# tmux 快捷键速查表

> 配置：`~/.tmux.conf`　｜　全部键位：在 tmux 里按 `Prefix ?`　｜　版本：tmux 3.4

**前缀（Prefix）= `Ctrl+a`**：先按 `Ctrl+a` 并松开，再按后面的键。  
例：`Prefix c` = `Ctrl+a` 松开 → 按 `c`；`Ctrl+a Ctrl+a` = 把 `Ctrl+a` 本身发给程序。没有写 `Prefix` 的键可直接按。

**先记这 5 个：** `Prefix c` 新窗口　`Prefix |` / `Prefix -` 分屏　`Prefix h/j/k/l` 切窗格　`Prefix d` 暂时离开　`Prefix S` 新建命名会话

## 会话（Session）

| 快捷键 / 命令 | 作用 |
|---|---|
| `tmux new -s 名称` | 新建命名会话（在终端 Shell 里执行） |
| `tmux ls` | 列出会话 |
| `tmux attach -t 名称` | 进入会话（也可写 `tmux a -t 名称`） |
| `Prefix d` | 分离（detach）：会话继续在后台运行 |
| `Prefix s` | 会话 / 窗口选择器 |
| `Prefix S` | 新建命名会话（提示输入名称） |
| `Prefix $` | 重命名当前会话 |
| `Prefix Q` | 关闭当前会话（自定义键，直接 kill） |

## 窗口（Window）

| 快捷键 | 作用 |
|---|---|
| `Prefix c` | 新建窗口，工作目录保持当前路径 |
| `Prefix r` | 重命名当前窗口（自定义） |
| `Prefix &` | 关闭当前窗口（会确认） |
| `Prefix n` / `Prefix p` | 下一个 / 上一个窗口 |
| `Alt+←` / `Alt+→` | 上一个 / 下一个窗口（无需前缀） |
| `Prefix 1…9` | 切换到第 1–9 号窗口 |

## 窗格（Pane）

| 快捷键 | 作用 |
|---|---|
| `Prefix + 竖线键（|）` | 左右分屏，保持当前目录 |
| `Prefix -` | 上下分屏，保持当前目录 |
| `Prefix h` / `j` / `k` / `l` | 左 / 下 / 上 / 右切换窗格 |
| `Prefix 方向键` | 切换窗格（可连续按方向键） |
| `Prefix z` | 放大 / 还原当前窗格 |
| `Prefix x` | 关闭当前窗格（会确认） |
| `Prefix q` | 显示窗格编号，按数字跳转 |
| `Prefix {` / `Prefix }` | 与上一个 / 下一个窗格交换位置 |
| `Prefix Alt+方向键` / `Ctrl+方向键` | 调整窗格大小（Alt 每次 5 格，Ctrl 每次 1 格） |

## 复制、粘贴与滚动

| 快捷键 / 鼠标 | 作用 |
|---|---|
| `Prefix [` | 进入复制模式（vi 键位） |
| 鼠标滚轮 | 自动进入复制模式并滚动（每次 2 行） |
| 鼠标拖选后松开 | 复制到系统剪贴板（X11 `xclip`） |
| `v` → 移动 → `y`（复制模式） | 开始选择 → 复制并退出复制模式 |
| `/` / `?`（复制模式） | 向下 / 向上搜索；`n` / `N` 继续 |
| `q` / `g` / `G` / `Ctrl+d` / `Ctrl+u` | 复制模式：退出 / 顶部 / 底部 / 向下半页 / 向上半页 |
| `Prefix ]` | 粘贴 tmux 内部缓冲区 |
| `Shift+拖选` 后 `Ctrl+Shift+C` | 绕开 tmux 鼠标捕获，用 Ghostty 原生选择复制 |

## 弹窗与插件

| 快捷键 | 作用 |
|---|---|
| `Prefix e` | 当前目录弹出临时终端（关闭即退出） |
| `Prefix g` | 弹窗用 glow 预览当前目录的 `README.md`（或第一个 `.md`） |
| `Prefix t` | 弹窗打开 `btop` 系统监视器 |
| `Prefix F` | tmux-fzf：模糊查找并切换会话 / 窗口 / 窗格 |
| `Prefix C-s` / `Prefix C-r` | tmux-resurrect：保存 / 恢复会话布局（含窗格内容） |
| 自动保存 / 自动恢复 | tmux-continuum：每 10 分钟自动保存，启动 tmux 自动恢复 |
| `Prefix I` / `Prefix U` | TPM：安装 / 更新插件 |
| `Prefix :` / `Prefix ?` | 输入 tmux 命令 / 查看全部键位绑定 |
