;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; File:     apps/Brave/install.au3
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

; Generic Brave Browser installer.

appInit("Brave", "brave.exe")



;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Main Installation Execution
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

If Not FileExists($g_sSetupPath) Then
    _Log("ERROR: Setup file not found: " & $g_sSetupPath)
    Exit 20
EndIf

_Log("INFO: Checking if Brave is already installed...")
If _IsBraveInstalled() Then
    _Log("INFO: Brave is already installed. Exiting with code 10.")
    _CreateDesktopShortcut()
    Exit 10
EndIf

_Log("INFO: Starting installation of Brave: " & $g_sSetupPath)
; Standard silent installation flags for Brave standalone installer
Local $sSilentArgs = "/silent /install"
Local $iExitCode = RunWait('"' & $g_sSetupPath & '" ' & $sSilentArgs, @ScriptDir, @SW_HIDE)
_Log("INFO: Installer finished with exit code: " & $iExitCode)
If @error Then
    _Log("ERROR: RunWait failed with AutoIt error: " & @error)
    Exit 21
EndIf

If $iExitCode <> 0 Then
    _Log("ERROR: Installer returned non-zero exit code: " & $iExitCode)
    Exit $iExitCode
EndIf

_Log("INFO: Waiting for Brave installation verification...")
If _WaitForBrave(120) Then
    _Log("INFO: Brave installation confirmed. Creating shortcut and exiting with code 0.")
    _CreateDesktopShortcut()
    Exit 0
EndIf

_Log("ERROR: Installation validation timed out.")
Exit 22

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Helper Functions
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

Func _GetBraveDir()
    Local $aRoots[3] = ["HKLM64", "HKLM", "HKCU"]
    For $iR = 0 To UBound($aRoots) - 1
        Local $sReg = RegRead($aRoots[$iR] & "\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\brave.exe", "")
        If Not @error And $sReg <> "" Then
            If FileExists($sReg) Then Return StringLeft($sReg, StringInStr($sReg, "\", 0, -1) - 1)
        EndIf
    Next

    If FileExists(@ProgramFilesDir & "\BraveSoftware\Brave-Browser\Application\brave.exe") Then
        Return @ProgramFilesDir & "\BraveSoftware\Brave-Browser\Application"
    EndIf
    If FileExists(@ProgramFilesDir & " (x86)\BraveSoftware\Brave-Browser\Application\brave.exe") Then
        Return @ProgramFilesDir & " (x86)\BraveSoftware\Brave-Browser\Application"
    EndIf
    If FileExists(@LocalAppDataDir & "\BraveSoftware\Brave-Browser\Application\brave.exe") Then
        Return @LocalAppDataDir & "\BraveSoftware\Brave-Browser\Application"
    EndIf
    Return ""
EndFunc

Func _IsBraveInstalled()
    Return (_GetBraveDir() <> "")
EndFunc

Func _WaitForBrave($iTimeoutSeconds)
    Local $hTimer = TimerInit()
    While TimerDiff($hTimer) < $iTimeoutSeconds * 1000
        If _IsBraveInstalled() Then Return True
        Sleep(1000)
    WEnd
    Return False
EndFunc

Func _CreateDesktopShortcut()
    If Not $g_bShortcut Then Return
    Local $sDir = _GetBraveDir()
    If $sDir = "" Then Return
    Local $sTarget = $sDir & "\brave.exe"
    If Not FileExists($sTarget) Then Return

    Local $sLink = "C:\Users\Public\Desktop\Brave.lnk"
    If FileExists($sLink) Then Return
    FileCreateShortcut($sTarget, $sLink, $sDir, "", "Brave Web Browser", $sTarget, "", 0, @SW_SHOW)
EndFunc
