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

# ---- 添加 Cudy TR3000 (U-Boot mod) 设备定义 ----
# 目标：与 Lede 的 cudy_tr3000-mod 固件同布局（UBI 0x5c0000 + 0x7000000、
# sysupgrade-tar、kernel/rootfs 卷），使本机可以直接从 Lede mod 固件 sysupgrade。
PATCH_FILE="$GITHUB_WORKSPACE/patches/0001-mediatek-add-cudy-tr3000-mod.patch"
if [ -f "$PATCH_FILE" ]; then
    echo "[diy-part2] applying Cudy TR3000 U-Boot mod patch"
    patch -p1 --forward --batch < "$PATCH_FILE" || true
    if [ ! -f target/linux/mediatek/dts/mt7981b-cudy-tr3000-mod.dts ]; then
        echo "[diy-part2] ERROR: Cudy TR3000 mod patch was not applied"
        exit 1
    fi
    grep -q '^define Device/cudy_tr3000-mod' target/linux/mediatek/image/filogic.mk || {
        echo "[diy-part2] ERROR: Device/cudy_tr3000-mod definition missing"
        exit 1
    }
    for f in \
        target/linux/mediatek/filogic/base-files/etc/board.d/02_network \
        target/linux/mediatek/filogic/base-files/etc/hotplug.d/ieee80211/11_fix_wifi_mac \
        target/linux/mediatek/base-files/lib/preinit/05_set_preinit_iface; do
        grep -q 'cudy,tr3000-mod' "$f" || {
            echo "[diy-part2] ERROR: cudy,tr3000-mod missing in $f"
            exit 1
        }
    done
    if find . -name '*.rej' -print -quit | grep -q .; then
        echo "[diy-part2] ERROR: patch left .rej files"
        exit 1
    fi
else
    echo "[diy-part2] ERROR: patch not found: $PATCH_FILE"
    exit 1
fi
