# 仓库优化建议

> **状态：已执行**（对应仓库改名 `home-assistant-termux-toolkit` 的优化提交）。
> 本文档是优化计划的历史记录，下文中的“当前仓库发现的实质问题”绝大多数已在本次优化中修复。
> 如需了解现状，以 README 与 docs/ 下的文档为准。

## 推荐仓库名

```text
home-assistant-termux-toolkit
```

当前仓库并不只是一个模板。它已经包含安装、启动、自启、修复、健康检查、隧道 watchdog 和第三方集成补丁，
因此 `toolkit` 比 `template` 更符合实际，也保留了最重要的搜索关键词：Home Assistant 与 Termux。

备选名称：

```text
android-home-assistant-toolkit
termux-home-assistant-toolkit
```

## README 展示名称

```text
Home Assistant Termux Toolkit
```

副标题：

```text
把闲置 Android 手机变成一台无需 Root 的 Home Assistant 主机
```

## GitHub About 简介

推荐中文版：

```text
在 Android / Termux 上运行 Home Assistant Container：安装、自启、修复、反向隧道及 Xiaomi/Midea/Google Home 兼容工具。
```

英文版：

```text
Run Home Assistant Container on Android with Termux + udocker, including install, boot, repair, reverse tunnels, and Xiaomi/Midea/Google Home helpers.
```

## Topics

```text
home-assistant
termux
android
udocker
home-automation
smart-home
self-hosted
xiaomi-home
midea
google-home
chisel
arm64
```

## 推荐仓库结构

```text
.
├── README.md                  # 默认中文
├── README.en.md               # 英文
├── LICENSE
├── boot/
├── bootstrap/
├── config/
│   ├── configuration.example.yaml   # 只保留安全的最小配置
│   ├── scripts.yaml
│   └── examples/                    # Google Home、热水器、加湿器等高级示例
├── docs/
│   ├── faq.md
│   ├── google-home.md
│   └── remote-access.md
├── lib/
└── scripts/
```

## 当前仓库发现的实质问题

1. `scripts/install.sh` 复制 `config/configuration.yaml`，但仓库只有
   `config/configuration.example.yaml`，安装会在这里失败。
2. 默认配置示例混入 Google Home、热水器、加湿器占位符，不适合作为所有用户的首次启动配置。
3. 主配置引用 `scripts.yaml`，安装脚本却没有把它复制到 Home Assistant 配置目录。
4. Termux:Boot 脚本依赖 `tmux`，基础包脚本没有安装 `tmux`。
5. 脚本还使用 `ssh`、`ss`、`ifconfig`、`netstat`，基础包列表没有完整覆盖相应工具。
6. README 把 VPS 和隧道写成安装前置条件，但本地运行 Home Assistant 并不需要它们。
7. README 主架构使用 Chisel，Google Home 向导却固定使用 ngrok，用户会误以为两者是同一条流程。
8. `scripts/setup-google-home.sh` 仍使用 Actions on Google Console 的旧页面和术语；当前应迁移到
   Google Home Developer Console。
9. Chisel 客户端包含 `--tls-skip-verify`，不应作为生产环境默认配置。
10. README 把单台 Xperia 的耗电测试写得像通用指标，建议移到“实测记录”。
11. 仓库声明 MIT，但没有实际 `LICENSE` 文件。
12. 当前脚本强制 `linux/arm64`，应在安装前明确架构要求。
13. `boot/start-ha` 的注释写“SSH 反向隧道”，实际启动的是 Chisel。
14. 当前项目更准确的安装类型表述是“基于官方 Home Assistant Container 镜像的非官方 Android/udocker 运行方式”，
    而不是直接把它描述成官方 Android Home Assistant Core 安装。

## 建议优先级

### 必须先修

- 安装脚本的配置文件路径
- 最小配置模板与设备示例拆分
- `scripts.yaml` 部署
- `tmux` 等基础依赖
- Google Home 旧控制台说明
- 正式 `LICENSE`

### 第二批

- 重写 Google Home 向导
- 给 Chisel 增加服务端示例或明确只提供客户端
- 移除 `--tls-skip-verify`
- 将 Xiaomi Home 改成可选安装，而不是所有用户默认安装
- 增加 CI：`bash -n`、ShellCheck、secret scan
