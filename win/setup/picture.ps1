# Takes a picture of setup's first question without showing it to anybody: the window lies on a desktop of its own, which no
# display shows. It never answers the question: it ends the program that it started.
#   powershell -NoProfile -ExecutionPolicy Bypass -File picture.ps1 [-Words remove]       over ssh. The picture is out\setup.png
# Copy it into out\ beside bloodmoon-setup.exe. A one-off task runs it once more, in the signed-in person's session, where Windows
# draws windows as people see them.
param([string]$Words = '', [switch]$Inside)
$ErrorActionPreference = 'Stop'
$to = "$PSScriptRoot\setup.png"; $said = "$PSScriptRoot\setup-picture.txt"; $name = 'blood-moon-picture-once'
if (-not $Inside) {
    Remove-Item $to, $said -ErrorAction SilentlyContinue
    $line = "--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath -Inside" + $(if ($Words) { " -Words $Words" })
    $a = New-ScheduledTaskAction -Execute "$env:SystemRoot\System32\conhost.exe" -Argument $line
    $u = New-ScheduledTaskPrincipal -UserId "$env:COMPUTERNAME\$env:USERNAME" -LogonType Interactive -RunLevel Limited
    try {
        $null = Register-ScheduledTask -TaskName $name -Action $a -Principal $u -Force
        Start-ScheduledTask -TaskName $name
        for ($i = 0; $i -lt 300 -and -not (Test-Path $said); $i++) { Start-Sleep -Milliseconds 100 }
        Start-Sleep -Milliseconds 300
        if (Test-Path $said) { Get-Content $said } else { 'no answer' }
    } finally { Unregister-ScheduledTask -TaskName $name -Confirm:$false }
    exit
}
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.Drawing; using System.Runtime.InteropServices; using System.Text; using System.Threading;
public static class Shot {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct Start { public int cb; public string a, desktop, title; public int x, y, w, h, cw, ch, fill, flags; public short show, n; public IntPtr r, i, o, e; }
    [StructLayout(LayoutKind.Sequential)] struct Made { public IntPtr process, thread; public int id, threadId; }
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr CreateDesktopW(string name, IntPtr a, IntPtr b, int flags, uint access, IntPtr s);
    [DllImport("user32.dll")] static extern bool SetThreadDesktop(IntPtr d);
    [DllImport("user32.dll")] static extern bool CloseDesktop(IntPtr d);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] static extern bool CreateProcessW(string app, StringBuilder line, IntPtr a, IntPtr b, bool inherit, int flags, IntPtr env, string folder, ref Start s, out Made m);
    [DllImport("kernel32.dll")] static extern bool TerminateProcess(IntPtr p, uint code);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr FindWindowW(IntPtr c, string t);
    [DllImport("user32.dll")] static extern bool PrintWindow(IntPtr w, IntPtr dc, uint how);
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr w, int[] r);
    [DllImport("user32.dll")] static extern IntPtr SetThreadDpiAwarenessContext(IntPtr c);
    public static string Take(string line, string to) {
        string said = "nothing";
        var t = new Thread(() => {
            var d = CreateDesktopW("blood-moon-picture", IntPtr.Zero, IntPtr.Zero, 0, 0x10000000, IntPtr.Zero);
            if (d == IntPtr.Zero || !SetThreadDesktop(d)) { said = "no desktop of its own"; return; }
            SetThreadDpiAwarenessContext(new IntPtr(-4));
            var s = new Start { desktop = "blood-moon-picture" }; s.cb = Marshal.SizeOf(s); Made m;
            if (!CreateProcessW(null, new StringBuilder(line), IntPtr.Zero, IntPtr.Zero, false, 0, IntPtr.Zero, null, ref s, out m)) { said = "setup didn't start"; return; }
            try {
                var w = IntPtr.Zero;
                for (int i = 0; i < 100 && w == IntPtr.Zero; i++) { Thread.Sleep(100); w = FindWindowW(IntPtr.Zero, "Blood Moon Setup"); }
                if (w == IntPtr.Zero) { said = "no window"; return; }
                Thread.Sleep(1000);
                var r = new int[4]; GetWindowRect(w, r);
                using (var b = new Bitmap(r[2] - r[0], r[3] - r[1])) {
                    using (var g = Graphics.FromImage(b)) { var dc = g.GetHdc(); said = "picture " + b.Width + " by " + b.Height + ": " + PrintWindow(w, dc, 2); g.ReleaseHdc(dc); }
                    b.Save(to);
                }
            } finally { TerminateProcess(m.process, 1); }
        });
        t.Start(); t.Join(); return said;
    }
}
'@
try { $text = [Shot]::Take("`"$PSScriptRoot\bloodmoon-setup.exe`" $Words".Trim(), $to) } catch { $text = "$_" }
Set-Content $said $text
