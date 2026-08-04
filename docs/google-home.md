# Google Home 桥接

[返回 README](../README.md)

## 当前状态

Home Assistant 的手动 Google Assistant 集成需要一个可从公网访问、具有有效 SSL 证书的主机名。
Google 智能家居项目现在由 **Google Home Developer Console** 管理。

仓库中的 `scripts/setup-google-home.sh` 编写于旧工作流时期，包含 ngrok、Actions on Google Console、
GCP 项目和 Service Account 自动化。Actions Console 已弃用并变为只读，因此该脚本目前不应作为正式的一键向导。

## 推荐文档

- Home Assistant：<https://www.home-assistant.io/integrations/google_assistant/>
- Google Home Cloud-to-cloud：<https://developers.home.google.com/cloud-to-cloud/integration/create>

## 当前流程概览

1. 准备稳定的公网 HTTPS Home Assistant 地址。
2. 在 Google Home Developer Console 创建项目。
3. 添加 Cloud-to-cloud integration。
4. 配置 Account Linking：
   - Authorization URL：`https://你的域名/auth/authorize`
   - Token URL：`https://你的域名/auth/token`
5. 配置 Cloud fulfillment URL：
   - `https://你的域名/api/google_assistant`
6. 在 Google Cloud 项目中启用 HomeGraph API。
7. 创建 Service Account，并把 JSON 密钥安全保存到 Home Assistant 配置目录。
8. 在 `configuration.yaml` 中添加 `google_assistant` 配置。
9. 在 Google Home App 中关联测试服务并同步设备。

Google Home Developer Console 项目和 Google Cloud 项目 ID 应保持一致，否则 `request_sync` 或
`report_state` 可能失败。

## Home Assistant 最小示例

```yaml
google_assistant:
  project_id: YOUR_PROJECT_ID
  service_account: !include google_service_account.json
  report_state: true
  expose_by_default: false
  entity_config:
    light.example_light:
      expose: true
      name: Example Light
```

Service Account 文件：

```text
~/HomeAssistant-Termux/haconfig/google_service_account.json
```

将其视同密码，不要提交到 GitHub。

## 验证公网路由

访问：

```text
https://你的域名/api/google_assistant
```

直接 GET 正常可能返回：

```text
405: Method Not Allowed
```

这表示请求已经到达 Home Assistant，但不代表 Account Linking 已全部完成。

## 隧道选择

Google Home 只要求最终存在稳定、可访问、有效 HTTPS 的 Home Assistant 地址。可以使用：

- Chisel + VPS + Nginx
- ngrok 静态域名
- Cloudflare Tunnel
- 自有公网 IP + 反向代理

隧道不会替你完成 OAuth Account Linking。

## 常见错误

### HomeGraph 404

检查 HomeGraph API、Service Account 权限，以及 Developer Console 与 GCP 的 Project ID 是否一致。

### Account Linking 失败

确认：

- `external_url` 与实际 HTTPS 地址一致
- `/auth/authorize` 和 `/auth/token` 可从公网访问
- 反向代理正确传递 `Host`、`X-Forwarded-For`、`X-Forwarded-Proto`
- Home Assistant `trusted_proxies` 与代理拓扑匹配

### 找不到测试服务

在 Developer Console 保存最新测试版本，并确认当前 Google 账号是项目成员或测试账号。

## 安全

- Service Account JSON 视同密码。
- 不要公开 Home Assistant 管理端口。
- 推荐 `expose_by_default: false`，只暴露必要实体。
- Google Home 桥接不能替代本地控制和故障回退方案。
