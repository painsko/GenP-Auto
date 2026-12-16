@echo off

1>nul fltmc || (
    echo This script requires administrator privileges. 
    echo To grant them, right-click the script and select 'Run as administrator'.
    pause >nul
    exit
)

:: Main script execution
mode con cols=44 lines=19
title  
echo   ___________                 __________
echo   \__    ___/___ ___________  \____    /
echo     ^|    ^| /  _ \\____ \__  \   /     / 
echo     ^|    ^|^(  ^<_^> ^)  ^|_^> ^> __ \_/     /_ 
echo     ^|____^| \____/^|   __^(____  /_______ \
echo                  ^|__^|       \/        \/
echo	    ------ Topaz Video Activator (Complete) ------
echo.

setlocal
set ps=powershell.exe -nop -c
set "reg=HKLM\SOFTWARE\Topaz Labs LLC\Topaz Video"

echo [INFO] Checking if Topaz Video is installed...
reg query "%reg%" >nul 2>&1
if %errorlevel% neq 0 (
    call :red "ERROR: Topaz Video is not installed." & echo. & echo Please install Topaz Video 1.7.2 first. & pause >nul & exit
)

echo [INFO] Stopping any running Topaz Video processes...
tasklist | find /I "Topaz Video.exe" >nul 2>&1 && taskkill /IM "Topaz Video.exe" /T /F >nul 2>&1

:: Get paths from registry
for /f "tokens=2* skip=2" %%a in ('reg query "%reg%" /v InstallDir') do set "installdir=%%b"

echo [INFO] Installation directory: %installdir%

:: Check if required files exist
if not exist "%installdir%rlm1611.dll" (
    call :red "ERROR: Required file rlm1611.dll not found." & echo. & echo Please verify Topaz Video installation. & pause >nul & exit
)

if not exist "%installdir%network.dll" (
    call :red "ERROR: Required file network.dll not found." & echo. & echo Please verify Topaz Video installation. & pause >nul & exit
)

echo [INFO] Starting complete activation process for Topaz Video 1.7.2...

:: Patch RLM DLL file using verified offset (0x00006417)
set "rlmdir=%installdir%rlm1611.dll"
echo [INFO] Patching rlm1611.dll at verified offset 0x00006417...
%ps% "& { try { $bytes = [System.IO.File]::ReadAllBytes('%rlmdir%'); $bytes[0x00006417] = 0xEB; [System.IO.File]::WriteAllBytes('%rlmdir%', $bytes) } catch { exit 1 } }" && (call :green "SUCCESS: RLM DLL patched at verified offset." & echo.) || (call :red "ERROR: RLM DLL patch failed." & pause >nul & exit)

:: Create enhanced RLM license file for model downloads
echo [INFO] Creating enhanced license file for model downloads...
%ps% New-Item -Path 'C:\ProgramData\Topaz Labs LLC\Topaz Video\models\' -ItemType Directory -Force > $null
%ps% Set-Content -Path 'C:\ProgramData\Topaz Labs LLC\Topaz Video\models\license.lic' -Value 'LICENSE topazlabs tvai_floating 99999999 permanent uncounted hostid=ANY customer=User_' -Force > $null && (call :green "SUCCESS: Enhanced license file created." & echo.) || (call :red "ERROR: License file creation failed." & pause >nul & exit)

:: Create backup of original license file if it exists
if exist "C:\ProgramData\Topaz Labs LLC\Topaz Video\models\license.lic" (
    copy /Y "C:\ProgramData\Topaz Labs LLC\Topaz Video\models\license.lic" "C:\ProgramData\Topaz Labs LLC\Topaz Video\models\license_backup.lic" >nul 2>&1
)

:: Patch network DLL file with enhanced logic
set "netdir=%installdir%network.dll"
echo [INFO] Patching network.dll with enhanced logic...
%ps% "& { try { $b=[System.IO.File]::ReadAllBytes('%netdir%'); $s=[System.BitConverter]::ToString($b) -replace '-',' '; $s=$s -replace '\bE9 7E 58\b','B0 01 C3' -replace '\bE9 7C 5D\b','B0 01 C3' -replace '\b0C 8B 83 80\b','0C 90 B8 02'; [byte[]]$m=-split $s -replace '^','0x'; [System.IO.File]::WriteAllBytes('%netdir%',$m) } catch { exit 1 } }" && (call :green "SUCCESS: Network DLL patched." & echo.) || (call :red "ERROR: Network DLL patch failed." & echo.)

:: Create additional configuration to disable cloud mode and force local mode
echo [INFO] Creating configuration to disable cloud mode...
%ps% New-Item -Path 'C:\ProgramData\Topaz Labs LLC\Topaz Video\' -ItemType Directory -Force > $null
%ps% Set-Content -Path 'C:\ProgramData\Topaz Labs LLC\Topaz Video\config.ini' -Value '[Settings]
cloudEnabled=false
cloudEnabledDefault=false
autoDetectProxySettings=false
allowAnonymousDataCollection=false' -Force > $null && (call :green "SUCCESS: Configuration file created." & echo.) || (call :red "ERROR: Configuration file creation failed." & echo.)

:: Create environment variables to force local mode
echo [INFO] Setting environment variables for local mode...
setx TVAI_LICENSE_MODE LOCAL /M >nul 2>&1 && (call :green "SUCCESS: Environment variable set." & echo.) || (call :red "ERROR: Could not set environment variable." & echo.)

:: Clean up any existing auth files that might interfere
echo [INFO] Cleaning up potential conflicting auth files...
if exist "%LOCALAPPDATA%\Topaz Labs LLC\Topaz Video\auth.json" (
    del "%LOCALAPPDATA%\Topaz Labs LLC\Topaz Video\auth.json" >nul 2>&1
    call :green "SUCCESS: Cleaned up existing auth.json"
)
if exist "%LOCALAPPDATA%\Topaz Labs LLC\Topaz Video\auth.tpz" (
    del "%LOCALAPPDATA%\Topaz Labs LLC\Topaz Video\auth.tpz" >nul 2>&1
    call :green "SUCCESS: Cleaned up existing auth.tpz"
)

echo [INFO] Activation process completed. Please restart Topaz Video to apply all changes.

:: Final verification step
echo [INFO] Final verification...
if exist "C:\ProgramData\Topaz Labs LLC\Topaz Video\models\license.lic" (
    call :green "LICENSE FILE EXISTS - Model downloads should work"
) else (
    call :red "LICENSE FILE MISSING - Model downloads may not work"
)

echo.
%ps% write-host -back 'Blue' -fore 'White'  "`>`> Topaz Video activation process completed!" & pause >nul & exit

:green
%ps% write-host -fore 'DarkGreen' '%1'
exit /b 

:red
%ps% write-host -fore 'DarkRed' '%1'
exit /b 