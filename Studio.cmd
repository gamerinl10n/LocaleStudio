@echo off
setlocal
pushd "%~dp0" || exit /b 1
set "FX=%SystemRoot%\Microsoft.NET\Framework64\v4.0.30319"
if not exist bin mkdir bin
"%FX%\csc.exe" /nologo /codepage:65001 /platform:x64 /target:winexe /main:Desktop /out:bin\LocaleStudio.Desktop.exe /resource:Studio.xaml,Studio.xaml /lib:"%FX%\WPF" /r:WindowsBase.dll,PresentationCore.dll,PresentationFramework.dll,System.Xaml.dll Desktop.cs LocaleManifest.cs LocaleStudio.cs LocaleEngine.cs
if errorlevel 1 (
  if /i not "%~1"=="--build" pause
  popd
  exit /b 1
)
if /i not "%~1"=="--build" start "" "bin\LocaleStudio.Desktop.exe"
popd
exit /b 0
