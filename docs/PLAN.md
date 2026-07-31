# 技术决策与状态

## 决策

项目采用 Intel 官方维护的 `openvino` crate，通过 OpenVINO C API FFI 集成，不重写推理引擎，也不直接绑定不稳定的 C++ ABI。

固定组合：`openvino` crate `0.11.0`、`runtime-linking` feature、OpenVINO Runtime `2026.1.x`。

## 已自动验证

- CLI 参数解析和 IR/ONNX 路径规则单元测试。
- 无参数帮助、结构化错误和 release 编译检查。
- PowerShell 5.1 脚本语法检查。

## 发布前仍需人工验证

- OpenVINO 2026.1 CPU Runtime 的 `devices` 和 tiny ReLU 推理。
- `cpu-ir`、`cpu-onnx`、`full` 三种绿色包。
- 无开发工具、无环境变量的干净 Windows x64 虚拟机。
- Intel GPU/NPU 插件仅在获得对应硬件后声明实机支持。
