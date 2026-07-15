# Ninewood 统一云端运行与发布 Runbook

> 本文不保存服务器密码、私钥、云密钥或生产数据库连接串。机密必须进入受控 Secret Manager/CI Secret。

## 1. 目标

确保所有客户端连接的是同一套可追溯、可观测、可回滚的 Ninewood API，而不是某台机器的裸 IP 或开发者本地进程。

## 2. 部署身份

每次部署必须记录：

- environment；
- Git SHA；
- contract version；
- database migration version；
- build time；
- deploy time/operator/pipeline run；
- artifact digest；
- rollback target。

线上 `/api/version` 必须返回非敏感身份。客户端故障报告先记录该响应。

## 3. 健康端点

拆分：

- `/health/live`：Node 进程能响应，不检查外部依赖；
- `/health/ready`：PostgreSQL、关键配置和必须依赖可用；
- `/health/details`：管理员鉴权后的详细依赖状态；
- `/version`：部署身份。

当前 `/health/services` 会检查 Redis、语义分类器甚至 Vite Dev Server，生产环境可能长期 degraded。它可作为诊断详情，但不适合负载均衡唯一 readiness。

## 4. 域名与 TLS

- 客户端只使用 HTTPS 域名；
- DNS 指向由运维环境清单管理，不写进 App 文档；
- 证书自动续期并提前 30/14/7 天告警；
- 验证完整证书链、SNI、TLS 版本；
- 禁止客户端关闭证书校验；
- 裸 IP 只用于受控运维诊断，不能成为产品入口。

当前远端和 iOS 文档分别记录不同公网 IP，说明环境事实已经漂移。修复方式是建立唯一环境清单与自动化部署输出，不是再手改多个 README。

## 5. 发布流程

1. 合并后端 PR；
2. CI lint/typecheck/test/contract compatibility；
3. 构建不可变 artifact；
4. 在临时数据库验证 migration；
5. 部署 Integration 并跑 contract/E2E；
6. 部署 Staging，运行跨端 release candidate；
7. 备份生产并检查恢复点；
8. 兼容迁移前滚；
9. canary 部署；
10. 观察错误率、p95、DB、Socket、关键业务成功率；
11. 全量；
12. 记录部署身份和变更；
13. 保留上一个可回滚 artifact。

## 6. 数据库迁移

- migration 文件进入版本控制；
- 禁止生产直接 `prisma db push` 作为常规发布方式；
- 使用 expand/migrate/contract：先加兼容字段，再回填，再切客户端，最后删除；
- 大表回填分批、可恢复；
- 资金和订单迁移必须有对账；
- 回滚不能假定数据库 schema 能无损倒退，需准备 forward fix。

## 7. Nginx/网关

网关职责：

- TLS termination；
- `/api` 反代；
- `/socket.io` upgrade 与合理超时；
- `/uploads` 或 CDN；
- requestId 传递；
- body size 与速率限制；
- 安全 header；
- 不缓存私有业务响应。

Web 静态站、API 与 Socket 可以同域，但配置应模板化并由 CI 发布，避免手改服务器。

## 8. 可观测性

### 指标

- HTTP QPS、状态码、p50/p95/p99；
- 登录、发布、请求接单、正式接单、付款、验收成功率；
- 幂等命中与 409；
- DB pool/slow query/transaction failure；
- Socket connections/reconnect/event lag；
- Push 发送/送达（可获得范围内）；
- cron 成功与延迟；
- contract version/client version 分布。

### 日志

结构化 JSON；包含 requestId、route、status、duration、userId 的不可逆/受控表示、client platform/version。禁止密码、token、Cookie、私信正文、精确坐标、证据内容和完整第三方密钥。

### 告警

- TLS/DNS/API 不可达；
- readiness 失败；
- 5xx/登录失败激增；
- 资金事务或对账异常；
- DB 空间/连接告警；
- Socket 大规模断开；
- migration 失败；
- 证书即将过期。

## 9. 故障处理

### 客户端报网络连接丢失

按顺序：

1. 从独立网络请求 HTTPS `/version` 和 `/health/live`；
2. 查 DNS 是否解析到当前环境；
3. 检查 TLS handshake 与完整证书链；
4. 检查网关 443、上游 API、pm2/container；
5. 检查部署 SHA 和最近发布；
6. 检查 DB readiness；
7. 用 requestId 定位单请求；
8. 判断回滚还是 forward fix；
9. 客户端显示服务不可用，不进入假离线业务态。

### 契约 decode 激增

1. 按 client/contract/server SHA 聚合；
2. 对比 OpenAPI breaking report；
3. 回滚破坏性服务端发布或恢复兼容字段；
4. 添加缺失消费者契约测试；
5. 不用客户端默认值掩盖资金/状态字段。

## 10. 安全整改

远端旧部署文档曾出现直接服务器凭据的写法。即使其当前有效性未知，也应按已泄露处理：从 Git 历史移除仅降低暴露面，不能替代立刻轮换。应轮换服务器口令/SSH、JWT secret、数据库凭据、验证码/短信/AI/API keys，并改用最小权限、无密码 SSH、Secret Manager 与审计。

## 11. 发布门禁

- [ ] contract compatibility 通过；
- [ ] integration/Staging E2E 通过；
- [ ] `/version` 正确；
- [ ] migration 验证与备份完成；
- [ ] TLS/DNS/Socket 验证；
- [ ] 旧客户端兼容；
- [ ] 监控/告警可见；
- [ ] 回滚 artifact 可用；
- [ ] 无机密进入仓库/构建日志；
- [ ] iOS/Android production build 只含生产 HTTPS 域名。

