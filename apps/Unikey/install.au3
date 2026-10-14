;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; File:     apps/Unikey/install.au3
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

; UniKey Vietnamese keyboard input method installer.
;

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Main Installation Execution
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

; UniKey is a portable application -- there is no installer.
; Installation steps (per user comment):
;   1. Create C:\Program Files\UniKey\
;   2. Copy the exe from @ScriptDir into that directory
;   3. Register a run-at-startup entry so UniKey loads automatically

appInit("Unikey", "unikey.exe")

Global Const $g_sInstallDir  = @ProgramFilesDir & "\UniKey"
Global Const $g_sInstallExe  = $g_sInstallDir & "\" & $g_sSetupFilename


If Not FileExists($g_sSetupPath) Then
    _Log("ERROR: Setup file not found: " & $g_sSetupPath)
    Exit 20
EndIf

_Log("INFO: Checking if app is already installed...")
If _IsUniKeyInstalled() Then
    _Log("INFO: App is already installed. Exiting with code 10.")
    _CreateDesktopShortcut()
    Exit 10
EndIf

; Create target directory and copy the portable exe
If Not DirCreate($g_sInstallDir) Then Exit 21
If Not FileCopy($g_sSetupPath, $g_sInstallExe, 1) Then Exit 22

_Log("INFO: Running Unikey to initialize defaults...")
Local $sExeName = StringTrimLeft($g_sInstallExe, StringInStr($g_sInstallExe, "\", 0, -1))
Run('"' & $g_sInstallExe & '"', $g_sInstallDir, @SW_HIDE)
; On a busy PC the first start can take longer than a fixed pause: wait until it is running, otherwise it
; would start after the "terminate" step below and collide with the restart
Local $iStartWait = 0
While Not ProcessExists($sExeName) And $iStartWait < 40
    Sleep(500)
    $iStartWait += 1
WEnd
Sleep(2000)

_Log("INFO: Terminating Unikey...")
While ProcessExists($sExeName)
    ProcessClose($sExeName)
    Sleep(500)
WEnd

_Log("INFO: Patching and importing unikey.reg settings...")
Local $sRegFile = @ScriptDir & "\unikey.reg"
If FileExists($sRegFile) Then
    ; Read the UTF-16LE registry file
    Local $sRegContent = FileRead($sRegFile)
    
    ; Update the MacroPath to point to %APPDATA%\Unikey\macro.txt
    Local $sMacroPath = @AppDataDir & "\Unikey\macro.txt"
    Local $sEscapedMacro = StringReplace($sMacroPath, "\", "\\")
    $sRegContent = StringRegExpReplace($sRegContent, '(?m)^"MacroPath"=.*$', '"MacroPath"="' & $sEscapedMacro & '"')
    
    ; Write patched content to a temp file (32 + 2 = UTF-16LE with BOM + Overwrite)
    Local $sTempReg = @TempDir & "\unikey_patched.reg"
    Local $hWrite = FileOpen($sTempReg, 32 + 2)
    FileWrite($hWrite, $sRegContent)
    FileClose($hWrite)
    
    RunWait('reg.exe import "' & $sTempReg & '"', "", @SW_HIDE)
    FileDelete($sTempReg)
EndIf

; Set "Start with Windows" explicitly in the Run key
RegWrite("HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Run", "UniKeyNT", "REG_SZ", '"' & $g_sInstallExe & '"')

_Log("INFO: Restarting Unikey with new settings...")
Run('"' & $g_sInstallExe & '"', $g_sInstallDir, @SW_HIDE)
_DismissAlreadyRunningWarning()

_CreateDesktopShortcut()
Exit 0

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Helper Functions
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

Func _IsUniKeyInstalled()
    ; Check if any unikey*.exe exists in the install directory
    Return FileExists($g_sInstallExe) Or (FileFindFirstFile($g_sInstallDir & "\unikey*.exe") <> -1)
EndFunc

; A second start while an instance is still alive shows "A previous instance of UniKey is already running":
; close that box so it does not wait on the desktop (the running instance is the one we want anyway)
Func _DismissAlreadyRunningWarning()
    Local $hTimer = TimerInit()
    While TimerDiff($hTimer) < 5000
        Local $hWin = WinGetHandle("[CLASS:#32770]", "previous instance of UniKey")
        If Not @error Then
            _Log("WARN: UniKey reported a previous instance; closing the message box.")
            ControlClick($hWin, "", "[CLASS:Button; INSTANCE:1]")
            ExitLoop
        EndIf
        Sleep(250)
    WEnd
EndFunc

Func _CreateDesktopShortcut()
    If Not $g_bShortcut Then Return
    If Not FileExists($g_sInstallExe) Then Return
    Local $sLink = "C:\Users\Public\Desktop\UniKey.lnk"
    If FileExists($sLink) Then Return
    FileCreateShortcut($g_sInstallExe, $sLink, $g_sInstallDir, "", "UniKey", $g_sInstallExe, "", 0, @SW_SHOW)
EndFunc
