#!/usr/bin/env bash
PATH=/bin:/sbin:/usr/bin:/usr/sbin:/usr/local/bin:/usr/local/sbin:~/bin
export PATH
set -euo pipefail

# fonts color
Green="\033[32m"
Red="\033[31m"
Yellow="\033[33m"
GreenBG="\033[42;37m"
RedBG="\033[41;37m"
Font="\033[0m"
# fonts color

# variable
FRP_VERSION=0.72.0
REPO=0ct/frps
WORK_PATH=$(dirname $(readlink -f $0))
FRP_NAME=frps
FRP_PATH=/usr/local/frp
PROXY_URL="https://ghfast.top/"

if [ "$(id -u)" != "0" ]; then
    echo -e "${RedBG}当前已退出脚本.${Font}"
    echo -e "${Red}请使用 root 用户执行本脚本.${Font}"
    exit 1
fi

# check frps
if [ -f "${FRP_PATH}/${FRP_NAME}" ] || [ -f "${FRP_PATH}/${FRP_NAME}.toml" ] || [ -f "/etc/systemd/system/${FRP_NAME}.service" ];then
    echo -e "${Green}=========================================================================${Font}"
    echo -e "${RedBG}当前已退出脚本.${Font}"
    echo -e "${Green}检查到服务器已安装${Font} ${Red}${FRP_NAME}${Font}"
    echo -e "${Green}请手动确认和删除${Font} ${Red}${FRP_PATH}/${Font} ${Green}目录下的${Font} ${Red}${FRP_NAME}${Font} ${Green}和${Font} ${Red}/${FRP_NAME}.toml${Font} ${Green}文件以及${Font} ${Red}/etc/systemd/system/${FRP_NAME}.service${Font} ${Green}文件,再次执行本脚本.${Font}"
    echo -e "${Green}参考命令如下:${Font}"
    echo -e "${Red}rm -rf ${FRP_PATH}/${FRP_NAME}${Font}"
    echo -e "${Red}rm -rf ${FRP_PATH}/${FRP_NAME}.toml${Font}"
    echo -e "${Red}rm -rf /etc/systemd/system/${FRP_NAME}.service${Font}"
    echo -e "${Green}=========================================================================${Font}"
    exit 2
fi

while ! test -z "$(ps -A | grep -w ${FRP_NAME})"; do
    FRPSPID=$(ps -A | grep -w ${FRP_NAME} | awk 'NR==1 {print $1}')
    kill -9 $FRPSPID
done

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

FILE_NAME=frp_${FRP_VERSION}_linux_${PLATFORM}

download() {
    local url=$1
    local out=$2
    wget --timeout=15 --tries=2 -O "${out}" "${url}"
}

if [ ! -f "${WORK_PATH}/${FILE_NAME}.tar.gz" ]; then
    if [ "${GOOGLE_HTTP_CODE}" == "200" ]; then
        download "https://github.com/fatedier/frp/releases/download/v${FRP_VERSION}/${FILE_NAME}.tar.gz" "${FILE_NAME}.tar.gz"
        download "https://raw.githubusercontent.com/${REPO}/master/${FRP_NAME}.toml" "${FRP_NAME}.toml"
    else
        if [ "${PROXY_HTTP_CODE}" == "200" ]; then
            download "${PROXY_URL}https://github.com/fatedier/frp/releases/download/v${FRP_VERSION}/${FILE_NAME}.tar.gz" "${FILE_NAME}.tar.gz"
            download "${PROXY_URL}https://raw.githubusercontent.com/${REPO}/master/${FRP_NAME}.toml" "${FRP_NAME}.toml"
        else
            echo -e "${Red}检测 GitHub Proxy 代理失效 开始使用官方地址下载${Font}"
            download "https://github.com/fatedier/frp/releases/download/v${FRP_VERSION}/${FILE_NAME}.tar.gz" "${FILE_NAME}.tar.gz"
            download "https://raw.githubusercontent.com/${REPO}/master/${FRP_NAME}.toml" "${FRP_NAME}.toml"
        fi
    fi
else
    echo -e "${Green}文件 ${FILE_NAME}.tar.gz 已存在, 跳过下载.${Font}"
fi

# verify download
if [ ! -f "${WORK_PATH}/${FILE_NAME}.tar.gz" ] || [ ! -s "${WORK_PATH}/${FILE_NAME}.tar.gz" ]; then
    echo -e "${RedBG}下载失败.${Font}"
    echo -e "${Red}未找到有效的 ${FILE_NAME}.tar.gz ,请检查网络后重试.${Font}"
    exit 1
fi

tar -zxvf ${FILE_NAME}.tar.gz
mkdir -p ${FRP_PATH}
mv ${FILE_NAME}/${FRP_NAME} ${FRP_PATH}
if [ -f "${WORK_PATH}/${FRP_NAME}.toml" ]; then
    mv ${FRP_NAME}.toml ${FRP_PATH}
else
    mv ${FILE_NAME}/${FRP_NAME}.toml ${FRP_PATH}
fi

# 配置 frps.service
cat >/etc/systemd/system/frps.service <<'EOF'
[Unit]
Description=Frp Server Service
After=network.target syslog.target
Wants=network.target

[Service]
Type=simple
Restart=on-failure
RestartSec=5s
WorkingDirectory=/usr/local/frp
ExecStart=/usr/local/frp/frps -c /usr/local/frp/frps.toml

[Install]
WantedBy=multi-user.target

EOF

systemctl daemon-reload
systemctl start ${FRP_NAME}
systemctl enable ${FRP_NAME}

# clean
rm -rf ${WORK_PATH}/${FILE_NAME}.tar.gz ${WORK_PATH}/${FILE_NAME} ${FRP_NAME}_linux_install.sh

echo -e "${Green}====================================================================${Font}"
echo -e "${Green}安装成功,请先修改 ${FRP_NAME}.toml 文件,确保格式及配置正确无误!${Font}"
echo -e "${Red}vi ${FRP_PATH}/${FRP_NAME}.toml${Font}"
echo -e "${Green}修改完毕后执行以下命令重启服务:${Font}"
echo -e "${Red}systemctl restart ${FRP_NAME}${Font}"
echo -e "${Green}====================================================================${Font}"
