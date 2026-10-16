# Copy AutoInstaller onto a Ventoy USB drive.
#
#   F:\ventoy\ventoy.json, theme, font   Ventoy menu (alias, tips, theme, automatic unattend selection)
#   F:\AutoInstaller.xml, Manual.xml     unattend templates referenced by ventoy.json
#   F:\AutoInstaller10.xml, Manual10.xml the same for the Windows 10 ISO (\Windows\Windows10\w10.iso)
#   F:\AutoInstaller\                    run.exe, apps, drivers, confwin, report (found again by its marker file)
#   F:\Windows\Windows11\w11.iso         the Windows 11 ISO: copy it yourself (not touched here)
#
# The target must be a removable USB disk that is not a system/boot disk. Nothing outside the
# folders above is written, and an existing ventoy.json is kept as ventoy.json.bak.
#
#   .\extract.ps1 -DryRun            show what would be copied
#   .\extract.ps1                    auto-detect the Ventoy drive and copy
#   .\extract.ps1 -Drive F:          copy to a specific drive
[CmdletBinding()]
param(
    [string] $Drive = '',
    [switch] $DryRun,
    [switch] $NoBuild,
    [switch] $SkipVentoy,
    [switch] $Force
)

$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path

function Write-Info([string] $Text) { Write-Host "  $Text" }
function Write-Ok([string] $Text) { Write-Host "  [OK]   $Text" -ForegroundColor Green }
function Write-Warn([string] $Text) { Write-Host "  [WARN] $Text" -ForegroundColor Yellow }
function Stop-Extract([string] $Text) { Write-Host "  [FAIL] $Text" -ForegroundColor Red; exit 1 }

# ------------------------------------------------------------------------------
# 1. Pick and validate the target drive
# ------------------------------------------------------------------------------
function Get-UsbDisk([string] $Letter) {
    try { return Get-Partition -DriveLetter $Letter -ErrorAction Stop | Get-Disk -ErrorAction Stop } catch { return $null }
}

if ($Drive -eq '') {
    $candidates = @(Get-Volume | Where-Object { $_.DriveLetter -and $_.DriveType -eq 'Removable' -and
            ($_.FileSystemLabel -eq 'Ventoy' -or (Test-Path -LiteralPath ('{0}:\ventoy' -f $_.DriveLetter))) })
    if ($candidates.Count -eq 0) { Stop-Extract 'No Ventoy USB drive found. Plug it in or pass -Drive F:' }
    if ($candidates.Count -gt 1) { Stop-Extract ('Several Ventoy drives found ({0}). Pass -Drive.' -f (($candidates | ForEach-Object { $_.DriveLetter + ':' }) -join ', ')) }
    $Drive = $candidates[0].DriveLetter
}
$Drive = $Drive.Trim().TrimEnd('\').TrimEnd(':').ToUpper()
if ($Drive -notmatch '^[A-Z]$') { Stop-Extract "'$Drive' is not a drive letter." }
$target = "${Drive}:\"

$volume = Get-Volume -DriveLetter $Drive -ErrorAction SilentlyContinue
if (-not $volume) { Stop-Extract "Drive ${Drive}: does not exist." }
$disk = Get-UsbDisk $Drive
if (-not $disk -or $disk.BusType -ne 'USB') { Stop-Extract "Drive ${Drive}: is not on a USB disk. Refusing to write." }
if ($disk.IsBoot -or $disk.IsSystem) { Stop-Extract "Drive ${Drive}: is on a system/boot disk. Refusing to write." }
if (-not $Force -and $volume.FileSystemLabel -ne 'Ventoy' -and -not (Test-Path -LiteralPath (Join-Path $target 'ventoy'))) {
    Stop-Extract "Drive ${Drive}: does not look like a Ventoy drive (no 'Ventoy' label or \ventoy folder). Use -Force to continue."
}

Write-Host ''
Write-Host "AutoInstaller -> ${Drive}: ($($disk.FriendlyName), $([math]::Round($disk.Size / 1GB, 1)) GB, label '$($volume.FileSystemLabel)')" -ForegroundColor Cyan
if ($DryRun) { Write-Host '  DRY RUN: nothing will be written.' -ForegroundColor Yellow }

# ------------------------------------------------------------------------------
# 2. Compile run.exe and the mini-installers
# ------------------------------------------------------------------------------
if (-not $NoBuild) {
    Write-Host "`nBuilding" -ForegroundColor Cyan
    & (Join-Path $repo 'tools\AutoInstaller\build.ps1')
    if ($LASTEXITCODE -ne 0) { Stop-Extract 'Build failed.' }
}
if (-not (Test-Path -LiteralPath (Join-Path $repo 'run.exe'))) { Stop-Extract 'run.exe is missing. Run without -NoBuild (AutoIt3 must be installed).' }

# ------------------------------------------------------------------------------
# 3. Copy
# ------------------------------------------------------------------------------
function Copy-Tree([string] $From, [string] $To, [string[]] $ExcludeFiles = @('.gitignore', 'README.md', '*.au3')) {
    $robocopyArgs = @($From, $To, '/E', '/R:1', '/W:1', '/NJH', '/NJS', '/NDL', '/NP', '/XF') + $ExcludeFiles
    # a real copy lists the folders only (hundreds of file lines would bury the log); a dry run lists the files
    if ($DryRun) { $robocopyArgs += '/L' } else { $robocopyArgs += '/NFL' }
    & robocopy @robocopyArgs | Where-Object { $_ -match '\S' } | ForEach-Object { Write-Info $_.Trim() }
    if ($LASTEXITCODE -ge 8) { Stop-Extract "robocopy failed ($LASTEXITCODE) while copying $From" }
}

function Copy-One([string] $From, [string] $To) {
    Write-Info ("{0} -> {1}" -f $From.Substring($repo.Length + 1), $To)
    if (-not $DryRun) {
        $dir = Split-Path -Parent $To
        if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
        Copy-Item -LiteralPath $From -Destination $To -Force
    }
}

$software = Join-Path $target 'AutoInstaller'
Write-Host "`nCopying the software tree to $software" -ForegroundColor Cyan
if (-not $DryRun) { New-Item -ItemType Directory -Force -Path $software | Out-Null }
foreach ($file in 'run.exe', 'autoinstaller.marker', 'config.ini') { Copy-One (Join-Path $repo $file) (Join-Path $software $file) }
function Read-Ini([string] $Path) {
    $ini = @{}
    $section = ''
    foreach ($line in Get-Content -LiteralPath $Path) {
        if ($line -match '^\[(.+)\]\s*$') { $section = $Matches[1]; $ini[$section] = @{} }
        elseif ($section -and $line -match '^([^#;=]+)=(.*)$') { $ini[$section][$Matches[1].Trim()] = $Matches[2].Trim() }
    }
    return $ini
}

# apps: only the folders of the applications switched on in apps\config.ini (install=true), plus the files at the root of apps
$appsIni = Read-Ini (Join-Path $repo 'apps\config.ini')
$appsFrom = Join-Path $repo 'apps'; $appsTo = Join-Path $software 'apps'
Get-ChildItem -LiteralPath $appsFrom -File | Where-Object { $_.Extension -ne '.au3' -and $_.Name -notin '.gitignore', 'README.md' } | ForEach-Object { Copy-One $_.FullName (Join-Path $appsTo $_.Name) }
foreach ($name in ($appsIni.Keys | Where-Object { $_ -ne 'Configuration' -and $appsIni[$_]['install'] -eq 'true' } | Sort-Object)) {
    if (Test-Path -LiteralPath (Join-Path $appsFrom $name)) { Copy-Tree (Join-Path $appsFrom $name) (Join-Path $appsTo $name) } else { Write-Warn "App $name is switched on but has no folder in apps" }
}
foreach ($dir in 'drivers', 'confwin', 'report') { Copy-Tree (Join-Path $repo $dir) (Join-Path $software $dir) }

Write-Host "`nCopying the unattend templates to $target" -ForegroundColor Cyan
foreach ($file in 'AutoInstaller.xml', 'Manual.xml', 'AutoInstaller10.xml', 'Manual10.xml') { Copy-One (Join-Path $repo "unattend\$file") (Join-Path $target $file) }

if (-not $SkipVentoy) {
    Write-Host "`nCopying the Ventoy configuration to ${Drive}:\ventoy" -ForegroundColor Cyan
    $ventoySrc = Join-Path $repo 'tools\Ventoy\AutoInstaller'
    Copy-Tree $ventoySrc (Join-Path $target 'ventoy') @('.gitignore', 'README.md', 'ventoy.json')

    # ventoy.json: written without a BOM; an existing one is kept as ventoy.json.bak
    $json = Join-Path $target 'ventoy\ventoy.json'
    Write-Info ('ventoy.json -> {0}' -f $json)
    if (-not $DryRun) {
        if (Test-Path -LiteralPath $json) { Copy-Item -LiteralPath $json -Destination ($json + '.bak') -Force }
        $text = [IO.File]::ReadAllText((Join-Path $ventoySrc 'ventoy.json'))
        [IO.File]::WriteAllText($json, $text.TrimStart([char] 0xFEFF), (New-Object System.Text.UTF8Encoding($false)))
    }
}

# ------------------------------------------------------------------------------
# 4. Verify and explain what is left to do
# ------------------------------------------------------------------------------
Write-Host ''
if (-not $DryRun) {
    $required = 'AutoInstaller\run.exe', 'AutoInstaller\autoinstaller.marker', 'AutoInstaller\apps\config.ini',
                'AutoInstaller\drivers\install-drivers.ps1', 'AutoInstaller\confwin\configure-windows.ps1',
                'AutoInstaller\report\report.ps1', 'AutoInstaller.xml', 'Manual.xml', 'AutoInstaller10.xml', 'Manual10.xml'
    if (-not $SkipVentoy) { $required += 'ventoy\ventoy.json' }
    $missing = @($required | Where-Object { -not (Test-Path -LiteralPath (Join-Path $target $_)) })
    if ($missing.Count -gt 0) { Stop-Extract ('Missing after copy: ' + ($missing -join ', ')) }
    Write-Ok 'All required files are on the drive.'
}

foreach ($v in '11', '10') {
    $rel = "Windows\Windows$v\w$v.iso"
    if (Test-Path -LiteralPath (Join-Path $target $rel)) { Write-Ok "Windows $v ISO found: ${Drive}:\$rel" }
    else { Write-Warn "No Windows $v ISO yet. Copy one to ${Drive}:\$rel" }
}

$apps = Read-Ini (Join-Path $repo 'apps\config.ini')
$missingApps = @($apps.Keys | Where-Object { $_ -ne 'Configuration' -and $apps[$_]['install'] -eq 'true' -and
        $apps[$_]['setup_file'] -and -not (Test-Path -LiteralPath (Join-Path $repo ('apps\{0}\{1}' -f $_, $apps[$_]['setup_file']))) } | Sort-Object)
if ($missingApps.Count -gt 0) { Write-Warn ('Selected applications without a setup file (download them in the GUI, Apps view): ' + ($missingApps -join ', ')) }
