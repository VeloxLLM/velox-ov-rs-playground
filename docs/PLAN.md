# 完成状态与发布门禁

## 已实现

- `devices`、`inspect`、`infer` 三个稳定 CLI 子命令；无参数显示帮助。
- IR 自动匹配同名 `.bin`，ONNX 采用单文件路径。
- v0.1 对静态形状、单输入、F32 示例推理做显式验证。
- 模型只加载一次；空输出、非有限值和非 F32 输出有明确处理。
- `openvino` crate 固定为 `0.11.0`，OpenVINO Runtime 固定为 `2026.1.x`。
- 内置微型 IR 夹具及确定性 ONNX 夹具生成器。
- `cpu-ir`、`cpu-onnx`、`full` 三种干净绿色包，带许可证、文件清单、ZIP 和 SHA-256。
- Windows CI 覆盖格式、Clippy、单元测试、Release 构建、CLI 和 PowerShell 5.1 打包夹具。
- 标签发布下载并校验官方 `windows_vc_mt` Runtime，在 app-local 环境执行 IR/ONNX 推理烟雾测试后发布 prerelease。
- CI 与标签发布覆盖四个常用 target：Windows x64、Linux x64、macOS x64、macOS ARM64；非 Windows 版本发布 CLI 二进制并明确要求目标机安装对应 Runtime。

## 发布门禁

正式稳定版必须同时满足：

1. CI 和标签发布工作流全部成功。
2. `devices`、IR 推理和 ONNX 推理在打包目录内成功，不依赖系统 OpenVINO 环境变量。
3. 在无开发工具、无 OpenVINO、无预设 `PATH` 的干净 Windows x64 虚拟机复验。
4. ZIP 校验值、许可证和已知限制随 Release 发布。

未完成第 3 项的版本只能标记为 unsigned prerelease。Intel GPU/NPU 也只有在对应硬件实机验收后才能声明支持。

## 2026-08-01 本机验证记录

- 官方 OpenVINO `windows` 与 `windows_vc_mt` 2026.1.0 归档均通过官方 SHA-256 校验。
- `devices` 成功；IR 与确定性 ONNX 夹具均完成检查和 CPU 推理，输出为 `[1.0, 1.0, 1.0]`。
- 静态 CRT 可执行文件不依赖 `VCRUNTIME`/`MSVCP` DLL。
- `cpu-ir`、`cpu-onnx`、`full` 三种 `windows_vc_mt` 绿色包均完成 app-local 烟雾测试；进一步清空全部 OpenVINO 环境变量并将 `PATH` 缩减为仅 `System32` 后，IR/ONNX 包仍可执行 `devices` 和 CPU 推理。
- 三个 ZIP 的 sidecar SHA-256 均复算一致，每个 staging 仅包含一个预期 exe，并包含清单、版本与插件配置。
- 本机已安装并验证四个 Rust target 的 `cargo check`；Windows release 已完成完整链接，Linux/macOS 最终链接由原生 runner 执行。

当前唯一不能由此开发机替代的发布门禁是“无开发工具的干净 Windows x64 虚拟机”和额外 Intel GPU/NPU 实机验收。

## 后续版本

- 真实输入文件与预处理配置。
- 多输入和动态 shape。
- 更多张量类型及输出选择。
- 可复现性能基准；短时间单次测试不作为通用性能排名。
