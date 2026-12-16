param(
    [string]$SourceDir = '',
    [string]$SourceFile = 'GenP-v4.2.2.au3',
    [string]$OutFile = 'GenP-Auto.exe',
    [string]$ExtraArgs = '',
    [switch]$WithMetadata
)
$ErrorActionPreference = 'Stop'
$RepoRoot = Split-Path -Parent $PSScriptRoot
if (-not $SourceDir) { $SourceDir = Join-Path $RepoRoot 'work\GenP-v4.2.2-UI' }
$ai = Join-Path $RepoRoot 'tools\autoit\install\Aut2Exe\Aut2exe_x64.exe'
$tmp = Join-Path $RepoRoot 'work\a2etmp'
New-Item -ItemType Directory -Force "$tmp\AutoIt v3\Aut2exe", "$tmp\Temp" | Out-Null

$outPath = Join-Path $SourceDir $OutFile
Remove-Item -LiteralPath $outPath -Force -ErrorAction SilentlyContinue

# Protect the mitmdump resource from Defender deleting it mid-compile:
# hold it open with read sharing only (no delete sharing).
$holds = @()
$mitm = Join-Path $SourceDir 'resources\mitmproxy\mitmdump.exe'
if (Test-Path -LiteralPath $mitm) {
    $holds += [System.IO.File]::Open($mitm, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::Read)
    Write-Host "Holding handle on $mitm"
} else {
    Write-Host "WARNING: $mitm missing"
}

try {
    $metadata = ''
    if ($WithMetadata) {
        $version = '4.2.2.8.1'
        $srcPath = Join-Path $SourceDir $SourceFile
        if (Test-Path -LiteralPath $srcPath) {
            $srcText = Get-Content -LiteralPath $srcPath -Raw
            if ($srcText -match 'Global \$g_Version\s*=\s*"([^"]+)"') { $version = $Matches[1] }
        }
        $fileVersion = $version
        $vParts = @($version -split '\.')
        if ($vParts.Count -ge 3) {
            $take = [Math]::Min(4, $vParts.Count)
            $fileVersion = ($vParts[0..($take - 1)] -join '.')
            if ($take -eq 3) { $fileVersion = $fileVersion + '.0' }
        }
        if ($fileVersion -notmatch '^\d+\.\d+\.\d+\.\d+$') { $fileVersion = '0.0.0.0' }
        $metadata = '/execlevel REQUIREADMINISTRATOR /companyname "GenP-Auto" /filedescription "GenP-Auto - Adobe download, install, migrate and patch" /productname "GenP-Auto" /fileversion "' + $fileVersion + '" /productversion "' + $fileVersion + '" /legalcopyright "GenP-Auto 2026 (community)" /comments "GenP-Auto v' + $version + ' community build by Pyno"'
    }
    $argline = '/in "' + (Join-Path $SourceDir $SourceFile) + '" /out "' + $outPath + '" /icon "' + (Join-Path $SourceDir 'Skull.ico') + '" /comp 2 /nopack /x64' + $(if ($metadata) { ' ' + $metadata } else { '' }) + $(if ($ExtraArgs) { ' ' + $ExtraArgs } else { '' })
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $ai
    $psi.Arguments = $argline
    $psi.WorkingDirectory = $SourceDir
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.EnvironmentVariables['LOCALAPPDATA'] = $tmp
    $psi.EnvironmentVariables['TEMP'] = "$tmp\Temp"
    $psi.EnvironmentVariables['TMP'] = "$tmp\Temp"
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $p = [System.Diagnostics.Process]::Start($psi)
    if (-not $p.WaitForExit(300000)) {
        Write-Host 'Timed out - killing compiler'
        $p.Kill()
        $exit = 'timeout'
    } else {
        $exit = $p.ExitCode
    }
    Write-Host "compiler exit=$exit elapsed=$([math]::Round($sw.Elapsed.TotalSeconds,1))s"
    $stdout = $p.StandardOutput.ReadToEnd()
    $stderr = $p.StandardError.ReadToEnd()
    if ($stdout) { Write-Host "STDOUT: $stdout" }
    if ($stderr) { Write-Host "STDERR: $stderr" }
} finally {
    foreach ($h in $holds) { $h.Dispose() }
}

Write-Host "output exists=$(Test-Path -LiteralPath $outPath)"
if (Test-Path -LiteralPath $outPath) {
    $fi = Get-Item -LiteralPath $outPath
    Write-Host "size=$($fi.Length)"
    Write-Host ('sha256=' + (Get-FileHash -LiteralPath $outPath -Algorithm SHA256).Hash)

    # Append the GenP self-hash trailer expected by _InitializeFontLayoutEngine.
    $magic = 'GENP_SELFHASH_01'
    $bytes = [System.IO.File]::ReadAllBytes($outPath)
    $hasTrailer = $false
    if ($bytes.Length -gt 80) {
        $tail = [System.Text.Encoding]::ASCII.GetString($bytes, $bytes.Length - 80, 16)
        $hasTrailer = ($tail -eq $magic)
    }
    if (-not $hasTrailer) {
        $sha = [System.Security.Cryptography.SHA256]::Create()
        $bodyHash = $sha.ComputeHash($bytes)
        $hex = -join ($bodyHash | ForEach-Object { $_.ToString('X2') })
        $trailer = [System.Text.Encoding]::ASCII.GetBytes($magic + $hex)
        $newBytes = New-Object byte[] ($bytes.Length + $trailer.Length)
        [Array]::Copy($bytes, 0, $newBytes, 0, $bytes.Length)
        [Array]::Copy($trailer, 0, $newBytes, $bytes.Length, $trailer.Length)
        [System.IO.File]::WriteAllBytes($outPath, $newBytes)
        Write-Host "appended_selfhash=$hex"
    } else {
        Write-Host 'selfhash=already-present'
    }
    Write-Host "final_size=$((Get-Item -LiteralPath $outPath).Length)"
    Write-Host ('final_sha256=' + (Get-FileHash -LiteralPath $outPath -Algorithm SHA256).Hash)
}
