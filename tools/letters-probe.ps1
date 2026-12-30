# Temporary: which bytes cmd writes to a pipe, by the way it is started.
function Bytes($name, $tail, [bool]$hidden, $line) {
    $i = New-Object Diagnostics.ProcessStartInfo
    $i.FileName = $env:ComSpec; $i.Arguments = $tail; $i.UseShellExecute = $false; $i.CreateNoWindow = $hidden
    $i.RedirectStandardOutput = $true; $i.RedirectStandardInput = $true
    if ($line) { $i.Environment["SCARLET_LINE"] = $line }
    $t = [Diagnostics.Stopwatch]::StartNew()
    $p = [Diagnostics.Process]::Start($i); $p.StandardInput.Close()
    $m = New-Object IO.MemoryStream; $p.StandardOutput.BaseStream.CopyTo($m); $p.WaitForExit()
    $b = $m.ToArray()
    "{0,-46} hidden={1,-5} exit={2} {3,4} ms  {4}  | {5}" -f $name, $hidden, $p.ExitCode, $t.ElapsedMilliseconds, (($b | ForEach-Object { $_.ToString("x2") }) -join " "), ([Text.Encoding]::UTF8.GetString($b) -replace "\r?\n", " / ")
}
"system: ANSI $([Globalization.CultureInfo]::CurrentCulture.TextInfo.ANSICodePage) OEM $([Globalization.CultureInfo]::CurrentCulture.TextInfo.OEMCodePage), this console: $([Console]::OutputEncoding.CodePage)"
$w = "äन"
$two = "/d /v:on /s /c `"chcp 65001>nul & `"$env:ComSpec`" /d /s /c `"!SCARLET_LINE!`"`""
foreach ($hidden in $true, $false) {
    Bytes "code page at the start" "/d /s /c `"chcp`"" $hidden
    Bytes "echo alone" "/d /s /c `"echo $w`"" $hidden
    Bytes "chcp & echo" "/d /s /c `"chcp 65001>nul & echo $w`"" $hidden
    Bytes "chcp & chcp & echo" "/d /s /c `"chcp 65001>nul & chcp & echo $w`"" $hidden
    Bytes "chcp & cmd echo" "/d /s /c `"chcp 65001>nul & cmd /d /s /c `"echo $w`"`"" $hidden
    Bytes "chcp & !line!" $two $hidden "echo $w"
    Bytes "chcp & !line!, signs" $two $hidden "echo `"a & b`"&& echo x^&y! 100% !z! ^^& exit 9"
}
Bytes "after a console in UTF-8: chcp & echo" "/d /s /c `"chcp 65001>nul & echo $w`"" $false
Bytes "after a console in UTF-8: echo alone" "/d /s /c `"echo $w`"" $false
Bytes "after a console in UTF-8: echo alone" "/d /s /c `"echo $w`"" $true
chcp 437 | Out-Null
exit 0
