@echo off
rem Schedules upload.bat. Run from a Command Prompt opened as Administrator:
rem   install.bat                  runs as SYSTEM: use when the LifeSaver data is on this PC
rem   install.bat SHOP\frontdesk   runs as that Windows account: use when the data is on another
rem                                PC or a network drive (SYSTEM cannot reach those). It asks for
rem                                the account's password, once per task.
rem Creates two tasks: "LifeSaver Upload" every night at 02:00 (AT, below), and "LifeSaver Upload (startup)"
rem 15 minutes after Windows starts, which covers nights the PC was switched off. Running it
rem again replaces both. Also locks config.txt so only administrators and the task can read it.
setlocal

set "AT=02:00"

set "HERE=%~dp0"
net session >nul 2>&1
if errorlevel 1 (
  echo Run this from a Command Prompt opened as Administrator:
  echo right-click Command Prompt, then "Run as administrator".
  exit /b 1
)
if not exist "%HERE%config.txt" (
  echo No config.txt yet. Copy config.example.txt to config.txt, fill it in, and run
  echo upload.bat once by hand before scheduling it.
  exit /b 1
)

if "%~1"=="" (
  set "RUNAS=SYSTEM"
  set "PW="
) else (
  set "RUNAS=%~1"
  set "PW=/RP"
)

echo Creating "LifeSaver Upload", every night at %AT%, as %RUNAS%...
schtasks /Create /F /TN "LifeSaver Upload" /TR "\"%HERE%upload.bat\"" /SC DAILY /ST %AT% /RU "%RUNAS%" %PW% /RL HIGHEST
if errorlevel 1 goto failed

echo Creating "LifeSaver Upload (startup)", 15 minutes after Windows starts, as %RUNAS%...
schtasks /Create /F /TN "LifeSaver Upload (startup)" /TR "\"%HERE%upload.bat\"" /SC ONSTART /DELAY 0015:00 /RU "%RUNAS%" %PW% /RL HIGHEST
if errorlevel 1 goto failed

rem config.txt holds the upload token: administrators and SYSTEM only, plus the task's account
icacls "%HERE%config.txt" /inheritance:r /grant:r *S-1-5-32-544:F *S-1-5-18:F >nul
if errorlevel 1 goto failed
if not "%RUNAS%"=="SYSTEM" icacls "%HERE%config.txt" /grant "%RUNAS%:R" >nul
if errorlevel 1 goto failed

echo.
echo Done. To try the scheduled task now:
echo   schtasks /Run /TN "LifeSaver Upload"
echo then, after a minute or two, check the end of %HERE%upload.log for "OK: uploaded".
exit /b 0

:failed
echo.
echo FAILED, see the error above. Nothing else was changed.
exit /b 1
