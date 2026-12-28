$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$lcid = (Get-WinSystemLocale).LCID
function Confirm-Isolation {
    if ([Text.Encoding]::Default.CodePage -ne 936 -or (Get-WinSystemLocale).LCID -ne $lcid) { throw 'System baseline changed' }
    Write-Host "Windows default ACP=936 LCID=$lcid"
    foreach ($path in 'python/python.exe','msys/luajit.exe','base64/luajit.exe') {
        $folder = Split-Path $path
        $leaf = Split-Path $path -Leaf
        $profile = if ($folder -eq 'base64') { 'ko64' } else { "$folder-ko" }
        $expectedHash = (Get-Content "$folder.sha" -Raw).Trim()
        if ((Get-FileHash $path).Hash -ne $expectedHash -or (Get-FileHash "$profile/$leaf").Hash -ne $expectedHash) { throw "Binary drift: $path" }
        Write-Host "Identical $path SHA256=$expectedHash"
    }
}
function Invoke-Checked([string]$Exe, [string[]]$Options) {
    Write-Host "Running $Exe"
    & $Exe @Options
    if ($LASTEXITCODE) { throw "Unexpected result $Exe exit=$LASTEXITCODE" }
}
Confirm-Isolation
Write-Host 'Runtime: embedded manifests, opt-in module, no sidecars'
foreach ($file in 'python/python.exe','msys/luajit.exe') {
    if (Test-Path "$file.manifest") { throw 'Unexpected external manifest' }
}
Invoke-Checked '.\python\python.exe' @('-I','-B','runtime_check.py','936')
Invoke-Checked '.\msys\luajit.exe' @('runtime_check.lua','936',"$pwd\LocaleRuntime.dll")
Confirm-Isolation
Write-Host 'STAGE 6: external profile vs embedded manifest'
foreach ($folder in 'python','python-ko','python') {
    Invoke-Checked ".\$folder\python.exe" @('-I','-B','stock.py','936',"$lcid")
}
foreach ($folder in 'msys','msys-ko','msys','base64','ko64','base64') {
    $page = if ($folder -eq 'ko64') { '949' } else { '936' }
    $inputFile = if ($page -eq '949') { 'ko.dat' } else { 'zh.dat' }
    Invoke-Checked ".\$folder\luajit.exe" @('observe.lua','64',$page,$inputFile,"$lcid")
}
Confirm-Isolation
Write-Host 'STAGE 7: x86 launcher'
foreach ($folder in 'base64','ko64','msys-ko','base64') {
    Write-Host "x86 child target $folder"
    Invoke-Checked '.\Parent32.exe' @($folder,"$lcid")
}
Confirm-Isolation
Write-Host 'STAGE 8: isolated EDIT and clipboard'
Invoke-Checked '.\text\text.exe' @()
Confirm-Isolation
Write-Host 'STAGE 9: 8 additional x64 utilities'
Invoke-Checked '.\python\python.exe' @('-I','-B','compat.py')
Confirm-Isolation
