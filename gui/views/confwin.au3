;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; File:     gui/views/confwin.au3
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
#include <EditConstants.au3>
#include <GuiListView.au3>

; Modules
#include "../modules/i18n.au3"
#include "../modules/theme.au3"
#include "../modules/ini.au3"
#include "../modules/scroll.au3"

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Views/Confwin
;
; Edits confwin/config.ini, the options of confwin/configure-windows.ps1. Each option is documented by
; comments in that file ("# 3. Description" and "# Options: a | b"); they become the description
; and the choices shown here.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

Global Const $rConfwinIni = @ScriptDir & "\confwin\config.ini"

Global $hViewConfwin = 0
Global $idViewConfwinTitle = 0
Global $hViewConfwinGroup = 0
Global $idViewConfwinEnableCkbx = 0
Global $idViewConfwinTable = 0, $hViewConfwinTable = 0
Global $idViewConfwinDescLbl = 0
Global $idViewConfwinValueLbl = 0
Global $idViewConfwinValueCmb = 0, $idViewConfwinValueInput = 0
Global $idViewConfwinApplyBtn = 0

Global $g_aViewConfwinRows = 0     ; current values (iniLoadOptions layout)
Global $g_aViewConfwinSaved = 0    ; values as loaded from the file, to find what changed
Global $g_iViewConfwinSelected = -1

Func viewConfwinCreate($hViewport, $iW, $iH)
    #forceref $iW, $iH
    Local $iContentW = scrollGetContentWidth($iP)
    Local $iRowH = $iLblH + $iP * 2
    Local $iPx = $iLblH * 20 / 100
    Local $iTableRows = 8

    Local $iGroupH = $iRowH * ($iTableRows + 4) + $iLblH * 3 + $iP * 3
    Local $iTotalH = $iLblH * 2 + $iP * 3 + $iGroupH
    Local $iCanvasH = $iH
    If $iCanvasH < $iTotalH Then $iCanvasH = $iTotalH

    $hViewConfwin = scrollCreateCanvas($hViewport, $iCanvasH)
    GUISwitch($hViewConfwin)

    Local $iX = $iP
    Local $iY = $iP
    $idViewConfwinTitle = GUICtrlCreateLabel("", $iX, $iY, $iContentW, $iLblH * 2)
    GUICtrlSetFont(-1, $iHeader, 800)

    $iY += $iLblH * 2 + $iP
    $hViewConfwinGroup = GUICtrlCreateGroup("", $iX, $iY, $iContentW, $iGroupH)

    Local $iInnerX = $iP * 3
    Local $iInnerW = $iContentW - $iP * 4
    Local $iItemY = $iY + $iP * 3
    $idViewConfwinEnableCkbx = GUICtrlCreateCheckbox("", $iInnerX, $iItemY, $iInnerW, $iLblH)

    $iItemY += $iRowH
    Local $iTableH = $iRowH * $iTableRows
    $idViewConfwinTable = GUICtrlCreateListView("", $iInnerX, $iItemY, $iInnerW, $iTableH, _
        BitOR($LVS_REPORT, $LVS_SHOWSELALWAYS, $WS_BORDER), _
        BitOR($LVS_EX_FULLROWSELECT, $LVS_EX_GRIDLINES, $LVS_EX_DOUBLEBUFFER))
    $hViewConfwinTable = GUICtrlGetHandle($idViewConfwinTable)
    Local $iCol0W = Int($iInnerW * 18 / 100)
    Local $iCol1W = Int($iInnerW * 34 / 100)
    _GUICtrlListView_InsertColumn($idViewConfwinTable, 0, "", $iCol0W)
    _GUICtrlListView_InsertColumn($idViewConfwinTable, 1, "", $iCol1W)
    _GUICtrlListView_InsertColumn($idViewConfwinTable, 2, "", $iInnerW - $iCol0W - $iCol1W - $iPx * 4)

    $iItemY += $iTableH + $iP
    $idViewConfwinDescLbl = GUICtrlCreateLabel("", $iInnerX, $iItemY, $iInnerW, $iLblH * 3)

    $iItemY += $iLblH * 3 + $iP
    Local $iLblW = 90
    Local $iBtnW = 100
    $idViewConfwinValueLbl = GUICtrlCreateLabel("", $iInnerX, $iItemY + $iPx, $iLblW, $iLblH)
    Local $iInputX = $iInnerX + $iLblW
    Local $iInputW = $iInnerW - $iLblW - $iBtnW - $iP
    $idViewConfwinValueCmb = GUICtrlCreateCombo("", $iInputX, $iItemY, $iInputW, $iBtnH, $CBS_DROPDOWNLIST)
    $idViewConfwinValueInput = GUICtrlCreateInput("", $iInputX, $iItemY, $iInputW, $iBtnH)
    $idViewConfwinApplyBtn = GUICtrlCreateButton("", $iInnerX + $iInnerW - $iBtnW, $iItemY - $iPx, $iBtnW, $iBtnH)
    GUICtrlCreateGroup("", -99, -99, -99, -99)

    scrollSetContentHeight($hViewConfwin, $iY + $iGroupH + $iP * 2)

    viewConfwinLoad()
    viewConfwinApplyLang()
    viewConfwinApplyTheme()
    Return $hViewConfwin
EndFunc

; Read the enable switch and the options from disk
Func viewConfwinLoad()
    GUICtrlSetState($idViewConfwinEnableCkbx, iniReadBool($rRunConfigPath, "Run", "confwin", True) ? $GUI_CHECKED : $GUI_UNCHECKED)

    _GUICtrlListView_DeleteAllItems($hViewConfwinTable)
    $g_aViewConfwinRows = iniLoadOptions($rConfwinIni)
    $g_aViewConfwinSaved = $g_aViewConfwinRows
    $g_iViewConfwinSelected = -1
    If Not IsArray($g_aViewConfwinRows) Then
        _viewConfwinShowEditor(-1)
        Return False
    EndIf

    For $i = 0 To UBound($g_aViewConfwinRows) - 1
        Local $iItem = _GUICtrlListView_AddItem($hViewConfwinTable, $g_aViewConfwinRows[$i][$INI_SECTION])
        _GUICtrlListView_AddSubItem($hViewConfwinTable, $iItem, $g_aViewConfwinRows[$i][$INI_KEY], 1)
        _GUICtrlListView_AddSubItem($hViewConfwinTable, $iItem, $g_aViewConfwinRows[$i][$INI_VALUE], 2)
    Next
    _GUICtrlListView_SetItemSelected($hViewConfwinTable, 0, True, True)
    viewConfwinOnSelect(0)
    Return True
EndFunc

; Show the combo (known choices) or the free input for row $iIdx; -1 clears both
Func _viewConfwinShowEditor($iIdx)
    Local $sChoices = ($iIdx >= 0) ? $g_aViewConfwinRows[$iIdx][$INI_CHOICES] : ""
    Local $sValue = ($iIdx >= 0) ? $g_aViewConfwinRows[$iIdx][$INI_VALUE] : ""
    Local $bCombo = ($sChoices <> "" And StringInStr($sChoices, "|") > 0)

    GUICtrlSetState($idViewConfwinValueCmb, $bCombo ? $GUI_SHOW : $GUI_HIDE)
    GUICtrlSetState($idViewConfwinValueInput, $bCombo ? $GUI_HIDE : $GUI_SHOW)
    GUICtrlSetState($idViewConfwinValueCmb, ($iIdx >= 0) ? $GUI_ENABLE : $GUI_DISABLE)
    GUICtrlSetState($idViewConfwinValueInput, ($iIdx >= 0) ? $GUI_ENABLE : $GUI_DISABLE)
    GUICtrlSetState($idViewConfwinApplyBtn, ($iIdx >= 0) ? $GUI_ENABLE : $GUI_DISABLE)

    If $bCombo Then
        ; A value that is not one of the documented choices stays selectable
        If Not StringInStr("|" & $sChoices & "|", "|" & $sValue & "|") Then $sChoices &= "|" & $sValue
        GUICtrlSetData($idViewConfwinValueCmb, "|" & $sChoices, $sValue)
    Else
        GUICtrlSetData($idViewConfwinValueInput, $sValue)
    EndIf
EndFunc

Func viewConfwinOnSelect($iIdx = -1)
    If $iIdx < 0 Then
        Local $sSel = _GUICtrlListView_GetSelectedIndices($hViewConfwinTable)
        If $sSel = "" Then Return
        $iIdx = Number($sSel)
    EndIf
    If Not IsArray($g_aViewConfwinRows) Or $iIdx < 0 Or $iIdx >= UBound($g_aViewConfwinRows) Then Return

    $g_iViewConfwinSelected = $iIdx
    GUICtrlSetData($idViewConfwinDescLbl, $g_aViewConfwinRows[$iIdx][$INI_DESC] & ($g_aViewConfwinRows[$iIdx][$INI_CHOICES] <> "" ? @CRLF & i18nGet("confwin.choices.label", "Options: ") & StringReplace($g_aViewConfwinRows[$iIdx][$INI_CHOICES], "|", " | ") : ""))
    _viewConfwinShowEditor($iIdx)
EndFunc

; Put the edited value into the selected row (written to disk by Save)
Func viewConfwinApply()
    Local $iIdx = $g_iViewConfwinSelected
    If Not IsArray($g_aViewConfwinRows) Or $iIdx < 0 Then Return False

    Local $bCombo = (BitAND(GUICtrlGetState($idViewConfwinValueCmb), $GUI_HIDE) = 0)
    Local $sValue = StringStripWS(GUICtrlRead($bCombo ? $idViewConfwinValueCmb : $idViewConfwinValueInput), 3)
    $g_aViewConfwinRows[$iIdx][$INI_VALUE] = $sValue
    _GUICtrlListView_SetItemText($hViewConfwinTable, $iIdx, $sValue, 2)
    Return True
EndFunc

Func viewConfwinSave()
    iniWriteBool($rRunConfigPath, "Run", "confwin", GUICtrlRead($idViewConfwinEnableCkbx) = $GUI_CHECKED)
    If Not IsArray($g_aViewConfwinRows) Then Return True

    For $i = 0 To UBound($g_aViewConfwinRows) - 1
        If $g_aViewConfwinRows[$i][$INI_VALUE] = $g_aViewConfwinSaved[$i][$INI_VALUE] Then ContinueLoop
        If Not iniSetValue($rConfwinIni, $g_aViewConfwinRows[$i][$INI_SECTION], $g_aViewConfwinRows[$i][$INI_KEY], $g_aViewConfwinRows[$i][$INI_VALUE]) Then Return False
    Next
    $g_aViewConfwinSaved = $g_aViewConfwinRows
    Return True
EndFunc

Func viewConfwinApplyLang()
    GUICtrlSetData($idViewConfwinTitle, i18nGet("confwin.title", "Customize Windows Settings"))
    GUICtrlSetData($hViewConfwinGroup, i18nGet("confwin.group.title", "Windows Configuration"))
    GUICtrlSetData($idViewConfwinEnableCkbx, i18nGet("confwin.enable.label", "Configure Windows after setup"))
    GUICtrlSetTip($idViewConfwinEnableCkbx, i18nGet("confwin.enable.tip", "Run the Windows configuration step of run.exe on the installed PC"))
    _GUICtrlListView_SetColumn($hViewConfwinTable, 0, i18nGet("confwin.col.section", "Section"))
    _GUICtrlListView_SetColumn($hViewConfwinTable, 1, i18nGet("confwin.col.option", "Option"))
    _GUICtrlListView_SetColumn($hViewConfwinTable, 2, i18nGet("confwin.col.value", "Value"))
    GUICtrlSetTip($idViewConfwinTable, i18nGet("confwin.tbl.tip", "Select an option to read what it does and change its value"))
    GUICtrlSetData($idViewConfwinValueLbl, i18nGet("confwin.value.label", "Value: "))
    GUICtrlSetData($idViewConfwinApplyBtn, i18nGet("confwin.apply.btn", "Set value"))
    GUICtrlSetTip($idViewConfwinApplyBtn, i18nGet("confwin.apply.tip", "Use this value for the selected option (written to config.ini by Save)"))
    If $g_iViewConfwinSelected >= 0 Then viewConfwinOnSelect($g_iViewConfwinSelected)
    If $g_hCurrentView = $hViewConfwin Then viewConfwinToolBar()
EndFunc

Func viewConfwinToolBar()
    appToolBarSet(0, i18nGet("open.btn.title", "Open"), i18nGet("confwin.toolbar.open.tip", "Open confwin\config.ini in the text editor"))
    appToolBarSet($iToolBarBtnCol - 2, i18nGet("save.btn.title", "Save"), i18nGet("confwin.toolbar.save.tip", "Save the changes to confwin\config.ini"))
    appToolBarSet($iToolBarBtnCol - 1, i18nGet("cancel.btn.title", "Cancel"), i18nGet("cancel.btn.tip", "Discard changes and reload saved configuration"))
EndFunc

Func viewConfwinApplyTheme()
    GUISetBkColor(themeColor("main.view.bg"), $hViewConfwin)

    Local $aLabels[5] = [$idViewConfwinTitle, $idViewConfwinEnableCkbx, $idViewConfwinDescLbl, $idViewConfwinValueLbl, $idViewConfwinValueInput]
    For $i = 0 To UBound($aLabels) - 1
        GUICtrlSetColor($aLabels[$i], themeColor($i = 0 ? "text.primary" : "text.secondary"))
        GUICtrlSetBkColor($aLabels[$i], themeColor("main.view.bg"))
    Next
    _GUICtrlListView_SetTextColor($idViewConfwinTable, themeColor("text.primary"))
    _GUICtrlListView_SetTextBkColor($idViewConfwinTable, themeColor("main.view.bg"))
    _GUICtrlListView_SetBkColor($idViewConfwinTable, themeColor("main.view.bg"))
EndFunc

Func viewConfwinHandleEvent($idMsg)
    Switch $idMsg
        Case $idViewConfwinTable
            viewConfwinOnSelect()

        Case $idViewConfwinApplyBtn
            If viewConfwinApply() Then appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("status.unsaved", "Unsaved"))

        Case $a_idToolBarBtn[0]
            ShellExecute($rConfwinIni)
            appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("confwin.status.opened", "Opened config.ini in the text editor"))

        Case $a_idToolBarBtn[$iToolBarBtnCol - 2]
            ; The edit controls hold a pending value for the selected row: take it before saving
            viewConfwinApply()
            If viewConfwinSave() Then
                appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("status.saved", "Saved"))
            Else
                appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("status.error", "Error"))
            EndIf

        Case $a_idToolBarBtn[$iToolBarBtnCol - 1]
            viewConfwinLoad()
            appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("status.ready", "Ready"))
    EndSwitch
EndFunc
