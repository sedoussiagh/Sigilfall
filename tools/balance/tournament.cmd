@echo off
rem Double-click: plays the balance tournament (tools/balance/tournament.sh) and opens the report.
rem Needs Git for Windows, Node.js and the GODOT variable (the Godot console executable).
setlocal
if not defined GODOT (echo Set the GODOT variable to the Godot console executable first. & pause & exit /b 1)
set "BASH=%ProgramFiles%\Git\bin\bash.exe"
if not exist "%BASH%" set "BASH=%LocalAppData%\Programs\Git\bin\bash.exe"
if not exist "%BASH%" (echo Git Bash not found: install Git for Windows. & pause & exit /b 1)
echo Sigilfall balance tournament: every hero and style, at the 3 levels of the computer.
echo 6 matches per duel: about 40 minutes. 2 matches: about 15 minutes.
set "MATCHES=6"
set /p "MATCHES=Matches per duel and pair of levels [6]: "
"%BASH%" "%~dp0tournament.sh" -n %MATCHES%
echo.
pause
