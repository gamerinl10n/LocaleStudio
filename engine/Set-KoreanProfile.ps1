# Build-time source XML only. No compiled images are opened or edited.
param([Parameter(Mandatory)][string]$Source, [Parameter(Mandatory)][string]$Destination)
$ErrorActionPreference = 'Stop'
$asm = 'urn:schemas-microsoft-com:asm.v3'
$ws = 'http://schemas.microsoft.com/SMI/2019/WindowsSettings'
$xml = [Xml.XmlDocument]::new()
$xml.XmlResolver = $null
$xml.PreserveWhitespace = $true
$xml.Load((Resolve-Path -LiteralPath $Source).Path)
$node = $xml.DocumentElement
if ($node.LocalName -ne 'assembly' -or $node.NamespaceURI -ne 'urn:schemas-microsoft-com:asm.v1') { throw 'Expected a Windows application manifest' }
foreach ($part in 'application','windowsSettings','activeCodePage') {
    $ns = if ($part -eq 'activeCodePage') { $ws } else { $asm }
    $matchesFound = @($node.ChildNodes | Where-Object { $_.LocalName -eq $part -and $_.NamespaceURI -eq $ns })
    if ($matchesFound.Count -gt 1) { throw "Ambiguous $part" }
    if ($matchesFound.Count -eq 1) { $node = $matchesFound[0] }
    else { $node = $node.AppendChild($xml.CreateElement($part,$ns)) }
}
$node.InnerText = 'ko-KR'
$stream = [IO.File]::Open($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination),[IO.FileMode]::CreateNew)
try { $xml.Save($stream) } finally { $stream.Dispose() }
