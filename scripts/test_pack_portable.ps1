$ErrorActionPreference = "Stop"
Set-StrictMode -Version 2.0

$repo = Split-Path $PSScriptRoot -Parent
$root = Join-Path $repo ("target\pack-script-test-" + $PID)
$ov = Join-Path $root "ov"
$tbb = Join-Path $root "tbb"
$out = Join-Path $root "out"

New-Item -ItemType Directory -Path $ov, $tbb | Out-Null
foreach ($name in @(
    "openvino.dll",
    "openvino_c.dll",
    "plugins.xml",
    "openvino_intel_cpu_plugin.dll",
    "openvino_ir_frontend.dll"
)) {
    Set-Content -LiteralPath (Join-Path $ov $name) -Value "fixture" -Encoding ASCII
}
Set-Content -LiteralPath (Join-Path $tbb "tbb12.dll") -Value "fixture" -Encoding ASCII

& (Join-Path $PSScriptRoot "pack_portable.ps1") `
    -Profile cpu-ir `
    -OpenVINOPath $ov `
    -TBBPath $tbb `
    -OpenVINOLicensePath (Join-Path $repo "LICENSE") `
    -OutputDir $out `
    -SkipBuild `
    -SkipSmokeTest

$archives = @(Get-ChildItem -LiteralPath $out -Filter "*.zip" -File)
if ($archives.Count -ne 1) { throw "Expected exactly one archive." }
if (-not (Test-Path -LiteralPath ($archives[0].FullName + ".sha256"))) {
    throw "Archive checksum is missing."
}
Write-Host "Packaging fixture test passed."
