# Compares Scarlet with VS Code, Zed and Cursor on Windows: time from the start to the text on the screen, opening large files, typing, memory, size.
# It installs the other three and takes the screen, the keyboard and the foreground for itself: for the workflow's computer, not for one that somebody uses.
#
#     pwsh tools/compare-windows.ps1 -Scarlet dist\Scarlet\scarlet.exe -Work C:\compared -Rounds 7 [-Only scarlet,zed] [-Older old\scarlet.exe]
#
# With -Older an earlier Scarlet is measured too, and with "scarlet composed" in -Only this one as it is with SCARLET_COMPOSED=1.
#
# How it looks: a part of the screen is copied (BitBlt, as for any picture of the screen) again and again. No editor is asked
# anything, and none knows. How many milliseconds really lay between two looks is measured and stands with the results.
# - "Shown" is when nine tenths of the letters stand where they stand in the last picture, and nine tenths of the rest is empty as there. Which colour a letter
#   has doesn't count, because colours may come later. When a file is opened, only the places count where the file before had something else.
# - "Typing" is from sending a key until something wider than a caret has changed in the line.
# - Memory is "Working Set - Private" of Windows' performance counters, the number that Task Manager calls Memory, over all processes of the program.
#   "Private Bytes", what Windows has promised them whether it is in use or not, stands beside it.
# Every picture of the first round goes into the log for a person to look at. The later rounds are compared with it, and what differs is told.
#
# Cursor wants an account before it shows a file. For it only the time to that first page and the memory there are measured, never as "the text".
param([Parameter(Mandatory)][string]$Scarlet, [Parameter(Mandatory)][string]$Work, [int]$Rounds = 7, [string[]]$Only, [string]$Older)
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing
Add-Type -TypeDefinition @'
using System; using System.Collections.Generic; using System.ComponentModel; using System.Diagnostics; using System.Linq; using System.Runtime.InteropServices; using System.Threading;

public class Seen { public double Ms = -1; public double Every; public byte[] Last; public int Pictures; }
public class Typed { public List<double> Ms = new List<double>(); public List<double> Gaps = new List<double>(); }

public static class Eye {
    [DllImport("user32.dll")] static extern IntPtr GetDC(IntPtr w);
    [DllImport("user32.dll")] static extern int ReleaseDC(IntPtr w, IntPtr dc);
    [DllImport("gdi32.dll")] static extern IntPtr CreateCompatibleDC(IntPtr dc);
    [DllImport("gdi32.dll")] static extern bool DeleteDC(IntPtr dc);
    [DllImport("gdi32.dll")] static extern bool DeleteObject(IntPtr o);
    [DllImport("gdi32.dll")] static extern IntPtr SelectObject(IntPtr dc, IntPtr o);
    [DllImport("gdi32.dll")] static extern bool GdiFlush();
    [DllImport("gdi32.dll", SetLastError = true)] static extern bool BitBlt(IntPtr to, int x, int y, int w, int h, IntPtr from, int fx, int fy, uint how);
    [StructLayout(LayoutKind.Sequential)] struct Head { public int Size, W, H; public short Planes, Bits; public int Compression, Bytes, Xpm, Ypm, Used, Important; public int None; }
    [DllImport("gdi32.dll")] static extern IntPtr CreateDIBSection(IntPtr dc, ref Head h, uint use, out IntPtr bits, IntPtr section, uint at);
    [DllImport("winmm.dll")] public static extern uint timeBeginPeriod(uint ms);

    /// One part of the screen, to be looked at again and again.
    class Part : IDisposable {
        IntPtr screen = GetDC(IntPtr.Zero), mem, map, bits; int x, y; public int W, H;
        public Part(int[] at) {
            x = at[0]; y = at[1]; W = at[2]; H = at[3];
            var h = new Head { Size = 40, W = W, H = -H, Planes = 1, Bits = 32 };
            mem = CreateCompatibleDC(screen); map = CreateDIBSection(screen, ref h, 0, out bits, IntPtr.Zero, 0); SelectObject(mem, map);
        }
        public byte[] Look() {
            if (!BitBlt(mem, 0, 0, W, H, screen, x, y, 0x00CC0020)) throw new Win32Exception();
            GdiFlush();
            var p = new byte[W * H * 4]; Marshal.Copy(bits, p, 0, p.Length); return p;
        }
        public void Dispose() { DeleteDC(mem); DeleteObject(map); ReleaseDC(IntPtr.Zero, screen); }
    }
    static double Since(long t) { return (Stopwatch.GetTimestamp() - t) * 1000.0 / Stopwatch.Frequency; }
    static double Middle(List<double> v) { var s = v.OrderBy(x => x).ToList(); return s.Count == 0 ? 0 : s[s.Count / 2]; }
    public static byte[] Look(int[] at) { using (var p = new Part(at)) return p.Look(); }

    /// Where something stands: what differs from the colour that is the most usual in its row of the last picture.
    static int[] Ground(byte[] p, int w, int h) {
        var g = new int[h * 3]; var row = new byte[w];
        for (int y = 0; y < h; y++) for (int c = 0; c < 3; c++) {
            for (int x = 0; x < w; x++) row[x] = p[(y * w + x) * 4 + c];
            Array.Sort(row); g[y * 3 + c] = row[w / 2];
        }
        return g;
    }
    static bool[] Ink(byte[] p, int[] g, int w, int h) {
        var o = new bool[w * h];
        for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) { int i = y * w + x; o[i] = Math.Abs(p[i * 4] - g[y * 3]) > 60 || Math.Abs(p[i * 4 + 1] - g[y * 3 + 1]) > 60 || Math.Abs(p[i * 4 + 2] - g[y * 3 + 2]) > 60; }
        return o;
    }
    /// How much of two pictures' letters is the same, from 0 to 1.
    public static double Same(byte[] a, byte[] b, int w, int h) {
        var i = Ink(a, Ground(a, w, h), w, h); var j = Ink(b, Ground(b, w, h), w, h); int both = 0, any = 0;
        for (int k = 0; k < i.Length; k++) { if (i[k] && j[k]) both++; if (i[k] || j[k]) any++; }
        return any == 0 ? 1 : (double)both / any;
    }
    static int New(byte[] p, byte[] old, int w, int h) {
        var g = Ground(p, w, h); var a = Ink(p, g, w, h); var b = old == null ? null : Ink(old, g, w, h); int n = 0;
        for (int i = 0; i < a.Length; i++) if (a[i] && (b == null || !b[i])) n++;
        return n;
    }
    /// Looks until nothing has changed for `still` ms and there are letters that weren't there before; then says when they were there.
    public static Seen Watch(int[] at, long since, byte[] old, double still, double most) {
        var all = new List<KeyValuePair<double, byte[]>>(); var gaps = new List<double>(); var o = new Seen(); int w = at[2], h = at[3];
        using (var part = new Part(at)) {
            all.Add(new KeyValuePair<double, byte[]>(0, part.Look()));
            double last = Since(since), before = last;
            while (true) {
                double now = Since(since); var p = part.Look();
                gaps.Add(now - before); before = now;
                if (!p.AsSpan().SequenceEqual(all[all.Count - 1].Value)) { all.Add(new KeyValuePair<double, byte[]>(Since(since), p)); last = now; }
                if (now > most) break;
                if (now - last > still && all.Count > 1) { if (New(p, old, w, h) >= 300) break; last = now; }
                Thread.Sleep(1);
            }
        }
        var end = all[all.Count - 1].Value; var g = Ground(end, w, h); var ends = Ink(end, g, w, h); var olds = old == null ? null : Ink(old, g, w, h);
        o.Last = end; o.Every = Middle(gaps); o.Pictures = all.Count;
        if (New(end, old, w, h) < 300) return o;
        foreach (var s in all.Skip(1)) {
            var now = Ink(s.Value, g, w, h); int letters = 0, there = 0, rest = 0, empty = 0;
            for (int i = 0; i < now.Length; i++) {
                if (olds != null && olds[i] == ends[i]) continue;
                if (ends[i]) { letters++; if (now[i]) there++; } else { rest++; if (!now[i]) empty++; }
            }
            if (there >= 0.9 * letters && empty >= 0.9 * rest) { o.Ms = s.Key; return o; }
        }
        return o;
    }
    /// Types the letters one after the other, and says for each how long it took until the line had changed. -1: not within 15 seconds.
    public static void Type(int[] at, string letters, Random dice, Typed o) {
        using (var part = new Part(at)) foreach (char letter in letters) {
            // A look ends with a picture of the screen. The key comes at any time after that, not always at the same.
            var before = part.Look(); Thread.Sleep(dice.Next(0, 17)); long since = Stopwatch.GetTimestamp(); Hand.Press((ushort)char.ToUpper(letter));
            double last = 0;
            while (true) {
                // No pause here: a look at the screen waits for the next picture that Windows puts together anyway.
                var p = part.Look(); double now = Since(since); o.Gaps.Add(now - last); last = now;
                int columns = 0;
                if (!p.AsSpan().SequenceEqual(before)) for (int x = 0; x < part.W; x++) for (int y = 0; y < part.H; y++) {
                    int i = (y * part.W + x) * 4;
                    if (Math.Abs(p[i] - before[i]) > 40 || Math.Abs(p[i + 1] - before[i + 1]) > 40 || Math.Abs(p[i + 2] - before[i + 2]) > 40) { columns++; break; }
                }
                // A caret is two or three columns wide, a letter more.
                if (columns >= 5) { o.Ms.Add(now); break; }
                if (now > 15000) { o.Ms.Add(-1); break; }
            }
            Thread.Sleep(dice.Next(120, 250));
        }
    }
    [DllImport("dwmapi.dll")] static extern int DwmFlush();
    /// Milliseconds between two pictures that Windows puts together.
    public static double Beat() { DwmFlush(); long t = Stopwatch.GetTimestamp(); for (int i = 0; i < 120; i++) DwmFlush(); return Since(t) / 120; }
}

public static class Hand {
    [StructLayout(LayoutKind.Explicit, Size = 40)] struct Input { [FieldOffset(0)] public uint Kind; [FieldOffset(8)] public ushort Key; [FieldOffset(10)] public ushort Scan; [FieldOffset(12)] public uint How; }
    [DllImport("user32.dll", SetLastError = true)] static extern uint SendInput(uint n, Input[] i, int size);
    [DllImport("user32.dll")] static extern uint MapVirtualKey(uint k, uint how);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern short VkKeyScan(char c);
    static Input Of(ushort k, bool up) { bool far = k >= 0x21 && k <= 0x28 || k == 0x2D || k == 0x2E; return new Input { Kind = 1, Key = k, Scan = (ushort)MapVirtualKey(k, 0), How = (far ? 1u : 0) | (up ? 2u : 0) }; }
    /// Presses the keys together and lets them go.
    public static void Press(params ushort[] keys) {
        var all = keys.Select(k => Of(k, false)).Concat(keys.Reverse().Select(k => Of(k, true))).ToArray();
        if (SendInput((uint)all.Length, all, 40) != all.Length) throw new Win32Exception();
    }
    public static void Write(string text, int pause) { foreach (char c in text) { short k = VkKeyScan(c); if ((k & 0x100) != 0) Press(0x10, (ushort)(k & 0xff)); else Press((ushort)(k & 0xff)); Thread.Sleep(pause); } }
}

public class Program {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct Startup { public int Size; public string A, B, C; public int X, Y, W, H, CW, CH, Fill, Flags; public short Show, D; public IntPtr E, F, G, I; }
    [StructLayout(LayoutKind.Sequential)] struct Made { public IntPtr Process, Thread; public int Pid, Tid; }
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool CreateProcessW(string app, char[] line, IntPtr a, IntPtr b, bool inherit, uint how, IntPtr env, string dir, ref Startup s, out Made m);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr CreateJobObjectW(IntPtr a, string name);
    [DllImport("kernel32.dll", SetLastError = true)] static extern bool AssignProcessToJobObject(IntPtr job, IntPtr p);
    [DllImport("kernel32.dll", SetLastError = true)] static extern bool QueryInformationJobObject(IntPtr job, int what, IntPtr to, int size, IntPtr got);
    [DllImport("kernel32.dll")] static extern bool TerminateJobObject(IntPtr job, uint code);
    [DllImport("kernel32.dll")] static extern uint ResumeThread(IntPtr t);
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
    IntPtr job; public long Since; public int Pid;
    /// Starts it in a job of its own, which holds all that it starts in turn.
    public Program(string exe, string words, string dir) {
        job = CreateJobObjectW(IntPtr.Zero, null);
        var s = new Startup(); s.Size = Marshal.SizeOf(s); Made m;
        Since = Stopwatch.GetTimestamp();
        if (!CreateProcessW(exe, ("\"" + exe + "\" " + words + "\0").ToCharArray(), IntPtr.Zero, IntPtr.Zero, false, 4, IntPtr.Zero, dir, ref s, out m)) throw new Win32Exception();
        if (!AssignProcessToJobObject(job, m.Process)) throw new Win32Exception();
        Pid = m.Pid; ResumeThread(m.Thread); CloseHandle(m.Thread); CloseHandle(m.Process);
    }
    public int[] Pids() {
        IntPtr b = Marshal.AllocHGlobal(8192);
        try {
            if (!QueryInformationJobObject(job, 3, b, 8192, IntPtr.Zero)) throw new Win32Exception();
            int n = Marshal.ReadInt32(b, 4); return Enumerable.Range(0, n).Select(i => (int)Marshal.ReadInt64(b, 8 + 8 * i)).ToArray();
        } finally { Marshal.FreeHGlobal(b); }
    }
    /// Seconds of processor time that all of them used, those that ended too.
    public double Used() {
        IntPtr b = Marshal.AllocHGlobal(48);
        try { if (!QueryInformationJobObject(job, 1, b, 48, IntPtr.Zero)) throw new Win32Exception(); return (Marshal.ReadInt64(b, 0) + Marshal.ReadInt64(b, 8)) / 1e7; }
        finally { Marshal.FreeHGlobal(b); }
    }
    public void End() { TerminateJobObject(job, 1); for (int i = 0; i < 100 && Pids().Length > 0; i++) Thread.Sleep(50); CloseHandle(job); }
}

public static class Win {
    [StructLayout(LayoutKind.Sequential)] public struct Box { public int L, T, R, B; }
    delegate bool Each(IntPtr w, IntPtr p);
    [DllImport("user32.dll")] static extern bool EnumWindows(Each e, IntPtr p);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr w);
    [DllImport("user32.dll")] static extern bool IsZoomed(IntPtr w);
    [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr w, int how);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr w, out int pid);
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr w, out Box b);
    [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr w, IntPtr after, int x, int y, int cx, int cy, uint how);
    [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr w);
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] static extern bool PostMessageW(IntPtr w, uint m, IntPtr a, IntPtr b);
    [DllImport("user32.dll")] static extern bool SystemParametersInfoW(uint what, uint n, IntPtr p, uint how);
    [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
    [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowTextW(IntPtr w, char[] s, int n);
    [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr w, int what, out Box b, int size);
    public static string Title(IntPtr w) { var s = new char[300]; return new string(s, 0, GetWindowTextW(w, s, 300)); }
    /// The largest window of these processes, or 0.
    public static IntPtr Of(int[] pids) {
        IntPtr best = IntPtr.Zero; long most = 0;
        EnumWindows((w, p) => { int pid; GetWindowThreadProcessId(w, out pid); Box b; if (pids.Contains(pid) && IsWindowVisible(w) && GetWindowRect(w, out b)) { long n = (long)(b.R - b.L) * (b.B - b.T); if (n > most) { most = n; best = w; } } return true; }, IntPtr.Zero);
        return best;
    }
    /// What of it is seen, without the invisible border: left, top, width, height.
    public static int[] Where(IntPtr w) { Box b; DwmGetWindowAttribute(w, 9, out b, 16); return new[] { b.L, b.T, b.R - b.L, b.B - b.T }; }
    public static void Place(IntPtr w, int[] at) {
        if (IsZoomed(w)) { ShowWindow(w, 9); Thread.Sleep(500); }
        for (int i = 0; i < 3; i++) {
            Box b; GetWindowRect(w, out b); var v = Where(w);
            SetWindowPos(w, IntPtr.Zero, b.L + at[0] - v[0], b.T + at[1] - v[1], b.R - b.L + at[2] - v[2], b.B - b.T + at[3] - v[3], 0x14); Thread.Sleep(300);
        }
    }
    public static bool Front(IntPtr w) { for (int i = 0; i < 20 && GetForegroundWindow() != w; i++) { SetForegroundWindow(w); Thread.Sleep(100); } return GetForegroundWindow() == w; }
    public static void Close(IntPtr w) { PostMessageW(w, 0x10, IntPtr.Zero, IntPtr.Zero); }
    /// Anybody may put a window in front, and windows don't fly in: the same for all.
    public static void Calm() {
        SystemParametersInfoW(0x2001, 0, IntPtr.Zero, 0);
        var b = Marshal.AllocHGlobal(8); Marshal.WriteInt32(b, 8); Marshal.WriteInt32(b, 4, 0); SystemParametersInfoW(0x49, 8, b, 0); Marshal.FreeHGlobal(b);
    }
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct Mode { [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string Name; public short A, B, Size, Extra; public int Fields, X, Y, Turn, Fixed; public short C, D, E, F, G; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string Form; public short Log; public int Bits, W, H, Flags, Hz, I, J, K, L, M, N, O, P; }
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern bool EnumDisplaySettingsW(string d, int n, ref Mode m);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int ChangeDisplaySettingsW(ref Mode m, uint how);
    static Mode Fresh() { var m = new Mode(); m.Size = (short)Marshal.SizeOf(m); return m; }
    public static string Size(int w, int h) {
        var all = new List<string>(); var m = Fresh(); int answer = -99;
        for (int i = 0; EnumDisplaySettingsW(null, i, ref m); i++) { all.Add(m.W + "x" + m.H + "@" + m.Hz); if (m.W == w && m.H == h && answer != 0) { var n = m; answer = ChangeDisplaySettingsW(ref n, 0); } m = Fresh(); }
        m = Fresh(); EnumDisplaySettingsW(null, -1, ref m);
        return m.W + "x" + m.H + " at " + m.Hz + " Hz (of " + string.Join(" ", all.Distinct()) + ")";
    }
}
'@

# ---- What is compared

$pinned = @(
    @{ id = "Microsoft.VisualStudioCode"; version = "1.151.1"; named = "Microsoft Visual Studio Code*"; exe = "Code.exe" }
    @{ id = "ZedIndustries.Zed"; version = "1.33.0"; named = "Zed*"; exe = "Zed.exe" }
    @{ id = "Anysphere.Cursor"; version = "3.36.19"; named = "Cursor*", "Grok Build*"; exe = "Cursor.exe", "Grok Build.exe" }
)
$quiet = [ordered]@{ "telemetry.telemetryLevel" = "off"; "update.mode" = "none"; "extensions.autoUpdate" = "off"; "extensions.autoCheckUpdates" = $false
    "workbench.startupEditor" = "none"; "security.workspace.trust.enabled" = $false; "workbench.enableExperiments" = $false }
$bare = [ordered]@{}; $quiet.Keys | ForEach-Object { $bare[$_] = $quiet[$_] }; $bare["chat.disableAIFeatures"] = $true
$zedQuiet = @{ telemetry = @{ diagnostics = $false; metrics = $false }; auto_update = $false; session = @{ trust_all_worktrees = $true }; enable_language_server = $false }

New-Item -ItemType Directory -Force $Work | Out-Null
$Work = (Resolve-Path $Work).Path
$Scarlet = (Resolve-Path $Scarlet).Path
$pictures = Join-Path $Work "pictures"; New-Item -ItemType Directory -Force $pictures | Out-Null
$project = Join-Path $Work "project"; $small = Join-Path $project "src\small.rs"; $now = Join-Path $Work "now"
$codeArgs = "--user-data-dir=`"$now\data`" --extensions-dir=`"$now\extensions`""

# "at": where lines 3 to 20 of the text are, seen from the window's upper left corner: x, y, w, h. "line": where line 2 is, in which is typed.
$editors = [ordered]@{
    "scarlet" = @{ at = 301, 130, 496, 392; line = 301, 109, 440, 19; words = ""; keeps = "Scarlet\last"; text = "scarlet 1`nfolder`t$project`nat`t0`ntab`t0`t0`t$small`n"; env = @{ APPDATA = $now } }
    "vscode" = @{ from = "Microsoft.VisualStudioCode"; at = 420, 128, 440, 342; line = 420, 109, 440, 19; words = "$codeArgs `"$project`" `"$small`""; keeps = "data\User\settings.json"; text = ($quiet | ConvertTo-Json) }
    "vscode, no AI, no extensions" = @{ from = "Microsoft.VisualStudioCode"; at = 420, 128, 440, 342; line = 420, 109, 440, 19; words = "$codeArgs --disable-extensions `"$project`" `"$small`""; keeps = "data\User\settings.json"; text = ($bare | ConvertTo-Json) }
    "zed" = @{ from = "ZedIndustries.Zed"; at = 84, 159, 490, 432; line = 84, 137, 440, 19; words = "--user-data-dir `"$now\data`" `"$project`" `"$small`""; keeps = "data\config\settings.json"; text = ($zedQuiet | ConvertTo-Json); env = @{ ZED_ALLOW_EMULATED_GPU = "1" } }
    "cursor" = @{ from = "Anysphere.Cursor"; at = 421, 314, 440, 230; line = $null; words = "$codeArgs `"$project`" `"$small`""; keeps = "data\User\settings.json"; text = ($quiet | ConvertTo-Json) }
}
# What is typed is looked for in parts of one size, so that a look takes as long for each of them.
$editors["scarlet composed"] = $editors["scarlet"].Clone(); $editors["scarlet composed"].env = @{ APPDATA = $now; SCARLET_COMPOSED = "1" }
if (-not $Only) { $Only = @($editors.Keys | Where-Object { $_ -ne "scarlet composed" }) }
if ($Older) { $Older = (Resolve-Path $Older).Path; $editors["scarlet before"] = $editors["scarlet"].Clone(); $Only += "scarlet before" }
if ($Only) { foreach ($n in @($editors.Keys)) { if ($n -notin $Only) { $editors.Remove($n) } } }

# ---- Pictures

function Look($name, $at) {
    if (-not $at) { $b = [int[]](0, 0, $script:wide, $script:high) } else { $b = [int[]]$at }
    $p = New-Object System.Drawing.Bitmap $b[2], $b[3]
    $g = [System.Drawing.Graphics]::FromImage($p)
    $g.CopyFromScreen($b[0], $b[1], 0, 0, $p.Size)
    $name = $name -replace '[^a-zA-Z0-9]+', '-'
    $p.Save((Join-Path $pictures "$name.png"))
    if ($env:PICTURES_IN_LOG) {
        $m = New-Object IO.MemoryStream
        $p.Save($m, [System.Drawing.Imaging.ImageFormat]::Jpeg)
        $words = [Convert]::ToBase64String($m.ToArray())
        Write-Host "::group::picture $name"
        Write-Host "Letters in the next lines: $($words.Length)"
        for ($i = 0; $i -lt $words.Length; $i += 4000) { Write-Host ("jpg:${name}:" + $words.Substring($i, [Math]::Min(4000, $words.Length - $i))) }
        Write-Host "::endgroup::"
    }
    $g.Dispose(); $p.Dispose()
}
function Note($what) { Write-Host "NOTE $what"; $script:notes += $what }
function Megabytes($folder) { [Math]::Round((Get-ChildItem -Recurse -File -Force $folder | Measure-Object Length -Sum).Sum / 1e6, 1) }

# ---- The computer

$script:notes = @()
[Win]::SetProcessDPIAware() | Out-Null
[Eye]::timeBeginPeriod(1) | Out-Null
[Win]::Calm()
$screen = [Win]::Size(1920, 1080)
Start-Sleep 2
$script:wide, $script:high = [int[]](($screen -split " ")[0] -split "x")
$cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
$facts = [ordered]@{
    windows = "$((Get-CimInstance Win32_OperatingSystem).Caption) $([Environment]::OSVersion.Version)"
    image = "$env:ImageOS $env:ImageVersion"
    processor = "$($cpu.Name.Trim()), $([Environment]::ProcessorCount) logical"
    memory = "{0:N1} GB" -f ((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1e9)
    graphics = (Get-CimInstance Win32_VideoController | ForEach-Object Name) -join ", "
    screen = $screen
    beat = "{0:N1} ms between two pictures that Windows puts together" -f [Eye]::Beat()
    defender = $(try { "real-time protection: $((Get-MpComputerStatus).RealTimeProtectionEnabled)" } catch { "unknown" })
    scarlet = (Get-FileHash $Scarlet).Hash.ToLowerInvariant()
    commit = "$env:GITHUB_SHA"
}
$facts.GetEnumerator() | ForEach-Object { "{0,-10} {1}" -f $_.Key, $_.Value }

# ---- Getting and installing them. winget checks the installer against the checksum in its manifest; it is told here once more.

$sizes = [ordered]@{}; $exe = @{}
$zip = Join-Path $Work "scarlet.zip"
Compress-Archive -Path (Join-Path (Split-Path $Scarlet) "*") -DestinationPath $zip -Force
$sizes["scarlet"] = @{ version = "this build"; download = [Math]::Round((Get-Item $zip).Length / 1e6, 1); disk = Megabytes (Split-Path $Scarlet); from = "the zip" }
$exe["scarlet"] = $Scarlet
if ($editors["scarlet composed"]) { $exe["scarlet composed"] = $Scarlet; $sizes["scarlet composed"] = $sizes["scarlet"] }
if ($editors["scarlet before"]) { $exe["scarlet before"] = $Older; $sizes["scarlet before"] = @{ version = "before"; download = 0; disk = Megabytes (Split-Path $Older); from = "an earlier run" } }
"winget $(winget --version)"
foreach ($e in $pinned) {
    if (-not ($editors.Values | Where-Object { $_.from -eq $e.id })) { continue }
    $to = Join-Path $Work "installers\$($e.id)"; New-Item -ItemType Directory -Force $to | Out-Null
    foreach ($v in @("--version", $e.version), @()) {
        winget download --id $e.id --exact @v --architecture x64 --skip-dependencies --download-directory $to --accept-package-agreements --accept-source-agreements --disable-interactivity | Where-Object { $_ -match '\w{4}' -and $_ -notmatch '[█▒]' } | Out-Host
        if ($LASTEXITCODE -eq 0) { break }
        Note "winget has no $($e.id) $($e.version): taking the newest"
    }
    $file = Get-ChildItem $to -File | Where-Object Extension -in ".exe", ".msi" | Select-Object -First 1
    if (-not $file) { throw "No installer of $($e.id)" }
    $manifest = Get-ChildItem $to -Recurse -File -Filter *.yaml | Get-Content -Raw
    $told = [regex]::Match($manifest, 'InstallerSha256:\s*([0-9A-Fa-f]{64})').Groups[1].Value
    $sha = (Get-FileHash $file.FullName).Hash
    if ($told -ne $sha) { throw "$($e.id): the checksum is $sha, the manifest says $told" }
    $url = [regex]::Match($manifest, 'InstallerUrl:\s*(\S+)').Groups[1].Value
    $version = [regex]::Match($manifest, 'PackageVersion:\s*(\S+)').Groups[1].Value
    # All three are made with Inno Setup.
    $p = Start-Process $file.FullName -ArgumentList "/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART", "/SP-", "/CURRENTUSER", "/MERGETASKS=!runcode,!desktopicon" -PassThru
    if (-not $p.WaitForExit(600000)) { throw "$($e.id): the installer doesn't end" }
    $place = Get-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*", "HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*" -ErrorAction SilentlyContinue |
        Where-Object { $d = $_.DisplayName; $d -and ($e.named | Where-Object { $d -like $_ }) } | Select-Object -First 1
    if (-not $place) { throw "$($e.id) isn't installed (exit code $($p.ExitCode))" }
    $folder = $place.InstallLocation.TrimEnd("\")
    $found = $e.exe | ForEach-Object { Join-Path $folder $_ } | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $found) { Get-ChildItem $folder | Out-Host; throw "$($e.id): no program in $folder" }
    foreach ($n in $editors.Keys) { if ($editors[$n].from -eq $e.id) {
        $exe[$n] = $found
        $sizes[$n] = @{ version = $version; download = [Math]::Round($file.Length / 1e6, 1); disk = Megabytes $folder; from = $url; sha256 = $sha.ToLowerInvariant() }
    } }
    "{0} {1}: {2} -> {3}, {4} MB, on the disk {5} MB, sha256 {6}" -f $place.DisplayName, $version, $url, $found, ($file.Length / 1e6), (Megabytes $folder), $sha.ToLowerInvariant()
}

# ---- Starting and closing

# No language server in any of them: rustup leaves one on GitHub's computers, or something that looks like one.
$env:PATH = ($env:PATH -split ";" | Where-Object { $_ -notmatch '\.cargo' }) -join ";"
function Begin($name, [bool]$fresh = $true) {
    if ($fresh) {
        if (Test-Path $now) { Remove-Item -Recurse -Force $now }
        Copy-Item -Recurse -Force (Join-Path $Work "kept\$name") $now
    }
    [Win]::SetCursorPos($script:wide - 1, $script:high - 1) | Out-Null
    $e = $editors[$name]; $was = @{}
    if ($e.env) { foreach ($k in $e.env.Keys) { $was[$k] = [Environment]::GetEnvironmentVariable($k); [Environment]::SetEnvironmentVariable($k, $e.env[$k]) } }
    try { return [Program]::new($exe[$name], $e.words, $project) }
    finally { foreach ($k in $was.Keys) { [Environment]::SetEnvironmentVariable($k, $was[$k]) } }
}
function Window($p, $seconds = 60) {
    $end = (Get-Date).AddSeconds($seconds)
    while ((Get-Date) -lt $end) { $w = [Win]::Of($p.Pids()); if ($w -ne 0) { return $w }; Start-Sleep -Milliseconds 100 }
    return [IntPtr]::Zero
}
function Memory($p) {
    $ours = $p.Pids()
    $all = Get-CimInstance Win32_PerfRawData_PerfProc_Process | Where-Object { $_.IDProcess -in $ours -and $_.Name -ne "_Total" }
    @{ mb = [Math]::Round(($all | Measure-Object WorkingSetPrivate -Sum).Sum / 1e6); promised = [Math]::Round(($all | Measure-Object PrivateBytes -Sum).Sum / 1e6); processes = @($all).Count }
}
# Waits at least that many seconds, and until the program has nothing more to do: some still read a large file long after it is on the screen.
# With only the small file open it is at rest when it uses the same twice in a row; later when it uses hardly more than that. A blinking caret may cost something
# all the time. Returns what it used at last, in parts of one processor.
$rests = @{}
function Settle($name, $p, $least, [bool]$first) {
    $clock = [Diagnostics.Stopwatch]::StartNew(); Start-Sleep ([Math]::Max(0, $least - 6)); $last = -9
    while ($clock.Elapsed.TotalSeconds -lt 120) {
        $before = $p.Used(); $from = $clock.Elapsed.TotalSeconds; Start-Sleep 3
        $use = ($p.Used() - $before) / ($clock.Elapsed.TotalSeconds - $from)
        if ($first) { if ([Math]::Abs($use - $last) -lt 0.1) { $rests[$name] = $use; return [Math]::Round($use, 2) } }
        elseif ($use -le [Math]::Max(0.4, $rests[$name] + 0.3)) { return [Math]::Round($use, 2) }
        $last = $use
    }
    Note ("{0}: still uses {1:N1} processors after two minutes" -f $name, $use)
    if ($first) { $rests[$name] = $use }
    return [Math]::Round($use, 2)
}
function Put($at) { [int[]]@(($script:spot[0] + $at[0]), ($script:spot[1] + $at[1]), $at[2], $at[3]) }

# ---- The settings of each, after two starts (Zed: three), so that nothing is counted that happens only once. Scarlet opens in the middle of the screen;
# the others are put where it is and closed as a person would, so that they remember.

python (Join-Path $PSScriptRoot "compare-files.py") $project
if ($LASTEXITCODE -ne 0) { throw "No files to compare with" }
$script:spot = $null
foreach ($name in @("scarlet") + @($editors.Keys | Where-Object { $_ -ne "scarlet" })) {
    if (Test-Path $now) { Remove-Item -Recurse -Force $now }
    $first = Join-Path $now "$(if ($editors[$name]) { $editors[$name].keeps } else { 'Scarlet\last' })"
    New-Item -ItemType Directory -Force (Split-Path $first) | Out-Null
    if (-not $editors[$name]) { continue }
    [IO.File]::WriteAllText($first, $editors[$name].text)
    foreach ($time in $(if ($name -eq "zed") { 1, 2, 3 } else { 1, 2 })) {
        $p = Begin $name $false
        $w = Window $p
        Start-Sleep 25
        $w = Window $p 1
        if ($w -eq 0) { Look "before-$name-$time"; Note "${name}: no window at start $time"; $p.End(); continue }
        if ($name -eq "scarlet") { $script:spot = [Win]::Where($w) }
        if (-not $script:spot) { $script:spot = [int[]](320, 100, 1280, 800) }
        "{0}, start {1}: '{2}' at {3}, {4} processes" -f $name, $time, [Win]::Title($w), ([Win]::Where($w) -join " "), $p.Pids().Count
        # Zed doesn't remember a place that it was put to, but can be told one.
        if ($name -eq "zed") {
            $is = [Win]::Where($w)
            if ($time -eq 1) { $told = $script:spot } else { $told = 0..3 | ForEach-Object { $told[$_] + $script:spot[$_] - $is[$_] } }
            $editors[$name].env["ZED_WINDOW_POSITION"] = "$($told[0]),$($told[1])"; $editors[$name].env["ZED_WINDOW_SIZE"] = "$($told[2]),$($told[3])"
        } elseif ($time -eq 1 -and $editors[$name].line) { [Win]::Place($w, $script:spot); Start-Sleep 1 }
        [Win]::Front($w) | Out-Null
        Look "before-$name-$time"
        [Win]::Close($w)
        for ($i = 0; $i -lt 150 -and $p.Pids().Count -gt 0; $i++) { Start-Sleep -Milliseconds 100 }
        if ($p.Pids().Count -gt 0) { "{0} left {1} processes after closing" -f $name, $p.Pids().Count }
        $p.End()
    }
    New-Item -ItemType Directory -Force (Join-Path $Work "kept") | Out-Null
    Copy-Item -Recurse -Force $now (Join-Path $Work "kept\$name")
}

# ---- Measuring

$CTRL = 0x11; $SHIFT = 0x10; $ENTER = 0x0D
$dice = [Random]::new(7)
$letters = "mwnhuaegskmwnhuaegskmwnhu"
$known = @{}
$out = [ordered]@{}
foreach ($n in $editors.Keys) { $out[$n] = [ordered]@{ start = @(); open = [ordered]@{ large = @(); huge = @() }; type = [ordered]@{ small = @(); huge = @() }; memory = [ordered]@{ small = @(); all = @() }; rest = @(); looks = @(); looksTyping = @() } }

# The first round's picture is looked at by a person; the others have to be like it.
function Check($name, $what, $at, $picture, $round) {
    $key = "$name-$what"
    if (-not $known[$key]) { $known[$key] = $picture; Look $key ($script:spot); return }
    $same = [Eye]::Same($known[$key], $picture, $at[2], $at[3])
    if ($same -lt 0.95) { Note ("round {0}, {1}: only {2:P0} like the first picture" -f $round, $key, $same); Look "$key-round-$round" }
}
function Letters($name, $size, $round) {
    $at = Put $editors[$name].line; $t = [Typed]::new()
    [Hand]::Press($CTRL, 0x24); Start-Sleep -Milliseconds 300; [Hand]::Press(0x28); Start-Sleep -Milliseconds 500
    foreach ($again in 0, 1) {
        if ($again) { [Hand]::Press($SHIFT, 0x24); Start-Sleep -Milliseconds 300; [Hand]::Press(0x2E); Start-Sleep -Milliseconds 500 }
        [Hand]::Write("// ", 100); Start-Sleep 1
        [Eye]::Type($at, $letters, $dice, $t)
    }
    Start-Sleep 1
    $out[$name].type[$size] += $t.Ms
    $out[$name].looksTyping += ($t.Gaps | Sort-Object)[[int]($t.Gaps.Count / 2)]
    Check $name "typed-$size" $at ([Eye]::Look($at)) $round
}
for ($round = 1; $round -le $Rounds; $round++) {
    $names = @($editors.Keys); $k = ($round - 1) % $names.Count
    foreach ($name in $names[$k..($names.Count)] + $names[0..$k] | Select-Object -Unique) {
        $e = $editors[$name]; $o = $out[$name]; $at = Put $e.at
        foreach ($part in "files", "typing") {
            $p = Begin $name
            $seen = [Eye]::Watch($at, $p.Since, $null, 3000, 90000)
            $o.start += $seen.Ms; $o.looks += $seen.Every
            $w = Window $p 5
            if ($w -eq 0) { Note "round ${round}, ${name}: no window"; Look "$name-none-round-$round"; $p.End(); continue }
            $where = [Win]::Where($w)
            if ($e.line -and ($where -join " ") -ne ($script:spot -join " ")) { Note "round ${round}, ${name}: the window is at $($where -join ' '), not at $($script:spot -join ' ')" }
            if (-not [Win]::Front($w)) { Note "round ${round}, ${name}: not in front, but '$([Win]::Title([Win]::GetForegroundWindow()))'" }
            Check $name "small" $at $seen.Last $round
            if ($part -eq "files") {
                $o.rest += Settle $name $p 12 $true
                $o.memory.small += Memory $p
                if ($e.line) {
                    foreach ($size in "large", "huge") {
                        # The same way in all: Ctrl+P, the name, Enter.
                        $old = [Eye]::Look($at)
                        [Hand]::Press($CTRL, 0x50); Start-Sleep 1; [Hand]::Write("$size.rs", 30); Start-Sleep 3
                        if ($round -eq 1) { Look "$name-picker-$size" $script:spot }
                        $since = [Diagnostics.Stopwatch]::GetTimestamp(); [Hand]::Press($ENTER)
                        $seen = [Eye]::Watch($at, $since, $old, 3000, 90000)
                        $o.open[$size] += $seen.Ms; $o.looks += $seen.Every
                        Check $name $size $at $seen.Last $round
                    }
                    Settle $name $p 12 $false | Out-Null
                    $o.memory.all += Memory $p
                    Letters $name "huge" $round
                }
            } elseif ($e.line) { Settle $name $p 6 $true | Out-Null; Letters $name "small" $round }
            $p.End()
            Start-Sleep 1
        }
        "{0} {1}: start {2:N0} {3:N0}, open {4:N0} {5:N0}, memory {6} ({7}) {8} ({9}), typing {10}" -f $round, $name, $o.start[-2], $o.start[-1], $o.open.large[-1], $o.open.huge[-1], $o.memory.small[-1].mb, $o.memory.small[-1].processes, $o.memory.all[-1].mb, $o.memory.all[-1].processes, (($o.type.small[-3..-1] + $o.type.huge[-3..-1] | ForEach-Object { "{0:N0}" -f $_ }) -join " ")
    }
}

# ---- Telling it

function Told($v, $unit) {
    $good = @($v | Where-Object { $_ -ge 0 } | Sort-Object)
    if (-not $good.Count) { return "not measured" }
    $middle = if ($good.Count % 2) { $good[($good.Count - 1) / 2] } else { ($good[$good.Count / 2 - 1] + $good[$good.Count / 2]) / 2 }
    $missed = @($v).Count - $good.Count
    "{0:N0} {1} ({2:N0} to {3:N0}){4}" -f $middle, $unit, $good[0], $good[-1], $(if ($missed) { ", $missed not seen" })
}
function Typing($v) {
    $good = @($v | Where-Object { $_ -ge 0 } | Sort-Object)
    if (-not $good.Count) { return "not measured" }
    "{0:N0} ms, 95 of 100 within {1:N0}{2}" -f $good[[int][Math]::Floor(($good.Count - 1) / 2)], $good[[Math]::Ceiling(0.95 * $good.Count) - 1], $(if (@($v).Count -gt $good.Count) { ", $(@($v).Count - $good.Count) not seen" })
}
$rows = [ordered]@{
    "Version" = { param($n) $sizes[$n].version }
    "Start, until its first picture is there" = { param($n) "$(Told $out[$n].start 'ms') $(if ($editors[$n].line) { 'the text of the file' } else { 'the page that asks for an account' })" }
    "Open 150,000 lines" = { param($n) Told $out[$n].open.large "ms" }
    "Open 1,300,000 lines" = { param($n) Told $out[$n].open.huge "ms" }
    "Typing in the small file" = { param($n) Typing $out[$n].type.small }
    "Typing in the largest" = { param($n) Typing $out[$n].type.huge }
    "Memory at the start" = { param($n) "$(Told ($out[$n].memory.small | ForEach-Object mb) 'MB'), $($out[$n].memory.small[-1].processes) processes" }
    "Memory with all three files" = { param($n) if ($out[$n].memory.all) { "$(Told ($out[$n].memory.all | ForEach-Object mb) 'MB'), $($out[$n].memory.all[-1].processes) processes" } else { "not measured" } }
    "Processor used while nothing happens" = { param($n) Told ($out[$n].rest | ForEach-Object { $_ * 100 }) "% of one" }
    "Private Bytes at the start, and with all three" = { param($n) "$(Told ($out[$n].memory.small | ForEach-Object promised) 'MB'); $(if ($out[$n].memory.all) { Told ($out[$n].memory.all | ForEach-Object promised) 'MB' } else { 'not measured' })" }
    "Download" = { param($n) "$($sizes[$n].download) MB" }
    "On the disk" = { param($n) "$($sizes[$n].disk) MB" }
    "Between two looks" = { param($n) "{0:N1} ms, typing {1:N1}" -f ($out[$n].looks | Sort-Object)[[int]($out[$n].looks.Count / 2)], $(if ($out[$n].looksTyping) { ($out[$n].looksTyping | Sort-Object)[[int]($out[$n].looksTyping.Count / 2)] }) }
}
$table = @("| | $(@($editors.Keys) -join ' | ') |", "|---|$('---|' * $editors.Count)")
foreach ($r in $rows.Keys) { $table += "| $r | $(@($editors.Keys | ForEach-Object { & $rows[$r] $_ }) -join ' | ') |" }
$table += "", "$Rounds rounds. The middle, in brackets the fastest and the slowest.", ""
$facts.GetEnumerator() | ForEach-Object { $table += "- $($_.Key): $($_.Value)" }
foreach ($n in $notes) { $table += "- noted: $n" }
$table | Out-Host
if ($env:GITHUB_STEP_SUMMARY) { $table | Out-File $env:GITHUB_STEP_SUMMARY -Encoding utf8 -Append }
$json = [ordered]@{ facts = $facts; size = $sizes; rounds = $Rounds; results = $out; notes = $notes } | ConvertTo-Json -Depth 8 -Compress
[IO.File]::WriteAllText((Join-Path $Work "results.json"), $json)
Write-Host "::group::results"; for ($i = 0; $i -lt $json.Length; $i += 4000) { Write-Host ("json:" + $json.Substring($i, [Math]::Min(4000, $json.Length - $i))) }; Write-Host "::endgroup::"
