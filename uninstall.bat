@echo off
rem Removes the scheduled tasks install.bat created. Run as Administrator.
rem Leaves this folder (config.txt, upload.log) alone: delete it by hand if it's no longer needed.
setlocal
schtasks /Delete /F /TN "LifeSaver Upload"
schtasks /Delete /F /TN "LifeSaver Upload (startup)"
echo Done. upload.bat will no longer run on its own.
exit /b 0
