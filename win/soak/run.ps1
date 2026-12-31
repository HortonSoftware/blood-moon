# Runs the soak.exe that lies beside it for a while and prints its private memory and handles. It opens no window and uses no
# network, but the graphics card: so not while another checkout measures.
#   powershell -NoProfile -ExecutionPolicy Bypass -File soak-run.ps1 -Seconds 120 -Visit 5
param([int]$Seconds = 120, [int]$Visit = 5, [int]$Every = 10, [int]$Rate = 60)
$ErrorActionPreference = 'Stop'
if (Get-NetUDPEndpoint -LocalPort 24870 -ErrorAction SilentlyContinue) { throw 'UDP port 24870 is in use: another checkout is measuring' }
# This run doesn't need the port. It holds it on this computer's loopback, so that no other checkout starts to measure now.
$turn = New-Object System.Net.Sockets.UdpClient((New-Object System.Net.IPEndPoint([System.Net.IPAddress]::Loopback, 24870)))
$exe = "$PSScriptRoot\soak.exe"; $said = "$PSScriptRoot\soak-said.txt"
$p = Start-Process -FilePath $exe -ArgumentList "$Seconds $Visit $Rate" -RedirectStandardError $said -PassThru -WindowStyle Hidden
$null = $p.Handle
$began = Get-Date
try {
    while (-not $p.WaitForExit($Every * 1000)) {
        $p.Refresh()
        '{0,5:n0} s  private {1,7:n1} MB  handles {2}' -f ((Get-Date) - $began).TotalSeconds, ($p.PrivateMemorySize64 / 1MB), $p.HandleCount
        if (((Get-Date) - $began).TotalSeconds -gt $Seconds + 30) { 'it did not end'; break }
    }
    if ($p.HasExited) { "exit code $($p.ExitCode)" }
} finally {
    $turn.Close()
    if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force; $p.WaitForExit() }
    Get-Content $said -ErrorAction SilentlyContinue
    Remove-Item $said -ErrorAction SilentlyContinue
}
