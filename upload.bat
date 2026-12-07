@echo off
rem Nightly LifeSaver upload: copy the 9 data files the dashboard reads to a
rem staging folder, then copy that folder to Google Drive with rclone.
rem Setup and testing: SETUP.md next to this file.
setlocal

rem ---- edit these two lines -------------------------------------------------
rem SRC  = the LifeSaver data folder (the one that holds ticket.dbf)
rem DEST = rclone remote + subfolder of the shared Drive folder
set "SRC=C:\LifeSaver"
set "DEST=gdrive:nightly"
rem ---------------------------------------------------------------------------

set "HERE=%~dp0"
set "STAGE=%HERE%staging"
set "LOG=%HERE%upload.log"

echo ==== %DATE% %TIME% ==== >> "%LOG%"

robocopy "%SRC%" "%STAGE%" ticket.dbf ticket.fpt lifecust.dbf billsum.dbf bill.dbf payment.dbf paydetail.dbf moulding.dbf mat.dbf /R:10 /W:60 /NP /LOG+:"%LOG%"
if errorlevel 8 (
  echo FAILED: robocopy could not copy from %SRC% >> "%LOG%"
  exit /b 1
)
if not exist "%STAGE%\ticket.dbf" (
  echo FAILED: no ticket.dbf in %SRC% -- wrong folder? >> "%LOG%"
  exit /b 1
)

"%HERE%rclone.exe" copy "%STAGE%" "%DEST%" --config "%HERE%rclone.conf" --log-file "%LOG%" --log-level INFO --retries 5
if errorlevel 1 (
  echo FAILED: upload to %DEST% >> "%LOG%"
  exit /b 1
)

echo OK: uploaded to %DEST% >> "%LOG%"
exit /b 0
