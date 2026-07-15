# 九木 Web、Windows Electron、macOS、Android 平台指南

> 各端共享后端、账号、领域语义与契约；共享不等于 UI 同构。

## 1. 平台能力矩阵

| 维度 | Web | Windows Electron | iOS | macOS | Android |
|---|---|---|---|---|---|
| 核心场景 | 随开随用、完整管理 | Windows 宽屏常驻工作台 | 随时处理、现场采集、Push | 原生桌面、多窗口、创作/管理 | 移动处理、现场采集、FCM |
| UI | React responsive desktop Web | React 宽屏 + Electron shell | SwiftUI | SwiftUI/AppKit bridge | Jetpack Compose |
| Auth | HttpOnly Cookie | Cookie；必要时内存 Bearer | Bearer + Keychain | Bearer + Keychain | Bearer + Keystore |
| Realtime | Socket.IO JS | Socket.IO JS | Socket.IO compatible client | 共享 Swift realtime 包 | Socket.IO/Kotlin client |
| Push | Web Push（可选） | Windows notification | APNs | APNs | FCM |
| Deep link | HTTPS route | custom protocol/HTTPS | Universal Links | Universal Links | App Links |
| Local cache | IndexedDB（非权威） | 本地安全存储（有限） | SwiftData | SwiftData/Core Data | Room |
| 后台 | 浏览器限制 | 常驻需用户可控 | iOS 严格限制 | 桌面可控后台 | WorkManager/Doze |

## 2. Web 与 Windows Electron

### 2.1 当前代码关系

`ninewood/client-react` 同时承担浏览器 Web 和 Electron renderer。Electron main/preload 提供窗口能力，业务 API 仍通过同一个 `server`。

Web/Electron API 层不是跨端契约权威。它是 TypeScript 消费者，必须和 iOS/Android 一样从 OpenAPI 生成 transport types 或通过契约测试校验。

### 2.2 Web 使用场景

- 无安装快速访问；
- 需求/订单的完整查看与编辑；
- 公开发现、服务卡、圈子；
- 运营和帮助；
- 多栏高信息密度，但仍需支持常见浏览器窗口尺寸。

实施要求：

- 生产 API 走同源 `/api` 或稳定 API 域名；
- 认证优先 HttpOnly Cookie；
- CSRF 依据 SameSite 与跨域方案补 token/origin 校验；
- 不把 JWT 持久化到 localStorage；
- 浏览器刷新后以 `/auth/me` 恢复；
- Socket 使用 cookie 或内存 token，重连后 REST 补拉；
- 上传显示断点/失败，不在前端假定成功；
- Service Worker/PWA 是否引入必须单独决策，不能为 Electron 顺手加入。

### 2.3 Windows Electron 使用场景

- 宽屏、多栏、长时间在线；
- 快捷键、拖放上传、系统托盘/通知；
- 消息和订单常驻；
- 批量管理、分析和复杂配置。

安全要求：

- `contextIsolation: true`、`nodeIntegration: false`、sandbox 保持开启；
- preload 只暴露白名单 IPC；
- IPC 参数 schema 校验；
- renderer 不获得文件系统或 shell 任意权限；
- 外链用系统浏览器并校验协议；
- 自动更新包签名与发布通道独立管理；
- token 不经不受控 IPC/日志；
- Electron file 协议下 API 地址由环境配置，不硬编码开发 localhost 进入发布包。

### 2.4 当前 Web 工程待修

- README/`.env` 写 3001，而 `vite.config.ts` 当前代理 3002；必须收敛；
- `auth-session.ts` 仍从 legacy localStorage 迁移 token，需设移除期限；
- Swagger 注释覆盖不完整且可能与 Zod/Service 漂移；
- Socket `private:message` 既有 REST 持久化发送，也有 socket 直接构造非持久消息路径，必须统一语义，避免收件人看到数据库里不存在的消息；
- health endpoint 把 Vite 和可选分类器纳入整体 degraded，不适合作为生产 readiness 唯一判断。

## 3. macOS

### 3.1 产品定位

macOS 不应只是 iPad/iPhone 窗口放大版，也不应直接套 Electron UI。适合：

- 多窗口同时处理需求、订单和消息；
- 拖放图片/文档证据；
- 键盘快捷操作；
- 桌面通知和菜单栏快速状态；
- 长文本、方案、服务卡与回运行分析；
- 与 iPhone Handoff/Universal Clipboard 的连续体验。

### 3.2 代码共享边界

建议新增独立 Swift Package：

```text
NinewoodCore/
├── TransportGenerated/
├── APIAdapters/
├── Domain/
├── Repositories/
├── Session/
├── Realtime/
└── TestSupport/
```

iOS/macOS 可共享：生成 DTO、APIClient、auth、repository、mapper、领域规则、Socket event 解码、测试 fixture。不要共享：Navigation UI、具体 View 层布局、iOS Tab 与 macOS Sidebar/Commands、权限说明文案、窗口状态。

### 3.3 macOS 架构

- SwiftUI `WindowGroup` + `NavigationSplitView`；
- 详情支持独立窗口；
- Commands 提供搜索、刷新、新建需求；
- AppKit bridge 仅用于 SwiftUI 不足的拖放/窗口能力；
- Keychain access group 是否跨 iOS/macOS 共享登录需经过安全与产品决策；默认不要自动共享；
- 后台 Socket 可较稳定，但睡眠/唤醒、网络变化仍必须重连补拉；
- 多窗口共享同一个 session/repository，避免重复 Socket 和相互覆盖。

### 3.4 macOS 验收

- 多窗口同时修改同资源时 409 正确；
- 窗口恢复不泄露已退出账号数据；
- 键盘全流程可操作；
- VoiceOver、Increase Contrast、Reduce Motion；
- 拖放文件类型与大小校验；
- 睡眠/唤醒后状态同步；
- 通知点击路由到正确窗口/业务 ID。

## 4. Android

### 4.1 产品定位

Android 与 iOS共享移动业务目标，但必须尊重 Android 的系统行为、返回导航、通知渠道、后台限制、设备多样性和动态配色策略，不能机械翻译 SwiftUI 页面。

主要场景：

- 附近需求、快速发布；
- 通知驱动的接单与沟通；
- 相机/相册/文件证据；
- 订单与钱包；
- App Links 直达；
- 在复杂网络和厂商后台限制下可靠恢复。

### 4.2 推荐栈

- Kotlin；
- Jetpack Compose；
- Coroutines/Flow；
- Retrofit/OkHttp 或由 OpenAPI 生成兼容 client；
- kotlinx.serialization/Moshi（统一一种）；
- Room（草稿与非权威缓存）；
- DataStore（非敏感设置）；
- Android Keystore；
- WorkManager；
- FCM；
- Navigation Compose。

### 4.3 分层

```text
app/
core/network-generated
core/network-adapter
core/domain
core/data
core/security
core/realtime
core/designsystem
feature/auth
feature/demand
feature/order
feature/messages
feature/wallet
feature/loop
```

Generated DTO 与 domain 分离；Repository 是单一数据入口；ViewModel 暴露不可变 UiState 和一次性 effect。

### 4.4 Android 特有要求

- token 使用 Keystore 支持的加密存储，不明文 DataStore/SharedPreferences；
- OkHttp authenticator 刷新需单飞；
- FCM token 轮换同步设备 API；
- 通知按订单、消息、回建立 channel；
- Android 13+ 通知权限在价值出现时请求；
- Doze/厂商杀后台后，恢复以 REST 同步为准；
- WorkManager 只用于可延期同步/上传，不依赖精确执行；
- 相机 URI 用 FileProvider；
- 图片上传处理方向、压缩和元数据；
- App Links 使用域名 assetlinks 校验；
- 支持系统 Back 预测手势与进程被杀后的 SavedState；
- 大屏/折叠屏可以用双栏，但业务状态不变。

### 4.5 Android 测试

- JVM mapper/repository tests；
- MockWebServer 契约样例；
- Compose UI tests；
- Macrobenchmark 启动/滚动；
- API 级别与常见屏幕矩阵；
- 弱网、代理、IPv6、网络切换；
- 进程被杀、Doze、通知点击；
- FCM 真机；
- 与 iOS/Web 的跨端 scenario。

## 5. 跨平台统一但不强行共享的内容

必须统一：

- 名词、ID、状态、金额和时间语义；
- 权限、隐私和 allowedActions；
- API/事件、错误码；
- 深链业务 route；
- 埋点事件语义；
- 核心流程验收 scenario。

可以不同：

- 页面结构、导航容器、动效；
- 信息密度；
- 系统组件；
- 后台策略；
- 文件/相机/通知权限交互；
- 桌面快捷键与多窗口；
- Android 返回行为和 iOS 手势。

## 6. 共享设计语义

建立跨端 design token 的语义源，例如 JSON：颜色角色、间距刻度、圆角、动效时长、状态语义。各端生成或映射到自己的系统；不要共享 CSS 实现。

业务组件写行为规范：例如 Demand Card 必须展示标题、最低保障、模糊距离、剩余时间、申请人数、认证限制和可执行动作；具体布局可按端变化。

## 7. 上线顺序建议

1. 稳定 server 契约与云环境；
2. Web/Electron 与 iOS 完成核心闭环和跨端验收；
3. 抽取成熟的 `NinewoodCore` 后启动 macOS，避免过早抽象；
4. 同时建立 Kotlin generated SDK，Android 从登录→发现→交易纵切推进；
5. 最后做桌面/移动独有增强，而不是在基础契约未稳时扩大功能面。

