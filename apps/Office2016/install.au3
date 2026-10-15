;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; File:     apps/Office2016/install.au3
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

; Office 2016 installed OFFLINE with the Office Deployment Tool from a local source. The folder of this
; installer holds (copied from your own Office 2016 package, nothing is downloaded):
;   bin.exe                    Office Deployment Tool (setup.exe under another name)
;   configuration-x64.xml      product, edition and language to install (SourcePath is set at run time);
;                              configuration.xml is accepted as well
;   Office\Data                the installation source
;
; Detection: resolves the Office root from the ClickToRun registry configuration and verifies the core
; Office executables across 64-bit and 32-bit install paths.

appInit("Office2016", "bin.exe")
Global Const $g_sSourceDir  = @ScriptDir
Global Const $g_sRunConfig  = @TempDir & "\AutoInstaller-Office2016.xml"
Global $g_sConfigPath = ""
Local $aConfigNames[2] = ["configuration-x64.xml", "configuration.xml"]
For $i = 0 To UBound($aConfigNames) - 1
    If FileExists(@ScriptDir & "\" & $aConfigNames[$i]) Then
        $g_sConfigPath = @ScriptDir & "\" & $aConfigNames[$i]
        ExitLoop
    EndIf
Next

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Main Installation Execution
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

If Not FileExists($g_sSetupPath) Then
    _Log("ERROR: Setup file not found: " & $g_sSetupPath)
    Exit 20
EndIf

If Not FileExists($g_sSourceDir & "\Office\Data") Then
    _Log("ERROR: Office installation source not found: " & $g_sSourceDir & "\Office\Data")
    Exit 20
EndIf

If $g_sConfigPath = "" Then
    _Log("ERROR: No configuration-x64.xml or configuration.xml next to the installer.")
    Exit 20
EndIf

_Log("INFO: Checking if Office is already installed...")
If _IsOfficeInstalled() Then
    _Log("INFO: Office is already installed. Exiting with code 10.")
    _CreateDesktopShortcuts()
    Exit 10
EndIf

If Not _WriteRunConfig() Then
    _Log("ERROR: Could not write the run configuration to " & $g_sRunConfig)
    Exit 21
EndIf

_Log("INFO: Starting Office 2016 installation from the local source " & $g_sSourceDir)
Local $iExitCode = RunWait('"' & $g_sSetupPath & '" /configure "' & $g_sRunConfig & '"', @ScriptDir, @SW_HIDE)
Local $iRunError = @error
FileDelete($g_sRunConfig)
_Log("INFO: Installer finished with exit code: " & $iExitCode)
If $iRunError Then
    _Log("ERROR: RunWait failed with AutoIt error: " & $iRunError)
    Exit 21
EndIf

If $iExitCode <> 0 Then
    _Log("ERROR: Installer returned non-zero exit code: " & $iExitCode)
    Exit $iExitCode
EndIf

_Log("INFO: Waiting for app to be fully registered...")
If _WaitForOffice(60) Then
    _Log("INFO: Installation confirmed. Exiting with code 0.")
    _CreateDesktopShortcuts()
    Exit 0
EndIf
_Log("ERROR: ODT finished but Office was not detected within 60 seconds.")
Exit 22

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Helper Functions
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

; configuration.xml with SourcePath pointing at this folder (the drive letter of a USB stick is not known in
; advance) and a silent display level; every other setting is kept as the user wrote it
Func _WriteRunConfig()
    Local $hFile = FileOpen($g_sConfigPath, BitOR($FO_READ, $FO_UTF8))
    If $hFile = -1 Then Return False
    Local $sXml = FileRead($hFile)
    FileClose($hFile)

    ; In a StringRegExpReplace replacement a backslash is an escape character: double it or the path loses them
    Local $sSource = StringReplace($g_sSourceDir, "\", "\\")
    If StringRegExp($sXml, '(?i)SourcePath\s*=\s*"[^"]*"') Then
        $sXml = StringRegExpReplace($sXml, '(?i)SourcePath\s*=\s*"[^"]*"', 'SourcePath="' & $sSource & '"')
    Else
        $sXml = StringRegExpReplace($sXml, '(?i)<Add\b', '<Add SourcePath="' & $sSource & '"', 1)
    EndIf
    If Not StringRegExp($sXml, '(?i)<Display\b') Then
        $sXml = StringRegExpReplace($sXml, '(?i)</Configuration>', '<Display Level="None" AcceptEULA="TRUE" /></Configuration>')
    EndIf

    $hFile = FileOpen($g_sRunConfig, BitOR($FO_OVERWRITE, $FO_UTF8_NOBOM))
    If $hFile = -1 Then Return False
    FileWrite($hFile, $sXml)
    FileClose($hFile)
    Return True
EndFunc

Func _GetOffice16Dir()
    Local $aRoots[2] = ["HKLM64", "HKLM"]
    For $iR = 0 To UBound($aRoots) - 1
        Local $sRoot = RegRead($aRoots[$iR] & "\SOFTWARE\Microsoft\Office\ClickToRun\Configuration", "InstallationPath")
        If Not @error And $sRoot <> "" Then
            If StringRight($sRoot, 1) = "\" Then $sRoot = StringTrimRight($sRoot, 1)
            If FileExists($sRoot & "\root\Office16\WINWORD.EXE") Then Return $sRoot & "\root\Office16"
            If FileExists($sRoot & "\Office16\WINWORD.EXE") Then Return $sRoot & "\Office16"
        EndIf
    Next

    Local $aCandidates[4] = [ _
        @ProgramFilesDir & "\Microsoft Office\root\Office16", _
        @ProgramFilesDir & "\Microsoft Office\Office16", _
        @ProgramFilesDir & " (x86)\Microsoft Office\root\Office16", _
        @ProgramFilesDir & " (x86)\Microsoft Office\Office16" _
    ]

    For $iC = 0 To UBound($aCandidates) - 1
        If FileExists($aCandidates[$iC] & "\WINWORD.EXE") Or FileExists($aCandidates[$iC] & "\EXCEL.EXE") Then
            Return $aCandidates[$iC]
        EndIf
    Next

    Return ""
EndFunc

Func _IsOfficeInstalled()
    Return (_GetOffice16Dir() <> "")
EndFunc

Func _WaitForOffice($iTimeoutSeconds)
    Local $hTimer = TimerInit()
    While TimerDiff($hTimer) < $iTimeoutSeconds * 1000
        If _IsOfficeInstalled() Then Return True
        Sleep(2000)
    WEnd
    Return False
EndFunc

Func _CreateDesktopShortcuts()
    If Not $g_bShortcut Then Return

    Local $sOffice16 = _GetOffice16Dir()
    If $sOffice16 = "" Or Not FileExists($sOffice16) Then Return

    Local $aApps[7][2]
    $aApps[0][0] = "WINWORD.EXE"
    $aApps[0][1] = "Microsoft Word"
    $aApps[1][0] = "EXCEL.EXE"
    $aApps[1][1] = "Microsoft Excel"
    $aApps[2][0] = "POWERPNT.EXE"
    $aApps[2][1] = "Microsoft PowerPoint"
    $aApps[3][0] = "OUTLOOK.EXE"
    $aApps[3][1] = "Microsoft Outlook"
    $aApps[4][0] = "ONENOTE.EXE"
    $aApps[4][1] = "Microsoft OneNote"
    $aApps[5][0] = "MSACCESS.EXE"
    $aApps[5][1] = "Microsoft Access"
    $aApps[6][0] = "MSPUB.EXE"
    $aApps[6][1] = "Microsoft Publisher"

    For $i = 0 To UBound($aApps) - 1
        Local $sExe = $sOffice16 & "\" & $aApps[$i][0]
        If Not FileExists($sExe) Then ContinueLoop
        Local $sLink = "C:\Users\Public\Desktop\" & $aApps[$i][1] & ".lnk"
        If Not FileExists($sLink) Then
            FileCreateShortcut($sExe, $sLink, $sOffice16, "", $aApps[$i][1], $sExe, "", 0, @SW_SHOW)
        EndIf
    Next
EndFunc
