@echo off
setlocal
set "engine=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
if not exist "%engine%" set "engine=%~dp0.godot-engine\4.8\Godot_v4.8-stable_win64.exe"
if exist "%engine%" (
  if not exist "%~dp0.godot\imported" "%engine%" --headless --path "%~dp0." --import
  start "" "%engine%" --path "%~dp0."
) else (
  echo Falta o Godot 4.8. Rode antes: powershell -ExecutionPolicy Bypass -File tools\setup\setup.ps1
  pause
)
