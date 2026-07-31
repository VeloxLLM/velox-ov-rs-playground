//! OpenVINO Core creation, model validation and deterministic sample inference.

use std::path::{Path, PathBuf};
use std::time::{Duration, Instant};

use anyhow::{bail, Context, Result};
use openvino::{Core, DeviceType, ElementType, Model, Shape};

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ModelPaths {
    pub model: PathBuf,
    pub weights: Option<PathBuf>,
}

pub fn resolve_model_paths(model: &Path, weights: Option<&Path>) -> Result<ModelPaths> {
    if !model.is_file() {
        bail!("model file does not exist: {}", model.display());
    }

    let extension = model
        .extension()
        .and_then(|value| value.to_str())
        .unwrap_or_default()
        .to_ascii_lowercase();

    match extension.as_str() {
        "onnx" => {
            if weights.is_some() {
                bail!("ONNX is a single-file format; do not pass --weights");
            }
            Ok(ModelPaths {
                model: model.to_path_buf(),
                weights: None,
            })
        }
        "xml" => {
            let resolved_weights = weights
                .map(Path::to_path_buf)
                .unwrap_or_else(|| model.with_extension("bin"));
            if !resolved_weights.is_file() {
                bail!(
                    "IR weights file does not exist: {} (pass --weights to override)",
                    resolved_weights.display()
                );
            }
            Ok(ModelPaths {
                model: model.to_path_buf(),
                weights: Some(resolved_weights),
            })
        }
        _ => bail!("unsupported model extension '.{extension}'; expected .xml or .onnx"),
    }
}

fn create_core() -> Result<Core> {
    load_bundled_runtime()?;
    Core::new().context(
        "failed to load OpenVINO Runtime; install it or place the required runtime libraries next to the executable",
    )
}

fn bundled_runtime_path(executable: &Path) -> Option<PathBuf> {
    let directory = executable.parent()?;
    let library_name = if cfg!(target_os = "windows") {
        "openvino_c.dll"
    } else if cfg!(target_os = "macos") {
        "libopenvino_c.dylib"
    } else {
        "libopenvino_c.so"
    };
    let candidate = directory.join(library_name);
    candidate.is_file().then_some(candidate)
}

fn load_bundled_runtime() -> Result<()> {
    let executable = std::env::current_exe().context("failed to locate the current executable")?;
    if let Some(library) = bundled_runtime_path(&executable) {
        openvino_sys::library::load_from(&library).map_err(|error| {
            anyhow::anyhow!(
                "failed to load bundled OpenVINO Runtime {}: {}",
                library.display(),
                error
            )
        })?;
    }
    Ok(())
}

fn read_model(core: &mut Core, paths: &ModelPaths) -> Result<Model> {
    let model = paths.model.to_string_lossy();
    let weights = paths
        .weights
        .as_ref()
        .map_or_else(String::new, |path| path.to_string_lossy().into_owned());
    core.read_model_from_file(&model, &weights)
        .with_context(|| format!("failed to read model {}", paths.model.display()))
}

pub fn print_available_devices() -> Result<()> {
    let core = create_core()?;
    let devices = core
        .available_devices()
        .context("failed to query OpenVINO devices")?;
    if devices.is_empty() {
        println!("No OpenVINO devices were reported.");
    } else {
        println!("Available devices:");
        for device in devices {
            println!("  - {device}");
        }
    }
    Ok(())
}

fn print_model_info(model: &Model) -> Result<()> {
    let input_count = model
        .get_inputs_len()
        .context("failed to query model inputs")?;
    let output_count = model
        .get_outputs_len()
        .context("failed to query model outputs")?;
    println!("Inputs: {input_count}, outputs: {output_count}");
    for index in 0..input_count {
        let node = model.get_input_by_index(index)?;
        let shape = node.get_shape()?;
        println!(
            "  input[{index}] name={} shape={:?} type={:?}",
            node.get_name()?,
            shape.get_dimensions(),
            node.get_element_type()?
        );
    }
    for index in 0..output_count {
        let node = model.get_output_by_index(index)?;
        let shape = node.get_shape()?;
        println!(
            "  output[{index}] name={} shape={:?} type={:?}",
            node.get_name()?,
            shape.get_dimensions(),
            node.get_element_type()?
        );
    }
    Ok(())
}

pub fn inspect_model(paths: &ModelPaths) -> Result<()> {
    let mut core = create_core()?;
    let model = read_model(&mut core, paths)?;
    println!("Model: {}", paths.model.display());
    print_model_info(&model)
}

fn validate_demo_model(model: &Model) -> Result<Shape> {
    let input_count = model
        .get_inputs_len()
        .context("failed to query model inputs")?;
    let output_count = model
        .get_outputs_len()
        .context("failed to query model outputs")?;
    if input_count != 1 {
        bail!(
            "v0.1 demo supports exactly one input; model has {}",
            input_count
        );
    }
    if output_count == 0 {
        bail!("model has no outputs");
    }
    if model.is_dynamic() {
        bail!("v0.1 demo does not support dynamic model shapes");
    }
    let input = model.get_input_by_index(0)?;
    let element_type = input.get_element_type()?;
    if element_type != ElementType::F32 {
        bail!(
            "v0.1 demo supports an F32 input; model input is {:?}",
            element_type
        );
    }
    for index in 0..output_count {
        let output = model.get_output_by_index(index)?;
        let output_type = output.get_element_type()?;
        if output_type != ElementType::F32 {
            bail!(
                "v0.1 demo supports F32 outputs; output[{index}] is {:?}",
                output_type
            );
        }
    }
    input
        .get_shape()
        .context("dynamic or invalid input shape is not supported in v0.1")
}

pub fn run_inference(paths: &ModelPaths, device: &str, iterations: u32) -> Result<()> {
    let mut core = create_core()?;
    let model = read_model(&mut core, paths)?;
    let input_shape = validate_demo_model(&model)?;
    let available = core
        .available_devices()
        .context("failed to query OpenVINO devices")?;
    let requested = device.to_ascii_uppercase();
    if !available
        .iter()
        .any(|candidate| candidate.as_ref().eq_ignore_ascii_case(&requested))
    {
        let names = available
            .iter()
            .map(ToString::to_string)
            .collect::<Vec<_>>()
            .join(", ");
        bail!("device '{device}' is not available; detected devices: {names}");
    }
    let device_type: DeviceType<'static> = requested
        .parse()
        .map_err(|error| anyhow::anyhow!("invalid OpenVINO device '{device}': {error}"))?;
    let mut compiled = core
        .compile_model(&model, device_type)
        .with_context(|| format!("failed to compile model for device {device}"))?;
    let mut request = compiled
        .create_infer_request()
        .context("failed to create infer request")?;
    let mut input = openvino::Tensor::new(ElementType::F32, &input_shape)
        .context("failed to allocate input tensor")?;
    input
        .get_data_mut::<f32>()
        .context("failed to access input tensor")?
        .fill(1.0);
    request
        .set_input_tensor(&input)
        .context("failed to set input tensor")?;

    let mut total = Duration::ZERO;
    for _ in 0..iterations {
        let started = Instant::now();
        request.infer().context("inference failed")?;
        total += started.elapsed();
    }

    let output = request
        .get_output_tensor()
        .context("failed to get output tensor")?;
    let values = output
        .get_data::<f32>()
        .context("v0.1 demo supports F32 output tensors only")?;
    if values.is_empty() {
        bail!("model returned an empty output tensor");
    }
    let preview_len = values.len().min(10);
    println!("Output preview: {:?}", &values[..preview_len]);
    let argmax = values
        .iter()
        .copied()
        .enumerate()
        .filter(|(_, value)| value.is_finite())
        .max_by(|(_, left), (_, right)| left.total_cmp(right));
    match argmax {
        Some((index, value)) => println!("Argmax: index={index}, value={value}"),
        None => println!("Argmax: unavailable (all output values are non-finite)"),
    }
    println!(
        "Completed {iterations} iteration(s); average latency: {:?}",
        total / iterations
    );
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::fs;

    fn temp_dir() -> PathBuf {
        let dir = std::env::temp_dir().join(format!("velox-ov-test-{}", std::process::id()));
        fs::create_dir_all(&dir).expect("create temp test dir");
        dir
    }

    #[test]
    fn resolves_sibling_ir_weights() {
        let dir = temp_dir();
        let xml = dir.join("tiny.xml");
        let bin = dir.join("tiny.bin");
        fs::write(&xml, "test").expect("write xml");
        fs::write(&bin, []).expect("write bin");
        let paths = resolve_model_paths(&xml, None).expect("resolve IR paths");
        assert_eq!(paths.weights, Some(bin));
    }

    #[test]
    fn onnx_rejects_separate_weights() {
        let dir = temp_dir();
        let onnx = dir.join("tiny.onnx");
        fs::write(&onnx, "test").expect("write onnx");
        assert!(resolve_model_paths(&onnx, Some(Path::new("weights.bin"))).is_err());
    }

    #[test]
    fn resolves_runtime_next_to_executable() {
        let dir = temp_dir().join("bundled-runtime");
        fs::create_dir_all(&dir).expect("create runtime test dir");
        let executable = dir.join("openvino-rust-demo.exe");
        fs::write(&executable, []).expect("create executable fixture");
        let library = dir.join(if cfg!(target_os = "windows") {
            "openvino_c.dll"
        } else if cfg!(target_os = "macos") {
            "libopenvino_c.dylib"
        } else {
            "libopenvino_c.so"
        });
        fs::write(&library, []).expect("create runtime fixture");
        assert_eq!(bundled_runtime_path(&executable), Some(library));
    }
}
