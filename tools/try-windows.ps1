# Drives the real window on Windows with keys, as a person would, and looks at what is on the disk afterwards. For the workflow's computer:
# it takes the keyboard, so don't run it while working.      pwsh tools/try-windows.ps1 dist\Scarlet\scarlet.exe pictures
param([string]$Exe, [string]$Pictures)
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type @'
using System; using System.Text; using System.Runtime.InteropServices;
public static class Win {
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr w);
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr w, StringBuilder s, int n);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr w, StringBuilder s, int n);
    public static string Title() { var s = new StringBuilder(300); GetWindowText(GetForegroundWindow(), s, 300); return s.ToString(); }
    public static string Class() { var s = new StringBuilder(300); GetClassName(GetForegroundWindow(), s, 300); return s.ToString(); }
}
'@
$Exe = (Resolve-Path $Exe).Path
New-Item -ItemType Directory -Force $Pictures | Out-Null
$Pictures = (Resolve-Path $Pictures).Path
$script:bad = 0
$script:n = 0

function Say($ok, $what) {
    $line = "{0} {1}" -f $(if ($ok) { "ok    " } else { "FAILED" }), $what
    $line
    if ($env:GITHUB_STEP_SUMMARY) { "- $line" | Out-File $env:GITHUB_STEP_SUMMARY -Encoding utf8 -Append }
    if (-not $ok) { $script:bad++ }
}
function Until($what, $seconds = 10) {
    $end = (Get-Date).AddSeconds($seconds)
    while ((Get-Date) -lt $end) { if (& $what) { return $true }; Start-Sleep -Milliseconds 100 }
    return $false
}
function Look($name) {
    $script:n++
    $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $p = New-Object System.Drawing.Bitmap $b.Width, $b.Height
    $g = [System.Drawing.Graphics]::FromImage($p)
    $g.CopyFromScreen(0, 0, 0, 0, $p.Size)
    $p.Save((Join-Path $Pictures ("{0}-{1}.png" -f $script:n, $name)))
    if ($env:PICTURES_IN_LOG) {
        # For whoever can read the log, but not fetch files.
        $m = New-Object IO.MemoryStream
        $p.Save($m, [System.Drawing.Imaging.ImageFormat]::Jpeg)
        $words = [Convert]::ToBase64String($m.ToArray())
        Write-Host "::group::picture $script:n-$name"
        for ($i = 0; $i -lt $words.Length; $i += 4000) { Write-Host ("jpg:$script:n-${name}:" + $words.Substring($i, [Math]::Min(4000, $words.Length - $i))) }
        Write-Host "::endgroup::"
    }
    $g.Dispose(); $p.Dispose()
}
function Keys($k, $wait = 500) { [System.Windows.Forms.SendKeys]::SendWait($k); Start-Sleep -Milliseconds $wait }
function Read($path) { if (Test-Path $path) { Get-Content -Raw -LiteralPath $path } else { "" } }
# A command of Scarlet's by its name, the answers on the agent's card among them.
function Choose($name, $wait = 500) { Keys "^+p"; Keys $name 300; Keys "{ENTER}" $wait }
# What the last talk holds on the disk, and the processes of the long command.
function Talk { $f = Get-ChildItem (Join-Path $env:APPDATA "Scarlet\chats") -Recurse -File -Filter *.jsonl -ErrorAction SilentlyContinue | Sort-Object LastWriteTime | Select-Object -Last 1; if ($f) { Read $f.FullName } else { "" } }
function Long { @(Get-CimInstance Win32_Process | Where-Object CommandLine -match "-n 300 127\.0\.0\.1") }

$at = Join-Path ([IO.Path]::GetTempPath()) "scarlet-try-$PID"
$one = Join-Path $at "first folder"
$two = Join-Path $at "second"
New-Item -ItemType Directory -Force $one, $two | Out-Null
Set-Content (Join-Path $one "hello.txt") "one" -NoNewline
Set-Content (Join-Path $two "other.txt") "two" -NoNewline
$last = Join-Path $env:APPDATA "Scarlet\last"
# A project with Git, and a service that answers without costing anything.
$code = Join-Path $one "src\main.rs"
New-Item -ItemType Directory -Force (Split-Path $code) | Out-Null
$rust = "// नमस्ते 👋`nfn main() {`n    for i in 0..files.len() - 1 {`n        show(i);`n    }`n    Ok(())`n}`n"
Set-Content $code $rust -NoNewline
Set-Content (Join-Path $one "README.md") "files`n" -NoNewline
git -C $one init -q -b main
git -C $one add .
git -C $one -c user.name=Try -c user.email=try@example.invalid commit -q -m "start"
$env:SCARLET_AI_URL = "http://127.0.0.1:18765/v1"
$env:SCARLET_AI_MODEL = "helper"
$ai = Start-Process -FilePath python -ArgumentList "`"$PSScriptRoot\fake-ai.py`"", "18765" -PassThru -WindowStyle Hidden

$clock = [Diagnostics.Stopwatch]::StartNew()
$p = Start-Process -FilePath $Exe -ArgumentList "`"$one`"" -PassThru -RedirectStandardError (Join-Path $Pictures "errors.txt")
$there = Until { $p.Refresh(); $p.HasExited -or $p.MainWindowHandle -ne 0 } 30
if ($p.HasExited) { Say $false "the window opens (the program ended with $($p.ExitCode))"; Read (Join-Path $Pictures "errors.txt"); exit 1 }
Say $there "a window opens (after $($clock.ElapsedMilliseconds) ms)"
Start-Sleep 2
$p.Refresh()
$runtime = ($p.Modules | Where-Object ModuleName -eq "vcruntime140.dll").FileName
Say ($runtime -eq (Join-Path (Split-Path $Exe) "vcruntime140.dll")) "Microsoft's runtime comes from our own folder: $runtime"
[Win]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
Start-Sleep -Milliseconds 500
"In front: '$([Win]::Title())' ($([Win]::Class()))"
Look "start"

Keys "^p"; Keys "hello"; Look "picker"; Keys "{ENTER}" 1000
Keys "typed "; Look "typed"
Say ((Read (Join-Path $one "hello.txt")) -eq "one") "typing alone changes nothing on the disk"
Keys "^s" 1500; Look "saved"
Say ((Read (Join-Path $one "hello.txt")) -eq "typed one") "Ctrl+S saves: '$(Read (Join-Path $one "hello.txt"))'"

Keys "^``" 4000
Keys "echo made > made.txt"; Keys "{ENTER}" 1500
Look "terminal"
Say (Until { Test-Path (Join-Path $one "made.txt") }) "the terminal runs a command in the folder"
Keys "^``"
# A file of another program, changed from outside, has to be seen.
Set-Content (Join-Path $one "hello.txt") "from outside" -NoNewline
Start-Sleep 2; Look "outside"

Keys "^p"; Keys "main"; Keys "{ENTER}" 1000; Look "code"
Keys "^l"; Keys "Fix the loop"; Keys "{ENTER}" 6000; Look "agent"
Say ((Read $code) -eq $rust) "the agent alone changes nothing on the disk"
Keys "^p"; Keys "main"; Keys "{ENTER}" 800
Keys "{F7}"; Keys "^%y" 800; Look "accepted"
Say ((Read $code) -eq $rust) "Accept alone changes nothing on the disk"
Keys "^s" 1500
Say ((Read $code) -eq $rust.Replace("len() - 1", "len()")) "one accepted change, saved, is in the file, and only that"
Keys "^+g" 2500; Look "git"; Keys "^+g"

# The agent's hands: a new file and a command with one press, one that may always run, and Stop.
$note = Join-Path $one "notes\note.txt"
$told = "from the agent नमस्ते"
Choose "Reject all changes" 800
Choose "New chat" 800
Keys "^l"; Keys "Write a note"; Keys "{ENTER}" 4000; Look "wants-to-run"
Say (-not (Test-Path (Split-Path $note))) "a proposed file and a command that waits leave the disk alone"
Choose "save and run"
Say (Until { (Read $note) -eq "$told`n" }) "one press on 'Accept 1 change, save and run' writes the new file"
Say (Until { (Talk) -match "Exit code 0 [^{]*$told" }) "the command saw it, and what it printed came back with all its letters"
Start-Sleep 2; Look "ran"
$allowed = Join-Path $env:APPDATA "Scarlet\commands"
Say (-not (Test-Path $allowed) -or -not (Read $allowed)) "nothing may run by itself yet"
Choose "Always run this"
Say (Until { (Read $allowed) -match '"command":"echo again äé नमस्ते"' }) "'Always run this here' is kept in the app's own folder: $((Read $allowed).Trim())"
# `type` hands on the bytes of a file; `echo` has to turn letters into bytes itself.
Say (Until { ([regex]::Matches((Talk), 'printed\\">\\nagain äé नमस्ते\\n')).Count -eq 2 }) "the same command then runs without a question, and its letters are whole"
Start-Sleep 2; Look "always"
Say ((Long).Count -eq 0) "another command still asks"
Choose "Run"
Say (Until { (Long).Count -ge 2 }) "the long command runs: $((Long | ForEach-Object Name) -join ', ')"
Look "long"
Keys "^l"; Keys "{ESC}"
Say (Until { (Long).Count -eq 0 } 5) "Stop ends it with everything it started"
$p.Refresh()
Say (-not $p.HasExited) "and only that: the window is still there"
Start-Sleep 1; Look "stopped"

Keys "^o" 500
$dialog = Until { [Win]::Class() -eq "#32770" }
Say $dialog "'Open folder' shows the window of Windows: '$([Win]::Title())'"
Start-Sleep 1
Look "dialog"
if ($dialog) {
    Keys "{ESC}" 1000
    Say ([Win]::Class() -ne "#32770") "Escape closes it"
    Keys "^o" 2500
    Keys $two; Keys "{ENTER}" 2500
    if ([Win]::Class() -eq "#32770") { Keys "{ENTER}" 2000 }
    Look "second"
    Say (Until { (Read $last).Contains("second") }) "the chosen folder is open"
}
$p.Refresh()
"Memory: {0:N0} MB" -f ($p.PrivateMemorySize64 / 1e6)
Say (-not $p.HasExited) "it is still running"
"What it keeps: $(Read $last)"
$p.CloseMainWindow() | Out-Null
if (-not $p.WaitForExit(3000)) { Look "closing" }
Say ($p.WaitForExit(10000) -and $p.ExitCode -eq 0) "it closes by itself (exit code $($p.ExitCode))"
Read (Join-Path $Pictures "errors.txt")
if (-not $p.HasExited) { Stop-Process -Id $p.Id }
if (-not $ai.HasExited) { Stop-Process -Id $ai.Id }
exit $script:bad
