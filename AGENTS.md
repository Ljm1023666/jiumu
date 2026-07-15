# AGENTS.md — 九木 iOS 开发入口

## 开场必读

按顺序阅读：

1. `README.md`
2. `docs/PRODUCT.md`
3. `docs/DEVELOPMENT-GUIDE.md`
4. 视觉工作读 `docs/DESIGN.md`
5. “回”相关读 `docs/回的理念.md` 与 `docs/specs/NATURAL-LOOP-V2-ADR.md`

## 项目一句话

九木是原生 SwiftUI 本地生活服务撮合客户端，核心闭环是：

`发布需求 → 请求接单 → 沟通 → 正式接单 → 履约 → 验收 → 自动结算`

自然回按最外层端点关系分类：

- `HUMAN` 人回：人 ↔ 人
- `EARTH` 地回：人 ↔ 接口
- `HEAVEN` 天回：接口 ↔ 接口

类型不是生命周期阶段；中间经过的子回不改变当前边界的类型。

## 硬约束

1. 目标是原生 iOS，不引入 HTML、Tailwind、React 或 WebView 复刻 Stitch 页面。
2. Stitch HTML 只用于视觉参考，组件使用 SwiftUI 系统实现。
3. 金额使用 `Decimal`，时间和倒计时以服务端时间为准。
4. Token 存 Keychain；敏感数据不进 UserDefaults、日志或分析事件。
5. 关键写操作必须防重复：发布、正式接单、支付、拒付、确认人回。
6. 精确位置不公开；附近 UI 只显示模糊距离。
7. 请求接单不等于正式接单，文案和状态不能混用。
8. 天、地、人按回的最外层端点分类，禁止写成固定的“人提出—地执行—天验证”阶段链。
9. 天回不作为面向人的可购买服务；人回继续由 Demand/Order 承载。
10. 无合格地回时只能生成待确认人回草稿，不得静默发布。
11. 不要未经要求提交、推送或修改 git 配置。

## 当前工程

- `ContentView`：登录态根切换
- `MainTabView`：发现、订单、消息、我的
- `Models.swift`：领域模型；`MockData` 仅 Preview/测试
- `AppSession`：云端会话（Keychain token + `/auth/me`）
- `AppTheme`：品牌 token
- `Views/`：按业务域组织；显示范围见 `docs/platforms/IOS-CLOUD-DEVELOPMENT.md` §1.1（核心闭环 + 地回轻量）

**后端与数据（已成立）**：`ninewood/server` 是 Web/Electron/iOS 唯一业务后端；云端 Postgres 已完整（迁移齐全、含真实种子与业务数据），iOS 不建独立业务库、不提供运行时离线假登录。正式 API：`https://tothetomorrow.com/api`。REST 主路径（登录、需求、接单、订单、消息、钱包、地回推荐/运行）已接通；仍待完善的是 Socket、Push、上传与写操作幂等，以及正式契约测试/Integration 验收。

跨端工作先读：

1. `docs/architecture/UNIFIED-BACKEND-ARCHITECTURE.md`
2. `docs/contracts/API-CONTRACT-GOVERNANCE.md`
3. `docs/development/MULTI-CLIENT-PARALLEL-DEVELOPMENT.md`
4. `docs/platforms/IOS-CLOUD-DEVELOPMENT.md`

## 默认开发检查

1. 明确当前页面对应的业务状态。
2. 优先复用系统 `NavigationStack`、`TabView`、`Form`、`List`、sheet。
3. 检查 Dynamic Type、VoiceOver、44pt 触控区域和 safe area。
4. 处理加载、空、失败、离线和未知状态。
5. 改完用完整 Xcode 工具链构建：

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
xcodebuild -project jiumu.xcodeproj -scheme jiumu \
  -destination 'generic/platform=iOS Simulator' build
```

## 文档更新

- 产品规则变化：更新 `docs/DEVELOPMENT-GUIDE.md`
- 视觉规范变化：更新 `docs/DESIGN.md`
- 架构变化：更新 `docs/ENGINEERING_OVERVIEW.md`
- 领域边界变化：新增或更新 `docs/specs/*-ADR.md`
