# Runs hostproof in the signed-in person's session, which capture needs: no window, one-off task, task removed after.
# CODEC is h264, 420 or 444, or like 420/1080/30 for at most so many lines and pictures a second.
# Each run is one line of -Runs: "CONTENT CODEC SECONDS MBIT RENEW_MS LATER_MBIT [check|card]".
#   check  the stream is decoded in software and then deleted. Only the number of frames and errors is printed.
#   picture  the same, and the last picture is kept as out\last.png. Only for test pictures, never for the screen.
#   card   the same for the test card, and small pieces of the decoded card are kept in out\ for card.py. It is not the screen.
param([string[]]$Runs, [int]$Watch = 0)
$ErrorActionPreference = 'Stop'
$out = (Resolve-Path "$PSScriptRoot\..\..\out").Path
$name = 'blood-moon-hostproof-once'
$fields = 'utilization.encoder,utilization.gpu,encoder.stats.sessionCount,clocks.video,clocks.gr,pstate,power.draw'
foreach ($run in ($Runs -split ';')) {
    $p = -split $run
    $report = "$out\report.txt"; $video = "$out\hostproof.bin"
    Remove-Item $report, $video -ErrorAction SilentlyContinue
    $check = $p.Count -gt 6
    $arguments = ($p[0..5] -join ' ') + " $report" + $(if ($check) { " $video" })
    "=== $run"
    try {
        $a = New-ScheduledTaskAction -Execute "$out\hostproof.exe" -Argument $arguments -WorkingDirectory $out
        $u = New-ScheduledTaskPrincipal -UserId "$env:COMPUTERNAME\$env:USERNAME" -LogonType Interactive -RunLevel Limited
        $s = New-ScheduledTaskSettingsSet -ExecutionTimeLimit (New-TimeSpan -Minutes 15) -AllowStartIfOnBatteries -Priority 4
        Register-ScheduledTask -TaskName $name -Action $a -Principal $u -Settings $s -Force | Out-Null
        Start-ScheduledTask -TaskName $name
        Start-Sleep -Seconds ([Math]::Max(2, [int]$p[2] / 2))
        "card half way ($fields): " + (nvidia-smi "--query-gpu=$fields" --format=csv,noheader)
        "processor: $((Get-CimInstance Win32_Processor).LoadPercentage)%"
        $until = (Get-Date).AddSeconds([int]$p[2] + 40)
        while (-not (Test-Path $report) -and (Get-Date) -lt $until) { Start-Sleep -Milliseconds 300 }
        Start-Sleep -Milliseconds 500
        "exit code $((Get-ScheduledTaskInfo -TaskName $name).LastTaskResult)"
        if (Test-Path $report) { Get-Content $report } else { 'no report' }
        if ($check -and (Test-Path $video)) {
            $format = if ($p[1] -like 'h264*') { 'h264' } else { 'hevc' }
            ffprobe -v error -f $format -count_frames -select_streams v:0 -show_entries stream=codec_name,profile,level,width,height,pix_fmt,color_range,color_space,color_transfer,color_primaries,has_b_frames,nb_read_frames -of compact=p=0 $video
            "decode errors: $((ffmpeg -v error -f $format -i $video -f null - 2>&1 | Measure-Object).Count)"
            if ($p[6] -eq 'picture' -and $p[0] -match '@') { ffmpeg -v error -y -f $format -i $video -update 1 "$out\last.png"; "kept last.png" }
            if ($p[6] -eq 'card') {
                $pix = if ($p[1] -eq '444') { 'yuv444p' } else { 'yuv420p' }
                # The last picture's top left corner, untouched, as the codec holds it.
                ffmpeg -v error -y -f $format -i $video -vf "crop=1024:896:0:0" -pix_fmt $pix -update 1 -f image2 -c:v rawvideo "$out\card-$($p[1]).yuv"
                "kept card-$($p[1]).yuv: $((Get-Item "$out\card-$($p[1]).yuv").Length) bytes"
            }
        }
    } finally {
        Unregister-ScheduledTask -TaskName $name -Confirm:$false -ErrorAction SilentlyContinue
        Remove-Item $video -ErrorAction SilentlyContinue
        "task left: $([bool](Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue)), video left: $(Test-Path $video)"
    }
}
