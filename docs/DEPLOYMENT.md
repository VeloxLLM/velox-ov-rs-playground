# Windows x64 部署与验收

目标：目标机没有 OpenVINO SDK、没有 OpenVINO 环境变量、没有开发工具时，解压绿色包仍可执行设备查询和测试模型推理。

## 包型

| Profile | 必需前端 | 用途 |
| --- | --- | --- |
| `cpu-ir` | `openvino_ir_frontend.dll` | IR `.xml` + `.bin` |
| `cpu-onnx` | `openvino_onnx_frontend.dll` | ONNX |
| `full` | Runtime bin 全部文件 | 设备和格式实验 |

所有包必须包含：程序、`openvino.dll`、`openvino_c.dll`、CPU 插件、按实际插件生成的 `plugins.xml`、匹配的 TBB DLL、项目许可证和 OpenVINO 许可证。

项目的 Windows MSVC 可执行文件使用静态 CRT，发布流水线同时选择 OpenVINO `windows_vc_mt` 包。若自定义构建仍需 app-local VC++ Runtime，只能从微软授权可再分发来源取得并携带许可证；禁止从 `System32` 拼装。

## 自动发布

推送 `v*` 标签后，GitHub Actions 会：

1. 运行格式、Clippy、单元测试和 Release 构建。
2. 下载官方固定版本 OpenVINO `windows_vc_mt` ZIP 及 `.sha256`，校验后解压。
3. 生成确定性 ONNX 夹具。
4. 构建 `cpu-ir`、`cpu-onnx`、`full` 三种全新绿色包。
5. 在包目录运行 `devices`，并对适用包运行 IR/ONNX 推理。
6. 上传 ZIP 和 SHA-256，创建 unsigned prerelease。

## 干净虚拟机人工验收

1. 使用无 OpenVINO、无 Rust/Node/Visual Studio、无相关环境变量的 Windows x64 虚拟机。
2. 只复制 Release ZIP 和对应 `.sha256`。
3. 校验 SHA-256 后解压。
4. 执行 `openvino-rust-demo.exe devices`。
5. 分别执行内置 IR 和 ONNX 模型推理。
6. 检查包内许可证、`VERSION.txt` 和 `SHA256SUMS.txt`。

只有上述步骤全部通过，才允许把 prerelease 提升为稳定版。代码签名证书缺失时必须保留 unsigned 标识。

## 其他常用 target

标签 Release 还会在原生 runner 构建并上传以下 CLI 二进制：

- `x86_64-unknown-linux-gnu`
- `x86_64-apple-darwin`
- `aarch64-apple-darwin`

这些二进制不携带目标平台 OpenVINO Runtime，Release 同时提供 `SHA256SUMS-native.txt`。目标机必须安装与 `openvino` crate `0.11.0` 兼容的 OpenVINO Runtime `2026.1.x`。Windows、Linux 和 macOS 不能互换 Runtime 动态库。
