# 九木 iOS 云端开发实施指南

> iOS 是统一平台的原生移动客户端。运行时必须连接 Ninewood 云端；fixture 只用于测试与 Xcode Preview。

## 1. iOS 场景定位

iOS 的优势是随时、短任务、现场能力和系统级触达：

- 快速发现附近需求；
- 发布现场需求、拍照/录音/定位；
- 在 Push 到达后完成一次明确动作；
- 短时沟通、正式接单、提交履约证据；
- 查看订单、钱包和回运行状态；
- Universal Link 直达具体需求、订单、消息或回。

iOS 不应把 Windows 宽屏工作台压缩到手机。复杂运营、批量分析和高密度配置可留在 Web/桌面；移动端保持同一业务能力与状态语义。

## 1.1 iOS 第一版显示范围（核心 + 地回轻量）

数据库与桌面可保持完整能力；**本版只约束 iOS 展示与入口**：

| 保留 | 不做 / 不对人开放 |
|---|---|
| 发现公开 ACTIVE 需求、详情、请求接单 | 天回浏览与检索、能力目录 |
| 发布需求（人回主路径） | 圈子、福利池、Agent 工作台 |
| 消息、订单履约、钱包只读 | 服务卡完整管理、认证运营细配 |
| 地回轻发现：意图 → EARTH 推荐 → 确认跑一条 → 看运行结果 | Profile 假统计 / 假冻结条 |
| 无合格地回时确认后人回草稿 → 发布需求（不静默发布） | 把「回」做成桌面级人/地/天并排工作台 |

发现页顶部入口文案为「可用地回」；推荐结果客户端只展示 `loopKind == EARTH`。

## 2. 目标分层

```text
App/
Features/
  Demand/
  Order/
  Messaging/
  Wallet/
  Loop/
Core/
  API/Generated/          生成 transport DTO/client
  API/Adapters/           auth、upload、raw endpoints
  Domain/                 领域模型与状态
  Session/                登录、恢复、退出
  Realtime/               Socket.IO + reconnect + sync
  Persistence/            草稿、非敏感缓存
  Security/               Keychain、日志脱敏
  Observability/          requestId、版本诊断
  DesignSystem/
```

View 不直接调用 URLSession。Feature store/use case 调用领域 repository；repository 使用生成 client 并映射 DTO。

## 3. 环境

- 默认所有 build configuration 使用 HTTPS 域名；
- Debug 可通过 Xcode Scheme 的 `JIUMU_API_BASE` 与 `JIUMU_SOCKET_BASE` 指向 Integration/Staging；两者只接受 HTTPS；
- 生产构建不包含裸 IP 和 HTTP fallback；
- 不用 ATS exception 掩盖服务端证书问题；
- App 启动诊断可以显示环境名和 API host，但不显示 token。

建议配置：

| Configuration | API | 用途 |
|---|---|---|
| Debug-Integration | integration HTTPS | 日常联调 |
| Debug-Staging | staging HTTPS | 发布候选 |
| Release | production HTTPS | App Store/TestFlight 正式环境 |

## 4. 会话状态机

```text
bootstrapping
 ├─ no credential ─────────────→ signedOut
 ├─ credential + /me success ─→ signedIn
 ├─ 401 ───────────────────────→ signedOut + delete credential
 └─ transport/5xx ─────────────→ serviceUnavailable（保留凭据，不进入假业务态）
```

要求：

- Keychain 读写封装为 actor/service；
- 登录成功先持久化 token，再发布 signedIn；
- 退出即使服务端不可达也清本地 token，但记录远端 session 可能仍有效；
- 后续引入 refresh token 时做单飞刷新，避免多个 401 同时刷新；
- 网络失败不当作账号密码错误；
- 禁止 runtime 离线预览登录。

## 5. APIClient

必须支持：

- typed request/response；
- envelope 与声明过的 raw endpoint；
- Bearer 注入；
- requestId；
- 可取消 async/await；
- 401 单点处理；
- 429 `Retry-After`；
- 幂等键；
- multipart 流式上传；
- 分层超时（连接、请求、上传）；
- 日志脱敏；
- 不安全网络错误的中文映射。

不可把所有 decode 失败都吞成默认值。`FlexibleDecimal` 解码失败返回 0 会把契约错误伪装成真实金额，资金字段应严格失败并上报 requestId。

## 6. DTO 与领域模型

### 6.1 Transport DTO

由 OpenAPI 生成或严格对照契约；字段名、可选性、类型和枚举忠实于 wire format。

### 6.2 Domain

Domain 使用清晰语义：

- `DemandID`、`OrderID` 等 typed ID（可逐步引入）；
- `Money/Points` 明确单位；
- `ServerInstant`；
- `DemandState` 与 `allowedActions`；
- `LoopKind` 与 `LoopLifecycleState` 分离；
- unknown 状态单独存在。

### 6.3 Mapper

Mapper 是契约到 UI 的唯一转换点。映射失败要可观察；不能在 View 中散落字符串比较。

## 7. 缓存与离线边界

允许本地保存：

- 未发布草稿；
- 最近搜索；
- 已读取的非敏感列表缓存；
- 上传队列的本地文件引用；
- 上次成功同步时间。

不允许本地声称：

- 已登录；
- 已付款/退款；
- 已正式接单；
- 已验收；
- 当前余额；
- 当前沟通资格；
- 回验证成功。

无网络时可展示带时间戳的只读缓存，但必须明确“上次同步”，禁用需要云端的动作。当前产品决定不提供运行时离线预览，因此登录前不可绕过云端进入主界面。

## 8. 核心功能实施

### 8.1 需求发现

- 首屏从 `/demands/search` 拉取；
- 分页、筛选和搜索采用可取消 task；
- 位置仅在用户授权并明确触发附近功能时获取；
- 上传精确坐标后由后端做可见性裁剪；UI 只展示模糊距离；
- 返回未知状态时只读显示。

### 8.2 发布需求

- 草稿本地保存；
- 提交前请求服务端预检/费用预览；
- multipart 支持图片并去除不需要的 EXIF；
- 发布使用 Idempotency-Key；
- 超时后查询幂等结果/我的需求，不能直接重复提交；
- 成功以服务器返回的 demand 和 wallet 状态为准。

### 8.3 两段式接单

- “请求接单”调用 `/demands/:id/request`；
- “正式接单”只由发布者调用 `/demands/:id/accept/:applicantId`；
- 不再调用已废弃的 `POST /orders`；
- 409 时刷新需求与申请人；
- 沟通倒计时使用 server deadline；
- 正式接单后重新同步需求、订单、会话和未读数。

### 8.4 订单与钱包

- 按服务端 allowedActions 显示按钮；
- 每个写操作需要 processing、重复点击保护、幂等键；
- 支付/验收返回后重新拉取订单与钱包；
- 点数 UI 必须写“点数”，不能伪装成人民币真实支付；
- 上线法币前单独完成支付合规、Apple 条款判断、支付渠道与风控设计。

### 8.5 消息

- REST 负责历史和补拉；
- Socket.IO 负责增量通知；
- 本地消息使用 clientMessageId，服务器确认后替换；
- 事件按 eventId 去重；
- 重连后按 cursor 补拉；
- Push 只通知有新事件，打开后拉取正文；
- 后台不依赖永久 Socket。

### 8.6 自然回

- 地回 offering 可被人发现和运行；
- 天回是接口↔接口，不等于验证阶段；
- 人回仍由 Demand/Order 承载；
- run、event、verification 都从服务端读取；
- SYSTEM_ONLY 事件不可通过客户端猜测或泄露；
- unknown run status 只读显示并允许刷新。

## 9. iOS 系统能力

| 能力 | 实施 |
|---|---|
| APNs | device token 注册到统一 devices API；处理 token 轮换 |
| Background | BGTask 只做轻量补拉；不承诺持续倒计时/Socket |
| Universal Links | 与 Web 路由共享业务 route manifest |
| PhotosUI/Camera | 上传前压缩、方向修正、元数据清理 |
| Core Location | 最小权限、临时使用、状态可降级 |
| Keychain | token/refresh token；设置 `ThisDeviceOnly` 策略需结合多设备登录 |
| LocalAuthentication | 仅作为本地高风险动作再确认，不替代服务端权限 |
| Accessibility | Dynamic Type、VoiceOver、Reduce Motion、44pt 触控区 |

## 10. 实时同步策略

每个 Feature Store 维护：

- authoritative snapshot；
- lastServerSync；
- inFlight command；
- pending optimistic presentation（若允许）；
- lastError/requestId。

Socket 收到事件后：

1. 校验 schemaVersion；
2. 去重；
3. 若 payload 有完整且 revision 更新的数据，可合并；
4. 否则标记资源 stale 并 REST 拉取；
5. App 回前台进行关键资源同步。

资金、权限、正式接单不做不可撤销的乐观更新。

## 11. 测试

### 单元/组件

- envelope/raw 解码；
- Decimal/时间/unknown enum；
- mapper；
- session 状态机；
- 幂等重试；
- store reducer；
- Keychain failure；
- accessibility labels。

### 集成

- URLProtocol 验证请求 header/body；
- 对固定 contract examples 解码；
- Integration 环境真实登录、需求、订单、消息；
- Socket 断线重连；
- Push 真机；
- 网络切换 Wi-Fi/蜂窝/飞行模式；
- 前后台与系统时间变化。

## 12. 当前 iOS 修复顺序

P0：

1. 云端域名/TLS恢复并建立 integration 环境；
2. 删除 runtime 离线入口和明文 IP fallback；
3. 建契约版本与 OpenAPI；
4. 删除 `OrderService.create` 废弃路径；
5. 修正 raw endpoint 与通用 envelope 边界；
6. 为金额 decode 改为严格失败；
7. 对已接功能运行真实契约测试。

P1：

1. Socket.IO + REST 补拉；
2. APNs/device registration；
3. 上传与证据；
4. 幂等与冲突 UI；
5. 服务端时间同步；
6. 诊断页/version/requestId。

P2：

1. SwiftData 草稿/缓存；
2. 深链路由；
3. 完整无障碍和截图测试；
4. 性能、能耗、网络与内存基线。
