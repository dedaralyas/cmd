# Time and battery on Windows' own thin taskbar strip. Hides while the taskbar is open or covered.
# Taps go straight through it to the taskbar.
$ErrorActionPreference = 'Stop'
$log = Join-Path $PSScriptRoot 'stripclock.log'
$created = $false
$mutex = New-Object Threading.Mutex($true, 'Local\StripClock', [ref]$created)
if (-not $created) { exit }
try {
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$refs = 'System.Windows.Forms', 'System.Windows.Forms.Primitives', 'System.Drawing', 'System.Drawing.Common', 'System.Drawing.Primitives',
  'System.ComponentModel.Primitives', 'System.Runtime', 'System.Runtime.InteropServices', 'System.Collections', 'System.Collections.NonGeneric', 'System.ObjectModel', 'System.Diagnostics.Process', 'Microsoft.Win32.Primitives', 'System.Private.Windows.Core', 'System.Private.Windows.GdiPlus'
Add-Type -ReferencedAssemblies $refs -IgnoreWarnings -WarningAction SilentlyContinue -TypeDefinition @"
using System; using System.Drawing; using System.Drawing.Drawing2D; using System.Drawing.Text;
using System.Runtime.InteropServices; using System.Windows.Forms;
public class StripClock : Form {
  [StructLayout(LayoutKind.Sequential)] struct RECT { public int l, t, r, b; }
  [StructLayout(LayoutKind.Sequential)] struct PT { public int x, y; }
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr FindWindow(string c, string w);
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] static extern int GetWindowRgnBox(IntPtr h, out RECT r);
  [DllImport("user32.dll")] static extern IntPtr WindowFromPoint(PT p);
  [DllImport("user32.dll")] static extern IntPtr GetAncestor(IntPtr h, uint f);
  [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int w, int hh, uint f);
  [DllImport("user32.dll")] public static extern IntPtr SetThreadDpiAwarenessContext(IntPtr c);
  readonly System.Windows.Forms.Timer timer = new System.Windows.Forms.Timer();
  string state = ""; string clock = ""; int pct; bool plugged, saver;
  [StructLayout(LayoutKind.Sequential)] struct POWER { public byte ac, flag, pct, saver; public int left, full; }
  [DllImport("kernel32.dll")] static extern bool GetSystemPowerStatus(out POWER p);
  [DllImport("user32.dll")] static extern IntPtr RegisterPowerSettingNotification(IntPtr h, ref Guid g, int f);
  [DllImport("powrprof.dll")] static extern uint PowerGetActiveScheme(IntPtr k, out IntPtr g);
  [DllImport("powrprof.dll")] static extern uint PowerReadDCValueIndex(IntPtr k, IntPtr scheme, ref Guid sub, ref Guid set, out uint v);
  [DllImport("kernel32.dll")] static extern IntPtr LocalFree(IntPtr p);
  // Wi-Fi signal via Native WiFi API: -1 = no wifi / not connected, else 0..100
  [DllImport("wlanapi.dll")] static extern uint WlanOpenHandle(uint c, IntPtr r, out uint n, out IntPtr h);
  [DllImport("wlanapi.dll")] static extern uint WlanEnumInterfaces(IntPtr h, IntPtr r, out IntPtr list);
  [DllImport("wlanapi.dll")] static extern uint WlanQueryInterface(IntPtr h, ref Guid g, int op, IntPtr r, out uint sz, out IntPtr data, IntPtr t);
  [DllImport("wlanapi.dll")] static extern void WlanFreeMemory(IntPtr p);
  [DllImport("wlanapi.dll")] static extern uint WlanCloseHandle(IntPtr h, IntPtr r);
  int wifi = -1;
  int Wifi() {
    IntPtr h; uint n; if (WlanOpenHandle(2, IntPtr.Zero, out n, out h) != 0) return -1;
    try {
      IntPtr list; if (WlanEnumInterfaces(h, IntPtr.Zero, out list) != 0) return -1;
      try {
        int num = Marshal.ReadInt32(list);
        for (int i = 0; i < num; i++) {
          IntPtr p = (IntPtr)(list.ToInt64() + 8 + i * 532);
          Guid g = (Guid)Marshal.PtrToStructure(p, typeof(Guid));
          uint sz; IntPtr data;
          if (WlanQueryInterface(h, ref g, 7, IntPtr.Zero, out sz, out data, IntPtr.Zero) != 0) continue;
          try { if (Marshal.ReadInt32(data, 0) == 1) return Marshal.ReadInt32(data, 576); }
          finally { WlanFreeMemory(data); }
        }
        return -1;
      } finally { WlanFreeMemory(list); }
    } catch { return -1; } finally { WlanCloseHandle(h, IntPtr.Zero); }
  }
  // energy saver: told = what Windows announces, always = "always on when on battery" is chosen in Settings
  static Guid esStatus = new Guid("550E8400-E29B-41D4-A716-446655440000"), esSub = new Guid("de830923-a562-41af-a086-e3a2c6bad2da"), esPolicy = new Guid("5c5bb349-ad29-4ee2-9d0b-2b25270f7a81");
  int told = -1, count; bool always; string noted = ""; public static string Log;
  protected override void OnHandleCreated(EventArgs e) { base.OnHandleCreated(e); RegisterPowerSettingNotification(Handle, ref esStatus, 0); }
  protected override void WndProc(ref Message m) {
    if (m.Msg == 0x218 && (long)m.WParam == 0x8013 && m.LParam != IntPtr.Zero && Marshal.PtrToStructure<Guid>(m.LParam) == esStatus) told = Marshal.ReadInt32(m.LParam, 20);
    base.WndProc(ref m);
  }
  // one notification at 95% while charging, one at 30% on battery; ready again after the battery moves away
  bool highReady, lowReady = true; public static string Folder;
  string Alert(int p, bool plug) {
    if (p <= 93) highReady = true; if (plug || p > 31) lowReady = true;
    if (plug && p >= 95 && highReady) { highReady = false; return "Battery is " + p + "%|You can unplug the charger."; }
    if (!plug && p <= 30 && lowReady) { lowReady = false; return "Battery is " + p + "%|Plug in the charger."; }
    return null;
  }
  void Notify(string a) {
    try {
      var i = new System.Diagnostics.ProcessStartInfo("powershell.exe") { UseShellExecute = false, CreateNoWindow = true }; var v = a.Split((char)124);
      foreach (string z in new[] { "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", System.IO.Path.Combine(Folder, "notify.ps1"), v[0], v[1] }) i.ArgumentList.Add(z);
      System.Diagnostics.Process.Start(i).Dispose(); System.IO.File.AppendAllText(Log, DateTime.Now.ToString("HH:mm:ss ") + a + "\r\n");
    } catch (Exception x) { try { System.IO.File.AppendAllText(Log, "notify failed: " + x.Message + "\r\n"); } catch { } }
  }
  void ReadPolicy() { IntPtr k; uint v; if (PowerGetActiveScheme(IntPtr.Zero, out k) != 0) return; always = PowerReadDCValueIndex(IntPtr.Zero, k, ref esSub, ref esPolicy, out v) == 0 && v == 1; LocalFree(k); } bool shown = true; Rectangle place;
  public StripClock() {
    FormBorderStyle = FormBorderStyle.None; ShowInTaskbar = false; StartPosition = FormStartPosition.Manual;
    AutoScaleMode = AutoScaleMode.None; DoubleBuffered = true; Text = "Strip clock";
    BackColor = Color.FromArgb(28, 28, 28); TransparencyKey = BackColor; Bounds = new Rectangle(0, -200, 10, 10);
    timer.Interval = 100; timer.Tick += delegate { Tick(); };
  }
  protected override bool ShowWithoutActivation { get { return true; } }
  protected override CreateParams CreateParams {
    get { var p = base.CreateParams; p.ExStyle |= 0x08000000 | 0x80 | 0x8 | 0x20 | 0x80000; return p; }
  }
  protected override void OnLoad(EventArgs e) { base.OnLoad(e); timer.Start(); }
  void Tick() {
    IntPtr tb = FindWindow("Shell_TrayWnd", null); RECT r, g = new RECT(); bool want = false;
    if (tb != IntPtr.Zero && GetWindowRect(tb, out r) && GetWindowRgnBox(tb, out g) > 1 && g.t > (r.b - r.t) / 3) {
      int h = g.b - g.t, w = h * 6;
      PT p; p.x = r.r - h; p.y = r.t + g.t + h / 2;
      IntPtr top = GetAncestor(WindowFromPoint(p), 2); IntPtr tap = FindWindow(null, "Taskbar tap");
      want = top == tb || (tap != IntPtr.Zero && top == tap);
      var now = new Rectangle(r.r - w, r.t + g.t, w, h);
      if (want) {
        if (now != place) { place = now; Invalidate(); }
        SetWindowPos(Handle, (IntPtr)(-1), place.X, place.Y, place.Width, place.Height, 0x10 | 0x200);
      }
    }
    if (want != shown) { shown = want; ShowWindow(Handle, want ? 4 : 0); }
    POWER s; if (GetSystemPowerStatus(out s)) { plugged = s.ac == 1; if (count++ % 50 == 0) ReadPolicy(); saver = s.saver == 1 || told > 0 || always;
      string note = "plugged=" + plugged + " flag=" + s.saver + " told=" + told + " always=" + always;
      if (note != noted) { noted = note; try { System.IO.File.AppendAllText(Log, DateTime.Now.ToString("HH:mm:ss ") + note + "\r\n"); } catch { } } if (s.pct <= 100) { pct = s.pct; string al = Alert(pct, plugged); if (al != null) Notify(al); } }

    if (count % 20 == 1) wifi = Wifi();
    clock = DateTime.Now.ToString("HH:mm");
    int bars = wifi < 0 ? -1 : wifi > 66 ? 3 : wifi > 33 ? 2 : 1;
    string n = clock + pct + plugged + saver + bars; if (n != state) { state = n; Invalidate(); }
  }
  static GraphicsPath Round(float x, float y, float w, float h, float r) {
    var p = new GraphicsPath(); r *= 2; p.AddArc(x, y, r, r, 180, 90); p.AddArc(x + w - r, y, r, r, 270, 90);
    p.AddArc(x + w - r, y + h - r, r, r, 0, 90); p.AddArc(x, y + h - r, r, r, 90, 90); p.CloseFigure(); return p;
  }
  protected override void OnPaint(PaintEventArgs e) {
    var g = e.Graphics; float h = Height; g.SmoothingMode = SmoothingMode.AntiAlias; g.TextRenderingHint = TextRenderingHint.AntiAlias;
    using (var f = new Font("Segoe UI Variable Text", 12 * DeviceDpi / 96f, GraphicsUnit.Pixel)) {
      var fmt = StringFormat.GenericTypographic; float x = Width - h * 0.7f;
      SizeF a = g.MeasureString(clock, f, 1000, fmt); x -= a.Width * 1.02f; var st = g.Save(); g.TranslateTransform(x, (h - a.Height * 0.94f) / 2); g.ScaleTransform(1.02f, 0.94f); g.DrawString(clock, f, Brushes.White, 0, 0, fmt); g.DrawString(clock, f, Brushes.White, 0, 0, fmt); g.Restore(st);
      // same look as Windows' own battery icon: green with a bolt when plugged in, yellow in energy saver, red when nearly empty, else white
      float u = h / 43f, bw = 34 * u, bh = 16.4f * u, by = (h - bh) / 2; x -= 18 * u + 37 * u;
      using (var pen = new Pen(Color.White, 2 * u)) {
        using (var o = Round(x + u, by, bw - 2 * u, bh, 5 * u)) g.DrawPath(pen, o);
        pen.Width = 2.4f * u; g.DrawLine(pen, x + bw + 0.8f * u, by + bh * 0.3f, x + bw + 0.8f * u, by + bh * 0.7f);
      }
      float fw = Math.Max(3 * u, (bw - 6 * u) * pct / 100f);
      Color c = plugged ? Color.FromArgb(159, 216, 159) : pct <= 6 ? Color.FromArgb(255, 95, 95) : saver ? Color.FromArgb(234, 163, 0) : Color.White;
      using (var b = new SolidBrush(c)) using (var o = Round(x + 3 * u, by + 2.7f * u, fw, bh - 5.4f * u, Math.Min(2 * u, fw / 2))) g.FillPath(b, o);
      if (plugged) {
        float[] v = { 17.5f,-6.4f, 13,2.3f, 13,3.2f, 16,3.2f, 16,8.4f, 17.3f,8.2f, 21,0, 21,-1.3f, 18,-1.3f, 18,-6.4f };
        var q = new PointF[v.Length / 2]; for (int i = 0; i < q.Length; i++) q[i] = new PointF(x + v[2 * i] * u, by + v[2 * i + 1] * u);
        using (var gap = new Pen(BackColor, 4 * u)) g.DrawPolygon(gap, q);
        g.FillPolygon(Brushes.White, q);
      }
      // Wi-Fi: a fan of arcs left of the battery; white bars by signal, dim when off
      float wr = 10.5f * u; x -= 13 * u + 2 * wr;
      float cx = x + wr, cy = by + bh * 0.9f; Color woff = Color.FromArgb(95, 95, 95);
      int bars = wifi > 66 ? 3 : wifi > 33 ? 2 : wifi > 0 ? 1 : 0;
      float[] rr = { wr, wr * 0.64f, wr * 0.3f };
      for (int i = 0; i < 3; i++) {
        Color wc = (wifi >= 0 && bars >= 3 - i) ? Color.White : woff;
        using (var pen = new Pen(wc, 2.1f * u) { StartCap = LineCap.Round, EndCap = LineCap.Round }) g.DrawArc(pen, cx - rr[i], cy - rr[i], rr[i] * 2, rr[i] * 2, 225, 90);
      }
      using (var b = new SolidBrush(wifi >= 0 ? Color.White : woff)) g.FillEllipse(b, cx - 1.6f * u, cy - 1.6f * u, 3.2f * u, 3.2f * u);
    }
  }
}
"@
$null = [StripClock]::SetThreadDpiAwarenessContext([IntPtr](-4))
"started $(Get-Date)" | Set-Content $log
[StripClock]::Log = $log; [StripClock]::Folder = $PSScriptRoot
[Windows.Forms.Application]::Run((New-Object StripClock))
} catch { "ERROR $($_ | Out-String)" | Set-Content $log } finally { $mutex.Dispose() }
