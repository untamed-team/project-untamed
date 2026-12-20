@echo off
cd /d "%~dp0"

if not exist ".git\config" (
  echo Error: Run this from the root of your cloned repository.
  pause
  exit /b 1
)

if not exist "Data" mkdir "Data"

tools\ruby-win\bin\ruby.exe --disable-gems -e "p='.git/config'; c=File.read(p); c=c.include?('[core]') ? c.sub(/(\[core\][^\[]*)/m) { |m| m.match?(/^\s*hooksPath\s*=/) ? m.sub(/^\s*hooksPath\s*=.*$/, \"\thooksPath = .githooks\") : m + \"\thooksPath = .githooks\n\" } : c + \"\n[core]\n\thooksPath = .githooks\n\"; File.write(p, c)"
if errorlevel 1 (
  echo Error: Failed to update .git\config.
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
