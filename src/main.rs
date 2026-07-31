//! openvino-rust-demo — 基于 openvino-rs 的 Rust OpenVINO 推理集成演示。
//!
//! 功能：
//!   1. 创建 OpenVINO Core 并查询可用设备（CPU / GPU / NPU）
//!   2. 加载 IR 模型（.xml/.bin）并打印输入输出信息
//!   3. 执行端到端推理示例（构造输入 → 推理 → 解析输出）

mod inference;

use std::env;

fn main() {
    println!("openvino-rust-demo v{}", env!("CARGO_PKG_VERSION"));
    println!("基于 openvino-rs (openvino crate v0.11) 的 Rust OpenVINO 推理集成项目。");
    println!();

    // 查询并打印可用设备
    inference::print_available_devices();

    // 获取模型路径（命令行参数 > 默认值）
    let args: Vec<String> = env::args().collect();
    let model_xml = args.get(1).map(String::as_str).unwrap_or("models/model.xml");
    let model_bin = args.get(2).map(String::as_str).unwrap_or("models/model.bin");

    // 加载模型并打印输入输出信息
    inference::inspect_model(model_xml, model_bin);

    // 执行端到端推理示例
    println!("\n--- Running inference demo ---");
    inference::run_inference(model_xml, model_bin, "CPU");
}
