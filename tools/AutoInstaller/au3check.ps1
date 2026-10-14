# Au3Check every entry-point .au3 (gui/ files are include-only: they are checked through AutoInstaller.au3).
# Exit code is non-zero when any file has an error or a warning.
param([string] $AutoItDir = (Join-Path ${env:ProgramFiles(x86)} 'AutoIt3'))

$au3check = Join-Path $AutoItDir 'Au3Check.exe'
if (-not (Test-Path -LiteralPath $au3check)) {
    $au3check = Join-Path $PSScriptRoot '..\AutoIt\Au3Check.exe'
}
if (-not (Test-Path -LiteralPath $au3check)) { throw "Au3Check.exe not found. Install AutoIt3 or place it under tools/AutoIt." }

$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$files = Get-ChildItem -LiteralPath $root -Recurse -Filter '*.au3' |
    Where-Object { $_.FullName -notmatch '\\(tools|gui|\.git|graphify-out)\\' } |
    Sort-Object FullName

$bad = 0
foreach ($f in $files) {
    $out = & $au3check -w 1 -w 2 -w 3 -w 5 -w 6 -w 7 $f.FullName 2>&1 | Out-String
    $rel = $f.FullName.Substring($root.Length + 1)
    if ($out -match '(\d+) error\(s\), (\d+) warning\(s\)') {
        $e = [int] $Matches[1]; $w = [int] $Matches[2]
        if ($e + $w -gt 0) {
            $bad++
            Write-Host ("{0}: {1} error(s), {2} warning(s)" -f $rel, $e, $w) -ForegroundColor Yellow
            ($out -split "`r?`n" | Where-Object { $_ -match ': (error|warning):' }) | ForEach-Object { Write-Host "  $_" }
        }
    } else {
        $bad++
        Write-Host "${rel}: Au3Check produced no summary" -ForegroundColor Red
    }
}
Write-Host ("Checked {0} file(s); {1} with problems." -f $files.Count, $bad)
exit ([int] ($bad -gt 0))
