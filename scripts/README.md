# Windows 绿色包脚本

`pack_portable.ps1` 使用纯 ASCII 源码，可由 Windows PowerShell 5.1 和 PowerShell 7 解析。

## 基本用法

```powershell
.\scripts\pack_portable.ps1 `
  -Profile cpu-ir `
  -OpenVINOPath C:\openvino\runtime\bin\intel64\Release `
  -TBBPath C:\openvino\runtime\3rdparty\tbb\bin `
  -OpenVINOLicensePath C:\openvino\LICENSE.txt `
  -ModelDir .\models
```

可选 profile：

| Profile | 内容 |
| --- | --- |
| `cpu-ir` | CPU 插件、IR 前端和必需运行库 |
| `cpu-onnx` | CPU 插件、ONNX 前端和必需运行库 |
| `full` | OpenVINO Runtime bin 目录全部文件，用于实验 |

## 安全与可复现行为

- 只接受 `target\release\openvino-rust-demo.exe`，不会复制历史 exe。
- staging 已存在时立即失败，不删除、不复用旧输出。
- 校验 OpenVINO core/C API、CPU 插件、对应前端、TBB 和许可证，并按包内实际插件生成确定性的 `plugins.xml`。
- `-ModelDir` 包含内置夹具时，执行 `devices` 及对应 IR/ONNX 推理烟雾测试。
- 生成 `VERSION.txt`、包内 `SHA256SUMS.txt`、ZIP 和 ZIP `.sha256`。
- `-SkipBuild`、`-SkipSmokeTest` 只供受控诊断和 CI 夹具使用，正式手工发布不应跳过。

如需 app-local VC++ Runtime，必须从微软授权可再分发来源取得并同时提供许可证：

```powershell
  -VCRedistPath C:\official-vc-redist-files `
  -VCRedistLicensePath C:\official-vc-redist-files\license.txt
```

不要从 `System32` 拼装发布包。

## 脚本自测

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass `
  -File scripts\test_pack_portable.ps1
```

该测试使用隔离夹具验证精确 exe 选择、必需文件校验、全新 staging、ZIP 与 SHA-256，不需要安装 OpenVINO。
