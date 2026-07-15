# 九木统一后端架构与仓库关系

> 状态：现行架构基线  
> 审阅日期：2026-07-15  
> 后端依据：[`Ljm1023666/ninewood`](https://github.com/Ljm1023666/ninewood) `master@218025b656f01c4c1a774a2fc232d0b638cc0674`  
> iOS 依据：本仓库当前工作区  
> 适用端：Web、Windows Electron、iOS，以及规划中的 macOS、Android

## 1. 结论

`ninewood/server` 是九木所有终端唯一的业务后端和数据权威。`ninewood/client-react`、本 iOS 工程、未来 macOS 与 Android 都是同一平台的不同客户端，而不是四套产品、四套账号或四套数据库。

```text
Web / Windows Electron ─┐
iOS                    ├── HTTPS + Socket.IO ── Ninewood Server ── PostgreSQL
macOS                  ┤                              ├──────────── Redis（可选）
Android                ┘                              ├──────────── 对象/静态文件
                                                      └──────────── AI、短信、验证码等外部服务
```

统一后端意味着：

- 同一个用户 ID、账号、认证等级、余额和信用数据；
- 同一个需求、申请、订单、消息、回运行实例及状态机；
- 同一套权限、资金、结算、隐私和风控规则；
- 客户端只能表达和发起行为，不能各自复制业务真相；
- 各端可以有不同交互、导航和信息密度，但不能发明不同业务语义。

## 2. 两个仓库的职责

| 仓库/目录 | 权威职责 | 不应承担 |
|---|---|---|
| `ninewood/server` | 数据模型、鉴权授权、状态迁移、资金事务、幂等、审计、定时任务、Socket 事件、公开 API 契约 | 某一客户端专属的页面状态或视觉规则 |
| `ninewood/client-react` | Web 与 Windows Electron 的桌面交互、宽屏工作台、浏览器会话适配 | 作为其他客户端的接口规范来源；前端 TypeScript 类型不是后端契约 |
| `jiumu`（本仓库） | 原生 iOS 体验、系统能力接入、Swift DTO 映射、本地草稿与非权威缓存 | 本地假登录、假余额、假订单状态、独立数据库或另建业务后端 |
| 未来 macOS | 桌面原生体验、窗口/菜单/拖放/多场景；复用可共享的 Swift 网络与领域包 | 直接复用 iPhone 页面布局；复制一套后端逻辑 |
| 未来 Android | Android 原生体验、系统通知/权限/后台机制；生成或维护 Kotlin SDK | 从 iOS DTO 手工翻译契约；复制一套后端逻辑 |

### 2.1 权威顺序

遇到冲突时按以下顺序处理：

1. 已批准的产品/领域 ADR；
2. 版本化 OpenAPI 与事件契约；
3. `ninewood/server` 的实际路由、校验和事务实现；
4. 契约测试；
5. 各客户端实现；
6. 页面文案、原型数据和截图。

目前第 2 项尚未完整建立，所以短期审计必须以固定 Git commit 的服务端代码为准，不能只看 Swagger 页面或 React 调用代码。

## 3. 已验证的服务端结构

远端仓库是 pnpm monorepo：

```text
ninewood/
├── server/                 Express + Prisma + PostgreSQL + Socket.IO
│   ├── src/index.ts        路由挂载、CORS、限流、Socket、cron
│   ├── src/routes/         HTTP 边界
│   ├── src/services/       业务规则与事务
│   ├── src/middleware/     鉴权、上传、限流、错误处理
│   └── prisma/schema.prisma
└── client-react/           React + Vite + Electron
    └── src/api/            Web 客户端适配层
```

服务端主资源包括 `Auth`、`User`、`Demand`、`Order`、`Message`、`Wallet`、`ServiceCard`、`Loop`、`Circle`、`Review`、`Region`、`Tag`、`Certification` 等。iOS 已手写接入其中一部分，但当前还不是由契约生成的 SDK。

## 4. 统一身份与会话

服务端当前支持两种 JWT 传递方式：

- Web：生产环境优先使用 `HttpOnly`、`Secure`、`SameSite=Lax` Cookie；
- 原生端：使用 `Authorization: Bearer <JWT>`。

登录接口同时写 Cookie 并返回 `{ token, user }`，因此原生端可以使用返回的 token。平台规范：

- iOS/macOS 存 Keychain；Android 存 Keystore 加密后的凭据；
- Web 不把 token 长期放 localStorage；
- 401 表示会话不可再用，清理本端会话并回到登录；
- 网络超时、TLS 失败、5xx 不等于 401，不得清除账号或伪装为离线登录；
- 当前 JWT 有效期为 7 天，尚无 refresh-token 轮换机制；长期需要补齐短 access token + 可撤销 refresh token。

## 5. 统一业务状态

以下内容只能由后端确定：

- 需求是否公开、冻结、满员、已正式接单；
- 申请人是否获得沟通资格、沟通窗口何时开始/结束；
- 谁是正式接单者；
- 订单能否付款、完成、验收、拒付、取消；
- 钱包余额、托管金额、退款比例、结算结果；
- 回类型、运行状态、验证结果和可见事件；
- 未读数、消息权限、认证权限和隐私裁剪。

客户端可以根据服务端状态计算展示，但不得在本地完成状态迁移。例如点击“确认验收”后，只有服务端返回成功并重新同步订单，UI 才能进入完成态。

## 6. 环境与地址

### 6.1 目标环境

| 环境 | 用途 | 数据 | 客户端入口 |
|---|---|---|---|
| Local | 后端开发者快速测试 | 可重置种子数据 | Web 可代理 localhost；原生端仅在明确联调 scheme 使用 |
| Integration | 所有客户端日常联调 | 可重置、稳定测试账号 | 固定 HTTPS 域名，部署每个合并后的后端版本 |
| Staging | 发布候选、迁移与端到端验收 | 脱敏或专用数据 | 与生产同拓扑、独立密钥和数据库 |
| Production | 真实用户 | 生产数据 | 固定 HTTPS/API 域名 |

本地假数据不属于运行环境。Fixture 只允许用于单元测试、SwiftUI Preview、截图测试和服务端 seed；不能通过登录页进入一个看似真实的离线业务界面。

### 6.2 当前部署事实（2026-07）

- **唯一业务后端**：`ninewood/server`，与 Web/Electron 共用；本机不跑业务库。
- **云端库已就绪**：Prisma 迁移齐全；生产/联调库已含完整种子与业务数据（用户、需求、标签、自然回定义/运行等），不再按“空库原型”描述。
- **旧死 IP** `121.40.158.46` 已废弃；历史文档里的冲突 IP 不得再写入客户端常量。
- Ninewood 已在现行 ECS 上接管默认 `80/443`（同机其它站点如需共存，靠 `server_name` 区分）。
- App 正式入口：`https://tothetomorrow.com/api`；Debug 仅允许 HTTPS 的 `JIUMU_API_BASE`，禁止明文 IP / HTTP fallback。
- 运维待补：域名 A 记录与 TLS 证书必须指向现行 ECS；后端应暴露 `/version`（Git SHA + contract version）。Web Vite proxy 端口与远端 README 若仍不一致，属 Web 仓问题，不影响“单一后端”口径。

因此 IP、端口和临时目录不能作为客户端常量。客户端只使用环境清单中的 HTTPS 域名；端口、实例和数据库均由网关/运维隐藏。

### 6.3 建议的稳定入口

- API（现行）：`https://tothetomorrow.com/api`
- API（远期拆分）：`https://api.tothetomorrow.com/v1`
- Socket.IO：同一主机的 `/socket.io`
- 上传资源：由 API 返回完整 HTTPS URL 或稳定 CDN URL
- Web：`https://tothetomorrow.com`

## 7. 当前 iOS 与后端的契合度

| 能力 | 当前 iOS | 远端后端 | 判定 |
|---|---|---|---|
| 手机号密码登录 | `/auth/login` + Bearer + Keychain | 支持 | 主路径一致 |
| 会话恢复 | `/auth/me` | 支持 | 主路径一致；无 refresh token |
| 需求搜索/详情 | `/demands/search`、`/demands/:id` | 支持 | 需契约测试字段与分页 |
| 发布需求 | multipart `/demands` | 支持 | 缺图片、定位、幂等键、完整字段 |
| 两段式请求接单 | `/demands/:id/request` | 支持 | 一致 |
| 正式接单 | `/demands/:id/accept/:applicantId` | 支持 | 一致 |
| iOS `OrderService.create` | `POST /orders` | 后端已返回 410 | 已从 iOS 服务层删除 |
| 订单动作 | `/orders/:id/*` | 支持 | 缺服务端动作能力投影和幂等 |
| 消息 REST | `/messages/*` | 支持 | 基础一致；分页 DTO 需核验 |
| 实时消息 | 未接 | Socket.IO 已有 | 阻塞完整聊天体验 |
| 钱包 | `/wallet/balance`、`ledger` | 支持点数钱包 | 必须明确当前不是法币支付 |
| 自然回 | `/loops/*` | 支持；云端已有定义与运行数据 | iOS 已接地回轻路径；DTO 手写，需契约固化；天回不对人搜 |
| Captcha | 期待统一 envelope | `/captcha` 返回裸 JSON | 契约不一致 |
| 健康检查 | 直接解析裸 JSON | `/health/services` 返回裸 JSON | 当前一致，但不属于业务 envelope |

## 8. 关键架构决策

### 8.1 不为每个客户端建立独立业务后端

不采用 iOS Server、Android Server 等各自持有状态的模式。若未来某端需要聚合，可建立无状态的 BFF/GraphQL 聚合层，但它不能拥有订单、钱包或权限真相。

### 8.2 领域模型与传输模型分离

服务端 schema、HTTP DTO、Swift/Kotlin/TypeScript 领域模型不是同一层：

```text
Prisma Model → Server Response DTO → OpenAPI Schema → Generated Transport DTO
                                                    → Client Mapper → Client Domain Model → UI State
```

客户端不得直接把 Prisma 字段全量复制进 UI，也不得用容错 DTO 吞掉契约错误。

### 8.3 平台差异放在适配器，不放在业务规则

| 差异 | 适配层 |
|---|---|
| Cookie vs Bearer | Auth transport adapter |
| APNs vs FCM vs Web Notification | Notification gateway + device-token API |
| Keychain vs Keystore | Secure credential store |
| Photos/Camera/File picker | Upload adapter |
| Universal Links/App Links/Web URL | Shared route manifest + platform router |
| 前后台与窗口生命周期 | Sync coordinator |

### 8.4 版本身份必须可观测

后端应提供无需鉴权的 `/api/version`：

```json
{
  "service": "ninewood-api",
  "gitSha": "218025b...",
  "buildTime": "2026-07-15T00:00:00Z",
  "contractVersion": "1.0.0",
  "environment": "staging"
}
```

客户端诊断页记录 App 版本、平台、API base、contractVersion、请求 ID，但绝不记录 token、密码、精确位置和私信内容。

## 9. 禁止事项

- 禁止客户端以 MockData 替代登录失败或云端不可用；
- 禁止各端自行计算最终余额、结算或倒计时真相；
- 禁止把远端 React 类型当作共享契约；
- 禁止默认使用裸 IP、HTTP 或关闭 TLS 校验；
- 禁止客户端直接连接 PostgreSQL/Redis；
- 禁止在两个仓库分别手改同一字段而没有契约变更；
- 禁止用未知枚举默认映射成“成功/完成”；
- 禁止线上版本无法追溯到后端 commit 和契约版本。

## 10. 下一步

1. 在 `ninewood` 建立版本化 OpenAPI/事件契约与 CI；
2. 修复本文列出的 response、端口、部署环境漂移；
3. 建 Integration 与 Staging 两个 HTTPS 环境；
4. iOS 以生成 DTO 或严格契约测试替代手写猜测；
5. 按核心闭环逐个 vertical slice 联调，而不是各端先画完整 UI；
6. Socket、Push、幂等、请求 ID、服务端时间、版本端点作为跨端基础设施优先完成。
