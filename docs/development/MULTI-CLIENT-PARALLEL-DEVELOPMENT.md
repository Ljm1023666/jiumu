# 九木 Web、iOS、macOS、Android 并行开发指南

> 目标：多个团队在不复制业务规则、不互相等待 UI、不破坏线上旧版本的前提下并行交付。

## 1. 组织原则

多端并行的单位不是“各端分别把所有页面做一遍”，而是一个可验收的业务纵切：

```text
产品状态机 → API/事件契约 → 后端事务 → SDK/适配器 → 各端体验 → 跨端验收
```

每个纵切有一个负责人和一个契约版本。任何客户端都不能因为自己的 UI 先完成就宣称业务完成。

## 2. 推荐工作流

### 2.1 阶段 A：定义场景

每个功能先写 scenario：

- 角色和前置状态；
- 用户意图；
- 成功后服务端状态；
- 失败/冲突状态；
- 权限与隐私；
- 资金影响；
- 时间规则；
- 需要的 REST、Socket、Push；
- 各端入口和系统差异。

示例“正式接单”：发布者选择一个申请人；服务端在一个事务里验证需求仍可接、申请有效、创建订单、关闭其他沟通资格、更新需求、记录消息/事件并返回最新资源。

### 2.2 阶段 B：先合并契约

契约 PR 应包含：

- OpenAPI request/response/error；
- 枚举与状态变化；
- 幂等和并发语义；
- Socket/Push 事件；
- 脱敏样例；
- breaking-change 报告；
- 各客户端迁移说明。

契约可以先于后端实现合并，但必须标记 `x-implementation-status: planned`，客户端只能在 fixture server 上开发，不能把 fixture 当线上实现。

### 2.3 阶段 C：并行实现

契约固定后并行：

| 工作流 | 主要产物 |
|---|---|
| Backend | route/service/transaction、迁移、鉴权、幂等、契约测试 |
| Web/Electron | 宽屏工作台、cookie 会话、桌面窗口/快捷键 |
| iOS | 原生移动任务流、Keychain、APNs、Universal Link |
| macOS | 多窗口/菜单/拖放、Keychain、共享 Swift SDK |
| Android | Compose、Keystore、FCM、App Links |
| QA/SRE | integration 环境、seed scenario、E2E、监控与发布门禁 |

### 2.4 阶段 D：集成验收

同一组种子账号和业务 ID 运行跨端场景：

1. Web 发布需求；
2. Android 请求接单；
3. iOS 发布者正式接单；
4. macOS 服务者发送消息与提交完成；
5. Web 验收；
6. 四端重新拉取，状态、余额、消息和回运行一致。

验收必须跨端交叉，不允许每端只验证自己创建的数据。

## 3. 工作拆分与依赖

### 3.1 基础设施轨

优先于业务页面：

1. Integration/Staging/Production 环境；
2. OpenAPI + SDK 生成；
3. auth/session；
4. 请求 ID、错误码、版本端点；
5. REST 同步策略；
6. Socket.IO 连接与补拉；
7. 设备注册与 Push；
8. 上传与资源 URL；
9. 可观测性；
10. feature flag 与最低版本策略。

### 3.2 核心业务纵切

建议顺序：

| 波次 | 纵切 | 完成定义 |
|---|---|---|
| 1 | 登录与会话 | 同账号跨端登录、恢复、过期、退出可验证 |
| 2 | 需求发现/详情 | 搜索、隐私裁剪、分页、未知状态一致 |
| 3 | 发布需求/托管 | 幂等发布、余额不足、上传、定位、服务端状态一致 |
| 4 | 请求接单/申请人 | 上限、限流、沟通资格、拒绝与重新曝光 |
| 5 | 正式接单/订单 | 单事务、并发冲突、其他申请关闭、订单生成 |
| 6 | 消息与实时同步 | REST 历史、Socket 增量、断线补拉、Push 深链 |
| 7 | 履约/验收/争议 | 角色动作、证据上传、结算、退款、审计 |
| 8 | 服务卡 | 独立生命周期、搜索、消息快照、经验聚合 |
| 9 | 自然回 | offering、run、event、verification、权限与回中心 |

## 4. Definition of Ready

一个功能进入多端实现前必须满足：

- [ ] 产品规则和术语无歧义；
- [ ] 状态图与角色权限已批准；
- [ ] OpenAPI/AsyncAPI PR 已审；
- [ ] 错误码、幂等、并发和时间语义明确；
- [ ] 数据隐私级别明确；
- [ ] Integration 环境可部署；
- [ ] seed scenario 可复现；
- [ ] 设计覆盖 loading/empty/error/conflict/permission denied；
- [ ] 各端已指出系统差异，而不是照抄同一张图。

## 5. Definition of Done

- [ ] 服务端契约测试通过；
- [ ] 迁移前滚/回滚策略验证；
- [ ] 生成 SDK 编译通过；
- [ ] Web、iOS 目标端主路径接真实 integration 后端；
- [ ] 至少一个跨端交叉场景通过；
- [ ] 重试不会重复写入；
- [ ] 断网/超时/401/403/409/422/429/5xx 行为正确；
- [ ] 未知枚举安全降级；
- [ ] 日志无 token、精确位置、私信与证据内容；
- [ ] 监控、告警、dashboard 和 runbook 就绪；
- [ ] 文档、契约 changelog 与版本矩阵更新。

## 6. 分支与发布策略

### 6.1 两个仓库的关联

不要使用“两个仓库必须同一时刻合并”的脆弱方式。用契约版本关联：

- 后端 PR 标注 `contract: 1.3.0`；
- iOS PR 标注 `requires contract >=1.3 <2.0`；
- Web/macOS/Android 同理；
- 后端 `/version` 返回实际 contractVersion；
- 客户端诊断页显示期望与实际版本。

### 6.2 向后兼容发布

推荐顺序：

1. 服务端先发布兼容新增字段/端点；
2. 验证旧客户端仍可用；
3. 发布各客户端；
4. 统计旧调用下降；
5. 到兼容窗口后再删除旧契约。

不要先删除服务端字段再等待 App Store 审核。

### 6.3 Feature flag

Flag 由服务端按用户/环境/客户端版本下发。客户端本地 flag 只控制开发界面，不承担授权。关闭 flag 时，旧数据仍必须可读、进行中的交易仍可完成。

## 7. 环境与种子数据

每个共享环境提供固定 scenario，而不是“任意账号密码”：

- 空账号；
- 需求方（余额充足/不足）；
- 服务者（已认证/未认证）；
- 公开倒计时临近结束的需求；
- 申请满员需求；
- 沟通未开始/进行中/过期；
- 待付款/履约中/待验收/争议订单；
- 人回/地回/天回各种运行状态。

种子工具返回 scenario manifest，包含可公开的测试 ID 和预期状态。禁止把生产数据复制到开发环境。

## 8. 测试金字塔

### 8.1 服务端

- 状态机单元测试；
- Prisma transaction 集成测试；
- 权限矩阵测试；
- 并发与幂等测试；
- OpenAPI response validation；
- Socket 事件 schema 测试；
- 迁移测试。

### 8.2 SDK/客户端

- 生成 DTO 编译；
- transport adapter 测试；
- mapper 与 unknown enum 测试；
- reducer/store 状态测试；
- 截图/无障碍测试；
- URLProtocol/MockWebServer 只模拟契约，不替代 integration E2E；
- 真机 Push、深链、后台恢复测试。

### 8.3 跨端 E2E

- 一端写、另一端读；
- 两端同时操作产生 409；
- Socket 断线后 REST 补拉；
- 旧客户端对新字段/枚举；
- 服务端滚动发布期间请求；
- App 版本跨越兼容窗口。

## 9. 评审责任

| 变更 | 必需评审 |
|---|---|
| 状态机/资金 | Backend + Product + 至少一名客户端负责人 |
| API schema | Backend + 受影响客户端 |
| 数据迁移 | Backend + SRE/DB owner |
| Push/深链 | Backend + iOS + Android |
| Socket 事件 | Backend + Web + 至少一个原生端 |
| 隐私/权限 | Backend + Product/Security + 客户端 |
| UI-only | 对应客户端；不得暗改业务语义 |

## 10. 日常协作模板

功能 issue 至少包含：

```text
Scenario:
Contract version:
Backend PR:
Web PR:
iOS PR:
macOS PR:
Android PR:
Seed scenario:
Feature flag:
Compatibility window:
Observability:
Cross-client acceptance result:
```

## 11. 冲突处理

- React 行为与 server 冲突：server + ADR 为准，修 React；
- iOS UI 与业务状态冲突：不在 View 中打补丁，修 mapper/store 或契约；
- 多端字段需求不同：先判断是否为同一资源投影；可新增明确的 view DTO，但不复制业务实体；
- 线上行为与仓库代码冲突：先看 `/version` 和部署 SHA，不凭猜测改客户端；
- 环境不可用：阻断真实联调并走运维，不用 runtime mock 绕过。

