@echo off
rem Abre o atelie do rosto de Eleonora.
cd /d "%~dp0"
if not defined GODOT set "GODOT=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
start "" "%GODOT%" --path . --script tools/face_room.gd
