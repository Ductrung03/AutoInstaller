# Version: v0.2.0
# Author: 1172005thinh

[CmdletBinding()]
param(
    [ValidateRange(1, 10)]
    [int] $MaxIteration = 3,

    [ValidateRange(1, 10)]
    [int] $Iteration = 1,

    [switch] $ReportAfterCompletion
)

$ErrorActionPreference = 'Stop'
$markerFile = 'autoinstaller.marker'
$logDirectory = 'C:\AutoInstaller'
$logPath = Join-Path $logDirectory 'drivers.log'
$taskName = 'AutoInstaller-Drivers'

function Write-DriverLog {
    param([ValidateSet('INFO', 'ERROR', 'WARN')] [string] $Level, [string] $Message)

    New-Item -ItemType Directory -Path $logDirectory -Force | Out-Null
    $line = '[{0:yyyy-MM-dd HH:mm:ss}] [{1}] {2}' -f (Get-Date), $Level, $Message
    Add-Content -LiteralPath $logPath -Value $line -Encoding utf8
}

function Test-Administrator {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    if ($identity.IsSystem) { return $true }

    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# The software root holds the marker file: the parent of this script's folder, or \AutoInstaller on any drive
# (after a restart the resume task runs a copy of this script, so the drives are searched too)
function Get-SoftwareRoot {
    $parent = Split-Path -Path $PSScriptRoot -Parent
    if (Test-Path -LiteralPath (Join-Path $parent $markerFile)) {
        return $parent
    }

    foreach ($drive in Get-PSDrive -PSProvider FileSystem) {
        $candidate = Join-Path $drive.Root 'AutoInstaller'
        if (Test-Path -LiteralPath (Join-Path $candidate $markerFile)) {
            return $candidate
        }
    }

    throw "Could not locate the software marker '$markerFile'."
}

function Test-InternetConnection {
    try {
        $response = Invoke-WebRequest -UseBasicParsing -Uri 'http://www.msftconnecttest.com/connecttest.txt' -TimeoutSec 15 -ErrorAction Stop
        return $response.StatusCode -ge 200 -and $response.StatusCode -lt 400
    }
    catch {
        return $false
    }
}

function Find-SdioExecutable {
    param([string] $RootPath)

    $searchPaths = @(
        (Join-Path $RootPath 'drivers\sdio'),
        (Join-Path $RootPath 'drivers'),
        (Join-Path $RootPath 'sdio')
    )

    $is64 = [Environment]::Is64BitOperatingSystem
    $exePatterns = if ($is64) {
        @(
            'SDIO_x64_*.exe',
            'SDIO_x64.exe',
            'SDIO*x64*.exe',
            'SDI_x64_*.exe',
            'SDI_x64.exe',
            'SDI*x64*.exe',
            'SDIO_*.exe',
            'SDIO.exe',
            'SDI_*.exe',
            'SDI.exe'
        )
    } else {
        @(
            'SDIO_*.exe',
            'SDIO.exe',
            'SDI_*.exe',
            'SDI.exe'
        )
    }

    foreach ($dir in $searchPaths) {
        if (Test-Path -LiteralPath $dir) {
            foreach ($pattern in $exePatterns) {
                $matched = Get-ChildItem -Path $dir -Filter $pattern -File -ErrorAction SilentlyContinue |
                           Where-Object { $_.Name -notmatch '-XP' } |
                           Select-Object -First 1
                if ($matched) {
                    return $matched.FullName
                }
            }
        }
    }

    return $null
}

function Invoke-SdioDriverInstallation {
    param(
        [string] $SdioPath,
        [string] $LogDir = 'C:\AutoInstaller\sdio_logs'
    )

    New-Item -ItemType Directory -Path $LogDir -Force -ErrorAction SilentlyContinue | Out-Null
    $sdioDir = Split-Path -Path $SdioPath -Parent

    Write-DriverLog INFO "[DRIVER] source=SDIO; status=starting; detail=launching SDIO tool from $SdioPath"
    Write-Host "`n[DRIVER] Starting Snappy Driver Installer Origin (SDIO)..." -ForegroundColor Cyan

    # SDIO command line switches:
    # -autoinstall : automatically match and install missing hardware drivers
    # -autoupdate  : update outdated drivers to better matches
    # -autoclose   : terminate SDIO upon completion
    # -nosnapshot  : skip system restore point creation for speed and unattended stability
    # -license     : accept SDIO license agreement
    # -logdir      : specify destination directory for SDIO logs
    $sdioArgs = @(
        '-autoinstall',
        '-autoupdate',
        '-autoclose',
        '-nosnapshot',
        '-license',
        ('-logdir:"{0}"' -f $LogDir)
    )

    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $proc = Start-Process -FilePath $SdioPath -ArgumentList ($sdioArgs -join ' ') -WorkingDirectory $sdioDir -PassThru -Wait
    $sw.Stop()
    $exitCode = $proc.ExitCode

    Write-DriverLog INFO ("[DRIVER] source=SDIO; status=finished; detail=exit_code={0}; elapsed_ms={1}" -f $exitCode, $sw.ElapsedMilliseconds)

    # Parse SDIO log files in $LogDir to extract individual driver items installed/failed
    $installedDrivers = [System.Collections.Generic.List[pscustomobject]]::new()
    $sdioLogs = Get-ChildItem -Path $LogDir -Filter '*.log' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending
    foreach ($logFile in $sdioLogs) {
        $lines = Get-Content -LiteralPath $logFile.FullName -Encoding UTF8 -ErrorAction SilentlyContinue
        foreach ($line in $lines) {
            if ($line -match 'Install:\s*(?<driver>.*?)\s*\[(?<status>OK|SUCCESS|INSTALLED|DONE)\]' -or
                $line -match 'Installing\s+(?<driver>.*?)\s*\.\.\.\s*(?<status>OK|SUCCESS|DONE)' -or
                $line -match '(?<driver>DP_.*?)\s*->\s*(?<status>Installed|Success)') {
                $driverName = $Matches.driver.Trim()
                $driverStatus = $Matches.status.Trim()
                $installedDrivers.Add([pscustomobject]@{
                    Name   = $driverName
                    Status = 'installed'
                    Detail = "Installed via SDIO ($driverStatus)"
                })
                Write-DriverLog INFO ("[DRIVER] source=SDIO; name={0}; status=installed; detail=Installed via SDIO ({1})" -f $driverName, $driverStatus)
            }
            elseif ($line -match 'Install:\s*(?<driver>.*?)\s*\[(?<status>FAIL|ERROR|FAILED)\]') {
                $driverName = $Matches.driver.Trim()
                $installedDrivers.Add([pscustomobject]@{
                    Name   = $driverName
                    Status = 'failed'
                    Detail = "SDIO installation failed ($($Matches.status))"
                })
                Write-DriverLog WARN ("[DRIVER] source=SDIO; name={0}; status=failed; detail=SDIO failed ({1})" -f $driverName, $Matches.status)
            }
        }
    }

    $success = ($exitCode -eq 0)
    return @{
        Success          = $success
        ExitCode         = $exitCode
        InstalledDrivers = $installedDrivers
        LogDirectory     = $LogDir
    }
}

function Set-WindowsUpdatePolicy {
    # Configure WU to include drivers and security patches, exclude feature upgrades.
    try {
        $wuPolicyPath     = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
        $auPolicyPath     = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'
        $targetPolicyPath = 'HKLM:\SOFTWARE\Policies\Microsoft\WindowsUpdate'

        New-Item -Path $wuPolicyPath     -Force -ErrorAction SilentlyContinue | Out-Null
        New-Item -Path $auPolicyPath     -Force -ErrorAction SilentlyContinue | Out-Null
        New-Item -Path $targetPolicyPath -Force -ErrorAction SilentlyContinue | Out-Null

        # Include driver updates in quality/Windows Update scans
        Set-ItemProperty -Path $wuPolicyPath -Name 'ExcludeWUDriversInQualityUpdate' -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
        # Keep auto-update enabled
        Set-ItemProperty -Path $auPolicyPath -Name 'NoAutoUpdate' -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
        # Block Windows version upgrade offers
        Set-ItemProperty -Path $targetPolicyPath -Name 'DisableOSUpgrade'     -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
        Set-ItemProperty -Path $targetPolicyPath -Name 'TargetReleaseVersion' -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue

        Write-DriverLog INFO '[DRIVER] status=policy-set; detail=WU configured to include drivers+security, exclude feature upgrades'
    }
    catch {
        Write-DriverLog WARN "[DRIVER] status=policy-warn; detail=could not fully apply WU policy (non-fatal): $($_.Exception.Message)"
    }
}

# Resume after a restart from a local copy: the USB drive letter may change, so the task must not depend on it
function Register-DriverResumeTask {
    param([string] $RootPath)

    $resumeDir = Join-Path $logDirectory 'resume'
    New-Item -ItemType Directory -Path $resumeDir -Force | Out-Null
    $ScriptPath = Join-Path $resumeDir 'install-drivers.ps1'
    # A resumed run already is the copy in $resumeDir: copying a file onto itself fails
    if ($PSCommandPath -ne $ScriptPath) { Copy-Item -LiteralPath $PSCommandPath -Destination $ScriptPath -Force }
    $reportScript = Join-Path $RootPath 'report\report.ps1'
    $reportCopy   = Join-Path $resumeDir 'report.ps1'
    if ((Test-Path -LiteralPath $reportScript) -and ($reportScript -ne $reportCopy)) {
        Copy-Item -LiteralPath $reportScript -Destination $reportCopy -Force
    }

    $arguments = @(
        '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"{0}"' -f $ScriptPath),
        '-MaxIteration', $MaxIteration,
        '-Iteration', ($Iteration + 1)
    )
    if ($ReportAfterCompletion) { $arguments += '-ReportAfterCompletion' }

    $action    = New-ScheduledTaskAction -Execute "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -Argument ($arguments -join ' ')
    $trigger   = New-ScheduledTaskTrigger -AtStartup
    $principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
    $settings  = New-ScheduledTaskSettingsSet -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Hours 2)
    Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force | Out-Null
    Write-DriverLog INFO "[DRIVER] status=restart-pending; detail=scheduled iteration $($Iteration + 1) of $MaxIteration"
}

function Complete-DriverInstallation {
    param(
        [string] $RootPath,
        [string] $Status = 'completed',
        [string] $Detail = 'driver update processing completed'
    )

    Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue
    Write-DriverLog INFO ("[DRIVER] status={0}; detail={1}" -f $Status, $Detail)

    if ($ReportAfterCompletion) {
        # The software root may be gone after a restart; the resume task keeps a local copy of the report script
        $reportScript = Join-Path $RootPath 'report\report.ps1'
        if (-not (Test-Path -LiteralPath $reportScript)) { $reportScript = Join-Path $logDirectory 'resume\report.ps1' }
        if (Test-Path -LiteralPath $reportScript) {
            Write-DriverLog INFO '[DRIVER] starting the report generation'
            Start-Process -FilePath "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"{0}"' -f $reportScript)) -WindowStyle Hidden -Wait
        }
        else {
            Write-DriverLog WARN "[DRIVER] report.ps1 was not found at $reportScript"
        }
    }
}

function Apply-WindowsUpdatePolicyAndServices {
    # Configure Windows Update policy to include drivers+security and block feature upgrades
    Set-WindowsUpdatePolicy

    # Force-restart WU services to pick up the new policy and ensure clean service state
    Write-DriverLog INFO '[DRIVER] status=wu-service-restart; detail=restarting wuauserv and UsoSvc to apply policy'
    Stop-Service -Name UsoSvc   -Force -ErrorAction SilentlyContinue
    Restart-Service -Name wuauserv -Force -ErrorAction SilentlyContinue
    Start-Service  -Name UsoSvc          -ErrorAction SilentlyContinue
}

try {
    if (-not (Test-Administrator)) {
        Write-DriverLog ERROR '[DRIVER] status=failed; detail=administrator privileges are required'
        exit 5
    }

    $softwareRoot = Get-SoftwareRoot
    Write-DriverLog INFO "[DRIVER] status=started; detail=iteration $Iteration of $MaxIteration; source=$softwareRoot"

    # --------------------------------------------------------------------------
    # 1. Mandatory Internet Check
    # --------------------------------------------------------------------------
    Write-DriverLog INFO '[DRIVER] status=checking-internet; detail=testing connection to Microsoft network endpoint'
    if (-not (Test-InternetConnection)) {
        Write-DriverLog WARN '[DRIVER] status=skipped-no-internet; detail=no Internet connection available. Driver installation requires active Internet.'
        Complete-DriverInstallation -RootPath $softwareRoot -Status 'skipped-no-internet' -Detail 'no Internet connection available. Driver installation requires active Internet connection.'
        exit 0
    }
    Write-DriverLog INFO '[DRIVER] status=internet-online; detail=Internet connection active and verified'

    # --------------------------------------------------------------------------
    # 2. SDIO Tool Execution (Primary Driver Engine)
    # --------------------------------------------------------------------------
    $sdioExe = Find-SdioExecutable -RootPath $softwareRoot
    if ($sdioExe) {
        Write-DriverLog INFO "[DRIVER] status=sdio-found; detail=found SDIO tool at $sdioExe"
        $sdioResult = Invoke-SdioDriverInstallation -SdioPath $sdioExe

        if ($sdioResult.Success) {
            $installedCount = $sdioResult.InstalledDrivers.Count
            $detailMsg = if ($installedCount -gt 0) { 
                "SDIO successfully matched and installed $installedCount hardware driver(s)" 
            } else { 
                "SDIO completed clean (all hardware drivers up to date)" 
            }
            Write-DriverLog INFO "[DRIVER] status=completed-sdio; detail=$detailMsg"

            # Apply Windows Update policies without triggering WU search/install command
            Apply-WindowsUpdatePolicyAndServices

            Complete-DriverInstallation -RootPath $softwareRoot -Status 'completed-sdio' -Detail "$detailMsg (WU policy applied)"
            exit 0
        } else {
            Write-DriverLog WARN "[DRIVER] status=sdio-fallback; detail=SDIO exited with code $($sdioResult.ExitCode). Proceeding to Windows Update fallback."
        }
    } else {
        Write-DriverLog INFO '[DRIVER] status=sdio-not-found; detail=SDIO tool was not found on Software partition. Proceeding with Windows Update.'
    }

    # --------------------------------------------------------------------------
    # 3. Windows Update Fallback Routine (Policy + Trigger Update Command)
    # --------------------------------------------------------------------------
    Apply-WindowsUpdatePolicyAndServices

    # Use the Windows Update Agent COM API.
    # Search includes drivers (Type='Driver') and software/security updates (Type='Software')
    # but excludes hidden items (user-dismissed updates) to avoid re-installing unwanted items.
    $updateSession  = New-Object -ComObject Microsoft.Update.Session
    $updateSearcher = $updateSession.CreateUpdateSearcher()

    $searchResult       = $null
    $maxSearchAttempts  = 3
    for ($searchAttempt = 1; $searchAttempt -le $maxSearchAttempts; $searchAttempt++) {
        try {
            Write-DriverLog INFO "[DRIVER] status=searching; detail=Windows Update scan attempt $searchAttempt of $maxSearchAttempts"
            $searchResult = $updateSearcher.Search("IsInstalled=0 and IsHidden=0 and Type='Driver' or IsInstalled=0 and IsHidden=0 and Type='Software'")
            Write-DriverLog INFO "[DRIVER] status=search-complete; detail=$($searchResult.Updates.Count) update(s) found via Windows Update"
            break
        }
        catch {
            Write-DriverLog WARN "[DRIVER] status=search-error; detail=attempt $searchAttempt failed: $($_.Exception.Message)"
            if ($searchAttempt -lt $maxSearchAttempts) {
                Write-DriverLog INFO '[DRIVER] status=search-retry; detail=waiting 60 seconds before next attempt'
                Start-Sleep -Seconds 60
            }
            else {
                throw
            }
        }
    }

    # On iteration > 1 (post-reboot resume), 0 results means all updates were applied — this is success.
    if ($searchResult.Updates.Count -eq 0) {
        $status = if ($Iteration -gt 1) { 'completed-clean' } else { 'no-updates' }
        $detail = if ($Iteration -gt 1) { 'all updates applied in previous iterations' } else { 'Windows Update did not offer any driver or security updates' }
        Complete-DriverInstallation -RootPath $softwareRoot -Status $status -Detail $detail
        exit 0
    }

    # List all queued updates to the log before installing
    Write-DriverLog INFO "[DRIVER] status=update-list; detail=$($searchResult.Updates.Count) update(s) queued for installation:"
    Write-Host "`n[DRIVER] Queued $($searchResult.Updates.Count) update(s):" -ForegroundColor Cyan
    $updatesToInstall = New-Object -ComObject Microsoft.Update.UpdateColl
    $idx = 1
    foreach ($update in $searchResult.Updates) {
        if (-not $update.EulaAccepted) { $update.AcceptEula() }
        [void] $updatesToInstall.Add($update)
        $line = "  [$idx] $($update.Title)  (Type=$($update.Type))"
        Write-DriverLog INFO "[DRIVER] source=WindowsUpdate; name=$($update.Title); type=$($update.Type); status=queued; detail=$line"
        Write-Host $line -ForegroundColor White
        $idx++
    }
    Write-Host ''

    # Download first: Install() fails at once (ResultCode 4) for an update that is not on disk yet
    Write-DriverLog INFO "[DRIVER] status=downloading; detail=downloading $($updatesToInstall.Count) update(s)"
    # Download() blocks, so it runs on a background thread while this thread logs the progress every
    # minute; a download without progress for 10 minutes is given up on by stopping the update services
    $downloadShell = [powershell]::Create()
    [void] $downloadShell.AddScript({
        param($session, $updates)
        $downloader = $session.CreateUpdateDownloader()
        $downloader.Updates = $updates
        $downloader.Download()
    }).AddArgument($updateSession).AddArgument($updatesToInstall)
    $downloadHandle = $downloadShell.BeginInvoke()

    $downloadFolder = Join-Path $env:SystemRoot 'SoftwareDistribution\Download'
    $downloadClock  = [Diagnostics.Stopwatch]::StartNew()
    $lastBytes      = -1
    $lastProgress   = $downloadClock.Elapsed
    $lastLog        = $downloadClock.Elapsed
    while (-not $downloadHandle.IsCompleted) {
        Start-Sleep -Seconds 5
        $bytes = [int64] (Get-ChildItem -LiteralPath $downloadFolder -Recurse -File -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum
        if ($bytes -ne $lastBytes) { $lastBytes = $bytes; $lastProgress = $downloadClock.Elapsed }
        if (($downloadClock.Elapsed - $lastLog).TotalSeconds -ge 60) {
            Write-DriverLog INFO ("[DRIVER] status=downloading; detail={0} MB downloaded so far" -f [int]($bytes / 1MB))
            $lastLog = $downloadClock.Elapsed
        }
        if (($downloadClock.Elapsed - $lastProgress).TotalMinutes -ge 10) {
            Write-DriverLog WARN '[DRIVER] status=download-stalled; detail=no progress for 10 minutes, giving up on the remaining downloads'
            Stop-Service -Name wuauserv, bits -Force -ErrorAction SilentlyContinue
            $lastProgress = $downloadClock.Elapsed
        }
    }
    $downloadResult = $downloadShell.EndInvoke($downloadHandle) | Select-Object -First 1
    if ($downloadShell.HadErrors) { Write-DriverLog WARN ("[DRIVER] status=download-error; detail={0}" -f $downloadShell.Streams.Error[0]) }
    $downloadShell.Dispose()
    Write-DriverLog INFO ("[DRIVER] status=download-result; detail=result_code={0}" -f $(if ($downloadResult) { $downloadResult.ResultCode } else { 'none' }))

    $readyUpdates = New-Object -ComObject Microsoft.Update.UpdateColl
    foreach ($update in $updatesToInstall) {
        if ($update.IsDownloaded) { [void] $readyUpdates.Add($update) }
        else { Write-DriverLog WARN ("[DRIVER] source=WindowsUpdate; name={0}; type={1}; status=failed; detail=download failed" -f $update.Title, $update.Type) }
    }

    # Install what was downloaded
    $installedCount = 0
    $rebootRequired = $false
    if ($readyUpdates.Count -gt 0) {
        $installer             = $updateSession.CreateUpdateInstaller()
        $installer.Updates     = $readyUpdates
        $installationResult    = $installer.Install()
        $rebootRequired        = [bool] $installationResult.RebootRequired
        Write-DriverLog INFO ("[DRIVER] status=install-result; detail=result_code={0}; reboot_required={1}" -f $installationResult.ResultCode, $installationResult.RebootRequired)

        # Record granular per-update result (2 = succeeded, 3 = succeeded with errors)
        for ($i = 0; $i -lt $readyUpdates.Count; $i++) {
            $u = $readyUpdates.Item($i)
            $res = $installationResult.GetUpdateResult($i)
            $uStatus = if ($res.ResultCode -eq 2 -or $res.ResultCode -eq 3) { $installedCount++; 'installed' } else { 'failed' }
            Write-DriverLog INFO ("[DRIVER] source=WindowsUpdate; name={0}; type={1}; status={2}; detail=ResultCode={3}; HResult=0x{4:X8}" -f $u.Title, $u.Type, $uStatus, $res.ResultCode, $res.HResult)
        }
    }

    if ($rebootRequired) {
        if ($Iteration -ge $MaxIteration) {
            Write-DriverLog WARN '[DRIVER] status=reboot-required; detail=iteration limit reached; reboot manually to complete'
            Complete-DriverInstallation -RootPath $softwareRoot -Status 'reboot-required' -Detail 'iteration limit reached; a manual reboot is required to complete driver installation'
            exit 0
        }

        Register-DriverResumeTask -RootPath $softwareRoot
        Write-Host '[DRIVER] Restarting computer to complete driver installation...' -ForegroundColor Yellow
        Restart-Computer -Force
        exit 0
    }

    if ($installedCount -eq 0) {
        Write-DriverLog ERROR ("[DRIVER] status=update-failed; detail=none of the {0} update(s) could be installed" -f $updatesToInstall.Count)
        Complete-DriverInstallation -RootPath $softwareRoot -Status 'update-failed' -Detail "none of the $($updatesToInstall.Count) update(s) could be installed via Windows Update"
        exit 1
    }
    Complete-DriverInstallation -RootPath $softwareRoot -Status 'completed-windows-update' -Detail "Installed $installedCount of $($updatesToInstall.Count) update(s) via Windows Update"
    exit 0
}
catch {
    $failure = $_.Exception.Message
    Write-DriverLog ERROR ("[DRIVER] status=failed; detail={0}" -f $failure)
    # Remove the resume task and still write the report: a resumed run has no run.exe behind it to do that
    if ($softwareRoot) {
        try { Complete-DriverInstallation -RootPath $softwareRoot -Status 'failed' -Detail $failure } catch { Write-DriverLog ERROR ("[DRIVER] could not finish after the failure: {0}" -f $_.Exception.Message) }
    }
    exit 1
}
