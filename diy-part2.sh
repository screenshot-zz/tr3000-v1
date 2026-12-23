#!/bin/bash
#
# https://github.com/P3TERX/Actions-OpenWrt
# File name: diy-part2.sh
# Description: OpenWrt DIY script part 2 (After Update feeds)
#
# Copyright (c) 2019-2024 P3TERX <https://p3terx.com>
#
# This is free software, licensed under the MIT License.
# See /LICENSE for more information.
#

# Modify default IP
#sed -i 's/192.168.1.1/192.168.50.5/g' package/base-files/files/bin/config_generate

# Modify default theme
#sed -i 's/luci-theme-bootstrap/luci-theme-argon/g' feeds/luci/collections/luci/Makefile

# Modify hostname
#sed -i 's/OpenWrt/P3TERX-Router/g' package/base-files/files/bin/config_generate

# ---- 强制 host 编译使用 Clang 18（解决 gn 的 -std=c++23 报错）----
if [ -x /usr/bin/clang-18 ] && [ -x /usr/bin/clang++-18 ]; then
    sudo update-alternatives --install /usr/bin/clang   clang   /usr/bin/clang-18   100 || true
    sudo update-alternatives --install /usr/bin/clang++ clang++ /usr/bin/clang++-18 100 || true
    echo "[diy-part2] clang/clang++ switched to v18"
else
    echo "[diy-part2] clang-18 not found, fallback to system default"
fi

# 同时写入后续 step 的环境变量（保险）
if [ -n "$GITHUB_ENV" ]; then
    echo "HOSTCC=/usr/bin/clang-18"  >> "$GITHUB_ENV"
    echo "HOSTCXX=/usr/bin/clang++-18" >> "$GITHUB_ENV"
fi

# 修复 Rust 编译失败：强制关闭 download-ci-llvm
sed -i 's/$(TARGET_CONFIGURE_ARGS)/--set llvm.download-ci-llvm=false \\\n\t$(TARGET_CONFIGURE_ARGS)/' feeds/packages/lang/rust/Makefile
