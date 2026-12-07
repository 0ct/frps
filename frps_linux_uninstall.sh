#!/usr/bin/env bash
PATH=/bin:/sbin:/usr/bin:/usr/sbin:/usr/local/bin:/usr/local/sbin:~/bin
export PATH
set -euo pipefail

# fonts color
Green="\033[32m"
Red="\033[31m"
Font="\033[0m"
# fonts color

FRP_NAME=frps
FRP_PATH=/usr/local/frp

if [ "$(id -u)" != "0" ]; then
    echo -e "${Red}请使用 root 用户执行本脚本.${Font}"
    exit 1
fi

# 停止 frps
systemctl stop ${FRP_NAME} 2>/dev/null || true
systemctl disable ${FRP_NAME} 2>/dev/null || true
# 删除 frps
rm -rf ${FRP_PATH}
# 删除 frps.service
rm -f /etc/systemd/system/${FRP_NAME}.service
systemctl daemon-reload
# 删除本文件
rm -f "$(cd "$(dirname "$(readlink -f "$0")")" && pwd)/${FRP_NAME}_linux_uninstall.sh"

echo -e "${Green}============================${Font}"
echo -e "${Green}卸载成功,相关文件已清理完毕!${Font}"
echo -e "${Green}============================${Font}"
