# 九木 API 与事件契约治理规范

> 本文定义所有客户端和 `ninewood/server` 共同遵守的契约流程。  
> 服务端代码仓库是实现权威；版本化契约是协作权威。

## 1. 为什么必须契约优先

当前 Web 和 iOS 都通过手写客户端调用 Express 路由。此模式在单端开发时速度快，但多端并行后会出现：字段漂移、分页外形不同、裸 JSON 与 envelope 混用、废弃路由仍被调用、枚举新增后旧端误判、线上部署版本不可知。

契约治理目标不是生成漂亮文档，而是让一次后端变更在合并前就能回答：

- 哪些客户端会受影响；
- 是兼容变更还是破坏性变更；
- 请求、响应、错误和事件的精确外形是什么；
- 客户端能否生成并编译；
- 旧版本 App 在灰度期是否仍能工作。

## 2. 契约资产

建议在 `ninewood` 新增：

```text
contracts/
├── openapi.yaml                 HTTP API 权威契约
├── asyncapi.yaml                Socket.IO/异步事件契约
├── schemas/                     可复用 JSON Schema
├── examples/                    脱敏请求/响应样例
├── changelog.md                 契约变化
└── compatibility-policy.md      兼容窗口
```

服务端路由与 Zod schema 应生成或校验 OpenAPI。只写 JSDoc 而不做 CI 校验不够，因为注释会与实现漂移。

## 3. HTTP 统一规则

### 3.1 URL

- 生产 API 使用 HTTPS；
- 对外基路径版本化，如 `/v1`；
- 资源使用复数名词；
- 动作端点只用于无法表达为资源状态的命令；
- ID 必须 URL encode，客户端不能直接拼接用户输入。

### 3.2 成功响应

业务 API 统一使用：

```json
{
  "code": 200,
  "message": "ok",
  "data": {},
  "timestamp": 1784044800000,
  "requestId": "req_..."
}
```

规则：

- HTTP status 与 `code` 一致；
- `data` 的 schema 必须明确；
- 无返回值用 `data: null`，客户端使用 `EmptyResponse?`，不得尝试从 `null` 解码空对象；
- `timestamp` 是服务端毫秒时间；
- 每个响应带 `requestId`，便于跨端排障；
- 健康和版本端点可以使用独立 schema，但必须在 OpenAPI 明确标记为 raw response。

当前 `/api/captcha`、`/api/captcha/verify`、`/api/health/services` 是裸 JSON；这是已知例外，不得让通用 APIClient 假定它们也有 envelope。

### 3.3 失败响应

建议从只有中文 message 升级为稳定错误码：

```json
{
  "code": 409,
  "error": "DEMAND_ALREADY_ACCEPTED",
  "message": "该需求已有正式接单者",
  "details": {},
  "timestamp": 1784044800000,
  "requestId": "req_..."
}
```

客户端按 `error` 决定行为，按 `message` 显示兜底文案。禁止解析中文文案判断“满员”“过期”等状态。

建议稳定错误域：

- `AUTH_*`：未登录、过期、账号受限；
- `VALIDATION_*`：字段错误；
- `DEMAND_*`：冻结、满员、已接单、无权限；
- `COMM_*`：窗口未开始、过期、需双方确认；
- `ORDER_*`：状态冲突、角色不允许；
- `WALLET_*`：余额不足、托管冲突、重复结算；
- `LOOP_*`：不可运行、验证失败、无权查看；
- `RATE_LIMITED`；
- `SERVICE_UNAVAILABLE`。

### 3.4 分页

所有分页接口统一：

```json
{
  "items": [],
  "page": 1,
  "limit": 20,
  "total": 0,
  "totalPages": 0,
  "nextCursor": null
}
```

当前存在 `orders`、`demands`、`items` 三种数组键。迁移方案：

1. 新契约统一 `items`；
2. 服务端兼容期可同时返回旧键；
3. 客户端迁移到新 DTO；
4. 经过至少两个移动端发布周期后删除旧键。

高频时间线（消息、流水、事件）优先 cursor pagination，避免新增记录导致页码漂移。

### 3.5 金额

- API 不用二进制浮点表达法币；
- 上线法币建议返回最小货币单位整数，例如 `amountMinor: 1050, currency: "CNY"`；
- 当前点数可用 Decimal string 或受限整数，但必须在契约注明；
- Swift 使用 `Decimal`，Kotlin 使用 `BigDecimal` 或最小单位 `Long`，TypeScript 不负责最终资金计算；
- 所有费用、退款、余额和托管以服务端返回为准。

### 3.6 时间

- 时间点：RFC 3339 UTC；
- 持续时长：明确单位，如 `durationSeconds`；
- 响应提供服务端时间；
- 倒计时保存 deadline，不保存本地每秒减后的权威值；
- App 回前台、网络恢复、Socket 重连后重新校准。

### 3.7 枚举

- OpenAPI 列出当前枚举值；
- 客户端 transport DTO 支持 unknown；
- unknown 在 UI 显示“状态更新中”，禁用破坏性动作，并触发可观测事件；
- 禁止把 unknown 默认映射为 `.completed`、`.active` 或任意可操作状态。

### 3.8 可执行动作投影

订单/需求详情建议返回后端计算的动作能力：

```json
{
  "allowedActions": ["ORDER_COMPLETE", "ORDER_CANCEL"],
  "revision": 17
}
```

客户端仍可根据状态做展示优化，但按钮能否提交以 `allowedActions` 为准。这样可以避免五端各自复制复杂角色和状态判断。

## 4. 写操作、并发与幂等

以下操作必须接受 `Idempotency-Key`：

- 登录后的发布需求；
- 正式接单；
- 预付、付款、确认验收、退款、争议；
- 创建订单/运行回；
- 上传完成确认；
- Push token 注册。

服务端保存 user + route + key + request hash + result。相同 key、相同 body 返回原结果；相同 key、不同 body 返回 409。

对可编辑资源使用 `revision` 或 ETag：

```http
If-Match: "17"
```

过期 revision 返回 `409 RESOURCE_CHANGED`，客户端重新拉取而不是静默覆盖。

## 5. 认证与安全

| 客户端 | 凭据 | 存储 | 传输 |
|---|---|---|---|
| Web | HttpOnly Cookie | 浏览器 cookie jar | SameSite + Secure |
| Electron | Cookie 为主；必要时内存 Bearer | 受控 session | HTTPS/本地开发代理 |
| iOS/macOS | JWT/refresh token | Keychain | Bearer HTTPS |
| Android | JWT/refresh token | Keystore 加密存储 | Bearer HTTPS |

要求：

- 不在日志、崩溃报告或分析事件记录 token；
- TLS 校验不能关闭；
- 原生端 CORS 不构成安全边界；
- 服务端每个资源都做对象级授权，不信任客户端隐藏按钮；
- 上传校验 MIME、魔数、大小、数量，并进行病毒/内容安全处理；
- 精确位置、私信、证据、未成年人数据按最小权限返回。

## 6. Socket.IO 事件契约

当前后端使用 Socket.IO，不是裸 WebSocket。iOS/macOS/Android 若接入，必须使用兼容当前 Socket.IO 协议版本的客户端库，或由后端另建标准 WebSocket/SSE 网关；不能直接把 `URLSessionWebSocketTask` 当作 Socket.IO 客户端。

当前可见事件包括：

- `private:message`；
- `order:update`；
- `online:update`；
- `demand:join` / `demand:leave`；
- `circle:join` / `circle:leave`；
- `ping` / `pong`。

事件契约必须补充：

- `eventId`：去重；
- `occurredAt`：服务端时间；
- `schemaVersion`；
- `sequence` 或资源 `revision`；
- 最小 payload；
- 授权范围；
- 重连后的 REST 补拉规则。

Socket 只用于提示“有变化”和低延迟展示，REST/同步接口仍是恢复权威。断线期间不能假定没变化。

## 7. Push 与设备注册

后端新增统一设备资源：

```text
POST   /v1/devices
PATCH  /v1/devices/:id
DELETE /v1/devices/:id
```

字段至少包含 `platform`、`pushToken`、`appVersion`、`locale`、`timezone`、`notificationPreferences`。Token 轮换、退出登录、卸载失效都要处理。

Push payload 只携带事件类型和业务 ID，不携带私信正文、精确地址或证据。客户端打开后通过 HTTPS 拉取授权数据。

## 8. OpenAPI 生成与校验

推荐流水线：

1. 路由请求/响应 schema 使用 Zod 定义；
2. 从 schema 生成 `contracts/openapi.yaml`，或在 CI 校验手写 spec；
3. 运行 OpenAPI lint；
4. 运行 breaking-change 检查；
5. 生成 TypeScript、Swift、Kotlin transport clients；
6. 编译三个 SDK；
7. 启动临时 PostgreSQL，运行服务端契约测试；
8. 运行消费者契约测试；
9. 产物按 contract version 发布。

生成代码只负责 transport，不直接成为 UI/领域模型。生成目录禁止手改。

## 9. 兼容性政策

兼容变更：新增可选字段、新端点、新枚举值（客户端必须有 unknown）、放宽限制。破坏性变更：删除/重命名字段、改变类型/单位/语义、收紧必填、改变授权、改变状态迁移。

移动端无法强制立即升级，因此破坏性变更必须：

1. 新版本路径或并存字段；
2. 记录弃用时间；
3. 服务端统计旧契约调用占比；
4. 至少跨越两个移动端发布周期；
5. 达到最低支持版本门槛后再删除。

## 10. 当前必须先修的契约缺口

1. iOS 已删除对 410 `POST /orders` 的调用；其他客户端和文档继续检查残留；
2. 固化 `/captcha` 与 health 的 raw schema，或统一 envelope；
3. 统一分页数组键；
4. 为写操作增加幂等键；
5. 增加稳定 error code 和 requestId；
6. 增加 `/version`、`/health/live`、`/health/ready`；
7. 为 Socket 事件建立 AsyncAPI/JSON Schema；
8. 校准 Swagger 与真实 Zod/Service response；
9. 明确点数与未来法币的字段单位；
10. 把服务端 commit、契约版本写入部署产物。
