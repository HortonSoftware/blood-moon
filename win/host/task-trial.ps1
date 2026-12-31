# Tries the task that setup makes, with its own triggers but another name, another folder and no keys pressed (`look`): it starts
# the host by itself, brings it back after the supervisor was killed, and leaves it alone after "Quit". The menu's choices are sent
# to the icon's own window as messages: no click and no key. It takes about four minutes, and the icon is next to the clock for
# that long. Copy it into out\ beside bloodmoon-host.exe and bloodmoon-setup.exe.
param([int]$Post = 0)
$ErrorActionPreference = 'Stop'
if ($Post) {
    Add-Type -Name Win -Namespace Trial -MemberDefinition @'
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern System.IntPtr FindWindowW(string c, System.IntPtr t);
[DllImport("user32.dll")] public static extern bool PostMessageW(System.IntPtr w, uint m, System.IntPtr a, System.IntPtr b);
'@
    $w = [Trial.Win]::FindWindowW('BloodMoonTray', [IntPtr]::Zero)
    if ($w -ne [IntPtr]::Zero) { $null = [Trial.Win]::PostMessageW($w, 0x8002, [IntPtr]$Post, [IntPtr]::Zero) }
    exit
}
$own = "$PSScriptRoot\task-trial"; $log = "$own\bloodmoon\host.log"; $exe = "$PSScriptRoot\bloodmoon-host.exe"
$name = 'blood-moon-share-once'; $second = 'blood-moon-post-once'
if (Test-Path $own) { Remove-Item -Recurse -Force $own }
$null = New-Item -ItemType Directory $own
if (Get-Process bloodmoon-host, share -ErrorAction SilentlyContinue) { throw 'a host runs already' }
if (Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue) { throw "the task $name is there: another checkout is measuring" }
$script:bad = 0
function Check($what, $ok) { if ($ok) { "ok    $what" } else { "WRONG $what"; $script:bad = 1 } }
function Wait-Until($seconds, $test) {
    $end = (Get-Date).AddSeconds($seconds)
    while ((Get-Date) -lt $end) { if (& $test) { return $true }; Start-Sleep -Milliseconds 200 }
    return $false
}
function Lines($text) { @(Get-Content $log -ErrorAction SilentlyContinue | Where-Object { $_ -match $text }).Count }
function Hosts { @(Get-CimInstance Win32_Process -Filter "Name='bloodmoon-host.exe'" | Where-Object ExecutablePath -eq $exe) }
function Supervisor { Hosts | Where-Object CommandLine -notmatch ' work' | Select-Object -First 1 }
function Worker { Hosts | Where-Object CommandLine -match ' work' | Select-Object -First 1 }
$person = New-ScheduledTaskPrincipal -UserId "$env:COMPUTERNAME\$env:USERNAME" -LogonType Interactive -RunLevel Limited
function Choose($n) {
    $a = New-ScheduledTaskAction -Execute "$env:SystemRoot\System32\conhost.exe" -Argument "--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath -Post $n"
    $null = Register-ScheduledTask -TaskName $second -Action $a -Principal $person -Force
    Start-ScheduledTask -TaskName $second
}
try {
    [xml]$x = (& "$PSScriptRoot\bloodmoon-setup.exe" task 2>&1 | Out-String).Trim()
    # A console that is never shown, only to give the host another folder.
    $x.Task.Actions.Exec.Command = "$env:SystemRoot\System32\conhost.exe"
    $x.Task.Actions.Exec.WorkingDirectory = $PSScriptRoot
    $e = $x.CreateElement('Arguments', $x.Task.NamespaceURI)
    $e.InnerText = "--headless cmd.exe /d /c `"set LOCALAPPDATA=$own&& $exe look`""
    $null = $x.Task.Actions.Exec.InsertAfter($e, $x.Task.Actions.Exec.SelectSingleNode('*[local-name()="Command"]'))
    $began = Get-Date
    $null = Register-ScheduledTask -TaskName $name -Xml $x.OuterXml
    Check 'the task starts the host by itself' (Wait-Until 70 { (Lines 'worker: listens') -ge 1 })
    "      after {0:n0} s" -f ((Get-Date) - $began).TotalSeconds
    Check 'the icon is there' (Wait-Until 10 { (Lines 'the icon is there') -ge 1 })

    $began = Get-Date
    Stop-Process -Id (Supervisor).ProcessId -Force
    Check 'a killed supervisor comes back' (Wait-Until 70 { (Lines 'worker: listens') -ge 2 })
    "      after {0:n0} s" -f ((Get-Date) - $began).TotalSeconds
    $s = Supervisor
    Check 'and the icon with it' (Wait-Until 10 { (Lines 'the icon is there') -ge 2 })

    Choose 1
    Check '"off" ends the worker and is remembered' ((Wait-Until 15 { -not (Worker) }) -and (Test-Path "$own\bloodmoon\off"))
    Check 'and nobody listens' (-not (Get-NetUDPEndpoint -LocalPort 24870 -ErrorAction SilentlyContinue))
    Choose 1
    Check '"on" brings it back' ((Wait-Until 15 { (Lines 'worker: listens') -ge 3 }) -and -not (Test-Path "$own\bloodmoon\off"))
    Check 'all with one supervisor' ((Supervisor).ProcessId -eq $s.ProcessId)
    Choose 2
    Check '"quit" ends both' (Wait-Until 15 { -not (Hosts) })
    $starts = Lines 'supervisor: Blood Moon'
    Start-Sleep -Seconds 70
    Check 'and the task leaves it alone' (-not (Hosts) -and (Lines 'supervisor: Blood Moon') -eq $starts -and (Get-ScheduledTaskInfo -TaskName $name).LastTaskResult -eq 0)
} finally {
    foreach ($t in $name, $second) { Unregister-ScheduledTask -TaskName $t -Confirm:$false -ErrorAction SilentlyContinue }
    foreach ($h in Hosts) { Stop-Process -Id $h.ProcessId -Force -ErrorAction SilentlyContinue }
    'log:'
    Get-Content $log -ErrorAction SilentlyContinue | ForEach-Object { '  ' + $_ }
    Start-Sleep -Milliseconds 500
    Remove-Item -Recurse -Force $own
}
exit $script:bad
