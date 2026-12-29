@ECHO OFF

:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
::
:: cb-remote-test.bat
::
:: Tests that cb-remote.bat starts the script cb-remote in the Git Bash and
:: returns its exit code. The build itself is tested by cb-remote-test.
::
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::

setlocal EnableDelayedExpansion
set "CB_REMOTE=%~dp0..\..\bin\cb-remote.bat"
set "CB_REMOTE_HOST="
set PASS=0
set FAIL=0

echo Running cb-remote.bat tests...
echo Using: %CB_REMOTE%
echo.

echo TEST: --help
call "%CB_REMOTE%" --help | findstr /C:"usage: cb-remote" >nul
if !ERRORLEVEL! EQU 0 (set /a PASS+=1 & echo   PASS: help output) else (set /a FAIL+=1 & echo   FAIL: help output)

echo TEST: invalid host
call "%CB_REMOTE%" --host -invalid >nul 2>nul
if !ERRORLEVEL! EQU 1 (set /a PASS+=1 & echo   PASS: exit code 1) else (set /a FAIL+=1 & echo   FAIL: exit code 1)

echo TEST: release refused
call "%CB_REMOTE%" --host user@invented release 2>&1 | findstr /C:"release is not supported" >nul
if !ERRORLEVEL! EQU 0 (set /a PASS+=1 & echo   PASS: parameters passed on) else (set /a FAIL+=1 & echo   FAIL: parameters passed on)

echo.
echo Results: %PASS% passed, %FAIL% failed
if %FAIL% EQU 0 (exit /b 0) else (exit /b 1)
