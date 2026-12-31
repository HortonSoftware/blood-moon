# The test bench: one throwaway virtual machine, BloodMoon-Test, on the Windows PC. Run it there as an administrator.
#   make            from win11eval.iso beside this script, Microsoft's evaluation download. The folder must be named BloodMoon-Test. Opens no window and assigns no drive letter
#   start | stop | restart | remove     remove deletes the machine and its whole folder
#   shot FILE.png   what the machine's screen shows, taken from outside, so it doesn't depend on our programs
#   type VK         one key from outside, as a keyboard would press it
#   put FILE TO     copies a file into it
#   get FILE TO     and out of it
#   tasks           makes the tasks lock-, ask- and off- for both accounts: they lock, ask for an administrator and sign out
#   do 'SCRIPT'     runs PowerShell in it, as its administrator without a screen
# It has no network adapter: all of this goes through Hyper-V.
param([Parameter(Mandatory)][string]$What, [string]$A, [string]$B, [string]$Folder = $PSScriptRoot)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$Name = 'BloodMoon-Test'
$Person = 'tester'
$SecretFile = "$Folder\made-up.txt"

function Secret { [IO.File]::ReadAllText($SecretFile).Trim() }
function Login { New-Object Management.Automation.PSCredential("$Name\$Person", (ConvertTo-SecureString (Secret) -AsPlainText -Force)) }
function InVm([scriptblock]$Script, $Arguments) { Invoke-Command -VMName $Name -Credential (Login) -ScriptBlock $Script -ArgumentList $Arguments }
function System { Get-WmiObject -Namespace root\virtualization\v2 -Class Msvm_ComputerSystem -Filter "ElementName='$Name'" }

switch ($What) {
  'make' {
    if (Get-VM $Name -ErrorAction SilentlyContinue) { throw 'it is there already' }
    $free = (Get-PSDrive C).Free
    if ($free -lt 60GB) { throw "only $([int]($free / 1GB)) GB free" }
    $letters = 'abcdefghijkmnpqrstuvwxyz23456789'.ToCharArray()
    [IO.File]::WriteAllText($SecretFile, -join (1..14 | ForEach-Object { $letters[(Get-Random -Maximum $letters.Count)] }))
    $iso = "$Folder\win11eval.iso"; $disk = "$Folder\disk.vhdx"
    $dvd = "$Folder\mount-dvd"; $win = "$Folder\mount-win"; $efi = "$Folder\mount-efi"
    New-Item -ItemType Directory -Force $dvd, $win, $efi | Out-Null
    try {
      $image = Mount-DiskImage $iso -NoDriveLetter -PassThru
      $volume = ($image | Get-Volume).UniqueId
      mountvol $dvd $volume
      Get-WindowsImage -ImagePath "$dvd\sources\install.wim" | Format-Table ImageIndex, ImageName | Out-String | Write-Host
      New-VHD $disk -SizeBytes 60GB -Dynamic | Out-Null
      $n = (Mount-VHD $disk -NoDriveLetter -PassThru | Get-Disk).Number
      Initialize-Disk $n -PartitionStyle GPT
      # Windows makes a reserved partition by itself.
      $boot = New-Partition -DiskNumber $n -Size 260MB -GptType '{c12a7328-f81f-11d2-ba4b-00a0c93ec93b}'
      $boot | Format-Volume -FileSystem FAT32 -Confirm:$false | Out-Null
      $main = New-Partition -DiskNumber $n -UseMaximumSize
      $main | Format-Volume -FileSystem NTFS -Confirm:$false | Out-Null
      Add-PartitionAccessPath -DiskNumber $n -PartitionNumber $boot.PartitionNumber -AccessPath $efi
      Add-PartitionAccessPath -DiskNumber $n -PartitionNumber $main.PartitionNumber -AccessPath $win
      Expand-WindowsImage -ImagePath "$dvd\sources\install.wim" -Index 1 -ApplyPath $win | Out-Null
      bcdboot "$win\Windows" /s $efi /f UEFI
      if ($LASTEXITCODE) { throw 'bcdboot' }
      New-Item -ItemType Directory -Force "$win\Windows\Panther", "$win\proof" | Out-Null
      Copy-Item $SecretFile "$win\proof\made-up.txt"
      $xml = @"
<?xml version="1.0" encoding="utf-8"?>
<unattend xmlns="urn:schemas-microsoft-com:unattend" xmlns:wcm="http://schemas.microsoft.com/WMIConfig/2002/State">
  <settings pass="specialize">
    <component name="Microsoft-Windows-Shell-Setup" processorArchitecture="amd64" publicKeyToken="31bf3856ad364e35" language="neutral" versionScope="nonSxS"><ComputerName>$Name</ComputerName></component>
  </settings>
  <settings pass="oobeSystem">
    <component name="Microsoft-Windows-International-Core" processorArchitecture="amd64" publicKeyToken="31bf3856ad364e35" language="neutral" versionScope="nonSxS"><InputLocale>en-US</InputLocale><SystemLocale>en-US</SystemLocale><UILanguage>en-US</UILanguage><UserLocale>en-US</UserLocale></component>
    <component name="Microsoft-Windows-Shell-Setup" processorArchitecture="amd64" publicKeyToken="31bf3856ad364e35" language="neutral" versionScope="nonSxS">
      <OOBE><HideEULAPage>true</HideEULAPage><HideOnlineAccountScreens>true</HideOnlineAccountScreens><HideWirelessSetupInOOBE>true</HideWirelessSetupInOOBE><HideLocalAccountScreen>true</HideLocalAccountScreen><ProtectYourPC>3</ProtectYourPC></OOBE>
      <UserAccounts><LocalAccounts>
        <LocalAccount wcm:action="add"><Name>$Person</Name><Group>Administrators</Group><Password><Value>$(Secret)</Value><PlainText>true</PlainText></Password></LocalAccount>
        <LocalAccount wcm:action="add"><Name>other</Name><Group>Users</Group><Password><Value>$(Secret)</Value><PlainText>true</PlainText></Password></LocalAccount>
      </LocalAccounts></UserAccounts>
    </component>
  </settings>
</unattend>
"@
      [IO.File]::WriteAllText("$win\Windows\Panther\unattend.xml", $xml)
    } finally {
      mountvol $dvd /D 2>$null
      Dismount-DiskImage $iso -ErrorAction SilentlyContinue | Out-Null
      if (Test-Path $disk) { Dismount-VHD $disk -ErrorAction SilentlyContinue }
      foreach ($m in $dvd, $win, $efi) { if (Test-Path $m) { [IO.Directory]::Delete($m) } }
    }
    New-VM -Name $Name -Generation 2 -MemoryStartupBytes 4GB -VHDPath $disk -Path $Folder | Out-Null
    Set-VM -Name $Name -StaticMemory -ProcessorCount 4 -AutomaticCheckpointsEnabled $false -CheckpointType Disabled -AutomaticStartAction Nothing -AutomaticStopAction TurnOff
    Get-VMNetworkAdapter -VMName $Name | Remove-VMNetworkAdapter
    Start-VM $Name
  }
  'start' { Start-VM $Name }
  'stop' { Stop-VM $Name -Force }
  'restart' { InVm { shutdown /r /t 0 /f } }
  'remove' {
    if (Get-VM $Name -ErrorAction SilentlyContinue) { Stop-VM $Name -TurnOff -Force -ErrorAction SilentlyContinue; Remove-VM $Name -Force }
    if ((Split-Path $Folder -Leaf) -ne $Name) { throw 'that folder is not ours' }
    Remove-Item $Folder -Recurse -Force
  }
  'shot' {
    $settings = (System).GetRelated('Msvm_VirtualSystemSettingData') | Where-Object VirtualSystemType -eq 'Microsoft:Hyper-V:System:Realized'
    $w = 1024; $h = 768
    $r = (Get-WmiObject -Namespace root\virtualization\v2 -Class Msvm_VirtualSystemManagementService).GetVirtualSystemThumbnailImage($settings.__PATH, $w, $h)
    if ($r.ReturnValue) { throw "no picture: $($r.ReturnValue)" }
    Add-Type -AssemblyName System.Drawing
    $bmp = New-Object Drawing.Bitmap $w, $h, ([Drawing.Imaging.PixelFormat]::Format16bppRgb565)
    $bits = $bmp.LockBits((New-Object Drawing.Rectangle 0, 0, $w, $h), 'WriteOnly', $bmp.PixelFormat)
    [Runtime.InteropServices.Marshal]::Copy([byte[]]$r.ImageData, 0, $bits.Scan0, $w * $h * 2)
    $bmp.UnlockBits($bits); $bmp.Save($A, [Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
  }
  'type' {
    $keyboard = (System).GetRelated('Msvm_Keyboard')
    foreach ($k in $keyboard) { $k.TypeKey([uint32]$A).ReturnValue }
  }
  'put' { $s = New-PSSession -VMName $Name -Credential (Login); Copy-Item $A $B -ToSession $s; Remove-PSSession $s }
  'get' { $s = New-PSSession -VMName $Name -Credential (Login); Copy-Item $A $B -FromSession $s; Remove-PSSession $s }
  'tasks' {
    InVm {
      foreach ($t in ('lock', 'rundll32.exe', 'user32.dll,LockWorkStation'), ('ask', 'powershell.exe', '-WindowStyle Hidden -c Start-Process cmd.exe -Verb RunAs'), ('off', 'shutdown.exe', '/l')) {
        foreach ($who in 'other', 'tester') {
          (Register-ScheduledTask -Force -TaskName "$($t[0])-$who" -Action (New-ScheduledTaskAction -Execute $t[1] -Argument $t[2]) -Principal (New-ScheduledTaskPrincipal -UserId $who -LogonType Interactive)).TaskName
        }
      }
    }
  }
  'do' { InVm ([scriptblock]::Create($A)) | Out-String -Width 200 }
  default { throw "unknown: $What" }
}
