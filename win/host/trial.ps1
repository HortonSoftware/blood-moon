# Tries supervisor and worker as two processes, in a folder of its own: another list of blocked devices, another log, no
# installation, no task, no firewall rule, no window. It shares made-up bytes, never the screen.
#   powershell -NoProfile -ExecutionPolicy Bypass -File trial.ps1 [-Viewer SECONDS]
# It lies beside bloodmoon-host.exe and bloodmoon-setup.exe. With -Viewer it only runs the host for so long and prints its
# log, for a viewer on another computer (CONTENT `pattern`). After half of it, it blocks -Block or, with -Kill, kills the
# worker while the viewer holds a key. -Desktop shares the real screen: a one-off task without a window starts the host in the
# signed-in person's session, and the icon is next to the clock for that long. No key is ever pressed here (`look`, `pattern`).
param([int]$Viewer = 0, [string]$Block = '', [switch]$Kill, [switch]$Desktop)
$ErrorActionPreference = 'Stop'
$own = "$PSScriptRoot\trial"; $log = "$own\bloodmoon\host.log"
if (Test-Path $own) { Remove-Item -Recurse -Force $own }
$null = New-Item -ItemType Directory $own
$env:LOCALAPPDATA = $own
$exe = "$PSScriptRoot\bloodmoon-host.exe"; $setup = "$PSScriptRoot\bloodmoon-setup.exe"
if (Get-NetUDPEndpoint -LocalPort 24870 -ErrorAction SilentlyContinue | Where-Object LocalAddress -ne '127.0.0.1') { throw 'UDP port 24870 is in use: another checkout is measuring' }
Add-Type -Name Nt -Namespace Trial -MemberDefinition '[DllImport("ntdll.dll")] public static extern int NtSuspendProcess(System.IntPtr h);'

$script:bad = 0
function Check($what, $ok) { if ($ok) { "ok    $what" } else { "WRONG $what"; $script:bad = 1 } }
function Wait-Until($seconds, $test) {
    $end = (Get-Date).AddSeconds($seconds)
    while ((Get-Date) -lt $end) { if (& $test) { return $true }; Start-Sleep -Milliseconds 50 }
    return $false
}
function Lines($text) { @(Get-Content $log -ErrorAction SilentlyContinue | Where-Object { $_ -match $text }).Count }
function Worker($of) { Get-CimInstance Win32_Process -Filter "ParentProcessId=$($of.Id)" | Where-Object ExecutablePath -eq $exe | Select-Object -First 1 }
$name = 'blood-moon-share-once'
function Begin {
    if (-not $Desktop) { return Begin-Here }
    if (Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue) { throw "the task $name is there: another checkout is measuring" }
    # A console that is never shown, only to give the host another folder.
    $a = New-ScheduledTaskAction -Execute "$env:SystemRoot\System32\conhost.exe" -Argument "--headless cmd.exe /d /c `"set LOCALAPPDATA=$own&& $exe look`""
    $u = New-ScheduledTaskPrincipal -UserId "$env:COMPUTERNAME\$env:USERNAME" -LogonType Interactive -RunLevel Limited
    Register-ScheduledTask -TaskName $name -Action $a -Principal $u -Settings (New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -Priority 4) -Force | Out-Null
    Start-ScheduledTask -TaskName $name
    $null = Wait-Until 10 { Supervisor }
    $p = Get-Process -Id (Supervisor).ProcessId; $null = $p.Handle; $p
}
function Supervisor { Get-CimInstance Win32_Process -Filter "Name='bloodmoon-host.exe'" | Where-Object { $_.ExecutablePath -eq $exe -and $_.CommandLine -notmatch ' work' } | Select-Object -First 1 }
function Begin-Here { $p = Start-Process -FilePath $exe -ArgumentList pattern -PassThru -WindowStyle Hidden; $null = $p.Handle; $p }
function Setup($words) {
    # Its answers go to the error output, which PowerShell would take for a failure.
    $ErrorActionPreference = 'Continue'
    $said = & $setup @words 2>&1 | ForEach-Object { "$_" }
    [pscustomobject]@{ Code = $LASTEXITCODE; Said = ($said -join "`n") }
}
$all = @()
try {
    $host1 = Begin; $all += $host1
    Check 'the worker listens' (Wait-Until 20 { (Lines 'worker: listens') -ge 1 })
    if ($Viewer -gt 0) {
        'ready'
        Start-Sleep -Seconds ([math]::Floor($Viewer / 2))
        if ($Block) { "blocked: exit code $((Setup @('block', $Block)).Code) at $((Get-Date).ToUniversalTime().ToString('HH:mm:ss.fff'))" }
        if ($Kill) { Stop-Process -Id (Worker $host1).ProcessId -Force; 'the worker was killed' }
        Start-Sleep -Seconds ([math]::Ceiling($Viewer / 2))
        if ($Kill) { Check 'the supervisor let go of the key that the worker held' ((Lines 'let go of 1 that') -eq 1) }
        if ($Desktop) { Check 'the icon is next to the clock' ((Lines 'the icon is there') -ge 1) }
        $w = Worker $host1
        if ($w) { $w = Get-Process -Id $w.ProcessId; 'worker: private {0:n1} MB, handles {1}' -f ($w.PrivateMemorySize64 / 1MB), $w.HandleCount }
        Check 'it stops when it is told to' ((Setup @('stop')).Code -eq 0)
    } else {
        $second = Begin; $all += $second
        Check 'a second supervisor ends with 1' ($second.WaitForExit(10000) -and $second.ExitCode -eq 1)

        $w = Worker $host1; $began = Get-Date
        Stop-Process -Id $w.ProcessId -Force
        Check 'a killed worker is replaced and listens again' (Wait-Until 20 { (Lines 'worker: listens') -ge 2 })
        "      after {0:n1} s" -f ((Get-Date) - $began).TotalSeconds

        $w = Worker $host1; $began = Get-Date
        $null = [Trial.Nt]::NtSuspendProcess((Get-Process -Id $w.ProcessId).Handle)
        Check 'a worker that hangs is stopped and replaced' (Wait-Until 60 { (Lines 'worker: listens') -ge 3 })
        "      after {0:n1} s" -f ((Get-Date) - $began).TotalSeconds
        Check 'and the log says why' ((Lines 'Silent') -ge 1)

        $w = Worker $host1
        Stop-Process -Id $host1.Id -Force
        Check 'the worker dies with its supervisor' (Wait-Until 5 { -not (Get-Process -Id $w.ProcessId -ErrorAction SilentlyContinue) })

        $host1 = Begin; $all += $host1
        Check 'it starts again' (Wait-Until 20 { (Lines 'worker: listens') -ge 4 })
        $w = Worker $host1; $began = Get-Date
        Check 'setup stop says it worked' ((Setup @('stop')).Code -eq 0)
        Check 'and both are gone' ($host1.WaitForExit(1000) -and $host1.ExitCode -eq 0 -and -not (Get-Process -Id $w.ProcessId -ErrorAction SilentlyContinue))
        "      after {0:n1} s" -f ((Get-Date) - $began).TotalSeconds

        $null = New-Item "$own\bloodmoon\off"
        $host1 = Begin; $all += $host1
        Start-Sleep -Seconds 2
        Check 'while sharing is off there is no worker' (-not (Worker $host1) -and -not $host1.HasExited)
        Check 'and it stops all the same' ((Setup @('stop')).Code -eq 0 -and $host1.WaitForExit(2000))
        Remove-Item "$own\bloodmoon\off"

        Check 'nobody is blocked at first' ((Setup @('blocked')).Said -eq '')
        Check 'an ID can be blocked' ((Setup @('block', 'nTrialCNTRL')).Code -eq 0 -and (Setup @('blocked')).Said -eq 'nTrialCNTRL')
        Check 'and unblocked' ((Setup @('unblock', 'nTrialCNTRL')).Code -eq 0 -and (Setup @('blocked')).Said -eq '')
        Set-Content "$own\bloodmoon\blocked.txt" 'two words'
        Check 'a broken list is said, and not overwritten' ((Setup @('blocked')).Code -eq 1 -and (Setup @('block', 'nTrialCNTRL')).Code -eq 1 -and (Get-Content "$own\bloodmoon\blocked.txt") -eq 'two words')
    }
} finally {
    if ($Desktop) { Unregister-ScheduledTask -TaskName $name -Confirm:$false -ErrorAction SilentlyContinue }
    foreach ($p in $all) { if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force } }
    'log:'
    # Device IDs stay on the PC.
    Get-Content $log -ErrorAction SilentlyContinue | ForEach-Object { '  ' + ($_ -replace '\bn\w+CNTRL\b', 'DEVICE') }
    Start-Sleep -Milliseconds 500
    Remove-Item -Recurse -Force $own
}
exit $script:bad
