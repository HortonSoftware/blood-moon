# How quick the installed host's way from the screen to its network part is, on a real PC with an NVIDIA card. It installs nothing: no service, no
# firewall rule, no port, no key and no mouse. As an administrator:
#   speed.ps1 -Build                       builds out\speed.exe from a copy of this checkout, with speed.txt in the place of main
#   speed.ps1 "desktop 444 20 40;..."      each run is CONTENT CODEC SECONDS MBIT. CONTENT is desktop, or shuffle for test pictures at 60 a second
# The parts run with the same rights as installed, which takes a one-off task as SYSTEM. The task and the folder are gone afterwards. The screen's
# pictures stay in memory: the report has numbers only.
param([string]$Runs = '', [switch]$Build)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot\..\..").Path
if ($Build) {
    $copy = "$root\out\speed-src"
    if (Test-Path $copy) { Remove-Item $copy -Recurse -Force }
    robocopy $root $copy /E /XD "$root\out" /NFL /NDL /NJH /NJS | Out-Null
    $utf = New-Object Text.UTF8Encoding $false
    $main = [IO.File]::ReadAllText("$copy\win\host\host.blood"); $at = $main.IndexOf('/// The exit codes: 2 for wrong arguments')
    if ($at -lt 0) { throw 'main is not where it was' }
    [IO.File]::WriteAllText("$copy\win\host\host.blood", $main.Substring(0, $at), $utf)
    Copy-Item "$copy\win\host\speed.txt" "$copy\win\host\speed.blood"
    cmd /c "call `"$root\scripts\env.cmd`" && set `"LINK=/DEPENDENTLOADFLAG:0x800 libvcruntime.lib`" && cd /d `"$copy`" && blood build --release bloodmoon.win.host.main -o `"$root\out\speed.exe`" 2>&1"
    $code = $LASTEXITCODE
    Remove-Item $copy -Recurse -Force
    exit $code
}
$name = 'blood-moon-speed-once'; $there = "$env:ProgramData\BloodMoon-Speed"
if (Test-Path $there) { throw "$there is there already" }
$person = (New-Object Security.Principal.NTAccount((Get-CimInstance Win32_ComputerSystem).UserName)).Translate([Security.Principal.SecurityIdentifier]).Value
try {
    New-Item -ItemType Directory $there | Out-Null
    icacls $there /inheritance:r /grant '*S-1-5-18:(OI)(CI)F' '*S-1-5-32-544:(OI)(CI)F' '*S-1-5-32-545:(OI)(CI)RX' | Out-Null
    New-Item -ItemType Directory "$there\kept" | Out-Null
    Copy-Item "$root\out\speed.exe" "$there\bloodmoon-speed.exe"
    [IO.File]::WriteAllText("$there\kept\person", $person)
    foreach ($run in $Runs.Split(';')) {
        $p = -split $run
        "=== $run"
        [IO.File]::WriteAllText("$there\kept\content", $p[0])
        Remove-Item "$there\report.txt", "$there\kept\host.log" -ErrorAction SilentlyContinue
        $a = New-ScheduledTaskAction -Execute "$there\bloodmoon-speed.exe" -Argument "run $($p[2]) $($p[1]) $($p[3])"
        $u = New-ScheduledTaskPrincipal -UserId 'S-1-5-18' -LogonType ServiceAccount -RunLevel Highest
        $s = New-ScheduledTaskSettingsSet -ExecutionTimeLimit (New-TimeSpan -Minutes 5) -AllowStartIfOnBatteries -Priority 4
        Register-ScheduledTask -TaskName $name -Action $a -Principal $u -Settings $s -Force | Out-Null
        Start-ScheduledTask -TaskName $name
        Start-Sleep ([int]$p[2] / 2)
        foreach ($q in Get-CimInstance Win32_Process -Filter "Name='bloodmoon-speed.exe'") {
            "  session $($q.SessionId), $((Invoke-CimMethod -InputObject $q -MethodName GetOwner).User), $(($q.CommandLine -split ' ')[1]), sockets $(@(Get-NetUDPEndpoint -OwningProcess $q.ProcessId -ErrorAction SilentlyContinue).Count)"
        }
        "card: $(nvidia-smi '--query-gpu=utilization.encoder,utilization.gpu,encoder.stats.sessionCount,clocks.gr' --format=csv,noheader); processor $((Get-CimInstance Win32_Processor).LoadPercentage)%"
        $until = (Get-Date).AddSeconds([int]$p[2] + 20)
        while (-not (Test-Path "$there\report.txt") -and (Get-Date) -lt $until) { Start-Sleep -Milliseconds 200 }
        Start-Sleep -Milliseconds 500
        if (Test-Path "$there\report.txt") { Get-Content "$there\report.txt" } else { 'no report' }
        if (Test-Path "$there\kept\host.log") { Get-Content "$there\kept\host.log" | ForEach-Object { "log: $_" } }
        Unregister-ScheduledTask -TaskName $name -Confirm:$false
    }
} finally {
    Unregister-ScheduledTask -TaskName $name -Confirm:$false -ErrorAction SilentlyContinue
    foreach ($q in Get-CimInstance Win32_Process -Filter "Name='bloodmoon-speed.exe'") { if ($q.ExecutablePath -eq "$there\bloodmoon-speed.exe") { Stop-Process -Id $q.ProcessId -Force } }
    Start-Sleep -Milliseconds 500
    Remove-Item $there -Recurse -Force -ErrorAction SilentlyContinue
    "left: task $([bool](Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue)), folder $(Test-Path $there), programs $(@(Get-Process bloodmoon-speed -ErrorAction SilentlyContinue).Count); the installed host: $(@(Get-Process bloodmoon-host -ErrorAction SilentlyContinue).Count) processes, port 24870 $(@(Get-NetUDPEndpoint -LocalPort 24870 -ErrorAction SilentlyContinue).Count)"
}
