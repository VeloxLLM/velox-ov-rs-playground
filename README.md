# openvino-rust-demo

> [English](README.en.md)

基于 Intel 官方维护的 `openvino` Rust crate（v0.11.0）的 OpenVINO Runtime 集成示例。项目使用 `runtime-linking`，因此可以在没有 OpenVINO SDK 的机器上完成 Rust 编译；执行设备查询或推理时仍必须提供 OpenVINO 2026.1 Runtime。

## CLI

```powershell
# 无参数显示帮助，不会尝试加载不存在的默认模型
cargo run

# 查询设备
cargo run -- devices

# 检查 IR；默认自动寻找同名 .bin
cargo run -- inspect --model models/tiny_relu.xml

# ONNX 是单文件格式，不传 --weights
cargo run -- inspect --model C:\models\model.onnx

# 运行确定性的全 1 输入示例
cargo run -- infer --model models/tiny_relu.xml --device CPU --iterations 5
```

未知设备、缺失模型、IR 缺失权重、ONNX 错误携带 weights 等情况会返回明确错误和非零退出码。

## v0.1 支持边界

- 模型检查：IR `.xml` + `.bin`，或单文件 ONNX。
- 推理示例：一个静态形状 F32 输入，至少一个 F32 输出。
- 输入内容固定为全 1；这是 API 集成验证，不是模型预处理或精度示例。
- 多输入、动态 shape、真实输入预处理和非 F32 输出会明确拒绝，计划在后续版本扩展。

仓库包含无权重的 `models/tiny_relu.xml` 测试网络和空 `.bin` 权重文件。`scripts/generate_tiny_onnx.ps1` 会生成等价的 93 字节 ONNX 测试夹具；发布流水线会分别执行 IR 和 ONNX 推理烟雾测试。

## 构建与测试

```powershell
cargo fmt -- --check
cargo clippy --all-targets -- -D warnings
cargo test
cargo build --release
```

依赖组合固定为：`openvino` crate `0.11.0` + OpenVINO Runtime `2026.1.x`。`Cargo.lock` 应提交。

## Windows 绿色包

打包脚本只接受全新 staging 目录，只复制确定的 exe，并支持：

- `cpu-ir`
- `cpu-onnx`
- `full`

脚本会校验 DLL、TBB、许可证，执行 `devices` 烟雾测试，并生成 ZIP、文件清单和 SHA-256。详见 [scripts/README.md](scripts/README.md) 与 [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md)。

## License

[Apache-2.0](LICENSE)。OpenVINO Runtime 和 VC++ Redistributable 使用各自许可证，分发时必须随包携带。
