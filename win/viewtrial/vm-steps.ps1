# Runs a list of steps in the test machine with its tasks view-host and view-show, in one go. Written for win/viewtrial/vm-steps.txt and not run yet.
# batch.ps1 STEPSFILE : lines "h keys", "s name", "v powershell in vm", "o order" (window), "O order" (host), "w ms", "n" (new host lines), "r" (new report lines), "# text"
param([string]$file)
$ErrorActionPreference='Continue'; $ProgressPreference='SilentlyContinue'
$vm=(Resolve-Path "$PSScriptRoot\..\..\..\..\BloodMoon-Test").Path; $b="$vm\bench.ps1"; $h="$PSScriptRoot\vm-hands.ps1"
$out="$PSScriptRoot\..\..\out\vm"; New-Item -ItemType Directory -Force $out | Out-Null
$sec=ConvertTo-SecureString ([IO.File]::ReadAllText("$vm\made-up.txt").Trim()) -AsPlainText -Force
$ses=New-PSSession -VMName BloodMoon-Test -Credential (New-Object Management.Automation.PSCredential('BloodMoon-Test\tester',$sec))
$seen=@{h=0;r=0}
function V($t){ Invoke-Command -Session $ses -ScriptBlock ([scriptblock]::Create($t)) | Out-String -Width 200 }
function New($k,$f){ $l=@(Invoke-Command -Session $ses -ScriptBlock { param($f) if (Test-Path $f) { Get-Content $f } } -ArgumentList $f); for($i=$seen[$k];$i -lt $l.Count;$i++){ '   '+($l[$i] -replace 'InputEvent\.','' -replace 'tailnet.*?old ','old ' -replace ' used Option.*','') }; $seen[$k]=$l.Count }
foreach($line in Get-Content $file){ if(!$line.Trim()){continue}; $c,$r=$line.Split(' ',2)
 switch -CaseSensitive ($c){ 'h'{& $h $r} 's'{& $b shot "$out\$r.png"} 'v'{(V $r).Trim()} 'o'{V "[IO.File]::WriteAllText('C:\proof\view\do.new',`"$r``n`"); Move-Item -Force C:\proof\view\do.new C:\proof\view\do.txt"|Out-Null} 'O'{V "[IO.File]::WriteAllText('C:\proof\view\hd.new',`"$r``n`"); Move-Item -Force C:\proof\view\hd.new C:\proof\view\host-do.txt"|Out-Null} 'w'{Start-Sleep -Milliseconds ([int]$r)} 'n'{New h C:\proof\view\host.txt} 'r'{New r C:\proof\view\report.txt} default {"$line"} } }
Remove-PSSession $ses
