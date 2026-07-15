# 九木 iOS 文档索引

> 本目录面向当前原生 iOS / SwiftUI 客户端，并定义它与 Ninewood Web/Electron、统一云端及未来 macOS/Android 的协作关系。各端 UI 约束不同，但共享同一后端、账号、状态机与业务契约。

## 阅读顺序

| 优先级 | 文档 | 用途 |
|---|---|---|
| 1 | [PRODUCT.md](./PRODUCT.md) | 产品定位、用户与移动端原则 |
| 2 | [DEVELOPMENT-GUIDE.md](./DEVELOPMENT-GUIDE.md) | 核心业务规则、当前实现和开发顺序 |
| 3 | [DESIGN.md](./DESIGN.md) | iOS 视觉、组件、动效和无障碍规范 |
| 4 | [ENGINEERING_OVERVIEW.md](./ENGINEERING_OVERVIEW.md) | SwiftUI 工程结构与技术约定 |
| 5 | [回的理念.md](./回的理念.md) | 自然回在移动端的产品解释 |

## 统一后端与多端开发（必读）

| 文档 | 用途 |
|---|---|
| [UNIFIED-BACKEND-ARCHITECTURE.md](./architecture/UNIFIED-BACKEND-ARCHITECTURE.md) | 两个仓库的权威关系、环境、边界和当前差距 |
| [API-CONTRACT-GOVERNANCE.md](./contracts/API-CONTRACT-GOVERNANCE.md) | HTTP/Socket/Push 契约、版本、幂等与兼容策略 |
| [MULTI-CLIENT-PARALLEL-DEVELOPMENT.md](./development/MULTI-CLIENT-PARALLEL-DEVELOPMENT.md) | Web/iOS/macOS/Android 并行工作流和验收门禁 |
| [IOS-CLOUD-DEVELOPMENT.md](./platforms/IOS-CLOUD-DEVELOPMENT.md) | iOS 云端接入、架构、系统能力与实施顺序 |
| [WEB-MACOS-ANDROID-DEVELOPMENT.md](./platforms/WEB-MACOS-ANDROID-DEVELOPMENT.md) | Web/Electron/macOS/Android 场景化实施规范 |
| [CLOUD-BACKEND-RUNBOOK.md](./operations/CLOUD-BACKEND-RUNBOOK.md) | 云端部署、TLS、健康、监控、故障与发布门禁 |

## ADR

| 文档 | 决策 |
|---|---|
| [NATURAL-LOOP-V2-ADR.md](./specs/NATURAL-LOOP-V2-ADR.md) | 人回、地回、天回与可验证运行 |
| [DEMAND-SERVICE-CARD-ADR.md](./specs/DEMAND-SERVICE-CARD-ADR.md) | 需求卡、服务卡与消息快照边界 |

## 文档口径

- `ninewood/server` 是全端唯一业务后端；React/Electron 和 iOS 都是消费者；云端业务库已完整，不再按空库原型开发。
- 当前 App 的运行时业务必须走云端；`MockData` 仅用于 SwiftUI Preview 和自动化测试。
- “存在 Service 类 / 能打通联调”不等于“契约已验收”。接入状态以固定后端 commit、OpenAPI、契约测试和 Integration 环境为准。
- iOS 第一版 UI 范围：核心交易闭环 + 地回轻量（见 [platforms/IOS-CLOUD-DEVELOPMENT.md](./platforms/IOS-CLOUD-DEVELOPMENT.md) §1.1）。
- 产品决策优先于视觉稿；Stitch 导出的 HTML 只作为视觉参考，不能直接作为 iOS 实现规范。
