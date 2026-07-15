# 云端部署说明（入口）

## 事实摘要（2026-07）

- 全端只认 **Ninewood `server`**；业务数据在云端 Postgres，库与 Prisma 迁移已齐，含完整种子/业务数据。
- 旧文档中的死 IP（如 `121.40.158.46`）作废；裸 IP 不得写进 App 常量。
- 正式客户端入口：`https://tothetomorrow.com/api`。iOS Debug 仅可用 HTTPS 的 `JIUMU_API_BASE`。
- 运维细节（进程、nginx、回滚）见 [CLOUD-BACKEND-RUNBOOK.md](./operations/CLOUD-BACKEND-RUNBOOK.md)；架构口径见 [UNIFIED-BACKEND-ARCHITECTURE.md](./architecture/UNIFIED-BACKEND-ARCHITECTURE.md)。

## 规则

- 禁止把裸 IP、HTTP fallback、数据库地址或服务器凭据写进 App 或本仓库明文文档；
- 每个线上环境应通过 `/version` 暴露 Git SHA 与 contract version；
- DNS A 记录与 TLS 必须指向现行 Ninewood 实例，否则域名 HTTPS 与 IP 直连会不一致。
