@echo off
rem Starts Sigilfall. GODOT = path to the Godot executable.
if not defined GODOT (echo Set the GODOT variable to the Godot executable first. & pause & exit /b 1)
rem Pictures and models that came since the last time have to be imported, or the game shows nothing in their place.
set "STAMP=%~dp0game\.godot\play_import"
powershell -NoProfile -Command "$s = Get-Item -Force -LiteralPath $env:STAMP -ErrorAction SilentlyContinue; if (-not $s) { exit 1 }; if (Get-ChildItem -LiteralPath '%~dp0game\assets' -Recurse -File | Where-Object { $_.LastWriteTime -gt $s.LastWriteTime } | Select-Object -First 1) { exit 1 }"
if errorlevel 1 (
  echo New pictures: getting them ready, about 30 seconds...
  start "Sigilfall import" /min /wait "%GODOT%" --headless --path "%~dp0game" --import
  if not errorlevel 1 echo done> "%STAMP%"
)
start "Sigilfall" /min "%GODOT%" --path "%~dp0game"
