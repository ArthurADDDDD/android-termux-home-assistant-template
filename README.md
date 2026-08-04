# Home Assistant Termux Toolkit

> 在 Android / Termux 上运行 Home Assistant Container：安装、自启、修复、反向隧道及 Xiaomi/Midea/Google Home 兼容工具。

[English](README.en.md)

本项目是一套面向 Android / Termux 的 Home Assistant 部署与维护工具箱。它基于
[HomeAssistant-Termux](https://github.com/huytungst/HomeAssistant-Termux)，通过 `udocker`
运行官方 `homeassistant/home-assistant:stable` 容器镜像，并补充安装、开机自启、健康检查、
修复、反向隧道，以及 Xiaomi Home、Midea 和 Google Home 的兼容工具。

> **这是非官方 Android 运行方案。** 它是 Home Assistant **Container** 镜像在
> Termux + udocker 环境下的部署方式，**没有 Supervisor，也没有 Add-ons**。
> 它适合愿意自行排障、希望复用闲置手机的用户；追求最稳定体验时，优先考虑 Home Assistant OS。

公开仓库只包含脱敏后的模板和脚本，不包含真实域名、IP、Token、Service Account 密钥、
设备 ID 或个人 Home Assistant 配置。

## 要点

- **无 Root**：全部在 Termux 用户空间运行。
- **Termux + udocker**：容器方案，可重装/修复。
- **仅适配 `arm64/aarch64`**：脚本固定使用 `linux/arm64` 镜像。
- **本地使用不需要 VPS、域名或隧道**：局域网内打开 `http://<手机IP>:8123` 即可。
- **Chisel、ngrok、Google Home 都是可选功能**：不配置隧道也能正常使用。

## 它能做什么

| 功能 | 当前状态 | 说明 |
| --- | --- | --- |
| Home Assistant 容器安装 | 已包含 | Termux + udocker，面向 `arm64/aarch64` |
| 启动、停止、检查与修复 | 已包含 | 提供独立维护脚本 |
| 开机自启 | 已包含 | Termux:Boot + tmux |
| Xiaomi Home 兼容补丁 | 已包含 | 版本更新后可能需要重新适配 |
| Midea 兼容补丁 | 已包含 | 安装、发现和运行时补丁 |
| Chisel 反向隧道客户端 | 可选 | VPS、服务端配置、Nginx 和客户端二进制需自行准备 |
| Google Home 桥接 | 可选 | 推荐按 Google Home Developer Console 文档手动配置 |
| 电量与进程监控 | 已包含 | 采样脚本，周期可自行调整 |

## 适合与不适合

适合：

- 手上有一台长期闲置、可持续供电的 64 位 Android 手机
- 主要使用 Wi-Fi、云端设备或不依赖底层硬件直通的集成
- 能接受 Home Assistant Container 没有 Supervisor 和 Add-ons
- 能通过 SSH、Termux 或日志自行排查问题

不适合：

- 需要官方支持、开箱即用升级和 Add-ons
- 强依赖 USB、Bluetooth、Z-Wave、Thread、原生 mDNS 或底层网络能力
- 设备经常被系统杀后台，且无法关闭厂商的省电限制
- 需要企业级可靠性或把它当作唯一的家庭关键控制节点

## 已测试环境

| 项目 | 测试环境 |
| --- | --- |
| 手机 | Sony Xperia 1 III（XQ-BC72） |
| Android | Android 14 |
| CPU 架构 | `arm64-v8a / aarch64` |
| 运行环境 | Termux + Termux:Boot |
| 容器 | udocker + Home Assistant stable image |
| 权限 | 无 Root |

Termux 本身支持 Android 7 及以上，但本工具箱只在上述设备上做过完整实测。脚本固定使用
`linux/arm64` 镜像，不应直接用于 32 位 ARM 或 x86 Android 设备。

## 架构

```text
Android 手机
└── Termux
    ├── udocker
    │   └── Home Assistant Container :8123
    ├── Termux:Boot + tmux
    ├── Android / proot 兼容补丁
    └── 可选：Chisel / ngrok / 其他 HTTPS 隧道
                         │
                         ├── 浏览器或 Home Assistant App
                         └── 可选：Google Home Cloud-to-cloud
```

本地运行 Home Assistant 不需要 VPS、域名或公网 IP。只有远程访问或 Google Home 桥接时，
才需要稳定的公网 HTTPS 地址。

---

# 快速开始

## 1. 安装 Termux

推荐从 Termux 官方列出的 **F-Droid 或 GitHub Releases** 安装 Termux。Termux 与
Termux:Boot、Termux:API 等插件必须来自同一个来源，不能混用不同签名版本。

安装后：

1. 为 Termux 和 Termux:Boot 关闭电池优化。
2. 允许后台运行和开机自启；不同品牌手机的设置名称可能不同。
3. 打开 Termux，更新软件包：

```bash
pkg update && pkg upgrade -y
```

检查架构：

```bash
uname -m
```

当前应返回 `aarch64`。其他架构尚未适配，安装脚本会做检查并拒绝继续。

## 2. 下载项目

```bash
git clone https://github.com/ArthurADDDDD/home-assistant-termux-toolkit.git ~/ha
cd ~/ha
```

## 3. 安装

```bash
bash scripts/install.sh
```

安装脚本会：

1. 安装 Termux 基础依赖（含 tmux、openssh、iproute2、net-tools 等）
2. 克隆或更新 `HomeAssistant-Termux`
3. 应用 udocker 与镜像兼容补丁
4. 部署 Home Assistant 配置（`configuration.yaml` 与 `scripts.yaml`，不会覆盖已有配置）
5. 默认安装 Xiaomi Home（可用 `SKIP_XIAOMI_HOME=1 bash scripts/install.sh` 跳过）
6. 拉取 Home Assistant stable 镜像并创建容器

安装前可先查看模板：

- `config/configuration.example.yaml`：默认最小安全配置（首次启动直接可用）
- `config/scripts.yaml`：语音组合脚本模板
- `config/examples/`：Google Home、热水器、加湿器等设备专用示例

## 4. 启动与检查

```bash
bash scripts/start-ha.sh
```

另开一个 Termux 会话：

```bash
bash scripts/check-ha.sh
```

在同一局域网的浏览器中打开：

```text
http://<手机局域网IP>:8123
```

首次启动可能需要较长时间。完成初始化后，先创建管理员账号并确认基础功能正常，再继续配置远程访问、
Xiaomi/Midea 或 Google Home。

## 5. 开机自启

安装脚本已经安装 `tmux`。接下来：

```bash
mkdir -p ~/.termux/boot
cp ~/ha/boot/* ~/.termux/boot/
chmod +x ~/.termux/boot/*
```

至少手动打开一次 Termux:Boot，然后重启手机测试。默认创建 `tmux` 会话 `ha`：

- 窗口 0：Home Assistant（一定会自启）
- 窗口 1：**可选 Chisel 隧道**——只有当你已配置 `~/ha/.chisel-auth` 时才会创建

不配置任何隧道时，Home Assistant 依然正常开机自启，仅在局域网内使用即可。

---

# 可选功能

## Xiaomi Home

```bash
bash scripts/reinstall-xiaomi-home.sh
```

这些补丁会修改第三方集成的运行时代码。第三方集成升级后，补丁可能失效；出现问题时先备份配置，
再重新安装并查看脚本输出。

## Midea

```bash
bash scripts/reinstall-midea.sh
bash scripts/discover-midea-lan.sh
```

Android 对网络接口、广播、ICMP 和 mDNS 的限制可能使自动发现失败。此时优先尝试手动 IP、
Token 或云端登录方式。

## 远程访问（可选）

**本地使用不需要任何隧道。** 需要公网访问时，参见 [远程访问与 Chisel](docs/remote-access.md)。

仓库只提供 Chisel **客户端**与 watchdog，未包含完整 VPS/Nginx/Chisel Server 部署。
其他方案（Home Assistant Cloud、Tailscale、Cloudflare Tunnel、ngrok）也可选，见文档。

## Google Home（可选）

参见 [Google Home 桥接指南](docs/google-home.md)。

Google 已将智能家居项目管理迁移到 Google Home Developer Console。仓库中的
`scripts/setup-google-home.sh` 仍基于旧版 ngrok + Actions Console 工作流，**已弃用**，
只适合作为参考，不应当作当前的一键部署入口。

---

# 日常维护

```bash
bash scripts/start-ha.sh       # 启动，前台显示日志
bash scripts/stop-ha.sh        # 停止
bash scripts/check-ha.sh       # 环境与运行状态检查
bash scripts/show-version.sh   # 版本信息
bash scripts/repair.sh         # 非破坏性修复
bash scripts/clean.sh          # 分级清理，执行前认真确认
```

电量与进程监控：

```bash
bash scripts/monitor-battery.sh
```

默认每小时采样一次、持续 5 天。耗电量受电池健康度、实体数量、网络、屏幕状态和厂商后台策略影响，
不应把单台 Xperia 的测试结果当作所有设备的通用数据。

## 更新

```bash
cd ~/ha
git pull --ff-only
bash scripts/repair.sh
bash scripts/check-ha.sh
```

升级前务必备份 `~/HomeAssistant-Termux/haconfig`。

## 备份

至少备份：

```text
~/HomeAssistant-Termux/haconfig/
~/ha/.chisel-auth
~/ha/.google_home_env
```

凭据文件应单独加密保存，不要提交到 GitHub。

---

# 目录结构

```text
.
├── README.md                # 默认中文
├── README.en.md             # 英文
├── LICENSE
├── boot/                    # Termux:Boot 入口（开机自启）
├── bootstrap/               # Termux 包、上游同步与基础补丁
├── config/
│   ├── configuration.example.yaml   # 最小安全配置模板
│   ├── scripts.yaml                 # 语音组合脚本模板
│   └── examples/                    # Google Home、热水器、加湿器等设备示例
├── docs/
│   ├── faq.md
│   ├── google-home.md
│   └── remote-access.md
├── lib/                     # Shell 公共函数
└── scripts/                 # 安装、启动、修复、集成与隧道脚本
```

更多问题见 [FAQ](docs/faq.md)。

# 安全

- 永远不要提交 `.chisel-auth`、`.google_home_env`、Service Account JSON 或真实 HA 配置。
- 不要把 8123 端口直接、无认证地暴露到公网。
- 远程访问应使用 HTTPS、强认证和最小权限。
- `--tls-skip-verify` 会跳过证书校验，生产环境应使用有效证书并移除该参数（见 [远程访问](docs/remote-access.md)）。
- 执行第三方集成补丁前先备份。
- 本项目不提供医疗、消防、门锁等关键系统的可用性保证。

# 致谢

- [Home Assistant](https://www.home-assistant.io/)
- [Termux](https://github.com/termux/termux-app)
- [HomeAssistant-Termux](https://github.com/huytungst/HomeAssistant-Termux)
- [udocker](https://github.com/indigo-dc/udocker)
- [Xiaomi Home for Home Assistant](https://github.com/XiaoMi/ha_xiaomi_home)
- [Chisel](https://github.com/jpillora/chisel)

# License

[MIT](LICENSE)
