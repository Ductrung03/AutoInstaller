;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; File:     apps/VisualStudio/install.au3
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

; Generic Visual Studio installer.

appInit("VisualStudio", "vs_community.exe")



;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Main Installation Execution
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

If Not FileExists($g_sSetupPath) Then
    _Log("ERROR: Setup file not found: " & $g_sSetupPath)
    Exit 20
EndIf

_Log("INFO: Checking if Visual Studio is already installed...")
If _IsVisualStudioInstalled() Then
    _Log("INFO: Visual Studio is already installed. Exiting with code 10.")
    _CreateDesktopShortcut()
    Exit 10
EndIf

_Log("INFO: Starting installation of Visual Studio: " & $g_sSetupPath)
; Standard silent unattended flags for Visual Studio Bootstrapper
Local $sSilentArgs = "--quiet --wait --norestart --nocache --add Microsoft.VisualStudio.Workload.ManagedDesktop --includeRecommended"
Local $iExitCode = RunWait('"' & $g_sSetupPath & '" ' & $sSilentArgs, @ScriptDir, @SW_HIDE)
_Log("INFO: Installer finished with exit code: " & $iExitCode)
If @error Then
    _Log("ERROR: RunWait failed with AutoIt error: " & @error)
    Exit 21
EndIf

; Visual Studio bootstrapper exit codes: 0 = Success, 3010 = Restart required (treated as success)
If $iExitCode <> 0 And $iExitCode <> 3010 Then
    _Log("ERROR: Installer returned non-zero exit code: " & $iExitCode)
    Exit $iExitCode
EndIf

_Log("INFO: Waiting for Visual Studio installation verification...")
If _WaitForVisualStudio(300) Then
    _Log("INFO: Visual Studio installation confirmed. Creating shortcut and exiting with code 0.")
    _CreateDesktopShortcut()
    Exit 0
EndIf

_Log("ERROR: Installation validation timed out.")
Exit 22

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Helper Functions
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

Func _GetVisualStudioDir()
    Local $sInstallerDir = @ProgramFilesDir & " (x86)\Microsoft Visual Studio\Installer"
    If FileExists($sInstallerDir & "\vswhere.exe") Then
        Return $sInstallerDir
    EndIf

    Local $sReg = RegRead("HKLM64\SOFTWARE\Microsoft\VisualStudio\Setup", "SharedInstallationPath")
    If Not @error And $sReg <> "" And FileExists($sReg) Then
        Return $sReg
    EndIf
    Return ""
EndFunc

Func _IsVisualStudioInstalled()
    Return (_GetVisualStudioDir() <> "")
EndFunc

Func _WaitForVisualStudio($iTimeoutSeconds)
    Local $hTimer = TimerInit()
    While TimerDiff($hTimer) < $iTimeoutSeconds * 1000
        If _IsVisualStudioInstalled() Then Return True
        Sleep(2000)
    WEnd
    Return False
EndFunc

Func _CreateDesktopShortcut()
    If Not $g_bShortcut Then Return
    ; Visual Studio typically places its own Start Menu and Desktop shortcuts upon workload installation
    Local $sVsWhere = @ProgramFilesDir & " (x86)\Microsoft Visual Studio\Installer\vswhere.exe"
    If Not FileExists($sVsWhere) Then Return

    ; Query installed product path if possible
    Local $sDevenv = @ProgramFilesDir & "\Microsoft Visual Studio\2022\Community\Common7\IDE\devenv.exe"
    If Not FileExists($sDevenv) Then
        $sDevenv = @ProgramFilesDir & "\Microsoft Visual Studio\2022\Professional\Common7\IDE\devenv.exe"
    EndIf
    If Not FileExists($sDevenv) Then
        $sDevenv = @ProgramFilesDir & "\Microsoft Visual Studio\2022\Enterprise\Common7\IDE\devenv.exe"
    EndIf

    If FileExists($sDevenv) Then
        Local $sLink = "C:\Users\Public\Desktop\Visual Studio 2022.lnk"
        If Not FileExists($sLink) Then
            FileCreateShortcut($sDevenv, $sLink, StringLeft($sDevenv, StringInStr($sDevenv, "\", 0, -1) - 1), "", "Visual Studio 2022", $sDevenv, "", 0, @SW_SHOW)
        EndIf
    EndIf
EndFunc
