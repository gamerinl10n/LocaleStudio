# Build an isolated test pair. Never change either executable or launch it.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Source,
    [Parameter(Mandatory)][string]$NewDirectory
)
$ErrorActionPreference = 'Stop'
$src = Get-Item -LiteralPath $Source
if ($src.Extension -ne '.exe' -or $src.Name -in 'GameLauncher.exe','MapleStory.exe') {
    throw 'Only authorized, non-game test applications are supported'
}
$dest = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($NewDirectory)
if (Test-Path -LiteralPath $dest) { throw 'Expected a new directory' }
if (Test-Path -LiteralPath ($src.FullName + '.manifest')) { throw 'External manifest already present' }
$reader = [IO.BinaryReader]::new([IO.File]::OpenRead($src.FullName))
try {
    if ($reader.ReadUInt16() -ne 0x5A4D) { throw 'Invalid MZ' }
    $reader.BaseStream.Position = 60
    $reader.BaseStream.Position = $reader.ReadUInt32()
    if ($reader.ReadUInt32() -ne 0x4550 -or $reader.ReadUInt16() -ne 0x8664) { throw 'AMD64 required' }
} finally { $reader.Dispose() }
$digest = (Get-FileHash -LiteralPath $src.FullName).Hash
$null = New-Item -ItemType Directory -Path $dest
$copy = Join-Path $dest $src.Name
[IO.File]::Copy($src.FullName,$copy,$false)
[IO.File]::Copy((Join-Path $PSScriptRoot '..\ko-KR.manifest'),"$copy.manifest",$false)
if ((Get-FileHash -LiteralPath $copy).Hash -ne $digest -or
    (Get-FileHash -LiteralPath $src.FullName).Hash -ne $digest) { throw 'Executable changed' }
[pscustomobject]@{ Source=$src.FullName; ProfileCopy=$copy; SHA256=$digest; Applied='unverified' }
