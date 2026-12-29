# OpenWrt / iStoreOS 软路由（OpenClash 多机绕过方案）

> 场景：路由器运行 **OpenClash（`fake-ip-tun` 模式）**，局域网内部分主力机（如 MacBook Air、Air-14）自身运行本地代理（Clash Verge / Mihomo TUN 等）。
> 目标：让这些设备**彻底绕过路由器 OpenClash**，避免双重代理路由和路由器 Fake-IP DNS 污染。

## 为什么必须「三层同时配置」？

仅把设备加入 OpenClash 黑名单不够——在 `fake-ip-tun` 模式下，如果客户端仍通过 DHCP 获取路由器作为 DNS，就会拿到路由器的 `198.18.x.x` 假 IP，绕过路由器 TUN 后直连反而断网。必须做到：

1. **DHCP 静态租约 + 直连 DNS 标签（`/etc/config/dhcp`）**：通过 `dhcp_option 6` 下发公共直连 DNS；
2. **OpenClash 黑名单双保险（`/etc/config/openclash`）**：同时登记 IP 与 MAC（`lan_ac_mode='0'`，黑名单模式）；
3. **客户端刷新 DHCP 租约**：重连 Wi-Fi/网口获取新下发的直连 DNS。

## 脱敏配置模板（OpenWrt UCI）

```sh
# 1. 定义可复用的直连 DNS 标签（只需建一次）
uci set dhcp.bypass_oc=tag
uci add_list dhcp.bypass_oc.dhcp_option='6,223.5.5.5,119.29.29.29'

# 2. 为需要绕过的设备添加静态绑定并挂上 bypass_oc 标签（替换占位符）
uci set dhcp.<host_id>=host
uci set dhcp.<host_id>.name='<HostName>'
uci add_list dhcp.<host_id>.mac='<AA:BB:CC:DD:EE:FF>'
uci set dhcp.<host_id>.ip='<192.168.x.y>'
uci set dhcp.<host_id>.leasetime='infinite'
uci set dhcp.<host_id>.tag='bypass_oc'
uci commit dhcp
/etc/init.d/dnsmasq reload

# 3. 加入 OpenClash 黑名单（IP + MAC 双保险）并重启生效
uci set openclash.config.lan_ac_mode='0'
uci add_list openclash.config.lan_ac_black_ips='<192.168.x.y>'
uci add_list openclash.config.lan_ac_black_macs='<AA:BB:CC:DD:EE:FF>'
uci commit openclash
/etc/init.d/openclash restart
```

## 验收命令

- **路由器端**：`nft list ruleset | grep -A 4 -E "set lan_ac_black_(ips|macs)"` 确认目标 IP/MAC 已进入集合，且 `openclash_mangle` 链命中放行计数增长。
- **客户端（Linux）**：断开重连 Wi-Fi 后运行 `resolvectl status`，确认 `DNS Servers` 已变为 `223.5.5.5` / `119.29.29.29` 而非路由器网关 IP。
