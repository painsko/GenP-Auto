$ErrorActionPreference = 'Continue'
Add-Type @"
using System;
using System.Runtime.InteropServices;
using System.Text;
public class WinEnum2 {
  public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr hWnd, StringBuilder lpString, int nMaxCount);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr hWnd, StringBuilder lpClassName, int nMaxCount);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
  public static void List() {
    EnumWindows((h, l) => {
      if (IsWindowVisible(h)) {
        var sb = new StringBuilder(512); GetWindowText(h, sb, 512);
        var cb = new StringBuilder(256); GetClassName(h, cb, 256);
        if (sb.Length > 0) Console.WriteLine(h + " | " + cb + " | " + sb);
      }
      return true;
    }, IntPtr.Zero);
  }
}
"@
$ai = 'F:\Projekte\Apps\AfterEffectsTry\tools\autoit\install\Aut2Exe\Aut2exe_x64.exe'
$wd = 'F:\Projekte\Apps\AfterEffectsTry\work\baseline\GenP'
$t = Join-Path $env:LOCALAPPDATA 'AutoIt v3\Aut2exe'
Remove-Item (Join-Path $t '*') -Force -ErrorAction SilentlyContinue
$out = Join-Path $wd 'hello3.exe'
Remove-Item $out -Force -ErrorAction SilentlyContinue
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $ai
$psi.Arguments = '/in "' + (Join-Path $wd 'hello.au3') + '" /out "' + $out + '" /x64'
$psi.WorkingDirectory = $wd
$psi.UseShellExecute = $false
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$p = [System.Diagnostics.Process]::Start($psi)
for ($i = 0; $i -lt 100; $i++) {
  $files = @(Get-ChildItem $t -Force -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Name)
  if ($i % 10 -eq 0) {
    Write-Output ("tick=$i exited=" + $p.HasExited + " temp=[" + ($files -join ',') + "] out=" + (Test-Path $out))
  }
  if ($p.HasExited) { break }
  Start-Sleep -Milliseconds 100
}
Write-Output "exited=$($p.HasExited)"
if ($p.HasExited) { Write-Output "exit=$($p.ExitCode)" }
Write-Output "stdout=$($p.StandardOutput.ReadToEnd())"
Write-Output "stderr=$($p.StandardError.ReadToEnd())"
Write-Output '--- temp after ---'
Get-ChildItem $t -Force -ErrorAction SilentlyContinue | Select-Object Name, Length
Write-Output '--- windows ---'
[WinEnum2]::List() | Where-Object { $_ -match 'Aut2Exe|Error|AutoIt|hello' }
Write-Output '--- processes ---'
Get-Process | Where-Object { $_.ProcessName -match 'autoit|aut2exe' } | Select-Object Id, ProcessName, MainWindowTitle
Write-Output "output exists=$(Test-Path $out)"
if (-not $p.HasExited) { $p.Kill() }
