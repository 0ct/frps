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
WORK_PATH=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)

if [ "$(id -u)" != "0" ]; then
    echo -e "${Red}请使用 root 用户执行本脚本.${Font}"
    exit 1
fi

# 停止并禁用服务(可能未安装,忽略错误)
systemctl stop ${FRP_NAME} 2>/dev/null || true
systemctl disable ${FRP_NAME} 2>/dev/null || true
systemctl reset-failed ${FRP_NAME} 2>/dev/null || true

# 杀掉可能脱离 systemd 独立运行的 frps 进程
pkill -x ${FRP_NAME} 2>/dev/null || true

# 删除安装目录
rm -rf ${FRP_PATH}

# 删除 systemd 单元(兼容新旧两个安装路径)
rm -f /etc/systemd/system/${FRP_NAME}.service
rm -f /lib/systemd/system/${FRP_NAME}.service

# 删除旧版本可能遗留的根目录日志(旧配置 log.to 为相对路径时写到 /)
rm -f /${FRP_NAME}.log

systemctl daemon-reload

# 清理安装失败可能残留的下载文件(脚本所在目录)
shopt -s nullglob
for leftover in "${WORK_PATH}"/frp_*_linux_*.tar.gz "${WORK_PATH}"/frp_*_linux_*/; do
    rm -rf "${leftover}"
done
shopt -u nullglob

# 删除本文件
rm -f "$(cd "$(dirname "$(readlink -f "$0")")" && pwd)/${FRP_NAME}_linux_uninstall.sh"

echo -e "${Green}============================${Font}"
echo -e "${Green}卸载成功,相关文件已清理完毕!${Font}"
echo -e "${Green}============================${Font}"
