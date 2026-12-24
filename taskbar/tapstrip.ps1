# A thin invisible strip along the very bottom. Tap it and the hidden taskbar opens.
# Shows only while the taskbar is hidden, so it never covers the taskbar's buttons.
$ErrorActionPreference = 'Stop'
$created = $false
$mutex = New-Object Threading.Mutex($true, 'Local\TapStrip', [ref]$created)
if (-not $created) { exit }
try {
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$refs = 'System.Windows.Forms', 'System.Windows.Forms.Primitives', 'System.Drawing', 'System.Drawing.Primitives', 'System.Runtime', 'System.Runtime.InteropServices', 'Microsoft.Win32.Primitives', 'System.ComponentModel.Primitives'
Add-Type -ReferencedAssemblies $refs -IgnoreWarnings -WarningAction SilentlyContinue -TypeDefinition @"
using System; using System.Drawing; using System.Runtime.InteropServices; using System.Windows.Forms;
public class TapStrip : Form {
  [StructLayout(LayoutKind.Sequential)] struct RECT { public int l, t, r, b; }
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr FindWindow(string c, string w);
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] static extern int GetWindowRgnBox(IntPtr h, out RECT r);
  [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int w, int hh, uint f);
  [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] static extern void keybd_event(byte k, byte s, uint f, IntPtr e);
  [DllImport("user32.dll")] public static extern IntPtr SetThreadDpiAwarenessContext(IntPtr c);
  readonly System.Windows.Forms.Timer timer = new System.Windows.Forms.Timer();
  bool shown = true; int STRIP = 24; long lastTap;
  public TapStrip() {
    FormBorderStyle = FormBorderStyle.None; ShowInTaskbar = false; StartPosition = FormStartPosition.Manual;
    AutoScaleMode = AutoScaleMode.None; BackColor = Color.Black; Opacity = 0.02; TopMost = true; Text = "Taskbar tap";
    Bounds = new Rectangle(0, -200, 10, STRIP);
    timer.Interval = 150; timer.Tick += delegate { Tick(); };
  }
  protected override bool ShowWithoutActivation { get { return true; } }
  protected override CreateParams CreateParams {
    get { var p = base.CreateParams; p.ExStyle |= 0x08000000 | 0x80 | 0x8; return p; } // NOACTIVATE | TOOLWINDOW | TOPMOST
  }
  protected override void OnLoad(EventArgs e) { base.OnLoad(e); timer.Start(); }
  bool Hidden(out RECT r) {
    r = new RECT(); IntPtr tb = FindWindow("Shell_TrayWnd", null);
    if (tb == IntPtr.Zero || !GetWindowRect(tb, out r)) return false;
    RECT g; int ret = GetWindowRgnBox(tb, out g);
    int visTop = (ret > 1) ? r.t + g.t : r.t; int full = r.b - r.t;
    return full > 0 && (r.b - visTop) < full / 2;
  }
  void Tick() {
    RECT r; bool hid = Hidden(out r);
    if (hid) {
      SetWindowPos(Handle, (IntPtr)(-1), r.l, r.b - STRIP, r.r - r.l, STRIP, 0x10 | 0x200); // bottom edge, full width, no activate
    }
    if (hid != shown) { shown = hid; ShowWindow(Handle, hid ? 4 : 0); } // SW_SHOWNOACTIVATE : SW_HIDE
  }
  void Reveal() {
    long now = Environment.TickCount64; if (now - lastTap < 400) return; lastTap = now;
    RECT r; if (!Hidden(out r)) return;
    keybd_event(0x5B, 0, 0, IntPtr.Zero); keybd_event(0x54, 0, 0, IntPtr.Zero);  // Win down, T down
    keybd_event(0x54, 0, 2, IntPtr.Zero); keybd_event(0x5B, 0, 2, IntPtr.Zero);  // T up, Win up
  }
  protected override void OnMouseDown(MouseEventArgs e) { Reveal(); }
}
"@
$null = [TapStrip]::SetThreadDpiAwarenessContext([IntPtr](-4))
[Windows.Forms.Application]::Run((New-Object TapStrip))
} catch { "ERROR $($_ | Out-String)" | Set-Content (Join-Path $PSScriptRoot 'tapstrip.log') } finally { $mutex.Dispose() }
