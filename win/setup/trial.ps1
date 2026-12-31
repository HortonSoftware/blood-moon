# Installs into a folder beside it instead of Program Files, and removes it again. Setup prints what it would do to Windows
# itself and does none of it. It also lets Windows read the task without storing it.
$ErrorActionPreference = 'Continue'
$own = "$PSScriptRoot\trial-setup"; $from = "$own\new"; $programs = "$own\programs"
if (Test-Path $own) { Remove-Item -Recurse -Force $own }
$null = New-Item -ItemType Directory $from
foreach ($f in 'bloodmoon-host.exe', 'bloodmoon-setup.exe') { Copy-Item "$PSScriptRoot\$f" $from }
Copy-Item "$PSScriptRoot\..\THIRD-PARTY-NOTICES.md" $from
$script:bad = 0
function Check($what, $ok) { if ($ok) { "ok    $what" } else { "WRONG $what"; $script:bad = 1 } }
function Show($lines) { $lines | ForEach-Object { '      ' + "$_".Replace($own, 'TRIAL').Replace("$env:USERDOMAIN\$env:USERNAME", 'PERSON') } }
$rules = @(Get-NetFirewallRule -DisplayName 'Blood Moon*' -ErrorAction SilentlyContinue).Count
$tasks = @(Get-ScheduledTask -TaskName 'Blood Moon*' -ErrorAction SilentlyContinue).Count

$said = & "$from\bloodmoon-setup.exe" install --scratch $programs 2>&1; $code = $LASTEXITCODE; Show $said
$there = "$programs\Blood Moon"
Check 'install ends with 0' ($code -eq 0)
$names = (Get-ChildItem $there -Recurse -File | Sort-Object Name | ForEach-Object Name) -join ' '
Check 'the three files are there and no others' ($names -eq 'bloodmoon-host.exe bloodmoon-setup.exe THIRD-PARTY-NOTICES.md')
Check 'they are the same files' ((Get-FileHash "$there\bloodmoon-host.exe").Hash -eq (Get-FileHash "$from\bloodmoon-host.exe").Hash)
$null = & "$from\bloodmoon-setup.exe" install --scratch $programs 2>&1
Check 'installing over it works' ($LASTEXITCODE -eq 0)
$null = & "$there\bloodmoon-setup.exe" install --scratch $programs 2>&1
Check 'the installed copy does not install itself' ($LASTEXITCODE -eq 1)

Set-Content "$there\mine.txt" 'x'
$null = & "$from\bloodmoon-setup.exe" remove --scratch $programs 2>&1
Check 'a file that is not ours keeps the folder, and remove says so' ($LASTEXITCODE -eq 1 -and (Get-ChildItem $there).Name -eq 'mine.txt')
Remove-Item "$there\mine.txt"
$null = & "$from\bloodmoon-setup.exe" install --scratch $programs 2>&1
$env:TEMP = $own; $env:TMP = $own
$said = & "$there\bloodmoon-setup.exe" remove --scratch $programs 2>&1; $code = $LASTEXITCODE; Show $said
Check 'the installed copy removes everything, itself too' ($code -eq 0 -and -not (Test-Path $there))
$null = & "$from\bloodmoon-setup.exe" remove --scratch $programs 2>&1
Check 'removing twice is fine' ($LASTEXITCODE -eq 0)

$xml = & "$from\bloodmoon-setup.exe" task 2>$null | Out-String
try {
    $service = New-Object -ComObject Schedule.Service; $service.Connect()
    $task = $service.NewTask(0); $task.XmlText = $xml
    Check 'Windows reads the task' ($task.Actions.Item(1).Path -like '*bloodmoon-host.exe' -and $task.Principal.RunLevel -eq 0 -and $task.Settings.ExecutionTimeLimit -eq 'PT0S')
} catch { Check "Windows reads the task: $_" $false }
Check 'no rule and no task was made' (@(Get-NetFirewallRule -DisplayName 'Blood Moon*' -ErrorAction SilentlyContinue).Count -eq $rules -and @(Get-ScheduledTask -TaskName 'Blood Moon*' -ErrorAction SilentlyContinue).Count -eq $tasks)
Start-Sleep -Milliseconds 300
Remove-Item -Recurse -Force $own
exit $script:bad
