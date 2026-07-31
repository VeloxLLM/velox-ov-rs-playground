# 技术方案：Rust 集成 OpenVINO 推理能力

## 候选方案对比

| 方案 | 描述 | 工作量估计 | 优点 | 缺点 |
| --- | --- | --- | --- | --- |
| **A. FFI 绑定 C API（选定）** | 使用 Intel 官方 [openvino-rs](https://github.com/intel/openvino-rs)（`openvino` crate v0.11，对应 OpenVINO 2026.1.0）绑定 OpenVINO C API | **5~8 周** | 官方维护、绑定成熟稳定；C ABI 稳定；完整继承 OpenVINO 的全部硬件支持（CPU / GPU / NPU）与模型格式支持 | 运行时仍需携带原生 DLL（openvino.dll、openvino_c.dll、CPU 插件、tbb.dll 等），部署包体积较大，非纯 Rust |
| B. 完整 Rust 重写 | 用纯 Rust 重新实现推理引擎（算子、图优化、硬件后端） | 2~5 年 | 纯 Rust、无原生依赖、内存安全 | 工作量完全不可行；难以追平 OpenVINO 的性能优化与硬件覆盖；生态成熟度差距巨大 |
| C. cxx / autocxx 绑定 C++ API | 通过 cxx / autocxx 直接绑定 OpenVINO C++ API | 数月 | 可访问 C++ API 的完整能力面 | C++ ABI 复杂（模板、异常、STL 类型），autocxx 对 OpenVINO 头文件覆盖不完整；绑定层需自行长期维护，升级成本高 |

## 结论

选定 **方案 A**：

- FFI 绑定方案成熟，由 Intel 官方维护，随 OpenVINO 版本同步更新；
- 工作量可控（约 5~8 周即可交付模型加载 + 推理示例 + 部署方案）；
- 完整继承 OpenVINO 的全硬件后端支持，无需自行实现任何算子；
- 已知代价：非纯 Rust 方案，运行时仍需携带 OpenVINO 原生 DLL，需要在部署文档与打包脚本中处理 DLL 分发问题。

## 后续里程碑

1. 环境搭建：安装 Rust 工具链与 OpenVINO Runtime，验证 `cargo build` 链接成功；
2. 模型加载：接入 `openvino::Core`，加载 IR / ONNX 模型并打印输入输出信息；
3. 推理示例：完成一个端到端推理 demo（预处理 → 推理 → 后处理）；
4. 部署：整理 DLL 携带清单与打包脚本，分三步推进：
   1. DLL 清单与部署文档（[DEPLOYMENT.md](DEPLOYMENT.md)，本次完成）；
   2. 绿色打包脚本 `scripts/pack_portable.ps1`（后续）；
   3. CI 验证：在干净环境中自动化验证绿色包可运行（后续）。

## 部署策略：绿色版方案设计

绿色版定义：免安装、免系统环境变量、免 `PATH` 修改，解压即用。用户操作指南见 [DEPLOYMENT.md](DEPLOYMENT.md)（[English](DEPLOYMENT.en.md)），本节记录方案设计依据。

### 1. DLL 最小化选取

OpenVINO Windows 包的 DLL 可按三层分类，选取时逐层决策：

- **核心层（必选）**：`openvino.dll`（推理引擎核心与插件管理）、`openvino_c.dll`（C API 层，Rust FFI 必需，依赖 `openvino.dll`）、`tbb.dll` / `tbb12.dll`（oneTBB 并行库，`openvino.dll` 硬依赖）、`plugins.xml`（插件配置文件）；
- **设备插件层（按推理设备裁剪）**：`openvino_intel_cpu_plugin.dll` / `openvino_intel_gpu_plugin.dll`（GPU 另需系统 OpenCL）/ `openvino_intel_npu_plugin.dll`，以及执行模式插件 `openvino_auto_plugin.dll`（AUTO 自动选择）、`openvino_hetero_plugin.dll`（异构）、`openvino_auto_batch_plugin.dll`（自动批处理）；
- **模型前端层（按模型格式裁剪）**：`openvino_ir_frontend.dll` / `openvino_onnx_frontend.dll` / `openvino_tensorflow_frontend.dll` / `openvino_tensorflow_lite_frontend.dll` / `openvino_paddle_frontend.dll` / `openvino_pytorch_frontend.dll`。

CPU + IR 参考清单（约 20 MB 量级）：`openvino.dll`、`openvino_c.dll`、`openvino_intel_cpu_plugin.dll`、`openvino_ir_frontend.dll`、`tbb.dll`（或 `tbb12.dll`）、`plugins.xml`。

裁剪原则：按实际使用的推理设备裁剪插件层，按实际加载的模型格式裁剪前端层；核心层不可裁剪。

### 2. VC++ 运行时 app-local 部署

两种分发方式对比：

| 维度 | app-local（随 exe 分发） | 安装 VC_redist |
| --- | --- | --- |
| 管理员权限 | 不需要 | 需要 |
| 离线可用 | 是（DLL 随包携带） | 需提前下载安装器 |
| 版本可控 | 是（版本随包固定） | 系统级共享，可能被其他软件升级 |
| 系统级共享 / 统一安全更新 | 否（每个应用各带一份） | 是 |

app-local 方式：将 `vcruntime140.dll`、`vcruntime140_1.dll`、`msvcp140.dll` 放 exe 同目录；Windows 10+ 内置 UCRT，无需额外分发。

已知风险与缓解：

- 系统 SxS 策略可能优先加载全局已安装版本而非同目录版本【待实机验证】；缓解：保证随行 DLL 版本不低于构建机版本，避免低版本兼容问题；
- Debug / Release 运行时不兼容；缓解：只分发 Release 版运行时（`vcruntime140.dll` 等，不带 `d` 后缀），并用 Release 构建 exe。

**CRT 链接方式决策**：选定 **全 /MD + app-local 三件套**（Rust msvc target 默认即 /MD，零配置）。否决 exe 侧 `crt-static`：官方 OpenVINO DLL 均为 /MD 构建，静态 CRT 既免不掉三件套分发，又引入进程内双 CRT 并存的跨堆风险；否决 OpenVINO 源码 /MT 重编译：官方未测试配置、跨 DLL 内存/状态风险最高，且与方案 A"用官方预编译包"路线冲突。详见 [DEPLOYMENT.md](DEPLOYMENT.md) 的"CRT 链接方式与稳定性（/MT vs /MD）"章节。

### 3. plugins.xml 处理

- 查找顺序：`OPENVINO_PLUGINS_XML` 环境变量 → `openvino.dll` 同目录 → 带版本后缀的子目录【待实机验证边界条件】；
- 绿色化下只需将 `plugins.xml` 与 `openvino.dll` 同目录放置，通常无需任何环境变量；
- 可手工删减 `plugins.xml` 中未携带插件的条目（如只保留 CPU），但未引用的条目通常不会触发加载，精简收益有限。

### 4. openvino-finder 与 runtime-linking

- **构建期定位**：openvino-rs 的 `openvino-finder` 在构建时按 `OPENVINO_INSTALL_DIR` 环境变量 → `PATH` → 默认安装路径的顺序定位 OpenVINO 库，因此开发机仍需设置 `OPENVINO_INSTALL_DIR`（仅构建期）；
- **运行期动态加载**：`runtime-linking` 特性支持在运行期动态加载 OpenVINO 库而非链接期绑定，生产环境稳定性【待实机验证】；
- **绿色化协同**：默认链接方式下，只要目标机上 DLL 与 exe 同目录，Windows 加载器即可找到它们，无需 `openvino-finder` 参与运行期定位；`runtime-linking` 可作为备选增强（如需在运行期提示友好错误）。

### 待实机验证清单

1. 系统 SxS 策略与 app-local VC++ 运行时的冲突行为（全局版本是否覆盖同目录版本）；
2. `runtime-linking` 特性在生产环境的稳定性；
3. `plugins.xml` 查找的边界条件（网络驱动器路径加载、受限权限环境）；
4. `tbb.dll` / `tbb12.dll` 与 OpenVINO 具体版本的对应关系。
