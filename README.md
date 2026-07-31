# openvino-rust-demo

> [English](README.en.md)

一个可构建、可测试、可绿色发布的 OpenVINO Rust CLI 示例。项目使用 Intel 维护的 `openvino` crate `0.11.0` 和 `runtime-linking`：编译时不要求安装 OpenVINO SDK，执行设备查询或推理时需要 OpenVINO Runtime `2026.1.x`。

## CLI

```powershell
# 无参数显示帮助
cargo run

cargo run -- devices
cargo run -- inspect --model models\tiny_relu.xml
cargo run -- infer --model models\tiny_relu.xml --device CPU --iterations 5
```

完整命令：

| 命令 | 用途 |
| --- | --- |
| `devices` | 列出 Runtime 报告的设备 |
| `inspect --model <path> [--weights <path>]` | 检查 IR 或 ONNX 输入输出 |
| `infer --model <path> [--weights <path>] [--device CPU] [--iterations 1]` | 执行确定性示例推理 |

IR `.xml` 会自动寻找同名 `.bin`，也可以显式传入 `--weights`。ONNX 是单文件格式，传入 `--weights` 会返回错误。程序会优先加载与 exe 同目录的 `openvino_c`，因此绿色包不要求修改系统 `PATH`。未知设备、缺失文件或缺失运行时均返回清晰错误和非零退出码，不会 panic 或静默回退 CPU。

## v0.1 支持边界

- IR `.xml` + `.bin` 与单文件 ONNX。
- 静态形状、单输入、F32 输入、至少一个 F32 输出。
- 输入固定为全 1，用于 API 集成验证，不代表真实预处理或模型精度。
- 多输入、动态 shape、非 F32 张量和真实输入预处理会明确报告“不支持”。

[models/README.md](models/README.md) 说明内置微型 IR 模型和可复现 ONNX 夹具。

## 构建与测试

要求 Rust `1.97.1` stable；Windows 本机构建需要 Visual Studio C++ Build Tools。MSVC 目标采用静态 CRT，并与发布使用的 OpenVINO `windows_vc_mt` 包保持一致。

```powershell
cargo fmt -- --check
cargo clippy --locked --all-targets -- -D warnings
cargo test --locked
cargo build --locked --release
```

`Cargo.lock` 已提交。依赖组合固定为 `openvino` crate `0.11.0` + OpenVINO Runtime `2026.1.x`。

## 常用 target 交叉编译

CI 和标签 Release 使用原生 runner 验证并构建四个 target：

| Target | Runner | Release 产物 |
| --- | --- | --- |
| `x86_64-pc-windows-msvc` | Windows x64 | 三种 Windows 绿色 ZIP |
| `x86_64-unknown-linux-gnu` | Linux x64 | CLI 二进制 + SHA-256，需目标机安装 Runtime |
| `x86_64-apple-darwin` | macOS x64 | CLI 二进制 + SHA-256，需目标机安装 Runtime |
| `aarch64-apple-darwin` | macOS ARM64 | CLI 二进制 + SHA-256，需目标机安装 Runtime |

本机首次验证某个 target 前先执行：

```powershell
rustup target add <target>
cargo check --locked --target <target>
cargo build --locked --release --target <target>
```

Windows 主机可以完成四个 target 的 `cargo check`；Linux/macOS 最终链接由对应原生 GitHub Actions runner 完成。OpenVINO Runtime 是平台相关的动态依赖，Linux/macOS Release 二进制不伪造或捆绑 Windows DLL。

## Windows 绿色包与发布

脚本提供 `cpu-ir`、`cpu-onnx`、`full` 三种配置，只选择预期 exe、使用全新 staging、逐项校验 DLL/前端/TBB/许可证，并生成文件清单、ZIP 和 SHA-256。详见：

- [scripts/README.md](scripts/README.md)
- [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md)
- [docs/PLAN.md](docs/PLAN.md)

推送 `v*` 标签会下载并校验固定的官方 OpenVINO 2026.1 `windows_vc_mt` 归档，在 app-local 环境运行 `devices`、IR 和 ONNX 推理，并同时附带 Linux x64、macOS x64、macOS ARM64 CLI 二进制后创建 unsigned prerelease。静态 VC Runtime 版本避免从 `System32` 拼装 DLL；未通过干净 Windows x64 虚拟机验收前，不宣称正式稳定发布。

当前代码已在 Windows x64 本机使用官方 `windows_vc_mt` 2026.1.0 实测三种包、IR/ONNX 推理和 ZIP 校验值；详细证据见 [docs/PLAN.md](docs/PLAN.md)。

## License

[Apache-2.0](LICENSE)。OpenVINO Runtime 与 VC++ Redistributable 保留各自许可证，分发时必须随包携带。
