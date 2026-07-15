# 九木 iOS

九木原生 iOS 客户端，使用 SwiftUI 实现本地生活服务撮合、担保交易、即时沟通和“自然回”体验。

## 当前状态

九木 iOS 已接 **统一 Ninewood 云端**（[`Ljm1023666/ninewood`](https://github.com/Ljm1023666/ninewood) `server/`），与 Web/Electron 共用账号与业务库；云端数据库已完整，不再是空库原型阶段。

已接通的主路径：

- 登录（Keychain）
- 发现与需求详情 / 请求接单
- 发布需求
- 订单列表与验收 / 争议
- 消息列表与聊天（REST）
- 钱包余额与流水
- 地回轻发现与运行（天回不对人搜）

fixture / `MockData` 只用于 Xcode Preview 与测试，不提供运行时离线业务模式。契约测试、Socket、Push、上传与幂等仍按文档清单推进。

## 环境

- Xcode 26 或兼容版本
- iOS 26.5 Simulator / Device
- Swift 5
- SwiftUI

## 运行

1. 打开 `jiumu.xcodeproj`
2. 选择 iPhone Simulator
3. 运行 `jiumu` scheme
4. 使用统一 Ninewood 云端账号登录；云端不可用时不会进入本地假数据模式

命令行构建：

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
xcodebuild \
  -project jiumu.xcodeproj \
  -scheme jiumu \
  -destination 'generic/platform=iOS Simulator' \
  build
```

## 结构

```text
jiumu/             # App 源码与资源
jiumu.xcodeproj/   # Xcode 工程
docs/              # iOS 产品、设计、工程和 ADR 文档
```

文档入口：[docs/README.md](docs/README.md)

多端与云端的权威关系见：

- [统一后端架构](docs/architecture/UNIFIED-BACKEND-ARCHITECTURE.md)
- [多端并行开发](docs/development/MULTI-CLIENT-PARALLEL-DEVELOPMENT.md)
- [iOS 云端实施](docs/platforms/IOS-CLOUD-DEVELOPMENT.md)

## 重要口径

- 原 Ninewood 文档描述的是 Windows Web/Electron 客户端；本仓库已改写为 iOS 交互和工程规范。
- 业务规则继续沿用：15 分钟公开窗口、两段式接单、双方消息后启动 5 分钟沟通、效果验收、预付最低保障和自动结算。
- UI 完成不代表后端契约已验收；每项能力必须通过真实云端、契约测试与跨端场景验证。
