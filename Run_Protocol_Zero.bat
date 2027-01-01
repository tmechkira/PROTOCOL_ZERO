@echo off
setlocal
cd /d "%~dp0" || goto missing
if not exist "project.godot" goto missing
if not exist "scenes\death_test.tscn" goto missing

set "engine=%LOCALAPPDATA%\Programs\Godot-4.8\Godot_v4.8-stable_win64.exe"
if exist "%engine%" goto run
if defined GODOT_EXE if exist "%GODOT_EXE%" (
    set "engine=%GODOT_EXE%"
    goto run
)
for %%G in (Godot_v4.8-stable_win64.exe godot4.exe godot.exe) do (
    if exist "%%~$PATH:G" (
        set "engine=%%~$PATH:G"
        goto run
    )
)
echo Godot 4 not found. Set GODOT_EXE to the full path of the Godot executable.
pause
exit /b 1

:missing
echo Keep this launcher beside project.godot with scenes\death_test.tscn available.
pause
exit /b 1

:run
start "Protocol Zero" "%engine%" --path . res://scenes/death_test.tscn
if errorlevel 1 (
    echo Could not start Godot.
    pause
    exit /b 1
)
exit /b 0
