# MacBook Air（macOS 主力机）

> 定位：日常科研、文档写作、多 Agent 并行编排与 SSH 远控主力机。
> 系统栈目录：[os/macos-cmux/](../../os/macos-cmux/)

## 核心配置要点

1. **终端与工作区**：使用 `cmux`（底层读 `~/.config/ghostty/config`），不额外嵌套本地 `tmux`。
2. **终端配色（避免跟随 macOS 浅色模式变白底发淡）**：
   - `~/.config/ghostty/config` 固定使用深色主题并拉高最低对比度：
     ```ini
     theme = Catppuccin Mocha
     minimum-contrast = 2
     ```
   - 改完后运行 `cmux reload-config` 即时热生效。
3. **AI 任务脚本**：安装 [os/macos-cmux/scripts/](../../os/macos-cmux/scripts/) 到 `~/.local/bin/`，配合 [os/common/codex-review](../../os/common/codex-review) 使用。
4. **局域网代理协同**：若本机运行独立代理客户端且路由器同时运行 OpenClash，请按 [OpenWrt 绕过方案](../openwrt-router/README.md) 加入 `bypass_oc` 与黑名单，避免双重代理。
