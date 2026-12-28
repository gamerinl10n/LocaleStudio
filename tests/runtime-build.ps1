$ErrorActionPreference = 'Stop'
$vs = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
$vc = "$vs\VC\Auxiliary\Build\vcvarsall.bat"
cmd /d /c "call `"$vc`" x64 && cl /nologo /LD /MT /W4 /std:c++17 /EHsc engine\runtime.cpp /Fe:LocaleRuntime.dll"
if ($LASTEXITCODE) { throw 'Runtime build failed' }
Copy-Item LocaleRuntime.dll,engine/locale_studio.py,tests/runtime_check.py,tests/runtime_check.lua lab/
Push-Location lab
try {
    & .\python\python.exe -I -B runtime_check.py 1252
    if ($LASTEXITCODE) { throw 'Python runtime check failed' }
    & .\msys\luajit.exe runtime_check.lua 1252 "$pwd\LocaleRuntime.dll"
    if ($LASTEXITCODE) { throw 'Lua runtime check failed' }
} finally { Pop-Location }
