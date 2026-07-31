//! openvino-rust-demo — a small, explicit OpenVINO integration CLI.

mod cli;
mod inference;

use anyhow::Result;
use clap::{CommandFactory, Parser};
use cli::{Cli, Command};

fn main() {
    if let Err(error) = run() {
        eprintln!("error: {error:#}");
        std::process::exit(1);
    }
}

fn run() -> Result<()> {
    if std::env::args_os().len() == 1 {
        Cli::command().print_help()?;
        println!();
        return Ok(());
    }

    let cli = Cli::parse();
    match cli.command {
        Some(Command::Devices) => inference::print_available_devices(),
        Some(Command::Inspect(args)) => {
            let paths = inference::resolve_model_paths(&args.model, args.weights.as_deref())?;
            inference::inspect_model(&paths)
        }
        Some(Command::Infer(args)) => {
            let paths =
                inference::resolve_model_paths(&args.model.model, args.model.weights.as_deref())?;
            inference::run_inference(&paths, &args.device, args.iterations)
        }
        None => Ok(()),
    }
}
