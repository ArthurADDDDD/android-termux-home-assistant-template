# android-termux-home-assistant-template

**Run Home Assistant on an Android phone with Termux, expose it through a reverse tunnel, and bridge to Google Home — a sanitized public template.**

**在 Android 手机上通过 Termux 运行 Home Assistant，经反向隧道暴露到公网，并桥接 Google Home —— 纯净可公开分享的模板仓库。**

> ⚠️ **This is a sanitized public template**, not a real deployment repository.
> All real domain names, IP addresses, tokens, service account keys, device IDs, and credentials have been removed.
> Copy the `.example` files, fill in your own values, and keep them gitignored.
>
> ⚠️ **这是纯净的公开模板**，不是真实部署仓库。
> 所有真实域名、IP、token、service account key、设备 ID、凭据均已移除。
> 请复制 `.example` 文件并填入你自己的值，保持 gitignored。

---

## Host Device / 宿主设备

| Item | Detail |
|------|--------|
| Phone / 手机 | Sony Xperia 1 III (XQ-BC72) |
| OS | Android 14 |
| Runtime / 运行环境 | Termux + Termux:Boot |
| HA Core | ~latest (auto-updated by HomeAssistant-Termux) |
| Typical uptime / 持续运行 | 24/7, always-on Wi‑Fi |

### Battery / 耗电

- **Screen-off idle / 息屏待机**：HA + tunnel combined draw ~2–4% CPU; battery drain roughly **5–8% per hour** (varies with HA entity count and tunnel health-probe frequency).
- **Active (screen on, config changes, voice commands)**：spikes to ~15% per hour briefly.
- **Practical strategy / 实际策略**：keep the phone plugged in (charger or power bank). Termux:Boot restores the tmux session after reboot.
- **Monitoring / 监控**：`scripts/monitor-battery.sh` logs battery% + process CPU ticks every hour for 5 days. Adjust `MAX_SAMPLES` and `INTERVAL` to fit your needs.

> 索尼 Xperia 1 III 息屏时 Termux HA + 隧道合计约 2–4% CPU，每小时耗电约 **5–8%**。操作屏幕/语音控制时会短暂飙到 ~15%/h。实际使用建议一直插着充电器，重启后 Termux:Boot 会自动拉起 tmux 会话。

---

## Architecture / 拓扑

```
┌──────────────────────────────────────┐
│  Android phone (Termux)              │
│  ┌────────────────────────────────┐  │
│  │  Home Assistant :8123          │  │
│  │  (udocker container)           │  │
│  └───────────┬────────────────────┘  │
│              │                        │
│  ┌───────────▼────────────────────┐  │
│  │  chisel reverse tunnel client  │  │
│  │  wss://<your-server>/<path>    │  │
│  └───────────┬────────────────────┘  │
└──────────────│───────────────────────┘
               │  outbound HTTPS (443)
               │  via home Wi‑Fi / mobile data
               ▼
┌──────────────────────────────────────┐
│  Your server / VPS                   │
│  ┌────────────────────────────────┐  │
│  │  nginx → chisel server :7777   │  │
│  └───────────┬────────────────────┘  │
│              │                        │
│  ┌───────────▼────────────────────┐  │
│  │  nginx HTTPS reverse proxy     │  │
│  │  /api/google_assistant → :18123│  │
│  └────────────────────────────────┘  │
└──────────────│───────────────────────┘
               │  HTTPS
               ▼
┌──────────────────────────────────────┐
│  Google Home / Actions Console       │
│  Cloud-to-cloud integration          │
│  OAuth → Smart Home SYNC/QUERY/EXEC  │
└──────────────────────────────────────┘
```

---

## Directory / 目录结构

```
ha/
├── .chisel-auth.example      # template for tunnel credentials
├── .env.example              # template for Google Home env vars
├── .gitignore
├── README.md
├── boot/
│   ├── start-ha              # Termux:Boot entry — tmux HA + tunnel
│   └── wait-and-tunnel.sh    # waits for HA HTTP ready, then starts tunnel
├── bootstrap/
│   ├── 01_termux_pkgs.sh     # install base packages
│   ├── 02_clone_base.sh      # clone HomeAssistant-Termux
│   └── 03_patch_base.sh      # apply patches (platform + image mirror)
├── config/
│   ├── configuration.example.yaml  # HA config template
│   └── scripts.yaml                # voice script template
├── lib/
│   └── utils.sh              # shared functions (logging, backup, get_lan_ip, …)
└── scripts/
    ├── install.sh            # one-shot install (idempotent)
    ├── start-ha.sh           # start HA (foreground, Ctrl+C to stop)
    ├── stop-ha.sh            # stop HA
    ├── check-ha.sh           # health check
    ├── show-version.sh       # version info
    ├── repair.sh             # auto diagnose & repair
    ├── clean.sh              # selective cleanup
    ├── monitor-battery.sh    # 5-day battery/CPU logger
    ├── run-tunnel-ha.sh      # chisel reverse tunnel w/ watchdog
    ├── patch-container.sh    # container compat patches
    ├── patch-xiaomi-home.sh  # Xiaomi Home compat patches (B–F)
    ├── patch-midea.sh        # Midea AC compat patches
    ├── reinstall-xiaomi-home.sh
    ├── reinstall-midea.sh
    ├── setup-google-home.sh  # Google Home bridge setup wizard
    └── discover-midea-lan.sh # Midea LAN device discovery
```

---

## Quick Start / 快速开始

### Prerequisites / 前提

- Android phone with Termux + Termux:Boot installed
- ADB whitelist: `com.termux`, `com.termux.boot`
- Phone on Wi‑Fi long-term (or mobile data with public IP)
- A server/VPS with nginx + chisel server for the reverse tunnel
- (Optional) A Google Cloud project for Google Home bridging

### Setup / 部署

```bash
# 1. Clone this template
git clone <your-fork-url> ~/ha
cd ~/ha

# 2. Create your own credential files from examples
cp .chisel-auth.example ~/ha/.chisel-auth
cp .env.example ~/ha/.google_home_env
# → Edit both files with your real values

# 3. Install
bash scripts/install.sh

# 4. Start
bash scripts/start-ha.sh

# 5. Check
bash scripts/check-ha.sh
```

Open `http://<phone-ip>:8123` in a browser to access the HA UI.

### Boot auto-start / 开机自启

```bash
mkdir -p ~/.termux/boot
cp ~/ha/boot/* ~/.termux/boot/
chmod +x ~/.termux/boot/*
```

After reboot, Termux:Boot creates a tmux session `ha`:
- Window 0: HA process
- Window 1: reverse tunnel (waits for HA HTTP ready first)

---

## Required Non-repo Files / 必需的非仓库文件

| File / 文件 | Purpose / 说明 |
|-------------|----------------|
| `~/ha/.chisel-auth` | Tunnel host, IP, path, auth token (copy from `.chisel-auth.example`) |
| `~/ha/.google_home_env` | GCP project ID, domain, SA email (copy from `.env.example`) |
| `~/HomeAssistant-Termux/haconfig/google_service_account.json` | GCP SA key (gitignored, generated by `setup-google-home.sh`) |
| `~/HomeAssistant-Termux/haconfig/configuration.yaml` | Your HA config (reference `config/configuration.example.yaml`) |

---

## Patches / 补丁说明

Startup scripts apply these patches automatically (all idempotent / 均幂等):

| # | Patch | Script | What it does |
|---|-------|--------|---------------|
| 1 | udocker platform | `bootstrap/03_patch_base.sh` | Add `--platform=linux/arm64` |
| 2 | Docker mirror | `bootstrap/03_patch_base.sh` | Pin to Docker Hub |
| 3 | ifaddr EACCES | `patch-container.sh` | Tolerate Android `getifaddrs()` permission errors |
| B | Xiaomi psutil | `patch-xiaomi-home.sh` | `psutil.net_if_addrs()` EACCES → try/except |
| C | Xiaomi mDNS | `patch-xiaomi-home.sh` | Short-circuit `MipsService.init_async` (proot SIGSEGV) |
| D | Xiaomi ping | `patch-xiaomi-home.sh` | Short-circuit `__ping_async` (ICMP raw socket SIGSEGV) |
| E | Xiaomi init_async | `patch-xiaomi-home.sh` | Skip all startup network probes |
| F | Xiaomi OAuth URL | `patch-xiaomi-home.sh` | Rewrite `OAUTH_REDIRECT_URL` → phone LAN IP |
| A | Midea ifaddr | `patch-midea.sh` | Tolerate `getifaddrs` EACCES in Midea integration |

See individual patch scripts for detailed comments.

---

## Google Home Bridge / Google Home 桥接

1. Create a Google Cloud project and a Developer Console project (both must share the same project ID).
2. Run `bash scripts/setup-google-home.sh` — it walks through GCP project creation, SA key generation, HomeGraph API, and Actions Console configuration.
3. Edit `~/HomeAssistant-Termux/haconfig/configuration.yaml` referencing `config/configuration.example.yaml`.
4. Ensure your reverse tunnel delivers `https://<your-domain>/api/google_assistant` to HA.

### Common pitfalls / 常见坑

See the troubleshooting table in `scripts/setup-google-home.sh` — covers OAuth, HomeGraph 404, entity exposure, humidifier UI issues, Cloudflare Tunnel, and more (14 documented issues).

---

## Optional Integrations / 可选集成

```bash
bash scripts/reinstall-xiaomi-home.sh   # Xiaomi Home (default)
bash scripts/reinstall-midea.sh         # Midea AC / water heater / washer
```

---

## Maintenance / 日常维护

```bash
bash scripts/start-ha.sh       # start (foreground logs, Ctrl+C to stop)
bash scripts/stop-ha.sh        # stop
bash scripts/check-ha.sh       # health check
bash scripts/show-version.sh   # versions
bash scripts/repair.sh         # auto-diagnose & repair
bash scripts/clean.sh          # cleanup options
```

---

## Security / 安全注意事项

- **Never commit** `.chisel-auth`, `.google_home_env`, `google_service_account.json`, or any file containing real credentials.
- All scripts read secrets from gitignored files; they will fail with a clear error message if the file is missing.
- Use `.example` files as templates — copy, edit, keep gitignored.
- Review `.gitignore` before adding new files to the repository.

---

## License / 许可

MIT
