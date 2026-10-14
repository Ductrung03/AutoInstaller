;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; File:     apps/yt-dlp/install.au3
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

; Generic yt-dlp installer and portable deployer.

appInit("yt-dlp", "yt-dlp.exe")



;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Main Installation Execution
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

If Not FileExists($g_sSetupPath) Then
    _Log("ERROR: Setup file not found: " & $g_sSetupPath)
    Exit 20
EndIf

_Log("INFO: Checking if yt-dlp is already installed...")
If _IsYtDlpInstalled() Then
    _Log("INFO: yt-dlp is already installed. Exiting with code 10.")
    _CreateDesktopShortcut()
    Exit 10
EndIf

_Log("INFO: Deploying yt-dlp binary from: " & $g_sSetupPath)
Local $sTargetDir = @ProgramFilesDir & "\yt-dlp"
If Not FileExists($sTargetDir) Then DirCreate($sTargetDir)

Local $bCopied = FileCopy($g_sSetupPath, $sTargetDir & "\yt-dlp.exe", $FC_OVERWRITE)
If Not $bCopied Then
    _Log("ERROR: Failed to copy binary to target: " & $sTargetDir & "\yt-dlp.exe")
    Exit 21
EndIf

; Add target directory to System PATH environment variable if not already present
Local $sCurrentPath = RegRead("HKLM64\SYSTEM\CurrentControlSet\Control\Session Manager\Environment", "Path")
If Not @error And Not StringInStr(";" & $sCurrentPath & ";", ";" & $sTargetDir & ";") Then
    RegWrite("HKLM64\SYSTEM\CurrentControlSet\Control\Session Manager\Environment", "Path", "REG_EXPAND_SZ", $sCurrentPath & ";" & $sTargetDir)
    _Log("INFO: Added " & $sTargetDir & " to System PATH.")
EndIf

_Log("INFO: Waiting for yt-dlp installation verification...")
If _WaitForYtDlp(30) Then
    _Log("INFO: yt-dlp deployment confirmed. Creating shortcut and exiting with code 0.")
    _CreateDesktopShortcut()
    Exit 0
EndIf

_Log("ERROR: Deployment validation timed out.")
Exit 22

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Helper Functions
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

Func _GetYtDlpDir()
    If FileExists(@ProgramFilesDir & "\yt-dlp\yt-dlp.exe") Then
        Return @ProgramFilesDir & "\yt-dlp"
    EndIf
    If FileExists(@LocalAppDataDir & "\yt-dlp\yt-dlp.exe") Then
        Return @LocalAppDataDir & "\yt-dlp"
    EndIf
    Return ""
EndFunc

Func _IsYtDlpInstalled()
    Return (_GetYtDlpDir() <> "")
EndFunc

Func _WaitForYtDlp($iTimeoutSeconds)
    Local $hTimer = TimerInit()
    While TimerDiff($hTimer) < $iTimeoutSeconds * 1000
        If _IsYtDlpInstalled() Then Return True
        Sleep(1000)
    WEnd
    Return False
EndFunc

Func _CreateDesktopShortcut()
    If Not $g_bShortcut Then Return
    Local $sDir = _GetYtDlpDir()
    If $sDir = "" Then Return
    Local $sTarget = $sDir & "\yt-dlp.exe"
    If Not FileExists($sTarget) Then Return

    Local $sLink = "C:\Users\Public\Desktop\yt-dlp.lnk"
    If FileExists($sLink) Then Return
    FileCreateShortcut($sTarget, $sLink, $sDir, "", "yt-dlp Media Downloader", $sTarget, "", 0, @SW_SHOW)
EndFunc
