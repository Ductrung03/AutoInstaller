;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; File:     apps/MicrosoftOffice/install.au3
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

; Office 2024 installer (ODT-based).
;
; Detection: dynamically resolves Office root from ClickToRun registry configuration
; and verifies presence of core Office executables across 64-bit and 32-bit install paths.

appInit("MicrosoftOffice", "office2024.exe")
Global Const $g_sXmlPath   = @ScriptDir & "\full_en.xml"


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Main Installation Execution
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

If Not FileExists($g_sSetupPath) Then
    _Log("ERROR: Setup file not found: " & $g_sSetupPath)
    Exit 20
EndIf

If Not FileExists($g_sXmlPath) Then
    _Log("ERROR: Configuration XML not found: " & $g_sXmlPath)
    Exit 20
EndIf

_Log("INFO: Checking if Office 2024 is already installed...")
If _IsOffice2024Installed() Then
    _Log("INFO: Office 2024 is already installed. Exiting with code 10.")
    _CreateDesktopShortcuts()
    Exit 10
EndIf

_Log("INFO: Starting Office 2024 installation via ODT...")
Local $sCmd = '"' & _ResolveOdtSetup() & '" /configure "' & $g_sXmlPath & '"'
Local $iExitCode = RunWait($sCmd, @ScriptDir, @SW_HIDE)
_Log("INFO: Installer finished with exit code: " & $iExitCode)
If @error Then
    _Log("ERROR: RunWait failed with AutoIt error: " & @error)
    Exit 21
EndIf

If $iExitCode <> 0 Then
    _Log("ERROR: Installer returned non-zero exit code: " & $iExitCode)
    Exit $iExitCode
EndIf

_Log("INFO: Waiting for app to be fully registered...")
If _WaitForOffice2024(60) Then
    _Log("INFO: Installation confirmed. Exiting with code 0.")
    _CreateDesktopShortcuts()
    Exit 0
EndIf
_Log("ERROR: ODT finished but Office 2024 was not detected within 60 seconds.")
Exit 22

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Helper Functions
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

; The Office Deployment Tool is downloaded as a self-extracting package: unpack its setup.exe when
; the file is that package (it advertises "/extract:path"), otherwise use the file as it is
Func _ResolveOdtSetup()
    Local $hFile = FileOpen($g_sSetupPath, BitOR($FO_READ, $FO_BINARY))
    If $hFile = -1 Then Return $g_sSetupPath
    Local $sText = BinaryToString(FileRead($hFile), 2)
    FileClose($hFile)
    If Not StringInStr($sText, "/extract:path", 1) Then Return $g_sSetupPath

    Local $sDir = @TempDir & "\AutoInstaller-ODT"
    DirCreate($sDir)
    RunWait('"' & $g_sSetupPath & '" /quiet /extract:"' & $sDir & '"', @ScriptDir, @SW_HIDE)
    If FileExists($sDir & "\setup.exe") Then
        _Log("INFO: Extracted the Office Deployment Tool to " & $sDir)
        Return $sDir & "\setup.exe"
    EndIf
    _Log("WARN: Could not extract setup.exe from the Office Deployment Tool package.")
    Return $g_sSetupPath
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

Func _IsOffice2024Installed()
    Local $sOffice16 = _GetOffice16Dir()
    If $sOffice16 <> "" Then Return True

    Local $aRoots[2] = ["HKLM64", "HKLM"]
    For $iR = 0 To UBound($aRoots) - 1
        Local $sIds = RegRead($aRoots[$iR] & "\SOFTWARE\Microsoft\Office\ClickToRun\Configuration", "ProductReleaseIds")
        If Not @error And (StringInStr($sIds, "2024") > 0 Or StringInStr($sIds, "ProPlus") > 0) Then Return True
    Next

    Return False
EndFunc

Func _WaitForOffice2024($iTimeoutSeconds)
    Local $hTimer = TimerInit()
    While TimerDiff($hTimer) < $iTimeoutSeconds * 1000
        If _IsOffice2024Installed() Then Return True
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
