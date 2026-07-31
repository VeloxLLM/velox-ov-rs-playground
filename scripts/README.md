# Windows 绿色包脚本

`pack_portable.ps1` 使用纯 ASCII 源码，兼容 Windows PowerShell 5.1 与 PowerShell 7。

## 示例

```powershell
.\scripts\pack_portable.ps1 `
  -Profile cpu-ir `
  -OpenVINOPath C:\openvino\runtime\bin\intel64\Release `
  -TBBPath C:\openvino\runtime\3rdparty\tbb\bin `
  -OpenVINOLicensePath C:\openvino\LICENSE.txt `
  -ModelDir .\models
```

可选 `-Profile`：`cpu-ir`、`cpu-onnx`、`full`。

若携带 app-local VC++ Runtime，必须同时提供合法来源及许可证：

```powershell
  -VCRedistPath C:\official-vc-redist-files `
  -VCRedistLicensePath C:\official-vc-redist-files\license.txt
```

不要从 `System32` 随意拼装发布文件。

## 安全行为

- 只选择 `target\release\openvino-rust-demo.exe`。
- staging 目录已存在时失败，不删除或混入旧文件。
- 最小 profile 逐项验证必需 DLL、前端、CPU 插件、`plugins.xml` 和 TBB。
- 默认执行 `openvino-rust-demo.exe devices` 烟雾测试。
- 输出 ZIP、`SHA256SUMS.txt` 和 ZIP 的 `.sha256` 文件。

`-SkipBuild` 和 `-SkipSmokeTest` 仅用于受控诊断，不应用于正式发布。
