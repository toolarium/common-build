@ECHO OFF

:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
::
:: cb-container.bat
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

setlocal EnableDelayedExpansion

set "CB_CONTAINER_VERSION=1.0.0"
set "PN=%~n0"
if not defined CB_LINE set "CB_LINE=------------------------------------------------------------------------------------------------------------------------"
if not defined CB_LINE_WIDE set "CB_LINE_WIDE=----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------"
if not defined CB_LINEHEADER set "CB_LINEHEADER=.: "
if not defined TEMP set "TEMP=%TMP%"
if not defined CB_TEMP set "CB_TEMP=%TEMP%\cb"
set "CB_CONTAINER_TEMP=!CB_TEMP!\cb-container"
if not exist "!CB_CONTAINER_TEMP!" mkdir "!CB_CONTAINER_TEMP!" >nul 2>nul

:: Go template format strings -defined here to avoid }} parsing issues inside blocks
set "CB_FMT_PS={{.ID}}|{{.Image}}|{{.CreatedAt}}"
set "CB_FMT_IMG={{.ID}}|{{.Repository}}|{{.Tag}}|{{.Size}}|{{.CreatedAt}}"
set "CB_FMT_REPO_TAG={{.Repository}}:{{.Tag}}"
set "CB_FMT_ID_REPO_TAG={{.ID}}|{{.Repository}}:{{.Tag}}"
set "CB_FMT_ID_IMG={{.ID}}|{{.Image}}"
set "CB_FMT_IMAGE={{.Image}}"
set "CB_FMT_SCAN_ID={{.ID}}"
set "CB_FMT_CREATED={{.CreatedAt}}"

set "CB_CONTAINER_SHELL=/bin/sh"
set "CB_CONTAINER_ID="
set "CB_CONTAINER_ENTRYPOINT="
set "CB_CONTAINER_ENV="
set "CB_CONTAINER_PORT_ARGS="
set "CB_CONTAINER_START_IMAGE="
set "CB_CONTAINER_STOP_TARGET="
set "CB_CONTAINER_SCAN_TARGET="
set "CB_CONTAINER_CLEAN=false"
set "CB_CONTAINER_DELETE_TARGET="
set "CB_CONTAINER_LOG_TARGET="
set "CB_CONTAINER_LOG_LINES="
set "CB_CONTAINER_TAIL=false"
set "CB_CONTAINER_ALL=false"
set "CB_CONTAINER_LIST=false"
set "CB_CONTAINER_LIST_FILTER="
set "CB_CONTAINER_WIDE=false"
set "CB_CONTAINER_FORCE=false"
set "CB_CONTAINER_CSV=false"
set "CB_CONTAINER_JSON=false"
set "CB_CONTAINER_VERBOSE=false"
if not defined CB_REGISTRY_URL set "CB_REGISTRY_URL="
set "CB_REGISTRY_URL_ENV=!CB_REGISTRY_URL!"
set "CB_REGISTRY_FLAG=false"
if not defined CB_CONTAINER_RELEASE_PATH set "CB_CONTAINER_RELEASE_PATH=%USERPROFILE%\.gradle\common-gradle-build-releases"
if not defined CB_CONTAINER_SBOM_MODE set "CB_CONTAINER_SBOM_MODE=merge"
set "CB_SCAN_SBOM="
set "CB_SCAN_SBOM_KEY="

rem read .cb-container config file if present (first line = default parameters)
if not defined CB_CONTAINER_CONFIG_LOADED if exist ".cb-container" (
	set "cbContainerConfig="
	for /f "usebackq tokens=*" %%a in (".cb-container") do (
		if not defined cbContainerConfig set "cbContainerConfig=%%a"
	)
	if defined cbContainerConfig (
		set "CB_CONTAINER_CONFIG_LOADED=true"
		call "%~f0" !cbContainerConfig! %*
		exit /b !ERRORLEVEL!
	)
)
rem the parameters (with the config) and the script, for the --csv run of --json (shift also moves %0)
set "CB_CONTAINER_ALL_ARGS=%*"
set "CB_CONTAINER_SELF=%~f0"

:PARSE_ARGS
if "%~1"=="" goto PARSE_ARGS_END
if /I "%~1"=="-h" (call :PRINT_USAGE & endlocal & exit /b 0)
if /I "%~1"=="--help" (call :PRINT_USAGE & endlocal & exit /b 0)
if /I "%~1"=="-v" (call :PRINT_VERSION & endlocal & exit /b 0)
if /I "%~1"=="--version" (call :PRINT_VERSION & endlocal & exit /b 0)
if /I "%~1"=="-l" (set "CB_CONTAINER_LIST=true" & shift & goto PARSE_LIST_FILTER)
if /I "%~1"=="--list" (set "CB_CONTAINER_LIST=true" & shift & goto PARSE_LIST_FILTER)
goto SKIP_PARSE_LIST_FILTER
:PARSE_LIST_FILTER
set "listFilterCheck=%~1"
if defined listFilterCheck if not "!listFilterCheck:~0,1!"=="-" (set "CB_CONTAINER_LIST_FILTER=%~1" & shift)
goto PARSE_ARGS
:SKIP_PARSE_LIST_FILTER
if /I "%~1"=="-a" (set "CB_CONTAINER_ALL=true" & shift & goto PARSE_ARGS)
if /I "%~1"=="--all" (set "CB_CONTAINER_ALL=true" & shift & goto PARSE_ARGS)
if /I "%~1"=="-w" (set "CB_CONTAINER_WIDE=true" & shift & goto PARSE_ARGS)
if /I "%~1"=="--wide" (set "CB_CONTAINER_WIDE=true" & shift & goto PARSE_ARGS)
if /I "%~1"=="-f" (set "CB_CONTAINER_FORCE=true" & shift & goto PARSE_ARGS)
if /I "%~1"=="--force" (set "CB_CONTAINER_FORCE=true" & shift & goto PARSE_ARGS)
if /I "%~1"=="--csv" (set "CB_CONTAINER_CSV=true" & shift & goto PARSE_ARGS)
if /I "%~1"=="--json" (set "CB_CONTAINER_JSON=true" & shift & goto PARSE_ARGS)
if /I "%~1"=="--verbose" (set "CB_CONTAINER_VERBOSE=true" & shift & goto PARSE_ARGS)
if /I "%~1"=="-i" goto PARSE_ID_ARG
if /I "%~1"=="--it" goto PARSE_ID_ARG
goto SKIP_PARSE_ID
:PARSE_ID_ARG
	set "argNext=%~2"
	if not defined argNext (
		set "CB_CONTAINER_ID=auto" & shift & goto PARSE_ARGS
	)
	set "argNextFirst=!argNext:~0,1!"
	if "!argNextFirst!"=="-" (
		set "CB_CONTAINER_ID=auto" & shift & goto PARSE_ARGS
	)
	set "CB_CONTAINER_ID=%~2" & shift & shift & goto PARSE_ARGS
:SKIP_PARSE_ID
if /I "%~1"=="-s" (set "CB_CONTAINER_SHELL=%~2" & shift & shift & goto PARSE_ARGS)
if /I "%~1"=="--shell" (set "CB_CONTAINER_SHELL=%~2" & shift & shift & goto PARSE_ARGS)
if /I "%~1"=="-e" (set "CB_CONTAINER_ENTRYPOINT=%~2" & shift & shift & goto PARSE_ARGS)
if /I "%~1"=="--entrypoint" (set "CB_CONTAINER_ENTRYPOINT=%~2" & shift & shift & goto PARSE_ARGS)
if /I "%~1"=="-p" (call :PARSE_PORT "%~2" & shift & shift & goto PARSE_ARGS)
if /I "%~1"=="--port" (call :PARSE_PORT "%~2" & shift & shift & goto PARSE_ARGS)
if /I "%~1"=="--env" goto PARSE_ENV_ARG
if /I "%~1"=="--start" goto PARSE_START_ARG
if /I "%~1"=="--stop" goto PARSE_STOP_ARG
if /I "%~1"=="--scan" goto PARSE_SCAN_ARG
if /I "%~1"=="--registry" goto PARSE_REGISTRY_ARG
if /I "%~1"=="--clean" (set "CB_CONTAINER_CLEAN=true" & shift & goto PARSE_ARGS)
if /I "%~1"=="--delete" goto PARSE_DELETE_ARG
goto SKIP_PARSE_OPT_ARGS
:PARSE_START_ARG
set "argNext=%~2"
if not defined argNext (set "CB_CONTAINER_START_IMAGE=auto" & shift & goto PARSE_ARGS)
if "!argNext:~0,1!"=="-" (set "CB_CONTAINER_START_IMAGE=auto" & shift & goto PARSE_ARGS)
set "CB_CONTAINER_START_IMAGE=%~2" & shift & shift & goto PARSE_ARGS
:PARSE_STOP_ARG
set "argNext=%~2"
if not defined argNext (set "CB_CONTAINER_STOP_TARGET=auto" & shift & goto PARSE_ARGS)
if "!argNext:~0,1!"=="-" (set "CB_CONTAINER_STOP_TARGET=auto" & shift & goto PARSE_ARGS)
set "CB_CONTAINER_STOP_TARGET=%~2" & shift & shift & goto PARSE_ARGS
:PARSE_SCAN_ARG
set "argNext=%~2"
if not defined argNext (set "CB_CONTAINER_SCAN_TARGET=auto" & shift & goto PARSE_ARGS)
if "!argNext:~0,1!"=="-" (set "CB_CONTAINER_SCAN_TARGET=auto" & shift & goto PARSE_ARGS)
set "CB_CONTAINER_SCAN_TARGET=%~2" & shift & shift
rem rejoin comma-separated targets that cmd.exe split into separate args (comma is stripped by cmd)
:PARSE_SCAN_REJOIN
set "scanNextArg=%~1"
if not defined scanNextArg goto PARSE_ARGS
if "!scanNextArg:~0,1!"=="-" goto PARSE_ARGS
set "CB_CONTAINER_SCAN_TARGET=!CB_CONTAINER_SCAN_TARGET!,!scanNextArg!" & shift & goto PARSE_SCAN_REJOIN
:PARSE_REGISTRY_ARG
set "CB_REGISTRY_FLAG=true"
set "argNext=%~2"
if not defined argNext (set "CB_REGISTRY_URL=!CB_REGISTRY_URL_ENV!" & shift & goto PARSE_ARGS)
if "!argNext:~0,1!"=="-" (set "CB_REGISTRY_URL=!CB_REGISTRY_URL_ENV!" & shift & goto PARSE_ARGS)
set "CB_REGISTRY_URL=%~2" & shift & shift & goto PARSE_ARGS
:PARSE_DELETE_ARG
set "argNext=%~2"
if not defined argNext (set "CB_CONTAINER_DELETE_TARGET=auto" & shift & goto PARSE_ARGS)
if "!argNext:~0,1!"=="-" (set "CB_CONTAINER_DELETE_TARGET=auto" & shift & goto PARSE_ARGS)
set "CB_CONTAINER_DELETE_TARGET=%~2" & shift & shift & goto PARSE_ARGS
:PARSE_ENV_ARG
rem cmd.exe treats = as a delimiter, so --env KEY=VAL becomes %~2=KEY %~3=VAL
rem detect this case: if %~2 contains no =, try to reconstruct KEY=VAL from %~2 and %~3
set "_envVal=%~2"
set "_envHasEq=false"
for /f "tokens=1* delims==" %%a in ("!_envVal!") do if not "%%b"=="" set "_envHasEq=true"
if "!_envHasEq!"=="false" (
	set "_envNext=%~3"
	if defined _envNext if not "!_envNext:~0,1!"=="-" (
		set "CB_CONTAINER_ENV=!_envVal!=!_envNext!"
		shift & shift & shift & goto PARSE_ARGS
	)
)
set "CB_CONTAINER_ENV=!_envVal!"
shift & shift & goto PARSE_ARGS
:SKIP_PARSE_OPT_ARGS
if /I "%~1"=="--log" (shift & goto PARSE_LOG_TARGET)
if /I "%~1"=="-t" (set "CB_CONTAINER_TAIL=true" & shift & goto PARSE_ARGS)
if /I "%~1"=="--tail" (set "CB_CONTAINER_TAIL=true" & shift & goto PARSE_ARGS)
:: check if parameter starts with - (unknown option)
set "argCheck=%~1"
if "!argCheck:~0,1!"=="-" (
	echo %CB_LINEHEADER%Invalid parameter: %~1
	echo\
	call :PRINT_USAGE
	endlocal & exit /b 1
)
:: positional argument: image name
set "CB_CONTAINER_START_IMAGE=%~1"
shift
goto PARSE_ARGS
:PARSE_LOG_TARGET
rem determine if next arg is a range or a target
if "%~1"=="" (set "CB_CONTAINER_LOG_TARGET=auto" & goto PARSE_ARGS_END)
set "logArgCheck=%~1"
rem check if value is a pure range (only digits and dash): strip all digits and dashes
set "logArgStripped=!logArgCheck:0=!"
set "logArgStripped=!logArgStripped:1=!"
set "logArgStripped=!logArgStripped:2=!"
set "logArgStripped=!logArgStripped:3=!"
set "logArgStripped=!logArgStripped:4=!"
set "logArgStripped=!logArgStripped:5=!"
set "logArgStripped=!logArgStripped:6=!"
set "logArgStripped=!logArgStripped:7=!"
set "logArgStripped=!logArgStripped:8=!"
set "logArgStripped=!logArgStripped:9=!"
set "logArgStripped=!logArgStripped:-=!"
if "!logArgStripped!"=="" if not "!logArgCheck!"=="-" (
	set "CB_CONTAINER_LOG_TARGET=auto"
	set "CB_CONTAINER_LOG_LINES=!logArgCheck!"
	shift
	goto PARSE_ARGS
)
set "logArgFirst=!logArgCheck:~0,1!"
if "!logArgFirst!"=="-" (
	set "CB_CONTAINER_LOG_TARGET=auto"
	goto PARSE_ARGS
)
set "CB_CONTAINER_LOG_TARGET=%~1"
shift
:PARSE_LOG_LINES
rem check if next arg is a pure range (only digits and dash)
if "%~1"=="" goto PARSE_ARGS_END
set "logLineCheck=%~1"
set "logLineStripped=!logLineCheck:0=!"
set "logLineStripped=!logLineStripped:1=!"
set "logLineStripped=!logLineStripped:2=!"
set "logLineStripped=!logLineStripped:3=!"
set "logLineStripped=!logLineStripped:4=!"
set "logLineStripped=!logLineStripped:5=!"
set "logLineStripped=!logLineStripped:6=!"
set "logLineStripped=!logLineStripped:7=!"
set "logLineStripped=!logLineStripped:8=!"
set "logLineStripped=!logLineStripped:9=!"
set "logLineStripped=!logLineStripped:-=!"
if "!logLineStripped!"=="" if not "!logLineCheck!"=="-" (
	set "CB_CONTAINER_LOG_LINES=!logLineCheck!"
	shift
)
goto PARSE_ARGS
:PARSE_ARGS_END

rem validate --registry was not used with an empty URL
if "!CB_REGISTRY_FLAG!"=="true" if not defined CB_REGISTRY_URL (
	echo %CB_LINEHEADER%--registry requires a URL or CB_REGISTRY_URL must be set.
	endlocal & exit /b 1
)

rem --json: the rows of --csv as JSON array; run with --csv and convert the output
if /I not "!CB_CONTAINER_JSON!"=="true" goto SKIP_JSON
set "jsonError="
if not defined CB_CONTAINER_SCAN_TARGET if /I not "!CB_CONTAINER_LIST!"=="true" set "jsonError=--json is only supported with --list or --scan."
if /I "!CB_CONTAINER_CSV!"=="true" set "jsonError=--json can not be combined with --csv."
if defined jsonError (
	echo %CB_LINEHEADER%!jsonError!>&2
	endlocal & exit /b 1
)
set "jsonArgs=!CB_CONTAINER_ALL_ARGS:--json=!"
set "CB_CONTAINER_JSON_CSV=!CB_CONTAINER_TEMP!\cb-json-%RANDOM%%RANDOM%.csv"
set "CB_CONTAINER_CONFIG_LOADED=true"
call "!CB_CONTAINER_SELF!" !jsonArgs! --csv > "!CB_CONTAINER_JSON_CSV!"
set "jsonExit=!ERRORLEVEL!"
rem a line that does not match the header goes to stderr
powershell -NoProfile -Command "$lines=@(Get-Content -LiteralPath $env:CB_CONTAINER_JSON_CSV | Where-Object { $_ -ne '' }); $rows=@(); if($lines.Count -gt 0){ $keys=$lines[0].Split(';'); foreach($l in @($lines | Select-Object -Skip 1)){ $v=$l.Split(';'); if($v.Count -ne $keys.Count){ [Console]::Error.WriteLine($l); continue }; $o=[ordered]@{}; for($i=0;$i -lt $keys.Count;$i++){ $o[$keys[$i]]=$v[$i] }; $rows+=,[PSCustomObject]$o } }; ConvertTo-Json -InputObject @($rows) -Compress"
del /f /q "!CB_CONTAINER_JSON_CSV!" 2>nul
endlocal & exit /b %jsonExit%
:SKIP_JSON

:: --scan followed by an option (e.g. --scan --csv my-app:1.0): the image name given later is the scan target
if "!CB_CONTAINER_SCAN_TARGET!"=="auto" if defined CB_CONTAINER_START_IMAGE if not "!CB_CONTAINER_START_IMAGE!"=="auto" (
	set "CB_CONTAINER_SCAN_TARGET=!CB_CONTAINER_START_IMAGE!"
	set "CB_CONTAINER_START_IMAGE="
)

:: auto-detect project name from settings.gradle for commands without explicit target
set "needProjectName=false"
if "!CB_CONTAINER_START_IMAGE!"=="auto" set "needProjectName=true"
if "!CB_CONTAINER_STOP_TARGET!"=="auto" set "needProjectName=true"
if "!CB_CONTAINER_SCAN_TARGET!"=="auto" set "needProjectName=true"
if "!CB_CONTAINER_DELETE_TARGET!"=="auto" set "needProjectName=true"
rem also resolve for default mode (bare cb-container in a project dir)
if exist "settings.gradle" if not defined CB_CONTAINER_START_IMAGE if not defined CB_CONTAINER_STOP_TARGET if not defined CB_CONTAINER_SCAN_TARGET if not defined CB_CONTAINER_DELETE_TARGET if /I not "!CB_CONTAINER_LIST!"=="true" set "needProjectName=true"
if /I "!needProjectName!"=="true" call :RESOLVE_PROJECT_NAME
if defined CB_PROJECT_NAME (
	if "!CB_CONTAINER_START_IMAGE!"=="auto" set "CB_CONTAINER_START_IMAGE=!CB_PROJECT_NAME!"
	if "!CB_CONTAINER_STOP_TARGET!"=="auto" set "CB_CONTAINER_STOP_TARGET=!CB_PROJECT_NAME!"
	if "!CB_CONTAINER_SCAN_TARGET!"=="auto" set "CB_CONTAINER_SCAN_TARGET=!CB_PROJECT_NAME!"
	if "!CB_CONTAINER_DELETE_TARGET!"=="auto" set "CB_CONTAINER_DELETE_TARGET=!CB_PROJECT_NAME!"
)
:: resolve --it and --log standalone (not combined with --start)
if "!CB_CONTAINER_START_IMAGE!"=="auto" if "!CB_CONTAINER_ID!"=="auto" (
	if not defined CB_PROJECT_NAME call :RESOLVE_PROJECT_NAME
	if defined CB_PROJECT_NAME set "CB_CONTAINER_ID=!CB_PROJECT_NAME!"
)
if not defined CB_CONTAINER_START_IMAGE if "!CB_CONTAINER_ID!"=="auto" (
	if not defined CB_PROJECT_NAME call :RESOLVE_PROJECT_NAME
	if defined CB_PROJECT_NAME set "CB_CONTAINER_ID=!CB_PROJECT_NAME!"
)
if not defined CB_CONTAINER_START_IMAGE if "!CB_CONTAINER_LOG_TARGET!"=="auto" (
	if not defined CB_PROJECT_NAME call :RESOLVE_PROJECT_NAME
	if defined CB_PROJECT_NAME set "CB_CONTAINER_LOG_TARGET=!CB_PROJECT_NAME!"
)

:: detect container runtime (not needed in registry-only mode)
set "CB_CONTAINER_RUNTIME="
if not defined CB_REGISTRY_URL (
	where nerdctl >nul 2>nul && call nerdctl info >nul 2>nul && set "CB_CONTAINER_RUNTIME=nerdctl"
	if not defined CB_CONTAINER_RUNTIME where docker >nul 2>nul && call docker info >nul 2>nul && set "CB_CONTAINER_RUNTIME=docker"
	if not defined CB_CONTAINER_RUNTIME (
		echo %CB_LINE%
		echo %CB_LINEHEADER%Neither nerdctl nor docker found in PATH.
		echo %CB_LINE%
		endlocal & exit /b 1
	)
)

:: ensure temp directory is available

:: clean cache (can be combined with other actions)
if /I not "!CB_CONTAINER_CLEAN!"=="true" goto SKIP_CLEAN
rem check if clean is the only action - if so force verbose and exit after
set "hasOtherAction=false"
if defined CB_CONTAINER_DELETE_TARGET set "hasOtherAction=true"
if /I "!CB_CONTAINER_LIST!"=="true" set "hasOtherAction=true"
if defined CB_CONTAINER_ID set "hasOtherAction=true"
if defined CB_CONTAINER_LOG_TARGET set "hasOtherAction=true"
if defined CB_CONTAINER_STOP_TARGET set "hasOtherAction=true"
if defined CB_CONTAINER_START_IMAGE set "hasOtherAction=true"
if defined CB_CONTAINER_SCAN_TARGET set "hasOtherAction=true"
if /I "!hasOtherAction!"=="false" set "CB_CONTAINER_VERBOSE=true"
if not exist "!CB_CONTAINER_TEMP!" goto SKIP_CLEAN_EMPTY
set /a cleanCount=0
for /f %%f in ('dir /b /a-d "!CB_CONTAINER_TEMP!" 2^>nul') do set /a cleanCount+=1
rd /s /q "!CB_CONTAINER_TEMP!" 2>nul
mkdir "!CB_CONTAINER_TEMP!" >nul 2>nul
if /I "!CB_CONTAINER_VERBOSE!"=="true" echo %CB_LINEHEADER%Cache cleaned ^(!cleanCount! file^(s^) removed^).
goto SKIP_CLEAN_PRUNE
:SKIP_CLEAN_EMPTY
if /I "!CB_CONTAINER_VERBOSE!"=="true" echo %CB_LINEHEADER%No cache to clean.
:SKIP_CLEAN_PRUNE
rem prune dangling images
set "CB_PRUNE_TMPFILE=!CB_CONTAINER_TEMP!\cb-prune-%RANDOM%%RANDOM%.tmp"
!CB_CONTAINER_RUNTIME! image prune -f >"!CB_PRUNE_TMPFILE!" 2>nul
if /I "!CB_CONTAINER_VERBOSE!"=="true" (
	set "reclaimedLine="
	for /f "usebackq tokens=*" %%a in ("!CB_PRUNE_TMPFILE!") do set "reclaimedLine=%%a"
	if defined reclaimedLine (
		echo %CB_LINEHEADER%!reclaimedLine!
	) else (
		echo %CB_LINEHEADER%Dangling images pruned.
	)
)
del /f /q "!CB_PRUNE_TMPFILE!" 2>nul
if /I "!hasOtherAction!"=="false" (endlocal & exit /b 0)
:SKIP_CLEAN

:: delete image
if not defined CB_CONTAINER_DELETE_TARGET goto SKIP_DELETE
call :DELETE_IMAGE
endlocal & exit /b %ERRORLEVEL%
:SKIP_DELETE

:: list mode (filter implies --all; skip if scan-all is active)
if /I not "%CB_CONTAINER_LIST%"=="true" goto SKIP_LIST
if defined CB_CONTAINER_SCAN_TARGET goto SKIP_LIST
if not defined CB_REGISTRY_URL goto SKIP_REMOTE_LIST
call :LIST_REMOTE_IMAGES
endlocal & exit /b %ERRORLEVEL%
:SKIP_REMOTE_LIST
if defined CB_CONTAINER_LIST_FILTER set "CB_CONTAINER_ALL=true"
call :LIST_IMAGES
endlocal & exit /b 0
:SKIP_LIST

:: connect to running container (standalone --id with a container id)
if not defined CB_CONTAINER_ID goto SKIP_CONNECT
if /I "!CB_CONTAINER_ID!"=="auto" goto SKIP_CONNECT
call :CONNECT_TO_CONTAINER
endlocal & exit /b %ERRORLEVEL%
:SKIP_CONNECT

:: scan image with trivy
if not defined CB_CONTAINER_SCAN_TARGET goto SKIP_SCAN
if not defined CB_REGISTRY_URL goto SKIP_REMOTE_SCAN
call :SCAN_REMOTE_IMAGES
endlocal & exit /b %ERRORLEVEL%
:SKIP_REMOTE_SCAN
if /I not "!CB_CONTAINER_ALL!"=="true" goto SKIP_SCAN_ALL
call :SCAN_ALL_IMAGES
endlocal & exit /b %ERRORLEVEL%
:SKIP_SCAN_ALL
call :SCAN_CONTAINER
endlocal & exit /b %ERRORLEVEL%
:SKIP_SCAN

:: show/tail logs (standalone, not combined with --start)
if not defined CB_CONTAINER_LOG_TARGET goto SKIP_LOG
if /I "!CB_CONTAINER_LOG_TARGET!"=="auto" goto SKIP_LOG
call :SHOW_LOGS
endlocal & exit /b %ERRORLEVEL%
:SKIP_LOG

:: stop a container
if not defined CB_CONTAINER_STOP_TARGET goto SKIP_STOP
call :STOP_CONTAINER
endlocal & exit /b %ERRORLEVEL%
:SKIP_STOP

:: build env args
set "ENV_ARGS="
if defined CB_CONTAINER_ENV call :BUILD_ENV_ARGS

:: start a container from an existing image -resolve tag if not specified
if not defined CB_CONTAINER_START_IMAGE goto SKIP_START
call :RESOLVE_IMAGE
if not defined CB_CONTAINER_RESOLVED_IMAGE (
	set "pullImage=!CB_CONTAINER_START_IMAGE!"
	set "pullCheckColon=!pullImage::=!"
	if "!pullCheckColon!"=="!pullImage!" set "pullImage=!pullImage!:latest"
	echo %CB_LINEHEADER%Image '!CB_CONTAINER_START_IMAGE!' not found locally, pulling !pullImage!...
	!CB_CONTAINER_RUNTIME! pull !pullImage! >nul 2>nul
	if not errorlevel 1 set "CB_CONTAINER_RESOLVED_IMAGE=!pullImage!"
)
if not defined CB_CONTAINER_RESOLVED_IMAGE (
	echo %CB_LINEHEADER%Image '!CB_CONTAINER_START_IMAGE!' not found.
	endlocal & exit /b 1
)
set "CB_CONTAINER_START_IMAGE=!CB_CONTAINER_RESOLVED_IMAGE!"
if /I "%CB_CONTAINER_VERBOSE%"=="true" echo %CB_LINEHEADER%Resolved image: !CB_CONTAINER_START_IMAGE!
set "STARTED_CID="
call :START_CONTAINER
if errorlevel 1 (endlocal & exit /b 1)
if not defined STARTED_CID goto SKIP_START_POST
:: if --id was specified, attach to the started container
if /I not "!CB_CONTAINER_ID!"=="auto" goto SKIP_START_ATTACH
set "CB_CONTAINER_ID=!STARTED_CID!"
call :CONNECT_TO_CONTAINER
endlocal & exit /b %ERRORLEVEL%
:SKIP_START_ATTACH
:: if --log or -t/--tail was specified, show/tail logs
if /I "!CB_CONTAINER_LOG_TARGET!"=="auto" goto START_SHOW_LOGS
if /I "!CB_CONTAINER_TAIL!"=="true" goto START_SHOW_LOGS
goto SKIP_START_LOGS
:START_SHOW_LOGS
set "CB_CONTAINER_LOG_TARGET=!CB_CONTAINER_START_IMAGE!"
call :SHOW_LOGS
endlocal & exit /b %ERRORLEVEL%
:SKIP_START_LOGS
:SKIP_START_POST
endlocal & exit /b 0
:SKIP_START

:: auto-detect Dockerfile in current directory
if exist "Dockerfile" (call :BUILD_AND_RUN "Dockerfile" & endlocal & exit /b !ERRORLEVEL!)
if exist "dockerfile" (call :BUILD_AND_RUN "dockerfile" & endlocal & exit /b !ERRORLEVEL!)
if exist "Containerfile" (call :BUILD_AND_RUN "Containerfile" & endlocal & exit /b !ERRORLEVEL!)

:: no specific action - show the image list as default (auto-filter by project name)
if not defined CB_CONTAINER_LIST_FILTER if defined CB_PROJECT_NAME set "CB_CONTAINER_LIST_FILTER=!CB_PROJECT_NAME!"
if defined CB_CONTAINER_LIST_FILTER set "CB_CONTAINER_ALL=true"
call :LIST_IMAGES
endlocal & exit /b 0


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:PRINT_USAGE
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
echo %PN% - container manager v%CB_CONTAINER_VERSION%
echo usage: %PN% [OPTION] [image]
echo\
echo Overview of the available OPTIONs:
echo  -h, --help                  Show this help message.
echo  -v, --version               Print the version information.
echo  -l, --list [filter]         List images with running containers. Optionally
echo                              filter by image name prefix.
echo  -a, --all                   Show all images (default: running only).
echo  -w, --wide                  Show wider columns for installed/fixed versions
echo                              in scan output.
echo  -f, --force                 Force scan, ignore cached results.
echo      --csv                   Output as CSV (semicolon-separated). For single
echo                              image scan: CVE-level rows. For --list/-l,
echo                              --scan -a or --scan img1,img2: summary rows.
echo                              Includes the release SBOM findings, see --scan.
echo      --json                  Output as JSON: the rows of --csv as an array of
echo                              objects, keyed by the CSV column names.
echo      --verbose               Verbose output.
echo  -i, --it [name^|id]          Connect to a running container. If not running,
echo                              starts it interactively. Supports distro aliases.
echo  -s, --shell ^<shell^>         Shell to use when connecting (default: /bin/sh).
echo  -e, --entrypoint ^<entry^>    Override entrypoint when starting a container.
echo  -p, --port ^<port^>           Publish port. Single port maps to same host port
echo                              (e.g. -p 8080 -^> 8080:8080). With colon, taken as-is
echo                              (e.g. -p 8081:8082). Multiple ports: -p 8080 -p 9090.
echo      --env ^<vars^>            Set environment variables (comma-separated).
echo                              Example: --env MY_VAR="val1",OTHER="val2"
echo      --start ^<name^|id^>       Start a container detached by name or id, e.g.
echo                              --start my-app or --start my-app:1.0.0.
echo      --stop ^<name^|id^>        Stop a running container by name, image name, or id.
echo      --log ^<name^|id^> [n]     Show logs of a container. Optionally limit output:
echo                              10 = first 10 lines, 5-10 = lines 5 to 10,
echo                              5- = from line 5 to end.
echo  -t, --tail                  Tail (follow) mode, used with -l/--log.
echo      --scan ^<name^|id^>        Scan an image with trivy. Comma-separated for multiple.
echo                              If an image of common-gradle-build has a release SBOM,
echo                              the SBOM is scanned as well (table, --csv, --json);
echo                              a finding of both is listed once.
echo                              With -a or img1,img2 the tag is marked [img+sbom].
echo                              CB_CONTAINER_SBOM_MODE: merge (default), replace (SBOM
echo                              instead of image, marked [sbom]) or off. The release
echo                              path can be set via CB_CONTAINER_RELEASE_PATH.
echo      --registry ^<url^>        Use a remote Docker Registry v2 instead of the local
echo                              runtime. Combines with --list or --scan. Can also be
echo                              set via CB_REGISTRY_URL env var. Requires
echo                              CB_REGISTRY_USER and CB_REGISTRY_PASSWORD env vars.
echo      --clean                 Clean the scan cache and dangling images.
echo      --delete ^<name^|id^>      Delete an image by name or id.
echo\
echo The [image] can be given as a name without tag. The script resolves
echo the best match: prefers :latest, otherwise the newest available tag.
echo\
echo When called without arguments in a directory containing a Dockerfile,
echo the script builds and starts the container from that Dockerfile.
echo\
echo Special files:
echo  .cb-container               First line is read as default parameters, e.g.
echo                              --env KEY="val" -p 8080
echo\
echo Examples:
echo   Build and run from current directory:
echo   %PN%
echo\
echo   Start my-app (:latest or newest tag):
echo   %PN% my-app
echo\
echo   List all images and running containers:
echo   %PN% --list
echo   %PN% -l alpine
echo   %PN% -l al
echo\
echo   Connect to container (starts interactively if not running):
echo   %PN% -i ubuntu
echo   %PN% -i my-app
echo   %PN% -i abc123
echo   %PN% -i kali -s /bin/bash
echo\
echo   Start container:
echo   %PN% --start my-app
echo   %PN% --start my-app:1.0.0
echo   %PN% --start my-app -i
echo   %PN% --start my-app -t
echo   %PN% --start my-app -l 5
echo\
echo   Inside a project (auto-detect image from settings.gradle):
echo   %PN% --start --log
echo   %PN% --env SUBPATH=ooo --start --log
echo\
echo   Stop container:
echo   %PN% --stop my-app
echo   %PN% --stop abc123
echo\
echo   Show logs:
echo   %PN% -l my-app
echo   %PN% -l my-app 10
echo   %PN% -l my-app 5-10
echo   %PN% -l my-app 5-
echo   %PN% -l my-app -t
echo   %PN% -l my-app 10- -t
echo\
echo   Scan image with trivy:
echo   %PN% --scan my-app
echo\
echo   Remote registry (Docker Registry v2):
echo   set CB_REGISTRY_USER=user ^& set CB_REGISTRY_PASSWORD=pass ^& %PN% --list myapp --registry https://reg.example.com
echo   set CB_REGISTRY_USER=user ^& set CB_REGISTRY_PASSWORD=pass ^& %PN% --scan myapp:1.0 --registry https://reg.example.com
echo\
echo   Override entrypoint, port, env:
echo   %PN% -e /bin/bash
echo   %PN% -p 8080
echo   %PN% -p 8081:8082
echo   %PN% --env KEY="val",K2="v2"
echo\
goto :eof


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:PRINT_VERSION
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
echo %CB_LINE%
echo toolarium cb-container %CB_CONTAINER_VERSION%
echo %CB_LINE%
goto :eof


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:_INFO -normalize a single port value and append to CB_CONTAINER_PORT_ARGS
rem "8080"      -> -p 8080:8080
rem "8081:8082" -> -p 8081:8082
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:PARSE_PORT
set "portVal=%~1"
echo %portVal% | findstr /C:":" >nul 2>nul
if errorlevel 1 (
	set "CB_CONTAINER_PORT_ARGS=!CB_CONTAINER_PORT_ARGS! -p %portVal%:%portVal%"
) else (
	set "CB_CONTAINER_PORT_ARGS=!CB_CONTAINER_PORT_ARGS! -p %portVal%"
)
goto :eof


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:_INFO -parse comma-separated env vars into -e flags
rem Input:  CB_CONTAINER_ENV = "KEY1=val1,KEY2=val2"
rem Result: ENV_ARGS = -e KEY1=val1 -e KEY2=val2
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:BUILD_ENV_ARGS
set "ENV_ARGS="
set "envInput=!CB_CONTAINER_ENV!"
:BUILD_ENV_LOOP
if not defined envInput goto :eof
rem split on first comma
for /f "tokens=1,* delims=," %%a in ("!envInput!") do (
	set "entry=%%a"
	set "envInput=%%b"
)
rem trim whitespace
call :TRIM entry
if defined entry set "ENV_ARGS=!ENV_ARGS! -e !entry!"
if defined envInput goto BUILD_ENV_LOOP
goto :eof


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:_INFO -list all images with their running containers
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:LIST_IMAGES
if /I "%CB_CONTAINER_VERBOSE%"=="true" echo %CB_LINEHEADER%Images and running containers [%CB_CONTAINER_RUNTIME%]

rem collect data into temp files to avoid Go template syntax in for/f
set "CB_CONTAINER_TMPFILE=!CB_CONTAINER_TEMP!\cb-container-%RANDOM%%RANDOM%.tmp"
set "CB_IMAGES_TMPFILE=!CB_CONTAINER_TEMP!\cb-images-%RANDOM%%RANDOM%.tmp"
%CB_CONTAINER_RUNTIME% ps --format "!CB_FMT_PS!" >"!CB_CONTAINER_TMPFILE!" 2>nul
set "CB_IMAGES_UNSORTED=!CB_CONTAINER_TEMP!\cb-images-unsorted-%RANDOM%%RANDOM%.tmp"
%CB_CONTAINER_RUNTIME% images --format "!CB_FMT_IMG!" >"!CB_IMAGES_UNSORTED!" 2>nul
powershell -NoProfile -Command "Get-Content '!CB_IMAGES_UNSORTED!' | Sort-Object { ($_ -split '\|')[1] + ':' + ($_ -split '\|')[2] }" > "!CB_IMAGES_TMPFILE!"
del /f /q "!CB_IMAGES_UNSORTED!" 2>nul

rem apply list filter (prefix match on repository name)
if defined CB_CONTAINER_LIST_FILTER (
	set "CB_IMAGES_FILTERED=!CB_CONTAINER_TEMP!\cb-images-filtered-%RANDOM%%RANDOM%.tmp"
	powershell -NoProfile -Command "$f='!CB_CONTAINER_LIST_FILTER!'; Get-Content '!CB_IMAGES_TMPFILE!' | Where-Object { $s=$_ -split '\|'; $s[0] -like \"$f*\" -or $s[1] -like \"$f*\" }" > "!CB_IMAGES_FILTERED!"
	del /f /q "!CB_IMAGES_TMPFILE!" 2>nul
	set "CB_IMAGES_TMPFILE=!CB_IMAGES_FILTERED!"
)

rem count images
set /a imgCount=0
for /f "usebackq tokens=*" %%a in ("!CB_IMAGES_TMPFILE!") do set /a imgCount+=1

rem print header with count right-aligned
if /I "!CB_CONTAINER_CSV!"=="true" (
	echo IMAGE ID;CONTAINER ID;CREATED;STARTED;SIZE;TAG
	goto LIST_HEADER_DONE
)
echo %CB_LINE%
set "headerLeft=IMAGE ID      CONTAINER ID  CREATED           STARTED           SIZE     TAG"
rem build timestamp via wmic for locale-independent format
for /f "tokens=*" %%t in ('powershell -NoProfile -Command "Get-Date -Format \"yyyy-MM-dd HH:mm:ss\"" 2^>nul') do set "cbNow=%%t"
if not defined cbNow set "cbNow=%DATE% %TIME:~0,8%"
set "headerRight=!cbNow! - !imgCount! image(s)"
rem pad to CB_LINE length (120 chars)
set "headerPad=                                                                                                                        "
set "headerFull=!headerLeft!!headerPad!"
set "headerFull=!headerFull:~0,120!"
rem calculate right-align position
call :STRLEN headerRight headerRightLen
set /a headerTrim=120 - !headerRightLen!
call set "headerFull=%%headerFull:~0,!headerTrim!%%"
set "headerFull=!headerFull!!headerRight!"
echo !headerFull!
echo %CB_LINE%
:LIST_HEADER_DONE

if !imgCount! EQU 0 (
	if /I not "!CB_CONTAINER_CSV!"=="true" echo %CB_LINEHEADER%No images found.
	del /f /q "!CB_CONTAINER_TMPFILE!" 2>nul
	del /f /q "!CB_IMAGES_TMPFILE!" 2>nul
	goto :eof
)

rem iterate over all images
for /f "usebackq tokens=1,2,3,4,5 delims=|" %%a in ("!CB_IMAGES_TMPFILE!") do (
	set "imageId=%%a"
	set "repo=%%b"
	set "tag=%%c"
	set "imgSize=%%d"
	set "imgCreated=%%e"

	if "!repo!"=="^<none^>" (
		set "repoTag=^<none^>"
	) else (
		set "repoTag=!repo!:!tag!"
	)

	set "shortId=!imageId:~0,12!"

	rem look for matching containers
	set "foundContainer=false"
	set "firstMatch=true"
	for /f "usebackq tokens=1,2,3 delims=|" %%x in ("!CB_CONTAINER_TMPFILE!") do (
		set "cid=%%x"
		set "cimage=%%y"
		set "cstatus=%%z"
		if "!cimage!"=="!repoTag!" (
			call :PRINT_IMAGE_LINE "!shortId!" "!cid!" "!imgCreated!" "!cstatus!" "!imgSize!" "!repoTag!" "!firstMatch!"
			set "foundContainer=true"
			set "firstMatch=false"
		) else if "!cimage!"=="!repo!" (
			call :PRINT_IMAGE_LINE "!shortId!" "!cid!" "!imgCreated!" "!cstatus!" "!imgSize!" "!repoTag!" "!firstMatch!"
			set "foundContainer=true"
			set "firstMatch=false"
		) else if "!cimage!"=="!imageId!" (
			call :PRINT_IMAGE_LINE "!shortId!" "!cid!" "!imgCreated!" "!cstatus!" "!imgSize!" "!repoTag!" "!firstMatch!"
			set "foundContainer=true"
			set "firstMatch=false"
		)
	)

	if "!foundContainer!"=="false" if /I "!CB_CONTAINER_ALL!"=="true" (
		call :PRINT_IMAGE_LINE "!shortId!" "-" "!imgCreated!" "-" "!imgSize!" "!repoTag!" "true"
	)
)

rem verbose summary (count from already-fetched CB_CONTAINER_TMPFILE to avoid a second runtime call)
if /I "!CB_CONTAINER_VERBOSE!"=="true" (
	set /a runCount=0
	for /f "usebackq tokens=*" %%a in ("!CB_CONTAINER_TMPFILE!") do set /a runCount+=1
	echo %CB_LINE%
	echo %CB_LINEHEADER%!imgCount! image^(s^), !runCount! running.
)
del /f /q "!CB_CONTAINER_TMPFILE!" 2>nul
del /f /q "!CB_IMAGES_TMPFILE!" 2>nul
goto :eof


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:_INFO -print a formatted image/container line
rem %~1=shortId %~2=containerId %~3=created %~4=started %~5=size %~6=repoTag %~7=firstMatch
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:PRINT_IMAGE_LINE
set "isFirst=%~7"
if /I "!CB_CONTAINER_CSV!"=="true" (
	if /I not "!isFirst!"=="false" echo %~1;%~2;%~3;%~4;%~5;%~6
	goto :eof
)
if /I "!isFirst!"=="false" (
	set "col1=              "
	set "col2=              "
	set "col3=                  "
	set "col4=                  "
	set "col5=         "
) else (
	set "col1=%~1              "
	set "col1=!col1:~0,14!"
	set "col2=%~2              "
	set "col2=!col2:~0,14!"
	rem truncate created timestamp to YYYY-MM-DD HH:MM
	set "col3=%~3"
	if not "!col3!"=="-" set "col3=!col3:~0,16!"
	set "col3=!col3!                  "
	set "col3=!col3:~0,18!"
	rem truncate started timestamp to YYYY-MM-DD HH:MM
	set "col4=%~4"
	if not "!col4!"=="-" set "col4=!col4:~0,16!"
	set "col4=!col4!                  "
	set "col4=!col4:~0,18!"
	set "col5=%~5         "
	set "col5=!col5:~0,9!"
)
echo !col1!!col2!!col3!!col4!!col5!%~6
goto :eof


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:_INFO -print a formatted scan result line (CRIT/HIGH/MED/LOW columns, no STARTED)
rem %~1=shortId %~2=containerId %~3=created %~4=crit %~5=high %~6=med %~7=low %~8=repoTag %~9=firstMatch
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:PRINT_SCAN_LINE
set "isFirst=%~9"
if /I "!CB_CONTAINER_CSV!"=="true" (
	if /I not "!isFirst!"=="false" echo %~1;%~2;%~3;%~4;%~5;%~6;%~7;%~8
	goto :eof
)
if /I "!isFirst!"=="false" (
	set "sc1=              "
	set "sc2=              "
	set "sc3=                  "
	set "sc4=     "
	set "sc5=     "
	set "sc6=     "
	set "sc7=     "
) else (
	set "sc1=%~1              "
	set "sc1=!sc1:~0,14!"
	set "sc2=%~2              "
	set "sc2=!sc2:~0,14!"
	set "sc3=%~3"
	if not "!sc3!"=="-" set "sc3=!sc3:~0,16!"
	set "sc3=!sc3!                  "
	set "sc3=!sc3:~0,18!"
	set "sc4=%~4     "
	set "sc4=!sc4:~0,5!"
	set "sc5=%~5     "
	set "sc5=!sc5:~0,5!"
	set "sc6=%~6     "
	set "sc6=!sc6:~0,5!"
	set "sc7=%~7     "
	set "sc7=!sc7:~0,5!"
)
echo !sc1!!sc2!!sc3!!sc4!!sc5!!sc6!!sc7!%~8
goto :eof


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:_INFO -get string length
rem %~1 = variable name, %~2 = output variable for length
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:STRLEN
set "strlenVal=!%~1!"
set /a %~2=0
:STRLEN_LOOP
if "!strlenVal!"=="" goto :eof
set "strlenVal=!strlenVal:~1!"
set /a %~2+=1
goto STRLEN_LOOP


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:_INFO -exec into a running container
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:CONNECT_TO_CONTAINER
rem verify container is running - try direct ID first
set "containerRunning="
set "CB_FIND_TMPFILE=!CB_CONTAINER_TEMP!\cb-find-%RANDOM%%RANDOM%.tmp"
!CB_CONTAINER_RUNTIME! ps -q --filter "id=!CB_CONTAINER_ID!" >"!CB_FIND_TMPFILE!" 2>nul
for /f "usebackq tokens=*" %%a in ("!CB_FIND_TMPFILE!") do set "containerRunning=%%a"
del /f /q "!CB_FIND_TMPFILE!" 2>nul
if defined containerRunning goto CONNECT_EXEC
rem try resolving by name or image ID
set "findInput=!CB_CONTAINER_ID!"
call :FIND_RUNNING_CONTAINER
if defined FOUND_CID (
	set "CB_CONTAINER_ID=!FOUND_CID!"
	set "containerRunning=!FOUND_CID!"
	set "shortFoundId=!FOUND_CID:~0,12!"
	if defined FOUND_IMAGE echo %CB_LINEHEADER%Resolved '!findInput!' to container !shortFoundId! ^(!FOUND_IMAGE!^).
	goto CONNECT_EXEC
)
rem try to resolve as image and run interactively
rem map distro aliases
set "connectInput=!CB_CONTAINER_ID!"
if /I "!connectInput!"=="arch" set "connectInput=archlinux"
if /I "!connectInput!"=="debian" set "connectInput=library/debian"
if /I "!connectInput!"=="kali" set "connectInput=kalilinux/kali-rolling"
set "CB_CONTAINER_START_IMAGE=!connectInput!"
call :RESOLVE_IMAGE
if not defined CB_CONTAINER_RESOLVED_IMAGE (
	set "pullImage=!connectInput!"
	set "pullCheckColon=!pullImage::=!"
	if "!pullCheckColon!"=="!pullImage!" set "pullImage=!pullImage!:latest"
	echo %CB_LINEHEADER%Image '!CB_CONTAINER_ID!' not found locally, pulling !pullImage!...
	!CB_CONTAINER_RUNTIME! pull !pullImage! >nul 2>nul
	if not errorlevel 1 set "CB_CONTAINER_RESOLVED_IMAGE=!pullImage!"
)
if not defined CB_CONTAINER_RESOLVED_IMAGE (
	echo %CB_LINEHEADER%Container or image '!CB_CONTAINER_ID!' not found.
	exit /b 1
)
set "CB_CONTAINER_RUN_IMAGE=!CB_CONTAINER_RESOLVED_IMAGE!"
call :RUN_CONTAINER
exit /b !ERRORLEVEL!
:CONNECT_EXEC
echo %CB_LINEHEADER%Connecting to container !CB_CONTAINER_ID! with !CB_CONTAINER_SHELL!...
!CB_CONTAINER_RUNTIME! exec -it !CB_CONTAINER_ID! !CB_CONTAINER_SHELL!
exit /b !ERRORLEVEL!


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:_INFO -build image from Dockerfile and run it
rem %~1 = dockerfile
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:BUILD_AND_RUN
set "dockerfile=%~1"

rem derive project name from current directory
set "projectName="
for %%i in ("%CD%") do set "projectName=%%~ni"
rem lowercase the project name
for %%a in (a b c d e f g h i j k l m n o p q r s t u v w x y z) do set "projectName=!projectName:%%a=%%a!"

echo %CB_LINEHEADER%Building container image '%projectName%' from %dockerfile%...
%CB_CONTAINER_RUNTIME% build -t %projectName% -f "%dockerfile%" .
if errorlevel 1 exit /b 1

set "runArgs=-it --name %projectName% --rm%CB_CONTAINER_PORT_ARGS%%ENV_ARGS%"
if defined CB_CONTAINER_ENTRYPOINT (
	set "runArgs=!runArgs! --entrypoint %CB_CONTAINER_ENTRYPOINT%"
	echo %CB_LINEHEADER%Starting container '%projectName%' with entrypoint '%CB_CONTAINER_ENTRYPOINT%'...
) else (
	echo %CB_LINEHEADER%Starting container '%projectName%'...
)
if /I "!CB_CONTAINER_VERBOSE!"=="true" echo %CB_LINEHEADER%Execute: %CB_CONTAINER_RUNTIME% run !runArgs! %projectName%
%CB_CONTAINER_RUNTIME% run !runArgs! %projectName%
exit /b %ERRORLEVEL%


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:_INFO -resolve image name to best matching tag
rem Input:  CB_CONTAINER_START_IMAGE (may lack a tag)
rem Output: CB_CONTAINER_RESOLVED_IMAGE (with tag, or empty if not found)
rem Priority: :latest first, then newest available tag
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:RESOLVE_IMAGE
set "CB_CONTAINER_RESOLVED_IMAGE="
set "resolveInput=!CB_CONTAINER_START_IMAGE!"

rem if input already contains a colon (has tag), return as-is
set "resolveCheck=!resolveInput::=!"
if not "!resolveCheck!"=="!resolveInput!" (
	set "CB_CONTAINER_RESOLVED_IMAGE=!resolveInput!"
	goto :eof
)

rem write image list to temp file to avoid Go template in for/f
set "CB_RESOLVE_TMPFILE=!CB_CONTAINER_TEMP!\cb-resolve-%RANDOM%%RANDOM%.tmp"
%CB_CONTAINER_RUNTIME% images --format "!CB_FMT_REPO_TAG!" >"!CB_RESOLVE_TMPFILE!" 2>nul

rem check for :latest first
set "CB_RESOLVE_MATCH_TMPFILE=!CB_CONTAINER_TEMP!\cb-resolve-match-%RANDOM%%RANDOM%.tmp"
findstr /B /C:"!resolveInput!:latest" "!CB_RESOLVE_TMPFILE!" >"!CB_RESOLVE_MATCH_TMPFILE!" 2>nul
for /f "usebackq tokens=*" %%a in ("!CB_RESOLVE_MATCH_TMPFILE!") do (
	if not defined CB_CONTAINER_RESOLVED_IMAGE set "CB_CONTAINER_RESOLVED_IMAGE=%%a"
)
del /f /q "!CB_RESOLVE_MATCH_TMPFILE!" 2>nul
if defined CB_CONTAINER_RESOLVED_IMAGE (del /f /q "!CB_RESOLVE_TMPFILE!" 2>nul & goto :eof)

rem fall back to first matching tag (newest image)
findstr /B /C:"!resolveInput!:" "!CB_RESOLVE_TMPFILE!" >"!CB_RESOLVE_MATCH_TMPFILE!" 2>nul
for /f "usebackq tokens=*" %%a in ("!CB_RESOLVE_MATCH_TMPFILE!") do (
	if not defined CB_CONTAINER_RESOLVED_IMAGE set "CB_CONTAINER_RESOLVED_IMAGE=%%a"
)
del /f /q "!CB_RESOLVE_MATCH_TMPFILE!" 2>nul
del /f /q "!CB_RESOLVE_TMPFILE!" 2>nul
if defined CB_CONTAINER_RESOLVED_IMAGE goto :eof

rem try as image ID (full or short) -input must be a prefix of the ID
call :STRLEN resolveInput resolveInputLen
rem image IDs from docker/nerdctl are typically 12 chars; input must not be longer
set "CB_RESOLVE_ID_TMPFILE=!CB_CONTAINER_TEMP!\cb-resolve-id-%RANDOM%%RANDOM%.tmp"
%CB_CONTAINER_RUNTIME% images --format "!CB_FMT_ID_REPO_TAG!" >"!CB_RESOLVE_ID_TMPFILE!" 2>nul
for /f "usebackq tokens=1,2 delims=|" %%a in ("!CB_RESOLVE_ID_TMPFILE!") do (
	if not defined CB_CONTAINER_RESOLVED_IMAGE (
		set "imgIdPrefix=%%a"
		set "imgIdPrefix=!imgIdPrefix:~0,%resolveInputLen%!"
		if "!imgIdPrefix!"=="!resolveInput!" (
			set "CB_CONTAINER_RESOLVED_IMAGE=%%b"
			if "%%b"=="^<none^>:^<none^>" set "CB_CONTAINER_RESOLVED_IMAGE=!resolveInput!"
		)
	)
)
del /f /q "!CB_RESOLVE_ID_TMPFILE!" 2>nul
goto :eof


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:_INFO -start a container from an existing image
rem Checks if a container from that image is already running.
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:RUN_CONTAINER
rem check if already running - connect to it
set "existingCid="
set "CB_PS_TMPFILE=!CB_CONTAINER_TEMP!\cb-ps-%RANDOM%%RANDOM%.tmp"
%CB_CONTAINER_RUNTIME% ps --format "!CB_FMT_ID_IMG!" >"!CB_PS_TMPFILE!" 2>nul
for /f "usebackq tokens=1,2 delims=|" %%a in ("!CB_PS_TMPFILE!") do (
	if "%%b"=="!CB_CONTAINER_RUN_IMAGE!" if not defined existingCid set "existingCid=%%a"
)
del /f /q "!CB_PS_TMPFILE!" 2>nul
if not defined existingCid goto RUN_NEW_CONTAINER
echo %CB_LINEHEADER%Container from '!CB_CONTAINER_RUN_IMAGE!' is already running ^(id: !existingCid!^).
echo %CB_LINEHEADER%Connecting...
!CB_CONTAINER_RUNTIME! exec -it !existingCid! !CB_CONTAINER_SHELL!
exit /b !ERRORLEVEL!
:RUN_NEW_CONTAINER
rem remove any stopped container with the same name
set "containerName=!CB_CONTAINER_RUN_IMAGE!"
set "containerName=!containerName:/=-!"
set "containerName=!containerName::=-!"
set "containerName=!containerName:@=-!"
!CB_CONTAINER_RUNTIME! rm -f !containerName! >nul 2>nul
set "runArgs=-it --name !containerName! --rm%CB_CONTAINER_PORT_ARGS%%ENV_ARGS%"
if defined CB_CONTAINER_ENTRYPOINT (
	set "runArgs=!runArgs! --entrypoint !CB_CONTAINER_ENTRYPOINT!"
	echo %CB_LINEHEADER%Running container from '!CB_CONTAINER_RUN_IMAGE!' with entrypoint '!CB_CONTAINER_ENTRYPOINT!'...
) else (
	echo %CB_LINEHEADER%Running container from '!CB_CONTAINER_RUN_IMAGE!'...
)
if /I "!CB_CONTAINER_VERBOSE!"=="true" echo %CB_LINEHEADER%Execute: !CB_CONTAINER_RUNTIME! run !runArgs! !CB_CONTAINER_RUN_IMAGE! !CB_CONTAINER_SHELL!
!CB_CONTAINER_RUNTIME! run !runArgs! !CB_CONTAINER_RUN_IMAGE! !CB_CONTAINER_SHELL!
exit /b !ERRORLEVEL!


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:: start a container from an existing image
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:START_CONTAINER
rem check if a container from this image is already running (match by full name, repo, or image ID)
set "existingCid="
set "startRepo=!CB_CONTAINER_START_IMAGE!"
for /f "tokens=1 delims=:" %%r in ("!startRepo!") do set "startRepo=%%r"
set "startImageId="
set "CB_PS_TMPFILE=!CB_CONTAINER_TEMP!\cb-ps-%RANDOM%%RANDOM%.tmp"
set "CB_PS_ID_TMPFILE=!CB_CONTAINER_TEMP!\cb-ps-id-%RANDOM%%RANDOM%.tmp"
%CB_CONTAINER_RUNTIME% ps --format "!CB_FMT_ID_IMG!" >"!CB_PS_TMPFILE!" 2>nul
%CB_CONTAINER_RUNTIME% images --format "!CB_FMT_SCAN_ID!" --filter "reference=!CB_CONTAINER_START_IMAGE!" >"!CB_PS_ID_TMPFILE!" 2>nul
for /f "usebackq tokens=*" %%a in ("!CB_PS_ID_TMPFILE!") do if not defined startImageId set "startImageId=%%a"
del /f /q "!CB_PS_ID_TMPFILE!" 2>nul
for /f "usebackq tokens=1,2 delims=|" %%a in ("!CB_PS_TMPFILE!") do (
	if not defined existingCid (
		if "%%b"=="!CB_CONTAINER_START_IMAGE!" set "existingCid=%%a"
		if "%%b"=="!startRepo!" set "existingCid=%%a"
		if defined startImageId if "%%b"=="!startImageId!" set "existingCid=%%a"
	)
)
del /f /q "!CB_PS_TMPFILE!" 2>nul
if not defined existingCid goto START_NEW_CONTAINER
echo %CB_LINEHEADER%Container from '!CB_CONTAINER_START_IMAGE!' is already running ^(id: !existingCid!^).
if defined CB_CONTAINER_ENV echo %CB_LINEHEADER%Note: --env has no effect on a running container. Stop it first to apply new environment variables.
set "STARTED_CID=!existingCid!"
exit /b 0
:START_NEW_CONTAINER

rem derive container name from image (replace / : @ with -)
set "containerName=!CB_CONTAINER_START_IMAGE!"
set "containerName=!containerName:/=-!"
set "containerName=!containerName::=-!"
set "containerName=!containerName:@=-!"

rem remove any stopped container with the same name
%CB_CONTAINER_RUNTIME% rm -f !containerName! >nul 2>nul

set "runArgs=-d --name !containerName!%CB_CONTAINER_PORT_ARGS%%ENV_ARGS%"
if defined CB_CONTAINER_ENTRYPOINT (
	set "runArgs=!runArgs! --entrypoint %CB_CONTAINER_ENTRYPOINT%"
	echo %CB_LINEHEADER%Starting container from '!CB_CONTAINER_START_IMAGE!' with entrypoint '%CB_CONTAINER_ENTRYPOINT%'...
) else (
	echo %CB_LINEHEADER%Starting container from '!CB_CONTAINER_START_IMAGE!'...
)
if /I "!CB_CONTAINER_VERBOSE!"=="true" echo %CB_LINEHEADER%Execute: !CB_CONTAINER_RUNTIME! run !runArgs! !CB_CONTAINER_START_IMAGE!
set "startedCid="
set "CB_START_OUT_TMPFILE=!CB_CONTAINER_TEMP!\cb-start-out-%RANDOM%%RANDOM%.tmp"
set "CB_START_ERR_TMPFILE=!CB_CONTAINER_TEMP!\cb-start-err-%RANDOM%%RANDOM%.tmp"
%CB_CONTAINER_RUNTIME% run !runArgs! !CB_CONTAINER_START_IMAGE! >"!CB_START_OUT_TMPFILE!" 2>"!CB_START_ERR_TMPFILE!"
if errorlevel 1 (
	set "startErr="
	for /f "usebackq tokens=*" %%e in ("!CB_START_ERR_TMPFILE!") do if not defined startErr set "startErr=%%e"
	del /f /q "!CB_START_OUT_TMPFILE!" 2>nul
	del /f /q "!CB_START_ERR_TMPFILE!" 2>nul
	echo %CB_LINEHEADER%Failed to start container from '!CB_CONTAINER_START_IMAGE!'.
	if defined startErr echo %CB_LINEHEADER%!startErr!
	exit /b 1
)
for /f "usebackq tokens=*" %%a in ("!CB_START_OUT_TMPFILE!") do set "startedCid=%%a"
del /f /q "!CB_START_OUT_TMPFILE!" 2>nul
del /f /q "!CB_START_ERR_TMPFILE!" 2>nul
set "shortCid=!startedCid:~0,12!"
echo %CB_LINEHEADER%Container started ^(id: !shortCid!^).
set "STARTED_CID=!startedCid!"
exit /b 0


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:_INFO -resolve input to a running container ID
rem Input:  findInput
rem Output: FOUND_CID, FOUND_IMAGE
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:FIND_RUNNING_CONTAINER
set "FOUND_CID="
set "FOUND_IMAGE="


rem try by container id
set "CB_FIND_TMPFILE=!CB_CONTAINER_TEMP!\cb-find-%RANDOM%%RANDOM%.tmp"
%CB_CONTAINER_RUNTIME% ps -q --filter "id=!findInput!" >"!CB_FIND_TMPFILE!" 2>nul
for /f "usebackq tokens=*" %%a in ("!CB_FIND_TMPFILE!") do set "FOUND_CID=%%a"
del /f /q "!CB_FIND_TMPFILE!" 2>nul
if not defined FOUND_CID goto FIND_BY_NAME
set "CB_FIND_TMPFILE=!CB_CONTAINER_TEMP!\cb-find-%RANDOM%%RANDOM%.tmp"
%CB_CONTAINER_RUNTIME% ps --format "!CB_FMT_IMAGE!" --filter "id=!findInput!" >"!CB_FIND_TMPFILE!" 2>nul
for /f "usebackq tokens=*" %%a in ("!CB_FIND_TMPFILE!") do if not defined FOUND_IMAGE set "FOUND_IMAGE=%%a"
del /f /q "!CB_FIND_TMPFILE!" 2>nul
goto :eof

:FIND_BY_NAME
rem try by container name
set "CB_FIND_TMPFILE=!CB_CONTAINER_TEMP!\cb-find-%RANDOM%%RANDOM%.tmp"
%CB_CONTAINER_RUNTIME% ps -q --filter "name=!findInput!" >"!CB_FIND_TMPFILE!" 2>nul
for /f "usebackq tokens=*" %%a in ("!CB_FIND_TMPFILE!") do set "FOUND_CID=%%a"
del /f /q "!CB_FIND_TMPFILE!" 2>nul
if not defined FOUND_CID goto FIND_BY_IMAGE
set "CB_FIND_TMPFILE=!CB_CONTAINER_TEMP!\cb-find-%RANDOM%%RANDOM%.tmp"
%CB_CONTAINER_RUNTIME% ps --format "!CB_FMT_IMAGE!" --filter "name=!findInput!" >"!CB_FIND_TMPFILE!" 2>nul
for /f "usebackq tokens=*" %%a in ("!CB_FIND_TMPFILE!") do if not defined FOUND_IMAGE set "FOUND_IMAGE=%%a"
del /f /q "!CB_FIND_TMPFILE!" 2>nul
goto :eof

:FIND_BY_IMAGE
rem try by image name or image ID
set "CB_CONTAINER_START_IMAGE=!findInput!"
call :RESOLVE_IMAGE
if not defined CB_CONTAINER_RESOLVED_IMAGE goto :eof
rem first try the resolved image directly
set "CB_FIND_TMPFILE=!CB_CONTAINER_TEMP!\cb-find-%RANDOM%%RANDOM%.tmp"
%CB_CONTAINER_RUNTIME% ps --format "!CB_FMT_ID_IMG!" >"!CB_FIND_TMPFILE!" 2>nul
for /f "usebackq tokens=1,2 delims=|" %%a in ("!CB_FIND_TMPFILE!") do (
	if "%%b"=="!CB_CONTAINER_RESOLVED_IMAGE!" if not defined FOUND_CID (
		set "FOUND_CID=%%a"
		set "FOUND_IMAGE=!CB_CONTAINER_RESOLVED_IMAGE!"
	)
)
del /f /q "!CB_FIND_TMPFILE!" 2>nul
if defined FOUND_CID goto :eof
rem if not found, get all tags for same image ID and try each
set "findImageId="
set "CB_FIND_TMPFILE=!CB_CONTAINER_TEMP!\cb-find-%RANDOM%%RANDOM%.tmp"
%CB_CONTAINER_RUNTIME% images --format "!CB_FMT_ID_REPO_TAG!" >"!CB_FIND_TMPFILE!" 2>nul
for /f "usebackq tokens=1,2 delims=|" %%a in ("!CB_FIND_TMPFILE!") do (
	if "%%b"=="!CB_CONTAINER_RESOLVED_IMAGE!" if not defined findImageId set "findImageId=%%a"
)
if not defined findImageId (del /f /q "!CB_FIND_TMPFILE!" 2>nul & goto :eof)
rem try each tag of the same image ID against running containers
set "CB_FIND_PS_TMPFILE=!CB_CONTAINER_TEMP!\cb-find-ps-%RANDOM%%RANDOM%.tmp"
%CB_CONTAINER_RUNTIME% ps --format "!CB_FMT_ID_IMG!" >"!CB_FIND_PS_TMPFILE!" 2>nul
for /f "usebackq tokens=1,2 delims=|" %%a in ("!CB_FIND_TMPFILE!") do (
	if "%%a"=="!findImageId!" if not defined FOUND_CID (
		for /f "usebackq tokens=1,2 delims=|" %%x in ("!CB_FIND_PS_TMPFILE!") do (
			if "%%y"=="%%b" if not defined FOUND_CID (
				set "FOUND_CID=%%x"
				set "FOUND_IMAGE=%%b"
			)
		)
	)
)
del /f /q "!CB_FIND_TMPFILE!" 2>nul
del /f /q "!CB_FIND_PS_TMPFILE!" 2>nul
goto :eof


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:_INFO -show logs of a running container
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:SHOW_LOGS
set "findInput=!CB_CONTAINER_LOG_TARGET!"
call :FIND_RUNNING_CONTAINER
if defined FOUND_CID goto SHOW_LOGS_OK
set "CB_CONTAINER_START_IMAGE=!CB_CONTAINER_LOG_TARGET!"
call :RESOLVE_IMAGE
if defined CB_CONTAINER_RESOLVED_IMAGE (
	echo %CB_LINEHEADER%No running container found for '!CB_CONTAINER_LOG_TARGET!'.
) else (
	echo %CB_LINEHEADER%Image '!CB_CONTAINER_LOG_TARGET!' not found.
)
exit /b 1
:SHOW_LOGS_OK
set "shortLogId=!FOUND_CID:~0,12!"
if /I "!CB_CONTAINER_TAIL!"=="true" (
	if /I "!CB_CONTAINER_VERBOSE!"=="true" (
		if defined FOUND_IMAGE (
			echo %CB_LINEHEADER%Tailing logs from '!FOUND_IMAGE!' ^(id: !shortLogId!^)...
		) else (
			echo %CB_LINEHEADER%Tailing logs from container !shortLogId!...
		)
	)
	%CB_CONTAINER_RUNTIME% logs -f !FOUND_CID!
	exit /b 0
)
if /I "!CB_CONTAINER_VERBOSE!"=="true" (
	if defined FOUND_IMAGE (
		echo %CB_LINEHEADER%Logs from '!FOUND_IMAGE!' ^(id: !shortLogId!^)...
	) else (
		echo %CB_LINEHEADER%Logs from container !shortLogId!...
	)
)
if not defined CB_CONTAINER_LOG_LINES goto SHOW_LOGS_ALL

rem parse range: N, N-M, N-, -M
set "rangeStart="
set "rangeEnd="
set "logRange=!CB_CONTAINER_LOG_LINES!"

rem handle 0 = show nothing
if "!logRange!"=="0" (
	exit /b 0
)

rem check if starts with - (e.g. -7 means 1-7)
if "!logRange:~0,1!"=="-" (
	set "rangeStart=1"
	set "rangeEnd=!logRange:~1!"
	goto SHOW_LOGS_RANGE
)

rem check if contains -
set "logRangeCheck=!logRange:-=!"
if not "!logRangeCheck!"=="!logRange!" (
	for /f "tokens=1,2 delims=-" %%a in ("!logRange!") do (
		set "rangeStart=%%a"
		set "rangeEnd=%%b"
	)
) else (
	set "rangeStart=1"
	set "rangeEnd=!logRange!"
)
if not defined rangeStart set "rangeStart=1"

:SHOW_LOGS_RANGE
rem validate: if rangeEnd is 0 or range is invalid, show nothing
if defined rangeEnd (
	if "!rangeEnd!"=="0" exit /b 0
)

set "CB_LOG_TMPFILE=!CB_CONTAINER_TEMP!\cb-log-%RANDOM%%RANDOM%.tmp"
%CB_CONTAINER_RUNTIME% logs !FOUND_CID! >"!CB_LOG_TMPFILE!" 2>&1
set /a logLineNum=0
for /f "usebackq delims=" %%a in ("!CB_LOG_TMPFILE!") do (
	set /a logLineNum+=1
	if !logLineNum! GEQ !rangeStart! (
		set "_printLine=1"
		if defined rangeEnd if !logLineNum! GTR !rangeEnd! set "_printLine="
		if defined _printLine echo %%a
	)
)
del /f /q "!CB_LOG_TMPFILE!" 2>nul
exit /b 0
:SHOW_LOGS_ALL
%CB_CONTAINER_RUNTIME% logs !FOUND_CID!
exit /b 0


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:: delete an image by name or id
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:DELETE_IMAGE
rem resolve image
set "CB_CONTAINER_START_IMAGE=!CB_CONTAINER_DELETE_TARGET!"
call :RESOLVE_IMAGE
if not defined CB_CONTAINER_RESOLVED_IMAGE (
	echo %CB_LINEHEADER%Image '!CB_CONTAINER_DELETE_TARGET!' not found.
	exit /b 1
)
rem check if a container is using this image
set "findInput=!CB_CONTAINER_RESOLVED_IMAGE!"
set "deleteRunning="
call :FIND_RUNNING_CONTAINER
if defined FOUND_CID (
	echo %CB_LINEHEADER%Cannot delete '!CB_CONTAINER_RESOLVED_IMAGE!': container !FOUND_CID! is running. Stop it first.
	exit /b 1
)
echo %CB_LINEHEADER%Deleting image '!CB_CONTAINER_RESOLVED_IMAGE!'...
!CB_CONTAINER_RUNTIME! rmi !CB_CONTAINER_RESOLVED_IMAGE! >nul 2>nul
if errorlevel 1 (
	echo %CB_LINEHEADER%Failed to delete image '!CB_CONTAINER_RESOLVED_IMAGE!'.
	exit /b 1
)
echo %CB_LINEHEADER%Image deleted.
exit /b 0


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:: scan multiple comma-separated images, display list with VULN column
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:SCAN_MULTIPLE_IMAGES
call :CHECK_SBOM_MODE
if errorlevel 1 exit /b 1
call :DETECT_TRIVY
if errorlevel 1 exit /b 1

set "scanMultiStartTime=%TIME: =0%"
set /a "scanMultiStartSec=(1!scanMultiStartTime:~0,2!-100)*3600+(1!scanMultiStartTime:~3,2!-100)*60+(1!scanMultiStartTime:~6,2!-100)" 2>nul

rem get timestamp
set "CB_SCANMULTI_TS_TMP=!CB_CONTAINER_TEMP!\cb-scanmulti-ts-%RANDOM%%RANDOM%.tmp"
powershell -NoProfile -Command "$n=Get-Date; $n.ToString('yyyyMMdd-HHmmss'); $n.ToString('yyyy-MM-dd HH:mm:ss')" > "!CB_SCANMULTI_TS_TMP!" 2>nul
set /a scanMultiTsLine=0
for /f "usebackq tokens=*" %%t in ("!CB_SCANMULTI_TS_TMP!") do (
	set /a scanMultiTsLine+=1
	if !scanMultiTsLine! EQU 1 set "scanTimestamp=%%t"
	if !scanMultiTsLine! EQU 2 set "scanMultiNow=%%t"
)
del /f /q "!CB_SCANMULTI_TS_TMP!" 2>nul
if not defined scanTimestamp set "scanTimestamp=00000000-000000"
if not defined scanMultiNow set "scanMultiNow=%DATE% %TIME:~0,8%"

rem collect running containers
set "CB_SCANMULTI_PS=!CB_CONTAINER_TEMP!\cb-scanmulti-ps-%RANDOM%%RANDOM%.tmp"
call %CB_CONTAINER_RUNTIME% ps --format "!CB_FMT_PS!" >"!CB_SCANMULTI_PS!" 2>nul

rem resolve each target to image data
set "CB_SCANMULTI_IMG=!CB_CONTAINER_TEMP!\cb-scanmulti-img-%RANDOM%%RANDOM%.tmp"
type nul > "!CB_SCANMULTI_IMG!"
set "scanMultiTargets=!CB_CONTAINER_SCAN_TARGET!"
:SCAN_MULTI_RESOLVE_LOOP
if not defined scanMultiTargets goto SCAN_MULTI_RESOLVE_DONE
for /f "tokens=1* delims=," %%a in ("!scanMultiTargets!") do (
	set "scanMultiOneTarget=%%a"
	set "scanMultiTargets=%%b"
)
call :TRIM scanMultiOneTarget
if not defined scanMultiOneTarget goto SCAN_MULTI_RESOLVE_LOOP
set "CB_SCANMULTI_ONE_TMP=!CB_CONTAINER_TEMP!\cb-scanmulti-one-%RANDOM%%RANDOM%.tmp"
set "scanMultiFound="
call %CB_CONTAINER_RUNTIME% images --format "!CB_FMT_IMG!" --filter "reference=!scanMultiOneTarget!" > "!CB_SCANMULTI_ONE_TMP!" 2>nul
for /f "usebackq tokens=*" %%a in ("!CB_SCANMULTI_ONE_TMP!") do (echo %%a>> "!CB_SCANMULTI_IMG!" & set "scanMultiFound=true")
rem fallback: try matching by image ID prefix
if not defined scanMultiFound (
	set "CB_SCANMULTI_ALL_TMP=!CB_CONTAINER_TEMP!\cb-scanmulti-allimg-%RANDOM%%RANDOM%.tmp"
	call %CB_CONTAINER_RUNTIME% images --format "!CB_FMT_IMG!" > "!CB_SCANMULTI_ALL_TMP!" 2>nul
	for /f "usebackq tokens=1,* delims=|" %%x in ("!CB_SCANMULTI_ALL_TMP!") do (
		if not defined scanMultiFound (
			set "scanMultiIdCheck=%%x"
			set "scanMultiIdCheck=!scanMultiIdCheck:~0,12!"
			if "!scanMultiIdCheck!"=="!scanMultiOneTarget!" (echo %%x^|%%y>> "!CB_SCANMULTI_IMG!" & set "scanMultiFound=true")
		)
	)
	del /f /q "!CB_SCANMULTI_ALL_TMP!" 2>nul
)
del /f /q "!CB_SCANMULTI_ONE_TMP!" 2>nul
goto SCAN_MULTI_RESOLVE_LOOP
:SCAN_MULTI_RESOLVE_DONE

rem count images
set /a scanMultiCount=0
for /f "usebackq tokens=*" %%a in ("!CB_SCANMULTI_IMG!") do set /a scanMultiCount+=1

rem print header
if /I "!CB_CONTAINER_CSV!"=="true" (
	echo IMAGE ID;CONTAINER ID;CREATED;CRIT;HIGH;MED;LOW;TAG
	goto SCAN_MULTI_HEADER_DONE
)
echo %CB_LINE%
set "scanMultiHeader=IMAGE ID      CONTAINER ID  CREATED           CRIT HIGH MED  LOW  TAG"
set "scanMultiSpaces=                                                                                                                        "
set "scanMultiPad=!scanMultiHeader!!scanMultiSpaces!"
set "scanMultiPad=!scanMultiPad:~0,120!"
set "scanMultiRight=!scanMultiNow! - !scanMultiCount! image(s)"
call :STRLEN scanMultiRight scanMultiRightLen
set /a scanMultiTrim=120 - !scanMultiRightLen!
call set "scanMultiPad=%%scanMultiPad:~0,!scanMultiTrim!%%"
echo !scanMultiPad!!scanMultiRight!
echo %CB_LINE%
:SCAN_MULTI_HEADER_DONE

if !scanMultiCount! EQU 0 (
	if /I not "!CB_CONTAINER_CSV!"=="true" echo %CB_LINEHEADER%No images found.
	goto SCAN_MULTI_CLEANUP
)

rem iterate images: get vuln counts (with release SBOM), print via PRINT_SCAN_LINE
set "scanAllNow=!scanMultiNow!"
set "scanAllSbomUsed="
set "scanAllSbomMerged="
for /f "usebackq tokens=1,2,3,4,5 delims=|" %%a in ("!CB_SCANMULTI_IMG!") do (
	set "smImageId=%%a"
	set "smRepo=%%b"
	set "smTag=%%c"
	set "smSize=%%d"
	set "smCreated=%%e"
	set "smRepoTag=!smRepo!:!smTag!"
	if "!smRepo!"=="^<none^>" set "smRepoTag=^<none^>"
	set "smShortId=!smImageId:~0,12!"
	set "saImageId=!smImageId!"
	set "saRepo=!smRepo!"
	set "saTag=!smTag!"
	set "saRepoTag=!smRepoTag!"
	set "saCreated=!smCreated!"
	call :SCAN_ALL_IMAGE_COUNTS
	set "smCC=!saCC!"
	set "smHC=!saHC!"
	set "smMC=!saMC!"
	set "smLC=!saLC!"
	set "smTagLabel=!saTagLabel!"
	rem find matching containers and print via PRINT_SCAN_LINE
	set "smFoundContainer=false"
	set "smFirstMatch=true"
	for /f "usebackq tokens=1,2,3 delims=|" %%x in ("!CB_SCANMULTI_PS!") do (
		set "smCid=%%x"
		set "smCimage=%%y"
		if "!smCimage!"=="!smRepoTag!" (
			call :PRINT_SCAN_LINE "!smShortId!" "!smCid!" "!smCreated!" "!smCC!" "!smHC!" "!smMC!" "!smLC!" "!smTagLabel!" "!smFirstMatch!"
			set "smFoundContainer=true"
			set "smFirstMatch=false"
		) else if "!smCimage!"=="!smRepo!" (
			call :PRINT_SCAN_LINE "!smShortId!" "!smCid!" "!smCreated!" "!smCC!" "!smHC!" "!smMC!" "!smLC!" "!smTagLabel!" "!smFirstMatch!"
			set "smFoundContainer=true"
			set "smFirstMatch=false"
		) else if "!smCimage!"=="!smImageId!" (
			call :PRINT_SCAN_LINE "!smShortId!" "!smCid!" "!smCreated!" "!smCC!" "!smHC!" "!smMC!" "!smLC!" "!smTagLabel!" "!smFirstMatch!"
			set "smFoundContainer=true"
			set "smFirstMatch=false"
		)
	)
	if "!smFoundContainer!"=="false" (
		call :PRINT_SCAN_LINE "!smShortId!" "-" "!smCreated!" "!smCC!" "!smHC!" "!smMC!" "!smLC!" "!smTagLabel!" "true"
	)
)

:SCAN_MULTI_CLEANUP
set "scanMultiEndTime=%TIME: =0%"
set /a "scanMultiEndSec=(1!scanMultiEndTime:~0,2!-100)*3600+(1!scanMultiEndTime:~3,2!-100)*60+(1!scanMultiEndTime:~6,2!-100)" 2>nul
set "scanMultiDuration="
if defined scanMultiStartSec if defined scanMultiEndSec (
	set /a scanMultiDurSec=!scanMultiEndSec! - !scanMultiStartSec!
	set "scanMultiDuration=!scanMultiDurSec!s"
	if !scanMultiDurSec! GEQ 60 (
		set /a scanMultiDurMin=!scanMultiDurSec! / 60
		set /a scanMultiDurRem=!scanMultiDurSec! %% 60
		set "scanMultiDuration=!scanMultiDurMin!m !scanMultiDurRem!s"
	)
)
if /I not "!CB_CONTAINER_CSV!"=="true" echo %CB_LINE%
if /I not "!CB_CONTAINER_CSV!"=="true" if defined scanMultiDuration echo %CB_LINEHEADER%Scan completed [!scanMultiDuration!]
call :PRINT_SBOM_NOTES
del /f /q "!CB_SCANMULTI_PS!" 2>nul
del /f /q "!CB_SCANMULTI_IMG!" 2>nul
exit /b 0


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:: scan all images, display list with VULN column (reuses PRINT_IMAGE_LINE)
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:SCAN_ALL_IMAGES
call :CHECK_SBOM_MODE
if errorlevel 1 exit /b 1
call :DETECT_TRIVY
if errorlevel 1 exit /b 1

rem capture start time
set "scanAllStartTime=%TIME: =0%"
set /a "scanAllStartSec=(1!scanAllStartTime:~0,2!-100)*3600+(1!scanAllStartTime:~3,2!-100)*60+(1!scanAllStartTime:~6,2!-100)" 2>nul

rem collect data (same as LIST_IMAGES)
set "CB_SCANALL_PS=!CB_CONTAINER_TEMP!\cb-scanall-ps-%RANDOM%%RANDOM%.tmp"
set "CB_SCANALL_IMG=!CB_CONTAINER_TEMP!\cb-scanall-img-%RANDOM%%RANDOM%.tmp"
set "CB_SCANALL_UNSORTED=!CB_CONTAINER_TEMP!\cb-scanall-unsorted-%RANDOM%%RANDOM%.tmp"
call %CB_CONTAINER_RUNTIME% ps --format "!CB_FMT_PS!" >"!CB_SCANALL_PS!" 2>nul
call %CB_CONTAINER_RUNTIME% images --format "!CB_FMT_IMG!" >"!CB_SCANALL_UNSORTED!" 2>nul
powershell -NoProfile -Command "Get-Content '!CB_SCANALL_UNSORTED!' | Sort-Object { ($_ -split '\|')[1] + ':' + ($_ -split '\|')[2] }" > "!CB_SCANALL_IMG!"
del /f /q "!CB_SCANALL_UNSORTED!" 2>nul

rem apply list filter
if defined CB_CONTAINER_LIST_FILTER (
	set "CB_SCANALL_FILTERED=!CB_CONTAINER_TEMP!\cb-scanall-filtered-%RANDOM%%RANDOM%.tmp"
	powershell -NoProfile -Command "$f='!CB_CONTAINER_LIST_FILTER!'; Get-Content '!CB_SCANALL_IMG!' | Where-Object { $s=$_ -split '\|'; $s[0] -like \"$f*\" -or $s[1] -like \"$f*\" }" > "!CB_SCANALL_FILTERED!"
	del /f /q "!CB_SCANALL_IMG!" 2>nul
	set "CB_SCANALL_IMG=!CB_SCANALL_FILTERED!"
)

rem count images
set /a scanAllCount=0
for /f "usebackq tokens=*" %%a in ("!CB_SCANALL_IMG!") do set /a scanAllCount+=1

rem get timestamp (also needed in csv mode: cache file names and cache day check)
set "CB_SCANALL_TS_TMP=!CB_CONTAINER_TEMP!\cb-scanall-ts-%RANDOM%%RANDOM%.tmp"
powershell -NoProfile -Command "$n=Get-Date; $n.ToString('yyyyMMdd-HHmmss'); $n.ToString('yyyy-MM-dd HH:mm:ss')" > "!CB_SCANALL_TS_TMP!" 2>nul
set /a scanAllTsLine=0
for /f "usebackq tokens=*" %%t in ("!CB_SCANALL_TS_TMP!") do (
	set /a scanAllTsLine+=1
	if !scanAllTsLine! EQU 1 set "scanTimestamp=%%t"
	if !scanAllTsLine! EQU 2 set "scanAllNow=%%t"
)
del /f /q "!CB_SCANALL_TS_TMP!" 2>nul
if not defined scanTimestamp set "scanTimestamp=00000000-000000"
if not defined scanAllNow set "scanAllNow=%DATE% %TIME:~0,8%"

rem print header
if /I "!CB_CONTAINER_CSV!"=="true" (
	echo IMAGE ID;CONTAINER ID;CREATED;CRIT;HIGH;MED;LOW;TAG
	goto SCAN_ALL_HEADER_DONE
)
echo %CB_LINE%
set "scanAllHeader=IMAGE ID      CONTAINER ID  CREATED           CRIT HIGH MED  LOW  TAG"
set "scanAllSpaces=                                                                                                                        "
set "scanAllPad=!scanAllHeader!!scanAllSpaces!"
set "scanAllPad=!scanAllPad:~0,120!"
set "scanAllRight=!scanAllNow! - !scanAllCount! image(s)"
call :STRLEN scanAllRight scanAllRightLen
set /a scanAllTrim=120 - !scanAllRightLen!
call set "scanAllPad=%%scanAllPad:~0,!scanAllTrim!%%"
echo !scanAllPad!!scanAllRight!
echo %CB_LINE%
:SCAN_ALL_HEADER_DONE

if !scanAllCount! EQU 0 (
	if /I not "!CB_CONTAINER_CSV!"=="true" echo %CB_LINEHEADER%No images found.
	goto SCAN_ALL_CLEANUP
)

set "scanAllSbomUsed="
set "scanAllSbomMerged="
rem iterate images: get vuln count, then print via PRINT_IMAGE_LINE
for /f "usebackq tokens=1,2,3,4,5 delims=|" %%a in ("!CB_SCANALL_IMG!") do (
	set "saImageId=%%a"
	set "saRepo=%%b"
	set "saTag=%%c"
	set "saSize=%%d"
	set "saCreated=%%e"

	set "saRepoTag=!saRepo!:!saTag!"
	if "!saRepo!"=="^<none^>" set "saRepoTag=^<none^>"
	set "saShortId=!saImageId:~0,12!"
	set "saCC=-"
	set "saHC=-"
	set "saMC=-"
	set "saLC=-"

	call :SCAN_ALL_IMAGE_COUNTS

	rem find matching containers and print via PRINT_SCAN_LINE
	set "saFoundContainer=false"
	set "saFirstMatch=true"
	for /f "usebackq tokens=1,2,3 delims=|" %%x in ("!CB_SCANALL_PS!") do (
		set "saCid=%%x"
		set "saCimage=%%y"
		if "!saCimage!"=="!saRepoTag!" (
			call :PRINT_SCAN_LINE "!saShortId!" "!saCid!" "!saCreated!" "!saCC!" "!saHC!" "!saMC!" "!saLC!" "!saTagLabel!" "!saFirstMatch!"
			set "saFoundContainer=true"
			set "saFirstMatch=false"
		) else if "!saCimage!"=="!saRepo!" (
			call :PRINT_SCAN_LINE "!saShortId!" "!saCid!" "!saCreated!" "!saCC!" "!saHC!" "!saMC!" "!saLC!" "!saTagLabel!" "!saFirstMatch!"
			set "saFoundContainer=true"
			set "saFirstMatch=false"
		) else if "!saCimage!"=="!saImageId!" (
			call :PRINT_SCAN_LINE "!saShortId!" "!saCid!" "!saCreated!" "!saCC!" "!saHC!" "!saMC!" "!saLC!" "!saTagLabel!" "!saFirstMatch!"
			set "saFoundContainer=true"
			set "saFirstMatch=false"
		)
	)
	if "!saFoundContainer!"=="false" (
		call :PRINT_SCAN_LINE "!saShortId!" "-" "!saCreated!" "!saCC!" "!saHC!" "!saMC!" "!saLC!" "!saTagLabel!" "true"
	)
)

:SCAN_ALL_CLEANUP
set "scanAllEndTime=%TIME: =0%"
set /a "scanAllEndSec=(1!scanAllEndTime:~0,2!-100)*3600+(1!scanAllEndTime:~3,2!-100)*60+(1!scanAllEndTime:~6,2!-100)" 2>nul
set "scanAllDuration="
if defined scanAllStartSec if defined scanAllEndSec (
	set /a scanAllDurSec=!scanAllEndSec! - !scanAllStartSec!
	set "scanAllDuration=!scanAllDurSec!s"
	if !scanAllDurSec! GEQ 60 (
		set /a scanAllDurMin=!scanAllDurSec! / 60
		set /a scanAllDurRem=!scanAllDurSec! %% 60
		set "scanAllDuration=!scanAllDurMin!m !scanAllDurRem!s"
	)
)
if /I not "!CB_CONTAINER_CSV!"=="true" echo %CB_LINE%
if /I not "!CB_CONTAINER_CSV!"=="true" if defined scanAllDuration echo %CB_LINEHEADER%Scan completed [!scanAllDuration!]
call :PRINT_SBOM_NOTES
del /f /q "!CB_SCANALL_PS!" 2>nul
del /f /q "!CB_SCANALL_IMG!" 2>nul
exit /b 0


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:_INFO -validate CB_CONTAINER_SBOM_MODE, errorlevel 1 if invalid
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:CHECK_SBOM_MODE
set "sbomModeOk="
for %%m in (merge replace off) do if /I "!CB_CONTAINER_SBOM_MODE!"=="%%m" set "sbomModeOk=1"
if defined sbomModeOk exit /b 0
echo %CB_LINEHEADER%Invalid CB_CONTAINER_SBOM_MODE '!CB_CONTAINER_SBOM_MODE!', use merge, replace or off.>&2
exit /b 1


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:_INFO -print the notes about release SBOMs below the summary table
rem in: scanAllSbomMerged, scanAllSbomUsed
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:PRINT_SBOM_NOTES
set "scanAllMergeNote=combine the image scan with their release SBOM; findings of both are counted once."
if defined scanAllSbomMerged if /I "!CB_CONTAINER_CSV!"=="true" (echo %CB_LINEHEADER%Some images !scanAllMergeNote!>&2) else (echo %CB_LINEHEADER%Images marked with [img+sbom] !scanAllMergeNote!)
set "scanAllSbomNote=were scanned by their release SBOM only: application dependencies, no OS packages. Full scan: %PN% --scan <image>"
if defined scanAllSbomUsed if /I "!CB_CONTAINER_CSV!"=="true" (echo %CB_LINEHEADER%Some images !scanAllSbomNote!>&2) else (echo %CB_LINEHEADER%Images marked with [sbom] !scanAllSbomNote!)
goto :eof


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:_INFO -vuln counts of the current image for --scan -a and comma-separated scans: scan the release SBOM
rem if there is one and merge it with the image scan, or use it instead of the
rem image (replace). Without an SBOM, or if its scan fails, only the image is
rem scanned; if the image scan fails, the SBOM result is shown alone.
rem in: saImageId, saRepo, saTag, saRepoTag, saCreated
rem out: saCC saHC saMC saLC saTagLabel
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:SCAN_ALL_IMAGE_COUNTS
set "saCC=-" & set "saHC=-" & set "saMC=-" & set "saLC=-"
set "saTagLabel=!saRepoTag!"
set "CB_SCAN_SBOM="
if /I not "!CB_CONTAINER_SBOM_MODE!"=="off" call :FIND_RELEASE_SBOM
if not defined CB_SCAN_SBOM goto SCAN_ALL_IMAGE_ONLY
set "saCacheId=!CB_SCAN_SBOM_KEY!_!saImageId!"
call :SCAN_ALL_COUNTS
set "CB_SCAN_SBOM="
if "!saCC!"=="-" goto SCAN_ALL_IMAGE_ONLY
set "saSbomCounts=!saCC! !saHC! !saMC! !saLC!"
set "saSbomJson="
if defined saCountsFile set "saSbomJson=!saCountsFile:.counts=.json!"
if /I not "!CB_CONTAINER_SBOM_MODE!"=="merge" goto SCAN_ALL_SBOM_ONLY

rem merge: scan the image as well, then count the findings of both once
set "saCC=-" & set "saHC=-" & set "saMC=-" & set "saLC=-"
set "saCacheId=!saImageId!"
call :SCAN_ALL_COUNTS
if "!saCC!"=="-" goto SCAN_ALL_SBOM_ONLY
set "saImageCounts=!saCC! !saHC! !saMC! !saLC!"
set "saImageJson="
if defined saCountsFile set "saImageJson=!saCountsFile:.counts=.json!"
set "saMerged="
if defined saImageJson if defined saSbomJson if exist "!saImageJson!" if exist "!saSbomJson!" (
	for /f "tokens=1,2,3,4" %%a in ('powershell -NoProfile -Command "$seen=@{}; $n=@{CRITICAL=0;HIGH=0;MEDIUM=0;LOW=0}; foreach($f in @($env:saImageJson,$env:saSbomJson)){ $d=Get-Content -LiteralPath $f -Raw | ConvertFrom-Json; foreach($r in $d.Results){ foreach($v in $r.Vulnerabilities){ $k=[string]$v.VulnerabilityID+'|'+$v.PkgName+'|'+$v.InstalledVersion; if(-not $seen.ContainsKey($k)){ $seen[$k]=1; if($n.ContainsKey([string]$v.Severity)){ $n[[string]$v.Severity]++ } } } } }; '{0} {1} {2} {3}' -f $n.CRITICAL,$n.HIGH,$n.MEDIUM,$n.LOW" 2^>nul') do (
		set "saCC=%%a" & set "saHC=%%b" & set "saMC=%%c" & set "saLC=%%d"
		set "saMerged=true"
	)
)
if not defined saMerged goto SCAN_ALL_SBOM_ONLY
set "scanAllSbomMerged=true"
if /I not "!CB_CONTAINER_CSV!"=="true" set "saTagLabel=!saRepoTag! [img+sbom]"
goto :eof

:SCAN_ALL_SBOM_ONLY
for /f "tokens=1,2,3,4" %%a in ("!saSbomCounts!") do (set "saCC=%%a" & set "saHC=%%b" & set "saMC=%%c" & set "saLC=%%d")
set "scanAllSbomUsed=true"
if /I not "!CB_CONTAINER_CSV!"=="true" set "saTagLabel=!saRepoTag! [sbom]"
goto :eof

:SCAN_ALL_IMAGE_ONLY
set "saCC=-" & set "saHC=-" & set "saMC=-" & set "saLC=-"
set "saCacheId=!saImageId!"
call :SCAN_ALL_COUNTS
goto :eof


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:_INFO -read the vuln counts of the current image, scan if not cached
rem in: saCacheId, saRepoTag, saCreated  out: saCC saHC saMC saLC
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:SCAN_ALL_COUNTS
rem try cached counts (validate day boundary, skip if --force)
set "saCountsFile="
if /I not "!CB_CONTAINER_FORCE!"=="true" for /f "tokens=*" %%f in ('dir /b /o-n "!CB_CONTAINER_TEMP!\!saCacheId!-*-trivy.counts" 2^>nul') do (
	if not defined saCountsFile (
		set "saCountsCacheTs=%%f"
		set "saCountsCacheDay=!saCountsCacheTs:~-28,8!"
		set "saCountsToday=!scanAllNow:~0,4!!scanAllNow:~5,2!!scanAllNow:~8,2!"
		if "!saCountsCacheDay!"=="!saCountsToday!" (
			set "saCountsFile=!CB_CONTAINER_TEMP!\%%f"
			set "_saDate=!saCreated:~0,10!"
			set "_saTime=!saCreated:~11,8!"
			set "_saDate=!_saDate:-=!"
			set "_saTime=!_saTime::=!"
			set "_saCreatedNorm=!_saDate!-!_saTime!"
			set "_saCacheStamp=!saCountsCacheTs:~-28,15!"
			if "!_saCreatedNorm!" GTR "!_saCacheStamp!" set "saCountsFile="
		)
	)
)
if /I not "!CB_CONTAINER_FORCE!"=="true" if defined saCountsFile for /f "usebackq tokens=1,2,3,4,5" %%a in ("!saCountsFile!") do (set "saCC=%%b" & set "saHC=%%c" & set "saMC=%%d" & set "saLC=%%e")

rem if no cached counts, scan the image
if "!saCC!"=="-" (
	set "scanAllRows=!CB_CONTAINER_TEMP!\cb-scanall-rows-%RANDOM%%RANDOM%.tmp"
	set "scanVerbosePre=!CB_CONTAINER_TEMP!\cb-scanall-vpre-%RANDOM%%RANDOM%.tmp"
	set "scanVerbosePost=!CB_CONTAINER_TEMP!\cb-scanall-vpost-%RANDOM%%RANDOM%.tmp"
	type nul > "!scanAllRows!"
	type nul > "!scanVerbosePre!"
	type nul > "!scanVerbosePost!"
	set "CB_SCAN_CURRENT=!saRepoTag!"
	call :SCAN_SINGLE_IMAGE
	del /f /q "!scanAllRows!" 2>nul
	del /f /q "!scanVerbosePre!" 2>nul
	del /f /q "!scanVerbosePost!" 2>nul
	set "saCountsFile="
	for /f "tokens=*" %%f in ('dir /b /o-n "!CB_CONTAINER_TEMP!\!saCacheId!-*-trivy.counts" 2^>nul') do (
		if not defined saCountsFile set "saCountsFile=!CB_CONTAINER_TEMP!\%%f"
	)
	if defined saCountsFile for /f "usebackq tokens=1,2,3,4,5" %%a in ("!saCountsFile!") do (set "saCC=%%b" & set "saHC=%%c" & set "saMC=%%d" & set "saLC=%%e")
)
goto :eof


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:_INFO -look up a local image by reference or, as fallback, by image ID prefix:
rem saImageId, saRepo, saTag, saCreated (empty if not found)
rem in: scanLookupTarget
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:SCAN_IMAGE_LOOKUP
set "saImageId="
set "saRepo="
set "saTag="
set "saCreated="
set "CB_LOOKUP_TMP=!CB_CONTAINER_TEMP!\cb-lookup-%RANDOM%%RANDOM%.tmp"
call %CB_CONTAINER_RUNTIME% images --format "!CB_FMT_IMG!" --filter "reference=!scanLookupTarget!" > "!CB_LOOKUP_TMP!" 2>nul
for /f "usebackq tokens=1,2,3,4,5 delims=|" %%a in ("!CB_LOOKUP_TMP!") do if not defined saImageId (
	set "saImageId=%%a"
	set "saRepo=%%b"
	set "saTag=%%c"
	set "saCreated=%%e"
)
if defined saImageId goto SCAN_IMAGE_LOOKUP_END
call :STRLEN scanLookupTarget scanLookupTargetLen
call %CB_CONTAINER_RUNTIME% images --format "!CB_FMT_IMG!" > "!CB_LOOKUP_TMP!" 2>nul
for /f "usebackq tokens=1,2,3,4,5 delims=|" %%a in ("!CB_LOOKUP_TMP!") do if not defined saImageId (
	set "scanLookupIdPrefix=%%a"
	set "scanLookupIdPrefix=!scanLookupIdPrefix:~0,%scanLookupTargetLen%!"
	if "!scanLookupIdPrefix!"=="!scanLookupTarget!" (
		set "saImageId=%%a"
		set "saRepo=%%b"
		set "saTag=%%c"
		set "saCreated=%%e"
	)
)
:SCAN_IMAGE_LOOKUP_END
del /f /q "!CB_LOOKUP_TMP!" 2>nul
goto :eof


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:_INFO -find the common-gradle-build release SBOM of the current image
rem in: saRepo, saTag, saCreated  out: CB_SCAN_SBOM, CB_SCAN_SBOM_KEY (empty if none)
rem layout: release-path\[componentId\]name\version-or-snapshot\sbom\name.cdx.json
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:FIND_RELEASE_SBOM
set "CB_SCAN_SBOM="
set "CB_SCAN_SBOM_KEY="
if not exist "!CB_CONTAINER_RELEASE_PATH!\" goto :eof
if not defined saRepo goto :eof
if not defined saTag goto :eof
if "!saRepo!"=="<none>" goto :eof
if "!saTag!"=="<none>" goto :eof
set "sbomName=!saRepo!"
:FIND_RELEASE_SBOM_NAME
rem strip registry and path
if not "!sbomName:*/=!"=="!sbomName!" (
	set "sbomName=!sbomName:*/=!"
	goto FIND_RELEASE_SBOM_NAME
)
set "sbomFolder=!saTag!"
if not "!saTag:SNAPSHOT=!"=="!saTag!" set "sbomFolder=snapshot"
for /d %%c in ("!CB_CONTAINER_RELEASE_PATH!\*") do if not defined CB_SCAN_SBOM call :CHECK_RELEASE_SBOM "%%c\!sbomName!\!sbomFolder!\sbom"
if not defined CB_SCAN_SBOM call :CHECK_RELEASE_SBOM "!CB_CONTAINER_RELEASE_PATH!\!sbomName!\!sbomFolder!\sbom"
if not defined CB_SCAN_SBOM goto :eof
rem the cache key depends on size and time of the SBOM
for %%f in ("!CB_SCAN_SBOM!") do set "CB_SCAN_SBOM_KEY=sbom%%~zf%%~tf"
for %%s in (/ . - _) do set "CB_SCAN_SBOM_KEY=!CB_SCAN_SBOM_KEY:%%s=!"
set "CB_SCAN_SBOM_KEY=!CB_SCAN_SBOM_KEY::=!"
set "CB_SCAN_SBOM_KEY=!CB_SCAN_SBOM_KEY: =!"
goto :eof


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:_INFO -set CB_SCAN_SBOM if the given sbom directory has an SBOM of the image
rem %~1=sbom directory
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:CHECK_RELEASE_SBOM
if not exist "%~1\" goto :eof
set "sbomFile=%~1\!sbomName!.cdx.json"
if exist "!sbomFile!" goto CHECK_RELEASE_SBOM_FILE
rem cyclonedxOutputName can be customized: accept another name if it is unambiguous
set "sbomFile="
set /a sbomCount=0
for %%f in ("%~1\*.cdx.json") do (
	set "sbomFile=%%f"
	set /a sbomCount+=1
)
if not !sbomCount! EQU 1 goto :eof
:CHECK_RELEASE_SBOM_FILE
for %%f in ("!sbomFile!") do if %%~zf EQU 0 goto :eof
if not "!sbomFolder!"=="snapshot" goto CHECK_RELEASE_SBOM_OK
rem all snapshot versions share one folder which is only refreshed by the gradle release task:
rem the version must match and the SBOM must not be older than the image
powershell -NoProfile -Command "try { $c=(Get-Content -LiteralPath $env:sbomFile -Raw | ConvertFrom-Json).metadata.component; if ($c.name -cne $env:sbomName -or $c.version -cne $env:saTag) { exit 1 }; $t=($env:saCreated -split ' ')[0..2] -join ' '; $d=[DateTimeOffset]::ParseExact($t, 'yyyy-MM-dd HH:mm:ss zzz', [Globalization.CultureInfo]::InvariantCulture); if ((Get-Item -LiteralPath $env:sbomFile).LastWriteTimeUtc -lt $d.UtcDateTime) { exit 1 }; exit 0 } catch { exit 1 }" >nul 2>nul
if errorlevel 1 goto :eof
:CHECK_RELEASE_SBOM_OK
set "CB_SCAN_SBOM=!sbomFile!"
goto :eof


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:_INFO -detect trivy, try cb --setenv if not in PATH
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:DETECT_TRIVY
where trivy >nul 2>nul
if errorlevel 1 (
	call cb --setenv >nul 2>nul
	if defined TRIVY_HOME set "PATH=!TRIVY_HOME!;!PATH!"
)
rem restore CB_LINEHEADER in case cb --setenv cleared it
if not defined CB_LINEHEADER set "CB_LINEHEADER=.: "
where trivy >nul 2>nul
if errorlevel 1 (
	echo %CB_LINEHEADER%Trivy is not installed. Install with: cb --install trivy
	exit /b 1
)
goto :eof


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:: scan an image with trivy
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:SCAN_CONTAINER
rem if multiple comma-separated targets, use list-style display
set "scanTargetCheck=!CB_CONTAINER_SCAN_TARGET!"
set "scanTargetCheck=!scanTargetCheck:,=!"
if not "!scanTargetCheck!"=="!CB_CONTAINER_SCAN_TARGET!" (
	set "CB_CONTAINER_LIST_FILTER="
	call :SCAN_MULTIPLE_IMAGES
	exit /b %ERRORLEVEL%
)
call :CHECK_SBOM_MODE
if errorlevel 1 exit /b 1
call :DETECT_TRIVY
if errorlevel 1 exit /b 1
rem get current timestamp and display time in a single powershell call
set "CB_SCAN_TS_TMP=!CB_CONTAINER_TEMP!\cb-scan-ts-%RANDOM%%RANDOM%.tmp"
powershell -NoProfile -Command "$n=Get-Date; $n.ToString('yyyyMMdd-HHmmss'); $n.ToString('yyyy-MM-dd HH:mm:ss')" > "!CB_SCAN_TS_TMP!" 2>nul
set /a scanTsLine=0
for /f "usebackq tokens=*" %%t in ("!CB_SCAN_TS_TMP!") do (
	set /a scanTsLine+=1
	if !scanTsLine! EQU 1 set "scanTimestamp=%%t"
	if !scanTsLine! EQU 2 set "scanNow=%%t"
)
del /f /q "!CB_SCAN_TS_TMP!" 2>nul
if not defined scanTimestamp set "scanTimestamp=00000000-000000"
if not defined scanNow set "scanNow=%DATE% %TIME:~0,8%"
rem capture start time from %TIME% for duration (no extra powershell call)
set "scanStartTime=%TIME: =0%"
set /a "scanStartSec=(1!scanStartTime:~0,2!-100)*3600+(1!scanStartTime:~3,2!-100)*60+(1!scanStartTime:~6,2!-100)" 2>nul
rem find the release SBOM of the image (the image and the SBOM are scanned below)
set "scanSbomFile="
set "scanNote="
if /I "!CB_CONTAINER_SBOM_MODE!"=="off" goto SCAN_SBOM_DONE
set "CB_CONTAINER_START_IMAGE=!CB_CONTAINER_SCAN_TARGET!"
call :TRIM CB_CONTAINER_START_IMAGE
call :RESOLVE_IMAGE
set "scanLookupTarget=!CB_CONTAINER_RESOLVED_IMAGE!"
if not defined scanLookupTarget set "scanLookupTarget=!CB_CONTAINER_START_IMAGE!"
call :SCAN_IMAGE_LOOKUP
if not defined saImageId goto SCAN_SBOM_DONE
set "saRepoTag=!saRepo!:!saTag!"
if "!saRepo!"=="<none>" set "saRepoTag=!saImageId!"
if "!saTag!"=="<none>" set "saRepoTag=!saImageId!"
set "CB_SCAN_SBOM="
call :FIND_RELEASE_SBOM
set "scanSbomFile=!CB_SCAN_SBOM!"
set "CB_SCAN_SBOM="
:SCAN_SBOM_DONE
rem scan each comma-separated target first, collect all rows
set "scanAllRows=!CB_CONTAINER_TEMP!\cb-scan-all-%RANDOM%%RANDOM%.tmp"
set "scanVerbosePre=!CB_CONTAINER_TEMP!\cb-scan-vpre-%RANDOM%%RANDOM%.tmp"
set "scanVerbosePost=!CB_CONTAINER_TEMP!\cb-scan-vpost-%RANDOM%%RANDOM%.tmp"
type nul > "!scanAllRows!"
type nul > "!scanVerbosePre!"
type nul > "!scanVerbosePost!"
set "scanTargets=!CB_CONTAINER_SCAN_TARGET!"
set "scanFailed="
if not defined scanSbomFile goto SCAN_LOOP
rem with a release SBOM: the rows of the SBOM scan follow the rows of the image scan; a row of
rem the SBOM with the id, package and version of an image row is skipped
set "scanImageRows=!scanAllRows!"
set "scanSbomRows=!CB_CONTAINER_TEMP!\cb-scan-sbom-%RANDOM%%RANDOM%.tmp"
type nul > "!scanSbomRows!"
set "scanAllRows=!scanSbomRows!"
set "CB_SCAN_SBOM=!scanSbomFile!"
set "saCacheId=!CB_SCAN_SBOM_KEY!_!saImageId!"
set "CB_SCAN_CURRENT=!saRepoTag!"
set "scanSbomOk="
call :SCAN_SINGLE_IMAGE
if not errorlevel 1 set "scanSbomOk=true"
set "CB_SCAN_SBOM="
set "scanAllRows=!scanImageRows!"
set "scanImageOk="
if defined scanSbomOk if /I "!CB_CONTAINER_SBOM_MODE!"=="replace" goto SCAN_SBOM_APPEND
set "CB_SCAN_CURRENT=!saRepoTag!"
call :SCAN_SINGLE_IMAGE
if not errorlevel 1 set "scanImageOk=true"
:SCAN_SBOM_APPEND
if not exist "!scanAllRows!" type nul > "!scanAllRows!"
if defined scanSbomOk powershell -NoProfile -Command "$csv=$env:CB_CONTAINER_CSV -eq 'true'; function k($l){ if($csv){$f=$l.Split(';')}else{$f=-split $l}; $f[0]+'|'+$f[2]+'|'+$f[3] }; $seen=@{}; foreach($l in @(Get-Content -LiteralPath $env:scanImageRows)){ if($l -and -not $l.StartsWith(' ')){$seen[(k $l)]=1} }; $skip=$false; foreach($l in @(Get-Content -LiteralPath $env:scanSbomRows)){ if(-not $l){continue}; if($l.StartsWith(' ')){ if(-not $skip){$l}; continue }; $skip=$seen.ContainsKey((k $l)); if(-not $skip){$l} }" >> "!scanAllRows!"
del /f /q "!scanSbomRows!" 2>nul
if not exist "!scanVerbosePre!" type nul > "!scanVerbosePre!"
if not exist "!scanVerbosePost!" type nul > "!scanVerbosePost!"
if defined scanSbomOk if defined scanImageOk set "scanNote=Scanned the image and its release SBOM !scanSbomFile!; findings of both are listed once."
if defined scanSbomOk if not defined scanImageOk set "scanNote=Scanned the release SBOM !scanSbomFile! only: application dependencies, no OS packages."
if not defined scanSbomOk if not defined scanImageOk set "scanFailed=true"
goto SCAN_SUMMARY
:SCAN_LOOP
if not defined scanTargets goto SCAN_SUMMARY
for /f "tokens=1* delims=," %%a in ("!scanTargets!") do (
	set "scanOneTarget=%%a"
	set "scanTargets=%%b"
)
rem trim whitespace
call :TRIM scanOneTarget
if not defined scanOneTarget goto SCAN_LOOP
set "CB_SCAN_CURRENT=!scanOneTarget!"
call :SCAN_SINGLE_IMAGE
if errorlevel 1 set "scanFailed=true"
goto SCAN_LOOP
:SCAN_SUMMARY
if /I "!scanFailed!"=="true" (
	del /f /q "!scanAllRows!" "!scanVerbosePre!" "!scanVerbosePost!" 2>nul
	exit /b 1
)
rem print verbose pre-messages
if /I "!CB_CONTAINER_VERBOSE!"=="true" type "!scanVerbosePre!" 2>nul
rem CSV mode: print header + rows only, no separators or summary
if /I "!CB_CONTAINER_CSV!"=="true" (
	echo CVE_ID;SEVERITY;PACKAGE;INSTALLED;FIXED;TARGET
	if exist "!scanAllRows!" for /f "usebackq" %%a in ("!scanAllRows!") do set "hasRows=1"
	if defined hasRows type "!scanAllRows!"
	if defined scanNote echo %CB_LINEHEADER%!scanNote!>&2
	del /f /q "!scanAllRows!" "!scanVerbosePre!" "!scanVerbosePost!" 2>nul
	exit /b 0
)
rem select line separator (wide or normal)
set "scanLine=%CB_LINE%"
if /I "!CB_CONTAINER_WIDE!"=="true" set "scanLine=%CB_LINE_WIDE%"
rem print header with timestamp right-aligned
echo !scanLine!
set "scanHeader=CVE ID                 SEV  PACKAGE                        INSTALLED      FIXED          TARGET"
set /a scanHeaderTrim=101
if /I "!CB_CONTAINER_WIDE!"=="true" set "scanHeader=CVE ID                 SEV  PACKAGE                                    INSTALLED                      FIXED                          TARGET"
if /I "!CB_CONTAINER_WIDE!"=="true" set /a scanHeaderTrim=177
set "scanHeaderSpaces=                                                                                                                                                                                        "
set "scanHeaderPad=!scanHeader!!scanHeaderSpaces!"
set "scanHeaderPad=!scanHeaderPad:~0,%scanHeaderTrim%!"
echo !scanHeaderPad!!scanNow!
echo !scanLine!
rem display all rows
if exist "!scanAllRows!" (
	for /f "usebackq tokens=*" %%a in ("!scanAllRows!") do set "hasRows=1"
)
if defined hasRows (
	type "!scanAllRows!"
) else (
	echo No vulnerabilities found.
)
rem compute combined summary
set /a scanCritical=0
set /a scanHigh=0
set /a scanMedium=0
set /a scanLow=0
for /f "usebackq tokens=2" %%s in ("!scanAllRows!") do (
	if "%%s"=="C" set /a scanCritical+=1
	if "%%s"=="H" set /a scanHigh+=1
	if "%%s"=="M" set /a scanMedium+=1
	if "%%s"=="L" set /a scanLow+=1
)
set /a scanTotal=!scanCritical! + !scanHigh! + !scanMedium! + !scanLow!
rem compute duration from %TIME% (no extra powershell call)
set "scanDuration="
set "scanEndTime=%TIME: =0%"
set /a "scanEndSec=(1!scanEndTime:~0,2!-100)*3600+(1!scanEndTime:~3,2!-100)*60+(1!scanEndTime:~6,2!-100)" 2>nul
if defined scanStartSec if defined scanEndSec (
	set /a scanDurationSec=!scanEndSec! - !scanStartSec!
	set "scanDuration=!scanDurationSec!s"
	if !scanDurationSec! GEQ 60 (
		set /a scanDurationMin=!scanDurationSec! / 60
		set /a scanDurationRemSec=!scanDurationSec! %% 60
		set "scanDuration=!scanDurationMin!m !scanDurationRemSec!s"
	)
)
echo !scanLine!
if !scanTotal! GTR 0 (
	echo Summary: !scanTotal! vulnerabilities ^(CRITICAL: !scanCritical!, HIGH: !scanHigh!, MEDIUM: !scanMedium!, LOW: !scanLow!^) [!scanDuration!]
) else (
	echo Summary: 0 vulnerabilities [!scanDuration!]
)
echo !scanLine!
if defined scanNote echo %CB_LINEHEADER%!scanNote!
rem print verbose post-messages
if /I "!CB_CONTAINER_VERBOSE!"=="true" type "!scanVerbosePost!" 2>nul
del /f /q "!scanAllRows!" 2>nul
del /f /q "!scanVerbosePre!" 2>nul
del /f /q "!scanVerbosePost!" 2>nul
exit /b 0

:SCAN_SINGLE_IMAGE
rem resolve image
set "CB_CONTAINER_RESOLVED_IMAGE="
set "CB_CONTAINER_START_IMAGE=!CB_SCAN_CURRENT!"
call :RESOLVE_IMAGE
if not defined CB_CONTAINER_RESOLVED_IMAGE (
	set "scanCheckColon=!CB_SCAN_CURRENT::=!"
	if not "!scanCheckColon!"=="!CB_SCAN_CURRENT!" (
		if /I "!CB_CONTAINER_VERBOSE!"=="true" echo %CB_LINEHEADER%Image '!CB_SCAN_CURRENT!' not found locally, pulling... >> "!scanVerbosePre!"
		call !CB_CONTAINER_RUNTIME! pull !CB_SCAN_CURRENT! >nul 2>nul
		if not errorlevel 1 set "CB_CONTAINER_RESOLVED_IMAGE=!CB_SCAN_CURRENT!"
	)
)
if not defined CB_CONTAINER_RESOLVED_IMAGE (
	echo %CB_LINEHEADER%Image '!CB_SCAN_CURRENT!' not found.>&2
	exit /b 1
)
rem resolve image ID — pull first if image not in local store
set "scanImageId="
set "CB_SCAN_TMPFILE=!CB_CONTAINER_TEMP!\cb-scan-id-%RANDOM%%RANDOM%.tmp"
call %CB_CONTAINER_RUNTIME% images --format "!CB_FMT_SCAN_ID!" --filter "reference=!CB_CONTAINER_RESOLVED_IMAGE!" >"!CB_SCAN_TMPFILE!" 2>nul
for /f "usebackq tokens=*" %%a in ("!CB_SCAN_TMPFILE!") do if not defined scanImageId set "scanImageId=%%a"
del /f /q "!CB_SCAN_TMPFILE!" 2>nul
if defined scanImageId goto SCAN_ID_REPULL
echo %CB_LINEHEADER%Image '!CB_CONTAINER_RESOLVED_IMAGE!' not found locally, pulling...
call !CB_CONTAINER_RUNTIME! pull !CB_CONTAINER_RESOLVED_IMAGE! >nul 2>nul
if not errorlevel 1 goto SCAN_ID_REPULL
if not defined CB_REGISTRY_URL_ENV goto SCAN_ID_SLUG
if not defined CB_REGISTRY_USER goto SCAN_ID_SLUG
if not defined CB_REGISTRY_PASSWORD goto SCAN_ID_SLUG
set "scanRegHost=!CB_REGISTRY_URL_ENV:https://=!"
set "scanRegHost=!scanRegHost:http://=!"
for /f "tokens=1 delims=/" %%h in ("!scanRegHost!") do set "scanRegHost=%%h"
call !CB_CONTAINER_RUNTIME! login --username "!CB_REGISTRY_USER!" --password "!CB_REGISTRY_PASSWORD!" !scanRegHost! >nul 2>nul
set "CB_SCAN_FULLREF=!scanRegHost!/!CB_CONTAINER_RESOLVED_IMAGE!"
call !CB_CONTAINER_RUNTIME! pull !CB_SCAN_FULLREF! >nul 2>nul
if errorlevel 1 goto SCAN_ID_SLUG
set "CB_CONTAINER_RESOLVED_IMAGE=!CB_SCAN_FULLREF!"
:SCAN_ID_REPULL
set "CB_SCAN_TMPFILE=!CB_CONTAINER_TEMP!\cb-scan-id-%RANDOM%%RANDOM%.tmp"
call %CB_CONTAINER_RUNTIME% images --format "!CB_FMT_SCAN_ID!" --filter "reference=!CB_CONTAINER_RESOLVED_IMAGE!" >"!CB_SCAN_TMPFILE!" 2>nul
for /f "usebackq tokens=*" %%a in ("!CB_SCAN_TMPFILE!") do if not defined scanImageId set "scanImageId=%%a"
del /f /q "!CB_SCAN_TMPFILE!" 2>nul
:SCAN_ID_SLUG
if not defined scanImageId set "scanImageId=!CB_CONTAINER_RESOLVED_IMAGE:/=-!"
set "scanImageId=!scanImageId::=-!"
rem separate cache entry for an SBOM based scan
if defined CB_SCAN_SBOM set "scanImageId=!saCacheId!"
rem get image creation timestamp for cache validation (format: YYYY-MM-DD HH:MM:SS ...)
set "scanImageCreated="
set "CB_SCAN_CREATED_TMP=!CB_CONTAINER_TEMP!\cb-scan-created-%RANDOM%%RANDOM%.tmp"
call !CB_CONTAINER_RUNTIME! images --format "!CB_FMT_CREATED!" --filter "reference=!CB_CONTAINER_RESOLVED_IMAGE!" > "!CB_SCAN_CREATED_TMP!" 2>nul
for /f "usebackq tokens=1,2" %%a in ("!CB_SCAN_CREATED_TMP!") do if not defined scanImageCreated (
	set "scanCreatedDate=%%a"
	set "scanCreatedTime=%%b"
)
del /f /q "!CB_SCAN_CREATED_TMP!" 2>nul
rem normalize to YYYYMMDD-HHmmss by stripping dashes and colons
if defined scanCreatedDate if defined scanCreatedTime (
	set "scanCreatedDate=!scanCreatedDate:-=!"
	set "scanCreatedTime=!scanCreatedTime::=!"
	set "scanImageCreated=!scanCreatedDate!-!scanCreatedTime!"
)
if /I "!CB_CONTAINER_VERBOSE!"=="true" if defined scanImageCreated echo %CB_LINEHEADER%Image created: !scanImageCreated! >> "!scanVerbosePre!"
set "scanRowsSuffix="
if /I "!CB_CONTAINER_WIDE!"=="true" set "scanRowsSuffix=-wide"
rem find newest cached json for this image (skip if --force)
set "scanJson="
set "scanRows="
set "scanCacheValid=false"
if /I "!CB_CONTAINER_FORCE!"=="true" (
	del /f /q "!CB_CONTAINER_TEMP!\!scanImageId!-*-trivy.json" 2>nul
	del /f /q "!CB_CONTAINER_TEMP!\!scanImageId!-*-trivy*.rows" 2>nul
	if /I "!CB_CONTAINER_VERBOSE!"=="true" echo %CB_LINEHEADER%Force scan, cache cleared for '!CB_CONTAINER_RESOLVED_IMAGE!'. >> "!scanVerbosePre!"
)
if /I "!CB_CONTAINER_FORCE!"=="true" goto SCAN_CACHE_END
for /f "tokens=*" %%f in ('dir /b /o-n "!CB_CONTAINER_TEMP!\!scanImageId!-*-trivy.json" 2^>nul') do (
	if not defined scanJson (
		set "scanJson=!CB_CONTAINER_TEMP!\%%f"
		rem extract timestamp from filename: <imageId>-<TIMESTAMP>-trivy.json
		set "scanCacheTs=%%f"
		set "scanCacheTs=!scanCacheTs:%scanImageId%-=!"
		set "scanCacheTs=!scanCacheTs:-trivy.json=!"
		rem check day boundary: cache from a previous day is expired
		set "scanCacheDay=!scanCacheTs:~0,8!"
		set "scanToday=!scanTimestamp:~0,8!"
		set "_cacheExpired=false"
		set "_cacheNewer=false"
		if not "!scanCacheDay!"=="!scanToday!" set "_cacheExpired=true"
		if defined scanImageCreated if "!scanImageCreated!" GTR "!scanCacheTs!" if "!_cacheExpired!"=="false" set "_cacheNewer=true"
		if "!_cacheExpired!"=="true" (
			if /I "!CB_CONTAINER_VERBOSE!"=="true" echo %CB_LINEHEADER%Cache expired ^(from !scanCacheDay!, today !scanToday!^), rescanning. >> "!scanVerbosePre!"
			del /f /q "!scanJson!" 2>nul
			del /f /q "!CB_CONTAINER_TEMP!\!scanImageId!-!scanCacheTs!-trivy*.rows" 2>nul
			del /f /q "!CB_CONTAINER_TEMP!\!scanImageId!-!scanCacheTs!-trivy*.counts" 2>nul
			set "scanJson="
		)
		if "!_cacheNewer!"=="true" (
			if /I "!CB_CONTAINER_VERBOSE!"=="true" echo %CB_LINEHEADER%Image is newer than cache ^(!scanImageCreated! ^> !scanCacheTs!^), rescanning. >> "!scanVerbosePre!"
			del /f /q "!scanJson!" 2>nul
			del /f /q "!CB_CONTAINER_TEMP!\!scanImageId!-!scanCacheTs!-trivy*.rows" 2>nul
			del /f /q "!CB_CONTAINER_TEMP!\!scanImageId!-!scanCacheTs!-trivy*.counts" 2>nul
			set "scanJson="
		)
		if defined scanJson set "scanCacheValid=true"
	)
)
:SCAN_CACHE_END
rem set filenames: reuse cached timestamp or use current
if defined scanJson (
	set "scanRows=!CB_CONTAINER_TEMP!\!scanImageId!-!scanCacheTs!-trivy!scanRowsSuffix!.rows"
) else (
	set "scanJson=!CB_CONTAINER_TEMP!\!scanImageId!-!scanTimestamp!-trivy.json"
	set "scanRows=!CB_CONTAINER_TEMP!\!scanImageId!-!scanTimestamp!-trivy!scanRowsSuffix!.rows"
)
rem use cached result if rows file exists
if "!scanCacheValid!"=="true" if exist "!scanRows!" (
	if /I "!CB_CONTAINER_VERBOSE!"=="true" echo %CB_LINEHEADER%Using cached scan for '!CB_CONTAINER_RESOLVED_IMAGE!'. >> "!scanVerbosePre!"
	set "scanRowsCsv=!scanJson:.json=.csv.rows!"
	set "scanRowsToUse=!scanRows!"
	if /I "!CB_CONTAINER_CSV!"=="true" if exist "!scanRowsCsv!" set "scanRowsToUse=!scanRowsCsv!"
	type "!scanRowsToUse!" >> "!scanAllRows!"
	goto :eof
)
if not defined CB_SCAN_SBOM if /I "!CB_CONTAINER_VERBOSE!"=="true" if not exist "!scanJson!" echo %CB_LINEHEADER%trivy image --quiet --format json !CB_CONTAINER_RESOLVED_IMAGE! >> "!scanVerbosePre!"
if /I "!CB_CONTAINER_VERBOSE!"=="true" if exist "!scanJson!" echo %CB_LINEHEADER%Using cached scan result for '!CB_CONTAINER_RESOLVED_IMAGE!', reformatting. >> "!scanVerbosePre!"
rem scan only if json not already cached; trivy writes to a temporary file, so an aborted
rem or failed scan never ends up in the cache (an SBOM scan skips the image scan)
set "scanJsonOut=!scanJson!"
if exist "!scanJson!" goto SCAN_SINGLE_RESULT
set "scanJsonOut=!scanJson!.tmp"
if defined CB_SCAN_SBOM (call trivy sbom --quiet --format json "!CB_SCAN_SBOM!" 2>"!scanJson!.err" > "!scanJsonOut!") else (call trivy image --quiet --format json !CB_CONTAINER_RESOLVED_IMAGE! 2>"!scanJson!.err" > "!scanJsonOut!")
:SCAN_SINGLE_RESULT
set "scanJsonHasContent="
if exist "!scanJsonOut!" for /f "usebackq" %%a in ("!scanJsonOut!") do set "scanJsonHasContent=1"
if not defined scanJsonHasContent if not defined CB_SCAN_SBOM (
	rem direct trivy scan failed - fall back to runtime save (handles nerdctl/containerd images)
	del /f /q "!scanJsonOut!" 2>nul
	set "scanJsonOut=!scanJson!.tmp"
	echo %CB_LINEHEADER%Saving '!CB_CONTAINER_RESOLVED_IMAGE!' via '!CB_CONTAINER_RUNTIME! save' for trivy scan ^(this may take a while^)...
	set "trivySaveTar=!CB_CONTAINER_TEMP!\!scanImageId!-save.tar"
	call !CB_CONTAINER_RUNTIME! save !CB_CONTAINER_RESOLVED_IMAGE! -o "!trivySaveTar!" 2>nul
	set "trivySaveOk="
	if exist "!trivySaveTar!" for /f "usebackq" %%a in ("!trivySaveTar!") do set "trivySaveOk=1"
	if defined trivySaveOk (
		trivy image --quiet --format json --input "!trivySaveTar!" 2>"!scanJson!.err" > "!scanJsonOut!"
	)
	del /f /q "!trivySaveTar!" 2>nul
	set "scanJsonHasContent="
	if exist "!scanJsonOut!" for /f "usebackq" %%a in ("!scanJsonOut!") do set "scanJsonHasContent=1"
)
if defined scanJsonHasContent if not "!scanJsonOut!"=="!scanJson!" (
	move /y "!scanJsonOut!" "!scanJson!" >nul 2>nul
	if not exist "!scanJson!" set "scanJsonHasContent="
)
if not defined scanJsonHasContent (
	del /f /q "!scanJsonOut!" 2>nul
	rem a failed SBOM scan is not reported, the caller scans the image instead
	if not defined CB_SCAN_SBOM echo %CB_LINEHEADER%Trivy scan failed for '!CB_CONTAINER_RESOLVED_IMAGE!'.
	if not defined CB_SCAN_SBOM if exist "!scanJson!.err" type "!scanJson!.err"
	del /f /q "!scanJson!.err" 2>nul
	del /f /q "!scanAllRows!" "!scanVerbosePre!" "!scanVerbosePost!" 2>nul
	exit /b 1
)
del /f /q "!scanJson!.err" 2>nul
rem format results: generate normal rows, wide rows, csv rows, and counts in a single powershell call
set "scanRowsNormal=!scanJson:.json=.rows!"
set "scanRowsWide=!scanJson:.json=-wide.rows!"
set "scanRowsCsv=!scanJson:.json=.csv.rows!"
set "scanCounts=!scanJson:.json=.counts!"
powershell -NoProfile -Command "function tl($s,$m){if($s.Length -le $m){return $s}; return '..'+$s.Substring($s.Length-$m+2)}; $sc=@{CRITICAL='C';HIGH='H';MEDIUM='M';LOW='L'}; $so=@{CRITICAL=1;HIGH=2;MEDIUM=3;LOW=4}; $d=Get-Content '!scanJson!' -Raw|ConvertFrom-Json; $nl=@(); $wl=@(); $cl=@(); $idx=0; $cc=0;$hc=0;$mc=0;$lc=0; foreach($r in $d.Results){$t=$r.Target; if($r.Vulnerabilities){foreach($v in $r.Vulnerabilities){$s=$v.Severity; $sv=if($sc.ContainsKey($s)){$sc[$s]}else{'?'}; $ord=if($so.ContainsKey($s)){$so[$s]}else{5}; switch($sv){'C'{$cc++}'H'{$hc++}'M'{$mc++}'L'{$lc++}}; $p=$v.PkgName; $iv=$v.InstalledVersion; $fixes=@(if($v.FixedVersion){($v.FixedVersion -split ', *')}else{'-'}); $nl+=,[PSCustomObject]@{O=$ord;I=$idx;S=0;L=('{0,-22} {1,-4} {2,-30} {3,-14} {4,-14} {5}' -f $v.VulnerabilityID,$sv,(tl $p 28),(tl $iv 12),(tl $fixes[0] 12),$t)}; $wl+=,[PSCustomObject]@{O=$ord;I=$idx;S=0;L=('{0,-22} {1,-4} {2,-42} {3,-30} {4,-30} {5}' -f $v.VulnerabilityID,$sv,(tl $p 40),$iv,$fixes[0],$t)}; $cl+=,[PSCustomObject]@{O=$ord;I=$idx;L=$v.VulnerabilityID+';'+$s+';'+$p+';'+$iv+';'+($fixes -join '/')+';'+$t}; for($fi=1;$fi -lt $fixes.Count;$fi++){$nl+=,[PSCustomObject]@{O=$ord;I=$idx;S=$fi;L=('{0,-22} {1,-4} {2,-30} {3,-14} {4,-14}' -f '','','','',(tl $fixes[$fi] 12))}; $wl+=,[PSCustomObject]@{O=$ord;I=$idx;S=$fi;L=('{0,-22} {1,-4} {2,-42} {3,-30} {4,-30}' -f '','','','',$fixes[$fi])}}; $idx++}}}; $nl|Sort-Object O,I,S|ForEach-Object{$_.L}|Out-File -Encoding ASCII '!scanRowsNormal!'; $wl|Sort-Object O,I,S|ForEach-Object{$_.L}|Out-File -Encoding ASCII '!scanRowsWide!'; $cl|Sort-Object O,I|ForEach-Object{$_.L}|Out-File -Encoding ASCII '!scanRowsCsv!'; '{0} {1} {2} {3} {4}' -f ($cc+$hc+$mc+$lc),$cc,$hc,$mc,$lc|Out-File -Encoding ASCII '!scanCounts!'"
if /I "!CB_CONTAINER_CSV!"=="true" (type "!scanRowsCsv!" >> "!scanAllRows!") else (type "!scanRows!" >> "!scanAllRows!")
if /I "!CB_CONTAINER_VERBOSE!"=="true" echo %CB_LINEHEADER%Scan result stored in !scanRows! >> "!scanVerbosePost!"
if /I "!CB_CONTAINER_VERBOSE!"=="true" echo %CB_LINEHEADER%Scan json stored in !scanJson! >> "!scanVerbosePost!"
goto :eof


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:_INFO -stop a running container by name, image name, or id
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:STOP_CONTAINER
set "findInput=!CB_CONTAINER_STOP_TARGET!"
call :FIND_RUNNING_CONTAINER
if defined FOUND_CID goto STOP_EXECUTE
set "CB_CONTAINER_START_IMAGE=!CB_CONTAINER_STOP_TARGET!"
call :RESOLVE_IMAGE
if defined CB_CONTAINER_RESOLVED_IMAGE (
	echo %CB_LINEHEADER%No running container found for '!CB_CONTAINER_STOP_TARGET!'.
) else (
	echo %CB_LINEHEADER%Image '!CB_CONTAINER_STOP_TARGET!' not found.
)
exit /b 1
:STOP_EXECUTE
set "shortStopId=!FOUND_CID:~0,12!"
if defined FOUND_IMAGE (
	echo %CB_LINEHEADER%Stopping container from '!FOUND_IMAGE!' ^(id: !shortStopId!^)...
) else (
	echo %CB_LINEHEADER%Stopping container !shortStopId!...
)
%CB_CONTAINER_RUNTIME% stop !FOUND_CID! >nul
if errorlevel 1 (
	echo %CB_LINEHEADER%Failed to stop container !shortStopId!.
	exit /b 1
)
echo %CB_LINEHEADER%Container stopped ^(id: !shortStopId!^).
exit /b 0


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:_INFO -trim leading and trailing spaces from a variable
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:TRIM
for /f "tokens=* delims= " %%x in ("!%~1!") do set "%~1=%%x"
:TRIM_LOOP
if "!%~1:~-1!"==" " set "%~1=!%~1:~0,-1!" & goto TRIM_LOOP
goto :eof


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:_INFO -list tags from a remote Docker Registry v2
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:LIST_REMOTE_IMAGES
if not defined CB_CONTAINER_LIST_FILTER (
	echo %CB_LINEHEADER%Repository name required for remote listing.
	echo %CB_LINEHEADER%Usage: %PN% --list ^<repository^> --registry ^<url^>
	exit /b 1
)
if not defined CB_REGISTRY_USER (
	echo %CB_LINEHEADER%Registry credentials not set. Set CB_REGISTRY_USER and CB_REGISTRY_PASSWORD.
	exit /b 1
)
if not defined CB_REGISTRY_PASSWORD (
	echo %CB_LINEHEADER%Registry credentials not set. Set CB_REGISTRY_USER and CB_REGISTRY_PASSWORD.
	exit /b 1
)
set "regRepo=!CB_CONTAINER_LIST_FILTER!"
set "regTagFilter="
set "regRepoCheck=!regRepo::=!"
if not "!regRepoCheck!"=="!regRepo!" (
	set "regTagFilter=!regRepo!"
	call set "regTagFilter=%%regTagFilter:*:=%%"
	for /f "tokens=1 delims=:" %%a in ("!regRepo!") do set "regRepo=%%a"
)
set "regHost=!CB_REGISTRY_URL!"
set "regHost=!regHost:https://=!"
set "regHost=!regHost:http://=!"
for /f "tokens=1 delims=/" %%h in ("!regHost!") do set "regHost=%%h"
rem compute day-scoped cache key
set "regCacheSlug=!regHost!-!regRepo!"
if defined regTagFilter set "regCacheSlug=!regCacheSlug!-!regTagFilter!"
set "regCacheSlug=!regCacheSlug:/=-!"
set "regCacheSlug=!regCacheSlug::=-!"
set "regCacheSlug=!regCacheSlug:.=-!"
set "regCacheSlug=!regCacheSlug:@=-!"
rem get current date/time (used for cache key and header)
set "CB_REGLIST_DATE_TMP=!CB_CONTAINER_TEMP!\cb-reglist-date-%RANDOM%%RANDOM%.tmp"
powershell -NoProfile -Command "$n=Get-Date; $n.ToString('yyyyMMdd'); $n.ToString('yyyy-MM-dd HH:mm:ss')" > "!CB_REGLIST_DATE_TMP!" 2>nul
set /a regDateLine=0
set "regToday="
set "cbNow="
for /f "usebackq tokens=*" %%t in ("!CB_REGLIST_DATE_TMP!") do (
	set /a regDateLine+=1
	if !regDateLine! EQU 1 set "regToday=%%t"
	if !regDateLine! EQU 2 set "cbNow=%%t"
)
del /f /q "!CB_REGLIST_DATE_TMP!" 2>nul
if not defined regToday set "regToday=00000000"
if not defined cbNow set "cbNow=%DATE% %TIME:~0,8%"
set "regCacheFile=!CB_CONTAINER_TEMP!\reglist-!regCacheSlug!-!regToday!.cache"
rem clear cache on --force
if /I "!CB_CONTAINER_FORCE!"=="true" (
	del /f /q "!CB_CONTAINER_TEMP!\reglist-!regCacheSlug!-*.cache" 2>nul
	if /I "!CB_CONTAINER_VERBOSE!"=="true" echo %CB_LINEHEADER%Force refresh, cache cleared for '!regRepo!'.
)
rem check cache
set "regCacheHit=false"
if exist "!regCacheFile!" for /f "usebackq" %%a in ("!regCacheFile!") do set "regCacheHit=true"
if /I not "!regCacheHit!"=="true" goto REGLIST_CACHE_MISS
if /I "!CB_CONTAINER_VERBOSE!"=="true" echo %CB_LINEHEADER%Using cached listing for '!regRepo!'.
set "regTagCount=0"
for /f "usebackq tokens=*" %%a in ("!regCacheFile!") do set /a regTagCount+=1
set "CB_REGLIST_TMP=!regCacheFile!"
goto REG_LIST_HEADER
:REGLIST_CACHE_MISS
set "CB_REGLIST_TMP=!CB_CONTAINER_TEMP!\cb-reglist-%RANDOM%%RANDOM%.tmp"
powershell -NoProfile -Command ^
  "$ErrorActionPreference='Stop'; " ^
  "$url='!CB_REGISTRY_URL!'; $repo='!regRepo!'; $tagFilter='!regTagFilter!'; " ^
  "$user='!CB_REGISTRY_USER!'; $pass='!CB_REGISTRY_PASSWORD!'; " ^
  "$pair=[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(\"${user}:${pass}\")); " ^
  "$basicH=@{Authorization=\"Basic $pair\"}; " ^
  "try { $r=Invoke-WebRequest -Uri \"$url/v2/\" -Headers $basicH -UseBasicParsing -ErrorAction Stop; $authH=$basicH } " ^
  "catch { " ^
  "  $wwwAuth=''; try{$wwwAuth=$_.Exception.Response.Headers['Www-Authenticate']}catch{}; " ^
  "  if($wwwAuth -match '^Basic '){$authH=$basicH} " ^
  "  elseif($wwwAuth -match 'realm=\"([^\"]+)\"'){ " ^
  "    $realm=$Matches[1]; $svc=''; if($wwwAuth -match 'service=\"([^\"]+)\"'){$svc=$Matches[1]}; " ^
  "    $tokUrl=\"${realm}?service=${svc}&scope=repository:${repo}:pull\"; " ^
  "    $tokResp=Invoke-RestMethod -Uri $tokUrl -Headers $basicH; " ^
  "    $tok=if($tokResp.token){$tokResp.token}else{$tokResp.access_token}; " ^
  "    $authH=@{Authorization=\"Bearer $tok\"} " ^
  "  } else{Write-Error 'Auth failed';exit 1} " ^
  "}; " ^
  "$tags=(Invoke-RestMethod -Uri \"$url/v2/$repo/tags/list\" -Headers $authH).tags; " ^
  "if($tagFilter){ $tags=@($tags|Where-Object{$_ -like \"${tagFilter}*\"}) }; " ^
  "if(-not $tags -or $tags.Count -eq 0){Write-Output 'NO_TAGS'; exit 0}; " ^
  "foreach($tag in $tags){ " ^
  "  $mf=Invoke-RestMethod -Uri \"$url/v2/$repo/manifests/$tag\" -Headers ($authH+@{Accept='application/vnd.docker.distribution.manifest.v2+json, application/vnd.oci.image.manifest.v1+json'}) -ErrorAction SilentlyContinue; " ^
  "  if($mf.mediaType -match 'manifest\.list|index'){ " ^
  "    $amd=$mf.manifests|Where-Object{$_.platform.os -eq 'linux' -and $_.platform.architecture -eq 'amd64'}|Select-Object -First 1; " ^
  "    if($amd){$mf=Invoke-RestMethod -Uri \"$url/v2/$repo/manifests/$($amd.digest)\" -Headers ($authH+@{Accept='application/vnd.docker.distribution.manifest.v2+json, application/vnd.oci.image.manifest.v1+json'}) -ErrorAction SilentlyContinue} " ^
  "  }; " ^
  "  $cfgDigest=$mf.config.digest; " ^
  "  $totalSize=0; foreach($l in $mf.layers){$totalSize+=$l.size}; $totalSize+=$mf.config.size; " ^
  "  $imgId='-'; if($cfgDigest){$imgId=$cfgDigest.Replace('sha256:','').Substring(0,12)}; " ^
  "  $created='-'; " ^
  "  if($cfgDigest){ " ^
  "    try{ $cfg=Invoke-RestMethod -Uri \"$url/v2/$repo/blobs/$cfgDigest\" -Headers $authH -ErrorAction SilentlyContinue; " ^
  "      if($cfg.created){$created=$cfg.created.Substring(0,16).Replace('T',' ')} }catch{} " ^
  "  }; " ^
  "  $sz='-'; " ^
  "  if($totalSize -gt 1073741824){$sz='{0:F1}GB' -f ($totalSize/1073741824)} " ^
  "  elseif($totalSize -gt 1048576){$sz='{0:F1}MB' -f ($totalSize/1048576)} " ^
  "  elseif($totalSize -gt 0){$sz='{0:F1}KB' -f ($totalSize/1024)}; " ^
  "  Write-Output \"$imgId|$created|$sz|${repo}:${tag}\" " ^
  "}" > "!CB_REGLIST_TMP!" 2>nul
rem check for errors or empty result
set "regTagCount=0"
set "regNoTags=false"
for /f "usebackq tokens=*" %%a in ("!CB_REGLIST_TMP!") do (
	if "%%a"=="NO_TAGS" (set "regNoTags=true") else (set /a regTagCount+=1)
)
if /I "!regNoTags!"=="true" (
	echo %CB_LINEHEADER%No tags found for '!regRepo!' on !CB_REGISTRY_URL!.
	del /f /q "!CB_REGLIST_TMP!" 2>nul
	exit /b 1
)
if !regTagCount! EQU 0 (
	echo %CB_LINEHEADER%Failed to list tags for '!regRepo!' on !CB_REGISTRY_URL!.
	del /f /q "!CB_REGLIST_TMP!" 2>nul
	exit /b 1
)
rem save to cache
copy /y "!CB_REGLIST_TMP!" "!regCacheFile!" >nul 2>nul
:REG_LIST_HEADER
rem print header
if /I "!CB_CONTAINER_CSV!"=="true" (
	echo IMAGE ID;CONTAINER ID;CREATED;STARTED;SIZE;TAG
	goto REG_LIST_HEADER_DONE
)
echo %CB_LINE%
set "headerLeft=IMAGE ID      CONTAINER ID  CREATED           STARTED           SIZE     TAG"
set "headerRight=!cbNow! - !regTagCount! tag(s) [!regHost!]"
set "headerPad=                                                                                                                        "
set "headerFull=!headerLeft!!headerPad!"
set "headerFull=!headerFull:~0,120!"
call :STRLEN headerRight headerRightLen
set /a headerTrim=120 - !headerRightLen!
call set "headerFull=%%headerFull:~0,!headerTrim!%%"
set "headerFull=!headerFull!!headerRight!"
echo !headerFull!
echo %CB_LINE%
:REG_LIST_HEADER_DONE
rem print image lines
for /f "usebackq tokens=1,2,3,4 delims=|" %%a in ("!CB_REGLIST_TMP!") do (
	if /I "!CB_CONTAINER_CSV!"=="true" (
		echo %%a;-;%%b;-;%%c;%%d
	) else (
		set "rl1=%%a              "
		set "rl1=!rl1:~0,14!"
		set "rl2=-              "
		set "rl2=!rl2:~0,14!"
		set "rl3=%%b"
		set "rl3=!rl3!                  "
		set "rl3=!rl3:~0,18!"
		set "rl4=-                  "
		set "rl4=!rl4:~0,18!"
		set "rl5=%%c         "
		set "rl5=!rl5:~0,9!"
		echo !rl1!!rl2!!rl3!!rl4!!rl5!%%d
	)
)
rem only delete the temp file, not the cache
if /I "!regCacheHit!"=="false" del /f /q "!CB_REGLIST_TMP!" 2>nul
exit /b 0


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:_INFO -scan remote image(s) with trivy via registry credentials
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:SCAN_REMOTE_IMAGES
call :DETECT_TRIVY
if errorlevel 1 exit /b 1
if not defined CB_REGISTRY_USER (
	echo %CB_LINEHEADER%Registry credentials not set. Set CB_REGISTRY_USER and CB_REGISTRY_PASSWORD.
	exit /b 1
)
if not defined CB_REGISTRY_PASSWORD (
	echo %CB_LINEHEADER%Registry credentials not set. Set CB_REGISTRY_USER and CB_REGISTRY_PASSWORD.
	exit /b 1
)
set "regHost=!CB_REGISTRY_URL!"
set "regHost=!regHost:https://=!"
set "regHost=!regHost:http://=!"
for /f "tokens=1 delims=/" %%h in ("!regHost!") do set "regHost=%%h"
rem determine if single tagged image or multi-target
set "scanRemoteInput=!CB_CONTAINER_SCAN_TARGET!"
set "scanRemoteHasColon=false"
set "scanRemoteCheckColon=!scanRemoteInput::=!"
if not "!scanRemoteCheckColon!"=="!scanRemoteInput!" set "scanRemoteHasColon=true"
set "scanRemoteHasComma=false"
set "scanRemoteCheckComma=!scanRemoteInput:,=!"
if not "!scanRemoteCheckComma!"=="!scanRemoteInput!" set "scanRemoteHasComma=true"
rem single tagged image: detailed CVE output
if /I "!scanRemoteHasColon!"=="true" if /I "!scanRemoteHasComma!"=="false" if /I not "!CB_CONTAINER_ALL!"=="true" goto SCAN_REMOTE_SINGLE
rem multi-target or repo scan: list-style output
goto SCAN_REMOTE_MULTI
:SCAN_REMOTE_SINGLE
rem get timestamp
set "CB_REGSCAN_TS_TMP=!CB_CONTAINER_TEMP!\cb-regscan-ts-%RANDOM%%RANDOM%.tmp"
powershell -NoProfile -Command "$n=Get-Date; $n.ToString('yyyyMMdd-HHmmss'); $n.ToString('yyyy-MM-dd HH:mm:ss')" > "!CB_REGSCAN_TS_TMP!" 2>nul
set /a regscanTsLine=0
for /f "usebackq tokens=*" %%t in ("!CB_REGSCAN_TS_TMP!") do (
	set /a regscanTsLine+=1
	if !regscanTsLine! EQU 1 set "scanTimestamp=%%t"
	if !regscanTsLine! EQU 2 set "scanNow=%%t"
)
del /f /q "!CB_REGSCAN_TS_TMP!" 2>nul
if not defined scanTimestamp set "scanTimestamp=00000000-000000"
if not defined scanNow set "scanNow=%DATE% %TIME:~0,8%"
set "scanStartTime=%TIME: =0%"
set /a "scanStartSec=(1!scanStartTime:~0,2!-100)*3600+(1!scanStartTime:~3,2!-100)*60+(1!scanStartTime:~6,2!-100)" 2>nul
set "remoteRef=!regHost!/!scanRemoteInput!"
rem get image ID from registry manifest
set "scanImageId="
set "CB_REGID_TMP=!CB_CONTAINER_TEMP!\cb-regid-%RANDOM%%RANDOM%.tmp"
set "scanRemoteRepo=!scanRemoteInput!"
for /f "tokens=1 delims=:" %%r in ("!scanRemoteRepo!") do set "scanRemoteRepo=%%r"
set "scanRemoteTag=!scanRemoteInput!"
for /f "tokens=2 delims=:" %%t in ("!scanRemoteTag!") do set "scanRemoteTag=%%t"
powershell -NoProfile -Command ^
  "$pair=[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('!CB_REGISTRY_USER!:!CB_REGISTRY_PASSWORD!')); " ^
  "$basicH=@{Authorization=\"Basic $pair\"}; " ^
  "try { Invoke-WebRequest -Uri '!CB_REGISTRY_URL!/v2/' -Headers $basicH -UseBasicParsing -ErrorAction Stop | Out-Null; $authH=$basicH } " ^
  "catch { " ^
  "  $wwwAuth=''; try{$wwwAuth=$_.Exception.Response.Headers['Www-Authenticate']}catch{}; " ^
  "  if($wwwAuth -match '^Basic '){$authH=$basicH} " ^
  "  elseif($wwwAuth -match 'realm=\"([^\"]+)\"'){ " ^
  "    $realm=$Matches[1]; $svc=''; if($wwwAuth -match 'service=\"([^\"]+)\"'){$svc=$Matches[1]}; " ^
  "    $tok=(Invoke-RestMethod -Uri \"${realm}?service=${svc}&scope=repository:!scanRemoteRepo!:pull\" -Headers $basicH); " ^
  "    $t=if($tok.token){$tok.token}else{$tok.access_token}; $authH=@{Authorization=\"Bearer $t\"} " ^
  "  } else{exit 1} " ^
  "}; " ^
  "$r=Invoke-WebRequest -Uri '!CB_REGISTRY_URL!/v2/!scanRemoteRepo!/manifests/!scanRemoteTag!' -Headers ($authH+@{Accept='application/vnd.docker.distribution.manifest.v2+json'}) -UseBasicParsing; " ^
  "$digest=$r.Headers['Docker-Content-Digest']; " ^
  "if($digest){Write-Output ($digest -replace 'sha256:','').Substring(0,12)}else{Write-Output 'unknown'}" > "!CB_REGID_TMP!" 2>nul
for /f "usebackq tokens=*" %%a in ("!CB_REGID_TMP!") do if not defined scanImageId set "scanImageId=%%a"
del /f /q "!CB_REGID_TMP!" 2>nul
if not defined scanImageId set "scanImageId=unknown"
rem scan using trivy with registry credentials
set "scanAllRows=!CB_CONTAINER_TEMP!\cb-regscan-all-%RANDOM%%RANDOM%.tmp"
set "scanVerbosePre=!CB_CONTAINER_TEMP!\cb-regscan-vpre-%RANDOM%%RANDOM%.tmp"
set "scanVerbosePost=!CB_CONTAINER_TEMP!\cb-regscan-vpost-%RANDOM%%RANDOM%.tmp"
type nul > "!scanAllRows!"
type nul > "!scanVerbosePre!"
type nul > "!scanVerbosePost!"
rem check cache
set "scanJson="
set "scanCacheValid=false"
if /I "!CB_CONTAINER_FORCE!"=="true" (
	del /f /q "!CB_CONTAINER_TEMP!\!scanImageId!-*-trivy.json" 2>nul
	del /f /q "!CB_CONTAINER_TEMP!\!scanImageId!-*-trivy*.rows" 2>nul
	if /I "!CB_CONTAINER_VERBOSE!"=="true" echo %CB_LINEHEADER%Force scan, cache cleared for '!scanRemoteInput!'. >> "!scanVerbosePre!"
)
if /I "!CB_CONTAINER_FORCE!"=="true" goto REGSCAN_CACHE_END
for /f "tokens=*" %%f in ('dir /b /o-n "!CB_CONTAINER_TEMP!\!scanImageId!-*-trivy.json" 2^>nul') do (
	if not defined scanJson (
		set "scanJson=!CB_CONTAINER_TEMP!\%%f"
		set "scanCacheTs=%%f"
		set "scanCacheTs=!scanCacheTs:%scanImageId%-=!"
		set "scanCacheTs=!scanCacheTs:-trivy.json=!"
		set "scanCacheDay=!scanCacheTs:~0,8!"
		set "scanToday=!scanTimestamp:~0,8!"
		if not "!scanCacheDay!"=="!scanToday!" (
			del /f /q "!scanJson!" 2>nul
			del /f /q "!CB_CONTAINER_TEMP!\!scanImageId!-!scanCacheTs!-trivy*.rows" 2>nul
			del /f /q "!CB_CONTAINER_TEMP!\!scanImageId!-!scanCacheTs!-trivy*.counts" 2>nul
			set "scanJson="
		)
		if defined scanJson set "scanCacheValid=true"
	)
)
:REGSCAN_CACHE_END
if defined scanJson (
	set "scanRows=!CB_CONTAINER_TEMP!\!scanImageId!-!scanCacheTs!-trivy.rows"
	if /I "!CB_CONTAINER_WIDE!"=="true" set "scanRows=!CB_CONTAINER_TEMP!\!scanImageId!-!scanCacheTs!-trivy-wide.rows"
) else (
	set "scanJson=!CB_CONTAINER_TEMP!\!scanImageId!-!scanTimestamp!-trivy.json"
	set "scanRows=!CB_CONTAINER_TEMP!\!scanImageId!-!scanTimestamp!-trivy.rows"
	if /I "!CB_CONTAINER_WIDE!"=="true" set "scanRows=!CB_CONTAINER_TEMP!\!scanImageId!-!scanTimestamp!-trivy-wide.rows"
)
if "!scanCacheValid!"=="true" if exist "!scanRows!" (
	if /I "!CB_CONTAINER_VERBOSE!"=="true" echo %CB_LINEHEADER%Using cached scan for '!scanRemoteInput!'. >> "!scanVerbosePre!"
	type "!scanRows!" >> "!scanAllRows!"
	goto REGSCAN_SUMMARY
)
if not exist "!scanJson!" (
	rem write temp docker config with base64 credentials to avoid --username/--password flag issues in newer trivy
	set "trivyDockerDir=!CB_CONTAINER_TEMP!\trivy-docker-%RANDOM%%RANDOM%"
	mkdir "!trivyDockerDir!" 2>nul
	powershell -NoProfile -Command ^
	  "$pair=[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('!CB_REGISTRY_USER!:!CB_REGISTRY_PASSWORD!')); " ^
	  "[System.IO.File]::WriteAllText('!trivyDockerDir!\config.json', '{\"auths\":{\"!regHost!\":{\"auth\":\"' + $pair + '\"}}}')"
	set "trivyTimeout=!CB_TRIVY_TIMEOUT!"
	if not defined trivyTimeout set "trivyTimeout=30m"
	if /I "!CB_CONTAINER_VERBOSE!"=="true" echo %CB_LINEHEADER%Scanning remote image '!scanRemoteInput!' via trivy (this may take several minutes for large images)...
	if /I "!CB_CONTAINER_VERBOSE!"=="true" echo %CB_LINEHEADER%trivy image --quiet --format json --timeout !trivyTimeout! "!remoteRef!"
	set "DOCKER_CONFIG=!trivyDockerDir!"
	trivy image --quiet --format json --timeout "!trivyTimeout!" "!remoteRef!" 2>"!scanJson!.err" > "!scanJson!.tmp"
	set "DOCKER_CONFIG="
	rd /s /q "!trivyDockerDir!" 2>nul
)
rem trivy writes to a temporary file, so an aborted or failed scan never ends up in the cache
set "scanJsonTmpOk="
if exist "!scanJson!.tmp" for /f "usebackq" %%a in ("!scanJson!.tmp") do set "scanJsonTmpOk=1"
if defined scanJsonTmpOk move /y "!scanJson!.tmp" "!scanJson!" >nul 2>nul
del /f /q "!scanJson!.tmp" 2>nul
set "scanJsonHasContent="
if exist "!scanJson!" for /f "usebackq" %%a in ("!scanJson!") do set "scanJsonHasContent=1"
if not defined scanJsonHasContent (
	del /f /q "!scanJson!" 2>nul
	echo %CB_LINEHEADER%Trivy scan failed for '!remoteRef!'.
	if exist "!scanJson!.err" type "!scanJson!.err"
	del /f /q "!scanJson!.err" 2>nul
	del /f /q "!scanAllRows!" "!scanVerbosePre!" "!scanVerbosePost!" 2>nul
	exit /b 1
)
del /f /q "!scanJson!.err" 2>nul
rem format results (reuse same powershell as local scan)
set "scanRowsNormal=!scanJson:.json=.rows!"
set "scanRowsWide=!scanJson:.json=-wide.rows!"
set "scanCounts=!scanJson:.json=.counts!"
powershell -NoProfile -Command "function tl($s,$m){if($s.Length -le $m){return $s}; return '..'+$s.Substring($s.Length-$m+2)}; $sc=@{CRITICAL='C';HIGH='H';MEDIUM='M';LOW='L'}; $so=@{CRITICAL=1;HIGH=2;MEDIUM=3;LOW=4}; $d=Get-Content '!scanJson!' -Raw|ConvertFrom-Json; $nl=@(); $wl=@(); $idx=0; $cc=0;$hc=0;$mc=0;$lc=0; foreach($r in $d.Results){$t=$r.Target; if($r.Vulnerabilities){foreach($v in $r.Vulnerabilities){$s=$v.Severity; $sv=if($sc.ContainsKey($s)){$sc[$s]}else{'?'}; $ord=if($so.ContainsKey($s)){$so[$s]}else{5}; switch($sv){'C'{$cc++}'H'{$hc++}'M'{$mc++}'L'{$lc++}}; $p=$v.PkgName; $iv=$v.InstalledVersion; $fixes=@(if($v.FixedVersion){($v.FixedVersion -split ', *')}else{'-'}); $nl+=,[PSCustomObject]@{O=$ord;I=$idx;S=0;L=('{0,-22} {1,-4} {2,-30} {3,-14} {4,-14} {5}' -f $v.VulnerabilityID,$sv,(tl $p 28),(tl $iv 12),(tl $fixes[0] 12),$t)}; $wl+=,[PSCustomObject]@{O=$ord;I=$idx;S=0;L=('{0,-22} {1,-4} {2,-42} {3,-30} {4,-30} {5}' -f $v.VulnerabilityID,$sv,(tl $p 40),$iv,$fixes[0],$t)}; for($fi=1;$fi -lt $fixes.Count;$fi++){$nl+=,[PSCustomObject]@{O=$ord;I=$idx;S=$fi;L=('{0,-22} {1,-4} {2,-30} {3,-14} {4,-14}' -f '','','','',(tl $fixes[$fi] 12))}; $wl+=,[PSCustomObject]@{O=$ord;I=$idx;S=$fi;L=('{0,-22} {1,-4} {2,-42} {3,-30} {4,-30}' -f '','','','',$fixes[$fi])}}; $idx++}}}; $nl|Sort-Object O,I,S|ForEach-Object{$_.L}|Out-File -Encoding ASCII '!scanRowsNormal!'; $wl|Sort-Object O,I,S|ForEach-Object{$_.L}|Out-File -Encoding ASCII '!scanRowsWide!'; '{0} {1} {2} {3} {4}' -f ($cc+$hc+$mc+$lc),$cc,$hc,$mc,$lc|Out-File -Encoding ASCII '!scanCounts!'"
type "!scanRows!" >> "!scanAllRows!"
:REGSCAN_SUMMARY
rem print scan output (same format as local SCAN_CONTAINER)
set "scanLine=%CB_LINE%"
if /I "!CB_CONTAINER_WIDE!"=="true" set "scanLine=%CB_LINE_WIDE%"
if /I "!CB_CONTAINER_VERBOSE!"=="true" type "!scanVerbosePre!" 2>nul
echo !scanLine!
set "scanHeader=CVE ID                 SEV  PACKAGE                        INSTALLED      FIXED          TARGET"
set /a scanHeaderTrim=101
if /I "!CB_CONTAINER_WIDE!"=="true" set "scanHeader=CVE ID                 SEV  PACKAGE                                    INSTALLED                      FIXED                          TARGET"
if /I "!CB_CONTAINER_WIDE!"=="true" set /a scanHeaderTrim=177
set "scanHeaderSpaces=                                                                                                                                                                                        "
set "scanHeaderPad=!scanHeader!!scanHeaderSpaces!"
set "scanHeaderPad=!scanHeaderPad:~0,%scanHeaderTrim%!"
echo !scanHeaderPad!!scanNow!
echo !scanLine!
set "hasRows="
if exist "!scanAllRows!" for /f "usebackq tokens=*" %%a in ("!scanAllRows!") do set "hasRows=1"
if defined hasRows (
	type "!scanAllRows!"
) else (
	echo No vulnerabilities found.
)
set /a scanCritical=0
set /a scanHigh=0
set /a scanMedium=0
set /a scanLow=0
for /f "usebackq tokens=2" %%s in ("!scanAllRows!") do (
	if "%%s"=="C" set /a scanCritical+=1
	if "%%s"=="H" set /a scanHigh+=1
	if "%%s"=="M" set /a scanMedium+=1
	if "%%s"=="L" set /a scanLow+=1
)
set /a scanTotal=!scanCritical! + !scanHigh! + !scanMedium! + !scanLow!
set "scanDuration="
set "scanEndTime=%TIME: =0%"
set /a "scanEndSec=(1!scanEndTime:~0,2!-100)*3600+(1!scanEndTime:~3,2!-100)*60+(1!scanEndTime:~6,2!-100)" 2>nul
if defined scanStartSec if defined scanEndSec (
	set /a scanDurationSec=!scanEndSec! - !scanStartSec!
	set "scanDuration=!scanDurationSec!s"
	if !scanDurationSec! GEQ 60 (
		set /a scanDurationMin=!scanDurationSec! / 60
		set /a scanDurationRemSec=!scanDurationSec! %% 60
		set "scanDuration=!scanDurationMin!m !scanDurationRemSec!s"
	)
)
echo !scanLine!
if !scanTotal! GTR 0 (
	echo Summary: !scanTotal! vulnerabilities ^(CRITICAL: !scanCritical!, HIGH: !scanHigh!, MEDIUM: !scanMedium!, LOW: !scanLow!^) [!scanDuration!]
) else (
	echo Summary: 0 vulnerabilities [!scanDuration!]
)
echo !scanLine!
if /I "!CB_CONTAINER_VERBOSE!"=="true" type "!scanVerbosePost!" 2>nul
del /f /q "!scanAllRows!" 2>nul
del /f /q "!scanVerbosePre!" 2>nul
del /f /q "!scanVerbosePost!" 2>nul
exit /b 0
:SCAN_REMOTE_MULTI
rem multi-target or repo scan: list-style output with CRIT/HIGH/MED/LOW columns
set "scanMultiStartTime=%TIME: =0%"
set /a "scanMultiStartSec=(1!scanMultiStartTime:~0,2!-100)*3600+(1!scanMultiStartTime:~3,2!-100)*60+(1!scanMultiStartTime:~6,2!-100)" 2>nul
set "CB_REGSCANM_TS_TMP=!CB_CONTAINER_TEMP!\cb-regscanm-ts-%RANDOM%%RANDOM%.tmp"
powershell -NoProfile -Command "$n=Get-Date; $n.ToString('yyyyMMdd-HHmmss'); $n.ToString('yyyy-MM-dd HH:mm:ss')" > "!CB_REGSCANM_TS_TMP!" 2>nul
set /a regscanmTsLine=0
for /f "usebackq tokens=*" %%t in ("!CB_REGSCANM_TS_TMP!") do (
	set /a regscanmTsLine+=1
	if !regscanmTsLine! EQU 1 set "scanTimestamp=%%t"
	if !regscanmTsLine! EQU 2 set "scanMultiNow=%%t"
)
del /f /q "!CB_REGSCANM_TS_TMP!" 2>nul
if not defined scanTimestamp set "scanTimestamp=00000000-000000"
if not defined scanMultiNow set "scanMultiNow=%DATE% %TIME:~0,8%"
rem resolve targets: if no colon, fetch all tags from registry
set "CB_REGSCANM_TARGETS=!CB_CONTAINER_TEMP!\cb-regscanm-targets-%RANDOM%%RANDOM%.tmp"
type nul > "!CB_REGSCANM_TARGETS!"
if /I "!scanRemoteHasColon!"=="false" goto REGSCANM_FETCH_TAGS
if /I "!CB_CONTAINER_ALL!"=="true" goto REGSCANM_FETCH_TAGS
goto REGSCANM_SPLIT_TARGETS
:REGSCANM_FETCH_TAGS
set "regscanmRepo=!scanRemoteInput!"
set "regscanmRepo=!regscanmRepo::=!"
set "CB_REGSCANM_TAGS_TMP=!CB_CONTAINER_TEMP!\cb-regscanm-tags-%RANDOM%%RANDOM%.tmp"
powershell -NoProfile -Command ^
  "$pair=[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('!CB_REGISTRY_USER!:!CB_REGISTRY_PASSWORD!')); " ^
  "$basicH=@{Authorization=\"Basic $pair\"}; " ^
  "try { Invoke-WebRequest -Uri '!CB_REGISTRY_URL!/v2/' -Headers $basicH -UseBasicParsing -ErrorAction Stop | Out-Null; $authH=$basicH } " ^
  "catch { " ^
  "  $wwwAuth=''; try{$wwwAuth=$_.Exception.Response.Headers['Www-Authenticate']}catch{}; " ^
  "  if($wwwAuth -match '^Basic '){$authH=$basicH} " ^
  "  elseif($wwwAuth -match 'realm=\"([^\"]+)\"'){ " ^
  "    $realm=$Matches[1]; $svc=''; if($wwwAuth -match 'service=\"([^\"]+)\"'){$svc=$Matches[1]}; " ^
  "    $tok=(Invoke-RestMethod -Uri \"${realm}?service=${svc}&scope=repository:!regscanmRepo!:pull\" -Headers $basicH); " ^
  "    $t=if($tok.token){$tok.token}else{$tok.access_token}; $authH=@{Authorization=\"Bearer $t\"} " ^
  "  } else{exit 1} " ^
  "}; " ^
  "$tags=(Invoke-RestMethod -Uri '!CB_REGISTRY_URL!/v2/!regscanmRepo!/tags/list' -Headers $authH).tags; " ^
  "foreach($t in $tags){Write-Output \"!regscanmRepo!:$t\"}" > "!CB_REGSCANM_TAGS_TMP!" 2>nul
for /f "usebackq tokens=*" %%a in ("!CB_REGSCANM_TAGS_TMP!") do echo %%a>> "!CB_REGSCANM_TARGETS!"
del /f /q "!CB_REGSCANM_TAGS_TMP!" 2>nul
goto REGSCANM_TARGETS_DONE
:REGSCANM_SPLIT_TARGETS
set "regscanmTargetList=!scanRemoteInput!"
:REGSCANM_SPLIT_LOOP
if not defined regscanmTargetList goto REGSCANM_TARGETS_DONE
for /f "tokens=1* delims=," %%a in ("!regscanmTargetList!") do (
	set "regscanmOneT=%%a"
	set "regscanmTargetList=%%b"
)
call :TRIM regscanmOneT
if defined regscanmOneT echo !regscanmOneT!>> "!CB_REGSCANM_TARGETS!"
goto REGSCANM_SPLIT_LOOP
:REGSCANM_TARGETS_DONE
set /a regscanmCount=0
for /f "usebackq tokens=*" %%a in ("!CB_REGSCANM_TARGETS!") do set /a regscanmCount+=1
if !regscanmCount! GTR 0 goto REGSCANM_PRINT_HEADER
echo %CB_LINEHEADER%No images found.
del /f /q "!CB_REGSCANM_TARGETS!" 2>nul
exit /b 1
:REGSCANM_PRINT_HEADER
rem print header
if /I "!CB_CONTAINER_CSV!"=="true" (
	echo IMAGE ID;CONTAINER ID;CREATED;CRIT;HIGH;MED;LOW;TAG
	goto REGSCANM_HEADER_DONE
)
echo %CB_LINE%
set "regscanmHeader=IMAGE ID      CONTAINER ID  CREATED           CRIT HIGH MED  LOW  TAG"
set "regscanmSpaces=                                                                                                                        "
set "regscanmPad=!regscanmHeader!!regscanmSpaces!"
set "regscanmPad=!regscanmPad:~0,120!"
set "regscanmRight=!scanMultiNow! - !regscanmCount! image(s) [!regHost!]"
call :STRLEN regscanmRight regscanmRightLen
set /a regscanmTrim=120 - !regscanmRightLen!
call set "regscanmPad=%%regscanmPad:~0,!regscanmTrim!%%"
echo !regscanmPad!!regscanmRight!
echo %CB_LINE%
:REGSCANM_HEADER_DONE
rem scan each target
for /f "usebackq tokens=*" %%a in ("!CB_REGSCANM_TARGETS!") do (
	set "rmTarget=%%a"
	set "rmRepo=!rmTarget!"
	for /f "tokens=1 delims=:" %%r in ("!rmRepo!") do set "rmRepo=%%r"
	set "rmTag=!rmTarget!"
	for /f "tokens=2 delims=:" %%t in ("!rmTag!") do set "rmTag=%%t"
	set "rmRemoteRef=!regHost!/!rmTarget!"
	rem get image ID from registry
	set "rmImageId=unknown"
	set "CB_REGSCANM_ID_TMP=!CB_CONTAINER_TEMP!\cb-regscanm-id-%RANDOM%%RANDOM%.tmp"
	powershell -NoProfile -Command ^
	  "$pair=[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('!CB_REGISTRY_USER!:!CB_REGISTRY_PASSWORD!')); " ^
	  "$basicH=@{Authorization=\"Basic $pair\"}; " ^
	  "try{Invoke-WebRequest -Uri '!CB_REGISTRY_URL!/v2/' -Headers $basicH -UseBasicParsing -ErrorAction Stop|Out-Null; $authH=$basicH}" ^
	  "catch{$wwwAuth='';try{$wwwAuth=$_.Exception.Response.Headers['Www-Authenticate']}catch{};" ^
	  "  if($wwwAuth -match '^Basic '){$authH=$basicH}" ^
	  "  elseif($wwwAuth -match 'realm=\"([^\"]+)\"'){" ^
	  "    $realm=$Matches[1];$svc='';if($wwwAuth -match 'service=\"([^\"]+)\"'){$svc=$Matches[1]};" ^
	  "    $tok=(Invoke-RestMethod -Uri \"${realm}?service=${svc}&scope=repository:!rmRepo!:pull\" -Headers $basicH);" ^
	  "    $t=if($tok.token){$tok.token}else{$tok.access_token};$authH=@{Authorization=\"Bearer $t\"}}" ^
	  "  else{exit 1}};" ^
	  "$mf=Invoke-RestMethod -Uri '!CB_REGISTRY_URL!/v2/!rmRepo!/manifests/!rmTag!' -Headers ($authH+@{Accept='application/vnd.docker.distribution.manifest.v2+json, application/vnd.oci.image.manifest.v1+json'}) -ErrorAction SilentlyContinue;" ^
	  "if($mf.config -and $mf.config.digest){" ^
	  "  $id=$mf.config.digest.Replace('sha256:','').Substring(0,12);" ^
	  "  $cfg=Invoke-RestMethod -Uri \"!CB_REGISTRY_URL!/v2/!rmRepo!/blobs/$($mf.config.digest)\" -Headers $authH -ErrorAction SilentlyContinue;" ^
	  "  $cr='-'; if($cfg.created){$cr=$cfg.created.Substring(0,16).Replace('T',' ')};" ^
	  "  Write-Output \"$id|$cr\"" ^
	  "}else{Write-Output 'unknown|-'}" > "!CB_REGSCANM_ID_TMP!" 2>nul
	set "rmCreated=-"
	for /f "usebackq tokens=1,2 delims=|" %%x in ("!CB_REGSCANM_ID_TMP!") do (
		set "rmImageId=%%x"
		set "rmCreated=%%y"
	)
	del /f /q "!CB_REGSCANM_ID_TMP!" 2>nul
	set "rmShortId=!rmImageId:~0,12!"
	rem try cached counts
	set "rmCC=-"
	set "rmHC=-"
	set "rmMC=-"
	set "rmLC=-"
	set "rmCountsFile="
	for /f "tokens=*" %%f in ('dir /b /o-n "!CB_CONTAINER_TEMP!\!rmImageId!-*-trivy.counts" 2^>nul') do (
		if not defined rmCountsFile (
			set "rmCountsCacheTs=%%f"
			set "rmCountsCacheTs=!rmCountsCacheTs:%rmImageId%-=!"
			set "rmCountsCacheTs=!rmCountsCacheTs:-trivy.counts=!"
			set "rmCountsCacheDay=!rmCountsCacheTs:~0,8!"
			set "rmCountsToday=!scanMultiNow:~0,4!!scanMultiNow:~5,2!!scanMultiNow:~8,2!"
			if "!rmCountsCacheDay!"=="!rmCountsToday!" set "rmCountsFile=!CB_CONTAINER_TEMP!\%%f"
		)
	)
	if defined rmCountsFile for /f "usebackq tokens=1,2,3,4,5" %%a in ("!rmCountsFile!") do (set "rmCC=%%b" & set "rmHC=%%c" & set "rmMC=%%d" & set "rmLC=%%e")
	rem if no cached counts, scan with trivy
	if "!rmCC!"=="-" (
		set "rmScanJson=!CB_CONTAINER_TEMP!\!rmImageId!-!scanTimestamp!-trivy.json"
		if not exist "!rmScanJson!" (
			set "rmTrivyDockerDir=!CB_CONTAINER_TEMP!\trivy-docker-%RANDOM%%RANDOM%"
			mkdir "!rmTrivyDockerDir!" 2>nul
			powershell -NoProfile -Command ^
			  "$pair=[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('!CB_REGISTRY_USER!:!CB_REGISTRY_PASSWORD!')); " ^
			  "{\"auths\":{\"!regHost!\":{\"auth\":\"$pair\"}}} | ConvertFrom-Json | ConvertTo-Json -Compress | " ^
			  "Out-File -Encoding ASCII '!rmTrivyDockerDir!\config.json'"
			set "DOCKER_CONFIG=!rmTrivyDockerDir!"
			trivy image --quiet --format json "!rmRemoteRef!" 2>nul > "!rmScanJson!"
			set "DOCKER_CONFIG="
			rd /s /q "!rmTrivyDockerDir!" 2>nul
		)
		set "rmScanRowsN=!rmScanJson:.json=.rows!"
		set "rmScanRowsW=!rmScanJson:.json=-wide.rows!"
		set "rmScanCounts=!rmScanJson:.json=.counts!"
		powershell -NoProfile -Command "function tl($s,$m){if($s.Length -le $m){return $s}; return '..'+$s.Substring($s.Length-$m+2)}; $sc=@{CRITICAL='C';HIGH='H';MEDIUM='M';LOW='L'}; $so=@{CRITICAL=1;HIGH=2;MEDIUM=3;LOW=4}; $d=Get-Content '!rmScanJson!' -Raw|ConvertFrom-Json; $nl=@(); $wl=@(); $idx=0; $cc=0;$hc=0;$mc=0;$lc=0; foreach($r in $d.Results){$t=$r.Target; if($r.Vulnerabilities){foreach($v in $r.Vulnerabilities){$s=$v.Severity; $sv=if($sc.ContainsKey($s)){$sc[$s]}else{'?'}; $ord=if($so.ContainsKey($s)){$so[$s]}else{5}; switch($sv){'C'{$cc++}'H'{$hc++}'M'{$mc++}'L'{$lc++}}; $p=$v.PkgName; $iv=$v.InstalledVersion; $fixes=@(if($v.FixedVersion){($v.FixedVersion -split ', *')}else{'-'}); $nl+=,[PSCustomObject]@{O=$ord;I=$idx;S=0;L=('{0,-22} {1,-4} {2,-30} {3,-14} {4,-14} {5}' -f $v.VulnerabilityID,$sv,(tl $p 28),(tl $iv 12),(tl $fixes[0] 12),$t)}; $wl+=,[PSCustomObject]@{O=$ord;I=$idx;S=0;L=('{0,-22} {1,-4} {2,-42} {3,-30} {4,-30} {5}' -f $v.VulnerabilityID,$sv,(tl $p 40),$iv,$fixes[0],$t)}; for($fi=1;$fi -lt $fixes.Count;$fi++){$nl+=,[PSCustomObject]@{O=$ord;I=$idx;S=$fi;L=('{0,-22} {1,-4} {2,-30} {3,-14} {4,-14}' -f '','','','',(tl $fixes[$fi] 12))}; $wl+=,[PSCustomObject]@{O=$ord;I=$idx;S=$fi;L=('{0,-22} {1,-4} {2,-42} {3,-30} {4,-30}' -f '','','','',$fixes[$fi])}}; $idx++}}}; $nl|Sort-Object O,I,S|ForEach-Object{$_.L}|Out-File -Encoding ASCII '!rmScanRowsN!'; $wl|Sort-Object O,I,S|ForEach-Object{$_.L}|Out-File -Encoding ASCII '!rmScanRowsW!'; '{0} {1} {2} {3} {4}' -f ($cc+$hc+$mc+$lc),$cc,$hc,$mc,$lc|Out-File -Encoding ASCII '!rmScanCounts!'"
		set "rmCountsFile="
		for /f "tokens=*" %%f in ('dir /b /o-n "!CB_CONTAINER_TEMP!\!rmImageId!-*-trivy.counts" 2^>nul') do (
			if not defined rmCountsFile set "rmCountsFile=!CB_CONTAINER_TEMP!\%%f"
		)
		if defined rmCountsFile for /f "usebackq tokens=1,2,3,4,5" %%a in ("!rmCountsFile!") do (set "rmCC=%%b" & set "rmHC=%%c" & set "rmMC=%%d" & set "rmLC=%%e")
	)
	call :PRINT_SCAN_LINE "!rmShortId!" "-" "!rmCreated!" "!rmCC!" "!rmHC!" "!rmMC!" "!rmLC!" "!rmTarget!" "true"
)
:REGSCANM_CLEANUP
set "scanMultiEndTime=%TIME: =0%"
set /a "scanMultiEndSec=(1!scanMultiEndTime:~0,2!-100)*3600+(1!scanMultiEndTime:~3,2!-100)*60+(1!scanMultiEndTime:~6,2!-100)" 2>nul
set "scanMultiDuration="
if defined scanMultiStartSec if defined scanMultiEndSec (
	set /a scanMultiDurSec=!scanMultiEndSec! - !scanMultiStartSec!
	set "scanMultiDuration=!scanMultiDurSec!s"
	if !scanMultiDurSec! GEQ 60 (
		set /a scanMultiDurMin=!scanMultiDurSec! / 60
		set /a scanMultiDurRem=!scanMultiDurSec! %% 60
		set "scanMultiDuration=!scanMultiDurMin!m !scanMultiDurRem!s"
	)
)
if /I not "!CB_CONTAINER_CSV!"=="true" echo %CB_LINE%
if /I not "!CB_CONTAINER_CSV!"=="true" if defined scanMultiDuration echo %CB_LINEHEADER%Scan completed [!scanMultiDuration!]
del /f /q "!CB_REGSCANM_TARGETS!" 2>nul
exit /b 0


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:_INFO -read rootProject.name from settings.gradle
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
:RESOLVE_PROJECT_NAME
set "CB_PROJECT_NAME="
if not exist "settings.gradle" goto :eof
for /f "usebackq tokens=*" %%a in ("settings.gradle") do (
	if not defined CB_PROJECT_NAME (
		set "gradleLine=%%a"
		echo !gradleLine! | findstr /C:"rootProject.name" >nul 2>nul
		if not errorlevel 1 (
			rem extract value after = and strip quotes
			for /f "tokens=2 delims==" %%v in ("!gradleLine!") do (
				set "gradleVal=%%v"
				set "gradleVal=!gradleVal: =!"
				set "gradleVal=!gradleVal:'=!"
				set "gradleVal=!gradleVal:"=!"
				if not defined CB_PROJECT_NAME if defined gradleVal set "CB_PROJECT_NAME=!gradleVal!"
			)
		)
	)
)
goto :eof


:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
rem EOF
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
