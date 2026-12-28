$ErrorActionPreference = 'Stop'
& ./tests/fetch-runtime.ps1
uv python install 3.12.11
if ($LASTEXITCODE) { throw 'Interpreter acquisition failed' }
$py = uv python find --managed-python 3.12.11
if ((Get-FileHash $py).Hash -ne 'A8D0979B74F577FA32FE6D697FEBEA20149B2C500F66502A1EDA8D91C119F835') { throw 'Unrecognized Python' }
Copy-Item (Split-Path $py) lab/python -Recurse
Copy-Item ucrt64/bin lab/msys -Recurse
foreach ($pair in 'python/python.exe','msys/luajit.exe') {
    $folder = Split-Path $pair
    $baseline = "lab/$folder"
    $profile = "lab/$folder-ko"
    $info = & ./engine/New-UnchangedProfile.ps1 "lab/$pair" $profile
    $info | Format-List
    Get-ChildItem -LiteralPath $baseline | Where-Object Name -ne (Split-Path $pair -Leaf) |
        Copy-Item -Destination $profile -Recurse
    Set-Content "lab/$folder.sha" $info.SHA256 -Encoding ascii
}
Copy-Item tests/stock.py,tests/compat.py,tests/stages.ps1 lab/
$compiler = "$env:SystemRoot\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
& $compiler /nologo /platform:x86 /out:lab\Parent32.exe tests\parent32.cs
if ($LASTEXITCODE) { throw 'x86 parent failed to build' }

Set-Content lab/base64.sha (Get-FileHash lab/base64/luajit.exe).Hash -Encoding ascii
$vs = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
$vc = "$vs\VC\Auxiliary\Build\vcvarsall.bat"
cmd /d /c "call `"$vc`" x64 && cl /nologo /MT /EHsc /std:c++17 tests\text.cpp user32.lib normaliz.lib /Fe:text.exe /link /MANIFEST:NO"
if ($LASTEXITCODE) { throw 'Input probe build failed' }
& .\PortableProfile.exe .\text.exe lab/text ko-KR
if ($LASTEXITCODE) { throw 'Input profile failed' }
