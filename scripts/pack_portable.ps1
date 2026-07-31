#Requires -Version 5.1
<#
.SYNOPSIS
    绿色版打包脚本 - 自动组装 OpenVINO Rust 推理演示程序的免安装部署目录。
.DESCRIPTION
    薄封装：将 cargo build --release 产物与 OpenVINO / TBB 运行时目录下的所有文件
    组装到同一输出目录，解压即用，无需安装 OpenVINO 或设置环境变量。
    脚本不关心具体文件名，只负责把两个目录里的东西全搬过来。
.PARAMETER OpenVINOPath
    OpenVINO runtime bin 目录，如 C:\openvino_2026\runtime\bin\intel64\Release
.PARAMETER TBBPath
    TBB DLL 目录，如 C:\openvino_2026\runtime\3rdparty\tbb\bin
.PARAMETER OutputDir
    输出目录，默认 dist
.PARAMETER ModelDir
    可选：要一起打包的模型目录
.PARAMETER VCRedistPath
    可选：VC++ Redist 解压目录，包含 vcruntime140.dll 等运行时 DLL。
    如不提供，目标机需已安装 VC++ Redist 或系统自带这些 DLL。
.PARAMETER SkipBuild
    跳过 cargo build --release，直接使用 target\release 下的已有产物
#>
param(
    [string]$OpenVINOPath = "",
    [string]$TBBPath = "",
    [string]$OutputDir = "dist",
    [string]$ModelDir = "",
    [string]$VCRedistPath = "",
    [switch]$SkipBuild
)

$ErrorActionPreference = "Stop"

# ============================================================
# 步骤 1：参数校验（只检查目录是否存在）
# ============================================================
Write-Host "========================================" -ForegroundColor Green
Write-Host " 步骤 1/10：参数校验" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green

if ([string]::IsNullOrWhiteSpace($OpenVINOPath)) {
    Write-Error "错误：-OpenVINOPath 参数不能为空，请指定 OpenVINO runtime bin 目录。"
    exit 1
}
if (-not (Test-Path $OpenVINOPath)) {
    Write-Error "错误：OpenVINO 目录不存在：$OpenVINOPath"
    exit 1
}
Write-Host "  OpenVINO 路径：$OpenVINOPath" -ForegroundColor Cyan

if ([string]::IsNullOrWhiteSpace($TBBPath)) {
    Write-Error "错误：-TBBPath 参数不能为空，请指定 TBB DLL 目录。"
    exit 1
}
if (-not (Test-Path $TBBPath)) {
    Write-Error "错误：TBB 目录不存在：$TBBPath"
    exit 1
}
Write-Host "  TBB 路径：$TBBPath" -ForegroundColor Cyan

if (-not [string]::IsNullOrWhiteSpace($ModelDir)) {
    if (-not (Test-Path $ModelDir)) {
        Write-Error "错误：模型目录不存在：$ModelDir"
        exit 1
    }
    Write-Host "  模型目录：$ModelDir" -ForegroundColor Cyan
}

if (-not [string]::IsNullOrWhiteSpace($VCRedistPath)) {
    if (-not (Test-Path $VCRedistPath)) {
        Write-Error "错误：VC++ Redist 目录不存在：$VCRedistPath"
        exit 1
    }
    Write-Host "  VC++ Redist 路径：$VCRedistPath" -ForegroundColor Cyan
}

Write-Host "  输出目录：$OutputDir" -ForegroundColor Cyan
if ($SkipBuild) {
    Write-Host "  编译：跳过（-SkipBuild）" -ForegroundColor Yellow
}
Write-Host "  参数校验通过。" -ForegroundColor Green

# ============================================================
# 步骤 2：编译 Release 版本（可选）
# ============================================================
Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host " 步骤 2/10：编译 Release 版本" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green

if ($SkipBuild) {
    Write-Host "  已跳过编译（-SkipBuild），使用 target\release 下的已有产物。" -ForegroundColor Yellow
} else {
    Write-Host "  执行：cargo build --release" -ForegroundColor Cyan
    cargo build --release
    if ($LASTEXITCODE -ne 0) {
        Write-Error "编译失败！请检查 Rust 代码是否有编译错误。"
        exit 1
    }
    Write-Host "  编译成功。" -ForegroundColor Green
}

# ============================================================
# 步骤 3：创建输出目录
# ============================================================
Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host " 步骤 3/10：创建输出目录" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green

New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null
Write-Host "  已创建目录：$OutputDir" -ForegroundColor Green

# ============================================================
# 步骤 4：自动检测并复制 exe
# ============================================================
Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host " 步骤 4/10：复制 exe" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green

# 自动检测 target\release 下的 exe（排除 deps、build 等子目录中的文件）
$ReleaseExes = Get-ChildItem "target\release\*.exe" -File -ErrorAction SilentlyContinue
if ($ReleaseExes.Count -eq 0) {
    Write-Error "错误：target\release 下未找到任何 exe 文件。请先运行 cargo build --release 或检查编译产物。"
    exit 1
}

foreach ($exe in $ReleaseExes) {
    Write-Host "  复制：$($exe.Name)" -ForegroundColor Cyan
    Copy-Item $exe.FullName "$OutputDir\"
}
# 取第一个 exe 名称用于后续摘要显示
$PrimaryExeName = $ReleaseExes[0].Name
Write-Host "  完成（共 $($ReleaseExes.Count) 个 exe）。" -ForegroundColor Green

# ============================================================
# 步骤 5：复制 OpenVINO bin 目录下所有文件
# ============================================================
Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host " 步骤 5/10：复制 OpenVINO 运行时" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green

# 全量复制：不关心具体文件名，把目录下所有内容搬过来
# 包含 openvino.dll、openvino_c.dll、plugins.xml、各插件/前端 DLL、opencl.dll 等
$OvFiles = Get-ChildItem $OpenVINOPath -File
if ($OvFiles.Count -eq 0) {
    Write-Error "错误：OpenVINO 目录为空：$OpenVINOPath"
    exit 1
}

foreach ($f in $OvFiles) {
    Write-Host "  复制：$($f.Name)" -ForegroundColor Cyan
    Copy-Item $f.FullName "$OutputDir\"
}
Write-Host "  OpenVINO 运行时复制完成（共 $($OvFiles.Count) 个文件）。" -ForegroundColor Green

# ============================================================
# 步骤 6：复制 TBB 目录下所有文件
# ============================================================
Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host " 步骤 6/10：复制 TBB 运行时" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green

# 全量复制：tbb.dll、tbbmalloc.dll 等，不硬编码文件名
$TbbFiles = Get-ChildItem $TBBPath -File
if ($TbbFiles.Count -eq 0) {
    Write-Error "错误：TBB 目录为空：$TBBPath"
    exit 1
}

foreach ($f in $TbbFiles) {
    Write-Host "  复制：$($f.Name)" -ForegroundColor Cyan
    Copy-Item $f.FullName "$OutputDir\"
}
Write-Host "  TBB 运行时复制完成（共 $($TbbFiles.Count) 个文件）。" -ForegroundColor Green

# ============================================================
# 步骤 7：复制 VC++ 运行时（可选）
# ============================================================
Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host " 步骤 7/10：复制 VC++ 运行时" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green

$VcrtFiles = @()
if (-not [string]::IsNullOrWhiteSpace($VCRedistPath)) {
    # 全量复制 VC++ Redist 目录下的所有文件
    $VcrtFiles = Get-ChildItem $VCRedistPath -File
    if ($VcrtFiles.Count -eq 0) {
        Write-Error "错误：VC++ Redist 目录为空：$VCRedistPath"
        exit 1
    }
    foreach ($f in $VcrtFiles) {
        Write-Host "  复制：$($f.Name)" -ForegroundColor Cyan
        Copy-Item $f.FullName "$OutputDir\"
    }
    Write-Host "  VC++ 运行时复制完成（共 $($VcrtFiles.Count) 个文件）。" -ForegroundColor Green
} else {
    Write-Host "  未指定 -VCRedistPath，跳过。目标机需已安装 VC++ Redist。" -ForegroundColor Yellow
}

# ============================================================
# 步骤 8：复制模型文件（可选）
# ============================================================
Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host " 步骤 8/10：复制模型文件" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green

if (-not [string]::IsNullOrWhiteSpace($ModelDir)) {
    $ModelDest = Join-Path $OutputDir "models"
    New-Item -ItemType Directory -Force -Path $ModelDest | Out-Null
    Write-Host "  复制模型目录：$ModelDir -> $ModelDest" -ForegroundColor Cyan
    Copy-Item "$ModelDir\*" $ModelDest -Recurse -Force
    $modelCount = (Get-ChildItem $ModelDest -Recurse -File).Count
    Write-Host "  模型复制完成（共 $modelCount 个文件）。" -ForegroundColor Green
} else {
    Write-Host "  未指定模型目录，跳过。" -ForegroundColor Yellow
}

# ============================================================
# 步骤 9：验证所有文件到位
# ============================================================
Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host " 步骤 9/10：验证所有文件" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green

# 收集预期应存在于输出目录中的文件名列表
$ExpectedFiles = @()
$ExpectedFiles += $ReleaseExes | ForEach-Object { $_.Name }
$ExpectedFiles += $OvFiles | ForEach-Object { $_.Name }
$ExpectedFiles += $TbbFiles | ForEach-Object { $_.Name }
$ExpectedFiles += $VcrtFiles | ForEach-Object { $_.Name }

$allOk = $true
foreach ($file in $ExpectedFiles) {
    $target = Join-Path $OutputDir $file
    if (Test-Path $target) {
        Write-Host "  [OK] $file" -ForegroundColor Green
    } else {
        Write-Host "  [缺失] $file" -ForegroundColor Red
        $allOk = $false
    }
}

if (-not $allOk) {
    Write-Error "错误：部分文件缺失，打包不完整！"
    exit 1
}
Write-Host "  所有文件验证通过（共 $($ExpectedFiles.Count) 个）。" -ForegroundColor Green

# ============================================================
# 步骤 10：打印摘要
# ============================================================
Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host " 步骤 10/10：打包摘要" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green

Write-Host ""
Write-Host "  输出目录内容：" -ForegroundColor Cyan
$allFiles = Get-ChildItem $OutputDir -Recurse -File
foreach ($f in $allFiles) {
    $relPath = $f.FullName.Substring((Resolve-Path $OutputDir).Path.Length + 1)
    $sizeKB = [math]::Round($f.Length / 1024, 1)
    Write-Host "    $relPath ($sizeKB KB)" -ForegroundColor White
}

$totalSize = ($allFiles | Measure-Object -Property Length -Sum).Sum
$totalSizeMB = [math]::Round($totalSize / 1MB, 2)

Write-Host ""
Write-Host "  文件总数：$($allFiles.Count)" -ForegroundColor Cyan
Write-Host "  总大小：$totalSizeMB MB" -ForegroundColor Cyan
Write-Host ""
Write-Host "  运行方式：" -ForegroundColor Cyan
Write-Host "    cd $OutputDir" -ForegroundColor White
Write-Host "    .\$PrimaryExeName" -ForegroundColor White
Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "  打包完成！" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
