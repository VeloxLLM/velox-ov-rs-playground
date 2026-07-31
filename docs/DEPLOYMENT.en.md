# Windows x64 deployment and acceptance

Goal: after extraction, the portable package must run device discovery and test-model inference on a target with no OpenVINO SDK, OpenVINO environment variables or development tools.

## Profiles

| Profile | Required frontend | Purpose |
| --- | --- | --- |
| `cpu-ir` | `openvino_ir_frontend.dll` | IR `.xml` + `.bin` |
| `cpu-onnx` | `openvino_onnx_frontend.dll` | ONNX |
| `full` | every Runtime bin file | device and format experiments |

Every package includes the executable, `openvino.dll`, `openvino_c.dll`, CPU plugin, a deterministic `plugins.xml` generated from the packaged plugins, matching TBB DLLs, the project license and the OpenVINO license.

The Windows MSVC executable uses the static CRT and the release workflow selects OpenVINO's `windows_vc_mt` package. If a custom build still needs app-local VC++ Runtime files, obtain them from an authorized Microsoft redistributable source and include its license; never assemble a package from arbitrary `System32` files.

## Automated tag release

For every `v*` tag, GitHub Actions:

1. Runs formatting, Clippy, unit tests and a release build.
2. Downloads the pinned official OpenVINO `windows_vc_mt` ZIP and `.sha256`, verifies and extracts it.
3. Generates the deterministic ONNX fixture.
4. Builds clean `cpu-ir`, `cpu-onnx` and `full` packages.
5. Runs `devices` plus applicable IR/ONNX inference inside each package directory.
6. Uploads ZIP/checksum artifacts and creates an unsigned prerelease.

## Clean-VM acceptance

1. Start a Windows x64 VM with no OpenVINO, Rust, Node, Visual Studio or related environment variables.
2. Copy only the release ZIP and its `.sha256`.
3. Verify SHA-256 and extract.
4. Run `openvino-rust-demo.exe devices`.
5. Run the bundled IR and ONNX model inference commands.
6. Inspect licenses, `VERSION.txt` and `SHA256SUMS.txt`.

Only a package that passes every step may be promoted from prerelease to stable. Keep the release explicitly unsigned until a signing certificate is available.

## Other common targets

The tag release also builds and uploads CLI binaries on native runners for:

- `x86_64-unknown-linux-gnu`
- `x86_64-apple-darwin`
- `aarch64-apple-darwin`

These binaries do not bundle a target-platform OpenVINO Runtime. The release also provides `SHA256SUMS-native.txt`. The target machine must install an OpenVINO Runtime `2026.1.x` compatible with the pinned `openvino` crate `0.11.0`. Windows, Linux and macOS Runtime libraries are not interchangeable.
