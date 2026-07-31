# 测试模型

此目录只保存许可证清晰、体积极小、可复现的发布验收夹具，不放置来源不明的大模型。

## 内置 IR 夹具

- `tiny_relu.xml`：静态形状 `[1, 3]`、单输入、F32 的 ReLU 网络。
- `tiny_relu.bin`：该无权重网络对应的空权重文件。

```powershell
cargo run -- inspect --model models\tiny_relu.xml
cargo run -- infer --model models\tiny_relu.xml --device CPU
```

## 生成 ONNX 夹具

仓库不提交二进制 ONNX 文件。使用纯 ASCII PowerShell 脚本生成与 IR 网络等价的 93 字节模型：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass `
  -File scripts\generate_tiny_onnx.ps1

cargo run -- inspect --model models\tiny_relu.onnx
cargo run -- infer --model models\tiny_relu.onnx --device CPU
```

生成的 `tiny_relu.onnx` 已被 Git 忽略；CI 和标签发布会重新生成并验证，避免二进制来源不透明。

## 支持边界

v0.1 推理命令只接受静态形状、单输入、F32 输入和 F32 首输出。多输入、动态 shape、图像预处理和非 F32 张量会返回明确的“不支持”错误。
