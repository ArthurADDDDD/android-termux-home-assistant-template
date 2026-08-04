# 远程访问与 Chisel

[返回 README](../README.md)

## 本地使用不需要隧道

只在家庭局域网内使用 Home Assistant 时，不需要 VPS、域名、Chisel、ngrok 或 Cloudflare：

```text
http://<手机局域网IP>:8123
```

不要直接把 8123 端口映射到公网。

## 当前仓库包含什么

`scripts/run-tunnel-ha.sh` 是 Chisel **客户端**和 watchdog：

```text
手机 8123
  ↓ Chisel reverse tunnel over HTTPS/WSS
VPS 上的 Chisel Server
  ↓
VPS 远端端口 18123
  ↓ Nginx / HTTPS / 身份认证
公开域名
```

仓库未包含：

- Chisel Server 安装脚本
- VPS systemd 服务
- Nginx 完整配置
- TLS 证书配置
- `~/ha/bin/chisel` 二进制下载步骤

因此复制 `.chisel-auth` 并不会自动得到完整公网入口。

## 客户端配置

```bash
cp .chisel-auth.example .chisel-auth
chmod 600 .chisel-auth
nano .chisel-auth
```

示例：

```bash
SERVER_HOST="ha.example.com"
SERVER_IP="203.0.113.10"
TUNNEL_PATH="chisel-secret-path"
AUTH="user:long-random-password"
REMOTE_PORT="18123"
LOCAL_PORT="8123"
```

将适合设备架构的 Chisel 客户端放到：

```text
~/ha/bin/chisel
```

```bash
chmod 700 ~/ha/bin/chisel
```

## 服务端要求

VPS 端至少需要：

1. Chisel Server，只监听本机或受防火墙保护的端口
2. Nginx/Caddy/Traefik，把指定 WebSocket 路径代理到 Chisel Server
3. 有效 HTTPS 证书
4. 将远端端口 `18123` 反向代理到 Home Assistant 域名
5. 身份认证、访问控制和日志限流

服务端拓扑差异很大，不建议公共脚本直接覆盖用户现有 Web 服务器和防火墙。

## 安全修改

> ⚠️ **`--tls-skip-verify` 不适合生产环境**

`scripts/run-tunnel-ha.sh` 目前带有 `--tls-skip-verify`。它会跳过 TLS 证书校验，
中间人可以把隧道流量解密/篡改，仅适合临时排障，**不要在生产环境长期使用**。

生产环境应：

- 使用有效证书，通过正确域名连接
- 删除 `--tls-skip-verify`
- 使用高强度 Chisel 凭据
- 不把远端端口直接暴露给整个互联网
- 用 Nginx/Caddy 终结 TLS 并做身份认证与访问控制

## 启动与日志

```bash
bash scripts/run-tunnel-ha.sh
tail -f ~/HomeAssistant-Termux/tunnel-ha.log
```

开机自启脚本会等待 8123 就绪后启动隧道。

## 其他方式

- Home Assistant Cloud：最省事
- Tailscale / WireGuard：适合仅自己访问
- Cloudflare Tunnel：不要求服务器开放入站端口
- ngrok：适合临时或个人测试
- 自有公网 IP + Nginx/Caddy：适合已有成熟服务器环境的用户

Google Home 需要 Google 云端能访问稳定的 HTTPS 主机名，单纯的私有 VPN 地址通常不够。
