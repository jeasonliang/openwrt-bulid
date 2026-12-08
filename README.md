# JDCloud AX1800 Pro (128G / RE-SS-01) Lean LEDE 云编译仓库

基于 [coolsnowwolf/lede](https://github.com/coolsnowwolf/lede) (`master`)，通过 GitHub Actions 自动编译 **京东云无线宝 AX1800 Pro（亚瑟，128G，`jdcloud_re-ss-01`）** 固件。

## 固件主要特性

- **目标设备**：`qualcommax / ipq60xx / jdcloud_re-ss-01`（默认集成高通 NSS 硬件转发与 `ath11k` Wi-Fi 驱动）
- **默认后台地址**：`http://192.168.0.1`（默认用户名 `root`，默认密码 `password`）
- **默认主题**：Argon（含 `luci-app-argon-config`）
- **集成功能**：
  - **代理与防 DNS 泄漏**：SSR Plus+（含 **ChinaDNS-NG**、MosDNS、DNS2SOCKS、Xray、Shadowsocks-Rust、Trojan、Hysteria）
  - **远程组网**：Tailscale（`tailscale` + `luci-app-tailscale-community`）
  - **容器服务**：Docker + `docker-compose` + LuCI Dockerman
  - **文件共享**：Samba4
  - **基础工具**：DDNS（含阿里云 / DNSPod）、UPnP、网络唤醒（WOL）、定时重启、DiskMan 磁盘管理、TTYD 终端
  - **128G eMMC & USB 支持**：`block-mount`、`automount`、`ext4`/`f2fs`/`exfat`/`ntfs3`/`vfat`、`parted`/`cfdisk`/`resize2fs`、`kmod-usb-storage-uas`

## 如何触发云端编译

1. 进入仓库 **Actions** 页面，选择 **OpenWrt Builder**。
2. 点击 **Run workflow**。
3. 在 `kernel_size` 选项中选择：
   - **`6144k`（默认，匹配实测路由器）**：适配当前路由器实测 `0:HLOS = 6MB` 分区表的 `factory.bin`；
   - **`12288k`**：仅用于 `0:HLOS = 12MB` 大分区 U-Boot 的 `factory.bin`。
   > **提示**：如果你是在**现有 OpenWrt 后台**通过 `sysupgrade.bin` 升级，系统会按 GPT 分区名直接写入 `0:HLOS` 和 `rootfs`，两种选项产出的 `sysupgrade.bin` 均可正常刷入。
4. 编译完成后在 **Releases** 或 **Artifacts** 中下载固件。

## 在现有 OpenWrt 路由器上查看 U-Boot 与分区表

SSH 登录当前路由器后执行以下命令（纯只读查询）：

```sh
# 查看 eMMC GPT 分区表（重点关注 0:HLOS 内核区大小与 rootfs 大小）
for p in /sys/block/mmcblk0/mmcblk0p*; do
  name=$(grep '^PARTNAME=' "$p/uevent" | cut -d= -f2)
  sectors=$(cat "$p/size")
  mb=$((sectors / 2048))
  printf "%-12s %-20s %6d MB\n" "$(basename "$p")" "$name" "$mb"
done

# 查看 U-Boot (0:APPSBL) 版本信息
part=$(grep -l 'PARTNAME=0:APPSBL$' /sys/block/mmcblk0/mmcblk0p*/uevent | sed 's#.*/\(mmcblk0p[0-9]*\)/.*#\1#')
[ -n "$part" ] && strings "/dev/$part" | grep -iE 'U-Boot 20|coolsnowwolf|lean|jdcloud|ipq60|12m|6m' | head -n 20
```

## SSR Plus+ 防 DNS 泄漏推荐设置

刷入固件后，进入 **服务 → ShadowSocksR Plus+ → 客户端**：

1. **运行模式**：按需选择 `GFW 列表模式` 或 `绕过中国大陆 IP 模式`。
2. **DNS 解析方式**：选择 **使用 ChinaDNS-NG 查询**（或 **使用 MosDNS 查询**）。
3. **ChinaDNS-NG 建议配置**：
   - 国内上游 DNS：填写运营商 DNS 或 `223.5.5.5` / `119.29.29.29`
   - 可信（国外）上游 DNS：走代理转发（默认由 SSR Plus+ 本地端口转发至 `8.8.8.8:53` / `1.1.1.1:53`）
   - 勾选 **仅使用本地 DNS / 强制 DNS 重定向**（避免局域网设备自带 DNS 绕过路由器）
4. 在 **网络 → DHCP/DNS** 中确认不要在转发器里额外填境外明文 DNS，测试可用 `ipleak.net` 或 `browserleaks.com/dns` 验证无国内 DNS 解析境外域名泄漏。

## 128G eMMC 空间与 Docker / Samba4 建议

- 在 **系统 → 磁盘管理（DiskMan）** 查看 `/dev/mmcblk0` 剩余未分配或大空间数据分区（如 `storage` / 末尾大分区），格式化为 `ext4` 并通过 **系统 → 挂载点** 挂载到例如 `/mnt/mmcblk0p27`。
- 在 **Docker → 配置** 中将 **Docker 根目录** 指向该 128G 分区（如 `/mnt/mmcblk0p27/docker`），并将 Samba4 共享目录也放在该分区下，避免占满 `overlay` 空间。
