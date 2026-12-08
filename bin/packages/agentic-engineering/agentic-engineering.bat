@ECHO OFF

:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::
::
:: agentic-engineering.bat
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
:: along with Foobar. If not, see <http://www.gnu.org/licenses/>.
::
:::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::::


:: toolarium agentic-engineering: Claude Code user setup (rules, permissions, hooks);
:: after extraction bin\agentic-setup.bat installs or updates it in %USERPROFILE%\.claude
if not defined CB_AGENTIC_ENGINEERING_VERSION set "CB_AGENTIC_ENGINEERING_VERSION=0.4.0"
set "CB_PACKAGE_VERSION=%1"
if .%CB_PACKAGE_VERSION%==. set "CB_PACKAGE_VERSION=%CB_AGENTIC_ENGINEERING_VERSION%"
set "CB_PACKAGE_BASE_URL=https://github.com/toolarium/toolarium-agentic-engineering/releases/download/v%CB_PACKAGE_VERSION%"
set "CB_PACKAGE_DOWNLOAD_NAME=toolarium-agentic-engineering-v%CB_PACKAGE_VERSION%.zip"
set "CB_PACKAGE_VERSION_NAME=toolarium-agentic-engineering-v%CB_PACKAGE_VERSION%"
set "CB_POST_INSTALL_ACTION=call %CB_DEVTOOLS%\%CB_PACKAGE_VERSION_NAME%\bin\agentic-setup.bat"
