# Windows x64 部署

公开发布目标是：目标机无需安装 OpenVINO SDK、无需修改系统 `PATH`，解压后即可运行。

## 支持的包型

| Profile | 必需前端 | 用途 |
| --- | --- | --- |
| `cpu-ir` | `openvino_ir_frontend.dll` | IR `.xml` + `.bin` |
| `cpu-onnx` | `openvino_onnx_frontend.dll` | ONNX |
| `full` | OpenVINO bin 目录全部文件 | 设备/格式实验 |

所有包都必须包含程序、`openvino.dll`、`openvino_c.dll`、CPU 插件、`plugins.xml`、匹配的 TBB DLL、项目许可证和 OpenVINO 许可证。

## VC++ Runtime

若目标机不能依赖已安装的 VC++ Redistributable，应从微软授权的可再分发来源取得 app-local 文件，并随包携带相应许可证。项目脚本要求显式提供来源目录和许可证，不再建议从 `System32` 复制。

## 发布流程

1. `cargo test`、`cargo clippy --all-targets -- -D warnings`、`cargo build --release` 全部通过。
2. 使用 [打包脚本](../scripts/README.md)创建全新 staging 目录。
3. 脚本逐项验证依赖并执行 `devices` 烟雾测试。
4. 在没有 OpenVINO 环境变量和开发工具的干净 Windows x64 虚拟机中解压测试。
5. 验证 `devices`、IR 测试模型推理、ZIP SHA-256 和许可证文件。

未完成干净虚拟机验证的包只能标为 prerelease。
