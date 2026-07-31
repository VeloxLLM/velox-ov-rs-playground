use std::path::PathBuf;

use clap::{Parser, Subcommand};

#[derive(Debug, Parser)]
#[command(
    name = "openvino-rust-demo",
    version,
    about = "OpenVINO Rust integration playground"
)]
pub struct Cli {
    #[command(subcommand)]
    pub command: Option<Command>,
}

#[derive(Debug, Subcommand)]
pub enum Command {
    /// List devices exposed by the local OpenVINO Runtime.
    Devices,
    /// Inspect model input and output ports without running inference.
    Inspect(ModelArgs),
    /// Run a deterministic all-ones inference sample.
    Infer(InferArgs),
}

#[derive(Debug, clap::Args)]
pub struct ModelArgs {
    /// IR .xml or ONNX .onnx model path.
    #[arg(long)]
    pub model: PathBuf,
    /// IR .bin weights path. Defaults to a sibling file with the same stem.
    #[arg(long)]
    pub weights: Option<PathBuf>,
}

#[derive(Debug, clap::Args)]
pub struct InferArgs {
    #[command(flatten)]
    pub model: ModelArgs,
    /// OpenVINO device such as CPU, GPU or NPU.
    #[arg(long, default_value = "CPU")]
    pub device: String,
    /// Number of timed inference iterations.
    #[arg(long, default_value_t = 1, value_parser = clap::value_parser!(u32).range(1..))]
    pub iterations: u32,
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_onnx_infer_command() {
        let cli = Cli::try_parse_from([
            "demo",
            "infer",
            "--model",
            "model.onnx",
            "--device",
            "GPU",
            "--iterations",
            "3",
        ])
        .expect("valid CLI");
        match cli.command {
            Some(Command::Infer(args)) => {
                assert_eq!(args.model.model, PathBuf::from("model.onnx"));
                assert_eq!(args.device, "GPU");
                assert_eq!(args.iterations, 3);
            }
            _ => panic!("expected infer command"),
        }
    }

    #[test]
    fn rejects_zero_iterations() {
        assert!(Cli::try_parse_from([
            "demo",
            "infer",
            "--model",
            "model.xml",
            "--iterations",
            "0"
        ])
        .is_err());
    }
}
