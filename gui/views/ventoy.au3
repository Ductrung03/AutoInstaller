;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; File:     gui/views/ventoy.au3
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

; Modules
#include "../modules/i18n.au3"
#include "../modules/theme.au3"
#include "../modules/scroll.au3"

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Views/Ventoy
;
; The Ventoy menu (names, tips, theme, automatic unattend selection) is described by
; tools\Ventoy\AutoInstaller\ventoy.json; the Extract view copies it to the USB drive.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

Global Const $rVentoyDir = @ScriptDir & "\tools\Ventoy\AutoInstaller"

Global $hViewVentoy = 0
Global $idViewVentoyTitle = 0
Global $hViewVentoyGroup = 0
Global $idViewVentoyInfoLbl = 0
Global $idViewVentoyJsonBtn = 0, $idViewVentoyThemeBtn = 0, $idViewVentoyUnattendBtn = 0

Func viewVentoyCreate($hViewport, $iW, $iH)
    #forceref $iW, $iH
    Local $iContentW = scrollGetContentWidth($iP)
    Local $iRowH = $iLblH + $iP * 2

    Local $iGroupH = $iLblH * 10 + $iRowH + $iP * 3
    Local $iCanvasH = $iH
    If $iCanvasH < $iLblH * 2 + $iP * 3 + $iGroupH Then $iCanvasH = $iLblH * 2 + $iP * 3 + $iGroupH

    $hViewVentoy = scrollCreateCanvas($hViewport, $iCanvasH)
    GUISwitch($hViewVentoy)

    Local $iX = $iP
    Local $iY = $iP
    $idViewVentoyTitle = GUICtrlCreateLabel("", $iX, $iY, $iContentW, $iLblH * 2)
    GUICtrlSetFont(-1, $iHeader, 800)

    $iY += $iLblH * 2 + $iP
    $hViewVentoyGroup = GUICtrlCreateGroup("", $iX, $iY, $iContentW, $iGroupH)

    Local $iInnerX = $iP * 3
    Local $iInnerW = $iContentW - $iP * 6
    Local $iItemY = $iY + $iP * 3
    $idViewVentoyInfoLbl = GUICtrlCreateLabel("", $iInnerX, $iItemY, $iInnerW, $iLblH * 10)

    $iItemY += $iLblH * 10 + $iP
    Local $iBtnW = ($iInnerW - $iP * 2) / 3
    $idViewVentoyJsonBtn = GUICtrlCreateButton("", $iInnerX, $iItemY, $iBtnW, $iBtnH)
    $idViewVentoyThemeBtn = GUICtrlCreateButton("", $iInnerX + $iBtnW + $iP, $iItemY, $iBtnW, $iBtnH)
    $idViewVentoyUnattendBtn = GUICtrlCreateButton("", $iInnerX + ($iBtnW + $iP) * 2, $iItemY, $iBtnW, $iBtnH)
    GUICtrlCreateGroup("", -99, -99, -99, -99)

    scrollSetContentHeight($hViewVentoy, $iY + $iGroupH + $iP * 2)

    viewVentoyApplyLang()
    viewVentoyApplyTheme()
    Return $hViewVentoy
EndFunc

Func viewVentoyApplyLang()
    GUICtrlSetData($idViewVentoyTitle, i18nGet("ventoy.title", "Customize Ventoy"))
    GUICtrlSetData($hViewVentoyGroup, i18nGet("ventoy.group.title", "Boot menu of the USB drive"))
    GUICtrlSetData($idViewVentoyInfoLbl, i18nGet("ventoy.info.line1", "Install Ventoy on the USB drive first (Ventoy2Disk.exe), then use the Extract view.") & @CRLF & @CRLF & _
        i18nGet("ventoy.info.line2", "Expected on the USB drive:") & @CRLF & _
        i18nGet("ventoy.info.line3", "  \Windows\Windows11\w11.iso    the Windows 11 ISO listed in the menu") & @CRLF & _
        i18nGet("ventoy.info.line4", "  \AutoInstaller.xml    unattend template, chosen automatically after 10 seconds") & @CRLF & _
        i18nGet("ventoy.info.line5", "  \Manual.xml    unattend template where you choose the disk yourself") & @CRLF & _
        i18nGet("ventoy.info.line6", "  \AutoInstaller\    run.exe with the application, driver and configuration files"))
    GUICtrlSetData($idViewVentoyJsonBtn, i18nGet("ventoy.json.btn", "Open ventoy.json"))
    GUICtrlSetTip($idViewVentoyJsonBtn, i18nGet("ventoy.json.tip", "Menu names, tips, theme and automatic unattend selection"))
    GUICtrlSetData($idViewVentoyThemeBtn, i18nGet("ventoy.theme.btn", "Open theme folder"))
    GUICtrlSetTip($idViewVentoyThemeBtn, i18nGet("ventoy.theme.tip", "Boot menu theme files for each screen resolution"))
    GUICtrlSetData($idViewVentoyUnattendBtn, i18nGet("ventoy.unattend.btn", "Open unattend folder"))
    GUICtrlSetTip($idViewVentoyUnattendBtn, i18nGet("ventoy.unattend.tip", "AutoInstaller.xml and Manual.xml, written by the Unattend view"))
EndFunc

Func viewVentoyToolBar()

EndFunc

Func viewVentoyApplyTheme()
    GUISetBkColor(themeColor("main.view.bg"), $hViewVentoy)

    GUICtrlSetColor($idViewVentoyTitle, themeColor("text.primary"))
    GUICtrlSetBkColor($idViewVentoyTitle, themeColor("main.view.bg"))
    GUICtrlSetColor($idViewVentoyInfoLbl, themeColor("text.secondary"))
    GUICtrlSetBkColor($idViewVentoyInfoLbl, themeColor("main.view.bg"))
EndFunc

Func viewVentoyHandleEvent($idMsg)
    Switch $idMsg
        Case $idViewVentoyJsonBtn
            ShellExecute($rVentoyDir & "\ventoy.json")

        Case $idViewVentoyThemeBtn
            ShellExecute($rVentoyDir & "\theme")

        Case $idViewVentoyUnattendBtn
            ShellExecute(@ScriptDir & "\unattend")
    EndSwitch
EndFunc
