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

> **Note**: openvino-rs is an FFI binding, so the native OpenVINO DLLs are still required at runtime, including
> `openvino.dll`, `openvino_c.dll`, the CPU plugin (e.g. `openvino_intel_cpu_plugin.dll`), `tbb.dll`, etc.
> When deploying, ship these DLLs alongside the executable, or add their directory to `PATH`.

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
- [ ] DLL packaging / deployment docs and scripts

## License

This project is licensed under [Apache-2.0](LICENSE).
