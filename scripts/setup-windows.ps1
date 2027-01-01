# Puts the pinned tools into ROOT\tools on the AI PC, when this checkout is ROOT\src\BRANCH. Installs nothing, changes no PATH.
# Blood comes from its release page. Zig and the small stand-ins for clang and lld-link are copied from the folder -From, which is
# only read. Microsoft's C++ build tools must already be there. Safe to run again.
param([string]$From)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$root = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$tools = "$root\tools"
$sum = 'CD2AFE5AEEB4A63D72CF7800B27BB349A99B069DDBAE7592852778DBF9FDDBEC'
New-Item -ItemType Directory -Force $tools, "$root\cache", "$root\src", "$root\out" | Out-Null
if (-not (Test-Path "$tools\blood-0.0.30\complete")) {
    $zip = "$tools\blood-0.0.30.zip"
    Invoke-WebRequest 'https://github.com/anomalyco/blood/releases/download/v0.0.30/blood-0.0.30-windows-x86_64.zip' -OutFile $zip -UseBasicParsing
    if ((Get-FileHash $zip -Algorithm SHA256).Hash -ne $sum) { throw 'This is not the Blood 0.0.30 we expect. Nothing was unpacked.' }
    New-Item -ItemType Directory -Force "$tools\blood-0.0.30" | Out-Null
    & "$env:SystemRoot\System32\tar.exe" -xf $zip -C "$tools\blood-0.0.30"
    if ($LASTEXITCODE -ne 0) { throw 'Blood could not be unpacked.' }
    New-Item -ItemType File "$tools\blood-0.0.30\complete" | Out-Null
}
foreach ($name in 'zig-0.17.0', 'shim') {
    if (-not (Test-Path "$tools\$name")) {
        if (-not $From) { throw "Say with -From which folder has $name." }
        Copy-Item "$From\$name" "$tools\$name" -Recurse
    }
}
Get-ChildItem "$tools\blood-0.0.30" | Select-Object -ExpandProperty Name
