# 本机配置修复记录（Linux Mint 22.3，小新 Air 14+ ACN 2021）

> 硬件：AMD Ryzen 5 5600U / Cezanne iGPU / 13 GiB / NVMe / Intel AX200 Wi-Fi / IdeaPad 电池 BAT1
> 系统：Linux Mint 22.3，内核 7.0.0-56-generic，Cinnamon (X11)，Ghostty + zsh
> 记录时间：2026-12-27 晚 ～ 2026-12-28 中午
> 说明：这是 **Air-14 的本机原始修复记录**（来自 `~/Documents/本机配置修复记录.md`）。两台机器（T460 / Air-14）的「共同配置 vs 各机器专属」总览见 [多机配置与修复记录.md](../README.md)；操作教程见 [双AI协作-写与审-上手指南.md](../../docs/双AI协作-写与审-上手指南.md)。

---

## 2026-12-28（今天）

### 1. 合盖不休眠 / 挂起后 0.1 秒立刻被唤醒 ✅ 已修复

**现象**：合盖后屏幕亮着（或锁屏后又回到锁屏界面），系统没进入省电；不合盖跑 `systemctl suspend` 也 0.5 秒内亮屏回来，需重新登录。

**排查**：
- `systemd-logind` 明确收到 `Lid closed.` 并触发 suspend，不是合盖检测问题；
- 内核日志显示进入 `s2idle` 后马上 `PM: Triggering wakeup from IRQ 9 / IRQ 7` → `ACPI: EC: ACPI EC GPE status set`；
- 打开 EC 动态调试后看到唤醒前 EC 查询码为 `0x21`；反编译 DSDT/SSDT 确认 `_Q21` → `UCEV` → 给 `UBTC`（HID `USBC000`，USB Type-C）发 `"UCSI event"` 通知；
- 与触摸板/传感器唤醒、AC 电源插拔均无关（禁用触摸板+ITE8353 唤醒、拔电源后依旧会被 0x21 唤醒）。

**根因**：EC 固件在每次进入挂起瞬间上报一次 USB Type-C（UCSI）事件，其 ACPI GPE 把 s2idle 立刻打断；且本机 `USBC000:00` 未绑定驱动，该事件无人消费。

**修复**：GRUB 加内核参数 `acpi.ec_no_wakeup=1`（让 EC GPE 不再作为唤醒源）。

- `/etc/default/grub` 第 10 行：
  ```
  GRUB_CMDLINE_LINUX_DEFAULT="quiet splash pcie_aspm=off acpi.ec_no_wakeup=1"
  ```
- 已执行 `update-grub`（备份：`/etc/default/grub.bak-pcie-aspm`）
- 当前会话已通过 `/sys/module/acpi/parameters/ec_no_wakeup=Y` 立即生效；12:37 重启后确认已由 GRUB 参数持久化（`/proc/cmdline` 含 `acpi.ec_no_wakeup=1`）
- 验证：12:28 合盖 → 挂起 26.7 秒无日志 → 开盖 0.1 秒内恢复；重启后 12:42 再测合盖睡眠约 8 秒也正常；开盖唤醒正常（走 GPIO，不依赖 EC GPE）

**副作用 / 备注**：开盖唤醒仍正常；如哪天想恢复 EC 唤醒（宁可被惊醒），删掉 `acpi.ec_no_wakeup=1` 后 `sudo update-grub`。排查用的触摸板/ITE 唤醒开关、`pm_debug_messages`、EC/button 动态调试均已恢复关闭。

### 2. Wi-Fi 偶发检测不到硬件 ✅ 已加缓解参数

**现象**：有时开机有 `wlp1s0`，有时完全没有，`lspci` 看不到 AX200。

**排查**：正常启动时 AX200（`8086:2723`）挂在 PCIe 根端口 `0000:00:02.2`（总线 01）；今天 10:26/10:29/10:37/10:56/10:57 五次启动连 `00:02.2` 根端口都不在 PCI 枚举里，内核完全没见到设备，不是 `iwlwifi` 驱动/固件问题。

**修复**：GRUB 加 `pcie_aspm=off`（关闭 PCIe ASPM，缓解链路训练偶发失败）。

- 同上 `/etc/default/grub` 第 10 行，已 `update-grub`
- 12:37 重启后确认：`/proc/cmdline` 已含 `pcie_aspm=off`（`cat /proc/cmdline | grep pcie_aspm`）
- 如仍偶发：做彻底冷启动（关机 → 拔电源 → 长按电源键 20–30 秒 → 开机）；或检查 BIOS 更新 / M.2 网卡接触

### 3. Ghostty 分屏切换快捷键与 Cinnamon 冲突 ✅ 已修复

- 原因：Cinnamon 把 `Ctrl+Alt+方向键` 绑定到切换工作区（`switch-to-workspace-*`），X11 下 Muffin 全局抓键，Ghostty 默认的 `goto_split` 收不到。
- 修改 `~/.config/ghostty/config`：解绑 `ctrl+alt+arrow_*`，改绑 `super+ctrl+arrow_left/right/up/down = goto_split:*`（与 `super+ctrl+shift+方向键` 调大小一致）。
- 生效：Ghostty 内 `Ctrl+Shift+,` 重载配置。`ghostty +validate-config` 通过。

### 4. Ghostty 触摸板滚动过快 ✅ 已调整

- `~/.config/ghostty/config`：`mouse-scroll-multiplier = precision:2,discrete:3` → `precision:1,discrete:3`（precision 是触摸板，discrete 是滚轮；还嫌快改成 0.5）。

### 5. 系统级触摸板滚动速度 ✅ 已持久化

- libinput `Scrolling Pixel Distance` 默认 15 偏快；调到 **22**（值越大越慢：15 快 / 30 慢）。
- 持久化配置 `/etc/X11/xorg.conf.d/50-touchpad-scroll.conf`（重启/重新登录后生效；**必须带 `Driver "libinput"`，否则 lightdm/Xorg 起不来**）：
  ```
  Section "InputClass"
      Identifier "libinput touchpad scroll speed"
      MatchIsTouchpad "on"
      MatchDevicePath "/dev/input/event*"
      Driver "libinput"
      Option "ScrollPixelDistance" "22"
  EndSection
  ```
- 当前会话也已通过 `xinput set-prop 9 339 22` 立即生效。
- 嫌快改大、嫌慢改小，改完文件重新登录即可；临时测试可用 `xinput set-prop 9 339 <数值>`。

### 6. Git 身份与全局忽略 ✅ 已配置

- `git config --global user.name "chenyuyou"`、`user.email "chenyuyou@126.com"`（之前为空，`git commit` 会失败）。
- `~/.config/git/ignore` 写入 `.review/`（AI 审稿报告目录不被 `git status` 跟踪）。

### 7. 双 AI 协作教程与仓库

- 新建文档：`~/Documents/双AI协作-写与审-上手指南.md`（agy 写 + codex-review 审的逐步操作与原理）。
- 克隆仓库：`~/parallel-ai-dev-workflow`（昨日 23:28），到 `cd ~/parallel-ai-dev-workflow`。
- 已把两份文档（`多机配置与修复记录.md`、`双AI协作-写与审-上手指南.md`）同步进仓库并推送 `origin/main`（`a14dc78`、`b779a33`）；`多机配置与修复记录.md` 按「共同配置 / Air-14 专属 / T460 专属」组织，T460 一节列出需同样修复的 Ghostty Ctrl+Enter 全屏冲突与 Ctrl+Alt+方向键（Cinnamon 切工作区）冲突，并注明勿照搬 Air-14 的 `acpi.ec_no_wakeup=1`、`pcie_aspm=off`、IdeaPad 电池等硬件专属项；README、CHANGELOG 已同步。

### 8. 主机名改短 ✅ 已修改

- 原主机名 `cyy-Lenovo-XiaoXinAir-14-ACN-2021` → 新主机名 **`Air-14`**。
- 命令：`hostnamectl set-hostname Air-14`；同时把 `/etc/hosts` 的 `127.0.1.1` 行同步改为 `Air-14`。
- 新开的终端/标签页提示符即显示新名字；已开着的旧窗口可能仍显示旧名。
- 以后想再改：`sudo hostnamectl set-hostname 新名字`，并同步修改 `/etc/hosts` 的 `127.0.1.1` 行。

### 9. 重启后无法进入桌面（触摸板 Xorg 配置笔误）✅ 已修复

**现象**：12:34 重启后卡在字符界面，看不到登录界面；`lightdm.service` 反复 `Main process exited, code=exited, status=1/FAILURE`，随即 `Start request repeated too quickly` / `gpu-manager.service: start-limit-hit`，Xorg 进程 core dump。

**排查**：`/var/log/lightdm/x-0.log` 中明确报错：

```
Parse error on line 4 of section InputClass in file /etc/X11/xorg.conf.d/50-touchpad-scroll.conf
Fatal server error:
(EE) no screens found(EE)
```

原因是写入的触摸板滚动持久化配置里用了不存在的关键字 `MatchDeviceDriver "libinput"`（Xorg InputClass 没有这个字段），Xorg 解析配置失败无法启动 → 没有显示服务 → 进不了桌面。与睡眠/GRUB 参数无关。

**修复**：把 `/etc/X11/xorg.conf.d/50-touchpad-scroll.conf` 第 4 行改成合法写法：

```
Section "InputClass"
    Identifier "libinput touchpad scroll speed"
    MatchIsTouchpad "on"
    MatchDevicePath "/dev/input/event*"
    Driver "libinput"
    Option "ScrollPixelDistance" "22"
EndSection
```

12:41 重新加载后 lightdm 正常启动，进入桌面；`xinput list-props` 确认 `Scrolling Pixel Distance = 22`（Default 也是 22，说明配置被正确加载）。

**修复后确认睡眠未受影响**：`/proc/cmdline` 仍带 `pcie_aspm=off acpi.ec_no_wakeup=1`，`ec_no_wakeup=Y`；12:42:37 合盖 → 12:42:41 suspend entry → 12:42:49 开盖唤醒，睡眠正常。

### 10. USB-A 口无法从 U 盘启动（USB-C 口可以）⚠️ 固件层问题，待 BIOS 设置验证

**现象**：两个 USB-A 口插启动 U 盘开机不能从 U 盘引导；USB-C 口插同一个 U 盘可以启动。

**维修史提示（待核实）**：这台笔记本曾维修过一次**主板电源芯片**。如果当时维修涉及 USB 5V 供电/EC 相关电路，理论上可能影响固件启动阶段 USB-A 口的 VBUS 供电或枚举（USB-C 走 PD 控制器是另一条供电路径）。判断方法：关机/BIOS 阶段插 U 盘看 U 盘指示灯是否亮；在系统里确认两个 USB-A 口供电与读写都正常。若系统内 USB-A 正常，硬件基本没问题，仍优先排查 BIOS 设置/固件端口策略。

**分析**（开机引导发生在 BIOS/UEFI 固件阶段，与 Linux 内核、驱动、GRUB 参数无关）：
- 本机有两个 AMD xHCI 控制器：`04:00.3`（总线 1/2）与 `04:00.4`（总线 3/4）；USB-C 还经过 EC/PD 控制器（`USBC000`，即前述 UCSI 设备）。
- 可能是固件启动阶段只初始化了部分控制器/端口，或 Fast Boot 跳过/缩短了 USB-A 口枚举，或 BIOS 的 USB Boot / UEFI-Legacy 模式设置问题；也可能是该机型固件只保证 USB-C 口可引导。
- 当时未在系统里看到相关报错（系统启动后 Linux 的 `xhci_hcd` 正常接管两个控制器）。

**待验证的排查步骤**（尚未改动任何配置）：
1. 开机按 F2 进 BIOS：**Fast Boot → Disabled**；`Configuration → USB → USB Boot → Enabled`；仅当 U 盘为非签名/旧格式时临时关 Secure Boot；确认 Boot Mode（UEFI/Legacy）与 U 盘分区格式匹配。
2. U 盘插 USB-A 口重启按 **F12** 看启动菜单：完全没有 U 盘条目 → 固件阶段未枚举该端口；有条目但选择后黑屏/回菜单 → 镜像、引导模式或 Secure Boot 问题。
3. 同一 U 盘分别插两个 A 口和 C 口对比；进系统后 `lsusb -t` 看不同口分别挂在 `04:00.3` 还是 `04:00.4`。
4. 关机 → 拔电源 → 长按电源键 20–30 秒冷启动后再试 F12，排除控制器残留状态。
5. 可关注联想 BIOS 更新（当前 `GECN39WW V1.23`，2024-10-30）。

**当前结论**：优先按 1–2 步改 BIOS 设置验证；若仍不行、且 F12 在 USB-A 下无任何条目，则属该机型固件对启动端口的限制，装系统/救援盘直接用 USB-C 口即可，不影响进系统后 USB-A 口正常使用。

**验证状态（2026-12-28 晚）**：以上 4 项均**尚未实测**——
- 系统内两个 USB-A 口读写 U 盘：还没测；
- 关机/BIOS 阶段 A 口插 U 盘是否供电（指示灯）：没注意/没测；
- 插 USB-A 开机 F12 是否出现 U 盘条目：还没试；
- 关闭 Fast Boot / 开启 USB Boot 后能否启动：还没改设置。
待实测后按结果更新本节（若 A 口在系统内读写正常，则硬件基本排除，重点转向 BIOS 设置/固件启动端口策略）。

### 11. 硬件体检结论（2026-12-28，只读检查、未改动配置）

总体：**未发现新的影响使用的软硬件不匹配问题**；以下为检查结果备查。

**良性固件/内核提示（无需处理）**：
- `tpm tpm0: tpm_read_log_acpi: Failed to map ACPI memory`：fTPM 2.0 可用，仅 ACPI 启动事件日志映射失败；
- `ccp 0000:04:00.2: ccp: unable to access the device: you might be running a broken BIOS.`：AMD CCP 加密协处理器访问受限，随后 `tee enabled` / `psp enabled` 正常，日常无感；
- `i2c i2c-3: SMBus Timeout!`：启动时 i2c-piix4 探测空 SMBus port 0 超时一次；SPD EEPROM 在 port 1（i2c-5）正常加载；
- `i8042: PNP: PS/2 appears to have AUX port disabled`：触摸板走 I2C-HID（SYNA2BA6），PS/2 AUX 关闭属正常；
- `nvme nvme0: missing or invalid SUBNQN field` / `using unchecked data buffer`：三星 PM981a 固件常见提示；
- 电池 vendor/model 十六进制乱码：内核 `_STR` 转义打印问题，仅显示；
- `atkbd serio0: Disabling IRQ1 wakeup source to avoid platform firmware bug`：内核 quirk，后果是键盘不能唤醒睡眠（开盖/电源键/触摸板可唤醒）；
- `ACPI: [Firmware Bug]: BIOS _OSI(Linux) query ignored`、ECAM 部分覆盖：常见固件提示。

**已确认正常的硬件**：
- GPU/散热：amdgpu 无 error；CPU/GPU/ACPI 约 37–38°C、Wi-Fi 39°C、NVMe 25°C；`sensors` 无风扇转速项是该代 IdeaPad EC 不暴露 hwmon，不是故障；
- 音频：ALC257（card 1，模拟扬声器/耳机/麦克风）+ HDMI（card 0）；PipeWire sink/source 正常；
- 无线：Wi-Fi 已连、电源管理 off；蓝牙 powered、rfkill 均未 block；摄像头 `/dev/video0-3` 存在；
- 背光：屏幕亮度（amdgpu_bl1）可调、键盘背光 1/2 档可用；`power-profiles-daemon` 在插电时为 `performance`（符合 `power-profile-auto`）；
- 电池：养护模式生效，当前插电 55% `pending-charge`；健康度 84.2%（47.55/56.5 Wh）、82 次循环，属正常衰减；
- 睡眠：`acpi.ec_no_wakeup=1` 已重启生效，合盖/开盖唤醒正常。

**残留项**：
- `USBC000:00`（UCSI）无驱动绑定，EC 每次挂起瞬间发 0x21 UCSI 事件——是合盖秒醒的根源，现由 `acpi.ec_no_wakeup=1` 规避；关注 BIOS 更新（当前 `GECN39WW V1.23`，2024-10-30）；
- AX200 Wi-Fi 偶发不枚举已由 `pcie_aspm=off` 缓解，若再遇 Wi-Fi 消失需彻底冷启动并留意是否复发。

---

## 2026-12-27（昨晚）

- **电池养护模式**：`/sys/class/power_supply/BAT1/charge_types` 设为 `Long_Life`（约 60% 停充）；新建 `~/.local/bin/battery-mode`（`care|full|toggle|status`）及两个 `.desktop` 启动器（`~/.local/share/applications/battery-care.desktop`、`battery-full.desktop`）。
- **zsh 段错误**：`zstyle ':completion:*:descriptions' format '%F{yellow}%d%f'` 在 zsh-autocomplete 异步补全下触发 zsh 5.9 段错误（core dump），改为 `$'%{\e[33m%}%d%{\e[0m%}'`。
- **Zellij 布局**：安装 `zai.kdl` / `ai-pair.kdl` 到 `~/.config/zellij/layouts/`。
- **其他既有配置**（你昨晚自行完成的）：zshrc TTY guard、zram-tools、sysctl inotify/swappiness、sshd keepalive、`environment.d` PATH、默认终端 Ghostty、mimeapps、Wait-amdgpu lightdm drop-in、Clash Verge 自启等。

---

## 当前生效状态速查

| 项目 | 状态 |
|---|---|
| `/etc/default/grub` 内核参数 | `quiet splash pcie_aspm=off acpi.ec_no_wakeup=1`（12:37 重启后已在 `/proc/cmdline` 生效） |
| 合盖睡眠 | 正常（开盖唤醒正常） |
| 触摸板滚动 | Ghostty 内 1 倍速；系统级 libinput 22（已写入 `/etc/X11/xorg.conf.d/50-touchpad-scroll.conf` 持久化） |
| Ghostty 分屏焦点 | `Super+Ctrl+方向键` |
| Git 身份 | `chenyuyou` / `chenyuyou@126.com` |
| 电池 | `Long_Life`（~60%） |
| 主机名 | `Air-14` |
