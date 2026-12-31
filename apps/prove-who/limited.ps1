# Runs prove-who once as this account but with administrator rights switched off, and tries to stand in for Tailscale's
# pipe. It lies beside prove-who.exe. Start it over SSH: that session has no screen, so nothing can show a window.
$ErrorActionPreference = 'Stop'
$out = $PSScriptRoot
$log = "$out\limited.txt"
$job = "$out\limited-job.ps1"
@"
`$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
"administrator rights: `$admin"
foreach (`$p in 'bloodmoon-who-test-plain', 'ProtectedPrefix\Administrators\bloodmoon-who-test') {
    try { ([IO.Pipes.NamedPipeServerStream]::new(`$p)).Dispose(); "making a pipe named `${p}: works" }
    catch { "making a pipe named `${p}: refused" }
}
"@ | Set-Content -Encoding ASCII $job
Set-Content -Encoding ASCII "$out\limited-job.cmd" @"
@powershell -NoProfile -ExecutionPolicy Bypass -File $job > $log 2>&1
@$out\prove-who.exe $($args -join ' ') >> $log 2>&1
@echo finished>> $log
"@
try {
    Set-Content -Encoding ASCII $log ''
    # Trust level "basic user": the administrators group only counts for denying.
    runas /trustlevel:0x20000 "$out\limited-job.cmd" | Out-Null
    for ($i = 0; $i -lt 40 -and (Get-Content $log -Tail 1 -ErrorAction SilentlyContinue) -ne 'finished'; $i++) { Start-Sleep -Milliseconds 500 }
    Get-Content $log
} finally {
    Remove-Item $log, $job, "$out\limited-job.cmd" -ErrorAction SilentlyContinue
}
