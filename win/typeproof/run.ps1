# The number pad in Notepad with Num Lock off, on the AI PC, in the signed-in person's session.
#   powershell -NoProfile -ExecutionPolicy Bypass -File win\typeproof\run.ps1            only looks: sizes and lock keys, no key, no window
#   powershell -NoProfile -ExecutionPolicy Bypass -File win\typeproof\run.ps1 -Type      OPENS NOTEPAD, SWITCHES NUM LOCK OFF AND TYPES
# Run it with -Type only at a time that the person at that PC agreed to. Nobody should use the keyboard for the ten seconds. If
# Notepad doesn't come to the front, click on it within a minute. Num Lock is put back and the window closed afterwards.
# Build first: blood build bloodmoon.win.typeproof.main -o out\typeproof.exe
param([switch]$Type)
$ErrorActionPreference = 'Stop'
$name = 'blood-moon-typeproof-once'
$out = (Resolve-Path "$PSScriptRoot\..\..\out").Path
$exe = "$out\typeproof.exe"; $report = "$out\typeproof-report.txt"; $file = "$out\bloodmoon-numpad-proof.txt"
if (-not (Test-Path $exe)) { throw "build $exe first" }
if (Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue) { throw "the task $name is there already" }
$arguments = "look $report"
if ($Type) {
    # A running Notepad could put our file among the person's own.
    if (Get-Process -Name notepad -ErrorAction SilentlyContinue) { throw 'Notepad is open. Close it first' }
    [IO.File]::WriteAllText($file, '')
    $arguments = "type $report $file --inject"
}
Remove-Item $report -ErrorAction SilentlyContinue
try {
    $a = New-ScheduledTaskAction -Execute $exe -Argument $arguments -WorkingDirectory $out
    $p = New-ScheduledTaskPrincipal -UserId "$env:COMPUTERNAME\$env:USERNAME" -LogonType Interactive -RunLevel Limited
    $s = New-ScheduledTaskSettingsSet -ExecutionTimeLimit (New-TimeSpan -Minutes 3) -AllowStartIfOnBatteries -Priority 4
    Register-ScheduledTask -TaskName $name -Action $a -Principal $p -Settings $s -Force | Out-Null
    Start-ScheduledTask -TaskName $name
    $until = (Get-Date).AddSeconds($(if ($Type) { 90 } else { 15 }))
    while (-not (Test-Path $report) -and (Get-Date) -lt $until) { Start-Sleep -Milliseconds 300 }
    Start-Sleep -Milliseconds 500
    if (Test-Path $report) { Get-Content $report } else { 'no report' }
} finally {
    Unregister-ScheduledTask -TaskName $name -Confirm:$false -ErrorAction SilentlyContinue
    foreach ($q in @(Get-CimInstance Win32_Process -Filter "Name='typeproof.exe'" | Where-Object { $_.ExecutablePath -eq $exe })) { Stop-Process -Id $q.ProcessId -Force -ErrorAction SilentlyContinue }
    Remove-Item $report, $file -ErrorAction SilentlyContinue
    "left: task $([bool](Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue))"
}
