# Portable Deployment Guide

> Language: [中文版](DEPLOYMENT.md) | English

> Related docs: project overview in [../README.en.md](../README.en.md) (Chinese version [../README.md](../README.md)); technical plan and deployment strategy design in [PLAN.md](PLAN.md).

## 1. Goal Definition

Portable = **no installation, no system environment variables, no PATH changes, unzip and run**:

- No OpenVINO installation on the target machine, no VC_redist installer run;
- No environment variables such as `OPENVINO_INSTALL_DIR` or `OPENVINO_PLUGINS_XML`, no `PATH` modification;
- Copy / unzip the release directory as a whole to any path on the target machine, then double-click or run the exe from the command line directly.

## 2. DLL Reference Table

> The list is based on the official OpenVINO Local Distribution documentation (2026.1.0 naming); the actual extracted package on real hardware is authoritative.

### Core layer

| File name | Responsibility | Required? | Dependencies |
| --- | --- | --- | --- |
| `openvino.dll` | Inference engine core and plugin management | Required | Depends on `tbb.dll` |
| `openvino_c.dll` | C API layer (the direct entry point for openvino-rs FFI bindings) | Required | Depends on `openvino.dll` |
| `tbb.dll` / `tbb12.dll` | oneTBB parallelism library | Required | Hard dependency of `openvino.dll`; file-name-to-version mapping (to be verified on real hardware) |
| `plugins.xml` | Plugin configuration file (device name → plugin DLL mapping) | Required | Must be in the same directory as `openvino.dll` |

### Device plugin layer

| File name | Responsibility | Required? | Dependencies |
| --- | --- | --- | --- |
| `openvino_intel_cpu_plugin.dll` | CPU inference plugin | As needed (for CPU inference) | Depends on the core layer |
| `openvino_intel_gpu_plugin.dll` | Intel GPU inference plugin | As needed (for GPU inference) | Depends on the core layer; also requires the system OpenCL provided by the Intel GPU driver |
| `openvino_intel_npu_plugin.dll` | Intel NPU inference plugin | As needed (for NPU inference) | Depends on the core layer; requires the system NPU driver |

### Model frontend layer

| File name | Responsibility | Required? | Dependencies |
| --- | --- | --- | --- |
| `openvino_ir_frontend.dll` | Reads OpenVINO IR (.xml/.bin) models | As needed (when loading IR models) | Depends on the core layer |
| `openvino_onnx_frontend.dll` | Reads ONNX models | As needed (when loading .onnx) | Depends on the core layer |
| `openvino_tensorflow_frontend.dll` | Reads TensorFlow models | As needed | Depends on the core layer |
| `openvino_tensorflow_lite_frontend.dll` | Reads TensorFlow Lite models | As needed | Depends on the core layer |
| `openvino_paddle_frontend.dll` | Reads PaddlePaddle models | As needed | Depends on the core layer |
| `openvino_pytorch_frontend.dll` | Reads PyTorch models | As needed | Depends on the core layer |

### Execution mode layer

| File name | Responsibility | Required? | Dependencies |
| --- | --- | --- | --- |
| `openvino_auto_plugin.dll` | AUTO device auto-selection | Optional (when explicitly using the `AUTO` device) | Depends on the core layer and the actual device plugins |
| `openvino_hetero_plugin.dll` | HETERO heterogeneous execution | Optional (when explicitly using `HETERO`) | Depends on the core layer and the actual device plugins |
| `openvino_auto_batch_plugin.dll` | Automatic batching | Optional (when using `BATCH`) | Depends on the core layer and the actual device plugins |

### VC++ runtime layer

| File name | Responsibility | Required? | Dependencies |
| --- | --- | --- | --- |
| `vcruntime140.dll` | VC++ base runtime | Required (for app-local deployment) | Release build required; on Windows 10+ the UCRT is provided by the OS |
| `vcruntime140_1.dll` | VC++ runtime supplement (x64 exception handling) | Required (for app-local deployment) | Same as above |
| `msvcp140.dll` | C++ standard library runtime | Required (for app-local deployment) | Same as above |

## 3. Minimal Set Decision Tree

```text
Q1. Which device is used for inference?
├── CPU        → ship openvino_intel_cpu_plugin.dll
├── Intel GPU  → ship openvino_intel_gpu_plugin.dll (target machine needs the GPU driver / OpenCL installed)
└── Intel NPU  → ship openvino_intel_npu_plugin.dll (target machine needs the NPU driver installed)

Q2. Which model format is loaded?
├── IR (.xml/.bin) → ship openvino_ir_frontend.dll
├── ONNX (.onnx)   → ship openvino_onnx_frontend.dll
└── Other formats  → ship the corresponding *_frontend.dll (TF / TF Lite / Paddle / PyTorch)

Q3. Are AUTO / HETERO / BATCH execution modes used?
├── No  → no extra files needed
└── Yes → add openvino_auto_plugin.dll / openvino_hetero_plugin.dll /
         openvino_auto_batch_plugin.dll (plus all device plugins that may be selected)

All branches above + the core layer (openvino.dll, openvino_c.dll, tbb.dll, plugins.xml) = final list
```

**Example list 1: CPU + IR (minimal set, on the order of ~20 MB)**

- `openvino.dll`
- `openvino_c.dll`
- `openvino_intel_cpu_plugin.dll`
- `openvino_ir_frontend.dll`
- `tbb.dll` (or `tbb12.dll`)
- `plugins.xml`

**Example list 2: CPU + ONNX**

- All files from the minimal set above
- `openvino_onnx_frontend.dll`

**Example list 3: GPU + IR**

- Replace `openvino_intel_cpu_plugin.dll` in example list 1 with `openvino_intel_gpu_plugin.dll` (ship both if CPU fallback is needed)
- The remaining files are the same as example list 1 (`openvino.dll`, `openvino_c.dll`, `openvino_ir_frontend.dll`, `tbb.dll`, `plugins.xml`)
- Note: the GPU scenario usually relies on the system OpenCL provided by the target machine's Intel GPU driver (`OpenCL.dll` is installed by the driver and is not shipped with the package)

**Example list 4: NPU + IR**

- Replace `openvino_intel_cpu_plugin.dll` in example list 1 with `openvino_intel_npu_plugin.dll`
- The remaining files are the same as example list 1
- Note: the target machine must have the Intel NPU driver installed (to be verified on real hardware)

> When using the `AUTO` device auto-selection, additionally ship `openvino_auto_plugin.dll` on top of the lists above (plus all device plugins that may be selected).

## 4. Portable Directory Layout Example

```text
dist/
├── openvino-rust-demo.exe          # cargo build --release output
├── openvino.dll                    # OpenVINO core
├── openvino_c.dll                  # C API layer
├── openvino_intel_cpu_plugin.dll   # CPU plugin
├── openvino_ir_frontend.dll        # IR frontend
├── tbb12.dll                       # oneTBB parallelism library
├── plugins.xml                     # plugin config (must be in the same directory as openvino.dll)
├── vcruntime140.dll                # the three VC++ runtime DLLs (app-local)
├── vcruntime140_1.dll
├── msvcp140.dll
└── models/
    ├── model.xml                   # IR model topology
    └── model.bin                   # IR model weights
```

## 5. Deployment Steps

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

## 6. CRT Linkage and Stability (/MT vs /MD)

### 6.1 What /MD and /MT mean

- **/MD (dynamically linked CRT, MSVC default)**: the exe / DLLs load runtime DLLs such as `vcruntime140.dll` and `msvcp140.dll` at run time, and the whole process shares a single CRT. Rust's `*-pc-windows-msvc` targets default to the /MD equivalent.
- **/MT (statically linked CRT)**: the CRT is statically compiled into the binary, so the binary itself no longer depends on the VC++ runtime DLLs (the "single file" effect). On the Rust side this corresponds to `crt-static`; configuration example (`.cargo/config.toml`):

```toml
[target.x86_64-pc-windows-msvc]
rustflags = ["-C", "target-feature=+crt-static"]
```

### 6.2 Key constraint: the official OpenVINO DLLs are /MD builds

The Intel official prebuilt OpenVINO DLLs (`openvino.dll`, `openvino_c.dll`, `tbb.dll`, etc.) are all /MD builds and load `msvcp140.dll` / `vcruntime140.dll` themselves at run time. Therefore enabling `crt-static` on the exe side only removes the **exe's own** dependency on the runtime DLLs — as long as the official OpenVINO DLLs are shipped, the three VC++ runtime DLLs must still be distributed in the same directory.

### 6.3 Stability comparison of the three options

| Option | exe CRT | OpenVINO DLL CRT | CRT instances in process | Still needs the three runtime DLLs? | Stability assessment | Verdict |
| --- | --- | --- | --- | --- | --- | --- |
| Option 1: all /MD + app-local three runtime DLLs | /MD (Rust default) | /MD (official as-is) | 1 | Yes (shipped with the exe) | Most stable: single CRT, consistent with the official build configuration | **Recommended** |
| Option 2: exe crt-static + OpenVINO /MD | /MT (crt-static) | /MD (official as-is) | 2 coexisting | Yes (still required) | Usually runs, but cross-CRT heap risks are "hard to debug when things go wrong" | Not recommended: lower stability, zero benefit |
| Option 3: rebuild OpenVINO from source with /MT | /MT | /MT (rebuilt yourself) | one embedded per DLL | No | Least stable: configuration untested by the vendor, highest cross-DLL memory/state risk | Rejected: loses the official upgrade channel, conflicts with the "use official prebuilt packages" route |

### 6.4 Why all-/MD is the most stable

1. **Single CRT instance**: the whole process has exactly one CRT — one heap, one set of runtime state — with no hazards from passing memory / handles / locale state across CRTs;
2. **Consistent with the official build**: 100% identical to Intel's official OpenVINO build and test configuration, following the officially validated path;
3. **Zero configuration**: the Rust msvc target defaults to the /MD equivalent, so no extra build configuration is needed.

### 6.5 Conclusion

Change nothing (Rust default /MD) and put the three VC++ runtime DLLs together with the OpenVINO DLLs in the exe's directory — this is both the most stable and the least effort; the "true single file" /MT route does not hold in an architecture where FFI bindings link against the official prebuilt OpenVINO.

## 7. Troubleshooting

### 7.1 DLL load failure (missing openvino.dll / tbb.dll, etc.)

- **Diagnosis**:
  - Check that the files in the exe's directory match the minimal-set list;
  - Use `dumpbin /imports openvino-rust-demo.exe` (and run it recursively on each DLL) to inspect the import table for missing dependencies.
- **Solution**: copy the missing DLLs from the extracted OpenVINO package; note that the `tbb.dll` / `tbb12.dll` file name may differ across versions (to be verified on real hardware) — the files actually present in the extracted package are authoritative.

### 7.2 Plugin load failure (plugins.xml not found / device not found)

- **Diagnosis**:
  - Confirm `plugins.xml` is in the same directory as `openvino.dll`;
  - Confirm the plugin DLLs referenced in `plugins.xml` (e.g. `openvino_intel_cpu_plugin.dll`) are present in the same directory;
  - For GPU / NPU scenarios, confirm the corresponding driver is installed on the target machine.
- **Solution**: complete the same-directory files; if it still fails, set the `OPENVINO_PLUGINS_XML` environment variable to point explicitly at `plugins.xml` as a fallback (this breaks the "no environment variables" goal and is for diagnosis and temporary workaround only).

### 7.3 VC++ runtime conflict / crash

- **Diagnosis**:
  - Check that the exe's directory contains the Release builds of `vcruntime140.dll`, `vcruntime140_1.dll` and `msvcp140.dll` (Debug builds carry a `d` suffix and must not be distributed);
  - The system SxS policy may prefer loading the globally installed version over the same-directory version (to be verified on real hardware); use tools such as Process Explorer to inspect the actual loaded DLL paths.
- **Solution**: make sure the shipped runtime DLL versions are not older than those on the build machine; consistently use Release builds with the Release runtime.

## 8. Items to Verify on Real Hardware

Consistent with the "items to verify on real hardware" list in [PLAN.md](PLAN.md):

1. The system SxS policy's conflict behavior with app-local VC++ runtimes (whether the globally installed version overrides the same-directory version);
2. Stability of the `runtime-linking` feature in production environments;
3. Edge cases of the `plugins.xml` lookup (loading from network drive paths, restricted-permission environments);
4. The mapping between `tbb.dll` / `tbb12.dll` and specific OpenVINO versions.
