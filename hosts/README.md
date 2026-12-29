# 多机配置与修复记录

> 本仓库目前管理**两台 Linux Mint 机器**。本文按「共同配置」+「各机器专属配置」分层记录，避免把一台机器的硬件专属改动误套到另一台。
> 本文与 `~/Documents/本机配置修复记录.md`（Air-14 本机原始记录）同步整理。
> 最后更新：2026-12-28

---

## 硬件与机台目录导航

本目录按**具体硬件/机台**独立归档驱动、内核参数、排错与网络角色配置，避免把某一台机器的硬件专属改动误套到另一台：

| 机台 | 系统 / 终端栈 | 专属档案 |
|---|---|---|
| **MacBook Air** | macOS + `cmux` + Ghostty 配置 | [hosts/macbook-air/README.md](./macbook-air/README.md) |
| **Air-14（Lenovo 小新 Air 14+ ACN 2021）** | Linux Mint 22.3 + Ghostty + `tmux` | [hosts/lenovo-xiaoxin-air14-2021/README.md](./lenovo-xiaoxin-air14-2021/README.md) |
| **ThinkPad T460（旧机）** | Linux Mint 22.x + `tmux` | [hosts/thinkpad-t460/README.md](./thinkpad-t460/README.md) |
| **OpenWrt / iStoreOS 软路由** | OpenWrt 24.10 + OpenClash (`fake-ip-tun`) | [hosts/openwrt-router/README.md](./openwrt-router/README.md) |

---

## 0. 机器清单

| 主机名 | 机型 / 硬件 | 系统 | 备注 |
|---|---|---|---|
| **T460** | ThinkPad T460（旧机） | Linux Mint 22.x（Cinnamon / X11） | 仓库原有文档基线（`工具与AI效率指南.md`、`快速上手-AI效率工作流.md` 中的 T460） |
| **Air-14** | Lenovo 小新 Air 14+ ACN 2021（型号 82L7）：AMD Ryzen 5 5600U / Cezanne iGPU / 13 GiB / NVMe / Intel AX200 Wi-Fi / IdeaPad 电池 BAT1 | Linux Mint 22.3，内核 7.0.0-56-generic，Cinnamon (X11)，Ghostty + zsh | 主机名 2026-12-28 由 `cyy-Lenovo-XiaoXinAir-14-ACN-2021` 改为 `Air-14` |

---

## 1. 共同配置（两台机器通用）

以下项属于用户级、跨机器的配置，两台机器都可以（或已经）配置：

### 1.1 Git 身份与忽略

```bash
git config --global user.name "chenyuyou"
git config --global user.email "chenyuyou@126.com"

# 让 AI 审稿报告目录 .review/ 不被 git status 跟踪
EXCL="$(git config --global --get core.excludesfile || true)"
EXCL="${EXCL:-${XDG_CONFIG_HOME:-$HOME/.config}/git/ignore}"
mkdir -p "$(dirname "$EXCL")"
grep -qxF '.review/' "$EXCL" 2>/dev/null || echo '.review/' >> "$EXCL"
```

### 1.2 双 AI 协作（agy 写 + codex-review 审）

- 流程与原理见 [双AI协作-写与审-上手指南](../docs/双AI协作-写与审-上手指南.md)（本机也有一份 `~/Documents/双AI协作-写与审-上手指南.md`）。
- 相关脚本：`scripts/ai-task`、`scripts/ai-task-done`、`scripts/ai-review-save`、`scripts/codex-review`。
- Zellij 布局：`scripts/zai.kdl`、`scripts/ai-pair.kdl` 安装到 `~/.config/zellij/layouts/`，配合 zsh 函数 `zai` / `zaip`。

### 1.3 zsh-autocomplete 段错误修复

- 现象：`zstyle ':completion:*:descriptions' format '%F{yellow}%d%f'` 在 zsh-autocomplete 异步补全下触发 zsh 5.9 段错误（大量 core dump）。
- 修复（`~/.zshrc`）：改用 `%{...%}` 包裹原始 ANSI：
  ```zsh
  zstyle ':completion:*:descriptions' format $'%{\e[33m%}%d%{\e[0m%}'
  ```

### 1.4 Ghostty 通用配置（Linux / Cinnamon 桌面）

- **Ctrl+Enter 冲突**：Ghostty 默认 `ctrl+enter=toggle_fullscreen`，会拦住 Claude Code 等程序的 Ctrl+Enter。
  ```ini
  keybind = ctrl+enter=unbind
  keybind = f11=toggle_fullscreen
  ```
- **分屏切换与 Cinnamon 冲突**：Cinnamon 把 `Ctrl+Alt+方向键` 用于切换工作区（`switch-to-workspace-*`），X11 下窗口管理器全局抓键，Ghostty 默认的 `goto_split` 收不到。改绑：
  ```ini
  keybind = ctrl+alt+arrow_left=unbind
  keybind = ctrl+alt+arrow_right=unbind
  keybind = ctrl+alt+arrow_up=unbind
  keybind = ctrl+alt+arrow_down=unbind
  keybind = super+ctrl+arrow_left=goto_split:left
  keybind = super+ctrl+arrow_right=goto_split:right
  keybind = super+ctrl+arrow_up=goto_split:up
  keybind = super+ctrl+arrow_down=goto_split:down
  ```
  其余常用键：`Super+Ctrl+Shift+方向键` 调分屏大小，`Super+Ctrl+[` / `]` 上一/下一分屏，`Ctrl+Shift+Enter` 放大/还原，`Ctrl+Shift+O` / `E` 右/下分屏。
- **触摸板滚动速度（仅 Ghostty 内）**：
  ```ini
  mouse-scroll-multiplier = precision:1,discrete:3
  ```
  `precision` 对应触控板，`discrete` 对应鼠标滚轮；嫌快改小（如 `precision:0.5`），改完 `Ctrl+Shift+,` 重载配置。
- 校验：`ghostty +validate-config`；列出按键：`ghostty +list-keybinds`。

### 1.5 系统级触摸板滚动速度（X11 + libinput，按需）

- Cinnamon 设置里没有「滚动速度」滑块（只有指针移动速度滑块）。系统级滚动速度由 libinput `Scrolling Pixel Distance` 控制，默认 15，**值越大越慢**（15 快 / 22 适中 / 30 慢）。
- 临时测试（设备 id 和属性 id 可能变化，先 `xinput list` / `xinput list-props <id>` 确认）：
  ```bash
  xinput set-prop 9 339 22
  ```
- 持久化：`/etc/X11/xorg.conf.d/50-touchpad-scroll.conf`，**必须写 `Driver "libinput"`**（合法 InputClass 关键字只有 `MatchIsTouchpad`、`MatchDevicePath`、`Driver`、`Option` 等；写成不存在的 `MatchDeviceDriver` 会导致 Xorg 解析失败、lightdm 起不来、进不了桌面）：
  ```
  Section "InputClass"
      Identifier "libinput touchpad scroll speed"
      MatchIsTouchpad "on"
      MatchDevicePath "/dev/input/event*"
      Driver "libinput"
      Option "ScrollPixelDistance" "22"
  EndSection
  ```
- 如果改完后重启进不了桌面：切到 tty 看 `/var/log/lightdm/x-0.log`，搜 `Parse error`；删掉或改正该文件即可恢复。Air-14 已实际踩过此坑（见 2.5）。

---

## 2. Air-14 专属配置与修复（小新 Air 14+ ACN 2021）

### 2.1 合盖不休眠 / 挂起后 0.1 秒被唤醒 ✅ 已修复

- **现象**：合盖后系统没进省电（屏幕亮着或锁屏后马上回到锁屏界面）；不合盖运行 `systemctl suspend` 也在 0.5 秒内亮屏回到登录界面。
- **排查**：
  - `systemd-logind` 已记录 `Lid closed.` 并触发 suspend，不是合盖检测问题；
  - 内核日志：进入 `s2idle` 后立即 `PM: Triggering wakeup from IRQ 9 / IRQ 7` → `ACPI: EC: ACPI EC GPE status set`；
  - 打开 EC 动态调试（`file drivers/acpi/ec.c +p`）看到唤醒前 EC 查询码 `0x21`；反编译 DSDT/SSDT 确认 `_Q21` → `UCEV` → 给 `UBTC`（HID `USBC000`，USB Type-C 设备）发 `"UCSI event"` 通知；
  - 与触摸板/传感器无关（关闭触摸板 `SYNA2BA6:00` 与 `ITE8353:00` 的 wakeup 后依旧被唤醒），也与充电器插拔无关（拔掉 AC 后依旧）。
- **根因**：Air-14 的 EC 固件在每次进入挂起瞬间上报一次 USB Type-C（UCSI）事件，其 ACPI GPE 打断 s2idle；该机 `USBC000:00` 未绑定驱动，事件无人消费。
- **修复**：GRUB 内核参数加 `acpi.ec_no_wakeup=1`：
  ```bash
  sudo sed -i 's/GRUB_CMDLINE_LINUX_DEFAULT="quiet splash"/GRUB_CMDLINE_LINUX_DEFAULT="quiet splash pcie_aspm=off acpi.ec_no_wakeup=1"/' /etc/default/grub
  sudo update-grub
  ```
  （Air-14 最终参数见 2.2；备份 `/etc/default/grub.bak-pcie-aspm`）
- **验证**：合盖 → 挂起 26.7 秒无日志 → 开盖 0.1 秒内恢复；**开盖唤醒走 GPIO，不依赖 EC GPE，仍正常**。
- **副作用**：若开盖不能唤醒，用电源键唤醒；如想恢复 EC 唤醒，删掉 `acpi.ec_no_wakeup=1` 并 `update-grub`。
- 排查用临时改动（触摸板/ITE wakeup、`pm_debug_messages`、动态调试）均已恢复关闭。

### 2.2 Wi-Fi 偶发检测不到硬件（Intel AX200）✅ 已加缓解参数

- **现象**：有时开机有 `wlp1s0`，有时完全没有，`lspci` 看不到 AX200（`8086:2723`）。
- **排查**：正常启动时 AX200 挂在 PCIe 根端口 `0000:00:02.2`（总线 01）；失败启动（2026-12-28 10:26/10:29/10:37/10:56/10:57 共 5 次）连根端口 `00:02.2` 都不在 PCI 枚举里，内核从未见到设备——不是 `iwlwifi` 驱动/固件问题，而是 BIOS/硬件没枚举到。
- **修复**：GRUB 加 `pcie_aspm=off`（关闭 PCIe ASPM，缓解链路训练偶发失败）。Air-14 最终 `/etc/default/grub` 第 10 行：
  ```
  GRUB_CMDLINE_LINUX_DEFAULT="quiet splash pcie_aspm=off acpi.ec_no_wakeup=1"
  ```
- **验证**：`cat /proc/cmdline` 应含两个参数。
- **仍偶发时**：彻底冷启动（关机 → 拔电源 → 长按电源键 20–30 秒 → 开机）；检查 BIOS 更新；必要时检查 M.2 网卡接触。本机无 Windows 双系统，不涉及 Windows 快速启动。

### 2.3 电池养护模式（IdeaPad）

- Lenovo IdeaPad 电池属性：`/sys/class/power_supply/BAT1/charge_types`（旧接口 `conservation_mode` 在内核 7.0 已弃用）。
- 设为 `Long_Life`（约 60% 停充）：`echo Long_Life | sudo tee /sys/class/power_supply/BAT1/charge_types`；`Standard` = 充到 100%。
- 脚本：`~/.local/bin/battery-mode`（`care | full | toggle | status`），桌面启动器：`~/.local/share/applications/battery-care.desktop`、`battery-full.desktop`。
- 建议：经常插电用 `Long_Life`；长途出行前切 `Standard`。
- 电池 vendor/model 显示乱码（`Sunwoda/0202`、`L20D3PF0` 的十六进制转义）是内核 `_STR` 转义问题，用户侧无解。

### 2.4 主机名改短

- `hostnamectl set-hostname Air-14`，并把 `/etc/hosts` 的 `127.0.1.1` 行同步改为 `Air-14`。

### 2.5 重启后无法进入桌面（触摸板 Xorg 配置笔误）✅ 已修复

- **现象**：2026-12-28 12:34 重启卡在字符界面；`lightdm.service` 反复 `Main process exited, code=exited, status=1/FAILURE`，随后 `Start request repeated too quickly` / `gpu-manager.service: start-limit-hit`，Xorg core dump。
- **根因**：`/var/log/lightdm/x-0.log`：
  ```
  Parse error on line 4 of section InputClass in file /etc/X11/xorg.conf.d/50-touchpad-scroll.conf
  Fatal server error:
  (EE) no screens found(EE)
  ```
  之前写触摸板滚动持久化配置时用了不存在的关键字 `MatchDeviceDriver "libinput"`，Xorg 解析失败 → 无显示服务 → 进不了桌面。与睡眠/GRUB 参数无关。
- **修复**：改成合法写法（`MatchDevicePath` + `Driver "libinput"`，见 1.5 的完整文件），12:41 lightdm 恢复，`xinput list-props` 确认 `Scrolling Pixel Distance = 22`（Default 也是 22）。
- **修复后复查睡眠**：`/proc/cmdline` 仍带 `pcie_aspm=off acpi.ec_no_wakeup=1`、`ec_no_wakeup=Y`；合盖 → suspend entry → 开盖唤醒正常（12:42 实测约 8 秒）。

### 2.6 Air-14 已有的其他系统配置（非本次修复，供迁移参考）

- `~/.zshrc` 的 TTY guard（非交互 shell 不加载 zle/插件）；zram-tools（zstd、50%、优先级 100）；`/etc/sysctl.d/99-ai-inotify.conf`（inotify + swappiness=20）；`/etc/ssh/sshd_config.d/99-keepalive.conf`；`~/.config/environment.d/10-local-path.conf`（PATH）；默认终端 Ghostty（`~/.config/xdg-terminals.list`、`X-Cinnamon-xdg-terminals.list`）；`~/.config/mimeapps.list`；`/etc/systemd/system/lightdm.service.d/10-wait-amdgpu.conf` + `/usr/local/sbin/wait-amdgpu-dri.sh`；`power-profile-auto.service` + `/etc/udev/rules.d/99-power-profile-auto.rules`；Clash Verge 自启与 `clash-verge-service.service`。
- 系统级触摸板滚动 22：`/etc/X11/xorg.conf.d/50-touchpad-scroll.conf`（见 1.5）。

### 2.7 USB-A 口无法从 U 盘启动（USB-C 口可以）⚠️ 固件层，待 BIOS 设置验证

- **现象**：两个 USB-A 口插启动 U 盘开机不能从 U 盘引导；USB-C 口插同一 U 盘可启动。
- **维修史提示（待核实）**：本机曾维修过一次**主板电源芯片**。若维修涉及 USB 5V 供电/EC 电路，理论上可能影响固件启动阶段 USB-A 的 VBUS 供电或枚举（USB-C 走 PD 控制器是另一条供电路径）。验证：关机/BIOS 阶段插 U 盘看指示灯是否亮；系统内确认两个 USB-A 供电和读写正常。若系统内 A 口正常，则硬件基本没问题，优先排查 BIOS 设置/固件端口策略。
- **定性**：引导发生在 BIOS/UEFI 固件阶段，与 Linux 内核、驱动、GRUB 参数无关。本机有两个 AMD xHCI 控制器 `04:00.3`（总线 1/2）与 `04:00.4`（总线 3/4），USB-C 还经过 EC/PD（`USBC000`）；可能是固件启动阶段只初始化部分端口、Fast Boot 跳过 USB-A 枚举、USB Boot / UEFI-Legacy 模式设置问题，或该机型固件只保证 USB-C 口可引导。
- **待验证步骤**（尚未改动任何配置）：
  1. F2 进 BIOS：`Fast Boot → Disabled`；`Configuration → USB → USB Boot → Enabled`；必要时临时关 Secure Boot；确认 Boot Mode（UEFI/Legacy）与 U 盘格式匹配。
  2. U 盘插 USB-A 口按 F12：菜单无 U 盘条目 → 固件未枚举该口；有条目但选后黑屏/回菜单 → 镜像/引导模式问题。
  3. 同一 U 盘分别插两个 A 口与 C 口对比；进系统后 `lsusb -t` 看各口挂在 `04:00.3` 还是 `04:00.4`。
  4. 关机 → 拔电源 → 长按电源键 20–30 秒冷启动后再试 F12。
  5. 关注 BIOS 更新（当前 `GECN39WW V1.23`，2024-10-30）。
- **当前结论**：先用 BIOS 设置排查；若 USB-A 插 U 盘时 F12 无条目且更新 BIOS 后依旧，则属固件启动端口限制，装系统/救援盘用 USB-C 口即可，不影响进系统后 USB-A 使用。
- **验证状态（2026-12-28 晚）**：4 项均尚未实测——系统内 USB-A 读写（还没测）、关机/BIOS 阶段 A 口供电（没注意/没测）、F12 启动菜单条目（还没试）、关 Fast Boot/开 USB Boot 后能否启动（还没改设置）。待实测后更新。

### 2.8 硬件体检结论（2026-12-28，只读检查，未改动配置）

总体：**未发现新的影响使用的软硬件不匹配问题**。

- **良性提示（无需处理）**：
  - `tpm_read_log_acpi: Failed to map ACPI memory` — fTPM 2.0 可用，仅启动事件日志映射失败；
  - `ccp ... unable to access the device: you might be running a broken BIOS.` — AMD CCP 加密协处理器受限，`tee enabled`/`psp enabled` 正常，日常无感；
  - `i2c i2c-3: SMBus Timeout!` — 探测空 SMBus port 0 超时一次；SPD 在 i2c-5 正常；
  - `i8042: PS/2 appears to have AUX port disabled` — 触摸板走 I2C-HID（SYNA2BA6），正常；
  - `nvme: missing or invalid SUBNQN field` / `using unchecked data buffer` — 三星 PM981a 固件常见提示；
  - 电池 vendor/model 十六进制乱码 — 内核 `_STR` 转义，仅显示问题；
  - `atkbd serio0: Disabling IRQ1 wakeup source to avoid platform firmware bug` — 内核 quirk，键盘不能唤醒睡眠（开盖/电源键/触摸板可唤醒）。
- **已确认正常**：amdgpu 无 error，CPU/GPU/ACPI 37–38°C、Wi-Fi 39°C、NVMe 25°C（无风扇转速项是该代 IdeaPad EC 不暴露 hwmon，非故障）；ALC257 + HDMI 声卡与 PipeWire sink/source 正常；Wi-Fi 连接且电源管理 off、蓝牙 powered、rfkill 未 block、摄像头 /dev/video0-3；屏幕与键盘背光、`power-profiles-daemon` 插电 performance（符合 `power-profile-auto`）；电池 Long_Life 生效、插电 55% pending-charge、健康度 84.2%（47.55/56.5 Wh）、82 次循环属正常衰减；睡眠重启后正常。
- **残留项**：`USBC000:00`（UCSI）无驱动绑定，EC 每次挂起发 0x21 UCSI 事件（合盖秒醒根源），现由 `acpi.ec_no_wakeup=1` 规避，关注 BIOS 更新（当前 `GECN39WW V1.23`，2024-10-30）；AX200 偶发不枚举由 `pcie_aspm=off` 缓解，若复发需彻底冷启动观察。

---

## 3. T460 专属配置

### 3.1 原有配置

原有用户级工具栈配置沿用 [工具与AI效率指南.md](../docs/工具与AI效率指南.md)、[快速上手-AI效率工作流.md](../docs/快速上手-AI效率工作流.md)（T460 基线）。

### 3.2 需要同步到 T460 的修复（与 Air-14 相同的 Cinnamon/Mint 冲突）

T460 同样运行 Linux Mint + Cinnamon + Ghostty，以下问题在 T460 上同样存在，应一并修复：

1. **Ctrl+Enter 全屏与 Claude Code 冲突**：Ghostty 默认 `ctrl+enter=toggle_fullscreen` 会拦截 Claude Code 的 Ctrl+Enter。在 T460 的 `~/.config/ghostty/config` 加：
   ```ini
   keybind = ctrl+enter=unbind
   keybind = f11=toggle_fullscreen
   ```
2. **分屏切换与 Cinnamon 工作区快捷键冲突**：Cinnamon 把 `Ctrl+Alt+方向键` 绑定到切换工作区，Ghostty 默认的 `goto_split` 收不到。在 T460 的 `~/.config/ghostty/config` 改绑：
   ```ini
   keybind = ctrl+alt+arrow_left=unbind
   keybind = ctrl+alt+arrow_right=unbind
   keybind = ctrl+alt+arrow_up=unbind
   keybind = ctrl+alt+arrow_down=unbind
   keybind = super+ctrl+arrow_left=goto_split:left
   keybind = super+ctrl+arrow_right=goto_split:right
   keybind = super+ctrl+arrow_up=goto_split:up
   keybind = super+ctrl+arrow_down=goto_split:down
   ```
3. **触摸板滚动（Ghostty 内）**：检查 `mouse-scroll-multiplier`，过快就调小 `precision`（默认 1，例如 `precision:1,discrete:3`）。
4. 改完在 Ghostty 里 `Ctrl+Shift+,` 重载，并用 `ghostty +validate-config` 校验。

> 通用写法见 1.4；1.3 的 zsh-autocomplete 段错误修复若 T460 的 `~/.zshrc` 里有 `%F{yellow}%d%f` 的 descriptions format，也同样要改。
> 1.5 的触摸板滚动值按 T460 触摸板实际手感调整（设备名/属性 id 与 Air-14 不同，别照抄 `xinput` 的数字）；T460 不涉及 Air-14 的 `acpi.ec_no_wakeup=1`、`pcie_aspm=off`、IdeaPad 电池 `charge_types` 等硬件专属项。

- T460 其他专属硬件修复：待补充。

---

## 4. 新机器/迁移注意事项

1. 先套用「1. 共同配置」；硬件相关项（GRUB 内核参数、电池模式、触摸板 Xorg 配置）按机器单独评估，不要跨机器复制 `/etc` 里的硬件配置。
2. 写 `/etc/X11/xorg.conf.d/50-touchpad-scroll.conf` 前备份；写错会导致进不了桌面，tty 下看 `/var/log/lightdm/x-0.log` 的 `Parse error` 定位并修正。
3. 改完 GRUB 参数务必 `sudo update-grub`，重启后用 `cat /proc/cmdline` 验证。
4. `acpi.ec_no_wakeup=1` 是 Air-14 特有 EC 行为的解法；其他机器若无「挂起后 0.1 秒被唤醒」，不要默认添加。
