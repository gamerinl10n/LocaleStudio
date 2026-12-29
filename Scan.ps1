param([Parameter(Mandatory=$true)][string]$Path)
$ErrorActionPreference = 'Stop'
$file = (Resolve-Path -LiteralPath $Path).Path
$hash = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash
Write-Host "SHA256 $hash"
Write-Host "Authenticode: $((Get-AuthenticodeSignature -LiteralPath $file).Status)"
$state = Get-MpComputerStatus
if (!$state.AMServiceEnabled -or !$state.AntivirusEnabled) { throw 'Defender is not active' }
if (!$state.AntivirusSignatureVersion -or $state.AntivirusSignatureAge -gt 2) {
    Update-MpSignature -UpdateSource MMPC
    $state = Get-MpComputerStatus
}
if (!$state.AntivirusSignatureVersion -or $state.AntivirusSignatureAge -gt 2) { throw 'Defender signatures stale' }
Write-Host "Defender $($state.AMEngineVersion) signatures $($state.AntivirusSignatureVersion)"
$scanner = Join-Path $env:ProgramFiles 'Windows Defender\MpCmdRun.exe'
& $scanner -Scan -ScanType 3 -File $file -DisableRemediation
if ($LASTEXITCODE -ne 0) { throw "Defender scan failed or detected a threat ($LASTEXITCODE)" }
if ((Get-FileHash -LiteralPath $file).Hash -ne $hash) { throw 'File changed during scan' }
Write-Host "Scan completed: $hash"
