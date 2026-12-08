#!/bin/bash
#
# File name: diy-part2.sh
# Description: OpenWrt DIY script part 2 (After Update feeds)
#

# 1. 修改默认后台管理 IP 为 192.168.0.1
sed -i 's/192.168.1.1/192.168.0.1/g' package/base-files/files/bin/config_generate

# 2. 修改默认主机名
sed -i 's/LEDE/JDCloud-AX1800Pro/g' package/base-files/files/bin/config_generate
sed -i 's/OpenWrt/JDCloud-AX1800Pro/g' package/base-files/files/bin/config_generate

# 3. 设置 Argon 为默认主题（兼容 openwrt-25.12 luci-light 及旧版 luci）
for mk in feeds/luci/collections/luci-light/Makefile feeds/luci/collections/luci/Makefile; do
  [ -f "$mk" ] && sed -i 's/luci-theme-bootstrap/luci-theme-argon/g' "$mk"
done

mkdir -p package/base-files/files/etc/uci-defaults
cat <<'EOF' > package/base-files/files/etc/uci-defaults/99-custom-theme
#!/bin/sh
uci set luci.main.mediaurlbase='/luci-static/argon'
uci commit luci
exit 0
EOF
chmod +x package/base-files/files/etc/uci-defaults/99-custom-theme

# 4. 修复上游下载源超时/假死问题，并强制全部包使用 aria2c 多线程下载
# 4.1 替换 tools/mkimage 中超时的 mirror.cyberbits.eu 与 ftp://ftp.denx.de 死链
if [ -f "tools/mkimage/Makefile" ]; then
  sed -i 's#https://mirror.cyberbits.eu/u-boot#https://sources.openwrt.org#g' tools/mkimage/Makefile
  sed -i 's#ftp://ftp.denx.de/pub/u-boot##g' tools/mkimage/Makefile
fi
# 4.2 强制 include/download.mk 导出 DOWNLOAD_TOOL_CUSTOM=aria2c（否则会被 CONFIG_DOWNLOAD_TOOL_CUSTOM 清空）
if [ -f "include/download.mk" ]; then
  sed -i 's/^export DOWNLOAD_TOOL_CUSTOM:=.*/export DOWNLOAD_TOOL_CUSTOM:=aria2c/' include/download.mk
fi
# 4.3 给 scripts/download.pl 的 curl 也保留低速断开保护作为兜底
if [ -f "scripts/download.pl" ]; then
  sed -i 's/curl -f --connect-timeout 20 --retry 5 --location/curl -f --connect-timeout 15 --speed-limit 1024 --speed-time 45 --retry 2 --location/g' scripts/download.pl
fi

# 5. 按需适配 12M 内核大分区 U-Boot 的 factory.bin 偏移（KERNEL_SIZE_K=12288k 时生效）
# 注：OpenWrt Web 后台升级使用的 sysupgrade.bin 按 GPT 分区名 0:HLOS / rootfs 写入，不受此值影响
KERNEL_SIZE_K="${KERNEL_SIZE_K:-6144k}"
IPQ60XX_MK="target/linux/qualcommax/image/ipq60xx.mk"
if [ "$KERNEL_SIZE_K" = "12288k" ] && [ -f "$IPQ60XX_MK" ]; then
  echo "[diy-part2] Adjusting EmmcImage & jdcloud_re-ss-01 KERNEL_SIZE to 12288k for 12M U-Boot GPT"
  sed -i 's/pad-to 6144k/pad-to 12288k/g' "$IPQ60XX_MK"
  sed -i '/define Device\/jdcloud_re-ss-01/,/endef/ s/KERNEL_SIZE := 6144k/KERNEL_SIZE := 12288k/' "$IPQ60XX_MK"
fi
