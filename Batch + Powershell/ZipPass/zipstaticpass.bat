@echo off

setlocal ENABLEEXTENSIONS ENABLEDELAYEDEXPANSION

set "pwd="
set /p "pwd=Password: "
if not defined pwd (
  echo No password given, nothing zipped
  pause
  exit /b 1
)

"C:\Program Files\7-Zip\7z.exe" a %1.zip %1 "-p!pwd!"

echo password is !pwd!
pause