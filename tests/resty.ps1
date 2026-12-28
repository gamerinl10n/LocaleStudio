$ErrorActionPreference = 'Stop'
Invoke-WebRequest 'https://github.com/openresty/openresty/releases/download/v1.31.9.1/openresty-windows-x86_64.zip' -OutFile resty.zip -MaximumRetryCount 3
if ((Get-FileHash resty.zip).Hash -ne 'cb02a7034f3d483e8b90a49194618158d3fb7af5350703b1610f34361ec09603') { throw 'OpenResty hash mismatch' }
Expand-Archive resty.zip resty
Get-ChildItem resty -Recurse -Include *.exe,*.dll | Select-Object Name
