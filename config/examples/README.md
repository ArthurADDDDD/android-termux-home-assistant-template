# 设备专用配置示例
#
# 这些文件包含 Google Home、热水器、加湿器等设备相关的示例，不要直接放进
# 默认配置。需要时，把对应的 YAML 段复制到你的
#   ~/HomeAssistant-Termux/haconfig/configuration.yaml
# 并替换所有 YOUR_* / <...> 占位符。

| 文件 | 用途 |
| --- | --- |
| google-home-example.yaml | Google Home / google_assistant 桥接配置 |
| water-heater-thermostat-example.yaml | Midea 热水器 → Google Home 温控器（generic_thermostat 包装） |
| humidifier-switch-example.yaml | 加湿器辅助开关（绕开 Google Home App UI bug） |

语音组合脚本模板见上级目录 `config/scripts.yaml`（会被安装脚本复制到 haconfig，
默认配置通过 `script: !include scripts.yaml` 引入）。
