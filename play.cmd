@echo off
rem Starts Sigilfall. GODOT = path to the Godot executable.
if not defined GODOT (echo Set the GODOT variable to the Godot executable first. & pause & exit /b 1)
start "Sigilfall" /min "%GODOT%" --path "%~dp0game"
