# Presses keys and moves the pointer of the test machine from outside, as a real keyboard and mouse would. Only for BloodMoon-Test.
#   vm-hands.ps1 'scan 38;scan b8;wait 300;press 164;type 9;release 164;cad;move 500 300;click 1'
# `scan` takes scan codes in hex, `press`, `release` and `type` Windows' virtual keys, `cad` is Ctrl+Alt+Del, `move` is in the machine's pixels.
# `down` and `up` hold a button and let go of it, and `wheel` turns by so many notches.
param([Parameter(Mandatory)][string]$Steps)
$ErrorActionPreference = 'Stop'
$vm = Get-WmiObject -Namespace root\virtualization\v2 -Class Msvm_ComputerSystem -Filter "ElementName='BloodMoon-Test'"
$keyboard = @($vm.GetRelated('Msvm_Keyboard'))[0]
$mouse = @($vm.GetRelated('Msvm_SyntheticMouse'))[0]
foreach ($s in $Steps.Split(';')) {
    $w = $s.Trim().Split(' ')
    $code = switch ($w[0]) {
        'wait' { Start-Sleep -Milliseconds ([int]$w[1]); 0 }
        'scan' { $b = [byte[]]($w[1..($w.Count - 1)] | ForEach-Object { [Convert]::ToByte($_, 16) }); $keyboard.TypeScancodes($b).ReturnValue }
        'press' { $keyboard.PressKey([uint32]$w[1]).ReturnValue }
        'release' { $keyboard.ReleaseKey([uint32]$w[1]).ReturnValue }
        'type' { $keyboard.TypeKey([uint32]$w[1]).ReturnValue }
        'cad' { $keyboard.TypeCtrlAltDel().ReturnValue }
        'move' { $mouse.SetAbsolutePosition([int]$w[1], [int]$w[2]).ReturnValue }
        'click' { $mouse.ClickButton([uint32]$w[1]).ReturnValue }
        'down' { $mouse.SetButtonState([uint32]$w[1], $true).ReturnValue }
        'up' { $mouse.SetButtonState([uint32]$w[1], $false).ReturnValue }
        'wheel' { $mouse.SetScrollPosition([int]$w[1]).ReturnValue }
        default { throw "unknown: $s" }
    }
    if ($code) { "${s}: $code" }
}
