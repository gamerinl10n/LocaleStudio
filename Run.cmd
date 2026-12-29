@echo off
setlocal
pushd "%~dp0" || exit /b 1
set "CSC=%SystemRoot%\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if not exist "%CSC%" goto fail
if not exist bin mkdir bin
"%CSC%" /nologo /platform:x64 /out:bin\LocaleStudio.exe LocaleStudio.cs LocaleEngine.cs || goto fail
"%CSC%" /nologo /platform:x64 /win32manifest:ko-KR.manifest /out:bin\KoreanProbe.exe LocaleStudio.cs LocaleEngine.cs || goto fail
echo [Default]
bin\LocaleStudio.exe || goto fail
echo [Korean probe only]
bin\KoreanProbe.exe || goto fail
echo [Default again]
bin\LocaleStudio.exe || goto fail
if /i "%~1"=="--test" goto tests
set "CLIENT=%~1"
if not defined CLIENT set /p "CLIENT=Paste full path to MapleStory.exe: "
if not defined CLIENT goto fail
setlocal EnableDelayedExpansion
bin\LocaleStudio.exe "!CLIENT:"=!"
set "RESULT=%errorlevel%"
pause
popd
exit /b !RESULT!
:tests
bin\LocaleStudio.exe --inspect bin\KoreanProbe.exe | findstr /x AMD64 || goto fail
bin\LocaleStudio.exe --inspect "%SystemRoot%\SysWOW64\notepad.exe" | findstr /x x86 || goto fail
bin\LocaleStudio.exe --inspect LocaleStudio.cs
if not errorlevel 1 goto fail
popd
exit /b 0
:fail
echo Check .NET Framework 4.x, x64 Windows and the errors above.
if /i not "%~1"=="--test" pause
popd
exit /b 1
