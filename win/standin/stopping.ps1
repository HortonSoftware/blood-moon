# Builds out\vm\stopping-setup.exe: the real setup, except that it ends itself, as if it was killed, just before the step that BLOODMOON_STOP_AT names:
# i7 is the seventh step of an installation, f3 the third one after the new version has shown that it works. The shipped setup has no such switch,
# so this changes a copy of the source. Call it after build.cmd.
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot\..\..").Path; $copy = "$root\out\stopping-src"
if (Test-Path $copy) { Remove-Item $copy -Recurse -Force }
robocopy $root $copy /E /XD "$root\out" /NFL /NDL /NJH /NJS | Out-Null
$file = "$copy\win\setup\setup.blood"; $text = [IO.File]::ReadAllText($file); $at = '        if take(s, scratch) is .Some(why) {'
if ($text.Split([string[]]$at, 'None').Count -ne 2) { throw 'the place is not where it was' }
$stop = '        if std.sys.Env.var("BLOODMOON_STOP_AT") == .Some("${if go_on { "f" } else { "i" }}${log.split("\n").len() - 1}") { std.sys.Process.exit(99) }'
[IO.File]::WriteAllText($file, $text.Replace($at, "$stop`n$at"), (New-Object Text.UTF8Encoding $false))
cmd /c "call `"$root\scripts\env.cmd`" && set `"LINK=/DEPENDENTLOADFLAG:0x800 libvcruntime.lib`" && cd /d `"$copy`" && blood build --release bloodmoon.win.setup.main -o `"$root\out\vm\stopping-setup.exe`" 2>&1"
if ($LASTEXITCODE) { exit 1 }
Remove-Item $copy -Recurse -Force
$tools = cmd /c "call $root\scripts\env.cmd && set BLOODMOON_TOOLS" | Where-Object { $_ -like 'BLOODMOON_TOOLS=*' }
$blood = "$($tools.Substring(16))\blood-0.0.28"
Set-Location $root
& out\pack.exe setup out\vm\stopping-setup.exe out\bloodmoon-host.exe out\bloodmoon.exe out\openmono-kinky-400.ttf out\openmono-brand-700.ttf LICENSE THIRD-PARTY-NOTICES.md "$blood\LICENSE" "$blood\THIRD-PARTY-NOTICES.md" "$blood\UNICODE-LICENSE.txt" website\site\files\fonts\OpenMono-OFL.txt website\site\files\fonts\anton-OFL.txt
exit $LASTEXITCODE
