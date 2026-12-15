param(
    [string]$OutDir = '',
    [string]$OutFile = 'GenP-Auto.exe'
)
$ErrorActionPreference = 'Stop'
$RepoRoot = Split-Path -Parent $PSScriptRoot
$UiDir = Join-Path $RepoRoot 'clara\src-tauri'
if (-not $OutDir) { $OutDir = Join-Path $RepoRoot 'GenP-Auto' }
$Cargo = (Get-Command cargo -ErrorAction SilentlyContinue).Source
if (-not $Cargo) { throw 'cargo was not found on PATH (needed to build the Tauri UI).' }

Write-Host "Building the Tauri UI from $UiDir ..."
& $Cargo build --release --manifest-path (Join-Path $UiDir 'Cargo.toml') --bin genp-auto-ui
if ($LASTEXITCODE -ne 0) { throw "cargo build failed with exit code $LASTEXITCODE" }

$Built = Join-Path $UiDir 'target\release\genp-auto-ui.exe'
if (-not (Test-Path -LiteralPath $Built)) { throw "Built UI EXE not found: $Built" }
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$OutPath = Join-Path $OutDir $OutFile
Copy-Item -LiteralPath $Built -Destination $OutPath -Force
$fi = Get-Item -LiteralPath $OutPath
Write-Host "UI EXE: $OutPath"
Write-Host "size=$($fi.Length)"
Write-Host ('sha256=' + (Get-FileHash -LiteralPath $OutPath -Algorithm SHA256).Hash)
