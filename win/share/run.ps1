# Runs the share.exe that lies beside it (try.sh copies it into the checkout's out\) on the AI PC and prints its report. Capture needs the signed-in person's session, so that run is a one-off
# scheduled task without a window. The task, the program and the firewall rule are gone at the end, whatever happens.
#   -Here      in this ssh session instead, for `pattern`, which needs no screen
#   -Firewall  lets share.exe be reached from Tailscale's addresses on UDP 24870 during the run (needs an administrator)
#   -NameKeys  the report names the first keys that came. Only for viewers that make them up
#   -Inject    THE VIEWER PRESSES REAL KEYS AND BUTTONS ON THIS PC. Only when the person at this PC agreed to that
#   -Ask       only says how things are
#   -Stop      tells the share.exe beside this script to end. It lets go of all keys first. The run that started it then cleans
#              up, and if that run is gone, this does
param([string]$Content = 'pattern', [int]$Seconds = 30, [int]$Mbit = 40, [switch]$Here, [switch]$Firewall, [switch]$NameKeys, [switch]$Inject, [switch]$Ask, [switch]$Stop)
$ErrorActionPreference = 'Stop'
$out = $PSScriptRoot
$exe = "$out\share.exe"; $report = "$out\share-report.txt"
$name = 'blood-moon-share-once'; $rule = 'blood-moon-share-once'
function Ours { @(Get-CimInstance Win32_Process -Filter "Name='share.exe'" | Where-Object { $_.ExecutablePath -eq $exe }) }
function State {
    "left: task $([bool](Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue)), firewall rule $([bool](Get-NetFirewallRule -Name $rule -ErrorAction SilentlyContinue)), programs $((Ours).Count), port $(@(Get-NetUDPEndpoint -LocalPort 24870 -ErrorAction SilentlyContinue).Count)"
}
if ($Ask) { State; return }
# A killed program can't let go of a key that is down, so it is asked first and killed only when it doesn't answer.
function End-Ours {
    if (-not (Ours)) { return }
    try { $e = [Threading.EventWaitHandle]::OpenExisting('Global\bloodmoon-share-stop'); $null = $e.Set(); $e.Dispose() } catch { }
    $until = (Get-Date).AddSeconds(5)
    while ((Ours) -and (Get-Date) -lt $until) { Start-Sleep -Milliseconds 100 }
    foreach ($p in Ours) { 'killed, because it did not end when told'; Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue }
}
if ($Stop) {
    End-Ours
    Start-Sleep -Seconds 2
    # Only a task that starts this very program is ours.
    $left = Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue
    if ($left -and $left.Actions[0].Execute -eq $exe -and -not (Ours)) { Unregister-ScheduledTask -TaskName $name -Confirm:$false -ErrorAction SilentlyContinue }
    return
}
if (Ours) { throw 'share.exe is running already' }
# One host at a time on this PC, whichever checkout it comes from.
if (Get-NetUDPEndpoint -LocalPort 24870 -ErrorAction SilentlyContinue) { throw 'UDP port 24870 is in use: another checkout is measuring' }
if (Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue) { throw "the task $name is there: another checkout is measuring" }
Remove-Item $report -ErrorAction SilentlyContinue
$arguments = "$Seconds $Mbit $Content $report"
if ($Inject) { $arguments += ' --inject' } elseif ($NameKeys) { $arguments += ' --name-keys' }
try {
    if ($Firewall) {
        New-NetFirewallRule -Name $rule -DisplayName $rule -Direction Inbound -Action Allow -Program $exe -Protocol UDP -LocalPort 24870 -RemoteAddress 100.64.0.0/10 -Profile Any | Out-Null
    }
    if ($Here) {
        $p = Start-Process -FilePath $exe -ArgumentList $arguments -WorkingDirectory $out -PassThru
        $id = $p.Id
    } else {
        $a = New-ScheduledTaskAction -Execute $exe -Argument $arguments -WorkingDirectory $out
        $u = New-ScheduledTaskPrincipal -UserId "$env:COMPUTERNAME\$env:USERNAME" -LogonType Interactive -RunLevel Limited
        $s = New-ScheduledTaskSettingsSet -ExecutionTimeLimit (New-TimeSpan -Hours 3) -AllowStartIfOnBatteries -Priority 4
        Register-ScheduledTask -TaskName $name -Action $a -Principal $u -Settings $s -Force | Out-Null
        Start-ScheduledTask -TaskName $name
    }
    $until = (Get-Date).AddSeconds(10)
    while (-not (Get-NetUDPEndpoint -LocalPort 24870 -ErrorAction SilentlyContinue) -and -not (Test-Path $report) -and (Get-Date) -lt $until) { Start-Sleep -Milliseconds 200 }
    # Only Tailscale's range counts as right, and the address itself isn't printed.
    foreach ($e in @(Get-NetUDPEndpoint -LocalPort 24870 -ErrorAction SilentlyContinue)) {
        $b = ([IPAddress]$e.LocalAddress).GetAddressBytes()
        "ready, listening on a Tailscale address: $($b.Count -eq 4 -and $b[0] -eq 100 -and $b[1] -ge 64 -and $b[1] -lt 128)"
    }
    [Console]::Out.Flush()
    $until = (Get-Date).AddSeconds($Seconds + 15)
    # Somebody may end the program before its time.
    while (-not (Test-Path $report) -and (Get-Date) -lt $until) {
        Start-Sleep -Milliseconds 300
        if (-not (Get-Process -Name share -ErrorAction SilentlyContinue)) { break }
    }
    Start-Sleep -Milliseconds 500
    if (Test-Path $report) { Get-Content $report } else { 'no report' }
} finally {
    End-Ours
    if (-not $Here) { Unregister-ScheduledTask -TaskName $name -Confirm:$false -ErrorAction SilentlyContinue }
    if ($Firewall) { Remove-NetFirewallRule -Name $rule -ErrorAction SilentlyContinue }
    Remove-Item $report -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 300
    State
}
