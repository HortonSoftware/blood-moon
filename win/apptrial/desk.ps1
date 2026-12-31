# Development only: runs the app's trial once in the signed-in session, where Windows has a desktop. Its window stays far outside of all
# screens and takes no focus. The one-off task is removed afterwards.
#   powershell -NoProfile -ExecutionPolicy Bypass -File win\apptrial\desk.ps1 out\fonts out\apptrial-window
param([string]$fonts, [string]$folder, [string]$exe = 'out\apptrial.exe')
$ErrorActionPreference = 'Stop'
$name = 'blood-moon-apptrial-once'
$root = (Resolve-Path "$PSScriptRoot\..\..").Path
New-Item -ItemType Directory -Force "$root\$folder" | Out-Null
Remove-Item "$root\$folder\report.txt" -ErrorAction SilentlyContinue
try {
    $a = New-ScheduledTaskAction -Execute "$root\$exe" -Argument "window `"$root\$fonts`" `"$root\$folder`"" -WorkingDirectory $root
    $p = New-ScheduledTaskPrincipal -UserId "$env:COMPUTERNAME\$env:USERNAME" -LogonType Interactive -RunLevel Limited
    $s = New-ScheduledTaskSettingsSet -ExecutionTimeLimit (New-TimeSpan -Minutes 2) -AllowStartIfOnBatteries
    Register-ScheduledTask -TaskName $name -Action $a -Principal $p -Settings $s -Force | Out-Null
    Start-ScheduledTask -TaskName $name
    $until = (Get-Date).AddSeconds(100)
    do { Start-Sleep -Milliseconds 500 } while ((Get-ScheduledTask -TaskName $name).State -eq 'Running' -and (Get-Date) -lt $until)
    if (Test-Path "$root\$folder\report.txt") { Get-Content "$root\$folder\report.txt" } else { 'no report' }
    "exit code: $((Get-ScheduledTaskInfo -TaskName $name).LastTaskResult)"
} finally {
    Unregister-ScheduledTask -TaskName $name -Confirm:$false -ErrorAction SilentlyContinue
    "task left: $([bool](Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue))"
}
