<#
.SYNOPSIS
Build a clean, verifiable Windows portable package for openvino-rust-demo.
.DESCRIPTION
This file intentionally contains ASCII text only so Windows PowerShell 5.1 and
PowerShell 7 decode it consistently without relying on a UTF-8 BOM.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("cpu-ir", "cpu-onnx", "full")]
    [string]$Profile,

    [Parameter(Mandatory = $true)]
    [string]$OpenVINOPath,

    [Parameter(Mandatory = $true)]
    [string]$TBBPath,

    [Parameter(Mandatory = $true)]
    [string]$OpenVINOLicensePath,

    [string]$OutputDir = "dist",
    [string]$ModelDir = "",
    [string]$VCRedistPath = "",
    [string]$VCRedistLicensePath = "",
    [switch]$SkipBuild,
    [switch]$SkipSmokeTest
)

$ErrorActionPreference = "Stop"
Set-StrictMode -Version 2.0

function Require-Directory([string]$PathValue, [string]$Label) {
    if (-not (Test-Path -LiteralPath $PathValue -PathType Container)) {
        throw "$Label directory does not exist: $PathValue"
    }
}

function Require-File([string]$PathValue, [string]$Label) {
    if (-not (Test-Path -LiteralPath $PathValue -PathType Leaf)) {
        throw "$Label file does not exist: $PathValue"
    }
}

function Copy-RequiredFile([string]$SourceDir, [string]$Name, [string]$Destination) {
    $source = Join-Path $SourceDir $Name
    Require-File $source $Name
    Copy-Item -LiteralPath $source -Destination $Destination
}

Require-Directory $OpenVINOPath "OpenVINO"
Require-Directory $TBBPath "TBB"
Require-File $OpenVINOLicensePath "OpenVINO license"

if ($VCRedistPath) {
    Require-Directory $VCRedistPath "VC++ runtime"
    if (-not $VCRedistLicensePath) {
        throw "-VCRedistLicensePath is required when -VCRedistPath is used."
    }
    Require-File $VCRedistLicensePath "VC++ redistributable license"
}

if ($ModelDir) {
    Require-Directory $ModelDir "Model"
}

if (-not $SkipBuild) {
    & cargo build --release
    if ($LASTEXITCODE -ne 0) { throw "cargo build --release failed." }
}

$exe = Join-Path (Get-Location) "target\release\openvino-rust-demo.exe"
Require-File $exe "Release executable"

$version = (& $exe --version).Trim().Split(" ")[-1]
if (-not $version) { throw "Could not determine executable version." }

if ([System.IO.Path]::IsPathRooted($OutputDir)) {
    $outputRoot = [System.IO.Path]::GetFullPath($OutputDir)
} else {
    $outputRoot = [System.IO.Path]::GetFullPath((Join-Path (Get-Location) $OutputDir))
}
$stage = Join-Path $outputRoot "openvino-rust-demo-$version-$Profile"
if (Test-Path -LiteralPath $stage) {
    throw "Staging directory already exists; refusing to mix stale files: $stage"
}
New-Item -ItemType Directory -Path $stage -Force | Out-Null

Copy-Item -LiteralPath $exe -Destination $stage
Copy-Item -LiteralPath (Join-Path (Split-Path $PSScriptRoot -Parent) "LICENSE") -Destination (Join-Path $stage "PROJECT-LICENSE.txt")
Copy-Item -LiteralPath $OpenVINOLicensePath -Destination (Join-Path $stage "OPENVINO-LICENSE.txt")

$coreFiles = @("openvino.dll", "openvino_c.dll", "openvino_intel_cpu_plugin.dll")
foreach ($name in $coreFiles) { Copy-RequiredFile $OpenVINOPath $name $stage }

if ($Profile -eq "cpu-ir") {
    Copy-RequiredFile $OpenVINOPath "openvino_ir_frontend.dll" $stage
} elseif ($Profile -eq "cpu-onnx") {
    Copy-RequiredFile $OpenVINOPath "openvino_onnx_frontend.dll" $stage
} else {
    Get-ChildItem -LiteralPath $OpenVINOPath -File | ForEach-Object {
        Copy-Item -LiteralPath $_.FullName -Destination $stage -Force
    }
}

$pluginDefinitions = @(
    @{ Name = "AUTO"; File = "openvino_auto_plugin.dll" },
    @{ Name = "BATCH"; File = "openvino_auto_batch_plugin.dll" },
    @{ Name = "HETERO"; File = "openvino_hetero_plugin.dll" },
    @{ Name = "CPU"; File = "openvino_intel_cpu_plugin.dll" },
    @{ Name = "GPU"; File = "openvino_intel_gpu_plugin.dll" },
    @{ Name = "NPU"; File = "openvino_intel_npu_plugin.dll" }
)
$pluginLines = @("<ie>", "  <plugins>")
foreach ($plugin in $pluginDefinitions) {
    if (Test-Path -LiteralPath (Join-Path $stage $plugin.File) -PathType Leaf) {
        $pluginLines += "    <plugin name=`"$($plugin.Name)`" location=`"$($plugin.File)`" />"
    }
}
$pluginLines += @("  </plugins>", "</ie>")
$pluginLines | Set-Content -LiteralPath (Join-Path $stage "plugins.xml") -Encoding ASCII
Require-File (Join-Path $stage "plugins.xml") "plugins.xml"

$tbbFiles = @(Get-ChildItem -LiteralPath $TBBPath -Filter "tbb*.dll" -File)
if ($tbbFiles.Count -eq 0) { throw "No tbb*.dll files found in $TBBPath" }
$tbbFiles | ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $stage -Force }

if ($VCRedistPath) {
    foreach ($name in @("vcruntime140.dll", "vcruntime140_1.dll", "msvcp140.dll")) {
        Copy-RequiredFile $VCRedistPath $name $stage
    }
    Copy-Item -LiteralPath $VCRedistLicensePath -Destination (Join-Path $stage "VCRUNTIME-LICENSE.txt")
}

if ($ModelDir) {
    $modelDestination = Join-Path $stage "models"
    New-Item -ItemType Directory -Path $modelDestination | Out-Null
    Copy-Item -Path (Join-Path $ModelDir "*") -Destination $modelDestination -Recurse
}

$openvinoVersion = (Get-Item -LiteralPath (Join-Path $stage "openvino.dll")).VersionInfo.ProductVersion
if (-not $openvinoVersion) { $openvinoVersion = "unknown" }

@(
    "name=openvino-rust-demo"
    "version=$version"
    "profile=$Profile"
    "openvino_runtime=$openvinoVersion"
    "target=x86_64-pc-windows-msvc"
    "created_utc=$([DateTime]::UtcNow.ToString('o'))"
) | Set-Content -LiteralPath (Join-Path $stage "VERSION.txt") -Encoding ASCII

$manifest = Join-Path $stage "SHA256SUMS.txt"
Get-ChildItem -LiteralPath $stage -Recurse -File |
    Where-Object { $_.FullName -ne $manifest } |
    Sort-Object FullName |
    ForEach-Object {
        $relative = $_.FullName.Substring($stage.Length + 1).Replace("\", "/")
        $hash = (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
        "$hash  $relative"
    } | Set-Content -LiteralPath $manifest -Encoding ASCII

if (-not $SkipSmokeTest) {
    Push-Location $stage
    try {
        & .\openvino-rust-demo.exe devices
        if ($LASTEXITCODE -ne 0) { throw "Portable package smoke test failed." }
        if (($Profile -eq "cpu-ir" -or $Profile -eq "full") -and
            (Test-Path -LiteralPath "models\tiny_relu.xml" -PathType Leaf)) {
            & .\openvino-rust-demo.exe infer --model "models\tiny_relu.xml" --device CPU
            if ($LASTEXITCODE -ne 0) { throw "Portable IR inference smoke test failed." }
        }
        if (($Profile -eq "cpu-onnx" -or $Profile -eq "full") -and
            (Test-Path -LiteralPath "models\tiny_relu.onnx" -PathType Leaf)) {
            & .\openvino-rust-demo.exe infer --model "models\tiny_relu.onnx" --device CPU
            if ($LASTEXITCODE -ne 0) { throw "Portable ONNX inference smoke test failed." }
        }
    } finally {
        Pop-Location
    }
}

$archive = "$stage.zip"
Compress-Archive -LiteralPath $stage -DestinationPath $archive
$archiveHash = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash.ToLowerInvariant()
Set-Content -LiteralPath "$archive.sha256" -Value "$archiveHash  $([IO.Path]::GetFileName($archive))" -Encoding ASCII

Write-Host "Portable package: $archive"
Write-Host "SHA-256: $archiveHash"
