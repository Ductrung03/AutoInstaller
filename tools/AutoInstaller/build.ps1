# Compile the AutoIt programs that run on the installed PC: run.exe and apps\<App>\install.exe.
# The GUI (AutoInstaller.au3) is not part of the USB payload; build it with the "AutoInstaller: Build" task.
[CmdletBinding()]
param(
    [string] $AutoItDir = (Join-Path ${env:ProgramFiles(x86)} 'AutoIt3'),
    [switch] $Clean
)

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$compiler = Join-Path $AutoItDir 'Aut2Exe\Aut2exe_x64.exe'

$jobs = @(@{ In = Join-Path $root 'run.au3'; Out = Join-Path $root 'run.exe' })
$jobs += Get-ChildItem -LiteralPath (Join-Path $root 'apps') -Directory | ForEach-Object {
    $src = Join-Path $_.FullName 'install.au3'
    if (Test-Path -LiteralPath $src) { @{ In = $src; Out = Join-Path $_.FullName 'install.exe' } }
}

if ($Clean) {
    $jobs | ForEach-Object { Remove-Item -LiteralPath $_.Out -Force -ErrorAction SilentlyContinue }
    Write-Host "Removed $($jobs.Count) compiled program(s)."
    return
}

if (-not (Test-Path -LiteralPath $compiler)) { throw "Aut2exe_x64.exe not found under '$AutoItDir'. Install AutoIt3 first." }

$failed = 0
foreach ($job in $jobs) {
    $proc = Start-Process -FilePath $compiler -ArgumentList '/in', ('"{0}"' -f $job.In), '/out', ('"{0}"' -f $job.Out), '/x64', '/nopack' -Wait -PassThru -WindowStyle Hidden
    $name = $job.In.Substring($root.Length + 1)
    if ($proc.ExitCode -eq 0 -and (Test-Path -LiteralPath $job.Out)) {
        Write-Host ("  [OK]   {0}" -f $name)
    } else {
        Write-Host ("  [FAIL] {0} (Aut2exe exit code {1})" -f $name, $proc.ExitCode) -ForegroundColor Red
        $failed++
    }
}
Write-Host ("Compiled {0} of {1} program(s)." -f ($jobs.Count - $failed), $jobs.Count)
exit ([int] ($failed -gt 0))
