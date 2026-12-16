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
echo	    ------ Topaz Video Activator ------
echo.

setlocal
set ps=powershell.exe -nop -c
set "reg=HKLM\SOFTWARE\Topaz Labs LLC\Topaz Video"

reg query "%reg%" >nul 2>&1
if %errorlevel% neq 0 (
    call :red "Topaz Video is not installed." & pause >nul & exit
)

tasklist | find /I "Topaz Video.exe" >nul 2>&1 && taskkill /IM "Topaz Video.exe" /T /F >nul 2>&1

:: Get paths from registry
for /f "tokens=2* skip=2" %%a in ('reg query "%reg%" /v InstallDir') do set "installdir=%%b"

:: Insert JMP instruction in DLL file
set "rlmdir=%installdir%rlm1611.dll"
%ps% "& { try { $bytes = [System.IO.File]::ReadAllBytes('%rlmdir%'); $bytes[0x2A80E] = 0xEB; [System.IO.File]::WriteAllBytes('%rlmdir%', $bytes) } catch { exit 1 } }" && (call :green "Patched RLM DLL file." & echo.) || (call :red "RLM DLL patch failed. Terminating..." & pause >nul & exit)

:: Create RLM license file
%ps% New-Item -Path 'C:\ProgramData\Topaz Labs LLC\Topaz Video\models\license.lic' -ItemType File -Value 'LICENSE topazlabs tvai_floating 99999999 permanent uncounted hostid=ANY customer=User_' -Force > $null && (call :green "Created license file." & echo.) || (call :red "License creation failed. Terminating..." & pause >nul & exit)

:: Thx to V.R for login fix
set "netdir=%installdir%network.dll"
%ps% "& { try { $b=[System.IO.File]::ReadAllBytes('%netdir%'); $s=[System.BitConverter]::ToString($b) -replace '-',' '; $s=$s -replace '\bE9 7E 58\b','B0 01 C3' -replace '\bE9 7C 5D\b','B0 01 C3' -replace '\b0C 8B 83 80\b','0C 90 B8 02'; [byte[]]$m=-split $s -replace '^','0x'; [System.IO.File]::WriteAllBytes('%netdir%',$m) } catch { exit 1 } }" && (call :green "Patched network DLL file." & echo. & %ps% write-host -back 'Blue' -fore 'White'  "`>`> Topaz Video is now activated!" & pause >nul & exit) || (call :red "Network DLL patch failed. Terminating..." & pause >nul & exit)

:green
%ps% write-host -fore 'DarkGreen' '%1'
exit /b 

:red
%ps% write-host -fore 'DarkRed' '%1'
exit /b
