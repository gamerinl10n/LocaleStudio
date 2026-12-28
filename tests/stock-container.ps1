$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$lcid = (Get-WinSystemLocale).LCID
$source = '.\runtime\python.exe'
$copy = '.\runtime\python-ko.exe'
$hash = (Get-Content original.sha256 -Raw).Trim()
foreach ($target in $source,$copy,$source) {
    $baseline = [Text.Encoding]::Default.CodePage
    Write-Host "Windows baseline ACP=$baseline LCID=$lcid"
    if ($baseline -ne 936 -or (Get-WinSystemLocale).LCID -ne $lcid) { throw 'System configuration changed' }
    if ((Get-FileHash $source).Hash -ne $hash) { throw 'Original EXE changed' }
    $page = if ($target -eq $copy) { 949 } else { 936 }
    & $target -I -B stock.py $page $lcid
    if ($LASTEXITCODE) { throw "Stock program ACP check failed $target $LASTEXITCODE" }
}
Write-Host "PASS stock original SHA256=$hash"
