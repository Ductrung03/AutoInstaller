;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; File:     gui/views/help.au3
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
; Views/Help
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

Global $hViewHelp = 0
Global $idViewHelpTitle = 0
Global $hViewHelpGroup = 0
Global $idViewHelpStepsLbl = 0

Func viewHelpCreate($hViewport, $iW, $iH)
    #forceref $iW, $iH
    Local $iContentW = scrollGetContentWidth($iP)
    Local $iGroupH = $iLblH * 22 + $iP * 3
    Local $iCanvasH = $iH
    If $iCanvasH < $iLblH * 2 + $iP * 3 + $iGroupH Then $iCanvasH = $iLblH * 2 + $iP * 3 + $iGroupH

    $hViewHelp = scrollCreateCanvas($hViewport, $iCanvasH)
    GUISwitch($hViewHelp)

    Local $iX = $iP
    Local $iY = $iP
    $idViewHelpTitle = GUICtrlCreateLabel("", $iX, $iY, $iContentW, $iLblH * 2)
    GUICtrlSetFont(-1, $iHeader, 700, 0, $UI_FONT)

    $iY += $iLblH * 2 + $iP
    $hViewHelpGroup = uiCard("", $iX, $iY, $iContentW, $iGroupH)
    $idViewHelpStepsLbl = GUICtrlCreateLabel("", $iP * 3, $iY + $iP * 3, $iContentW - $iP * 6, $iLblH * 22)
    uiCardEnd()

    scrollSetContentHeight($hViewHelp, $iY + $iGroupH + $iP * 2)

    viewHelpApplyLang()
    viewHelpApplyTheme()
    Return $hViewHelp
EndFunc

Func viewHelpApplyLang()
    GUICtrlSetData($idViewHelpTitle, i18nGet("help.title", "Help"))
    GUICtrlSetData($hViewHelpGroup, i18nGet("help.group.title", "From an empty USB drive to a finished PC"))
    GUICtrlSetData($idViewHelpStepsLbl, _
        i18nGet("help.step1", "1. Unattend: choose edition, language, disks, accounts and what to remove, then Save.") & @CRLF & @CRLF & _
        i18nGet("help.step2", "2. Apps: tick the applications, Download their setup files, then Save.") & @CRLF & @CRLF & _
        i18nGet("help.step3", "3. Configure and Drivers: adjust the Windows settings and drivers, then Save.") & @CRLF & @CRLF & _
        i18nGet("help.step4", "4. Install Ventoy on the USB drive (Ventoy2Disk.exe) and copy the Windows 11 and/or Windows 10 ISO to \Windows\Windows11\w11.iso and \Windows\Windows10\w10.iso on it.") & @CRLF & @CRLF & _
        i18nGet("help.step5", "5. Extract: pick the USB drive and press Copy to USB. Try Dry run first to see what is copied.") & @CRLF & @CRLF & _
        i18nGet("help.step6", "6. Boot the target PC from the USB drive, choose Windows 11 or Windows 10 in the Ventoy menu and press Enter. Windows installs by itself, even on a PC without TPM.") & @CRLF & @CRLF & _
        i18nGet("help.step7", "7. After the first logon a console window installs the applications, configures Windows and installs drivers. The report is saved as C:\AutoInstaller\report.md."))
EndFunc

Func viewHelpToolBar()

EndFunc

Func viewHelpApplyTheme()
    GUISetBkColor(themeColor("main.view.bg"), $hViewHelp)

    GUICtrlSetColor($idViewHelpTitle, themeColor("text.primary"))
    GUICtrlSetBkColor($idViewHelpTitle, themeColor("main.view.bg"))
    GUICtrlSetColor($idViewHelpStepsLbl, themeColor("text.secondary"))
    GUICtrlSetBkColor($idViewHelpStepsLbl, themeColor("main.view.bg"))
EndFunc

Func viewHelpHandleEvent($idMsg)
    #forceref $idMsg
EndFunc
