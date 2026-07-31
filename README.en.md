# openvino-rust-demo

> 中文版本：[README.md](README.md)

A Rust OpenVINO inference integration project based on [openvino-rs](https://github.com/intel/openvino-rs).

## Background

[OpenVINO](https://github.com/openvinotoolkit/openvino) is Intel's open-source (Apache 2.0 licensed) high-performance C++ inference engine, supporting CPU / GPU / NPU and other hardware backends.

There are several possible routes to integrate OpenVINO in Rust. This project adopts **Option A: FFI bindings to the OpenVINO C API**:

- Uses the Intel-maintained [openvino-rs](https://github.com/intel/openvino-rs) binding library (`openvino` crate **v0.11**, matching **OpenVINO 2026.1.0**);
- It is **not** a full Rust rewrite (rewriting the inference engine is estimated at 2–5 years of work — not feasible);
- It is also **not** a cxx / autocxx binding to the C++ API (complex C++ ABI, high maintenance cost).

See [docs/PLAN.md](docs/PLAN.md) for the full comparison.

## Prerequisites

To build and run this project locally, you need:

1. **Rust toolchain**: install the stable toolchain via [rustup](https://rustup.rs/) (includes `cargo` and `rustc`).
2. **OpenVINO Runtime**: download the prebuilt Windows package (Archive edition) from the [OpenVINO website](https://www.intel.com/content/www/us/en/developer/tools/openvino-toolkit/download.html) and extract it.
3. **Environment variable**: set `OPENVINO_INSTALL_DIR` to the OpenVINO Runtime installation/extraction directory so that `openvino-finder` can locate the native libraries at build time and runtime.
4. **Visual C++ Redistributable (optional)**: a local development machine usually already has it installed via Visual Studio or other software; for portable deployment, use the app-local approach instead and ship the VC++ runtime DLLs alongside the exe — no VC_redist installation required. See the [Portable Deployment](#portable-deployment-no-installation--unzip-and-run) section below.

> **Note**: openvino-rs is an FFI binding, so the native OpenVINO DLLs are still required at runtime, including
> `openvino.dll`, `openvino_c.dll`, the CPU plugin (e.g. `openvino_intel_cpu_plugin.dll`), `tbb.dll`, etc.
> When deploying, ship these DLLs alongside the executable, or add their directory to `PATH`.

### Minimal DLL Set

| Scenario | Required files |
| --- | --- |
| CPU + IR model (minimal set) | `openvino.dll`, `openvino_c.dll`, `openvino_intel_cpu_plugin.dll`, `openvino_ir_frontend.dll`, `tbb.dll` (or `tbb12.dll`), `plugins.xml` |
| CPU + ONNX model | minimal set + `openvino_onnx_frontend.dll` |
| GPU inference | minimal set + `openvino_intel_gpu_plugin.dll` (also requires the system OpenCL provided by the Intel GPU driver) |

> `plugins.xml` must be placed in the same directory as `openvino.dll` and the other DLLs, otherwise plugins typically cannot be located automatically.
> See [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) for the full DLL reference table and deployment guide.

## Portable Deployment (No Installation / Unzip and Run)

Goal: no OpenVINO installation, no VC_redist installation, no system environment variables, no `PATH` changes — unzip and run.

**How it works**:

1. **DLLs in the exe directory load first**: in the Windows DLL search order, the executable's directory usually takes precedence over `PATH` and `System32`, so placing all dependency DLLs next to the exe makes them load first;
2. **plugins.xml auto-located in the same directory**: OpenVINO typically looks for `plugins.xml` in the order "`OPENVINO_PLUGINS_XML` environment variable → same directory as `openvino.dll`", so in a portable layout placing it in the same directory is sufficient, no environment variable needed (edge cases to be verified on real hardware);
3. **App-local VC++ runtime**: placing `vcruntime140.dll`, `vcruntime140_1.dll` and `msvcp140.dll` next to the exe usually removes the need to install VC_redist (Windows 10+ ships the UCRT, no extra distribution needed).

> **Why not static CRT (/MT / crt-static) for a single file**: the official OpenVINO DLLs are built with /MD, so a static CRT cannot remove the need to ship the three runtime DLLs and instead introduces the risk of two CRTs coexisting in one process. See [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) for details.

**Deployment checklist**: the minimal OpenVINO DLL set (see table above) + the three VC++ runtime DLLs (`vcruntime140.dll`, `vcruntime140_1.dll`, `msvcp140.dll`).

**PowerShell example**:

```powershell
# 1. Build the release binary
cargo build --release

# 2. Copy the minimal DLL set and plugins.xml from the extracted OpenVINO package (example path, adjust as needed)
$ov = "C:\openvino_2026\runtime\bin\intel64\Release"
$dst = "target\release"
Copy-Item "$ov\openvino.dll","$ov\openvino_c.dll","$ov\openvino_intel_cpu_plugin.dll","$ov\openvino_ir_frontend.dll","$ov\plugins.xml" $dst
Copy-Item "C:\openvino_2026\runtime\3rdparty\tbb\bin\tbb12.dll" $dst

# 3. Copy the three VC++ runtime DLLs (Release builds; from local System32 or the VS redist directory)
Copy-Item "C:\Windows\System32\vcruntime140.dll","C:\Windows\System32\vcruntime140_1.dll","C:\Windows\System32\msvcp140.dll" $dst

# 4. Run directly with no environment variables (no OPENVINO_INSTALL_DIR / PATH changes)
cd $dst; .\openvino-rust-demo.exe
```

**Troubleshooting (quick reference)**:

| Symptom | Cause | Solution |
| --- | --- | --- |
| plugins.xml not found / device plugin fails to load | `plugins.xml` is not in the same directory as `openvino.dll` | Copy `plugins.xml` into the DLL directory; use the `OPENVINO_PLUGINS_XML` environment variable as a fallback if needed |
| Missing `openvino.dll` or other DLLs | dependency DLLs were not fully copied | Check the exe directory against the minimal-set list; use `dumpbin /imports` to find missing items |
| vcruntime conflict / abnormal behavior | the system SxS policy may prefer the globally installed version (to be verified on real hardware), or Debug runtime DLLs were used by mistake | Ship Release VC++ runtime DLLs whose version is not older than the build machine's |

See [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) for the full decision tree, directory layout and troubleshooting details.

## Quick Start

> The project is currently at the **skeleton stage** — no actual inference logic is implemented yet. The following shows the expected usage.

```powershell
# Set the OpenVINO installation directory (example path, adjust as needed)
$env:OPENVINO_INSTALL_DIR = "C:\Program Files (x86)\Intel\openvino_2026"

# Build
cargo build

# Run (currently only prints placeholder info)
cargo run
```

## Project Status

- [x] Project skeleton (Cargo project, README, LICENSE, plan document)
- [ ] Integrate `openvino::Core` for model loading (IR / ONNX)
- [ ] Inference example (input preprocessing, inference execution, output parsing)
- [x] DLL checklist and portable deployment docs ([docs/DEPLOYMENT.md](docs/DEPLOYMENT.md))
- [ ] Portable packaging script (scripts/pack_portable.ps1)

## License

This project is licensed under [Apache-2.0](LICENSE).
