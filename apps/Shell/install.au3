;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; File:     apps/Shell/install.au3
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

; Generic Nilesoft Shell installer (MSI-based).
;
; NOTE: Nilesoft Shell is a shell extension with no standalone launch executable,
; so no Desktop shortcut is created regardless of the shortcut flag.

appInit("Shell", "shell.msi")

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Main Installation Execution
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

If Not FileExists($g_sSetupPath) Then
    _Log("ERROR: Setup file not found: " & $g_sSetupPath)
    Exit 20
EndIf

_Log("INFO: Checking if app is already installed...")
If _IsNilesoftShellInstalled() Then
    _Log("INFO: App is already installed. Exiting with code 10.")
    Exit 10
EndIf

_Log("INFO: Starting installation...")
Local $iExitCode = RunWait('"' & @SystemDir & '\msiexec.exe" /i "' & $g_sSetupPath & '" /qn /norestart', @ScriptDir, @SW_HIDE)
_Log("INFO: Installer finished with exit code: " & $iExitCode)
If @error Then
    _Log("ERROR: RunWait failed with AutoIt error: " & @error)
    Exit 21
EndIf

; msiexec returns 3010 for "success, reboot required" -- treat as success
If $iExitCode <> 0 And $iExitCode <> 3010 Then
    _Log("ERROR: Installer returned non-zero exit code: " & $iExitCode)
    Exit $iExitCode
EndIf

If _WaitForNilesoftShell(120) Then
    _Log("INFO: Nilesoft Shell installation confirmed. Exiting with code 0.")
    Exit 0
EndIf

_Log("ERROR: Installation validation timed out.")
Exit 22

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Helper Functions
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

Func _IsNilesoftShellInstalled()
    ; 1. Direct binary / extension check
    If FileExists(@ProgramFilesDir & "\Nilesoft Shell\shell.dll") Then Return True
    If FileExists(@ProgramFilesDir & "\Nilesoft Shell\shell.exe") Then Return True
    If FileExists(@ProgramFilesDir & " (x86)\Nilesoft Shell\shell.dll") Then Return True

    ; 2. Nilesoft product registry key
    Local $sInst = RegRead("HKLM64\SOFTWARE\Nilesoft\Shell", "Path")
    If Not @error And $sInst <> "" Then
        If StringRight($sInst, 1) = "\" Then $sInst = StringTrimRight($sInst, 1)
        If FileExists($sInst & "\shell.dll") Or FileExists($sInst & "\shell.exe") Then Return True
    EndIf

    ; 3. Scan Uninstall registry keys across 64-bit and 32-bit hives
    Local $aRoots[2] = ["HKLM64", "HKLM"]
    For $iR = 0 To UBound($aRoots) - 1
        Local $sUninst = $aRoots[$iR] & "\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall"
        Local $iKey = 1
        While 1
            Local $sSubKey = RegEnumKey($sUninst, $iKey)
            If @error Then ExitLoop
            Local $sDisplay = RegRead($sUninst & "\" & $sSubKey, "DisplayName")
            If Not @error And StringInStr($sDisplay, "Nilesoft Shell") > 0 Then Return True
            $iKey += 1
        WEnd
    Next

    Return False
EndFunc

Func _WaitForNilesoftShell($iTimeoutSeconds)
    Local $hTimer = TimerInit()
    While TimerDiff($hTimer) < $iTimeoutSeconds * 1000
        If _IsNilesoftShellInstalled() Then Return True
        Sleep(1000)
    WEnd
    Return False
EndFunc
