# 绿色版打包脚本

`pack_portable.ps1` 用于自动组装 OpenVINO Rust 推理演示程序的**免安装部署目录**（解压即用）。

## 功能简介

脚本将自动完成以下操作：

1. 校验输入参数（OpenVINO / TBB 目录）
2. 执行 `cargo build --release` 编译 Release 版本（可通过 `-SkipBuild` 跳过）
3. 自动检测 `target\release` 下的 exe 并复制到输出目录
4. **全量复制 OpenVINO bin 目录下所有文件**（插件、前端、opencl 等，不硬编码文件名）
5. **全量复制 TBB 目录下所有文件**（`tbb.dll`、`tbbmalloc.dll` 等，不硬编码文件名）
6. （可选）复制 VC++ 运行时（通过 `-VCRedistPath` 指定）
7. （可选）打包模型文件
8. 验证所有文件到位
9. 打印打包摘要（文件列表 + 总大小 + 运行说明）

## 前置条件

| 条件 | 说明 |
| --- | --- |
| **Rust 工具链** | 已安装 `stable-x86_64-pc-windows-msvc`（需 MSVC 链接器），使用 `-SkipBuild` 时可省略 |
| **OpenVINO Runtime** | 已解压安装包，知道 `runtime\bin\intel64\Release` 和 `runtime\3rdparty\tbb\bin` 的实际路径 |
| **PowerShell** | 5.1 或更高版本 |

## 用法

### 基本用法（仅打包 exe + DLL，不含模型）

```powershell
.\pack_portable.ps1 -OpenVINOPath "C:\openvino_2026\runtime\bin\intel64\Release" -TBBPath "C:\openvino_2026\runtime\3rdparty\tbb\bin"
```

### 打包模型

```powershell
.\pack_portable.ps1 `
    -OpenVINOPath "C:\openvino_2026\runtime\bin\intel64\Release" `
    -TBBPath "C:\openvino_2026\runtime\3rdparty\tbb\bin" `
    -ModelDir "C:\models\my_ir_model"
```

### 包含 VC++ 运行时（推荐用于分发）

```powershell
.\pack_portable.ps1 `
    -OpenVINOPath "C:\openvino_2026\runtime\bin\intel64\Release" `
    -TBBPath "C:\openvino_2026\runtime\3rdparty\tbb\bin" `
    -VCRedistPath "C:\vc_redist_extracted"
```

> 将 VC++ Redist 安装包解压到指定目录，脚本会全量复制其中的 DLL。
> 这样目标机无需安装 VC++ Redist。

### 跳过编译（已有编译产物时）

```powershell
.\pack_portable.ps1 `
    -OpenVINOPath "C:\openvino_2026\runtime\bin\intel64\Release" `
    -TBBPath "C:\openvino_2026\runtime\3rdparty\tbb\bin" `
    -SkipBuild
```

### 指定输出目录

```powershell
.\pack_portable.ps1 `
    -OpenVINOPath "C:\openvino_2026\runtime\bin\intel64\Release" `
    -TBBPath "C:\openvino_2026\runtime\3rdparty\tbb\bin" `
    -OutputDir "release_v1.0"
```

## 参数说明

| 参数 | 必填 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `-OpenVINOPath` | 是 | （无） | OpenVINO runtime bin 目录路径，脚本会复制该目录下所有文件 |
| `-TBBPath` | 是 | （无） | TBB DLL 目录路径，脚本会复制该目录下所有文件 |
| `-OutputDir` | 否 | `dist` | 输出目录路径，打包结果将写入此目录 |
| `-ModelDir` | 否 | （无） | 要一起打包的模型目录，内容将复制到 `输出目录\models\` |
| `-VCRedistPath` | 否 | （无） | VC++ Redist 解压目录，脚本会复制该目录下所有文件。不提供则目标机需已安装 VC++ Redist |
| `-SkipBuild` | 否 | `false` | 跳过 `cargo build --release`，直接使用 `target\release` 下的已有产物 |

## 输出目录结构

```text
dist/
├── velox-ov-rs-playground.exe          # cargo build --release 产物（自动检测）
├── openvino.dll                        # OpenVINO 核心（必需）
├── openvino_c.dll                      # C API 层（必需）
├── plugins.xml                         # 插件配置（必需，与 openvino.dll 同目录）
├── openvino_intel_cpu_plugin.dll       # CPU 插件
├── openvino_intel_gpu_plugin.dll       # GPU 插件（如存在）
├── openvino_intel_npu_plugin.dll       # NPU 插件（如存在）
├── openvino_ir_frontend.dll            # IR 前端
├── openvino_onnx_frontend.dll          # ONNX 前端（如存在）
├── openvino_auto_plugin.dll            # AUTO 设备插件（如存在）
├── opencl.dll                          # OpenCL 支持（如存在）
├── ...                                 # OpenVINO bin 目录下其他 DLL
├── tbb12.dll                           # oneTBB 并行库
├── tbbmalloc.dll                       # TBB 内存分配器（如存在）
├── ...                                 # TBB 目录下其他 DLL
├── vcruntime140.dll                    # VC++ 运行时（仅当指定 -VCRedistPath 时存在）
├── vcruntime140_1.dll
├── msvcp140.dll
└── models/                             # 仅当指定 -ModelDir 时存在
    ├── model.xml
    └── model.bin
```

> 脚本采用全量复制策略：将 OpenVINO bin 目录和 TBB 目录下的所有文件全部复制。
> exe 名称从 `target\release` 自动检测，不硬编码。

## 常见问题 / 故障排查

### 1. 编译失败：`cargo build --release` 报错

- 确认已安装 Rust 工具链（`rustup show`）
- 确认使用 MSVC 工具链（`stable-x86_64-pc-windows-msvc`），而非 GNU
- 确认已安装 Visual Studio Build Tools 或 Visual Studio（含 C++ 工作负载）

### 2. 找不到 DLL 文件

- 确认 `-OpenVINOPath` 指向的是 `runtime\bin\intel64\Release` 目录，而非 OpenVINO 安装根目录
- 确认 `-TBBPath` 指向包含 `tbb*.dll` 的目录
- 不同版本的 OpenVINO 目录结构可能不同，请以实际解压包为准

### 3. TBB DLL / 插件 DLL 未找到

- 脚本全量复制 OpenVINO bin 目录和 TBB 目录下的所有 DLL，不硬编码文件名
- 如果目录中缺少预期文件，请检查 OpenVINO 安装包是否完整

### 4. 运行时报 "找不到 openvino.dll"

- 确认输出目录中所有 DLL 与 exe 在同一层级
- 确认 `plugins.xml` 与 `openvino.dll` 同目录
- 用 `dumpbin /imports velox-ov-rs-playground.exe` 检查导入依赖

### 5. VC++ 运行时问题

- 如果打包时指定了 `-VCRedistPath`，VC++ 运行时 DLL 会随包分发，目标机无需额外安装
- 如果未指定 `-VCRedistPath`，目标机需已安装 [Visual C++ Redistributable](https://aka.ms/vs/17/release/vc_redist.x64.exe)
- 确认 VC++ 运行时 DLL 是 Release 版本（不带 `d` 后缀）

### 6. 目标机上运行崩溃

- 确认打包时使用的是 **Release** 构建（非 Debug）
- 确认 VC++ 运行时 DLL 是 Release 版本（不带 `d` 后缀）
- 使用 Process Explorer 等工具检查实际加载的 DLL 路径
