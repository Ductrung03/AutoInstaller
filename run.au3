;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; File:     run.au3
; Author:   1172005thinh
; Repo:     github.com/1172005thinh/AutoInstaller
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

#RequireAdmin
#AutoIt3Wrapper_UseX64=y
#pragma compile(Console, true)
#pragma compile(Icon, gui/assets/icons/AutoInstaller.ico)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Includes
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

#include <AutoItConstants.au3>
#include <FileConstants.au3>

; The apps runner is used in-process (see apps/run.au3)
Global Const $APPS_AS_LIBRARY = True
#include "apps/run.au3"

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Post-installation orchestrator
;
; Started by the unattend FirstLogonCommands from the USB drive (run.exe --full), it runs
;   apps -> Windows configuration -> drivers -> report
; Usage: run.exe [--full | --apps | --confwin | --drivers | --report] [--no-pause]
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

Global Const $RUN_MARKER = "autoinstaller.marker"
Global Const $RUN_LOG_DIR = "C:\AutoInstaller"
Global Const $RUN_ESC = Chr(27)

Global $g_sRoot = ""
Global $g_iStepsFailed = 0

_runEnableVT()
Exit _runMain()

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Main
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

Func _runMain()
    Local $sMode = "--full"
    Local $bPause = True
    For $i = 1 To $CmdLine[0]
        If $CmdLine[$i] = "--no-pause" Then
            $bPause = False
        Else
            $sMode = StringLower($CmdLine[$i])
        EndIf
    Next

    $g_sRoot = _runFindRoot()
    If $g_sRoot = "" Then
        _runPrint("ERROR", "Could not find '" & $RUN_MARKER & "' next to run.exe or in \AutoInstaller on any drive.")
        If $bPause Then _runPause()
        Return 2
    EndIf

    _runBanner($sMode)
    Switch $sMode
        Case "--full"
            If _runStepEnabled("apps") Then _runApps()
            If _runStepEnabled("confwin") Then _runConfwin()
            ; The driver script writes the report itself when it finishes; otherwise write it here
            Local $bReported = False
            If _runStepEnabled("drivers") Then $bReported = (_runDrivers() = 0)
            If Not $bReported Then _runReport()
        Case "--apps"
            _runApps()
        Case "--confwin"
            _runConfwin()
        Case "--drivers"
            _runDrivers()
        Case "--report"
            _runReport()
        Case Else
            _runPrint("ERROR", "Unknown mode '" & $sMode & "'. Use --full, --apps, --confwin, --drivers or --report.")
            If $bPause Then _runPause()
            Return 3
    EndSwitch

    _runSection("Done")
    _runPrint($g_iStepsFailed = 0 ? "OK" : "WARN", $g_iStepsFailed = 0 ? "All steps completed." : $g_iStepsFailed & " step(s) reported problems. Logs: " & $RUN_LOG_DIR)
    If $bPause Then _runPause()
    Return ($g_iStepsFailed = 0) ? 0 : 1
EndFunc

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Steps
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

; Steps can be switched off in config.ini ([Run] apps / confwin / drivers); all run when the file is missing
Func _runStepEnabled($sStep)
    Local $bEnabled = (StringLower(IniRead($g_sRoot & "\config.ini", "Run", $sStep, "true")) = "true")
    If Not $bEnabled Then _runPrint("INFO", "Skipping " & $sStep & " (disabled in config.ini)")
    Return $bEnabled
EndFunc

Func _runApps()
    _runSection("Applications")
    Local $iFailed = appsInstallSelected()
    If $iFailed < 0 Then
        _runPrint("ERROR", "Application list could not be read.")
        $g_iStepsFailed += 1
    ElseIf $iFailed > 0 Then
        _runPrint("WARN", $iFailed & " application(s) failed. See " & $g_sAppsLogPath)
        $g_iStepsFailed += 1
    Else
        _runPrint("OK", "Applications finished. Log: " & $g_sAppsLogPath)
    EndIf
EndFunc

Func _runConfwin()
    _runSection("Windows configuration")
    Local $sScript = $g_sRoot & "\confwin\configure-windows.ps1"
    Local $iCode = _runPowerShell($sScript, '-IniFile "' & $g_sRoot & '\confwin\config.ini" -LogFile "' & $RUN_LOG_DIR & '\confwin.log"', @SW_HIDE)
    _runStepResult("Windows configuration", $iCode, $RUN_LOG_DIR & "\confwin.log")
EndFunc

; The driver script updates drivers through SDIO or Windows Update, may restart the PC and resume
; itself after the restart, and runs the report when it is finished
Func _runDrivers()
    _runSection("Drivers")
    _runPrint("INFO", "Installing drivers (needs an Internet connection; the PC may restart)...")
    Local $iCode = _runPowerShell($g_sRoot & "\drivers\install-drivers.ps1", "-ReportAfterCompletion", @SW_SHOW)
    _runStepResult("Drivers", $iCode, $RUN_LOG_DIR & "\drivers.log")
    Return $iCode
EndFunc

Func _runReport()
    _runSection("Report")
    Local $iCode = _runPowerShell($g_sRoot & "\report\report.ps1", "", @SW_HIDE)
    _runStepResult("Report", $iCode, $RUN_LOG_DIR & "\report.md")
EndFunc

Func _runStepResult($sName, $iCode, $sLog)
    If $iCode = 0 Then
        _runPrint("OK", $sName & " finished. Log: " & $sLog)
    Else
        _runPrint("ERROR", $sName & " exited with code " & $iCode & ". Log: " & $sLog)
        $g_iStepsFailed += 1
    EndIf
EndFunc

; Run a PowerShell script and return its exit code (-1 when it cannot be started)
Func _runPowerShell($sScript, $sArgs, $iShow)
    If Not FileExists($sScript) Then
        _runPrint("ERROR", "Missing script: " & $sScript)
        Return -1
    EndIf
    Local $sCmd = '"' & @SystemDir & '\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "' & $sScript & '" ' & $sArgs
    Local $iCode = RunWait($sCmd, $g_sRoot, $iShow)
    If @error Then Return -1
    Return $iCode
EndFunc

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Root discovery
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

; The software root holds the marker file: this script's folder, or \AutoInstaller on any drive
Func _runFindRoot()
    If FileExists(@ScriptDir & "\" & $RUN_MARKER) Then Return @ScriptDir
    Local $aDrives = DriveGetDrive("ALL")
    If @error Then Return ""
    For $i = 1 To $aDrives[0]
        If FileExists($aDrives[$i] & "\AutoInstaller\" & $RUN_MARKER) Then Return $aDrives[$i] & "\AutoInstaller"
    Next
    Return ""
EndFunc

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Console output
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

; Turn on ANSI colours for this console
Func _runEnableVT()
    Local $aHandle = DllCall("kernel32.dll", "handle", "GetStdHandle", "dword", -11)
    If @error Or $aHandle[0] = 0 Then Return
    Local $aMode = DllCall("kernel32.dll", "bool", "GetConsoleMode", "handle", $aHandle[0], "dword*", 0)
    If @error Or Not $aMode[0] Then Return
    DllCall("kernel32.dll", "bool", "SetConsoleMode", "handle", $aHandle[0], "dword", BitOR($aMode[2], 0x0004))
EndFunc

Func _runBanner($sMode)
    ConsoleWrite($RUN_ESC & "[96m============================================" & @CRLF)
    ConsoleWrite("  AutoInstaller" & @CRLF)
    ConsoleWrite("============================================" & $RUN_ESC & "[0m" & @CRLF)
    ConsoleWrite("  Mode : " & $sMode & @CRLF & "  Root : " & $g_sRoot & @CRLF & "  Logs : " & $RUN_LOG_DIR & @CRLF)
EndFunc

Func _runSection($sTitle)
    ConsoleWrite(@CRLF & $RUN_ESC & "[96m=== " & $sTitle & " ===" & $RUN_ESC & "[0m" & @CRLF)
EndFunc

Func _runPrint($sLevel, $sMsg)
    Local $sColor = "[0m"
    Switch $sLevel
        Case "OK"
            $sColor = "[92m"
        Case "WARN"
            $sColor = "[93m"
        Case "ERROR"
            $sColor = "[91m"
    EndSwitch
    ConsoleWrite($RUN_ESC & $sColor & "  [" & $sLevel & "] " & $sMsg & $RUN_ESC & "[0m" & @CRLF)

    Local $hFile = FileOpen($RUN_LOG_DIR & "\run.log", BitOR($FO_APPEND, $FO_UTF8_NOBOM, $FO_CREATEPATH))
    If $hFile <> -1 Then
        FileWriteLine($hFile, "[" & @YEAR & "-" & StringFormat("%02d", @MON) & "-" & StringFormat("%02d", @MDAY) & " " & StringFormat("%02d", @HOUR) & ":" & StringFormat("%02d", @MIN) & ":" & StringFormat("%02d", @SEC) & "] [" & $sLevel & "] " & $sMsg)
        FileClose($hFile)
    EndIf
EndFunc

Func _runPause()
    ConsoleWrite(@CRLF & "  Press Enter to close this window..." & @CRLF)
    Local $hIn = FileOpen("CONIN$", $FO_READ)
    If $hIn <> -1 Then
        FileReadLine($hIn)
        FileClose($hIn)
    EndIf
EndFunc
