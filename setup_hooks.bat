@echo off
setlocal enabledelayedexpansion
cd /d "%~dp0"

set "GIT_EXE="
where git >nul 2>&1 && set "GIT_EXE=git"

if not defined GIT_EXE if exist "%ProgramFiles%\Git\cmd\git.exe" (
  set "GIT_EXE=%ProgramFiles%\Git\cmd\git.exe"
)

if not defined GIT_EXE (
  for /d %%D in ("%LOCALAPPDATA%\GitHubDesktop\app-*") do (
    if exist "%%D\resources\app\git\cmd\git.exe" (
      set "GIT_EXE=%%D\resources\app\git\cmd\git.exe"
    )
  )
)

if not defined GIT_EXE (
  echo Error: Could not find git.exe. Open GitHub Desktop once or install Git for Windows.
  pause
  exit /b 1
)

if not exist "Data" mkdir "Data"

"%GIT_EXE%" config core.hooksPath .githooks
if errorlevel 1 (
  echo Error: Failed to enable Git hooks.
  pause
  exit /b 1
)

tools\ruby-win\bin\ruby.exe --disable-gems tools\tileset_tool.rb --combine
if errorlevel 1 (
  echo Error: Failed to rebuild Data\Tilesets.rxdata.
  pause
  exit /b 1
)

echo Hooks enabled and Data\Tilesets.rxdata rebuilt!
pause
