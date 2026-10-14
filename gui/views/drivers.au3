;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; File:     gui/views/drivers.au3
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

; Modules
#include "../modules/i18n.au3"
#include "../modules/theme.au3"
#include "../modules/ini.au3"
#include "../modules/scroll.au3"

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Views/Drivers
;
; run.exe installs drivers after the applications and the Windows configuration: SDIO when it is
; found in drivers\sdio, Windows Update otherwise. This view only switches the step on or off.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

Global $hViewDrivers = 0
Global $idViewDriversTitle = 0
Global $hViewDriversGroup = 0
Global $idViewDriversEnableCkbx = 0
Global $idViewDriversSdioLbl = 0
Global $idViewDriversNoteLbl = 0

Func viewDriversCreate($hViewport, $iW, $iH)
    #forceref $iW, $iH
    Local $iContentW = scrollGetContentWidth($iP)
    Local $iContentH = $iH
    If $iContentH < 360 Then $iContentH = 360

    $hViewDrivers = scrollCreateCanvas($hViewport, $iContentH)
    GUISwitch($hViewDrivers)

    Local $iRowH = $iLblH + $iP * 2
    Local $iInnerW = $iContentW - $iP * 6

    Local $iX = $iP
    Local $iY = $iP
    $idViewDriversTitle = GUICtrlCreateLabel("", $iX, $iY, $iContentW, $iLblH * 2)
    GUICtrlSetFont(-1, $iHeader, 800)

    $iY += $iLblH * 2 + $iP
    $hViewDriversGroup = GUICtrlCreateGroup("", $iX, $iY, $iContentW, $iRowH * 2 + $iLblH * 6 + $iP * 3)

    $iX = $iP * 3
    Local $iItemY = $iY + $iP * 3
    $idViewDriversEnableCkbx = GUICtrlCreateCheckbox("", $iX, $iItemY, $iInnerW, $iLblH)

    $iItemY += $iRowH
    $idViewDriversSdioLbl = GUICtrlCreateLabel("", $iX, $iItemY, $iInnerW, $iLblH * 2)

    $iItemY += $iLblH * 2 + $iP
    $idViewDriversNoteLbl = GUICtrlCreateLabel("", $iX, $iItemY, $iInnerW, $iLblH * 4)
    GUICtrlCreateGroup("", -99, -99, -99, -99)

    viewDriversLoad()
    viewDriversApplyLang()
    viewDriversApplyTheme()
    Return $hViewDrivers
EndFunc

; Path of the SDIO executable shipped in drivers\sdio, "" when there is none
Func driversFindSdio()
    Local $hFind = FileFindFirstFile(@ScriptDir & "\drivers\sdio\SDIO*.exe")
    If $hFind = -1 Then Return ""
    Local $sName = FileFindNextFile($hFind)
    FileClose($hFind)
    Return @ScriptDir & "\drivers\sdio\" & $sName
EndFunc

Func viewDriversLoad()
    GUICtrlSetState($idViewDriversEnableCkbx, iniReadBool($rRunConfigPath, "Run", "drivers", True) ? $GUI_CHECKED : $GUI_UNCHECKED)
    viewDriversRefreshSdio()
EndFunc

Func viewDriversRefreshSdio()
    Local $sSdio = driversFindSdio()
    If $sSdio <> "" Then
        GUICtrlSetData($idViewDriversSdioLbl, i18nGet("drivers.sdio.found", "Snappy Driver Installer Origin found: ") & StringTrimLeft($sSdio, StringInStr($sSdio, "\", 0, -1)))
    Else
        GUICtrlSetData($idViewDriversSdioLbl, i18nGet("drivers.sdio.missing", "Snappy Driver Installer Origin (SDIO) not found in drivers\sdio: Windows Update will be used."))
    EndIf
EndFunc

Func viewDriversSave()
    iniWriteBool($rRunConfigPath, "Run", "drivers", GUICtrlRead($idViewDriversEnableCkbx) = $GUI_CHECKED)
    Return True
EndFunc

Func viewDriversApplyLang()
    GUICtrlSetData($idViewDriversTitle, i18nGet("drivers.title", "Customize Driver Installation"))
    GUICtrlSetData($hViewDriversGroup, i18nGet("drivers.group.title", "Driver Installation"))
    GUICtrlSetData($idViewDriversEnableCkbx, i18nGet("drivers.enable.label", "Install drivers after Windows setup"))
    GUICtrlSetTip($idViewDriversEnableCkbx, i18nGet("drivers.enable.tip", "Run the driver step of run.exe on the installed PC"))
    GUICtrlSetData($idViewDriversNoteLbl, i18nGet("drivers.note", "Needs an Internet connection. Drivers are installed with SDIO when it is present, otherwise through Windows Update. The PC may restart; the step then resumes by itself."))
    viewDriversRefreshSdio()
    If $g_hCurrentView = $hViewDrivers Then viewDriversToolBar()
EndFunc

Func viewDriversToolBar()
    appToolBarSet(0, i18nGet("reset.btn.title", "Reset"), i18nGet("reset.btn.tip", "Reset all values in this view to defaults"))
    appToolBarSet($iToolBarBtnCol - 2, i18nGet("save.btn.title", "Save"), i18nGet("drivers.toolbar.save.tip", "Save the driver step setting to config.ini"))
    appToolBarSet($iToolBarBtnCol - 1, i18nGet("cancel.btn.title", "Cancel"), i18nGet("cancel.btn.tip", "Discard changes and reload saved configuration"))
EndFunc

Func viewDriversApplyTheme()
    GUISetBkColor(themeColor("main.view.bg"), $hViewDrivers)

    Local $aLabels[4] = [$idViewDriversTitle, $idViewDriversEnableCkbx, $idViewDriversSdioLbl, $idViewDriversNoteLbl]
    For $i = 0 To UBound($aLabels) - 1
        GUICtrlSetColor($aLabels[$i], themeColor($i = 0 ? "text.primary" : "text.secondary"))
        GUICtrlSetBkColor($aLabels[$i], themeColor("main.view.bg"))
    Next
EndFunc

Func viewDriversHandleEvent($idMsg)
    Switch $idMsg
        Case $a_idToolBarBtn[0]
            GUICtrlSetState($idViewDriversEnableCkbx, $GUI_CHECKED)
            appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("status.cleared", "Reset to default values"))

        Case $a_idToolBarBtn[$iToolBarBtnCol - 2]
            If viewDriversSave() Then
                appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("status.saved", "Saved"))
            Else
                appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("status.error", "Error"))
            EndIf

        Case $a_idToolBarBtn[$iToolBarBtnCol - 1]
            viewDriversLoad()
            appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("status.ready", "Ready"))
    EndSwitch
EndFunc
