# 技术方案：Rust 集成 OpenVINO 推理能力

## 候选方案对比

| 方案 | 描述 | 工作量估计 | 优点 | 缺点 |
| --- | --- | --- | --- | --- |
| **A. FFI 绑定 C API（选定）** | 使用 Intel 官方 [openvino-rs](https://github.com/intel/openvino-rs)（`openvino` crate v0.11，对应 OpenVINO 2026.1.0）绑定 OpenVINO C API | **5~8 周** | 官方维护、绑定成熟稳定；C ABI 稳定；完整继承 OpenVINO 的全部硬件支持（CPU / GPU / NPU）与模型格式支持 | 运行时仍需携带原生 DLL（openvino.dll、openvino_c.dll、CPU 插件、tbb.dll 等），部署包体积较大，非纯 Rust |
| B. 完整 Rust 重写 | 用纯 Rust 重新实现推理引擎（算子、图优化、硬件后端） | 2~5 年 | 纯 Rust、无原生依赖、内存安全 | 工作量完全不可行；难以追平 OpenVINO 的性能优化与硬件覆盖；生态成熟度差距巨大 |
| C. cxx / autocxx 绑定 C++ API | 通过 cxx / autocxx 直接绑定 OpenVINO C++ API | 数月 | 可访问 C++ API 的完整能力面 | C++ ABI 复杂（模板、异常、STL 类型），autocxx 对 OpenVINO 头文件覆盖不完整；绑定层需自行长期维护，升级成本高 |

## 结论

选定 **方案 A**：

- FFI 绑定方案成熟，由 Intel 官方维护，随 OpenVINO 版本同步更新；
- 工作量可控（约 5~8 周即可交付模型加载 + 推理示例 + 部署方案）；
- 完整继承 OpenVINO 的全硬件后端支持，无需自行实现任何算子；
- 已知代价：非纯 Rust 方案，运行时仍需携带 OpenVINO 原生 DLL，需要在部署文档与打包脚本中处理 DLL 分发问题。

## 后续里程碑

1. 环境搭建：安装 Rust 工具链与 OpenVINO Runtime，验证 `cargo build` 链接成功；
2. 模型加载：接入 `openvino::Core`，加载 IR / ONNX 模型并打印输入输出信息；
3. 推理示例：完成一个端到端推理 demo（预处理 → 推理 → 后处理）；
4. 部署：整理 DLL 携带清单与打包脚本。
