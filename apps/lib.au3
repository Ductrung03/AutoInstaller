;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; File:     apps/lib.au3
; Author:   1172005thinh
; Repo:     github.com/1172005thinh/AutoInstaller
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Includes
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

#include-once
#include <FileConstants.au3>

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Shared by every apps/<App>/install.au3 mini-installer
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

Global $g_sAppName = ""
Global $g_sSetupFilename = ""
Global $g_sSetupPath = ""
Global $g_bShortcut = False
Global $g_sLogPath = "C:\AutoInstaller\apps.log"

; Read the command line every mini-installer shares:
;   $CmdLine[1] = setup file name or path   (default: $sDefaultSetup, looked up next to the script)
;   $CmdLine[2] = "true" to create the Public Desktop shortcut
;   $CmdLine[4] = log file path
Func appInit($sAppName, $sDefaultSetup)
    $g_sAppName = $sAppName
    $g_sSetupFilename = $sDefaultSetup
    If $CmdLine[0] >= 1 Then $g_sSetupFilename = $CmdLine[1]
    $g_sSetupPath = @ScriptDir & "\" & $g_sSetupFilename
    If FileExists($g_sSetupFilename) Then $g_sSetupPath = $g_sSetupFilename
    ; A full path is used as it is; $g_sSetupFilename keeps only the file name
    $g_sSetupFilename = StringTrimLeft($g_sSetupFilename, StringInStr($g_sSetupFilename, "\", 0, -1))

    If $CmdLine[0] >= 4 Then $g_sLogPath = $CmdLine[4]
    If $CmdLine[0] >= 2 And StringLower($CmdLine[2]) = "true" Then $g_bShortcut = True
EndFunc

; Append "[timestamp] [App] message" to the log file
Func _Log($sMsg)
    Local $sDir = StringLeft($g_sLogPath, StringInStr($g_sLogPath, "\", 0, -1) - 1)
    If $sDir <> "" And Not FileExists($sDir) Then DirCreate($sDir)
    Local $hLog = FileOpen($g_sLogPath, BitOR($FO_APPEND, $FO_UTF8_NOBOM, $FO_CREATEPATH))
    If $hLog <> -1 Then
        FileWriteLine($hLog, "[" & @YEAR & "-" & StringFormat("%02d", @MON) & "-" & StringFormat("%02d", @MDAY) & " " & @HOUR & ":" & @MIN & ":" & @SEC & "] [" & $g_sAppName & "] " & $sMsg)
        FileClose($hLog)
    EndIf
EndFunc
