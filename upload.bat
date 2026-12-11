@echo off
rem LifeSaver nightly upload: copies the 9 LifeSaver data tables, zips them, and sends the zip
rem to the reporting site's upload address over HTTPS. Settings are in config.txt next to this file.
rem The scheduled tasks that install.bat creates run it; you can also run it by hand from a
rem Command Prompt. It uses curl.exe and tar.exe, which come with Windows 10 (1803 or later) and 11.
rem A curl.exe or tar.exe put in this folder is used instead of Windows' own.
rem Everything is logged to upload.log next to this file.
setlocal

set "HERE=%~dp0"
set "CFG=%HERE%config.txt"
set "LOG=%HERE%upload.log"
set "WORK=%HERE%work"
set "STAGE=%HERE%work\tables"
set "ZIP=%HERE%work\lifesaver.zip"
set "TABLES=ticket.dbf ticket.fpt lifecust.dbf billsum.dbf bill.dbf payment.dbf paydetail.dbf moulding.dbf mat.dbf"
rem the server takes at most 30 MiB; the 9 tables zip to about 8 MB
set "MAXBYTES=31457280"
rem network errors and server hiccups: this many tries, 5 minutes apart
set "TRIES=6"

rem keep the log from growing forever: past about 1 MB it becomes upload.old.log
if exist "%LOG%" for %%F in ("%LOG%") do if %%~zF GTR 1000000 move /y "%LOG%" "%HERE%upload.old.log" >nul
>>"%LOG%" echo.
call :log ==== start

rem ---- tools -----------------------------------------------------------------
set "CURL=%SystemRoot%\System32\curl.exe"
if exist "%HERE%curl.exe" set "CURL=%HERE%curl.exe"
set "TAR=%SystemRoot%\System32\tar.exe"
if exist "%HERE%tar.exe" set "TAR=%HERE%tar.exe"
if not exist "%CURL%" (set "MSG=curl.exe not found. Needs Windows 10 version 1803 or later, or a curl.exe in this folder" & goto fail)
if not exist "%TAR%" (set "MSG=tar.exe not found. Needs Windows 10 version 1803 or later, or a tar.exe in this folder" & goto fail)

rem ---- settings --------------------------------------------------------------
if not exist "%CFG%" (set "MSG=no config.txt next to upload.bat. Copy config.example.txt to config.txt and fill it in" & goto fail)
set "DATA_DIR="
set "UPLOAD_URL="
set "UPLOAD_TOKEN="
for /f "usebackq eol=# tokens=1,* delims==" %%A in ("%CFG%") do (
  if /i "%%A"=="DATA_DIR" set "DATA_DIR=%%B"
  if /i "%%A"=="UPLOAD_URL" set "UPLOAD_URL=%%B"
  if /i "%%A"=="UPLOAD_TOKEN" set "UPLOAD_TOKEN=%%B"
)
if not defined DATA_DIR (set "MSG=config.txt has no DATA_DIR, or this Windows account cannot read config.txt" & goto fail)
if not defined UPLOAD_URL (set "MSG=config.txt has no UPLOAD_URL" & goto fail)
if not defined UPLOAD_TOKEN (set "MSG=config.txt has no UPLOAD_TOKEN" & goto fail)
if /i not "%UPLOAD_URL:~0,8%"=="https://" (set "MSG=UPLOAD_URL in config.txt must start with https://" & goto fail)
rem robocopy misreads a trailing backslash
if "%DATA_DIR:~-1%"=="\" set "DATA_DIR=%DATA_DIR:~0,-1%"

rem ---- copy the tables -------------------------------------------------------
rem copying first means the zip is made from a stable copy, not files LifeSaver may be writing
if exist "%WORK%" rmdir /s /q "%WORK%"
mkdir "%STAGE%"
if not exist "%DATA_DIR%\ticket.dbf" (set "MSG=no ticket.dbf in %DATA_DIR%. Wrong DATA_DIR, or that folder cannot be reached" & goto fail)
call :log copying from %DATA_DIR%
robocopy "%DATA_DIR%" "%STAGE%" %TABLES% /R:10 /W:60 /NP /NJH /NJS /NDL /LOG+:"%LOG%" >nul
if errorlevel 8 (set "MSG=could not copy the tables from %DATA_DIR%. Locked or unreachable, see the robocopy lines above" & goto fail)
for %%T in (%TABLES%) do if not exist "%STAGE%\%%T" (set "MSG=%%T is missing from %DATA_DIR%" & goto fail)

rem ---- zip -------------------------------------------------------------------
"%TAR%" -a -c -f "%ZIP%" -C "%STAGE%" %TABLES% 2>>"%LOG%"
if errorlevel 1 (set "MSG=could not zip the tables, see the tar error above" & goto fail)
for %%F in ("%ZIP%") do set "SIZE=%%~zF"
if %SIZE% GTR %MAXBYTES% (set "MSG=the zip is %SIZE% bytes, over the 30 MB upload limit" & goto fail)
call :log zipped the 9 tables: %SIZE% bytes

rem ---- send ------------------------------------------------------------------
set /a TRY=0
:send
set /a TRY+=1
set "CODE=000"
if exist "%WORK%\code.txt" del "%WORK%\code.txt"
if exist "%WORK%\response.txt" del "%WORK%\response.txt"
"%CURL%" -sS --connect-timeout 30 --max-time 900 -H "Authorization: Bearer %UPLOAD_TOKEN%" -H "Content-Type: application/zip" --data-binary "@%ZIP%" -o "%WORK%\response.txt" -w "%%{http_code}" "%UPLOAD_URL%" >"%WORK%\code.txt" 2>>"%LOG%"
if exist "%WORK%\code.txt" set /p CODE=<"%WORK%\code.txt"
if "%CODE%"=="201" goto sent

rem 000 = no answer at all (offline, DNS, firewall, timeout); 408/429/5xx = try again later
set "RETRY="
if "%CODE%"=="000" set "RETRY=1"
if "%CODE%"=="408" set "RETRY=1"
if "%CODE%"=="429" set "RETRY=1"
if "%CODE:~0,1%"=="5" set "RETRY=1"
if not defined RETRY goto refused
if %TRY% GEQ %TRIES% (set "MSG=no good answer from the upload address after %TRIES% tries, last HTTP %CODE%. The next scheduled run tries again" & goto fail)
call :log try %TRY% of %TRIES% got HTTP %CODE%. Trying again in 5 minutes
rem ping as a sleep: "timeout" does not work in a scheduled task
ping -n 301 127.0.0.1 >nul
goto send

:refused
set "MSG=HTTP %CODE% from the server, reason below"
if "%CODE%"=="400" set "MSG=HTTP 400: the server rejected the data, reason below. Sending the same files again will not help"
if "%CODE%"=="401" set "MSG=HTTP 401: UPLOAD_TOKEN or UPLOAD_URL in config.txt is wrong, or the token was replaced"
if "%CODE%"=="404" set "MSG=HTTP 404: UPLOAD_URL in config.txt is wrong"
if "%CODE%"=="413" set "MSG=HTTP 413: the zip is too big for the server"
goto fail

:sent
call :log OK: uploaded, HTTP 201
call :response
if exist "%WORK%" rmdir /s /q "%WORK%"
exit /b 0

:fail
call :log FAILED: %MSG%
call :response
if exist "%WORK%" rmdir /s /q "%WORK%"
exit /b 1

rem ---- helpers ---------------------------------------------------------------
:log
echo %*
>>"%LOG%" echo [%DATE% %TIME%] %*
exit /b 0

:response
rem the server's answer, if there was one
if not exist "%WORK%\response.txt" exit /b 0
type "%WORK%\response.txt"
echo.
>>"%LOG%" type "%WORK%\response.txt"
>>"%LOG%" echo.
exit /b 0
