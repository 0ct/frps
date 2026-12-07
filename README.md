# frps

## 项目简介

基于 [fatedier/frp](https://github.com/fatedier/frp) 原版 frp 内网穿透服务端 frps 的一键安装卸载脚本和 docker 镜像。支持 Linux 服务器和 docker 等多种环境安装部署。

- GitHub [0ct/frps](https://github.com/0ct/frps)
- Docker [jangsure/frps](https://hub.docker.com/r/jangsure/frps)

> *docker image support for X86 and ARM*

本仓库通过 GitHub Actions **每周一自动检查** [fatedier/frp](https://github.com/fatedier/frp) 上游新版本，发现新版本后自动更新版本号、构建并推送多架构 docker 镜像，无需人工干预。

## 致谢

本项目基于 [stilleshan/frps](https://github.com/stilleshan/frps) 修改而来，感谢原作者 **Stille** 的一键安装脚本和 docker 镜像方案。上游项目为 [fatedier/frp](https://github.com/fatedier/frp)。

## 使用

由于 frps 服务端需要配置参数，本脚本为原版 frps.toml，安装完毕后请自行编辑 frps.toml 配置端口、密码等相关参数并重启服务。同时你也可以 fork 本仓库后自行修改 frps.toml，再进行一键安装也非常方便。后期也可自行配置 frps.toml 和调整 frps 的版本。

### 一键脚本（先执行脚本，再自行修改 frps.toml 文件）

安装

```shell
wget https://raw.githubusercontent.com/0ct/frps/master/frps_linux_install.sh && chmod +x frps_linux_install.sh && ./frps_linux_install.sh
# 以下为国内镜像
wget https://ghfast.top/https://raw.githubusercontent.com/0ct/frps/master/frps_linux_install.sh && chmod +x frps_linux_install.sh && ./frps_linux_install.sh
```

使用

```shell
vi /usr/local/frp/frps.toml
# 修改 frps.toml 配置
systemctl restart frps
# 重启 frps 服务即可生效
```

卸载

```shell
wget https://raw.githubusercontent.com/0ct/frps/master/frps_linux_uninstall.sh && chmod +x frps_linux_uninstall.sh && ./frps_linux_uninstall.sh
# 以下为国内镜像
wget https://ghfast.top/https://raw.githubusercontent.com/0ct/frps/master/frps_linux_uninstall.sh && chmod +x frps_linux_uninstall.sh && ./frps_linux_uninstall.sh
```

### 一键升级

已安装的服务器上可直接升级 frps 二进制到上游最新版本，**配置文件 frps.toml 原封不动保留**，升级失败会自动回滚。

```shell
wget https://raw.githubusercontent.com/0ct/frps/master/frps_linux_update.sh && chmod +x frps_linux_update.sh && ./frps_linux_update.sh
# 以下为国内镜像
wget https://ghfast.top/https://raw.githubusercontent.com/0ct/frps/master/frps_linux_update.sh && chmod +x frps_linux_update.sh && ./frps_linux_update.sh
```

### docker 升级

```shell
docker pull jangsure/frps:latest
# 拉取最新镜像
docker stop frps && docker rm frps
# 停止并删除旧容器
docker run -d --name=frps --restart=always \
    --network host \
    -v /root/frps/frps.toml:/frp/frps.toml  \
    jangsure/frps
# 用原配置重新启动容器
```

### 自定义一键脚本（先 fork 本仓库，再自行修改 frps.toml 文件后执行脚本）

- 首先 fork 本仓库
- 配置 frps.toml
- 修改 frps_linux_install.sh 脚本
- 修改脚本链接
- Push 仓库到 GitHub

#### 修改 frps_linux_install.sh 脚本

`REPO=0ct/frps` 由于 **fork** 到你自己的仓库，需修改 `0ct` 为你的 GitHub 账号 ID。

> 版本号由仓库根目录的 `VERSION` 文件和 CI 自动维护，脚本内的 `FRP_VERSION` 会随上游 release 自动更新，一般无需手动修改。

#### 执行一键脚本

修改以下脚本链接中的 `0ct` 为你的 GitHub 账号 ID 后，执行即可。

```shell
wget https://raw.githubusercontent.com/0ct/frps/master/frps_linux_install.sh && chmod +x frps_linux_install.sh && ./frps_linux_install.sh
```

#### 卸载脚本

frps_linux_uninstall.sh 卸载脚本为通用脚本，可直接执行，也可同上方式修改链接后执行。

```shell
wget https://raw.githubusercontent.com/0ct/frps/master/frps_linux_uninstall.sh && chmod +x frps_linux_uninstall.sh && ./frps_linux_uninstall.sh
```

### frps 相关命令

```shell
systemctl start frps
# 启动服务
systemctl enable frps
# 开机自启
systemctl status frps
# 状态查询
systemctl restart frps
# 重启服务
systemctl stop frps
# 停止服务
```

### docker 部署

为避免因 **frps.toml** 文件的挂载、格式或者配置的错误导致容器无法正常运行并循环重启，请确保先配置好 **frps.toml** 后再执行启动。

镜像内置了本仓库的默认 **frps.toml**，以非 root 用户运行，日志直接输出到控制台（由 `docker logs` 或 systemd journal 收集）。

先 **git clone** 本仓库，并正确配置 **frps.toml** 文件。

```shell
git clone https://github.com/0ct/frps
# git clone 本仓库
git clone https://ghfast.top/https://github.com/0ct/frps
# 国内镜像
vi /root/frps/frps.toml
# 配置 frps.toml 文件
```

启动容器

```shell
docker run -d --name=frps --restart=always \
    --network host \
    -v /root/frps/frps.toml:/frp/frps.toml  \
    jangsure/frps
```

> 以上命令 -v 挂载的目录是以 git clone 本仓库为例，也可以在任意位置手动创建 frps.toml 文件，并修改命令中的挂载路径。

服务运行中修改 **frps.toml** 配置后需重启 **frps** 服务。

```shell
vi /root/frps/frps.toml
# 修改 frps.toml 配置
docker restart frps
# 重启 frps 容器即可生效
```

### 国内网络加速（GitHub 代理）

安装脚本默认直连 GitHub，国内服务器下载失败时会自动尝试代理前缀 `https://ghfast.top/`（脚本内 `PROXY_URL` 变量）。第三方代理时好时坏，如果默认代理失效，可替换为其他可用代理：

| 代理前缀 | 说明 |
| --- | --- |
| `https://ghfast.top/` | 脚本默认，失效时优先换这个 |
| `https://ghproxy.net/` | 第三方反代 |
| `https://gh-proxy.com/` | 第三方反代 |
| `https://github.moeyy.xyz/` | 第三方反代 |

更多实时可用的代理地址可在 [ghproxy.link](https://ghproxy.link/) 查询（该站点持续跟踪各代理的可用状态）。使用方法：把 `PROXY_URL="https://ghfast.top/"` 替换为对应前缀即可。

## 链接

- GitHub [0ct/frps](https://github.com/0ct/frps)
- Docker Hub [jangsure/frps](https://hub.docker.com/r/jangsure/frps)
- 原版 frp 项目 [fatedier/frp](https://github.com/fatedier/frp)
- 原作者项目 [stilleshan/frps](https://github.com/stilleshan/frps)
