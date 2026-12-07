#!/usr/bin/env bash
PATH=/bin:/sbin:/usr/bin:/usr/sbin:/usr/local/bin:/usr/local/sbin:~/bin
export PATH
set -euo pipefail

# fonts color
Green="\033[32m"
Red="\033[31m"
Yellow="\033[33m"
RedBG="\033[41;37m"
Font="\033[0m"
# fonts color

FRP_NAME=frps
FRP_PATH=/usr/local/frp
PROXY_URL="https://ghfast.top/"

if [ "$(id -u)" != "0" ]; then
    echo -e "${RedBG}当前已退出脚本.${Font}"
    echo -e "${Red}请使用 root 用户执行本脚本.${Font}"
    exit 1
fi

# 检查已安装: 以 systemd 单元 ExecStart 指向的二进制为准
if [ ! -f "/etc/systemd/system/${FRP_NAME}.service" ] && [ ! -f "/lib/systemd/system/${FRP_NAME}.service" ]; then
    echo -e "${RedBG}当前已退出脚本.${Font}"
    echo -e "${Red}未检测到 ${FRP_NAME}.service,无法通过本脚本升级,请手动处理.${Font}"
    exit 1
fi

# 解析服务实际运行的二进制路径, 避免升级错对象
BIN_PATH=$(systemctl show -p ExecStart --value ${FRP_NAME} 2>/dev/null | sed -n 's/.*path=\([^ ;]*\).*/\1/p' | head -1)
if [ -z "${BIN_PATH}" ] || [ ! -f "${BIN_PATH}" ]; then
    BIN_PATH="${FRP_PATH}/${FRP_NAME}"
fi
if [ ! -f "${BIN_PATH}" ]; then
    echo -e "${RedBG}当前已退出脚本.${Font}"
    echo -e "${Red}未找到 frps 二进制文件 ${BIN_PATH},请先使用安装脚本安装.${Font}"
    exit 1
fi
if [ "${BIN_PATH}" != "${FRP_PATH}/${FRP_NAME}" ]; then
    echo -e "${Yellow}注意: 服务实际运行的二进制为 ${BIN_PATH} (非默认路径), 将升级该文件.${Font}"
fi

# check pkg
if type apt-get >/dev/null 2>&1 ; then
    if ! type wget >/dev/null 2>&1 ; then
        apt-get update && apt-get install wget -y
    fi
    if ! type curl >/dev/null 2>&1 ; then
        apt-get install curl -y
    fi
fi

if type yum >/dev/null 2>&1 ; then
    if ! type wget >/dev/null 2>&1 ; then
        yum install wget -y
    fi
    if ! type curl >/dev/null 2>&1 ; then
        yum install curl -y
    fi
fi

# check network
GOOGLE_HTTP_CODE=$(curl -o /dev/null --connect-timeout 5 --max-time 8 -s --head -w "%{http_code}" "https://www.google.com" || true)
PROXY_HTTP_CODE=$(curl -o /dev/null --connect-timeout 5 --max-time 8 -s --head -w "%{http_code}" "${PROXY_URL}" || true)

# check arch
case "$(uname -m)" in
    x86_64)  PLATFORM=amd64 ;;
    aarch64) PLATFORM=arm64 ;;
    armv7*|armhf) PLATFORM=arm ;;
    *)
        echo -e "${RedBG}当前已退出脚本.${Font}"
        echo -e "${Red}不支持的系统架构: $(uname -m)${Font}"
        exit 1
        ;;
esac

# 获取上游最新版本: 依次尝试官方 API / release 重定向 / 代理重定向
get_latest_version() {
    local ver
    ver=$(curl -fs --connect-timeout 5 --max-time 10 "https://api.github.com/repos/fatedier/frp/releases/latest" 2>/dev/null | grep '"tag_name"' | head -1 | sed -E 's/.*"v?([^"]+)".*/\1/')
    if [ -z "${ver}" ]; then
        ver=$(curl -fsI -o /dev/null -w '%{redirect_url}' --connect-timeout 5 --max-time 10 "https://github.com/fatedier/frp/releases/latest" 2>/dev/null | sed 's|.*/v||')
    fi
    if [ -z "${ver}" ]; then
        ver=$(curl -fsI -o /dev/null -w '%{redirect_url}' --connect-timeout 5 --max-time 10 "${PROXY_URL}https://github.com/fatedier/frp/releases/latest" 2>/dev/null | sed 's|.*/v||')
    fi
    echo "${ver}"
}

LATEST=$(get_latest_version)
if [ -z "${LATEST}" ]; then
    echo -e "${RedBG}当前已退出脚本.${Font}"
    echo -e "${Red}无法获取上游最新版本,请检查网络连接后重试.${Font}"
    exit 1
fi

CURRENT=$("${BIN_PATH}" --version 2>/dev/null | awk '{print $NF}' | sed 's/^v//')
if [ -z "${CURRENT}" ]; then
    echo -e "${Yellow}无法读取当前版本,仍将继续升级到 v${LATEST}.${Font}"
elif [ "${CURRENT}" = "${LATEST}" ]; then
    echo -e "${Green}当前已是最新版本 v${CURRENT},无需升级.${Font}"
    exit 0
else
    echo -e "${Green}当前版本: ${CURRENT} -> 目标版本: ${LATEST}${Font}"
fi

WORK_PATH=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
FILE_NAME=frp_${LATEST}_linux_${PLATFORM}

download() {
    local url=$1
    local out=$2
    wget --timeout=15 --tries=2 -O "${out}" "${url}"
}

if [ "${GOOGLE_HTTP_CODE}" == "200" ]; then
    download "https://github.com/fatedier/frp/releases/download/v${LATEST}/${FILE_NAME}.tar.gz" "${FILE_NAME}.tar.gz"
else
    if [ "${PROXY_HTTP_CODE}" == "200" ]; then
        download "${PROXY_URL}https://github.com/fatedier/frp/releases/download/v${LATEST}/${FILE_NAME}.tar.gz" "${FILE_NAME}.tar.gz"
    else
        echo -e "${Red}检测 GitHub Proxy 代理失效 开始使用官方地址下载${Font}"
        download "https://github.com/fatedier/frp/releases/download/v${LATEST}/${FILE_NAME}.tar.gz" "${FILE_NAME}.tar.gz"
    fi
fi

# verify download
if [ ! -f "${WORK_PATH}/${FILE_NAME}.tar.gz" ] || [ ! -s "${WORK_PATH}/${FILE_NAME}.tar.gz" ]; then
    echo -e "${RedBG}下载失败.${Font}"
    echo -e "${Red}未找到有效的 ${FILE_NAME}.tar.gz,请检查网络后重试.${Font}"
    exit 1
fi

tar -zxvf "${FILE_NAME}.tar.gz"
if [ ! -f "${WORK_PATH}/${FILE_NAME}/${FRP_NAME}" ]; then
    echo -e "${RedBG}升级失败.${Font}"
    echo -e "${Red}压缩包中未找到 ${FRP_NAME} 文件.${Font}"
    rm -rf "${WORK_PATH:?}/${FILE_NAME}.tar.gz" "${WORK_PATH:?}/${FILE_NAME}"
    exit 1
fi

# 升级: 停服务 -> 备份旧二进制 -> 替换 -> 启动验证, 失败自动回滚
systemctl stop ${FRP_NAME}
cp "${BIN_PATH}" "${BIN_PATH}.bak"
mv "${WORK_PATH}/${FILE_NAME}/${FRP_NAME}" "${BIN_PATH}"
chmod +x "${BIN_PATH}"

if systemctl start ${FRP_NAME} && sleep 2 && systemctl is-active --quiet ${FRP_NAME}; then
    rm -f "${BIN_PATH}.bak"
    rm -rf "${WORK_PATH:?}/${FILE_NAME}.tar.gz" "${WORK_PATH:?}/${FILE_NAME}" "${WORK_PATH:?}/${FRP_NAME}_linux_update.sh"
    echo -e "${Green}====================================================================${Font}"
    echo -e "${Green}升级成功: v${CURRENT:-unknown} -> v${LATEST},配置文件未改动.${Font}"
    echo -e "${Green}====================================================================${Font}"
else
    echo -e "${RedBG}新版本启动失败,正在回滚到旧版本...${Font}"
    mv "${BIN_PATH}.bak" "${BIN_PATH}"
    systemctl start ${FRP_NAME} || true
    rm -rf "${WORK_PATH:?}/${FILE_NAME}.tar.gz" "${WORK_PATH:?}/${FILE_NAME}"
    echo -e "${RedBG}升级失败,已回滚到原版本 v${CURRENT:-unknown}.${Font}"
    echo -e "${Red}请手动检查 frps.toml 与新版本的兼容性.${Font}"
    exit 1
fi
