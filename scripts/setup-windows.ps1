# Puts the pinned tools into ROOT\tools on the AI PC, when this checkout is ROOT\src\BRANCH. Installs nothing, changes no PATH.
# Blood comes from its release page. Zig and the small stand-ins for clang and lld-link are copied from the folder -From, which is
# only read. Microsoft's C++ build tools must already be there. Safe to run again.
param([string]$From)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$root = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$tools = "$root\tools"
$sum = '096AB95093B94792736121437F43F5EED7A240D14030196C126DB79DD1F6AA0B'
New-Item -ItemType Directory -Force $tools, "$root\cache", "$root\src", "$root\out" | Out-Null
if (-not (Test-Path "$tools\blood-0.0.28\complete")) {
    $zip = "$tools\blood-0.0.28.zip"
    Invoke-WebRequest 'https://github.com/anomalyco/blood/releases/download/v0.0.28/blood-0.0.28-windows-x86_64.zip' -OutFile $zip -UseBasicParsing
    if ((Get-FileHash $zip -Algorithm SHA256).Hash -ne $sum) { throw 'This is not the Blood 0.0.28 we expect. Nothing was unpacked.' }
    New-Item -ItemType Directory -Force "$tools\blood-0.0.28" | Out-Null
    & "$env:SystemRoot\System32\tar.exe" -xf $zip -C "$tools\blood-0.0.28"
    if ($LASTEXITCODE -ne 0) { throw 'Blood could not be unpacked.' }
    New-Item -ItemType File "$tools\blood-0.0.28\complete" | Out-Null
}
foreach ($name in 'zig-0.17.0', 'shim') {
    if (-not (Test-Path "$tools\$name")) {
        if (-not $From) { throw "Say with -From which folder has $name." }
        Copy-Item "$From\$name" "$tools\$name" -Recurse
    }
}
Get-ChildItem "$tools\blood-0.0.28" | Select-Object -ExpandProperty Name
