# WebSearch / WebFetch Backend

工作区包含两个可独立部署的 Go 服务和一个公共 Runtime module。WebSearch 与 WebFetch 不互相 import，根目录 `go.work` 仅用于联合开发

## JUXON-AI 镜像交付

本仓库分支 push 触发只读 CI。通过受限的 JXlan Public Main 复用工作流 校验工作流、发布脚本与三个 Go 模块，并运行 `make check`。不在自托管节点执行外部 PR。手动 `ci.yml` 仅限从 `main` 运行，可用 `ref` 指定其可达的完整提交 SHA。

手动 `image.yml` 仅在本仓库 `main` 运行。`ref` 必须是已合入 `main` 的完整 40 位 SHA。默认 `publish=false` 只验证和构建两张 linux/amd64 镜像。基础镜像固定在 Dockerfile 中，Go 编译按独立服务模块读取本地 runtime。私有 ACR 基础镜像使用仓库授权的 `ALIYUN_REGISTRY_USERNAME` 和 `ALIYUN_REGISTRY_PASSWORD`。

明确选择 `publish=true` 才会推送 `registry.cn-hangzhou.aliyuncs.com/skfskf/{websearch-api,webfetch-api}:sha-<完整SHA>`。发布前须确认两个标签都不存在。逐张核对 Registry 返回的摘要并记录 `JX_IMAGE_RECEIPT`。只有同一成功运行和尝试中的两条回执构成完整版本。部分推送后先核实两张镜像的实际状态，禁止直接覆盖标签或推广单张镜像。本仓库没有集群部署入口。
