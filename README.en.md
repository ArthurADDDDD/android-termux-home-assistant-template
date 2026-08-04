# Home Assistant Termux Toolkit

> Run Home Assistant Container on Android with Termux + udocker — install, boot, repair, reverse tunnels, and Xiaomi/Midea/Google Home helpers.

[中文说明](README.md)

This repository is a deployment and maintenance toolkit for running the official
`homeassistant/home-assistant:stable` container image on Android through Termux and `udocker`.
It builds on [HomeAssistant-Termux](https://github.com/huytungst/HomeAssistant-Termux) and adds
installation, boot automation, health checks, repair tools, reverse-tunnel helpers, and
compatibility patches for Xiaomi Home, Midea, and Google Home workflows.

> **This is an unofficial Android setup.** It runs the Home Assistant **Container** image under
> Termux + udocker — **no Supervisor and no Add-ons**. It is intended for technical users who are
> comfortable troubleshooting Android, Termux, containers, and networking.

The public repository is sanitized and contains no real domains, IP addresses, tokens, service
account keys, device IDs, or private Home Assistant configuration.

## Key points

- **No root**: everything runs in the Termux user space.
- **Termux + udocker**: container-based; reinstall and repair are supported.
- **`arm64/aarch64` only**: the scripts pin the `linux/arm64` image.
- **No VPS, domain, or tunnel needed for local use**: just open `http://<phone-lan-ip>:8123`.
- **Chisel, ngrok, and Google Home are optional**: Home Assistant works without any tunnel.

## Features and status

| Feature | Status | Notes |
| --- | --- | --- |
| Home Assistant container install | Included | Termux + udocker; targets `arm64/aarch64` |
| Start, stop, health check, repair | Included | Separate maintenance scripts |
| Boot startup | Included | Termux:Boot + tmux |
| Xiaomi Home patches | Included | Version-sensitive Android/proot compatibility patches |
| Midea helpers | Included | Installation, discovery, and runtime patches |
| Chisel reverse-tunnel client | Optional | VPS, server config, Nginx, and client binary are not bundled |
| Google Home bridge | Optional | Use the Google Home Developer Console documentation |
| Battery/process monitor | Included | Sampling interval and duration are configurable |

## Good fit / not a good fit

Good fit:

- A spare, always-powered, 64-bit Android phone.
- Wi-Fi and cloud devices that do not rely on direct hardware passthrough.
- You accept no Supervisor and no Add-ons.
- You can troubleshoot through SSH, Termux, or logs.

Not a good fit:

- You need official support, one-click upgrades, or Add-ons.
- You depend on USB, Bluetooth, Z-Wave, Thread, native mDNS, or low-level networking.
- The OS kills the app in the background and vendor power limits cannot be disabled.
- You need enterprise-grade reliability, or this is your only home-critical control node.

## Tested environment

- Sony Xperia 1 III (XQ-BC72)
- Android 14
- `arm64-v8a / aarch64`
- Termux + Termux:Boot
- udocker
- No root

Termux supports Android 7 and newer, but this toolkit has only been fully tested on the environment
above. The scripts force the `linux/arm64` image platform and are not ready for 32-bit ARM or x86
Android devices.

## Architecture

```text
Android phone
└── Termux
    ├── udocker
    │   └── Home Assistant Container :8123
    ├── Termux:Boot + tmux
    ├── Android/proot compatibility patches
    └── Optional Chisel, ngrok, or another HTTPS tunnel
                         │
                         ├── Browser / Home Assistant app
                         └── Optional Google Home Cloud-to-cloud
```

A local Home Assistant installation does not require a VPS, domain, or public IP. Those are only
needed for remote access or a manual Google Home bridge.

# Quick start

## 1. Install Termux

Use a stable Termux build from F-Droid or the official GitHub releases. Termux and all plugin apps,
including Termux:Boot and Termux:API, must come from the same source and signing key.

Disable battery optimization for Termux and Termux:Boot, then update packages:

```bash
pkg update && pkg upgrade -y
uname -m
```

The toolkit expects `aarch64`; other architectures are not supported and the installer will refuse
to continue.

## 2. Clone

```bash
git clone https://github.com/ArthurADDDDD/home-assistant-termux-toolkit.git ~/ha
cd ~/ha
```

## 3. Install

```bash
bash scripts/install.sh
```

The installer will:

1. Install Termux base dependencies (including tmux, openssh, iproute2, net-tools, and more).
2. Clone or update `HomeAssistant-Termux`.
3. Apply udocker and image compatibility patches.
4. Deploy Home Assistant config (`configuration.yaml` and `scripts.yaml`), never overwriting an
   existing user config.
5. Install Xiaomi Home by default (skip with `SKIP_XIAOMI_HOME=1 bash scripts/install.sh`).
6. Pull the Home Assistant stable image and create the container.

Templates worth reviewing before installation:

- `config/configuration.example.yaml` — minimal safe config, usable on first boot.
- `config/scripts.yaml` — voice-combo script template.
- `config/examples/` — device-specific examples (Google Home, water heater, humidifier).

## 4. Start and check

```bash
bash scripts/start-ha.sh
```

In another Termux session:

```bash
bash scripts/check-ha.sh
```

Open:

```text
http://<phone-lan-ip>:8123
```

Complete Home Assistant onboarding and verify local operation before adding tunnels or optional
integrations.

## 5. Boot startup

`tmux` is already installed by the bootstrap. Next:

```bash
mkdir -p ~/.termux/boot
cp ~/ha/boot/* ~/.termux/boot/
chmod +x ~/.termux/boot/*
```

Open Termux:Boot once and reboot to test. The default boot script creates a `tmux` session named
`ha`:

- Window 0: Home Assistant (always starts).
- Window 1: **optional Chisel tunnel** — created only when `~/ha/.chisel-auth` is configured.

Home Assistant boots normally even when no tunnel is configured; it just stays LAN-only.

# Optional features

## Xiaomi Home

```bash
bash scripts/reinstall-xiaomi-home.sh
```

The patches modify third-party integration code and may need updates after upstream releases.
Back up your configuration before reinstallation or patching.

## Midea

```bash
bash scripts/reinstall-midea.sh
bash scripts/discover-midea-lan.sh
```

Android may restrict interfaces, broadcasts, raw sockets, and mDNS. Manual IP, token, or cloud
setup may be required when discovery fails.

## Remote access (optional)

**No tunnel is required for local use.** For public access, see
[Remote access and Chisel](docs/remote-access.md). The repository contains a Chisel client and
watchdog, not the complete VPS/Nginx/Chisel Server deployment. Other options (Home Assistant Cloud,
Tailscale, Cloudflare Tunnel, ngrok) are covered in the document.

## Google Home (optional)

See [Google Home bridge](docs/google-home.md).

Google has moved smart-home project management to the Google Home Developer Console. The existing
`scripts/setup-google-home.sh` still represents an older ngrok and Actions Console workflow and is
**deprecated** — treat it as a reference, not a one-click entry point.

# Maintenance

```bash
bash scripts/start-ha.sh
bash scripts/stop-ha.sh
bash scripts/check-ha.sh
bash scripts/show-version.sh
bash scripts/repair.sh
bash scripts/clean.sh
bash scripts/monitor-battery.sh
```

Update the toolkit and reapply repairs:

```bash
cd ~/ha
git pull --ff-only
bash scripts/repair.sh
bash scripts/check-ha.sh
```

Back up `~/HomeAssistant-Termux/haconfig` before upgrades.

# Directory layout

```text
.
├── README.md                # default (Chinese)
├── README.en.md             # English
├── LICENSE
├── boot/                    # Termux:Boot entry (boot startup)
├── bootstrap/               # Termux packages, upstream sync, base patches
├── config/
│   ├── configuration.example.yaml   # minimal safe config template
│   ├── scripts.yaml                 # voice-combo script template
│   └── examples/                    # device examples (Google Home, water heater, humidifier)
├── docs/
│   ├── faq.md
│   ├── google-home.md
│   └── remote-access.md
├── lib/                     # shared shell utilities
└── scripts/                 # install, start, repair, integration, and tunnel scripts
```

See [FAQ](docs/faq.md) for more.

# Security

- Never commit `.chisel-auth`, `.google_home_env`, service-account JSON, or private HA config.
- Never expose port 8123 directly to the internet without authentication.
- Use HTTPS, strong authentication, and least privilege for remote access.
- Remove `--tls-skip-verify` and use a valid certificate in production (see
  [Remote access](docs/remote-access.md)).
- Back up before patching third-party integrations.
- Do not rely on this project as the sole control system for safety-critical devices.

# Acknowledgments

- [Home Assistant](https://www.home-assistant.io/)
- [Termux](https://github.com/termux/termux-app)
- [HomeAssistant-Termux](https://github.com/huytungst/HomeAssistant-Termux)
- [udocker](https://github.com/indigo-dc/udocker)
- [Xiaomi Home for Home Assistant](https://github.com/XiaoMi/ha_xiaomi_home)
- [Chisel](https://github.com/jpillora/chisel)

# License

[MIT](LICENSE)
