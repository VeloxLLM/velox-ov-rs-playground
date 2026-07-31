//! openvino-rust-demo 占位入口。
//!
//! 当前为骨架阶段，尚未接入 OpenVINO 推理逻辑。
//! 后续将在此处使用 `openvino::Core` 完成：
//!   1. 创建 Core 并查询可用设备（CPU / GPU / NPU）；
//!   2. 加载模型（IR .xml/.bin 或 ONNX）；
//!   3. 编译模型、构造输入 Tensor、执行推理并解析输出。

fn main() {
    println!("openvino-rust-demo v{}", env!("CARGO_PKG_VERSION"));
    println!("基于 openvino-rs (openvino crate v0.11) 的 Rust OpenVINO 推理集成项目。");
    println!();
    println!("当前为骨架阶段，推理逻辑尚未实现。");
    println!("运行前请确认：");
    println!("  1. 已安装 OpenVINO Runtime（预编译 Windows 包）；");
    println!("  2. 已设置环境变量 OPENVINO_INSTALL_DIR 指向其安装目录；");
    println!("  3. 运行时可找到 openvino.dll / openvino_c.dll / CPU 插件 / tbb.dll 等原生库。");

    // TODO: 接入 openvino::Core，实现模型加载与推理示例。
}
