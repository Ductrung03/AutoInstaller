;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; File:     apps/run.au3
; Author:   1172005thinh
; Repo:     github.com/1172005thinh/AutoInstaller
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

#RequireAdmin
#AutoIt3Wrapper_UseX64=y

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Includes
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

#include-once
#include <AutoItConstants.au3>
#include <FileConstants.au3>
#include <WinAPIProc.au3>

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Apps runner
;
; Installs every application marked install=true in apps/config.ini by running its
; apps/<App>/install.exe (or install.au3 when running from source), up to
; `max_threads` at a time. Exit codes follow the mini-installer contract in apps/README.md.
; Included by the root run.au3; also runnable on its own (AutoIt3 apps\run.au3).
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

Global Const $APPS_STILL_ACTIVE = 259
Global Const $APPS_EXIT_BUSY = 1618       ; ERROR_INSTALL_ALREADY_RUNNING: another Windows Installer job is running
Global Const $APPS_EXIT_NO_SETUP = 20     ; mini-installer contract: setup file missing (retrying cannot help)
Global Const $APPS_EXIT_TIMEOUT = 124
Global Const $APPS_BUSY_DELAY = 30000     ; ms before an installer that hit the Windows Installer mutex is started again
Global Const $APPS_RETRY_DELAY = 5000
Global Const $APPS_MAX_BUSY_RETRIES = 30

; Job table columns
Global Enum $JOB_ID, $JOB_INDEX, $JOB_SETUP, $JOB_SHORTCUT, $JOB_CLEAN, $JOB_PRIORITY, $JOB_STATE, _
            $JOB_ATTEMPTS, $JOB_BUSY, $JOB_WAITSTART, $JOB_WAITMS, $JOB_HANDLE, $JOB_PID, $JOB_STARTED, $JOB_CODE, $JOB_COUNT
; Job states
Global Enum $JOB_PENDING, $JOB_RUNNING, $JOB_INSTALLED, $JOB_ALREADY, $JOB_FAILED, $JOB_DISABLED

Global $g_sAppsDir = ""
Global $g_sAppsConfig = ""
Global $g_iAppsMaxThreads = 2
Global $g_iAppsMaxIteration = 2
Global $g_iAppsTimeoutMin = 120
Global $g_sAppsLogPath = "C:\AutoInstaller\apps.log"

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Environment and logging
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

Func appsInit()
    ; Included by the root run.au3 (apps live in .\apps) or run on its own from the apps folder
    $g_sAppsDir = FileExists(@ScriptDir & "\apps\config.ini") ? @ScriptDir & "\apps" : @ScriptDir
    $g_sAppsConfig = $g_sAppsDir & "\config.ini"

    $g_iAppsMaxThreads = _appsIniInt("max_threads", 2, 1, 16)
    $g_iAppsMaxIteration = _appsIniInt("max_iteration", 2, 1, 10)
    $g_iAppsTimeoutMin = _appsIniInt("timeout_minutes", 120, 1, 1440)
    Local $sLog = IniRead($g_sAppsConfig, "Configuration", "log_path", "")
    If $sLog <> "" Then $g_sAppsLogPath = $sLog
EndFunc

Func _appsIniInt($sKey, $iDefault, $iMin, $iMax)
    Local $iVal = Int(IniRead($g_sAppsConfig, "Configuration", $sKey, String($iDefault)))
    If $iVal < $iMin Then Return $iMin
    If $iVal > $iMax Then Return $iMax
    Return $iVal
EndFunc

; Write one line to apps.log and the console. $sLevel: INFO, WARN, ERROR
Func _appsLog($sLevel, $sMsg)
    Local $sTS = @YEAR & "-" & StringFormat("%02d", @MON) & "-" & StringFormat("%02d", @MDAY) & " " & StringFormat("%02d", @HOUR) & ":" & StringFormat("%02d", @MIN) & ":" & StringFormat("%02d", @SEC)
    Local $hFile = FileOpen($g_sAppsLogPath, BitOR($FO_APPEND, $FO_UTF8_NOBOM, $FO_CREATEPATH))
    If $hFile <> -1 Then
        FileWriteLine($hFile, "[" & $sTS & "] [" & $sLevel & "] " & $sMsg)
        FileClose($hFile)
    EndIf
    ConsoleWrite("  [" & StringRight($sTS, 8) & "] " & $sLevel & ": " & $sMsg & @CRLF)
EndFunc

; One structured line per application: the report generator parses "[APP] index=..; name=..; status=..; detail=.."
Func _appsLogStatus(ByRef $aJobs, $i, $sStatus, $sDetail)
    _appsLog($sStatus = "failed" ? "ERROR" : "INFO", "[APP] index=" & $aJobs[$i][$JOB_INDEX] & "; name=" & $aJobs[$i][$JOB_ID] & "; status=" & $sStatus & "; detail=" & $sDetail)
EndFunc

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Job queue
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

; Build the job table from apps/config.ini, longest/highest priority first; 0 when the config is unreadable
Func appsBuildJobs()
    Local $aSections = IniReadSectionNames($g_sAppsConfig)
    If @error Then Return 0

    Local $aJobs[$aSections[0]][$JOB_COUNT]
    Local $iCount = 0
    For $i = 1 To $aSections[0]
        Local $sApp = $aSections[$i]
        If $sApp = "Configuration" Then ContinueLoop

        $aJobs[$iCount][$JOB_ID] = $sApp
        $aJobs[$iCount][$JOB_INDEX] = $iCount
        $aJobs[$iCount][$JOB_SETUP] = $g_sAppsDir & "\" & $sApp & "\" & IniRead($g_sAppsConfig, $sApp, "setup_file", "")
        $aJobs[$iCount][$JOB_SHORTCUT] = StringLower(IniRead($g_sAppsConfig, $sApp, "shortcut", "false"))
        $aJobs[$iCount][$JOB_CLEAN] = StringLower(IniRead($g_sAppsConfig, $sApp, "clean_after_installing", "false"))
        $aJobs[$iCount][$JOB_PRIORITY] = Int(IniRead($g_sAppsConfig, $sApp, "priority", "0"))
        $aJobs[$iCount][$JOB_STATE] = (StringLower(IniRead($g_sAppsConfig, $sApp, "install", "false")) = "true") ? $JOB_PENDING : $JOB_DISABLED
        $aJobs[$iCount][$JOB_ATTEMPTS] = 0
        $aJobs[$iCount][$JOB_BUSY] = 0
        $aJobs[$iCount][$JOB_WAITSTART] = 0
        $aJobs[$iCount][$JOB_WAITMS] = 0
        $aJobs[$iCount][$JOB_HANDLE] = 0
        $aJobs[$iCount][$JOB_CODE] = 0
        $iCount += 1
    Next
    If $iCount = 0 Then Return 0
    ReDim $aJobs[$iCount][$JOB_COUNT]
    Return $aJobs
EndFunc

; Command that runs the mini-installer of one app; "" when it has none
Func _appsInstallerCommand($sApp)
    Local $sDir = $g_sAppsDir & "\" & $sApp
    If FileExists($sDir & "\install.exe") Then Return '"' & $sDir & '\install.exe"'
    If FileExists($sDir & "\install.au3") Then
        Local $sAutoIt = @Compiled ? "" : @AutoItExe
        If $sAutoIt = "" Then $sAutoIt = @ProgramFilesDir & " (x86)\AutoIt3\AutoIt3_x64.exe"
        If Not FileExists($sAutoIt) Then Return ""
        Return '"' & $sAutoIt & '" "' & $sDir & '\install.au3"'
    EndIf
    Return ""
EndFunc

; Start the installer of job $i; False when it cannot be started
Func _appsStartJob(ByRef $aJobs, $i)
    Local $sApp = $aJobs[$i][$JOB_ID]
    Local $sCmd = _appsInstallerCommand($sApp)
    If $sCmd = "" Then
        _appsLogStatus($aJobs, $i, "failed", "no install.exe or install.au3 in apps\" & $sApp)
        Return False
    EndIf

    ; Mini-installer contract: <setup file name> <shortcut> <clean> <log path> (the setup file sits next to install.exe)
    Local $sSetupName = StringTrimLeft($aJobs[$i][$JOB_SETUP], StringInStr($aJobs[$i][$JOB_SETUP], "\", 0, -1))
    $sCmd &= ' "' & $sSetupName & '" "' & $aJobs[$i][$JOB_SHORTCUT] & '" "' & $aJobs[$i][$JOB_CLEAN] & '" "' & $g_sAppsLogPath & '"'
    Local $iPID = Run($sCmd, $g_sAppsDir & "\" & $sApp, @SW_HIDE)
    If $iPID = 0 Then
        _appsLogStatus($aJobs, $i, "failed", "could not start the installer (AutoIt error " & @error & ")")
        Return False
    EndIf

    $aJobs[$i][$JOB_PID] = $iPID
    $aJobs[$i][$JOB_HANDLE] = _WinAPI_OpenProcess($PROCESS_QUERY_LIMITED_INFORMATION, False, $iPID)
    $aJobs[$i][$JOB_STARTED] = TimerInit()
    $aJobs[$i][$JOB_STATE] = $JOB_RUNNING
    $aJobs[$i][$JOB_ATTEMPTS] += 1
    _appsLog("INFO", "Installing " & $sApp & " (attempt " & $aJobs[$i][$JOB_ATTEMPTS] & " of " & $g_iAppsMaxIteration & ", pid " & $iPID & ")")
    Return True
EndFunc

; Exit code of a running job, or $APPS_STILL_ACTIVE
Func _appsPollJob(ByRef $aJobs, $i)
    If $aJobs[$i][$JOB_HANDLE] = 0 Then Return ProcessExists($aJobs[$i][$JOB_PID]) ? $APPS_STILL_ACTIVE : 0
    Local $iCode = _WinAPI_GetExitCodeProcess($aJobs[$i][$JOB_HANDLE])
    If $iCode = $APPS_STILL_ACTIVE And TimerDiff($aJobs[$i][$JOB_STARTED]) > $g_iAppsTimeoutMin * 60000 Then
        _appsLog("ERROR", $aJobs[$i][$JOB_ID] & " exceeded " & $g_iAppsTimeoutMin & " minutes; stopping it")
        ; Stop the whole tree: the mini-installer's child (the vendor setup) would otherwise keep running
        RunWait(@ComSpec & " /c taskkill /PID " & $aJobs[$i][$JOB_PID] & " /T /F", "", @SW_HIDE)
        Return $APPS_EXIT_TIMEOUT
    EndIf
    Return $iCode
EndFunc

; Keep a pending job from starting for $iMs milliseconds
Func _appsDelayJob(ByRef $aJobs, $i, $iMs)
    $aJobs[$i][$JOB_WAITSTART] = TimerInit()
    $aJobs[$i][$JOB_WAITMS] = $iMs
EndFunc

Func _appsIsWaiting(ByRef $aJobs, $i)
    Return $aJobs[$i][$JOB_WAITMS] > 0 And TimerDiff($aJobs[$i][$JOB_WAITSTART]) < $aJobs[$i][$JOB_WAITMS]
EndFunc

; Decide what a finished installer means: installed, already installed, retry later or failed
Func _appsFinishJob(ByRef $aJobs, $i, $iCode)
    If $aJobs[$i][$JOB_HANDLE] <> 0 Then _WinAPI_CloseHandle($aJobs[$i][$JOB_HANDLE])
    $aJobs[$i][$JOB_HANDLE] = 0
    $aJobs[$i][$JOB_CODE] = $iCode

    Switch $iCode
        Case 0, 3010
            $aJobs[$i][$JOB_STATE] = $JOB_INSTALLED
            _appsLogStatus($aJobs, $i, "installed", "installer script completed and verified the installation (exit " & $iCode & ")")
        Case 10
            $aJobs[$i][$JOB_STATE] = $JOB_ALREADY
            _appsLogStatus($aJobs, $i, "already-installed", "installer script detected an existing installation")
        Case Else
            If $iCode = $APPS_EXIT_BUSY And $aJobs[$i][$JOB_BUSY] < $APPS_MAX_BUSY_RETRIES Then
                ; Windows Installer is busy with another job: wait and start again without using an attempt
                $aJobs[$i][$JOB_BUSY] += 1
                $aJobs[$i][$JOB_ATTEMPTS] -= 1
                $aJobs[$i][$JOB_STATE] = $JOB_PENDING
                _appsDelayJob($aJobs, $i, $APPS_BUSY_DELAY)
                _appsLog("WARN", $aJobs[$i][$JOB_ID] & ": another installation is running (1618); retrying in " & ($APPS_BUSY_DELAY / 1000) & " s")
            ElseIf $iCode <> $APPS_EXIT_NO_SETUP And $aJobs[$i][$JOB_ATTEMPTS] < $g_iAppsMaxIteration Then
                $aJobs[$i][$JOB_STATE] = $JOB_PENDING
                _appsDelayJob($aJobs, $i, $APPS_RETRY_DELAY)
                _appsLog("WARN", $aJobs[$i][$JOB_ID] & ": installer returned " & $iCode & "; will retry")
            Else
                $aJobs[$i][$JOB_STATE] = $JOB_FAILED
                _appsLogStatus($aJobs, $i, "failed", "installer script exit code " & $iCode & ($iCode = $APPS_EXIT_NO_SETUP ? " (setup file missing: " & $aJobs[$i][$JOB_SETUP] & ")" : ""))
            EndIf
    EndSwitch
EndFunc

; Run every pending job, at most $g_iAppsMaxThreads at a time; returns the number of failed apps
Func appsRunJobs(ByRef $aJobs)
    Local $iTotal = UBound($aJobs)
    Local $iEnabled = 0
    For $i = 0 To $iTotal - 1
        If $aJobs[$i][$JOB_STATE] = $JOB_DISABLED Then
            _appsLogStatus($aJobs, $i, "disabled", "install flag is false")
        Else
            $iEnabled += 1
        EndIf
    Next
    _appsLog("INFO", $iEnabled & " of " & $iTotal & " application(s) selected; up to " & $g_iAppsMaxThreads & " at a time, " & $g_iAppsMaxIteration & " attempt(s) each")

    ; Highest priority first (stable): heavy installers start early so they overlap with the small ones
    Local $aOrder = _appsPriorityOrder($aJobs)

    Local $iRunning = 0
    While True
        Local $iPending = 0
        For $k = 0 To $iTotal - 1
            Local $iJob = $aOrder[$k]
            If $aJobs[$iJob][$JOB_STATE] = $JOB_RUNNING Then
                Local $iCode = _appsPollJob($aJobs, $iJob)
                If $iCode <> $APPS_STILL_ACTIVE Then
                    $iRunning -= 1
                    _appsFinishJob($aJobs, $iJob, $iCode)
                EndIf
            EndIf
            If $aJobs[$iJob][$JOB_STATE] = $JOB_PENDING Then $iPending += 1
        Next

        For $k = 0 To $iTotal - 1
            If $iRunning >= $g_iAppsMaxThreads Then ExitLoop
            $iJob = $aOrder[$k]
            If $aJobs[$iJob][$JOB_STATE] <> $JOB_PENDING Or _appsIsWaiting($aJobs, $iJob) Then ContinueLoop
            If _appsStartJob($aJobs, $iJob) Then
                $iRunning += 1
            Else
                $aJobs[$iJob][$JOB_STATE] = $JOB_FAILED
            EndIf
            $iPending -= 1
        Next

        If $iRunning = 0 And $iPending <= 0 Then ExitLoop
        Sleep(250)
    WEnd

    Return _appsSummary($aJobs)
EndFunc

; Indexes of the jobs sorted by descending priority, keeping the config order inside a priority
Func _appsPriorityOrder(ByRef $aJobs)
    Local $iTotal = UBound($aJobs)
    Local $aOrder[$iTotal]
    For $i = 0 To $iTotal - 1
        $aOrder[$i] = $i
    Next
    For $i = 1 To $iTotal - 1
        Local $iCur = $aOrder[$i]
        Local $k = $i - 1
        While $k >= 0 And $aJobs[$aOrder[$k]][$JOB_PRIORITY] < $aJobs[$iCur][$JOB_PRIORITY]
            $aOrder[$k + 1] = $aOrder[$k]
            $k -= 1
        WEnd
        $aOrder[$k + 1] = $iCur
    Next
    Return $aOrder
EndFunc

Func _appsSummary(ByRef $aJobs)
    Local $iInstalled = 0, $iAlready = 0, $iFailed = 0, $iDisabled = 0
    For $i = 0 To UBound($aJobs) - 1
        Switch $aJobs[$i][$JOB_STATE]
            Case $JOB_INSTALLED
                $iInstalled += 1
            Case $JOB_ALREADY
                $iAlready += 1
            Case $JOB_FAILED
                $iFailed += 1
            Case $JOB_DISABLED
                $iDisabled += 1
        EndSwitch
    Next
    _appsLog($iFailed > 0 ? "ERROR" : "INFO", "Applications: " & $iInstalled & " installed, " & $iAlready & " already installed, " & $iFailed & " failed, " & $iDisabled & " disabled")
    Return $iFailed
EndFunc

; Install everything selected in apps/config.ini; returns the number of failed apps, -1 when there is nothing to do
Func appsInstallSelected()
    appsInit()
    Local $aJobs = appsBuildJobs()
    If Not IsArray($aJobs) Then
        _appsLog("ERROR", "Could not read " & $g_sAppsConfig)
        Return -1
    EndIf
    Return appsRunJobs($aJobs)
EndFunc

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Standalone entry point
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

If Not IsDeclared("APPS_AS_LIBRARY") Then Exit (appsInstallSelected() = 0 ? 0 : 1)
