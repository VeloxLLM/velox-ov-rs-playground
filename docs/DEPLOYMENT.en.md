# Windows x64 deployment

The public package target is a zip that runs without an OpenVINO SDK installation or system `PATH` changes.

## Profiles

| Profile | Required frontend | Purpose |
| --- | --- | --- |
| `cpu-ir` | `openvino_ir_frontend.dll` | IR `.xml` + `.bin` |
| `cpu-onnx` | `openvino_onnx_frontend.dll` | ONNX |
| `full` | all files from the OpenVINO bin directory | device/format experiments |

Every package includes the executable, OpenVINO core/C API libraries, CPU plugin, `plugins.xml`, matching TBB libraries, and project/OpenVINO licenses.

If app-local VC++ Runtime files are required, obtain them from an authorized Microsoft redistribution source and include its license. Do not assemble a release by copying arbitrary files from `System32`.

Release packages must pass Rust checks, the packaging-script `devices` smoke test, and a clean Windows x64 VM test with no development tools or OpenVINO environment variables. Anything that has not passed the VM test remains a prerelease.
