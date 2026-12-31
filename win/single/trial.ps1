# Tries the one file that people download, in a folder beside it that stands for Program Files. No window, no question,
# nothing in Windows itself: no rule, no task, no entry in the list of apps. scripts/release.sh runs it.
param([string]$Version)
$ErrorActionPreference = 'Continue'
$exe = "$PSScriptRoot\Blood-Moon-Windows-Setup.exe"
$own = "$PSScriptRoot\trial-single"; $programs = "$own\programs"; $there = "$programs\Blood Moon"
if (Test-Path $own) { Remove-Item -Recurse -Force $own }
$null = New-Item -ItemType Directory $programs
$env:TEMP = $own; $env:TMP = $own
$script:bad = 0
function Check($what, $ok) { if ($ok) { "ok    $what" } else { "WRONG $what"; $script:bad = 1 } }
function Start-One($file, $what) { $p = Start-Process $file -ArgumentList "$what `"$programs`"" -PassThru -Wait -WindowStyle Hidden; $p.ExitCode }
function Names { if (Test-Path $there) { (Get-ChildItem $there -File | Sort-Object Name | ForEach-Object Name) -join ' ' } }
function Traces {
    @(Get-NetFirewallRule -DisplayName 'Blood Moon*' -ErrorAction SilentlyContinue).Count
    @(Get-ScheduledTask -TaskName 'Blood Moon*' -ErrorAction SilentlyContinue).Count
    Test-Path 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\BloodMoon'
    Test-Path "$env:ProgramFiles\Blood Moon"
}
$before = (Traces) -join ' '

$info = (Get-Item $exe).VersionInfo
Check 'Windows shows its name and version' ($info.ProductName -eq 'Blood Moon' -and $info.FileVersion -like "$Version*")
Check 'it installs' ((Start-One $exe 'trial') -eq 0)
Check 'its files are there and no others' ((Names) -eq 'bloodmoon-host.exe bloodmoon-installer.exe bloodmoon-setup.exe THIRD-PARTY-NOTICES.md')
Check 'nothing else is left' (@(Get-ChildItem $programs).Count -eq 1)
foreach ($f in 'host', 'setup') { Check "$f came through unchanged" ((Get-FileHash "$there\bloodmoon-$f.exe").Hash -eq (Get-FileHash "$PSScriptRoot\bloodmoon-$f.exe").Hash) }
Check 'installing over it works' ((Start-One $exe 'trial') -eq 0)
Check 'the installed copy removes everything, itself too' ((Start-One "$there\bloodmoon-installer.exe" 'trial-remove') -eq 0 -and -not (Test-Path $there))

$bytes = [IO.File]::ReadAllBytes($exe)
$cut = "$own\cut.exe"; [IO.File]::WriteAllBytes($cut, $bytes[0..($bytes.Length - 2)])
Check 'a download that was cut off installs nothing' ((Start-One $cut 'trial') -eq 1 -and -not (Test-Path $there))
$changed = "$own\changed.exe"; $at = $bytes.Length - 5000; $bytes[$at] = $bytes[$at] -bxor 1; [IO.File]::WriteAllBytes($changed, $bytes)
Check 'a download with one changed byte installs nothing' ((Start-One $changed 'trial') -eq 1 -and -not (Test-Path $there))
Check 'wrong words do nothing' ((Start-One $exe 'nonsense') -eq 2)
Check 'Windows itself is as before' (((Traces) -join ' ') -eq $before)
Start-Sleep -Milliseconds 300
Remove-Item -Recurse -Force $own
exit $script:bad
