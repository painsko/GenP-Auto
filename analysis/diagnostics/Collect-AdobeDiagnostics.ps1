<#
    Collect-AdobeDiagnostics.ps1

    Collects the information required to diagnose a failed Adobe installer run
    (exit code 1) produced by GenP-Auto / Adobe's setup.exe.

    Run as administrator. The script re-launches itself through UAC when needed.
    Output: report.txt + copied logs, zipped into a file on the Desktop.

    Optional:
      -InstallerPath "D:\GenP-Auto-v4.2.2\Adobe Downloads\Install_AEFT_27.0.1_en_US"
      -OutputRoot    "C:\Temp"
      -NoPause
      -NoElevate     (testing only)
#>

#requires -Version 5.1

[CmdletBinding()]
param(
    [string]$InstallerPath = '',
    [string]$OutputRoot = '',
    [switch]$NoPause,
    [switch]$NoElevate
)

$ErrorActionPreference = 'Continue'

# ---------------------------------------------------------------- elevation
$identity  = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($identity)
$isAdmin   = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $NoElevate -and -not $isAdmin) {
    $argList = @(
        '-NoProfile',
        '-ExecutionPolicy', 'Bypass',
        '-File', ('"' + $PSCommandPath + '"')
    )
    if ($InstallerPath) { $argList += '-InstallerPath'; $argList += ('"' + $InstallerPath + '"') }
    if ($OutputRoot)    { $argList += '-OutputRoot';    $argList += ('"' + $OutputRoot + '"') }
    if ($NoPause)       { $argList += '-NoPause' }
    if ($NoElevate)     { $argList += '-NoElevate' }

    try {
        Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList ($argList -join ' ') | Out-Null
    } catch {
        Write-Host ('Could not request elevation: ' + $_.Exception.Message)
        Read-Host 'Press Enter to close'
    }
    exit
}

# ---------------------------------------------------------------- output
if (-not $OutputRoot) {
    $OutputRoot = [Environment]::GetFolderPath('Desktop')
    if (-not $OutputRoot -or -not (Test-Path $OutputRoot)) {
        $OutputRoot = $PSScriptRoot
    }
}
if (-not (Test-Path $OutputRoot)) {
    New-Item -ItemType Directory -Path $OutputRoot -Force | Out-Null
}

$stamp    = Get-Date -Format 'yyyyMMdd-HHmmss'
$safeName = ($env:COMPUTERNAME -replace '[^A-Za-z0-9_-]', '_')
$outName  = 'AdobeInstall-Diagnostics-' + $safeName + '-' + $stamp
$outDir   = Join-Path $OutputRoot $outName
$logsDir  = Join-Path $outDir 'logs'
New-Item -ItemType Directory -Path $logsDir -Force | Out-Null

$global:Report = New-Object 'System.Collections.Generic.List[string]'

function Add-Line {
    param([string]$Text = '')
    $global:Report.Add([string]$Text) | Out-Null
}

function Add-Text {
    param([string]$Text = '')
    if ($null -eq $Text) { return }
    foreach ($ln in ($Text -split "`r?`n")) {
        Add-Line $ln
    }
}

function Add-Section {
    param([string]$Title)
    Write-Host ('[*] ' + $Title)
    Add-Line ''
    Add-Line ('=' * 78)
    Add-Line $Title
    Add-Line ('=' * 78)
}

function Copy-Quiet {
    param([string]$Source, [string]$Destination)
    try {
        if (Test-Path -LiteralPath $Source) {
            $parent = Split-Path -Parent $Destination
            if ($parent -and -not (Test-Path -LiteralPath $parent)) {
                New-Item -ItemType Directory -Path $parent -Force | Out-Null
            }
            Copy-Item -LiteralPath $Source -Destination $Destination -Force -ErrorAction Stop
            return $true
        }
    } catch { }
    return $false
}

# ---------------------------------------------------------------- header
Add-Line 'Adobe Install Diagnostics'
Add-Line ('Collected : ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
Add-Line ('Elevated  : ' + $isAdmin)
Add-Line ('Computer  : ' + $env:COMPUTERNAME)
Add-Line ('User      : ' + $env:USERNAME)
Add-Line ('PowerShell: ' + $PSVersionTable.PSVersion)
Add-Line ('Culture   : ' + (Get-Culture).Name)

# ---------------------------------------------------------------- OS / disks
Add-Section 'Windows and disks'
try {
    $cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction Stop
    $cv | Select-Object ProductName, DisplayVersion, ReleaseId, CurrentBuild, CurrentBuildNumber, UBR, EditionID, InstallationType |
        Format-List | Out-String | ForEach-Object { Add-Text $_ }
} catch {
    Add-Line ('Registry OS info failed: ' + $_.Exception.Message)
}
try {
    $os = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
    Add-Line ('CIM OS: ' + $os.Caption + ' | Version ' + $os.Version + ' | Build ' + $os.BuildNumber + ' | ' + $os.OSArchitecture)
} catch {
    Add-Line ('CIM OS query failed: ' + $_.Exception.Message)
}
try {
    $disks = Get-PSDrive -PSProvider FileSystem -ErrorAction Stop | Where-Object { $null -ne $_.Used -or $null -ne $_.Free } |
        Select-Object Name, Root, @{n='UsedGB';e={ if ($_.Used) { [math]::Round($_.Used/1GB,1) } else { 0 } }}, @{n='FreeGB';e={ if ($_.Free) { [math]::Round($_.Free/1GB,1) } else { 0 } }}
    $disks | Format-Table -AutoSize | Out-String -Width 200 | ForEach-Object { Add-Text $_ }
} catch {
    Add-Line ('Disk query failed: ' + $_.Exception.Message)
}
try {
    $c = New-Object System.IO.DriveInfo('C')
    Add-Line ('Drive C: total=' + [math]::Round($c.TotalSize/1GB,1) + ' GB, free=' + [math]::Round($c.AvailableFreeSpace/1GB,1) + ' GB')
    if ($c.DriveFormat) { Add-Line ('Drive C: format=' + $c.DriveFormat + ', type=' + $c.DriveType) }
} catch {
    Add-Line ('DriveInfo C: failed: ' + $_.Exception.Message)
}
$pending = @()
if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') { $pending += 'CBS RebootPending' }
if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') { $pending += 'WindowsUpdate RebootRequired' }
try {
    $pfro = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' -Name PendingFileRenameOperations -ErrorAction Stop).PendingFileRenameOperations
    if ($pfro) { $pending += 'PendingFileRenameOperations' }
} catch { }
if ($pending.Count -gt 0) { Add-Line ('Pending reboot: ' + ($pending -join '; ')) } else { Add-Line 'Pending reboot: no' }

# ---------------------------------------------------------------- Adobe installed
Add-Section 'Installed Adobe products (uninstall registry entries)'
$regRoots = @(
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
)
$apps = @()
foreach ($root in $regRoots) {
    try {
        $apps += Get-ItemProperty $root -ErrorAction SilentlyContinue | Where-Object {
            $_.DisplayName -like '*Adobe*' -or $_.DisplayName -like '*After Effects*' -or
            $_.DisplayName -like '*Photoshop*' -or $_.DisplayName -like '*Premiere*' -or
            $_.DisplayName -like '*Media Encoder*' -or $_.DisplayName -like '*Creative Cloud*' -or
            $_.DisplayName -like '*GenP*'
        }
    } catch { }
}
if ($apps.Count -eq 0) {
    Add-Line 'No matching uninstall entries found.'
} else {
    $apps | Sort-Object DisplayName -Unique |
        Select-Object DisplayName, DisplayVersion, InstallLocation, Publisher, UninstallString |
        Format-List | Out-String -Width 300 | ForEach-Object { Add-Text $_ }
}

Add-Section 'Adobe folders and After Effects executables'
foreach ($base in @('C:\Program Files\Adobe', 'C:\Program Files (x86)\Adobe')) {
    if (Test-Path $base) {
        Add-Line ('Contents of ' + $base + ':')
        Get-ChildItem -LiteralPath $base -Force -ErrorAction SilentlyContinue |
            Sort-Object Name |
            Select-Object Name, LastWriteTime |
            Format-Table -AutoSize | Out-String -Width 200 | ForEach-Object { Add-Text $_ }
    } else {
        Add-Line ($base + ' does not exist.')
    }
}

$aeDirs = @()
foreach ($base in @('C:\Program Files\Adobe', 'C:\Program Files (x86)\Adobe')) {
    if (Test-Path $base) {
        $aeDirs += Get-ChildItem -LiteralPath $base -Directory -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -like 'Adobe After Effects*' }
    }
}
if ($aeDirs.Count -eq 0) {
    Add-Line 'No After Effects installation folder found.'
}
foreach ($d in $aeDirs) {
    Add-Line ''
    Add-Line ('After Effects folder: ' + $d.FullName + '  (modified ' + $d.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss') + ')')
    $exe = Join-Path $d.FullName 'Support Files\AfterFX.exe'
    if (Test-Path $exe) {
        $vi  = (Get-Item $exe).VersionInfo
        $sig = Get-AuthenticodeSignature $exe -ErrorAction SilentlyContinue
        Add-Line ('  AfterFX.exe file version   : ' + $vi.FileVersion)
        Add-Line ('  AfterFX.exe product version: ' + $vi.ProductVersion)
        Add-Line ('  AfterFX.exe signature      : ' + $sig.Status)
        if ($sig.SignerCertificate) { Add-Line ('  AfterFX.exe signer         : ' + $sig.SignerCertificate.Subject) }
    } else {
        Add-Line '  AfterFX.exe not found at Support Files\AfterFX.exe'
    }
    $render = Join-Path $d.FullName 'Support Files\aerender.exe'
    if (Test-Path $render) {
        Add-Line ('  aerender.exe version       : ' + (Get-Item $render).VersionInfo.FileVersion)
    }
}

Add-Line ''
foreach ($cc in @('C:\Program Files\Adobe\Adobe Creative Cloud', 'C:\Program Files (x86)\Adobe\Adobe Creative Cloud', 'C:\Program Files (x86)\Common Files\Adobe\OOBE')) {
    Add-Line ('Present: ' + $cc + ' = ' + (Test-Path $cc))
}

# ---------------------------------------------------------------- processes
Add-Section 'Adobe-related processes currently running'
$procRx = '^(AfterFX|aerender|Adobe|CCX|Creative|CoreSync|GenP|Set-up|Setup|msiexec|dynamiclink|Acrobat|AcroCEF|AcroRd32|AAMUpdater|HDBox)'
$procs = @()
try {
    $procs = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.Name -match $procRx }
} catch { }
if ($procs.Count -eq 0) {
    Add-Line 'None found.'
} else {
    $rows = foreach ($p in $procs) {
        $start = ''
        try { $start = $p.StartTime.ToString('yyyy-MM-dd HH:mm:ss') } catch { }
        $path = ''
        try { $path = $p.Path } catch { }
        [pscustomobject]@{
            Id      = $p.Id
            Name    = $p.Name
            Started = $start
            Window  = $p.MainWindowTitle
            Path    = $path
        }
    }
    $rows | Sort-Object Name, Id | Format-Table -AutoSize | Out-String -Width 320 | ForEach-Object { Add-Text $_ }
}

Add-Section 'Adobe-related process command lines (CIM)'
try {
    $cim = Get-CimInstance Win32_Process -ErrorAction Stop | Where-Object {
        $_.Name -match 'AfterFX|aerender|Adobe|CCX|Creative|CoreSync|GenP|Set-up|Setup|msiexec|dynamiclink' -or
        ($_.CommandLine -and $_.CommandLine -match 'Adobe|AfterFX|Set-up|setup\.exe|GenP')
    }
    if (-not $cim) {
        Add-Line 'No matching CIM processes.'
    } else {
        foreach ($p in $cim | Sort-Object Name, ProcessId) {
            Add-Line ('PID ' + $p.ProcessId + ' | ' + $p.Name + ' | ' + $p.CommandLine)
        }
    }
} catch {
    Add-Line ('CIM process query failed: ' + $_.Exception.Message)
}

# ---------------------------------------------------------------- services
Add-Section 'Adobe-related services'
try {
    $svcs = Get-Service -ErrorAction Stop | Where-Object { $_.Name -match 'Adobe|AGM|AGSService|armsvc|Creative|CCX|CoreSync|Acrobat|AAM' }
    if (-not $svcs) {
        Add-Line 'None found.'
    } else {
        $svcs | Sort-Object Name | Select-Object Name, DisplayName, Status, StartType |
            Format-Table -AutoSize | Out-String -Width 250 | ForEach-Object { Add-Text $_ }
    }
} catch {
    Add-Line ('Service query failed: ' + $_.Exception.Message)
}

# ---------------------------------------------------------------- Adobe common files
Add-Section 'Adobe Desktop Common installer binaries'
$adc = 'C:\Program Files (x86)\Common Files\Adobe\Adobe Desktop Common'
if (-not (Test-Path $adc)) {
    Add-Line ($adc + ' does not exist.')
} else {
    $common = Get-ChildItem -LiteralPath $adc -Recurse -File -ErrorAction SilentlyContinue | Where-Object {
        $_.Name -match '^(HDPIM\.dll|AppsPanelBL\.dll|ContainerBL\.dll|Setup\.exe|Set-up\.exe|HDBox\.pimx?|pim\.db)$'
    }
    if (-not $common) {
        Add-Line 'No known installer binaries found.'
    } else {
        $rows = foreach ($f in $common) {
            [pscustomobject]@{
                Path     = $f.FullName
                Size     = $f.Length
                Version  = $f.VersionInfo.FileVersion
                Modified = $f.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
                Sha256   = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256 -ErrorAction SilentlyContinue).Hash
            }
        }
        $rows | Format-List | Out-String -Width 320 | ForEach-Object { Add-Text $_ }
    }
}
Add-Line ''
Add-Line 'GenP-style backup files under Adobe folders (max 40):'
$baks = @()
foreach ($base in @('C:\Program Files\Adobe', 'C:\Program Files (x86)\Common Files\Adobe')) {
    if (Test-Path $base) {
        $baks += Get-ChildItem -LiteralPath $base -Recurse -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match '\.bak$|genp-backup|\.genp' } |
            Select-Object -First 40
    }
}
if ($baks.Count -eq 0) {
    Add-Line 'None found.'
} else {
    $baks | Select-Object FullName, Length, LastWriteTime | Format-Table -AutoSize | Out-String -Width 320 | ForEach-Object { Add-Text $_ }
}

# ---------------------------------------------------------------- find installer
function Find-InstallerCandidates {
    param([string]$Hint = '')
    $result = New-Object 'System.Collections.Generic.List[string]'

    function Test-InstallerDir {
        param([string]$Path)
        if (-not (Test-Path -LiteralPath $Path -PathType Container)) { return $false }
        return ((Test-Path -LiteralPath (Join-Path $Path 'setup.exe')) -or
                (Test-Path -LiteralPath (Join-Path $Path 'Set-up.exe')))
    }

    if ($Hint) {
        if (Test-Path -LiteralPath $Hint -PathType Leaf) {
            $Hint = Split-Path -Parent $Hint
        }
        if (Test-Path -LiteralPath $Hint -PathType Container) {
            if (Test-InstallerDir $Hint) {
                $result.Add((Resolve-Path -LiteralPath $Hint).Path) | Out-Null
            } else {
                try {
                    Get-ChildItem -LiteralPath $Hint -Directory -Recurse -Depth 2 -ErrorAction SilentlyContinue |
                        Where-Object { Test-InstallerDir $_.FullName } |
                        ForEach-Object { $result.Add($_.FullName) | Out-Null }
                } catch { }
                if ($result.Count -eq 0) {
                    $result.Add((Resolve-Path -LiteralPath $Hint).Path) | Out-Null
                }
            }
        }
        return @($result)
    }

    $roots = @()
    if ($env:USERPROFILE) {
        $roots += (Join-Path $env:USERPROFILE 'Downloads')
        $roots += (Join-Path $env:USERPROFILE 'Desktop')
        $roots += $env:USERPROFILE
    }
    try {
        foreach ($d in (Get-PSDrive -PSProvider FileSystem -ErrorAction SilentlyContinue)) {
            if ($d.Root -match '^[A-Za-z]:\\$') { $roots += $d.Root }
        }
    } catch { }

    foreach ($r in ($roots | Select-Object -Unique)) {
        if (-not (Test-Path -LiteralPath $r)) { continue }
        try {
            $genpDirs = @()
            if ($r -match '^[A-Za-z]:\\$') {
                $genpDirs = Get-ChildItem -LiteralPath $r -Directory -Filter 'GenP-Auto*' -ErrorAction SilentlyContinue
            } else {
                $genpDirs = Get-ChildItem -LiteralPath $r -Directory -Filter 'GenP-Auto*' -Recurse -Depth 2 -ErrorAction SilentlyContinue
            }
            foreach ($g in $genpDirs) {
                Get-ChildItem -LiteralPath $g.FullName -Directory -Recurse -Filter 'Install_AEFT_27*' -ErrorAction SilentlyContinue |
                    Where-Object { Test-InstallerDir $_.FullName } |
                    ForEach-Object { $result.Add($_.FullName) | Out-Null }
            }
        } catch { }
        if ($result.Count -gt 0) { break }

        try {
            Get-ChildItem -LiteralPath $r -Directory -Recurse -Depth 2 -Filter 'Install_AEFT_27*' -ErrorAction SilentlyContinue |
                Where-Object { Test-InstallerDir $_.FullName } |
                ForEach-Object { $result.Add($_.FullName) | Out-Null }
        } catch { }
        if ($result.Count -gt 0) { break }
    }

    return @($result | Select-Object -Unique)
}

$candidates = @(Find-InstallerCandidates -Hint $InstallerPath)
$installer  = $null
if ($candidates.Count -gt 0) { $installer = $candidates[0] }

Add-Section 'Installer package'
Add-Line ('Candidates: ' + $(if ($candidates.Count -gt 0) { $candidates -join ' | ' } else { 'none' }))
if (-not $installer) {
    Add-Line 'Installer folder could not be found automatically.'
    Add-Line 'Re-run with: -InstallerPath "<folder containing setup.exe>"'
} else {
    Add-Line ('Using: ' + $installer)
    Add-Line ''
    Add-Line 'Root contents:'
    Get-ChildItem -LiteralPath $installer -Force -ErrorAction SilentlyContinue |
        Sort-Object Name |
        Select-Object Mode, LastWriteTime, Length, Name |
        Format-Table -AutoSize | Out-String -Width 220 | ForEach-Object { Add-Text $_ }

    Add-Line ''
    Add-Line 'Layout checks:'
    foreach ($rel in @('setup.exe', 'Set-up.exe', 'products', 'products\driver.xml', 'packages', 'resources', 'resources\Config.xml')) {
        Add-Line ('  ' + $rel + ' = ' + (Test-Path -LiteralPath (Join-Path $installer $rel)))
    }

    Add-Line ''
    Add-Line 'Top-level executables:'
    $exes = Get-ChildItem -LiteralPath $installer -File -Filter '*.exe' -ErrorAction SilentlyContinue
    if (-not $exes) {
        Add-Line '  No top-level .exe files.'
    } else {
        foreach ($e in $exes) {
            $vi  = $e.VersionInfo
            $sig = Get-AuthenticodeSignature -LiteralPath $e.FullName -ErrorAction SilentlyContinue
            $h   = (Get-FileHash -LiteralPath $e.FullName -Algorithm SHA256 -ErrorAction SilentlyContinue).Hash
            Add-Line ('  ' + $e.Name + ' | size=' + $e.Length + ' | fileVersion=' + $vi.FileVersion + ' | product=' + $vi.ProductName + ' | productVersion=' + $vi.ProductVersion)
            Add-Line ('    SHA256: ' + $h)
            Add-Line ('    Signature: ' + $sig.Status)
            if ($sig.SignerCertificate) { Add-Line ('    Signer: ' + $sig.SignerCertificate.Subject) }
        }
    }

    $drv = Join-Path $installer 'products\driver.xml'
    if (Test-Path -LiteralPath $drv) {
        Add-Line ''
        Add-Line '--- products\driver.xml ---'
        try { Get-Content -LiteralPath $drv -Raw | ForEach-Object { Add-Text $_ } } catch { Add-Line ('Read failed: ' + $_.Exception.Message) }
    }

    $prodDir = Join-Path $installer 'products'
    if (Test-Path -LiteralPath $prodDir) {
        $zips = @(Get-ChildItem -LiteralPath $prodDir -Recurse -File -Filter '*.zip' -ErrorAction SilentlyContinue)
        $bytes = ($zips | Measure-Object -Property Length -Sum).Sum
        if (-not $bytes) { $bytes = 0 }
        Add-Line ''
        Add-Line ('ZIP packages: count=' + $zips.Count + ', totalBytes=' + $bytes + ' (' + [math]::Round($bytes/1GB,2) + ' GiB)')
        $zips | Sort-Object FullName | ForEach-Object {
            $rel = $_.FullName
            if ($rel.StartsWith($installer, [System.StringComparison]::OrdinalIgnoreCase)) {
                $rel = $rel.Substring($installer.Length).TrimStart('\')
            }
            Add-Line ('  ' + $rel + ' | ' + $_.Length + ' | ' + $_.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
        }
        $empty = @(Get-ChildItem -LiteralPath $prodDir -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Length -eq 0 })
        Add-Line ('Zero-byte files under products: ' + $empty.Count)
    }

    Add-Line ''
    Add-Line 'Sibling entries next to installer folder:'
    $parent = Split-Path -Parent $installer
    if ($parent -and (Test-Path -LiteralPath $parent)) {
        Get-ChildItem -LiteralPath $parent -Force -ErrorAction SilentlyContinue |
            Select-Object Name, LastWriteTime, Mode |
            Format-Table -AutoSize | Out-String -Width 220 | ForEach-Object { Add-Text $_ }
    }

    # GenP-Auto tool folder guess
    $toolRoot = $parent
    if ($parent -and (Split-Path -Leaf $parent) -eq 'Adobe Downloads') {
        $toolRoot = Split-Path -Parent $parent
    }
    if ($toolRoot -and (Test-Path -LiteralPath $toolRoot)) {
        Add-Section 'GenP-Auto tool folder'
        Add-Line ('Tool folder: ' + $toolRoot)
        Get-ChildItem -LiteralPath $toolRoot -Force -ErrorAction SilentlyContinue |
            Select-Object Mode, LastWriteTime, Length, Name |
            Format-Table -AutoSize | Out-String -Width 220 | ForEach-Object { Add-Text $_ }

        $toolLogsDir = Join-Path $logsDir 'GenP_Tool'
        New-Item -ItemType Directory -Path $toolLogsDir -Force | Out-Null
        foreach ($name in @('patch_states.ini', 'migration_log.txt', 'install.log', 'README.md', 'SHA256SUMS.txt')) {
            $src = Join-Path $toolRoot $name
            if (Test-Path -LiteralPath $src) {
                Copy-Quiet -Source $src -Destination (Join-Path $toolLogsDir $name) | Out-Null
            }
        }
        $genpExe = Join-Path $toolRoot 'GenP-Auto.exe'
        if (Test-Path -LiteralPath $genpExe) {
            $gvi = (Get-Item -LiteralPath $genpExe).VersionInfo
            Add-Line ('GenP-Auto.exe version: ' + $gvi.FileVersion + ' / ' + $gvi.ProductVersion)
        }
    }
}

# ---------------------------------------------------------------- adobeTemp
Add-Section 'C:\adobeTemp'
if (Test-Path -LiteralPath 'C:\adobeTemp') {
    $ati = Get-Item -LiteralPath 'C:\adobeTemp' -Force
    Add-Line ('Exists: yes | Attributes: ' + $ati.Attributes + ' | Created: ' + $ati.CreationTime.ToString('yyyy-MM-dd HH:mm:ss') + ' | Modified: ' + $ati.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
    try { Add-Line ('Owner: ' + (Get-Acl -LiteralPath 'C:\adobeTemp').Owner) } catch { }
    $all = @(Get-ChildItem -LiteralPath 'C:\adobeTemp' -Recurse -Force -ErrorAction SilentlyContinue)
    $files = @($all | Where-Object { -not $_.PSIsContainer })
    $sum = ($files | Measure-Object -Property Length -Sum).Sum
    if (-not $sum) { $sum = 0 }
    Add-Line ('Entries: ' + $all.Count + ' | Files: ' + $files.Count + ' | Bytes: ' + $sum)
    if ($all.Count -gt 0) {
        $all | Sort-Object LastWriteTime -Descending | Select-Object -First 15 LastWriteTime, Length, FullName |
            Format-Table -AutoSize | Out-String -Width 260 | ForEach-Object { Add-Text $_ }
    }
} else {
    Add-Line 'Does not exist (good).'
}

# ---------------------------------------------------------------- installer logs
Add-Section 'Adobe installer summary and recent Adobe logs'
$summary = 'C:\ProgramData\Adobe\Installer\Summary.htm'
if (Test-Path -LiteralPath $summary) {
    $sf = Get-Item -LiteralPath $summary
    Add-Line ('Summary.htm: ' + $sf.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss') + ' | ' + $sf.Length + ' bytes')
    Copy-Quiet -Source $summary -Destination (Join-Path $logsDir 'Summary.htm') | Out-Null
    try {
        $html  = Get-Content -LiteralPath $summary -Raw -ErrorAction Stop
        $plain = $html
        $plain = [regex]::Replace($plain, '(?is)<script.*?</script>', ' ')
        $plain = [regex]::Replace($plain, '(?is)<style.*?</style>', ' ')
        $plain = [regex]::Replace($plain, '(?s)<[^>]+>', ' ')
        $plain = $plain -replace '&nbsp;', ' ' -replace '&amp;', '&' -replace '&lt;', '<' -replace '&gt;', '>' -replace '&quot;', '"'
        $plain = [regex]::Replace($plain, '\s+', ' ').Trim()
        Set-Content -LiteralPath (Join-Path $logsDir 'Summary-plain.txt') -Value $plain -Encoding UTF8 -ErrorAction SilentlyContinue
        Add-Line '--- Summary plain text (first 3000 chars) ---'
        Add-Text ($plain.Substring(0, [Math]::Min(3000, $plain.Length)))
        $fatalMatch = [regex]::Matches($plain, '(?i)(FATAL|ERROR)[^.;]{0,250}')
        Add-Line ('--- FATAL/ERROR mentions: ' + $fatalMatch.Count + ' ---')
        $seen = 0
        foreach ($m in $fatalMatch) {
            if ($seen -ge 25) { break }
            Add-Line ('  ' + $m.Value.Trim())
            $seen++
        }
    } catch {
        Add-Line ('Summary parsing failed: ' + $_.Exception.Message)
    }
    Add-Line ''
    Add-Line 'C:\ProgramData\Adobe\Installer contents:'
    Get-ChildItem -LiteralPath 'C:\ProgramData\Adobe\Installer' -Force -ErrorAction SilentlyContinue |
        Select-Object LastWriteTime, Length, Mode, Name |
        Format-Table -AutoSize | Out-String -Width 200 | ForEach-Object { Add-Text $_ }
} else {
    Add-Line 'Summary.htm not found.'
}

$logRoots = @(
    'C:\ProgramData\Adobe',
    (Join-Path $env:LOCALAPPDATA 'Adobe'),
    (Join-Path $env:APPDATA 'Adobe'),
    (Join-Path $env:TEMP 'Adobe'),
    (Join-Path $env:TEMP 'CreativeCloud'),
    (Join-Path $env:LOCALAPPDATA 'Temp\Adobe'),
    (Join-Path $env:LOCALAPPDATA 'Temp\CreativeCloud')
) | Select-Object -Unique
$cut = (Get-Date).AddDays(-3)
$foundLogs = @()
foreach ($r in $logRoots) {
    if (-not (Test-Path -LiteralPath $r)) { continue }
    try {
        $foundLogs += Get-ChildItem -LiteralPath $r -Recurse -File -ErrorAction SilentlyContinue | Where-Object {
            $_.LastWriteTime -gt $cut -and $_.Length -lt 2MB -and $_.Length -gt 0 -and
            ($_.Extension -in '.log','.txt','.htm','.html','.xml') -and
            ($_.Name -match 'install|setup|adobe|aeft|ovd|summary|error')
        }
    } catch { }
}
$foundLogs = @($foundLogs | Sort-Object LastWriteTime -Descending | Select-Object -First 25)
Add-Line ''
Add-Line ('Recent Adobe-related log files (last 3 days, up to 25): ' + $foundLogs.Count)
$copyIndex = 0
$copiedBytes = 0
$adobeLogDir = Join-Path $logsDir 'AdobeLogs'
New-Item -ItemType Directory -Path $adobeLogDir -Force | Out-Null
foreach ($f in $foundLogs) {
    Add-Line ('  ' + $f.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss') + ' | ' + $f.Length + ' | ' + $f.FullName)
    if ($copyIndex -lt 25 -and $copiedBytes -lt 25MB) {
        $copyIndex++
        $safe = ('{0:00}_{1}' -f $copyIndex, ($f.Name -replace '[^A-Za-z0-9._-]', '_'))
        if (Copy-Quiet -Source $f.FullName -Destination (Join-Path $adobeLogDir $safe)) {
            $copiedBytes += $f.Length
        }
    }
}

# ---------------------------------------------------------------- GenP temp logs
Add-Section 'GenP temporary logs (OVD / install)'
$genpTemp = Join-Path $env:TEMP 'GenP_OVD_Auto'
if (Test-Path -LiteralPath $genpTemp) {
    Add-Line ('Folder: ' + $genpTemp)
    Get-ChildItem -LiteralPath $genpTemp -Force -ErrorAction SilentlyContinue |
        Select-Object LastWriteTime, Length, Mode, Name |
        Format-Table -AutoSize | Out-String -Width 200 | ForEach-Object { Add-Text $_ }
    $genpCopyDir = Join-Path $logsDir 'GenP_OVD_Auto'
    New-Item -ItemType Directory -Path $genpCopyDir -Force | Out-Null
    foreach ($name in @('install.log', 'install.exit', 'ovd.exit', 'plan.txt', 'plan.exit', 'plan.log')) {
        $src = Join-Path $genpTemp $name
        if (Test-Path -LiteralPath $src) {
            Add-Line ''
            Add-Line ('--- ' + $name + ' ---')
            try { Get-Content -LiteralPath $src -ErrorAction Stop | ForEach-Object { Add-Text $_ } } catch { }
            Copy-Quiet -Source $src -Destination (Join-Path $genpCopyDir $name) | Out-Null
        }
    }
    $ovdLog = Join-Path $genpTemp 'ovd.log'
    if (Test-Path -LiteralPath $ovdLog) {
        Add-Line ''
        Add-Line '--- ovd.log (last 80 lines) ---'
        try { Get-Content -LiteralPath $ovdLog -Tail 80 -ErrorAction Stop | ForEach-Object { Add-Text $_ } } catch { }
        Copy-Quiet -Source $ovdLog -Destination (Join-Path $genpCopyDir 'ovd.log') | Out-Null
    }
} else {
    Add-Line 'Folder %TEMP%\GenP_OVD_Auto not found.'
}

Add-Section 'Recent files in %TEMP% matching Adobe/GenP/setup/install'
try {
    $recentTmp = Get-ChildItem -LiteralPath $env:TEMP -Force -File -ErrorAction SilentlyContinue | Where-Object {
        $_.LastWriteTime -gt (Get-Date).AddDays(-2) -and
        $_.Name -match 'adobe|aeft|ovd|genp|setup|install|summary'
    } | Sort-Object LastWriteTime -Descending | Select-Object -First 30
    if (-not $recentTmp) {
        Add-Line 'None.'
    } else {
        $recentTmp | Select-Object LastWriteTime, Length, Name |
            Format-Table -AutoSize | Out-String -Width 220 | ForEach-Object { Add-Text $_ }
    }
} catch {
    Add-Line ('Temp scan failed: ' + $_.Exception.Message)
}

# ---------------------------------------------------------------- event log
Add-Section 'Windows Application event log (last 24h, Adobe/setup related)'
try {
    $start = (Get-Date).AddDays(-1)
    $events = Get-WinEvent -FilterHashtable @{ LogName = 'Application'; StartTime = $start; Level = 1,2,3 } -ErrorAction Stop |
        Where-Object {
            ($_.Message -and $_.Message -match 'Adobe|setup\.exe|Set-up|AfterFX|GenP|msiexec|HDPIM|maxon') -or
            ($_.ProviderName -in @('MsiInstaller','Application Error','Application Hang','Windows Error Reporting'))
        } | Select-Object -First 25
    if (-not $events) {
        Add-Line 'No matching events.'
    } else {
        foreach ($ev in $events) {
            $msg = ''
            try { $msg = [regex]::Replace([string]$ev.Message, '\s+', ' ') } catch { }
            if ($msg.Length -gt 400) { $msg = $msg.Substring(0, 400) + '...' }
            Add-Line ($ev.TimeCreated.ToString('yyyy-MM-dd HH:mm:ss') + ' | ' + $ev.ProviderName + ' | ID ' + $ev.Id + ' | ' + $ev.LevelDisplayName + ' | ' + $msg)
        }
    }
} catch {
    Add-Line ('Application event query failed: ' + $_.Exception.Message)
}

# ---------------------------------------------------------------- antivirus products
Add-Section 'Antivirus products (SecurityCenter2)'
try {
    $avs = @(Get-CimInstance -Namespace 'root/SecurityCenter2' -ClassName AntiVirusProduct -ErrorAction Stop)
    if ($avs.Count -eq 0) {
        Add-Line 'No antivirus products registered.'
    } else {
        foreach ($av in $avs) {
            $stateHex = ''
            try { $stateHex = '0x' + ([uint32]$av.productState).ToString('X8') } catch { }
            Add-Line ('Product: ' + $av.displayName + ' | state=' + $stateHex + ' | exe=' + $av.pathToSignedProductExe)
        }
    }
} catch {
    Add-Line ('SecurityCenter2 query failed: ' + $_.Exception.Message)
}

# ---------------------------------------------------------------- Defender
Add-Section 'Microsoft Defender status and recent detections'
try {
    $mp = Get-MpComputerStatus -ErrorAction Stop
    Add-Line ('AntivirusEnabled=' + $mp.AntivirusEnabled + ' | RealTimeProtectionEnabled=' + $mp.RealTimeProtectionEnabled + ' | AntispywareEnabled=' + $mp.AntispywareEnabled)
    Add-Line ('IsTamperProtected=' + $mp.IsTamperProtected + ' | SignatureVersion=' + $mp.AntivirusSignatureVersion + ' | SignatureLastUpdated=' + $mp.AntivirusSignatureLastUpdated)
} catch {
    Add-Line ('Get-MpComputerStatus failed: ' + $_.Exception.Message)
}
try {
    $dets = Get-MpThreatDetection -ErrorAction Stop | Sort-Object InitialDetectionTime -Descending | Select-Object -First 10
    if (-not $dets) {
        Add-Line 'No recent Defender detections.'
    } else {
        foreach ($d in $dets) {
            Add-Line ('Detection: ' + $d.InitialDetectionTime + ' | ThreatID=' + $d.ThreatID + ' | Resources=' + ($d.Resources -join '; '))
        }
    }
} catch {
    Add-Line ('Get-MpThreatDetection failed: ' + $_.Exception.Message)
}
try {
    $devEvents = Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-Windows Defender/Operational'; StartTime = (Get-Date).AddDays(-3) } -ErrorAction Stop |
        Where-Object { $_.Id -in 1116,1117,1006,1007,1015,1017 } | Select-Object -First 15
    if ($devEvents) {
        Add-Line '--- Defender operational events (last 3 days) ---'
        foreach ($ev in $devEvents) {
            $msg = [regex]::Replace([string]$ev.Message, '\s+', ' ')
            if ($msg.Length -gt 400) { $msg = $msg.Substring(0, 400) + '...' }
            Add-Line ($ev.TimeCreated.ToString('yyyy-MM-dd HH:mm:ss') + ' | ID ' + $ev.Id + ' | ' + $msg)
        }
    }
} catch { }
try {
    $pref = Get-MpPreference -ErrorAction Stop
    Add-Line ''
    Add-Line '--- Defender preferences ---'
    Add-Line ('DisableRealtimeMonitoring=' + $pref.DisableRealtimeMonitoring)
    Add-Line ('ExclusionPath=' + (($pref.ExclusionPath) -join '; '))
    Add-Line ('ExclusionProcess=' + (($pref.ExclusionProcess) -join '; '))
} catch {
    Add-Line ('Get-MpPreference failed: ' + $_.Exception.Message)
}

# ---------------------------------------------------------------- key findings
Add-Section 'Key findings'
$aeFound = @()
if ($aeDirs) { $aeFound = @($aeDirs | ForEach-Object { $_.FullName }) }
if ($aeFound.Count -gt 0) {
    Add-Line ('After Effects folder(s) already installed: ' + ($aeFound -join ' | '))
} else {
    Add-Line 'No After Effects folder found.'
}
$runningNow = @()
if ($procs) { $runningNow = @($procs | ForEach-Object { $_.Name } | Select-Object -Unique) }
if ($runningNow.Count -gt 0) {
    Add-Line ('Adobe-related processes at collection time: ' + ($runningNow -join ', '))
} else {
    Add-Line 'No Adobe-related processes at collection time.'
}
$plainSummaryFile = Join-Path $logsDir 'Summary-plain.txt'
if (Test-Path -LiteralPath $plainSummaryFile) {
    try {
        $st = Get-Content -LiteralPath $plainSummaryFile -Raw -ErrorAction Stop
        if ($st -match 'Error 225|virus|Trojan|PUA|potenziell|unwanted') {
            Add-Line 'Last installer Summary contains an antivirus/virus/PUA block signature (for example Error 225).'
        } else {
            Add-Line 'Last installer Summary contains no obvious antivirus block signature.'
        }
        if ($st -match 'Exit Code: (\d+)') {
            Add-Line ('Last installer Exit Code in Summary: ' + $Matches[1])
        }
    } catch { }
}
if (-not $foundLogs -or $foundLogs.Count -eq 0) {
    Add-Line 'No recent Adobe-related log files found.'
}
Add-Line 'Send the complete ZIP file generated next to the report folder.'

# ---------------------------------------------------------------- write report
$reportPath = Join-Path $outDir 'report.txt'
$global:Report | Set-Content -LiteralPath $reportPath -Encoding UTF8

$zipPath = Join-Path $OutputRoot ($outName + '.zip')
$zipOk = $false
try {
    if (Test-Path -LiteralPath $zipPath) { Remove-Item -LiteralPath $zipPath -Force -ErrorAction SilentlyContinue }
    Compress-Archive -Path (Join-Path $outDir '*') -DestinationPath $zipPath -Force -ErrorAction Stop
    $zipOk = $true
} catch {
    Write-Host ('ZIP creation failed: ' + $_.Exception.Message)
}

Write-Host ''
Write-Host 'Done.'
Write-Host ('Report folder: ' + $outDir)
Write-Host ('Report file  : ' + $reportPath)
if ($zipOk) {
    Write-Host ('ZIP to send  : ' + $zipPath)
} else {
    Write-Host 'ZIP could not be created - send the folder or report.txt instead.'
}

if (-not $NoPause) {
    Read-Host 'Press Enter to close'
}
