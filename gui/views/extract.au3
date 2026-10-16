;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; File:     gui/views/extract.au3
; Author:   1172005thinh
; Repo:     github.com/1172005thinh/AutoInstaller
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Includes
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

#include-once

; Libraries
#include <GUIConstantsEx.au3>
#include <WindowsConstants.au3>
#include <MsgBoxConstants.au3>
#include <ComboConstants.au3>
#include <AutoItConstants.au3>

; Modules
#include "../modules/i18n.au3"
#include "../modules/theme.au3"
#include "../modules/scroll.au3"

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Views/Extract
;
; Copies AutoInstaller to a Ventoy USB drive with tools\Ventoy\extract.ps1 (which compiles the programs
; first and refuses any drive that is not a removable USB disk). Its output goes to the log panel.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

Global $hViewExtract = 0
Global $idViewExtractTitle = 0
Global $hViewExtractGroup = 0
Global $idViewExtractDriveLbl = 0, $idViewExtractDriveCmb = 0, $idViewExtractRefreshBtn = 0
Global $idViewExtractDryCkbx = 0, $idViewExtractNoBuildCkbx = 0
Global $idViewExtractRunBtn = 0, $idViewExtractOpenBtn = 0
Global $idViewExtractIsoBtn = 0, $idViewExtractIsoLbl = 0
Global $idViewExtractNoteLbl = 0

Func viewExtractCreate($hViewport, $iW, $iH)
    #forceref $iW, $iH
    Local $iContentW = scrollGetContentWidth($iP)
    Local $iRowH = $iLblH + $iP * 2
    Local $iPx = $iLblH * 20 / 100

    Local $iGroupH = $iRowH * 6 + $iLblH * 4 + $iP * 3
    Local $iCanvasH = $iH
    If $iCanvasH < $iLblH * 2 + $iP * 3 + $iGroupH Then $iCanvasH = $iLblH * 2 + $iP * 3 + $iGroupH

    $hViewExtract = scrollCreateCanvas($hViewport, $iCanvasH)
    GUISwitch($hViewExtract)

    Local $iX = $iP
    Local $iY = $iP
    $idViewExtractTitle = GUICtrlCreateLabel("", $iX, $iY, $iContentW, $iLblH * 2)
    GUICtrlSetFont(-1, $iHeader, 700, 0, $UI_FONT)

    $iY += $iLblH * 2 + $iP
    $hViewExtractGroup = uiCard("", $iX, $iY, $iContentW, $iGroupH)

    Local $iInnerX = $iP * 3
    Local $iInnerW = $iContentW - $iP * 6
    Local $iLblW = 130
    Local $iBtnW = 110
    Local $iItemY = $iY + $iP * 3

    $idViewExtractDriveLbl = GUICtrlCreateLabel("", $iInnerX, $iItemY + $iPx, $iLblW, $iLblH)
    $idViewExtractDriveCmb = GUICtrlCreateCombo("", $iInnerX + $iLblW, $iItemY, $iInnerW - $iLblW - $iBtnW - $iP, $iBtnH, $CBS_DROPDOWNLIST)
    $idViewExtractRefreshBtn = uiButton("", $iInnerX + $iInnerW - $iBtnW, $iItemY - $iPx, $iBtnW, $iBtnH)

    $iItemY += $iRowH
    $idViewExtractDryCkbx = GUICtrlCreateCheckbox("", $iInnerX, $iItemY, $iInnerW, $iLblH)
    $iItemY += $iRowH
    $idViewExtractNoBuildCkbx = GUICtrlCreateCheckbox("", $iInnerX, $iItemY, $iInnerW, $iLblH)

    $iItemY += $iRowH
    $idViewExtractRunBtn = uiButton("", $iInnerX, $iItemY, $iBtnW + 40, $iBtnH, $UI_BTN_PRIMARY)
    $idViewExtractIsoBtn = uiButton("", $iInnerX + $iBtnW + 40 + $iP, $iItemY, $iBtnW + 70, $iBtnH)
    $idViewExtractOpenBtn = uiButton("", $iInnerX + $iBtnW * 2 + 110 + $iP * 2, $iItemY, $iBtnW, $iBtnH)

    $iItemY += $iRowH
    $idViewExtractIsoLbl = GUICtrlCreateLabel("", $iInnerX, $iItemY, $iInnerW, $iLblH)

    $iItemY += $iRowH + $iP
    $idViewExtractNoteLbl = GUICtrlCreateLabel("", $iInnerX, $iItemY, $iInnerW, $iLblH * 4)
    uiCardEnd()

    scrollSetContentHeight($hViewExtract, $iY + $iGroupH + $iP * 2)

    viewExtractRefreshDrives()
    viewExtractApplyLang()
    viewExtractApplyTheme()
    Return $hViewExtract
EndFunc

; Removable drives as "F: Ventoy (57.7 GB)"; a Ventoy drive is preselected
Func viewExtractRefreshDrives()
    Local $sList = "", $sDefault = ""
    Local $aDrives = DriveGetDrive("REMOVABLE")
    If Not @error Then
        For $i = 1 To $aDrives[0]
            Local $sDrive = StringUpper($aDrives[$i])
            Local $sLabel = DriveGetLabel($sDrive)
            Local $sEntry = $sDrive & " " & $sLabel & " (" & Round(DriveSpaceTotal($sDrive) / 1024, 1) & " GB)"
            $sList &= ($sList = "" ? "" : "|") & $sEntry
            If $sDefault = "" Or $sLabel = "Ventoy" Then $sDefault = $sEntry
        Next
    EndIf
    GUICtrlSetData($idViewExtractDriveCmb, "|" & $sList, $sDefault)
    viewExtractRefreshIso()
    Return $sList <> ""
EndFunc

; Show whether the selected drive already holds the Windows ISO the Ventoy menu expects
Func viewExtractRefreshIso()
    Local $sDrive = viewExtractSelectedDrive()
    Local $sFound = ""
    For $iIso = 0 To 1
        Local $sVer = ($iIso = 0 ? "11" : "10")
        Local $sIso = $sDrive & "\Windows\Windows" & $sVer & "\w" & $sVer & ".iso"
        If $sDrive <> "" And FileExists($sIso) Then $sFound &= (($sFound = "") ? "" : ", ") & "Windows " & $sVer & " (" & Round(FileGetSize($sIso) / 1073741824, 1) & " GB)"
    Next
    If $sFound <> "" Then
        GUICtrlSetData($idViewExtractIsoLbl, StringReplace(i18nGet("extract.iso.found", "Windows ISO on the drive: %1"), "%1", $sFound))
    Else
        GUICtrlSetData($idViewExtractIsoLbl, i18nGet("extract.iso.missing", "Windows ISO on the drive: not found yet. Use Copy Windows ISO."))
    EndIf
EndFunc

; "F:" of the selected combo entry, "" when none
Func viewExtractSelectedDrive()
    Local $sEntry = GUICtrlRead($idViewExtractDriveCmb)
    Return (StringRegExp($sEntry, "^[A-Z]:") ? StringLeft($sEntry, 2) : "")
EndFunc

; Run extract.ps1 and stream its output into the log panel while keeping the window responsive
Func viewExtractRun()
    Local $sDrive = viewExtractSelectedDrive()
    If $sDrive = "" Then
        MsgBox(BitOR($MB_ICONWARNING, $MB_OK), i18nGet("info.dialog.title", "Information"), i18nGet("extract.msg.nodrive", "No removable drive selected. Plug the Ventoy USB drive in and press Refresh."))
        Return
    EndIf

    Local $bDry = (GUICtrlRead($idViewExtractDryCkbx) = $GUI_CHECKED)
    If Not $bDry Then
        Local $iAnswer = MsgBox(BitOR($MB_ICONQUESTION, $MB_YESNO, $MB_DEFBUTTON2), i18nGet("extract.confirm.title", "Copy to USB"), _
            StringReplace(i18nGet("extract.confirm.line1", "Copy AutoInstaller to drive %1?"), "%1", $sDrive) & @CRLF & _
            i18nGet("extract.confirm.line2", "Files with the same names are replaced; nothing else on the drive is deleted."))
        If $iAnswer <> $IDYES Then Return
    EndIf

    Local $sArgs = "-Drive " & StringLeft($sDrive, 1)
    If $bDry Then $sArgs &= " -DryRun"
    If GUICtrlRead($idViewExtractNoBuildCkbx) = $GUI_CHECKED Then $sArgs &= " -NoBuild"

    appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("extract.status.running", "Copying to USB..."))
    GUICtrlSetState($idViewExtractRunBtn, $GUI_DISABLE)
    Local $iCode = appRunPowerShell("tools\Ventoy\extract.ps1", $sArgs)
    GUICtrlSetState($idViewExtractRunBtn, $GUI_ENABLE)

    If $iCode = 0 Then
        appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("extract.status.done", "Copy finished"))
    ElseIf $iCode = -1 Then
        appLog(i18nGet("extract.status.start_failed", "Could not start the copy script"))
        appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("status.error", "Error"))
    Else
        appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("extract.status.failed", "The copy reported an error: see the log panel"))
    EndIf
EndFunc

; Pick a Windows 10 or 11 ISO and copy it to <drive>:\Windows\Windows<10|11>\w<10|11>.iso, where the Ventoy menu looks for it
Func viewExtractCopyIso()
    Local $sDrive = viewExtractSelectedDrive()
    If $sDrive = "" Then
        MsgBox(BitOR($MB_ICONWARNING, $MB_OK), i18nGet("info.dialog.title", "Information"), i18nGet("extract.msg.nodrive", "No removable drive selected. Plug the Ventoy USB drive in and press Refresh."))
        Return
    EndIf

    Local $sSource = FileOpenDialog(i18nGet("extract.iso.dialog", "Select the Windows 10 or Windows 11 ISO"), @UserProfileDir, "ISO (*.iso)", $FD_FILEMUSTEXIST)
    If @error Or $sSource = "" Then Return

    ; The Ventoy menu looks for w10.iso and w11.iso: ask which one this ISO is (the name of the file says nothing reliable)
    Local $iAsk = MsgBox(BitOR($MB_ICONQUESTION, $MB_YESNOCANCEL), i18nGet("extract.iso.title", "Windows ISO"), i18nGet("extract.iso.ask", "Is this a Windows 10 ISO? Yes = Windows 10, No = Windows 11, Cancel = stop."))
    If $iAsk = $IDCANCEL Then Return
    Local $sVer = ($iAsk = $IDYES ? "10" : "11")

    Local $sDir = $sDrive & "\Windows\Windows" & $sVer
    Local $sDest = $sDir & "\w" & $sVer & ".iso"
    If FileExists($sDest) Then
        If MsgBox(BitOR($MB_ICONQUESTION, $MB_YESNO, $MB_DEFBUTTON2), i18nGet("extract.iso.title", "Windows ISO"), StringReplace(i18nGet("extract.iso.confirm", "%1 already exists on the drive. Replace it?"), "%1", "w" & $sVer & ".iso")) <> $IDYES Then Return
    EndIf

    appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("extract.iso.running", "Copying the Windows ISO to the USB drive (several minutes)..."))
    appLog(i18nGet("extract.iso.running", "Copying the Windows ISO to the USB drive (several minutes)..."))
    GUICtrlSetState($idViewExtractIsoBtn, $GUI_DISABLE)
    Local $sQ = "'"
    Local $sPs = "New-Item -ItemType Directory -Force -Path " & $sQ & $sDir & $sQ & " | Out-Null; Copy-Item -LiteralPath " & $sQ & StringReplace($sSource, "'", "''") & $sQ & " -Destination " & $sQ & $sDest & $sQ & " -Force"
    Local $sCmd = '"' & @SystemDir & '\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -Command "' & $sPs & '"'
    Local $iCode = appRunLogged($sCmd)
    GUICtrlSetState($idViewExtractIsoBtn, $GUI_ENABLE)
    viewExtractRefreshIso()

    If $iCode = 0 And FileExists($sDest) Then
        appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("extract.iso.done", "Windows ISO copied"))
    Else
        appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("extract.iso.failed", "Copying the ISO failed: see the log panel"))
    EndIf
EndFunc

Func viewExtractApplyLang()
    GUICtrlSetData($idViewExtractTitle, i18nGet("extract.title", "Extract to USB"))
    GUICtrlSetData($hViewExtractGroup, i18nGet("extract.group.title", "Copy to a Ventoy USB drive"))
    GUICtrlSetData($idViewExtractDriveLbl, i18nGet("extract.drive.label", "USB drive: "))
    GUICtrlSetTip($idViewExtractDriveCmb, i18nGet("extract.drive.tip", "Removable drives found on this PC"))
    GUICtrlSetData($idViewExtractRefreshBtn, i18nGet("extract.refresh.btn", "Refresh"))
    GUICtrlSetData($idViewExtractDryCkbx, i18nGet("extract.dry.label", "Dry run: only list what would be copied"))
    GUICtrlSetData($idViewExtractNoBuildCkbx, i18nGet("extract.nobuild.label", "Skip compiling (use the programs already built)"))
    GUICtrlSetData($idViewExtractRunBtn, i18nGet("extract.run.btn", "Copy to USB"))
    GUICtrlSetTip($idViewExtractRunBtn, i18nGet("extract.run.tip", "Compile the programs and copy AutoInstaller, the unattend templates and the Ventoy configuration"))
    GUICtrlSetData($idViewExtractOpenBtn, i18nGet("extract.open.btn", "Open drive"))
    GUICtrlSetData($idViewExtractIsoBtn, i18nGet("extract.iso.btn", "Copy Windows ISO..."))
    GUICtrlSetTip($idViewExtractIsoBtn, i18nGet("extract.iso.tip", "Pick a Windows 10 or 11 ISO and copy it to the drive as w10.iso or w11.iso"))
    viewExtractRefreshIso()
    GUICtrlSetData($idViewExtractNoteLbl, i18nGet("extract.note", "Also copy the Windows ISOs to \Windows\Windows11\w11.iso and \Windows\Windows10\w10.iso on the USB drive. Only removable USB disks are accepted; the Ventoy menu and its automatic unattend selection are installed in \ventoy."))
EndFunc

Func viewExtractToolBar()
    appToolBarSet(0, i18nGet("refresh.btn.title", "Refresh"), i18nGet("extract.refresh.tip", "Look for USB drives again"))
EndFunc

Func viewExtractApplyTheme()
    GUISetBkColor(themeColor("main.view.bg"), $hViewExtract)

    Local $aLabels[6] = [$idViewExtractTitle, $idViewExtractDriveLbl, $idViewExtractDryCkbx, $idViewExtractNoBuildCkbx, $idViewExtractNoteLbl, $idViewExtractIsoLbl]
    For $i = 0 To UBound($aLabels) - 1
        GUICtrlSetColor($aLabels[$i], themeColor($i = 0 ? "text.primary" : "text.secondary"))
        GUICtrlSetBkColor($aLabels[$i], themeColor("main.view.bg"))
    Next
EndFunc

Func viewExtractHandleEvent($idMsg)
    Switch $idMsg
        Case $idViewExtractRefreshBtn, $a_idToolBarBtn[0]
            viewExtractRefreshDrives()
            appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("extract.status.refreshed", "USB drive list refreshed"))

        Case $idViewExtractRunBtn
            viewExtractRun()

        Case $idViewExtractIsoBtn
            viewExtractCopyIso()

        Case $idViewExtractOpenBtn
            Local $sDrive = viewExtractSelectedDrive()
            If $sDrive <> "" Then ShellExecute($sDrive & "\")
    EndSwitch
EndFunc
