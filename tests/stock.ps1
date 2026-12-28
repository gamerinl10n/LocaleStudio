$ErrorActionPreference = 'Stop'
uv python install 3.12.11
if ($LASTEXITCODE) { throw 'Interpreter acquisition failed' }
$exe = uv python find --managed-python 3.12.11
if ($LASTEXITCODE) { throw 'Missing managed Python' }
if ((Get-FileHash -LiteralPath $exe).Hash -ne 'A8D0979B74F577FA32FE6D697FEBEA20149B2C500F66502A1EDA8D91C119F835') { throw 'Unexpected CPython binary' }
$lab = (New-Item -ItemType Directory -Path 'stock-lab').FullName
$folder = Join-Path $lab 'runtime'
$initial = (Get-FileHash -LiteralPath $exe).Hash
Copy-Item -LiteralPath (Split-Path $exe) -Destination $folder -Recurse
Copy-Item tests/stock.py $lab
$source = Join-Path $folder 'python.exe'
$copy = Join-Path $folder 'python-ko.exe'
$tool = '.\engine\New-KoreanCopy.ps1'
$result = & $tool -Source $source -Destination $copy
$result | Format-List
if ($result.SourceSHA256 -ne $initial -or $result.CopySHA256 -eq $initial) { throw 'Copy hash mismatch' }
try {
    & $tool -Source $source -Destination $source
    throw 'Overwrite was allowed'
} catch { if ($_.Exception.Message -ne 'Destination already exists') { throw } }
try {
    & $tool -Source "$env:windir\System32\cmd.exe" -Destination "$lab\refused.exe"
    throw 'Signature check failed'
} catch { if ($_.Exception.Message -ne 'Signed or unverifiable executable refused') { throw } }
if ((Test-Path "$lab\refused.exe") -or (Test-Path "$copy.manifest")) { throw 'Unexpected output' }
foreach ($target in $source,$copy,$source) {
    $page = if ($target -eq $copy) { 949 } else { 1252 }
    & $target -I -B tests/stock.py $page
    if ($LASTEXITCODE) { throw 'Runner ACP mismatch' }
}
if ((Get-FileHash $source).Hash -ne $initial -or (Get-FileHash $exe).Hash -ne $initial) { throw 'Source changed' }
Set-Content -Path "$lab\original.sha256" -Value $initial -Encoding ascii
