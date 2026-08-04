# 常见问题

[返回 README](../README.md)

## 安装脚本如何部署配置

`scripts/install.sh` 会自动把模板部署到 `~/HomeAssistant-Termux/haconfig/`：

- `config/configuration.example.yaml` → `haconfig/configuration.yaml`
- `config/scripts.yaml` → `haconfig/scripts.yaml`

只在目标文件不存在时复制，不会覆盖你已有的配置。如果想重置，先手动删除对应文件再重跑安装脚本。

## `no image found in manifest for platform android/arm64`

确认设备架构：

```bash
uname -m
```

当前脚本只适配 `aarch64/arm64`。然后尝试：

```bash
pkg update
pkg install udocker
bash bootstrap/03_patch_base.sh
bash scripts/repair.sh
```

## Termux 或 Home Assistant 运行一段时间后被杀

Android 12 及以上可能限制后台进程。请：

1. 为 Termux 和 Termux:Boot 关闭电池优化。
2. 在厂商系统中允许后台活动、开机自启和无限制耗电。
3. 保持设备供电并避免高温。
4. 检查系统的 phantom process 或后台进程限制。
5. 使用 `tmux`，并通过 `scripts/check-ha.sh` 判断是否被系统终止。

## Termux:Boot 没有自动启动

- Termux 与 Termux:Boot 必须来自同一来源。
- 安装后至少手动打开一次 Termux:Boot。
- 确认脚本位于 `~/.termux/boot/` 且有执行权限。
- 关闭两款应用的电池优化。
- 安装 `tmux`：

```bash
pkg install tmux
```

## 8123 端口没有监听

```bash
bash scripts/check-ha.sh
bash scripts/show-version.sh
```

查看日志：

```bash
tail -n 100 ~/HomeAssistant-Termux/haconfig/home-assistant.log
```

常见原因包括镜像未拉取完成、容器损坏、YAML 配置错误、第三方依赖安装失败，或 Android 杀死进程。

## 配置检查失败

先恢复到最小安全配置（即默认模板）：

```bash
cp ~/ha/config/configuration.example.yaml ~/HomeAssistant-Termux/haconfig/configuration.yaml
cp ~/ha/config/scripts.yaml ~/HomeAssistant-Termux/haconfig/scripts.yaml
```

默认配置只包含：

```yaml
default_config:

http:
  use_x_forwarded_for: true
  trusted_proxies:
    - 127.0.0.1

script: !include scripts.yaml
```

Google Home、热水器和加湿器桥接示例在 `~/ha/config/examples/`，应按需复制，不要全部写进默认配置。

## Xiaomi Home 更新后启动失败

```bash
bash scripts/reinstall-xiaomi-home.sh
bash scripts/check-ha.sh
```

第三方集成升级可能改变补丁目标。若仍失败，恢复脚本生成的备份，再针对当前版本调整补丁。

## Midea 自动发现失败

Android / proot 可能限制广播、网络接口枚举和 mDNS。可尝试：

- 使用设备 IP 手动添加
- 检查手机和设备是否在同一 VLAN/子网
- 关闭 AP 隔离
- 使用云账号或 Token/Key 方式
- 运行 `scripts/discover-midea-lan.sh <设备IP>`

## 为什么没有 Supervisor 和 Add-ons

本项目运行 Home Assistant 容器镜像，不是 Home Assistant OS。它没有 Supervisor，不能从面板安装 Add-ons。
MQTT、Matter Server 等附加服务需要另外部署，并单独验证 Android/udocker 兼容性。

## 为什么 Bluetooth、USB、mDNS 可能不可用

Home Assistant 运行在 Android 的 Termux + udocker/proot 环境内，无法获得普通 Linux 主机上的同等设备、
网络和内核权限。相关功能可考虑交给网络代理设备，例如 ESPHome Bluetooth Proxy，或改用标准 Linux / HA OS 主机。

## Chisel 隧道启动失败

确认：

```text
~/ha/bin/chisel
~/ha/.chisel-auth
SERVER_HOST
SERVER_IP
TUNNEL_PATH
AUTH
```

仓库不包含 VPS 端的 Chisel Server 和 Nginx 配置。查看客户端日志：

```bash
tail -n 100 ~/HomeAssistant-Termux/tunnel-ha.log
```

生产环境不要使用 `--tls-skip-verify`。

## Google Home 文档里找不到 Actions Console 的入口

Actions on Google Console 已弃用，智能家居项目现由 Google Home Developer Console 管理。
请使用 [Google Home 桥接指南](google-home.md) 和 Home Assistant 当前官方文档。

## 耗电为什么与旧 README 不同

旧 README 的 5–8%/小时来自单台 Xperia 1 III 的特定测试，不代表所有设备。主要影响因素包括：

- 电池健康度
- 屏幕与移动网络状态
- 实体和自动化数量
- 第三方集成轮询频率
- 隧道和 watchdog 探测频率
- 厂商温控与后台策略

使用 `scripts/monitor-battery.sh` 测量自己的设备。

## 如何备份

至少备份：

```text
~/HomeAssistant-Termux/haconfig/
~/ha/.chisel-auth
~/ha/.google_home_env
```

Service Account JSON、Token 和配置备份应加密保存，不要上传到公开仓库。
