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

Write-Host 'STAGE 10: direct x64 parent inheritance, no studio module in children'
$parentProbe = @'
local ffi = require("ffi")
ffi.cdef[[
unsigned int GetACP(void);
int SetThreadLocale(unsigned long);
unsigned long GetThreadLocale(void);
typedef struct { unsigned long cb; unsigned char rest[100]; } Start64;
typedef struct { void *process, *thread; unsigned long pid, tid; } Child64;
int CreateProcessA(const char*, char*, void*, void*, int, unsigned long, void*, const char*, Start64*, Child64*);
unsigned long WaitForSingleObject(void*, unsigned long);
int GetExitCodeProcess(void*, unsigned long*);
int CloseHandle(void*);
]]
local k = ffi.C
assert(ffi.abi("64bit") and k.GetACP() == 949)
assert(k.SetThreadLocale(0x412) ~= 0 and k.GetThreadLocale() == 0x412)
local function run(cmd)
    local si, pi = ffi.new("Start64"), ffi.new("Child64")
    si.cb = ffi.sizeof(si)
    local buf = ffi.new("char[?]", #cmd+1, cmd)
    assert(k.CreateProcessA(nil,buf,nil,nil,0,0,nil,nil,si,pi) ~= 0)
    k.CloseHandle(pi.thread)
    assert(k.WaitForSingleObject(pi.process,30000) == 0)
    local status = ffi.new("unsigned long[1]")
    assert(k.GetExitCodeProcess(pi.process,status) ~= 0)
    k.CloseHandle(pi.process)
    local cp = tonumber(status[0])
    print("Direct parent ACP=949 LCID=1042 target="..cmd:match("^%S+").." GetACP="..cp)
    assert(cp == 936 or cp == 949)
    return cp
end
local py = [[ -I -B -c "import ctypes as c,sys;assert c.sizeof(c.c_void_p)==8;sys.exit(c.WinDLL('kernel32').GetACP())"]]
local lua = [[ -e "local f=require('ffi');assert(f.abi('64bit'));f.cdef('unsigned int GetACP(void);');os.exit(f.C.GetACP())"]]
assert(run([[.\ko64\luajit.exe]]..lua) == 949)
for _,dir in ipairs({"python","python-ko"}) do run(".\\"..dir.."\\python.exe"..py) end
for _,dir in ipairs({"msys","msys-ko","base64"}) do run(".\\"..dir.."\\luajit.exe"..lua) end
'@
$parentProbe | & .\ko64\luajit.exe -
if ($LASTEXITCODE) { throw 'Direct parent test failed' }
Confirm-Isolation
