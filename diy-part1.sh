#!/bin/bash
#
# File name: diy-part1.sh
# Description: OpenWrt DIY script part 1 (Before Update feeds)
#

# 确保 helloworld (SSR Plus+ / ChinaDNS-NG) 源已启用，避免重复追加导致 feeds update 冲突
if grep -q '^#src-git helloworld' feeds.conf.default; then
  sed -i 's/^#\(.*helloworld\)/\1/' feeds.conf.default
elif ! grep -q '^src-git helloworld' feeds.conf.default; then
  echo 'src-git helloworld https://github.com/fw876/helloworld.git' >> feeds.conf.default
fi
