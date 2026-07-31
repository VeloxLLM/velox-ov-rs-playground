//! 推理模块 —— 封装 OpenVINO Core 创建、设备查询、模型检查与端到端推理。

use openvino::{Core, DeviceType};

/// 内部辅助：创建 OpenVINO Core 实例。
fn create_core() -> Core {
    Core::new().expect("Failed to create OpenVINO Core")
}

/// 查询并打印所有可用的推理设备（CPU / GPU / NPU 等）。
pub fn print_available_devices() {
    let core = create_core();
    let devices = core
        .available_devices()
        .expect("Failed to query available devices");

    println!("Available devices:");
    for device in &devices {
        println!("  - {}", device);
    }
}

/// 加载 IR 模型（.xml + .bin）并打印输入 / 输出端口信息。
///
/// * `model_xml` - 模型描述文件路径（.xml）
/// * `model_bin` - 模型权重文件路径（.bin）
pub fn inspect_model(model_xml: &str, model_bin: &str) {
    let core = create_core();

    println!("\nLoading model:");
    println!("  XML: {}", model_xml);
    println!("  BIN: {}", model_bin);

    let model = core
        .read_model_from_file(model_xml, model_bin)
        .expect("Failed to read IR model");

    // 使用 inputs() / outputs() 迭代器获取端口信息
    let inputs = model.inputs().expect("Failed to get inputs");
    let outputs = model.outputs().expect("Failed to get outputs");

    println!("\nModel info:");
    println!("  Inputs: {}, Outputs: {}", inputs.len(), outputs.len());

    // 遍历输入端口 —— Node 是 !Send + !Sync，获取后立即提取信息
    println!("\nInput ports:");
    for (i, node) in inputs.iter().enumerate() {
        let name = node.get_name();
        let shape = node.get_shape();
        let elem_type = node.get_element_type();
        println!("  [{}] name: {}, shape: {:?}, type: {:?}", i, name, shape, elem_type);
    }

    // 遍历输出端口
    println!("\nOutput ports:");
    for (i, node) in outputs.iter().enumerate() {
        let name = node.get_name();
        let shape = node.get_shape();
        let elem_type = node.get_element_type();
        println!("  [{}] name: {}, shape: {:?}, type: {:?}", i, name, shape, elem_type);
    }
}

/// 执行端到端推理示例。
///
/// 流程：加载模型 → 编译到指定设备 → 创建 InferRequest → 查询输入形状
///       → 创建 Tensor 并填充全 1.0 数据 → 执行推理 → 获取输出 → 打印结果
///
/// * `model_xml` - 模型描述文件路径（.xml）
/// * `model_bin` - 模型权重文件路径（.bin）
/// * `device`    - 推理设备名称（如 "CPU"、"GPU"、"NPU"）
pub fn run_inference(model_xml: &str, model_bin: &str, device: &str) {
    // 1. 创建 Core 并加载模型
    let mut core = create_core();
    let model = core
        .read_model_from_file(model_xml, model_bin)
        .expect("Failed to read IR model");

    // 2. 编译模型到指定设备
    let device_type: DeviceType = device.parse().unwrap_or(DeviceType::CPU);
    let mut compiled_model = core
        .compile_model(&model, device_type)
        .expect("Failed to compile model");

    // 3. 创建推理请求
    let mut infer_request = compiled_model
        .create_infer_request()
        .expect("Failed to create infer request");

    // 4. 查询输入形状并创建 Tensor
    let input_node = compiled_model
        .get_input()
        .expect("Failed to get input node");
    let input_shape = input_node
        .get_shape()
        .expect("Failed to get input shape");
    let mut input_tensor =
        openvino::Tensor::new(openvino::ElementType::F32, &input_shape)
            .expect("Failed to create input tensor");

    // 5. 填充全 1.0 数据
    let total_elements = input_tensor
        .get_size()
        .expect("Failed to get tensor size");
    input_tensor
        .get_data_mut::<f32>()
        .expect("Failed to get mutable data slice")
        .fill(1.0);
    println!(
        "\nInput tensor: shape={:?}, elements={}",
        input_shape, total_elements
    );

    // 6. 设置输入并执行推理
    infer_request
        .set_input_tensor(&input_tensor)
        .expect("Failed to set input tensor");

    let start = std::time::Instant::now();
    infer_request.infer().expect("Inference failed");
    println!("Inference completed in {:?}", start.elapsed());

    // 7. 获取并解析输出
    let output_tensor = infer_request
        .get_output_tensor()
        .expect("Failed to get output tensor");
    let output_data = output_tensor
        .get_data::<f32>()
        .expect("Failed to get output data");

    let print_count = 10.min(output_data.len());
    println!(
        "\nOutput (first {} values): {:?}",
        print_count, &output_data[..print_count]
    );

    // 8. argmax（模拟分类结果）
    let (max_idx, max_val) = output_data
        .iter()
        .enumerate()
        .fold((0, f32::MIN), |(mi, mv), (i, &v)| {
            if v > mv { (i, v) } else { (mi, mv) }
        });
    println!("Argmax: index={}, value={}", max_idx, max_val);
}
