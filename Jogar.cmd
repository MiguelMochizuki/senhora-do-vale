@echo off
setlocal
set "engine=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
if exist "%engine%" (
  start "" "%engine%" --path "%~dp0."
) else (
  echo Abra project.godot no Godot 4.8 e pressione F5.
  pause
)
