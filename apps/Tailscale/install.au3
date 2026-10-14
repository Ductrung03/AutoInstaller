;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; File:     apps/Tailscale/install.au3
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

; Generic Tailscale installer.

appInit("Tailscale", "tailscale.exe")



;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Main Installation Execution
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

If Not FileExists($g_sSetupPath) Then
    _Log("ERROR: Setup file not found: " & $g_sSetupPath)
    Exit 20
EndIf

_Log("INFO: Checking if Tailscale is already installed...")
If _IsTailscaleInstalled() Then
    _Log("INFO: Tailscale is already installed. Exiting with code 10.")
    _CreateDesktopShortcut()
    Exit 10
EndIf

_Log("INFO: Starting installation of Tailscale: " & $g_sSetupPath)
; Standard silent installation flags for Tailscale setup executable
Local $sSilentArgs = "/quiet /install"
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

_Log("INFO: Waiting for Tailscale installation verification...")
If _WaitForTailscale(120) Then
    _Log("INFO: Tailscale installation confirmed. Creating shortcut and exiting with code 0.")
    _CreateDesktopShortcut()
    Exit 0
EndIf

_Log("ERROR: Installation validation timed out.")
Exit 22

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Helper Functions
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

Func _GetTailscaleDir()
    If FileExists(@ProgramFilesDir & "\Tailscale\tailscale.exe") Then
        Return @ProgramFilesDir & "\Tailscale"
    EndIf
    If FileExists(@ProgramFilesDir & "\Tailscale\tailscale-ipn.exe") Then
        Return @ProgramFilesDir & "\Tailscale"
    EndIf
    If FileExists(@ProgramFilesDir & " (x86)\Tailscale\tailscale.exe") Then
        Return @ProgramFilesDir & " (x86)\Tailscale"
    EndIf

    Local $sInstallLoc = RegRead("HKLM64\SOFTWARE\Tailscale IPN", "InstallDir")
    If Not @error And $sInstallLoc <> "" And FileExists($sInstallLoc) Then
        Return $sInstallLoc
    EndIf
    Return ""
EndFunc

Func _IsTailscaleInstalled()
    Return (_GetTailscaleDir() <> "")
EndFunc

Func _WaitForTailscale($iTimeoutSeconds)
    Local $hTimer = TimerInit()
    While TimerDiff($hTimer) < $iTimeoutSeconds * 1000
        If _IsTailscaleInstalled() Then Return True
        Sleep(1000)
    WEnd
    Return False
EndFunc

Func _CreateDesktopShortcut()
    If Not $g_bShortcut Then Return
    Local $sDir = _GetTailscaleDir()
    If $sDir = "" Then Return
    Local $sTarget = $sDir & "\tailscale-ipn.exe"
    If Not FileExists($sTarget) Then $sTarget = $sDir & "\tailscale.exe"
    If Not FileExists($sTarget) Then Return

    Local $sLink = "C:\Users\Public\Desktop\Tailscale.lnk"
    If FileExists($sLink) Then Return
    FileCreateShortcut($sTarget, $sLink, $sDir, "", "Tailscale", $sTarget, "", 0, @SW_SHOW)
EndFunc
