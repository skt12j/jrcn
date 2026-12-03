#!/bin/sh
set -e

API_BASE="https://jrcn-pw.duckdns.org"
INSTALL_TOKEN="a5bfe91efc6bbdec5848070229f8d8dd"

if [ ! -f /etc/openwrt_release ]; then
    echo "Unsupported OS. OpenWrt or ImmortalWrt required."
    exit 1
fi

OS_ID=$(grep -iE '^DISTRIB_ID=' /etc/openwrt_release | cut -d"'" -f2 | cut -d'"' -f2 | tr 'A-Z' 'a-z')
[ -z "$OS_ID" ] && OS_ID="openwrt"

RAW_MAC=$(cat /sys/class/net/eth0/address 2>/dev/null | tr -d ': \n\r' | tr 'a-z' 'A-Z')
[ -z "$RAW_MAC" ] && RAW_MAC=$(cat /sys/class/net/br-lan/address 2>/dev/null | tr -d ': \n\r' | tr 'a-z' 'A-Z')
BOARD=$(cat /tmp/sysinfo/board_name 2>/dev/null | tr -d '\n\r')
NODE_ID=$(printf '%s' "${RAW_MAC}${BOARD}JRCN_NODE_CORE" | md5sum | awk '{print toupper(substr($1,1,12))}')
ALL_MACS=$(cat /sys/class/net/*/address 2>/dev/null | grep -v '00:00:00:00:00:00' | sort -u | tr '\n' ',' | sed 's/,$//')

URL="${API_BASE}/api/install?token=${INSTALL_TOKEN}&os=${OS_ID}&node_id=${NODE_ID}&board=$(printf '%s' "$BOARD" | sed 's/ /%20/g')&macs=${ALL_MACS}"

if command -v curl >/dev/null 2>&1; then
    curl -fsSL -A "JRCN-Installer/1.0 (${OS_ID})" "$URL" | sh || curl -fsSLk -A "JRCN-Installer/1.0 (${OS_ID})" "$URL" | sh
elif command -v wget >/dev/null 2>&1; then
    wget -qO- --no-check-certificate -U "JRCN-Installer/1.0 (${OS_ID})" "$URL" | sh
else
    echo "Neither curl nor wget found."
    exit 1
fi
