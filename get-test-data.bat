@echo off
rem Test-machine helper (SETUP.md, "Testing on a spare machine"). Do NOT run this on the shop PC.
rem Downloads an earlier LifeSaver data zip from the shared Drive folder with
rem rclone, unzips it, and copies the 9 data files into C:\LifeSaver so that
rem upload.bat has something to upload. Needs rclone set up first (steps 3-4).
setlocal

set "ZIP=LifeSaver-20261028T202345Z-1-001.zip"
set "DATA=C:\LifeSaver"

set "HERE=%~dp0"
set "WORK=%HERE%testzip"

if not exist "%HERE%rclone.exe" (
  echo rclone.exe is missing from %HERE% -- do SETUP.md step 3 first.
  goto :fail
)
if not exist "%HERE%rclone.conf" (
  echo rclone.conf is missing from %HERE% -- do SETUP.md step 4 first.
  goto :fail
)

echo Downloading %ZIP% from Drive, about 180 MB...
"%HERE%rclone.exe" copy "gdrive:%ZIP%" "%WORK%" --config "%HERE%rclone.conf" --progress
if errorlevel 1 (
  echo FAILED: download. Check that "rclone lsf gdrive: --config rclone.conf" lists %ZIP%.
  goto :fail
)

echo Unzipping...
powershell -NoProfile -Command "Expand-Archive -Force -LiteralPath '%WORK%\%ZIP%' -DestinationPath '%WORK%\x'"
if errorlevel 1 (
  echo FAILED: unzip.
  goto :fail
)

set "FOUND="
for /r "%WORK%\x" %%F in (ticket.dbf) do if exist "%%F" set "FOUND=%%~dpF"
if not defined FOUND (
  echo FAILED: no ticket.dbf inside the zip.
  goto :fail
)
rem drop the trailing backslash; robocopy misreads "C:\dir\"
set "FOUND=%FOUND:~0,-1%"

robocopy "%FOUND%" "%DATA%" ticket.dbf ticket.fpt lifecust.dbf billsum.dbf bill.dbf payment.dbf paydetail.dbf moulding.dbf mat.dbf /NP /NJH
if errorlevel 8 (
  echo FAILED: copy into %DATA%.
  goto :fail
)

rmdir /s /q "%WORK%"
echo.
echo OK: test data is in %DATA%
dir /b "%DATA%"
pause
exit /b 0

:fail
pause
exit /b 1
