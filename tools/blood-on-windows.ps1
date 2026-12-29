# The smallest example of what stops the Windows build with Blood 0.0.26. It works in a folder of its own and changes nothing here.
#   pwsh tools/blood-on-windows.ps1
# Three programs that do nothing. Two only have a package of Blood whose C code includes windows.h.
# The third has no package, but a C file of its own that includes windows.h, for comparison.
$at = Join-Path ([IO.Path]::GetTempPath()) "blood-on-windows"
$programs = [ordered]@{
    "own"        = 'ffi: Ffi { symbols: ["smallest_own"], windows: Link { c_sources: ["own.c"] } }'
    "ui.desktop" = 'deps: [Dep { name: "ui.desktop", source: .Blood, allow_ffi: true }]'
    "ui"         = 'deps: [Dep { name: "ui", source: .Blood, allow_ffi: true, allow_callbacks: ["blood_ui_live_relayout_cb"] }]'
}
foreach ($name in $programs.Keys) {
    $dir = Join-Path $at $name
    New-Item -ItemType Directory -Force $dir | Out-Null
    Set-Content "$dir/package.blood" "Package {`n    name: `"smallest`"`n    version: `"0.1.0`"`n    src: `".`"`n    entry: `"smallest.main`"`n    $($programs[$name])`n}"
    Set-Content "$dir/main.blood" "namespace smallest`n`npub fn main() {}"
    if ($name -eq "own") { Set-Content "$dir/own.c" "#include <windows.h>`nint smallest_own(void) { return GetCurrentProcessId() != 0; }" }
    Push-Location $dir
    $said = ""
    if ($name -ne "own") { $said = blood pkg lock 2>&1 | Out-String }
    $said += blood build -o smallest.exe smallest.main 2>&1 | Out-String
    $how = if ($LASTEXITCODE -eq 0) { "it builds" } else { "it does NOT build" }
    Pop-Location
    ""
    "== ${name}: $how"
    $said.Trim()
}
exit 0
