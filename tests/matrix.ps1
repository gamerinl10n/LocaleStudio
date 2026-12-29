param([ValidateSet('baseline','priority','guest')][string]$Mode)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$system = [Text.Encoding]::Default.CodePage
$lcid = (Get-WinSystemLocale).LCID
$expected = if ($Mode -eq 'guest') { 949 } else { 936 }
if ($system -ne $expected) { throw "Unexpected baseline $system" }
foreach ($dir in 'python','python-ko','msys','msys-ko') {
    $base = $dir -replace '-ko$',''
    $leaf = if ($base -eq 'python') { 'python.exe' } else { 'luajit.exe' }
    $exe = Join-Path "$pwd\$dir" $leaf
    $hash = (Get-Content "$base.sha" -Raw).Trim()
    if ((Get-FileHash $exe).Hash -ne $hash) { throw "Changed $exe" }
    if ((Test-Path "$exe.manifest") -ne ($dir -ne $base)) { throw "Wrong manifest $exe" }
    if ($base -eq 'python') {
        & $exe -I -B -c 'import ctypes as c,sys;assert c.sizeof(c.c_void_p)==8;sys.exit(c.windll.kernel32.GetACP())'
    } else {
        & $exe -e "local f=require('ffi');assert(f.abi('64bit'));f.cdef('unsigned int GetACP(void);');os.exit(f.C.GetACP())"
    }
    $cp = $LASTEXITCODE
    Write-Host "Matrix $Mode system=$system LCID=$lcid target=$dir GetACP=$cp"
    if ($cp -notin 936,949) { throw "Probe failed $cp" }
    if (($Mode -ne 'priority' -or $dir -eq $base) -and $cp -ne $expected) { throw "Unexpected ACP $cp" }
    if ($base -eq 'python') {
        & $exe -I -B stock.py $cp $lcid
    } else {
        $inputFile = if ($cp -eq 949) { 'ko.dat' } else { 'zh.dat' }
        & $exe observe.lua 64 $cp $inputFile $lcid
    }
    if ($LASTEXITCODE -or (Get-FileHash $exe).Hash -ne $hash) { throw "Round trip or integrity failed $exe" }
}
Write-Host "Matrix $Mode hashes and conversion verified"
