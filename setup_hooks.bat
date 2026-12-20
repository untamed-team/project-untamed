@echo off
git config core.hooksPath .githooks
tools\ruby-win\bin\ruby.exe tools\tileset_tool.rb --combine
echo Hooks enabled and Data\Tilesets.rxdata rebuilt!
pause
