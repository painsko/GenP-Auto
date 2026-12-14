param(
    [string]$Exe = 'F:\Projekte\Apps\AfterEffectsTry\work\GenP-preview\GenP-preview.exe',
    [string]$WorkDir = 'F:\Projekte\Apps\AfterEffectsTry\work\GenP-preview',
    [string]$OutDir = 'F:\Projekte\Apps\AfterEffectsTry\work\screenshots',
    [int]$WaitSeconds = 4,
    [string]$TempRoot = '',
    [switch]$NoStart
)
$ErrorActionPreference = 'Continue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
using System.Text;
public class UiWin32 {
    public struct RECT { public int Left, Top, Right, Bottom; }
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowText(IntPtr hWnd, StringBuilder sb, int max);
    public delegate bool EnumProc(IntPtr hWnd, IntPtr lParam);
    [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc proc, IntPtr lParam);
    public static string ListWindows() {
        var sb = new StringBuilder();
        EnumWindows((h, l) => {
            if (IsWindowVisible(h)) {
                var t = new StringBuilder(512);
                GetWindowText(h, t, 512);
                if (t.Length > 0) sb.AppendLine(h.ToInt64() + " | " + t.ToString());
            }
            return true;
        }, IntPtr.Zero);
        return sb.ToString();
    }
}
"@
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
if (-not $NoStart) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Exe
    $psi.WorkingDirectory = $WorkDir
    $psi.UseShellExecute = $false
    if ($TempRoot) {
        New-Item -ItemType Directory -Force -Path $TempRoot | Out-Null
        $psi.EnvironmentVariables['TEMP'] = $TempRoot
        $psi.EnvironmentVariables['TMP'] = $TempRoot
        $psi.EnvironmentVariables['LOCALAPPDATA'] = $TempRoot
        $psi.EnvironmentVariables['APPDATA'] = $TempRoot
    }
    $p = [System.Diagnostics.Process]::Start($psi)
    Write-Host "started pid=$($p.Id)"
}
Start-Sleep -Seconds $WaitSeconds
Write-Host '--- windows ---'
$wins = [UiWin32]::ListWindows()
$wins -split "`r?`n" | Where-Object { $_ -match 'GenP|AutoIt|Error|Warning|Diagnostic' } | ForEach-Object { Write-Host $_ }
$line = ($wins -split "`r?`n" | Where-Object { $_ -match '\| GenP-Auto v' } | Select-Object -First 1)
if (-not $line) {
    Write-Host 'MAIN WINDOW NOT FOUND'
    exit 2
}
$hwnd = [IntPtr][Int64]($line.Split('|')[0].Trim())
Write-Host "main hwnd=$($hwnd.ToInt64())"
[UiWin32]::ShowWindow($hwnd, 9) | Out-Null
[UiWin32]::SetForegroundWindow($hwnd) | Out-Null
Start-Sleep -Milliseconds 700
$rect = New-Object UiWin32+RECT
[UiWin32]::GetWindowRect($hwnd, [ref]$rect) | Out-Null
$w = $rect.Right - $rect.Left
$h = $rect.Bottom - $rect.Top
Write-Host "rect=$($rect.Left),$($rect.Top) ${w}x${h}"
$bmp = New-Object System.Drawing.Bitmap($w, $h)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($rect.Left, $rect.Top, 0, 0, (New-Object System.Drawing.Size($w, $h)))
$file = Join-Path $OutDir 'main.png'
$bmp.Save($file, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()
Write-Host "saved=$file"
Write-Output $hwnd.ToInt64()
