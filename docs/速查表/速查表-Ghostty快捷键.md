# Ghostty 快捷键速查表

> 配置：`~/.config/ghostty/config`　｜　查全部：`ghostty +list-keybinds`　｜　重载：`Ctrl+Shift+,`

**先记这 5 个：** `F11` 全屏　`Ctrl+Shift+T` 新标签　`Ctrl+Shift+O` / `Ctrl+Shift+E` 分屏　`Ctrl+Shift+F` 搜索　`Ctrl+Shift+,` 重载配置

## 标签与窗口

| 快捷键 | 作用 |
|---|---|
| `Ctrl+Shift+T` | 新建标签页 |
| `Ctrl+Shift+W` | 关闭当前标签页 |
| `Ctrl+Tab` / `Ctrl+Shift+Tab` | 切换到下一个 / 上一个标签页 |
| `Alt+1…8` / `Alt+9` | 跳到第 1–8 个标签 / 上一个标签页 |
| `Ctrl+Shift+PageUp` / `Ctrl+Shift+PageDown` | 左移 / 右移当前标签页 |
| `Ctrl+Shift+N` | 新建窗口 |
| `Alt+F4` | 关闭当前窗口 |
| `Ctrl+Shift+Q` | 退出 Ghostty |
| `F11` | 切换全屏（本机自定义，代替默认的全屏键） |

## 分屏

| 快捷键 | 作用 |
|---|---|
| `Ctrl+Shift+O` | 向右分屏（左右并排） |
| `Ctrl+Shift+E` | 向下分屏（上下并排） |
| `Ctrl+Alt+方向键` | 在分屏间移动焦点（上 / 下 / 左 / 右） |
| `Super+Ctrl+[` / `Super+Ctrl+]` | 上一个 / 下一个分屏（Super = Win 键） |
| `Super+Ctrl+Shift+方向键` | 调整当前分屏大小（每次 10） |
| `Ctrl+Shift+Enter` | 放大 / 还原当前分屏（zoom） |

## 复制、搜索、字体与滚动

| 快捷键 | 作用 |
|---|---|
| `Ctrl+Shift+C` / `Ctrl+Insert` | 复制选区到系统剪贴板 |
| `Ctrl+Shift+V` / `Shift+Insert` | 从系统剪贴板粘贴 |
| 鼠标右键 | 有选区时复制；无选区时粘贴 |
| `Ctrl+Shift+A` | 全选 |
| `Ctrl+Shift+F` | 开始搜索；`Esc` 结束搜索 |
| `Ctrl+Shift+↑` / `Ctrl+Shift+↓` | 跳到上一条 / 下一条命令提示符 |
| `Shift+PageUp` / `Shift+PageDown` | 向上 / 向下翻页 |
| `Shift+Home` / `Shift+End` | 滚到缓冲区顶部 / 底部 |
| `Ctrl+=` 或 `Ctrl++` / `Ctrl+-` / `Ctrl+0` | 放大 / 缩小 / 重置字体 |

## 配置与其他

| 快捷键 | 作用 |
|---|---|
| `Ctrl+Shift+,` | 重新加载配置（reload） |
| `Ctrl+,` | 用默认编辑器打开配置文件（os_open） |
| `Ctrl+Shift+P` | 打开命令面板（Command Palette） |
| `Ctrl+Shift+I` | 打开 / 关闭 Inspector（调试用） |
| `Ctrl+Shift+J` / `Ctrl+Alt+Shift+J` / `Super+Ctrl+Shift+J` | 导出当前屏幕内容为纯文本（paste / open / copy 模式） |

## 本机约定与鼠标技巧

- **`Ctrl+Enter` 已解绑**：不再触发 Ghostty 全屏，留给 Claude Code / 终端程序使用。
- **选中即复制**：`copy-on-select=both`，鼠标拖选后同时写入系统剪贴板和主选区。
- **绕过程序鼠标捕获**：tmux 开了 `mouse on`，按住 `Shift` 拖选可交给 Ghostty 原生选择，再用 `Ctrl+Shift+C` 复制。
- **滚轮**：`mouse-scroll-multiplier = precision:2,discrete:3`；在 tmux 里滚轮每次滚动 2 行。
- **层级顺序**：按键先到 Ghostty → 未绑定才传给 tmux / shell / Claude Code。所以 Ghostty 的 `Ctrl+Shift+…` 优先于 tmux。
