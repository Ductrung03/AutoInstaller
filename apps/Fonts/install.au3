;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; File:     apps/Fonts/install.au3
; Author:   1172005thinh
; Repo:     github.com/1172005thinh/AutoInstaller
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

#RequireAdmin
#AutoIt3Wrapper_UseX64=y
#NoTrayIcon

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Includes
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

#include <AutoItConstants.au3>
#include <FileConstants.au3>
#include "../lib.au3"

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Configuration & Parameters
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

; Font installer - batch-installs all .ttf / .otf / .ttc files in the same directory
; for ALL users (copies to C:\Windows\Fonts + registry, no Shell.Application dialogs).
;

appInit("Fonts", "Fonts")

Global $g_bClean = False
If $CmdLine[0] >= 3 And StringLower($CmdLine[3]) = "true" Then $g_bClean = True

Global $g_sFontDir = @ScriptDir
If FileExists($g_sSetupFilename) Then $g_sFontDir = $g_sSetupFilename
Global $g_sPsScript = @ScriptDir & "\install_fonts.ps1"

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Main Installation Execution
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

_Log("INFO: Starting batch font installation from: " & $g_sFontDir)
_Log("INFO: clean_after_installing=" & String($g_bClean))

; Verify the PS1 helper exists
If Not FileExists($g_sPsScript) Then
    _Log("ERROR: Helper script not found: " & $g_sPsScript)
    Exit 20
EndIf

; Temp files for result output
Local $sResultFile = @TempDir & "\autoinst_fonts_result.txt"
FileDelete($sResultFile)

_Log("INFO: Launching PowerShell font installer...")

; Build PowerShell arguments
Local $sPsArgs = '-NonInteractive -NoProfile -ExecutionPolicy Bypass' & _
    ' -File "' & $g_sPsScript & '"' & _
    ' -FontDir "' & $g_sFontDir & '"' & _
    ' -ResultFile "' & $sResultFile & '"' & _
    ' -LogFile "' & $g_sLogPath & '"' & _
    ' -CleanBroken ' & ($g_bClean ? "true" : "false")

Local $iPsExit = RunWait('powershell.exe ' & $sPsArgs, @SystemDir, @SW_HIDE)
If @error Then
    _Log("ERROR: Failed to launch PowerShell. AutoIt error=" & @error)
    Exit 21
EndIf
If $iPsExit <> 0 Then
    _Log("ERROR: PowerShell exited with code: " & $iPsExit)
    Exit $iPsExit
EndIf

; Read result summary written by PS1
Local $sResult    = FileRead($sResultFile)
Local $aInstalled = StringRegExp($sResult, "installed=(\d+)", 1)
Local $aSkipped   = StringRegExp($sResult, "skipped=(\d+)", 1)
Local $aFailed    = StringRegExp($sResult, "failed=(\d+)", 1)

Local $sInstalled = (Not @error And UBound($aInstalled) >= 1) ? $aInstalled[0] : "?"
Local $sSkipped   = (Not @error And UBound($aSkipped)   >= 1) ? $aSkipped[0]  : "?"
Local $sFailed    = (Not @error And UBound($aFailed)    >= 1) ? $aFailed[0]   : "?"

_Log("INFO: Done. installed=" & $sInstalled & " skipped=" & $sSkipped & " failed=" & $sFailed)

Exit 0

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Helper Functions
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
