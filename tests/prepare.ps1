$ErrorActionPreference = 'Stop'
$root = (Get-Location).Path
$vs = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
$vc = "$vs\VC\Auxiliary\Build\vcvarsall.bat"
$lab = (New-Item -ItemType Directory lab).FullName
Copy-Item tests/observe.lua, tests/measure.ps1 $lab
[IO.File]::WriteAllBytes("$lab\ko.dat",[byte[]](0xc7,0xd1,0xb1,0xdb))
[IO.File]::WriteAllBytes("$lab\zh.dat",[byte[]](0xd6,0xd0,0xce,0xc4))
$compiler = "$env:SystemRoot\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
& $compiler /nologo /codepage:65001 /platform:x64 /main:PortableProfile /out:PortableProfile.exe "$root\engine\PortableProfile.cs" LocaleStudio.cs LocaleEngine.cs LocaleManifest.cs
if ($LASTEXITCODE) { throw 'Engine build failed' }
& .\PortableProfile.exe .\PortableProfile.exe refused ko-KR
if (!$LASTEXITCODE -or (Test-Path refused)) { throw 'Embedded manifest should be rejected' }
& .\engine\Set-KoreanProfile.ps1 .\tests\default.manifest .\korean.manifest
Copy-Item .\tests\default.manifest .\default.manifest
foreach ($bits in 64,32) {
    $arch = if ($bits -eq 64) { 'x64' } else { 'x86' }
    Push-Location vendor/src
    try {
        $env:CL = '/MT'
        cmd /d /c "call `"$vc`" $arch && call msvcbuild.bat static"
        if ($LASTEXITCODE) { throw 'Upstream build failed' }
        & "$root\tests\link.cmd" $vc $arch $lab $root
        if ($LASTEXITCODE) { throw 'Source profile link failed' }
        $base = New-Item -ItemType Directory "$lab\base$bits"
        Move-Item luajit.exe $base.FullName
    } finally { Pop-Location }
    & .\PortableProfile.exe "$lab\base$bits\luajit.exe" "$lab\ko$bits" ko-KR
    if ($LASTEXITCODE) { throw 'Profile creation failed' }
}
