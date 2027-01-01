#!/bin/bash
# Builds the trial for the test machine, which has no video decoder and no encoder, into src\BRANCH-vm\out on the PC. The shipped sources stay as they are:
# a copy gets win/viewtrial/vm/decoder.txt as its decoder, and a card without video.
set -euo pipefail
cd "$(dirname "$0")/../.."
. scripts/settings.sh
here="$PC_DIR\\src\\$PC_NAME"
there="$here-vm"
scripts/to-windows.sh "robocopy . \"$there\" /E /XD out /NFL /NDL /NJH /NJS >nul & if errorlevel 8 exit 1 & if not exist \"$there\\out\" mkdir \"$there\\out\""
ssh "$PC" "cd /d \"$there\" && copy /y win\\viewtrial\\vm\\decoder.txt win\\decode\\decoder.blood >nul && powershell -NoProfile -Command \"\$f='win\\decode\\card.blood'; \$t=[IO.File]::ReadAllText(\$f); \$n=\$t.Replace('(D3D11_CREATE_DEVICE_BGRA_SUPPORT + D3D11_CREATE_DEVICE_VIDEO_SUPPORT)','D3D11_CREATE_DEVICE_BGRA_SUPPORT').Replace('    c.video = c.interface(','    // c.video = c.interface(').Replace('    c.video_context = c.interface(','    // c.video_context = c.interface('); if (\$n -eq \$t) { throw 'card.blood has changed' }; [IO.File]::WriteAllText(\$f, \$n)\" && set BLOOD_JOBS=3&& call scripts\\env.cmd && set \"LINK=/DEPENDENTLOADFLAG:0x800 libvcruntime.lib\"&& start /low /b /wait blood build bloodmoon.win.viewtrial.main -o out\\viewtrial.exe && start /low /b /wait blood build bloodmoon.win.app.main -o out\\bloodmoon.exe"
