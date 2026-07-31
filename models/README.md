# 测试模型

本目录用于存放 IR 格式的测试模型文件（`.xml` + `.bin`）。

## 支持的模型格式

本项目使用 OpenVINO IR（Intermediate Representation）格式：

- `<model>.xml` — 模型结构描述文件
- `<model>.bin` — 模型权重数据文件

两个文件需成对放置，文件名相同、扩展名不同。

> 也支持直接加载 ONNX 格式（`.onnx`），OpenVINO 会在运行时自动转换。

## 使用 Open Model Zoo 获取测试模型

Intel [Open Model Zoo](https://github.com/openvinotoolkit/open_model_zoo) 提供了大量预训练模型，可通过 OMZ 工具一键下载和转换。

### 安装 OMZ 工具

```powershell
pip install openvino-dev
```

> 安装 `openvino-dev` 会同时安装 `omz_downloader` 和 `omz_converter` 等工具。

### 下载模型

使用 `omz_downloader` 从 Open Model Zoo 下载指定模型：

```powershell
# 下载 MobileNet v1（轻量级图像分类模型，适合快速测试）
omz_downloader --name mobilenet-ssd --output_dir models/

# 下载 alexnet
omz_downloader --name alexnet --output_dir models/
```

### 转换为 IR 格式

部分模型下载后已是 IR 格式；若需要转换（例如从 ONNX / Caffe 等原始格式转换），使用 `omz_converter`：

```powershell
# 将下载的模型转换为 IR 格式
omz_converter --name mobilenet-ssd --download_dir models/ --output_dir models/
```

转换完成后，IR 文件通常位于 `models/intel/<model_name>/FP16/` 或 `models/public/<model_name>/FP16/` 目录下。

### 推荐测试模型

| 模型 | 用途 | 说明 |
| --- | --- | --- |
| `mobilenet-v2` | 图像分类 | 轻量级分类模型，体积小、推理快，适合快速验证 IR 加载流程 |
| `mobilenet-ssd` | 目标检测 | 轻量级，下载转换快速，适合验证基本推理流程 |
| `alexnet` | 图像分类 | 经典模型，体积小，适合首次测试 |
| `resnet-18` | 图像分类 | 较 mobilenet 精度更高，仍保持较小体积 |

## 运行示例

将 IR 模型文件放入本目录后，运行：

```powershell
cargo run -- models/<model>.xml models/<model>.bin
```

例如：

```powershell
cargo run -- models/mobilenet-v2/FP32/mobilenet-v2.xml models/mobilenet-v2/FP32/mobilenet-v2.bin
```
