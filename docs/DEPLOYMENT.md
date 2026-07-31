# 绿色版部署指南（Portable Deployment Guide）

> 语言：中文版 | [English](DEPLOYMENT.en.md)

> 相关文档：项目说明见 [../README.md](../README.md)（英文版 [../README.en.md](../README.en.md)），技术方案与部署策略设计见 [PLAN.md](PLAN.md)。

## 1. 目标定义

绿色版 = **免安装、免系统环境变量、免 PATH 修改、解压即用**：

- 目标机上不安装 OpenVINO，不运行 VC_redist 安装器；
- 不设置 `OPENVINO_INSTALL_DIR`、`OPENVINO_PLUGINS_XML` 等任何环境变量，不修改 `PATH`；
- 将发布目录整体复制 / 解压到目标机任意路径，直接双击或命令行运行 exe。

## 2. DLL 功能详表

> 清单基于 OpenVINO 官方 Local Distribution 文档（2026.1.0 命名），具体以实机解压包为准。

### 核心层

| 文件名 | 职责 | 必需性 | 依赖关系 |
| --- | --- | --- | --- |
| `openvino.dll` | 推理引擎核心与插件管理 | 必需 | 依赖 `tbb.dll` |
| `openvino_c.dll` | C API 层（openvino-rs FFI 绑定的直接入口） | 必需 | 依赖 `openvino.dll` |
| `tbb.dll` / `tbb12.dll` | oneTBB 并行库 | 必需 | `openvino.dll` 硬依赖；文件名与版本对应关系【待实机验证】 |
| `plugins.xml` | 插件配置文件（设备名 → 插件 DLL 映射） | 必需 | 须与 `openvino.dll` 同目录 |

### 设备插件层

| 文件名 | 职责 | 必需性 | 依赖关系 |
| --- | --- | --- | --- |
| `openvino_intel_cpu_plugin.dll` | CPU 推理插件 | 按需（用 CPU 推理时） | 依赖核心层 |
| `openvino_intel_gpu_plugin.dll` | Intel GPU 推理插件 | 按需（用 GPU 推理时） | 依赖核心层；另需系统 Intel GPU 驱动提供的 OpenCL |
| `openvino_intel_npu_plugin.dll` | Intel NPU 推理插件 | 按需（用 NPU 推理时） | 依赖核心层；需系统 NPU 驱动 |

### 模型前端层

| 文件名 | 职责 | 必需性 | 依赖关系 |
| --- | --- | --- | --- |
| `openvino_ir_frontend.dll` | 读取 OpenVINO IR（.xml/.bin）模型 | 按需（加载 IR 模型时） | 依赖核心层 |
| `openvino_onnx_frontend.dll` | 读取 ONNX 模型 | 按需（加载 .onnx 时） | 依赖核心层 |
| `openvino_tensorflow_frontend.dll` | 读取 TensorFlow 模型 | 按需 | 依赖核心层 |
| `openvino_tensorflow_lite_frontend.dll` | 读取 TensorFlow Lite 模型 | 按需 | 依赖核心层 |
| `openvino_paddle_frontend.dll` | 读取 PaddlePaddle 模型 | 按需 | 依赖核心层 |
| `openvino_pytorch_frontend.dll` | 读取 PyTorch 模型 | 按需 | 依赖核心层 |

### 执行模式层

| 文件名 | 职责 | 必需性 | 依赖关系 |
| --- | --- | --- | --- |
| `openvino_auto_plugin.dll` | AUTO 设备自动选择 | 可选（显式用 `AUTO` 设备时） | 依赖核心层与实际设备插件 |
| `openvino_hetero_plugin.dll` | HETERO 异构执行 | 可选（显式用 `HETERO` 时） | 依赖核心层与实际设备插件 |
| `openvino_auto_batch_plugin.dll` | 自动批处理 | 可选（用 `BATCH` 时） | 依赖核心层与实际设备插件 |

### VC++ 运行时层

| 文件名 | 职责 | 必需性 | 依赖关系 |
| --- | --- | --- | --- |
| `vcruntime140.dll` | VC++ 基础运行时 | 必需（app-local 部署时） | 需 Release 版；Windows 10+ 的 UCRT 由系统内置提供 |
| `vcruntime140_1.dll` | VC++ 运行时补充（x64 异常处理） | 必需（app-local 部署时） | 同上 |
| `msvcp140.dll` | C++ 标准库运行时 | 必需（app-local 部署时） | 同上 |

## 3. 最小集合决策树

```text
Q1. 用什么设备推理？
├── CPU        → 携带 openvino_intel_cpu_plugin.dll
├── Intel GPU  → 携带 openvino_intel_gpu_plugin.dll（目标机需已装 GPU 驱动 / OpenCL）
└── Intel NPU  → 携带 openvino_intel_npu_plugin.dll（目标机需已装 NPU 驱动）

Q2. 加载什么格式的模型？
├── IR (.xml/.bin) → 携带 openvino_ir_frontend.dll
├── ONNX (.onnx)   → 携带 openvino_onnx_frontend.dll
└── 其他格式       → 携带对应 *_frontend.dll（TF / TF Lite / Paddle / PyTorch）

Q3. 是否使用 AUTO / HETERO / BATCH 执行模式？
├── 否 → 无需额外文件
└── 是 → 追加 openvino_auto_plugin.dll / openvino_hetero_plugin.dll /
         openvino_auto_batch_plugin.dll（以及所有可能被选中的设备插件）

以上所有分支 + 核心层（openvino.dll、openvino_c.dll、tbb.dll、plugins.xml）= 最终清单
```

**示例清单一：CPU + IR（最小集，约 20 MB 量级）**

- `openvino.dll`
- `openvino_c.dll`
- `openvino_intel_cpu_plugin.dll`
- `openvino_ir_frontend.dll`
- `tbb.dll`（或 `tbb12.dll`）
- `plugins.xml`

**示例清单二：CPU + ONNX**

- 上述最小集全部文件
- `openvino_onnx_frontend.dll`

**示例清单三：GPU + IR**

- 示例清单一中的 `openvino_intel_cpu_plugin.dll` 换为 `openvino_intel_gpu_plugin.dll`（如需 CPU 回退则两者都带）
- 其余文件与示例清单一相同（`openvino.dll`、`openvino_c.dll`、`openvino_ir_frontend.dll`、`tbb.dll`、`plugins.xml`）
- 注意：GPU 场景通常依赖目标机 Intel 显卡驱动提供的系统 OpenCL（`OpenCL.dll` 由驱动安装，不随包分发）

**示例清单四：NPU + IR**

- 示例清单一中的 `openvino_intel_cpu_plugin.dll` 换为 `openvino_intel_npu_plugin.dll`
- 其余文件与示例清单一相同
- 注意：需目标机已安装 Intel NPU 驱动【待实机验证】

> 若使用 `AUTO` 设备自动选择，则在上述清单基础上另加 `openvino_auto_plugin.dll`（以及所有可能被选中的设备插件）。

## 4. 绿色化目录结构示例

```text
dist/
├── openvino-rust-demo.exe          # cargo build --release 产物
├── openvino.dll                    # OpenVINO 核心
├── openvino_c.dll                  # C API 层
├── openvino_intel_cpu_plugin.dll   # CPU 插件
├── openvino_ir_frontend.dll        # IR 前端
├── tbb12.dll                       # oneTBB 并行库
├── plugins.xml                     # 插件配置（必须与 openvino.dll 同目录）
├── vcruntime140.dll                # VC++ 运行时 3 件套（app-local）
├── vcruntime140_1.dll
├── msvcp140.dll
└── models/
    ├── model.xml                   # IR 模型拓扑
    └── model.bin                   # IR 模型权重
```

## 5. 部署步骤

```powershell
# 0. 变量定义（示例路径，请按实际修改）
$ov   = "C:\openvino_2026\runtime\bin\intel64\Release"
$tbb  = "C:\openvino_2026\runtime\3rdparty\tbb\bin"
$dist = "dist"

# 1. 构建 Release 版（VC++ 运行时必须与 Release 构建匹配）
cargo build --release

# 2. 组装绿色目录：exe + 最小 DLL 集 + plugins.xml
New-Item -ItemType Directory -Force $dist | Out-Null
Copy-Item "target\release\openvino-rust-demo.exe" $dist
Copy-Item "$ov\openvino.dll","$ov\openvino_c.dll","$ov\openvino_intel_cpu_plugin.dll","$ov\openvino_ir_frontend.dll","$ov\plugins.xml" $dist
Copy-Item "$tbb\tbb12.dll" $dist

# 3. 复制 VC++ 运行时 3 件套（Release 版，可取自本机 System32 或 VS Redist 目录）
Copy-Item "C:\Windows\System32\vcruntime140.dll","C:\Windows\System32\vcruntime140_1.dll","C:\Windows\System32\msvcp140.dll" $dist

# 4. 免环境变量验证运行（不设置 OPENVINO_INSTALL_DIR / OPENVINO_PLUGINS_XML / PATH）
cd $dist; .\openvino-rust-demo.exe
```

## 6. CRT 链接方式与稳定性（/MT vs /MD）

### 6.1 /MD 与 /MT 的含义

- **/MD（动态链接 CRT，MSVC 默认）**：exe / DLL 在运行时加载 `vcruntime140.dll`、`msvcp140.dll` 等运行时 DLL，整个进程共享同一份 CRT。Rust 的 `*-pc-windows-msvc` target 默认等效 /MD。
- **/MT（静态链接 CRT）**：CRT 被静态编进二进制内部，二进制自身不再依赖 VC++ 运行时 DLL（"单文件"效果）。Rust 侧对应 `crt-static`，配置示例（`.cargo/config.toml`）：

```toml
[target.x86_64-pc-windows-msvc]
rustflags = ["-C", "target-feature=+crt-static"]
```

### 6.2 关键限制：官方 OpenVINO DLL 是 /MD 构建

Intel 官方预编译的 OpenVINO DLL（`openvino.dll`、`openvino_c.dll`、`tbb.dll` 等）均为 /MD 构建，运行时会自行加载 `msvcp140.dll` / `vcruntime140.dll`。因此 exe 侧启用 `crt-static` 只能免除 **exe 自身**对运行时 DLL 的依赖——只要携带官方 OpenVINO DLL，VC++ 运行时 3 件套仍必须同目录分发。

### 6.3 三方案稳定性对比

| 方案 | exe CRT | OpenVINO DLL CRT | 进程内 CRT 份数 | 是否仍需三件套 | 稳定性评价 | 结论 |
| --- | --- | --- | --- | --- | --- | --- |
| 方案一：全 /MD + app-local 三件套 | /MD（Rust 默认） | /MD（官方原样） | 1 份 | 是（随 exe 分发） | 最稳定：单一 CRT，与官方构建配置一致 | **推荐** |
| 方案二：exe crt-static + OpenVINO /MD | /MT（crt-static） | /MD（官方原样） | 2 份并存 | 是（照样要带） | 通常可运行，但跨 CRT 堆风险"出事难查" | 不推荐：稳定性下降、收益为零 |
| 方案三：OpenVINO 源码 /MT 重编译 | /MT | /MT（自行重编译） | 每个 DLL 各嵌一份 | 否 | 最不稳定：官方未测试配置，跨 DLL 内存/状态风险最高 | 否决：失去官方升级通道，与"用官方预编译包"路线冲突 |

### 6.4 为什么全 /MD 最稳定

1. **单一 CRT 实例**：整个进程只有一份 CRT——一个堆、一套运行时状态，不存在跨 CRT 传递内存 / 句柄 / locale 状态的隐患；
2. **与官方构建一致**：与 Intel 官方 OpenVINO 构建和测试配置 100% 一致，走的是官方验证过的路径；
3. **零配置**：Rust msvc target 默认即等效 /MD，无需任何额外构建配置。

### 6.5 结论

什么都不改（Rust 默认 /MD），把 VC++ 运行时 3 件套与 OpenVINO DLL 一起放在 exe 同目录，既最稳定又最省事；"真单文件"的 /MT 路线在 FFI 绑定官方预编译 OpenVINO 的架构下不成立。

## 7. 故障排查

### 7.1 DLL 加载失败（缺少 openvino.dll / tbb.dll 等）

- **诊断**：
  - 核对 exe 同目录文件是否与最小集清单一致；
  - 用 `dumpbin /imports openvino-rust-demo.exe`（以及对各 DLL 递归执行）检查导入表中缺失的依赖项。
- **解决**：从 OpenVINO 解压包补齐缺失 DLL；注意 `tbb.dll` / `tbb12.dll` 文件名随版本可能不同【待实机验证】，以实机解压包内实际文件为准。

### 7.2 插件加载失败（找不到 plugins.xml / 找不到设备）

- **诊断**：
  - 确认 `plugins.xml` 与 `openvino.dll` 在同一目录；
  - 确认 `plugins.xml` 中引用的插件 DLL（如 `openvino_intel_cpu_plugin.dll`）已在同目录；
  - GPU / NPU 场景确认目标机已安装对应驱动。
- **解决**：补齐同目录文件；仍失败时可设置 `OPENVINO_PLUGINS_XML` 环境变量显式指向 `plugins.xml` 作为兜底手段（这会打破"免环境变量"目标，仅用于诊断与临时规避）。

### 7.3 VC++ 运行时冲突 / 崩溃

- **诊断**：
  - 检查 exe 同目录是否包含 Release 版 `vcruntime140.dll`、`vcruntime140_1.dll`、`msvcp140.dll`（Debug 版带 `d` 后缀，不可用于分发）；
  - 系统 SxS 策略可能优先加载全局已安装版本而非同目录版本【待实机验证】，可用 Process Explorer 等工具查看实际加载的 DLL 路径。
- **解决**：确保随行运行时 DLL 版本不低于构建机版本；统一使用 Release 构建与 Release 运行时。

## 8. 待实机验证清单

与 [PLAN.md](PLAN.md) 中"待实机验证清单"一致：

1. 系统 SxS 策略与 app-local VC++ 运行时的冲突行为（全局版本是否覆盖同目录版本）；
2. `runtime-linking` 特性在生产环境的稳定性；
3. `plugins.xml` 查找的边界条件（网络驱动器路径加载、受限权限环境）；
4. `tbb.dll` / `tbb12.dll` 与 OpenVINO 具体版本的对应关系。
