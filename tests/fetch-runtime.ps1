$ErrorActionPreference = 'Stop'
$file = "mingw-w64-ucrt-x86_64-luajit-2.1.1795877850-1-any.pkg.tar.zst"
$sha = 'd39d2fafa63744e0efba2162030a713eeadc33c11d2f252bd79178d1aae5907b'
foreach ($mirror in 'repo.msys2.org','mirror.msys2.org') {
    try {
        Invoke-WebRequest "https://$mirror/mingw/ucrt64/$file" -OutFile $file -TimeoutSec 45
        break
    } catch { Write-Warning $_ }
}
if ((Get-FileHash -LiteralPath $file).Hash -ne $sha) { throw 'Invalid MSYS2 package digest' }
& C:\msys64\usr\bin\bsdtar.exe -xf $file ucrt64/bin
if ($LASTEXITCODE) { throw 'Extraction failed' }
Get-ChildItem ucrt64/bin
& .\ucrt64\bin\luajit.exe -e "print(jit.version,jit.arch,require('ffi').C)"
if ($LASTEXITCODE) { throw 'Stock interpreter unavailable' }
