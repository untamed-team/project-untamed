@echo off
setlocal enabledelayedexpansion
cd /d "%~dp0"

set "REPO_DIR=%CD%"
if "%REPO_DIR:~-1%"=="\" set "REPO_DIR=%REPO_DIR:~0,-1%"
set "RUBY_EXE=%REPO_DIR%\tools\ruby-win\bin\ruby.exe"
set "GIT_EXE=%ProgramFiles%\Git\cmd\git.exe"
set "SH_EXE=%ProgramFiles%\Git\usr\bin\sh.exe"

if not exist ".git\config" (
  echo Error: Could not find .git\config in %REPO_DIR%. Run setup_hooks.bat from inside the repo folder.
  pause
  exit /b 1
)

rem Install standalone Git for Windows if not already present in Program Files
if not exist "%GIT_EXE%" (
  echo Standalone Git for Windows was not found. Installing...
  where winget >nul 2>&1
  if not errorlevel 1 (
    winget install --id Git.Git -e --source winget --scope machine --silent --accept-package-agreements --accept-source-agreements
  )
  if not exist "%GIT_EXE%" (
    echo Downloading official Git for Windows installer...
    "%RUBY_EXE%" --disable-gems -rnet/http -rjson -e "fetch = ->(u, lim=5) { raise 'Too many redirects' if lim == 0; uri = URI(u); res = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == 'https') { |h| req = Net::HTTP::Get.new(uri); req['User-Agent'] = 'Ruby'; h.request(req) }; res.is_a?(Net::HTTPRedirection) ? fetch.call(res['location'], lim - 1) : res.body }; rel = JSON.parse(fetch.call('https://' + ['api','github','com'].join('.') + '/repos/git-for-windows/git/releases/latest')); asset = rel['assets'].find { |a| a['name'] =~ /\AGit-.*-64-bit\.exe\z/ } or abort 'Could not locate 64-bit Git installer.'; out = File.join(ENV['TEMP'], asset['name']); File.binwrite(out, fetch.call(asset['browser_download_url'])); puts out" > "%TEMP%\git_installer_path.txt"
    if exist "%TEMP%\git_installer_path.txt" (
      set /p GIT_INST=<"%TEMP%\git_installer_path.txt"
      del /f /q "%TEMP%\git_installer_path.txt" >nul 2>&1
      if exist "!GIT_INST!" (
        echo Running !GIT_INST!...
        powershell -NoProfile -Command "Start-Process -FilePath '!GIT_INST!' -ArgumentList '/VERYSILENT','/NORESTART' -Verb RunAs -Wait"
        del /f /q "!GIT_INST!" >nul 2>&1
      )
    )
  )
  if not exist "%GIT_EXE%" (
    echo Error: Failed to install Git for Windows. Install manually from https://git-scm.com and re-run setup_hooks.bat.
    pause
    exit /b 1
  )
)

rem If Controlled folder access is enabled (1), allowlist git.exe, sh.exe, and ruby.exe via temp .ps1
set "ALLOW_PS1=%TEMP%\allow_rmxp_hooks.ps1"
set "CFA_MODE="
for /f %%M in ('powershell -NoProfile -Command "(Get-MpPreference).EnableControlledFolderAccess" 2^>nul') do set "CFA_MODE=%%M"
if "%CFA_MODE%"=="1" (
  echo Windows Controlled folder access is enabled.
  echo Approve the next prompt to allow git.exe, sh.exe, and ruby.exe to update this repo inside Documents.
  > "%ALLOW_PS1%" echo $apps = @('%GIT_EXE%', '%SH_EXE%', '%RUBY_EXE%')
  >> "%ALLOW_PS1%" echo Add-MpPreference -ControlledFolderAccessAllowedApplications $apps
  powershell -NoProfile -Command "Start-Process powershell -Verb RunAs -Wait -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File','%ALLOW_PS1%'"
  if exist "%ALLOW_PS1%" del /f /q "%ALLOW_PS1%" >nul 2>&1
)

if not exist "Data" mkdir "Data"

"%GIT_EXE%" config core.hooksPath .githooks
if errorlevel 1 (
  echo Error: Failed to enable Git hooks.
  pause
  exit /b 1
)

"%GIT_EXE%" config merge.rmxp-tileset.name "RMXP per-tile 3-way tileset merge"
"%GIT_EXE%" config merge.rmxp-tileset.driver "sh tools/run_tileset.sh --merge %%O %%A %%B"

"%RUBY_EXE%" --disable-gems tools\tileset_tool.rb --combine
if errorlevel 1 (
  echo Error: Failed to rebuild Data\Tilesets.rxdata.
  pause
  exit /b 1
)

echo Standalone Git, hooks, merge driver, and Data\Tilesets.rxdata are ready!
pause
