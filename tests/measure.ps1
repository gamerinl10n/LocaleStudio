$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$original = (Get-WinSystemLocale).Name
$lcid = (Get-WinSystemLocale).LCID
function Confirm-System {
    $page = [Text.Encoding]::Default.CodePage
    $locale = (Get-WinSystemLocale).Name
    Write-Host "System locale=$locale ACP=$page"
    if ($page -ne 936 -or $locale -ne $original) { throw 'System baseline mismatch' }
}
Confirm-System
foreach ($bits in 64,32) {
    $app = ".\base$bits\luajit.exe"
    $ko = ".\ko$bits\luajit.exe"
    Write-Host "Testing x$bits SHA256=$((Get-FileHash $app).Hash)"
    if ((Get-FileHash $app).Hash -ne (Get-FileHash $ko).Hash) { throw 'Hashes differ' }
    & $app observe.lua $bits 936 zh.dat $lcid
    if ($LASTEXITCODE) { throw 'Baseline failed' }
    & $ko observe.lua $bits 949 ko.dat $lcid
    if ($LASTEXITCODE) { throw 'Korean profile failed' }
    & $app observe.lua $bits 936 zh.dat $lcid
    if ($LASTEXITCODE) { throw 'Isolation failed' }
    Confirm-System
}