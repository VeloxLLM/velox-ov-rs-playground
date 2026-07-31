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
4. **Visual C++ Redistributable（可选）**：本机开发环境通常已随 Visual Studio 或其他软件安装；若做绿色化部署，可改用 app-local 方式将 VC++ 运行时 DLL 随 exe 一起分发，无需安装 VC_redist，详见下方[绿色版部署](#绿色版部署免安装--解压即用)章节。

> **注意**：openvino-rs 是 FFI 绑定方案，运行时仍需携带 OpenVINO 原生 DLL，包括
> `openvino.dll`、`openvino_c.dll`、CPU 插件（如 `openvino_intel_cpu_plugin.dll`）、`tbb.dll` 等。
> 部署时需将这些 DLL 与可执行文件一起分发，或将其所在目录加入 `PATH`。

### 最小 DLL 集合

| 场景 | 所需文件 |
| --- | --- |
| CPU + IR 模型（最小集） | `openvino.dll`、`openvino_c.dll`、`openvino_intel_cpu_plugin.dll`、`openvino_ir_frontend.dll`、`tbb.dll`（或 `tbb12.dll`）、`plugins.xml` |
| CPU + ONNX 模型 | 最小集 + `openvino_onnx_frontend.dll` |
| GPU 推理 | 最小集 + `openvino_intel_gpu_plugin.dll`（另需系统已装 Intel GPU 驱动提供的 OpenCL） |

> `plugins.xml` 必须与 `openvino.dll` 等 DLL 放在同一目录，否则插件通常无法自动定位。
> 完整 DLL 功能详表与部署指南见 [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md)。

## 绿色版部署（免安装 / 解压即用）

目标：不安装 OpenVINO、不安装 VC_redist、不设置系统环境变量、不修改 `PATH`，解压即可运行。

**原理简述**：

1. **exe 同目录 DLL 优先加载**：Windows DLL 搜索顺序中，可执行文件所在目录通常优先于 `PATH` 与 `System32`，因此将全部依赖 DLL 放在 exe 同目录即可被优先找到；
2. **plugins.xml 同目录自动定位**：OpenVINO 通常按“`OPENVINO_PLUGINS_XML` 环境变量 → `openvino.dll` 同目录”的顺序查找 `plugins.xml`，绿色化场景下放在同目录即可，无需环境变量【待实机验证边界条件】；
3. **app-local VC++ 运行时**：将 `vcruntime140.dll`、`vcruntime140_1.dll`、`msvcp140.dll` 放在 exe 同目录，通常即可免装 VC_redist（Windows 10+ 内置 UCRT，无需额外分发）。

> **为什么不用静态 CRT（/MT / crt-static）做单文件**：官方 OpenVINO DLL 均为 /MD 构建，静态 CRT 无法免除三件套分发，反而引入进程内双 CRT 并存风险，详见 [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md)。

**部署清单**：OpenVINO DLL 最小集（见上表）+ VC++ 运行时 3 件套（`vcruntime140.dll`、`vcruntime140_1.dll`、`msvcp140.dll`）。

**PowerShell 操作示例**：

```powershell
# 1. 构建 Release 版
cargo build --release

# 2. 从 OpenVINO 解压包复制最小 DLL 集与 plugins.xml（示例路径，请按实际修改）
$ov = "C:\openvino_2026\runtime\bin\intel64\Release"
$dst = "target\release"
Copy-Item "$ov\openvino.dll","$ov\openvino_c.dll","$ov\openvino_intel_cpu_plugin.dll","$ov\openvino_ir_frontend.dll","$ov\plugins.xml" $dst
Copy-Item "C:\openvino_2026\runtime\3rdparty\tbb\bin\tbb12.dll" $dst

# 3. 复制 VC++ 运行时 3 件套（需 Release 版，可从本机 System32 或 VS 分发目录获取）
Copy-Item "C:\Windows\System32\vcruntime140.dll","C:\Windows\System32\vcruntime140_1.dll","C:\Windows\System32\msvcp140.dll" $dst

# 4. 免环境变量直接运行（不设置 OPENVINO_INSTALL_DIR / PATH）
cd $dst; .\openvino-rust-demo.exe
```

**故障排查（精简版）**：

| 症状 | 原因 | 解决方案 |
| --- | --- | --- |
| 找不到 plugins.xml / 设备插件加载失败 | `plugins.xml` 未与 `openvino.dll` 同目录 | 将 `plugins.xml` 复制到 DLL 同目录；必要时用 `OPENVINO_PLUGINS_XML` 环境变量兜底 |
| 提示缺少 `openvino.dll` 等 DLL | 依赖 DLL 未复制齐全 | 按最小集清单核对 exe 同目录文件；用 `dumpbin /imports` 检查缺失项 |
| vcruntime 冲突 / 运行异常 | 系统 SxS 策略可能优先加载全局版本【待实机验证】，或误用了 Debug 版运行时 | 确认携带 Release 版 VC++ 运行时 DLL，且版本不低于构建机版本 |

更完整的决策树、目录结构与排查方法见 [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md)。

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
- [x] DLL 清单与绿色版部署文档（[docs/DEPLOYMENT.md](docs/DEPLOYMENT.md)）
- [ ] 绿色版打包脚本（scripts/pack_portable.ps1）

## 许可证

本项目采用 [Apache-2.0](LICENSE) 许可证。
