# Development only: runs the trial's window and its host in the signed-in session, where Windows has a desktop and a card. The window stays far
# outside of all screens and takes no focus. Both one-off tasks are removed afterwards.
#   powershell -NoProfile -ExecutionPolicy Bypass -File win\viewtrial\desk.ps1 out\fonts out\viewtrial 127.0.0.2 'app open;wait 3000;app shot first;host locked;app quit'
param([string]$fonts, [string]$folder, [string]$address, [string]$steps, [string]$kind = 'encoder', [string]$exe = 'out\viewtrial.exe', [string]$hostexe = $exe, [string]$hostwords = '', [string]$mode = 'window')
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot\..\..").Path
$to = "$root\$folder"
New-Item -ItemType Directory -Force $to | Out-Null
Remove-Item "$to\*.txt" -ErrorAction SilentlyContinue
$names = 'blood-moon-viewtrial-host', 'blood-moon-viewtrial-app'
# `-mode measure -kind scroll` writes the session's numbers into numbers.txt. `-hostexe` and `-hostwords` run another host, such as `win/share` of an older version.
function Order([string]$file, [string]$line) {
    $until = (Get-Date).AddSeconds(5)
    while ((Test-Path $file) -and (Get-Date) -lt $until) { Start-Sleep -Milliseconds 20 }
    [IO.File]::WriteAllText("$file.new", "$line`n"); Move-Item -Force "$file.new" $file
}
function Run([string]$name, [string]$program, [string]$words) {
    $a = New-ScheduledTaskAction -Execute "$root\$program" -Argument $words -WorkingDirectory $root
    $p = New-ScheduledTaskPrincipal -UserId "$env:COMPUTERNAME\$env:USERNAME" -LogonType Interactive -RunLevel Limited
    $s = New-ScheduledTaskSettingsSet -ExecutionTimeLimit (New-TimeSpan -Minutes 5) -AllowStartIfOnBatteries
    Register-ScheduledTask -TaskName $name -Action $a -Principal $p -Settings $s -Force | Out-Null
    Start-ScheduledTask -TaskName $name
}
try {
    if ($kind -ne 'none') { Run $names[0] $hostexe $(if ($hostwords) { $hostwords } else { "$kind $address `"$to`" 240" }) }
    Run $names[1] $exe "$mode `"$root\$fonts`" `"$to`" $address"
    foreach ($s in $steps.Split(';')) {
        $who, $rest = $s.Trim().Split(' ', 2)
        switch ($who) { 'wait' { Start-Sleep -Milliseconds ([int]$rest) } 'app' { Order "$to\do.txt" $rest } 'host' { Order "$to\host-do.txt" $rest } 'endhost' { Stop-ScheduledTask -TaskName $names[0] } 'starthost' { Start-ScheduledTask -TaskName $names[0] } }
    }
    Start-Sleep -Seconds 5
    '--- window'; if (Test-Path "$to\report.txt") { Get-Content "$to\report.txt" } else { 'no report' }
    if (Test-Path "$to\numbers.txt") { '--- numbers'; Get-Content "$to\numbers.txt" }
    '--- host'; if (Test-Path "$to\host.txt") { Get-Content "$to\host.txt" -TotalCount 60 }
    "window's exit code: $((Get-ScheduledTaskInfo -TaskName $names[1]).LastTaskResult)"
} finally {
    foreach ($n in $names) { Stop-ScheduledTask -TaskName $n -ErrorAction SilentlyContinue; Unregister-ScheduledTask -TaskName $n -Confirm:$false -ErrorAction SilentlyContinue }
    "tasks left: $(@(Get-ScheduledTask -TaskName 'blood-moon-viewtrial*' -ErrorAction SilentlyContinue).Count)"
}
