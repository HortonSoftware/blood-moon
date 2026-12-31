# Development only: runs the trial once in the signed-in session, where Windows has a desktop. No console, no visible window,
# no input. The one-off task is removed afterwards.
#   powershell -NoProfile -ExecutionPolicy Bypass -File win\trial\desk.ps1 sink 420 nv420.hevc 3840 2160 709 16667 0
$ErrorActionPreference = 'Stop'
$name = 'blood-remote-windecode-once'
$out = 'C:\Users\Stephen\projects\blood-remote\out'
$report = "$out\windecode\desk-report.txt"
Remove-Item $report -ErrorAction SilentlyContinue
try {
    $a = New-ScheduledTaskAction -Execute "$out\trial-windecode.exe" -Argument "$($args -join ' ') report=$report" -WorkingDirectory "$out\windecode"
    $p = New-ScheduledTaskPrincipal -UserId "$env:COMPUTERNAME\Stephen" -LogonType Interactive -RunLevel Limited
    $s = New-ScheduledTaskSettingsSet -ExecutionTimeLimit (New-TimeSpan -Minutes 2) -AllowStartIfOnBatteries
    Register-ScheduledTask -TaskName $name -Action $a -Principal $p -Settings $s -Force | Out-Null
    Start-ScheduledTask -TaskName $name
    $until = (Get-Date).AddSeconds(90)
    while (-not (Test-Path $report) -and (Get-Date) -lt $until) { Start-Sleep -Milliseconds 300 }
    Start-Sleep -Milliseconds 700
    if (Test-Path $report) { Get-Content $report } else { 'no report' }
    "exit code: $((Get-ScheduledTaskInfo -TaskName $name).LastTaskResult)"
} finally {
    Unregister-ScheduledTask -TaskName $name -Confirm:$false -ErrorAction SilentlyContinue
    Remove-Item $report -ErrorAction SilentlyContinue
    "task left: $([bool](Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue))"
}
