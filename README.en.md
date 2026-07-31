# openvino-rust-demo

An OpenVINO Runtime integration example built on Intel's `openvino` Rust crate v0.11.0. The crate uses `runtime-linking`, so Rust compilation does not require an installed OpenVINO SDK; device discovery and inference still require the OpenVINO 2026.1 Runtime.

## CLI

```powershell
cargo run
cargo run -- devices
cargo run -- inspect --model models/tiny_relu.xml
cargo run -- inspect --model C:\models\model.onnx
cargo run -- infer --model models/tiny_relu.xml --device CPU --iterations 5
```

Running without arguments prints help. Invalid devices, missing files, missing IR weights and ONNX commands with a separate weights file return actionable errors and a non-zero exit code.

## v0.1 scope

- Inspection supports IR `.xml` + `.bin` and single-file ONNX models.
- The inference demo supports one static F32 input and at least one F32 output.
- Input values are deterministic ones; this is an API integration sample, not a preprocessing or accuracy example.
- Multi-input, dynamic-shape, real-input preprocessing and non-F32 output support are deferred.

The repository includes a weightless `models/tiny_relu.xml` network and an empty `.bin` weights file. `scripts/generate_tiny_onnx.ps1` produces an equivalent 93-byte ONNX fixture; the release workflow runs inference smoke tests for both formats.

## Build and test

```powershell
cargo fmt -- --check
cargo clippy --all-targets -- -D warnings
cargo test
cargo build --release
```

The supported dependency pair is pinned to `openvino` crate `0.11.0` and OpenVINO Runtime `2026.1.x`. Commit `Cargo.lock` for reproducible binary builds.

## Portable Windows package

The packaging script requires a fresh staging directory, selects only the expected executable, validates runtime files and licenses, runs a `devices` smoke test, and emits a ZIP plus SHA-256 manifests. See [scripts/README.md](scripts/README.md) and [docs/DEPLOYMENT.en.md](docs/DEPLOYMENT.en.md).

## License

[Apache-2.0](LICENSE). Redistributed OpenVINO and VC++ Runtime files retain their own license requirements.
