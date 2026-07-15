# 九木 iOS 工程总览

## 1. 当前技术路线

- 平台：iOS
- 最低系统：iOS 26.5（以 Xcode 项目设置为准）
- 语言：Swift 5
- UI：SwiftUI
- 状态：Observation（`@Observable`、`@Environment`）
- 工程：`jiumu.xcodeproj`
- Bundle ID：`com.tothetomorrow.jiumu`

当前客户端是独立原生实现，业务概念来自 Ninewood，但不包含原仓库的 React/Electron/Express 代码。

## 2. 目录结构

```text
jiumu/
├── jiumu.xcodeproj/
├── jiumu/
│   ├── jiumuApp.swift
│   ├── ContentView.swift
│   ├── Models/
│   │   └── Models.swift
│   │   └── LoopModels.swift
│   ├── Store/
│   │   └── AppSession.swift
│   ├── Theme/
│   │   └── AppTheme.swift
│   ├── Views/
│   │   ├── Login/
│   │   ├── Main/
│   │   ├── Discover/
│   │   ├── Demand/
│   │   ├── Order/
│   │   ├── Messages/
│   │   └── Profile/
│   └── Assets.xcassets/
└── docs/
```

工程使用 Xcode 文件系统同步分组；`jiumu/` 下新增 Swift 文件会自动参与目标。文档放在仓库根 `docs/`，避免作为 App 资源打包。

## 3. 应用入口与导航

- `jiumuApp` 创建并注入 `AppSession`。
- `ContentView` 根据登录状态切换 `LoginView` / `MainTabView`。
- `MainTabView` 提供发现、订单、消息、我的四个 Tab。
- 每个业务根页面独立使用 `NavigationStack`。

## 4. 当前已实现的原型

| 模块 | 页面 | 数据状态 |
|---|---|---|
| 登录 | `LoginView` | 云端密码登录 + Keychain Token |
| 发现 | `DiscoverView`、`DemandDetailView` | `/demands/search`；请求接单已接 |
| 发布 | `CreateDemandView` | multipart 提交 `/demands` |
| 订单 | `OrdersListView`、`OrderDetailView` | `/orders`；确认/争议已接 |
| 消息 | `MessagesView`、`ChatDetailView` | `/messages/conversations` + 发送 |
| 个人 | `ProfileView`、`WalletView` | `/wallet/balance` + ledger |
| 自然回 | `LoopDiscoverView` 等 | `/loops/recommend` |

## 4.1 统一后端（Ninewood Server 是唯一权威）

- 正式 Base URL：`https://tothetomorrow.com/api`
- Debug 默认同样走 HTTPS 云端；仅可用 HTTPS `JIUMU_API_BASE` 选择受控 Integration/Staging（禁止明文 IP / HTTP）
- 代码：`jiumu/API/` + `jiumu/API/Services/`
- Token 存 Keychain；本机不跑业务数据库；**云端库已完整**（与 Web/Electron 同源）
- Runtime 不提供离线假登录；云端不可用时停留在明确的服务不可用状态
- 服务端实现来自 `Ljm1023666/ninewood/server`；iOS 显示范围（核心 + 地回轻量）见 `docs/platforms/IOS-CLOUD-DEVELOPMENT.md` §1.1
- 契约版本、差距和并行流程见 `docs/architecture/`、`docs/contracts/` 与 `docs/development/`

## 5. 待建立的分层

继续扩展时可演进为：

```text
Features/
  Demand/
    Models/
    Networking/
    Store/
    Views/
Core/
  Networking/
  Auth/
  Persistence/
  DesignSystem/
```

### 网络层

- `APIClient` 统一 Base URL、JSON / multipart、错误映射。
- 每个领域独立 Service，不在 View 中直接调用 URLSession。
- 写操作后续补幂等键；支付、正式接单、发布需求必须防重复。
- 服务端时间与客户端时间偏差需要统一处理。

### 认证

- Token/会话存入 Keychain，不放 UserDefaults。
- 401 统一退出并清会话。
- 登录状态恢复完成前展示启动状态，避免登录页闪烁。

### 实时消息

- WebSocket/Socket.IO 连接由独立 actor 或 service 管理（待接）。
- App 进入后台时关闭或降级，回前台后重连并补拉消息。
- 未读数、会话列表和聊天详情共享一个权威 store。

### 本地持久化

- 草稿、最近搜索和非敏感缓存可使用 SwiftData。
- 支付凭据、Token 等敏感数据必须放 Keychain。
- 缓存不能覆盖服务端权威订单、余额和运行状态。

## 6. iOS 系统能力

| 能力 | 建议 |
|---|---|
| 定位 | Core Location；上传前由服务端或可信算法模糊化 |
| 通知 | APNs + UserNotifications；按业务类型深链 |
| 图片证据 | PhotosUI；上传前压缩并移除不必要元数据 |
| 支付确认 | 生物认证仅作本地再确认，不代替服务端风控 |
| 深链 | Universal Links / 自定义路由映射到业务 ID |
| 后台刷新 | 仅用于轻量同步，不依赖后台持续倒计时 |

## 7. 数据与金额

- 金额使用 `Decimal`，不使用 `Double`。
- UI 展示统一经 `NumberFormatter`/FormatStyle。
- 倒计时保存服务端截止时间，不保存每秒递减后的本地数值。
- 状态枚举应与服务端契约显式映射，未知状态不能崩溃。

## 8. 测试与质量

最低测试集：

- 登录状态恢复
- 需求发布校验
- 15 分钟和 5 分钟倒计时显示
- 请求接单与正式接单状态区分
- 订单验收与拒付确认
- Decimal 结算格式
- 自然回状态映射与验证链

建议：

- 领域逻辑使用 Swift Testing
- 关键页面使用 ViewInspector 或 XCUITest
- 用 URLProtocol/协议注入模拟网络
- 对 Push 深链和前后台切换做 UI 测试

## 9. 构建

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
xcodebuild \
  -project jiumu.xcodeproj \
  -scheme jiumu \
  -destination 'generic/platform=iOS Simulator' \
  build
```

提交前至少确保工程编译成功，并检查新增警告。
