@echo off
setlocal enabledelayedexpansion
cd /d "%~dp0"

set "REPO_DIR=%CD%"
set "RUBY_EXE=%REPO_DIR%\tools\ruby-win\bin\ruby.exe"
set "GIT_EXE=%ProgramFiles%\Git\cmd\git.exe"
set "SH_EXE=%ProgramFiles%\Git\usr\bin\sh.exe"

rem Install standalone Git for Windows if not already present in Program Files
if not exist "%GIT_EXE%" (
  echo Standalone Git for Windows was not found. Installing via winget...
  where winget >nul 2>&1
  if errorlevel 1 (
    echo Error: winget is not available on this PC. Install Git for Windows manually from https://git-scm.com/install/windows and re-run setup_hooks.bat.
    pause
    exit /b 1
  )
  winget install --id Git.Git -e --source winget --scope machine --silent --accept-package-agreements --accept-source-agreements
  if errorlevel 1 (
    echo Error: Failed to install Git for Windows.
    pause
    exit /b 1
  )
)

rem If Controlled folder access is enabled (1), allowlist git.exe, sh.exe, and ruby.exe once
for /f %%M in ('powershell -NoProfile -Command "(Get-MpPreference).EnableControlledFolderAccess" 2^>nul') do set "CFA_MODE=%%M"
if "%CFA_MODE%"=="1" (
  echo Windows Controlled folder access is enabled.
  echo Approve the next prompt to allow git.exe, sh.exe, and ruby.exe to update this repo inside Documents.
  powershell -NoProfile -Command "Start-Process powershell -Verb RunAs -Wait -ArgumentList '-NoProfile -Command \"Add-MpPreference -ControlledFolderAccessAllowedApplications ''%GIT_EXE%'',''%SH_EXE%'',''%RUBY_EXE%''\"'"
)

if not exist "Data" mkdir "Data"

"%GIT_EXE%" config core.hooksPath .githooks
if errorlevel 1 (
  echo Error: Failed to enable Git hooks.
  pause
  exit /b 1
)

"%RUBY_EXE%" --disable-gems tools\tileset_tool.rb --combine
if errorlevel 1 (
  echo Error: Failed to rebuild Data\Tilesets.rxdata.
  pause
  exit /b 1
)

echo Standalone Git, hooks, and Data\Tilesets.rxdata are ready!
pause
