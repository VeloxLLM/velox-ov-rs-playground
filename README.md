# openvino-rust-demo

> English version: [README.en.md](README.en.md)

基于 [openvino-rs](https://github.com/intel/openvino-rs) 的 Rust OpenVINO 推理集成项目。

## 背景说明

[OpenVINO](https://github.com/openvinotoolkit/openvino) 是 Intel 开源（Apache 2.0 许可证）的高性能 C++ 推理引擎，支持 CPU / GPU / NPU 等多种硬件后端。

在 Rust 中集成 OpenVINO 有多种可选路线，本项目采用 **方案 A：FFI 绑定 OpenVINO C API**：

- 使用 Intel 官方维护的 [openvino-rs](https://github.com/intel/openvino-rs) 绑定库（`openvino` crate **v0.11**，对应 **OpenVINO 2026.1.0**）；
- **不是**完整的 Rust 重写（重写推理引擎工作量估计 2~5 年，不可行）；
- 也**不是** cxx / autocxx 直接绑定 C++ API 的方案（C++ ABI 复杂、维护成本高）。

方案对比详见 [docs/PLAN.md](docs/PLAN.md)。

## 前置依赖

在本机构建与运行本项目，需要：

1. **Rust 工具链**：通过 [rustup](https://rustup.rs/) 安装 stable 工具链（含 `cargo`、`rustc`）。
2. **OpenVINO Runtime**：从 [OpenVINO 官网](https://www.intel.com/content/www/us/en/developer/tools/openvino-toolkit/download.html) 下载预编译 Windows 包（Archive 版）并解压。
3. **环境变量**：设置 `OPENVINO_INSTALL_DIR` 指向 OpenVINO Runtime 的安装/解压目录，供 `openvino-finder` 在构建与运行时定位原生库。

> **注意**：openvino-rs 是 FFI 绑定方案，运行时仍需携带 OpenVINO 原生 DLL，包括
> `openvino.dll`、`openvino_c.dll`、CPU 插件（如 `openvino_intel_cpu_plugin.dll`）、`tbb.dll` 等。
> 部署时需将这些 DLL 与可执行文件一起分发，或将其所在目录加入 `PATH`。

## 快速开始

> 当前项目处于**骨架阶段**，尚未实现实际推理逻辑，以下为预期用法。

```powershell
# 设置 OpenVINO 安装目录（示例路径，请按实际修改）
$env:OPENVINO_INSTALL_DIR = "C:\Program Files (x86)\Intel\openvino_2026"

# 构建
cargo build

# 运行（当前仅打印占位信息）
cargo run
```

## 项目状态

- [x] 项目骨架（Cargo 工程、README、LICENSE、方案文档）
- [ ] 接入 `openvino::Core`，实现模型加载（IR / ONNX）
- [ ] 推理示例（输入预处理、执行推理、输出解析）
- [ ] DLL 打包 / 部署说明与脚本

## 许可证

本项目采用 [Apache-2.0](LICENSE) 许可证。
