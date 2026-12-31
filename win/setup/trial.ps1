# Installs into a folder beside it instead of Program Files and the Start menu, and removes it again. Setup prints what it
# would do to Windows itself and does none of it. It also lets Windows read the task without storing it. No window opens.
# Build with scripts\build-setup.cmd first and copy this file into out\.
param([Parameter(Mandatory)][string]$Version)
$ErrorActionPreference = 'Continue'
$own = "$PSScriptRoot\trial-setup"; $from = "$own\downloads"; $programs = "$own\programs"
if (Test-Path $own) { Remove-Item -Recurse -Force $own }
$null = New-Item -ItemType Directory $from
# Nothing lies beside it: it carries all it needs. A person may also have renamed it.
$new = "$from\bloodmoon-setup (1).exe"
Copy-Item "$PSScriptRoot\bloodmoon-setup.exe" $new
$script:bad = 0
function Check($what, $ok) { if ($ok) { "ok    $what" } else { "WRONG $what"; $script:bad = 1 } }
function Show($lines) { $lines | ForEach-Object { '      ' + "$_".Replace($own, 'TRIAL').Replace("$env:COMPUTERNAME\$env:USERNAME", 'PERSON') } }
# Windows waits for a program without a console only when somebody reads what it says.
function Run($exe) { & $exe @args 2>&1 | ForEach-Object { "$_" } }
function Windows-Now {
    $keys = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\bloodmoon'
    "$(@(Get-Service bloodmoon -ErrorAction SilentlyContinue).Count) $(@(Get-NetFirewallRule -DisplayName 'Blood Moon*' -ErrorAction SilentlyContinue).Count) $(@(Get-ScheduledTask -TaskName 'Blood Moon*' -ErrorAction SilentlyContinue).Count) $(Test-Path $keys) $(Test-Path "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\Blood Moon.lnk")"
}
$before = Windows-Now
# What 0.2.0 kept in the person's own folder.
$data = "$programs\Data"; $null = New-Item -ItemType Directory $data
[IO.File]::WriteAllText("$data\blocked.txt", "nTrialDeviceCNTRL`n"); [IO.File]::WriteAllText("$data\off", '')

$v = (Get-Item $new).VersionInfo
Check 'Windows reads its name, version and maker' ($v.FileDescription -eq 'Blood Moon Setup' -and $v.ProductVersion -eq $Version -and $v.CompanyName -eq 'Horton Software')
Add-Type -AssemblyName System.Drawing
Check 'and its icon' ([System.Drawing.Icon]::ExtractAssociatedIcon($new).Width -eq 32)

$said = Run $new install --quiet --scratch $programs; $code = $LASTEXITCODE; Show $said
$there = "$programs\Blood Moon"; $link = "$programs\Menu\Blood Moon.lnk"
Check 'install ends with 0' ($code -eq 0)
$names = (Get-ChildItem $there -Recurse -File | Sort-Object Name | ForEach-Object Name) -join ' '
Check 'the files are there and no others' ($names -eq 'blocked.txt bloodmoon-host.exe bloodmoon-setup.exe LICENSE.txt off person setup.log THIRD-PARTY-NOTICES.md')
Check 'the host is the one that was built' ((Get-FileHash "$there\bloodmoon-host.exe").Hash -eq (Get-FileHash "$PSScriptRoot\bloodmoon-host.exe").Hash)
$kept = "$there\kept"; $me = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
Check 'it knows whose computer it is' ((Get-Content -Raw "$kept\person").Trim() -eq $me)
Check 'what 0.2.0 had blocked stays blocked' ((Get-Content -Raw "$kept\blocked.txt").Trim() -eq 'nTrialDeviceCNTRL')
$notices = Get-Content -Raw "$there\THIRD-PARTY-NOTICES.md"
Check 'the notices are whole, ours and the compiler''s' ($notices.Contains((Get-Content -Raw "$PSScriptRoot\..\THIRD-PARTY-NOTICES.md").Trim()) -and $notices -match 'UNICODE LICENSE')
$s = (New-Object -ComObject WScript.Shell).CreateShortcut($link)
Check 'the Start menu line opens the host' ($s.TargetPath -eq "$there\bloodmoon-host.exe" -and $s.Arguments -eq 'open')
Set-Content "$there\bloodmoon-host.exe" 'an older version'
$null = Run $new install --quiet --scratch $programs
Check 'installing over an older one replaces it' ($LASTEXITCODE -eq 0 -and (Get-FileHash "$there\bloodmoon-host.exe").Hash -eq (Get-FileHash "$PSScriptRoot\bloodmoon-host.exe").Hash)
Check 'and leaves nothing half done' (-not (Get-ChildItem $there -Include *.new, *.old -Recurse))
# From here on the choices are those in "kept": what is still in the person's folder counts only once.
Remove-Item "$kept\off"; [IO.File]::WriteAllText("$kept\blocked.txt", '')
$null = Run $new install --quiet --scratch $programs
Check 'the next update keeps what was chosen since' (-not (Test-Path "$kept\off") -and -not (Get-Content -Raw "$kept\blocked.txt"))
# A folder where a file should go: the new one can't take its place.
Set-Content "$there\bloodmoon-host.exe" 'an older version'; $same = (Get-FileHash "$there\bloodmoon-host.exe").Hash
$null = New-Item -ItemType Directory "$there\THIRD-PARTY-NOTICES.md.old\full"
$null = Run $new install --quiet --scratch $programs
Check 'an update that fails brings the older version back' ($LASTEXITCODE -eq 1 -and (Get-FileHash "$there\bloodmoon-host.exe").Hash -eq $same -and -not (Get-ChildItem $there -File -Include *.new, *.old -Recurse))
Remove-Item -Recurse "$there\THIRD-PARTY-NOTICES.md.old"
# A list that can't be read must not turn into "nobody is blocked".
Remove-Item "$kept\blocked.txt", "$kept\person"; [IO.File]::WriteAllBytes("$data\blocked.txt", [byte[]](255, 254, 0, 255))
$null = Run $new install --quiet --scratch $programs
Check 'a damaged list stops it before anything changes' ($LASTEXITCODE -eq 1 -and (Get-FileHash "$there\bloodmoon-host.exe").Hash -eq $same)
[IO.File]::WriteAllText("$data\blocked.txt", "nTrialDeviceCNTRL`n")
$null = Run $new install --quiet --scratch $programs
Check 'and with a good one it goes on' ($LASTEXITCODE -eq 0)
# Somebody has the old one open for three seconds, as a virus scanner may.
$job = Start-Job { param($f) $h = [IO.File]::Open($f, 'Open', 'Read', 'Read'); Start-Sleep 3; $h.Close() } -ArgumentList "$there\bloodmoon-host.exe"
Start-Sleep -Milliseconds 1500
$null = Run $new install --quiet --scratch $programs
Check 'it waits for a file that is in use for a moment' ($LASTEXITCODE -eq 0)
$null = $job | Wait-Job; Remove-Job $job
$null = Run "$there\bloodmoon-setup.exe" install --quiet --scratch $programs
Check 'the installed copy does not install itself' ($LASTEXITCODE -eq 1)
$null = Run $new install --quiet --for 'two words' --scratch $programs
Check 'a person that is none is refused' ($LASTEXITCODE -eq 2)

$xml = Run $new task | Out-String
try {
    $service = New-Object -ComObject Schedule.Service; $service.Connect()
    # 1: only read it.
    $null = $service.GetFolder('\').RegisterTask('Blood Moon icon', $xml, 1, $null, $null, 3)
    Check 'Windows takes the task' $true
} catch { Check "Windows takes the task: $_" $false }

$temp = @(Get-ChildItem $env:TEMP -Filter 'bloodmoon-removed-*').Count
$said = Run "$there\bloodmoon-setup.exe" remove --quiet --scratch $programs; $code = $LASTEXITCODE; Show $said
Check 'remove ends with 0' ($code -eq 0)
$names = (Get-ChildItem $there -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object Name) -join ' '
Check 'nothing is left but the block list, for the next time' ($names -eq 'blocked.txt' -and -not (Test-Path $link))
$left = @(Get-ChildItem $env:TEMP -Filter 'bloodmoon-removed-*')
Check 'its own program lies with the temporary files' ($left.Count -eq $temp + 1)
$left | Remove-Item -Force -ErrorAction SilentlyContinue
Check 'Windows itself is as it was' ((Windows-Now) -eq $before)
Remove-Item -Recurse -Force $own
exit $script:bad
