# openvino-rust-demo

> [简体中文](README.md)

A buildable, testable and portable OpenVINO Rust CLI sample. It pins Intel's `openvino` crate `0.11.0` with `runtime-linking`: the OpenVINO SDK is not required to compile, while device discovery and inference require OpenVINO Runtime `2026.1.x`.

## CLI

```powershell
# No arguments prints help.
cargo run

cargo run -- devices
cargo run -- inspect --model models\tiny_relu.xml
cargo run -- infer --model models\tiny_relu.xml --device CPU --iterations 5
```

| Command | Purpose |
| --- | --- |
| `devices` | List devices reported by the Runtime |
| `inspect --model <path> [--weights <path>]` | Inspect IR or ONNX inputs and outputs |
| `infer --model <path> [--weights <path>] [--device CPU] [--iterations 1]` | Run deterministic sample inference |

An IR `.xml` automatically resolves its sibling `.bin`, with an explicit `--weights` override available. ONNX is a single-file format and rejects `--weights`. The executable first loads `openvino_c` from its own directory, so portable packages do not require system `PATH` changes. Unknown devices, missing files and missing runtime libraries return actionable errors and non-zero exit codes; the CLI never panics or silently falls back to CPU.

## v0.1 scope

- IR `.xml` + `.bin` and single-file ONNX.
- One static F32 input and at least one F32 output.
- Deterministic all-ones input for API integration testing, not real preprocessing or accuracy validation.
- Multi-input, dynamic shapes, non-F32 tensors and real-input preprocessing produce explicit unsupported errors.

See [models/README.md](models/README.md) for the tiny IR model and deterministic ONNX fixture.

## Build and test

Rust stable `1.97.1` is pinned. Native Windows builds require Visual Studio C++ Build Tools. The MSVC target uses the static CRT, matching the OpenVINO `windows_vc_mt` release archive.

```powershell
cargo fmt -- --check
cargo clippy --locked --all-targets -- -D warnings
cargo test --locked
cargo build --locked --release
```

`Cargo.lock` is committed. The supported dependency pair is `openvino` crate `0.11.0` plus OpenVINO Runtime `2026.1.x`.

## Portable Windows packages and releases

The `cpu-ir`, `cpu-onnx` and `full` profiles select only the expected executable, use a fresh staging directory, validate DLLs/frontends/TBB/licenses, and emit manifests, ZIP files and SHA-256 checksums. See:

- [scripts/README.md](scripts/README.md)
- [docs/DEPLOYMENT.en.md](docs/DEPLOYMENT.en.md)
- [docs/PLAN.md](docs/PLAN.md)

A `v*` tag downloads and verifies the pinned official OpenVINO 2026.1 `windows_vc_mt` archive, then runs app-local `devices`, IR and ONNX smoke tests before creating an unsigned prerelease. The static VC Runtime build avoids assembling DLLs from `System32`; a stable release still requires validation in a clean Windows x64 VM.

The current code has been validated locally on Windows x64 with the official `windows_vc_mt` 2026.1.0 archive across all three profiles, IR/ONNX inference and ZIP checksum verification. See [docs/PLAN.md](docs/PLAN.md) for the evidence summary.

## License

[Apache-2.0](LICENSE). Redistributed OpenVINO Runtime and VC++ Redistributable files retain their own license requirements.
