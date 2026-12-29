@ECHO OFF

:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
::
:: cb-remote.bat
::
:: Copyright by toolarium, all rights reserved.
::
:: This file is part of the toolarium common-build.
::
:: The common-build is free software: you can redistribute it and/or modify
:: it under the terms of the GNU General Public License as published by
:: the Free Software Foundation, either version 3 of the License, or
:: (at your option) any later version.
::
:: The common-build is distributed in the hope that it will be useful,
:: but WITHOUT ANY WARRANTY; without even the implied warranty of
:: MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
:: GNU General Public License for more details.
::
:: You should have received a copy of the GNU General Public License
:: along with the common-build. If not, see <http://www.gnu.org/licenses/>.
::
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::

setlocal

:: runs the script cb-remote with the Git Bash (not the bash.exe of WSL)
set "CB_REMOTE_BASH="
if defined CB_HOME if exist "%CB_HOME%\current\git\bin\bash.exe" set "CB_REMOTE_BASH=%CB_HOME%\current\git\bin\bash.exe"
for /f "delims=" %%i in ('where git 2^>nul') do (
	if not defined CB_REMOTE_BASH if exist "%%~dpi..\bin\bash.exe" set "CB_REMOTE_BASH=%%~dpi..\bin\bash.exe"
	if not defined CB_REMOTE_BASH if exist "%%~dpi..\..\bin\bash.exe" set "CB_REMOTE_BASH=%%~dpi..\..\bin\bash.exe"
)
if not defined CB_REMOTE_BASH (
	echo .: Could not find the Git Bash, please install Git for Windows.
	exit /b 1
)

"%CB_REMOTE_BASH%" "%~dp0cb-remote" %*
exit /b %ERRORLEVEL%
