# PowerShell 7 on Windows. Only for software you are authorized to adapt.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Source,
    [Parameter(Mandatory)][string]$Destination
)
$ErrorActionPreference = 'Stop'
$src = (Get-Item -LiteralPath $Source).FullName
$dst = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination)
if ([IO.Path]::GetExtension($src) -ne '.exe' -or [IO.Path]::GetExtension($dst) -ne '.exe') {
    throw 'Expected two EXE paths'
}
if (Test-Path -LiteralPath $dst) { throw 'Destination already exists' }
if (Test-Path -LiteralPath "$dst.manifest") { throw 'Conflicting destination manifest' }
if ([IO.Path]::GetFileName($src) -in 'GameLauncher.exe','MapleStory.exe') { throw 'Protected game not supported' }
$kits = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows Kits\Installed Roots').KitsRoot10
$mt = Get-ChildItem -Path (Join-Path $kits 'bin\10.*\x64\mt.exe') |
    Sort-Object { [version]$_.Directory.Parent.Name } -Descending |
    Select-Object -First 1 -ExpandProperty FullName
if (!$mt) { throw 'Install the Windows SDK manifest tool' }

function Read-Embedded([string]$Image, [string]$XmlPath) {
    & $mt -nologo "-inputresource:$Image;#1" "-out:$XmlPath"
    if ($LASTEXITCODE) { throw 'No readable application manifest' }
    $doc = [Xml.XmlDocument]::new()
    $doc.XmlResolver = $null
    $doc.Load($XmlPath)
    return $doc
}

$temp = Join-Path ([IO.Path]::GetTempPath()) ([Guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $temp
try {
    $before = (Get-FileHash -LiteralPath $src).Hash
    $image = Join-Path $temp 'profile.exe'
    [IO.File]::Copy($src,$image,$false)
    if ((Get-FileHash -LiteralPath $image).Hash -ne $before) { throw 'Source changed during copy' }
    if ((Get-AuthenticodeSignature -LiteralPath $image).Status -ne 'NotSigned') { throw 'Signed or unverifiable executable refused' }
    $original = Join-Path $temp 'original.xml'
    $profile = Join-Path $temp 'profile.xml'
    $manifest = Read-Embedded $image $original
    foreach ($level in $manifest.GetElementsByTagName('requestedExecutionLevel','urn:schemas-microsoft-com:asm.v3')) {
        if ($level.level -ne 'asInvoker' -or $level.uiAccess -eq 'true') { throw 'Elevated application refused' }
    }
    & "$PSScriptRoot\Set-KoreanProfile.ps1" $original $profile
    & $mt -nologo -manifest $profile "-outputresource:$image;#1"
    if ($LASTEXITCODE) { throw 'Manifest update failed' }
    $verified = Read-Embedded $image (Join-Path $temp 'verified.xml')
    $cp = $verified.GetElementsByTagName('activeCodePage','http://schemas.microsoft.com/SMI/2019/WindowsSettings')
    if ($cp.Count -ne 1 -or $cp.Item(0).InnerText -cne 'ko-KR') { throw 'Korean ACP setting missing' }
    foreach ($section in 'trustInfo','compatibility','dependency') {
        $query = "/*/*[local-name()='$section']"
        if (($manifest.SelectNodes($query).OuterXml -join '') -cne ($verified.SelectNodes($query).OuterXml -join '')) {
            throw "Manifest section changed: $section"
        }
    }
    if ((Get-FileHash -LiteralPath $src).Hash -ne $before) { throw 'Source changed' }
    [IO.File]::Copy($image,$dst,$false)
    [pscustomobject]@{ SourceSHA256=$before; CopySHA256=(Get-FileHash -LiteralPath $dst).Hash; Profile='ko-KR' }
} finally {
    foreach ($name in 'profile.exe','original.xml','profile.xml','verified.xml') {
        [IO.File]::Delete((Join-Path $temp $name))
    }
    [IO.Directory]::Delete($temp)
}
