@echo off
setlocal
call "%~1" %~2
if errorlevel 1 exit /b 1
set "LAB=%~3"
set "ROOT=%~4"
cl /nologo /O2 /MT /c luajit.c
if errorlevel 1 exit /b 1
for %%L in (default korean) do (
  link /nologo /OUT:"%LAB%\%%L%~2.exe" luajit.obj lua51.lib /MANIFEST:EMBED /MANIFESTINPUT:"%ROOT%\%%L.manifest"
  if errorlevel 1 exit /b 1
  cl /nologo /MT /utf-8 /std:c++17 /EHsc "%ROOT%\tests\edit.cpp" user32.lib /Fe:"%LAB%\edit-%%L%~2.exe" /link /MANIFEST:EMBED /MANIFESTINPUT:"%ROOT%\%%L.manifest"
  if errorlevel 1 exit /b 1
)
exit /b 0
