;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; File:     AutoInstaller.au3
; Author:   1172005thinh
; Repo:     github.com/1172005thinh/AutoInstaller
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Includes
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

; Libraries
#include <GUIConstantsEx.au3>
#include <WindowsConstants.au3>
#include <GuiStatusBar.au3>
#include <StatusBarConstants.au3>
#include <EditConstants.au3>
#include <GuiEdit.au3>
#include <MsgBoxConstants.au3>
#include <FileConstants.au3>
#include <WinAPI.au3>
#include <WinAPIProc.au3>
#include <AutoItConstants.au3>
#include <Misc.au3>

; Controls

; Modules
#include "gui/modules/config.au3"
#include "gui/modules/i18n.au3"
#include "gui/modules/theme.au3"
#include "gui/modules/ui.au3"
#include "gui/modules/scroll.au3"

; Compile
#pragma compile(Icon, gui/assets/icons/LuckyClover.ico)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Const
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

Global Const $rMainIconPath = @ScriptDir & "/gui/assets/icons/LuckyClover.ico"

Global Const $iMainW = 980
Global Const $iMainH = 660
Global Const $iP = 8
Global Const $iNavW = 208
Global Const $iStatusBarH = 24
Global Const $iBtnH = 32
Global Const $iLblH = 18
Global Const $iHeader = 17
Global Const $iBullet = 12
Global Const $iPrimary = 9
Global Const $iSmall = 8
Global Const $iToolBarH = 40
Global Const $iLogH = 104

Global Const $iNavViewBtnRow = 9
Global Const $iToolBarBtnCol = 8
Global Const $iCtrlBtnCol = 3
Global Const $iCtrlBtnRow = 2

Global $g_hCurrentView = 0
Global $a_idToolBarBtn[$iToolBarBtnCol]

; Pages
#include "gui/views/home.au3"
#include "gui/views/unattend.au3"
#include "gui/views/apps.au3"
#include "gui/views/drivers.au3"
#include "gui/views/confwin.au3"
#include "gui/views/ventoy.au3"
#include "gui/views/extract.au3"
#include "gui/views/settings.au3"
#include "gui/views/help.au3"

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; AutoInstaller
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

; Ensure single instance
If _Singleton("AutoInstaller_GUI_Instance", 1) = 0 Then
    Local $aConfig = configLoad()
    i18nLoad($aConfig[0])
    Local $hWnd = WinGetHandle("[REGEXPTITLE:(?i)^AutoInstaller]")
    If $hWnd Then
        WinSetState($hWnd, "", @SW_RESTORE)
        WinActivate($hWnd)
    EndIf
    MsgBox(BitOR($MB_ICONINFORMATION, $MB_OK), i18nGet("info.dialog.title", "Information"), i18nGet("main.already_running", "AutoInstaller is already running."))
    If $hWnd Then WinActivate($hWnd)
    Exit 0
EndIf

Global $iX = 0
Global $iY = 0
Global $iW = 0
Global $iH = 0
Global $a_iPos[4]

; 1. Load stored configuration
$aConfig = configLoad()
i18nLoad($aConfig[0])
themeLoad($aConfig[1])

; 2. Initialize Main
$iX = 0
$iY = 0
$iW = $iMainW
$iH = $iMainH
Global $hMain = GUICreate(i18nGet("main.title", "AutoInstaller - Automate Windows 10/11 Installation"), $iW, $iH, -1, -1)
GUISetIcon($rMainIconPath, -1, $hMain)
GUISetFont(9, 400, 0, $UI_FONT)

; Layout of the content column (right of the sidebar): the page, the tool bar and the log
Global Const $iColX = $iNavW + 16
Global Const $iColW = $iMainW - $iColX - 14
Global Const $iUsableH = $iMainH - $iStatusBarH
Global Const $iLogY = $iUsableH - $iP - $iLogH
Global Const $iToolBarY = $iLogY - $iP - $iToolBarH
Global Const $iViewY = 14
Global Const $iViewH = $iToolBarY - $iP - $iViewY

; 3. Sidebar: brand, navigation entries
Global $idSideBg = GUICtrlCreateLabel("", 0, 0, $iNavW, $iUsableH)
Global $idSideLogo = GUICtrlCreateIcon($rMainIconPath, -1, 18, 18, 34, 34)
Global $idSideTitle = GUICtrlCreateLabel("AutoInstaller", 62, 16, $iNavW - 70, 24)
GUICtrlSetFont($idSideTitle, 13, 700, 0, $UI_FONT)
Global $idSideSub = GUICtrlCreateLabel("", 62, 40, $iNavW - 70, 16)
GUICtrlSetFont($idSideSub, 8, 400, 0, $UI_FONT)
Global $idSideSecSetup = GUICtrlCreateLabel("", 20, 78, $iNavW - 30, 16)
GUICtrlSetFont($idSideSecSetup, 8, 700, 0, $UI_FONT)
Global $idSideSecUsb = GUICtrlCreateLabel("", 20, 330, $iNavW - 30, 16)
GUICtrlSetFont($idSideSecUsb, 8, 700, 0, $UI_FONT)

Global $a_iNavItem[$iNavViewBtnRow]
Global $a_sNavGlyph[$iNavViewBtnRow] = [ChrW(0xE80F), ChrW(0xE8A5), ChrW(0xE71D), ChrW(0xE950), ChrW(0xE713), ChrW(0xE88E), ChrW(0xE896), ChrW(0xE115), ChrW(0xE897)]
Global $a_iNavY[$iNavViewBtnRow] = [98, 142, 186, 230, 274, 350, 394, $iUsableH - 12 - 40 * 2 - 4, $iUsableH - 12 - 40]
For $i = 0 To $iNavViewBtnRow - 1
    $a_iNavItem[$i] = uiNavItem($a_sNavGlyph[$i], "", 10, $a_iNavY[$i], $iNavW - 20, 40)
Next
; The sidebar background label covers the whole column and is above the entries in the z-order, so it swallowed the
; real mouse clicks (only synthetic ControlClick reached the entries): a disabled control is skipped by hit-testing
GUICtrlSetState($idSideBg, $GUI_DISABLE)

; 4. Instantiate View (a thin border line frames the page)
Global $a_idViewBorder[4]
$a_idViewBorder[0] = GUICtrlCreateLabel("", $iColX - 1, $iViewY - 1, $iColW + 2, 1)
$a_idViewBorder[1] = GUICtrlCreateLabel("", $iColX - 1, $iViewY + $iViewH, $iColW + 2, 1)
$a_idViewBorder[2] = GUICtrlCreateLabel("", $iColX - 1, $iViewY, 1, $iViewH)
$a_idViewBorder[3] = GUICtrlCreateLabel("", $iColX + $iColW, $iViewY, 1, $iViewH)
$iX = $iColX
$iY = $iViewY
$iW = $iColW
$iH = $iViewH

Global $hViewport = scrollInitViewport($hMain, $iX, $iY, $iW, $iH)

viewHomeCreate($hViewport, $iW, $iH)
viewUnattendCreate($hViewport, $iW, $iH)
viewAppsCreate($hViewport, $iW, $iH)
viewDriversCreate($hViewport, $iW, $iH)
viewConfwinCreate($hViewport, $iW, $iH)
viewVentoyCreate($hViewport, $iW, $iH)
viewExtractCreate($hViewport, $iW, $iH)
viewSettingsCreate($hViewport, $iW, $iH)
viewHelpCreate($hViewport, $iW, $iH)
GUISwitch($hMain)

; The view behind each sidebar entry, in the order of the entries
Global $a_hNavView[$iNavViewBtnRow] = [$hViewHome, $hViewUnattend, $hViewApps, $hViewDrivers, $hViewConfwin, $hViewVentoy, $hViewExtract, $hViewSettings, $hViewHelp]
Global $a_sNavViewKey[$iNavViewBtnRow] = ["home", "unattend", "apps", "drivers", "confwin", "ventoy", "extract", "settings", "help"]
Global $a_sNavViewDefault[$iNavViewBtnRow] = ["Home", "Unattend", "Apps", "Drivers", "Configure", "Ventoy", "Extract", "Settings", "Help"]

; 5. Instantiate Tool Bar (buttons of the current view; the one before the last is the primary action)
Global $iToolBarBtnW = Int(($iColW - $iP * ($iToolBarBtnCol - 1)) / $iToolBarBtnCol)
For $i = 0 To $iToolBarBtnCol - 1
    $a_idToolBarBtn[$i] = uiButton("", $iColX + ($iToolBarBtnW + $iP) * $i, $iToolBarY, $iToolBarBtnW, $iToolBarH, $i = $iToolBarBtnCol - 2 ? $UI_BTN_PRIMARY : $UI_BTN_SECONDARY)
    ; Hide by default
    GUICtrlSetState($a_idToolBarBtn[$i], $GUI_HIDE)
Next

; 6. Initialize Control Panel: log and the global actions
Global $iCtrlBtnW = 76
Global $iCtrlBtnH = Int(($iLogH - $iP) / $iCtrlBtnRow)
Global $iCtrlGridW = $iCtrlBtnW * $iCtrlBtnCol + $iP * ($iCtrlBtnCol - 1)
Global $idCtrlLogEdit = GUICtrlCreateEdit("", $iColX, $iLogY, $iColW - $iCtrlGridW - $iP, $iLogH, BitOR($ES_AUTOVSCROLL, $ES_READONLY, $WS_VSCROLL))
GUICtrlSetLimit($idCtrlLogEdit, 2000000)
GUICtrlSetFont($idCtrlLogEdit, 9, 400, 0, "Consolas")
Global $a_idCtrlBtn[$iCtrlBtnCol][$iCtrlBtnRow]
For $i = 0 To $iCtrlBtnCol - 1
    For $j = 0 To $iCtrlBtnRow - 1
        $a_idCtrlBtn[$i][$j] = uiButton("", $iColX + $iColW - $iCtrlGridW + ($iCtrlBtnW + $iP) * $i, $iLogY + ($iCtrlBtnH + $iP) * $j, $iCtrlBtnW, $iCtrlBtnH, ($i = 0 And $j = 0) ? $UI_BTN_PRIMARY : $UI_BTN_SECONDARY)
    Next
Next

; 7. Initialize Status Bar
Global $hStatusBar = _GUICtrlStatusBar_Create($hMain)
_SendMessage($hStatusBar, $SB_SETMINHEIGHT, $iStatusBarH, 0)
_GUICtrlStatusBar_Resize($hStatusBar)

; 8. Central App State Controllers
Func appApplyLanguage()
    WinSetTitle($hMain, "", i18nGet("main.title", "AutoInstaller - Automate Windows 10/11 Installation"))
    GUICtrlSetData($idSideSub, i18nGet("main.subtitle", "Windows 10/11 setup kit"))
    GUICtrlSetData($idSideSecSetup, StringUpper(i18nGet("main.nav.setup", "Set up")))
    GUICtrlSetData($idSideSecUsb, StringUpper(i18nGet("main.nav.usb", "USB drive")))
    uiNavSetText($a_iNavItem[0], i18nGet("home.btn.title", "Home"))
    uiNavSetText($a_iNavItem[1], i18nGet("unattend.btn.title", "Unattend"))
    uiNavSetText($a_iNavItem[2], i18nGet("apps.btn.title", "Apps"))
    uiNavSetText($a_iNavItem[3], i18nGet("drivers.btn.title", "Drivers"))
    uiNavSetText($a_iNavItem[4], i18nGet("confwin.btn.title", "Configure"))
    uiNavSetText($a_iNavItem[5], i18nGet("ventoy.btn.title", "Ventoy"))
    uiNavSetText($a_iNavItem[6], i18nGet("extract.btn.title", "Extract"))
    uiNavSetText($a_iNavItem[7], i18nGet("settings.btn.title", "Settings"))
    uiNavSetText($a_iNavItem[8], i18nGet("help.btn.title", "Help"))
    GUICtrlSetData($a_idCtrlBtn[0][0], i18nGet("ctrl.saveall.btn", "Save all"))
    GUICtrlSetTip($a_idCtrlBtn[0][0], i18nGet("ctrl.saveall.tip", "Save the Unattend, Apps, Configure and Drivers views"))
    GUICtrlSetData($a_idCtrlBtn[1][0], i18nGet("ctrl.build.btn", "Build"))
    GUICtrlSetTip($a_idCtrlBtn[1][0], i18nGet("ctrl.build.tip", "Compile run.exe and the mini-installers (needs AutoIt3)"))
    GUICtrlSetData($a_idCtrlBtn[2][0], i18nGet("ctrl.extract.btn", "Extract"))
    GUICtrlSetTip($a_idCtrlBtn[2][0], i18nGet("ctrl.extract.tip", "Go to the Extract view"))
    GUICtrlSetData($a_idCtrlBtn[0][1], i18nGet("ctrl.folder.btn", "Open folder"))
    GUICtrlSetTip($a_idCtrlBtn[0][1], i18nGet("ctrl.folder.tip", "Open the AutoInstaller folder"))
    GUICtrlSetData($a_idCtrlBtn[1][1], i18nGet("ctrl.clear.btn", "Clear log"))
    GUICtrlSetTip($a_idCtrlBtn[1][1], i18nGet("ctrl.clear.tip", "Empty the log panel"))
    GUICtrlSetData($a_idCtrlBtn[2][1], i18nGet("ctrl.exit.btn", "Exit"))
    GUICtrlSetTip($a_idCtrlBtn[2][1], i18nGet("ctrl.exit.tip", "Close AutoInstaller"))
    viewHomeApplyLang()
    viewUnattendApplyLang()
    viewAppsApplyLang()
    viewDriversApplyLang()
    viewConfwinApplyLang()
    viewVentoyApplyLang()
    viewExtractApplyLang()
    viewSettingsApplyLang()
    viewHelpApplyLang()
EndFunc

Func appApplyTheme()
    ; Window, sidebar, page frame, log
    GUISetBkColor(themeColor("main.bg"), $hMain)
    GUICtrlSetBkColor($idSideBg, themeColor("ui.side.bg"))
    GUICtrlSetBkColor($idSideTitle, themeColor("ui.side.bg"))
    GUICtrlSetColor($idSideTitle, themeColor("ui.side.active.text"))
    GUICtrlSetBkColor($idSideSub, themeColor("ui.side.bg"))
    GUICtrlSetColor($idSideSub, themeColor("ui.side.muted"))
    GUICtrlSetBkColor($idSideSecSetup, themeColor("ui.side.bg"))
    GUICtrlSetColor($idSideSecSetup, themeColor("ui.side.muted"))
    GUICtrlSetBkColor($idSideSecUsb, themeColor("ui.side.bg"))
    GUICtrlSetColor($idSideSecUsb, themeColor("ui.side.muted"))
    For $i = 0 To 3
        GUICtrlSetBkColor($a_idViewBorder[$i], themeColor("ui.card.border"))
    Next
    GUICtrlSetBkColor($idCtrlLogEdit, themeColor("ui.log.bg"))
    GUICtrlSetColor($idCtrlLogEdit, themeColor("ui.log.text"))
    scrollSetViewportBkColor(themeColor("main.view.bg"))
    uiApplyTheme()

    viewHomeApplyTheme()
    viewUnattendApplyTheme()
    viewAppsApplyTheme()
    viewDriversApplyTheme()
    viewConfwinApplyTheme()
    viewVentoyApplyTheme()
    viewExtractApplyTheme()
    viewSettingsApplyTheme()
    viewHelpApplyTheme()
EndFunc

Func appSetLanguage($sLangCode)
    If i18nLoad($sLangCode) Then appApplyLanguage()
EndFunc

Func appSetTheme($sThemeName)
    If themeLoad($sThemeName) Then appApplyTheme()
EndFunc

Func appSetStatus($sText)
    _GUICtrlStatusBar_SetText($hStatusBar, $sText, 0)
EndFunc

; Append a line to the log panel
Func appLog($sText)
    _GUICtrlEdit_AppendText($idCtrlLogEdit, $sText & @CRLF)
EndFunc

; Run a command with its output streamed into the log panel while the window stays responsive;
; returns the exit code, -1 when the command cannot be started
Func appRunLogged($sCmd)
    appLog("> " & $sCmd)
    Local $iPID = Run($sCmd, @ScriptDir, @SW_HIDE, BitOR($STDOUT_CHILD, $STDERR_MERGED))
    If $iPID = 0 Then Return -1
    Local $hProcess = _WinAPI_OpenProcess($PROCESS_QUERY_LIMITED_INFORMATION, False, $iPID)

    Local $sPending = ""
    While True
        Local $sOut = StdoutRead($iPID)
        If $sOut <> "" Then
            $sPending &= StringReplace($sOut, @CR, "")
            Local $iNl = StringInStr($sPending, @LF, 0, -1)
            If $iNl > 0 Then
                appLog(StringLeft($sPending, $iNl - 1))
                $sPending = StringMid($sPending, $iNl + 1)
            EndIf
        ElseIf @error Then
            ExitLoop
        EndIf
        GUIGetMsg()
        Sleep(50)
    WEnd
    If $sPending <> "" Then appLog($sPending)

    ProcessWaitClose($iPID)
    Local $iCode = _WinAPI_GetExitCodeProcess($hProcess)
    _WinAPI_CloseHandle($hProcess)
    Return $iCode
EndFunc

; Run a PowerShell script of this project through appRunLogged
Func appRunPowerShell($sScript, $sArgs = "")
    Return appRunLogged('"' & @SystemDir & '\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "' & @ScriptDir & '\' & $sScript & '" ' & $sArgs)
EndFunc

; Save every view that has a saved configuration
Func appSaveAll()
    viewConfwinApply()
    Local $bOk = viewUnattendSaveTemplates()
    $bOk = viewAppsSaveData() And $bOk
    $bOk = viewConfwinSave() And $bOk
    $bOk = viewDriversSave() And $bOk
    appSetStatus(i18nGet("status.title", "Status: ") & ($bOk ? i18nGet("status.saved", "Saved") : i18nGet("status.error", "Error")))
    appLog($bOk ? i18nGet("ctrl.saveall.done", "Saved the Unattend, Apps, Configure and Drivers settings") : i18nGet("ctrl.saveall.failed", "Some settings could not be saved"))
EndFunc

; Control Panel buttons: 3 columns x 2 rows
Func appControlButton($idBtn)
    Switch $idBtn
        Case $a_idCtrlBtn[0][0]
            appSaveAll()

        Case $a_idCtrlBtn[1][0]
            appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("ctrl.build.running", "Compiling run.exe and the mini-installers..."))
            Local $iCode = appRunPowerShell("tools\AutoInstaller\build.ps1")
            appSetStatus(i18nGet("status.title", "Status: ") & ($iCode = 0 ? i18nGet("ctrl.build.done", "Build finished") : i18nGet("ctrl.build.failed", "Build failed: see the log panel")))

        Case $a_idCtrlBtn[2][0]
            appView($hViewExtract)

        Case $a_idCtrlBtn[0][1]
            ShellExecute(@ScriptDir)

        Case $a_idCtrlBtn[1][1]
            GUICtrlSetData($idCtrlLogEdit, "")

        Case $a_idCtrlBtn[2][1]
            Exit
    EndSwitch
EndFunc

; Show Tool Bar button $iIdx with the given caption and tooltip
Func appToolBarSet($iIdx, $sTitle, $sTip)
    GUICtrlSetData($a_idToolBarBtn[$iIdx], $sTitle)
    GUICtrlSetTip($a_idToolBarBtn[$iIdx], $sTip)
    GUICtrlSetState($a_idToolBarBtn[$iIdx], $GUI_SHOW)
EndFunc

Func appView($hTargetPage)
    scrollActivateCanvas($hTargetPage)
    $g_hCurrentView = $hTargetPage
    uiRequestRegions()
    For $i = 0 To $iNavViewBtnRow - 1
        If $a_hNavView[$i] = $hTargetPage Then uiNavSetActive($a_iNavItem[$i])
    Next

    ; Update Tool Bar Buttons based on current page
    ; Assign this local variable to get the current page
    Local $hView = $hTargetPage

    ; Reset toolbar: hide all buttons by default
    For $i = 0 To $iToolBarBtnCol - 1
        GUICtrlSetState($a_idToolBarBtn[$i], $GUI_HIDE)
    Next

    Switch $hView
        Case $hViewHome
            viewHomeToolBar()
        Case $hViewUnattend
            viewUnattendToolBar()
        Case $hViewApps
            viewAppsToolBar()
        Case $hViewDrivers
            viewDriversToolBar()
        Case $hViewConfwin
            viewConfwinToolBar()
        Case $hViewVentoy
            viewVentoyToolBar()
        Case $hViewExtract
            viewExtractToolBar()
        Case $hViewSettings
            viewSettingsToolBar()
        Case $hViewHelp
            viewHelpToolBar()
    EndSwitch
EndFunc

; 9. Render Default State
appApplyLanguage()
appApplyTheme()
appSetStatus(i18nGet("status.welcome", "Welcome to AutoInstaller"))
appView($hViewHome)
GUISetState(@SW_SHOW, $hMain)
uiRequestRegions()

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Loop
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

While 1
    Local $iMsg = GUIGetMsg()
    uiTick()
    
    Switch $iMsg
        Case $GUI_EVENT_CLOSE
            ExitLoop
    EndSwitch

    Local $iNavHit = uiNavHit($iMsg)
    If $iNavHit >= 0 Then
        appView($a_hNavView[$iNavHit])
        appSetStatus(i18nGet("status.title", "Status: ") & i18nGet($a_sNavViewKey[$iNavHit] & ".btn.title", $a_sNavViewDefault[$iNavHit]))
    EndIf

    appControlButton($iMsg)

    Switch $g_hCurrentView
        Case $hViewHome
            viewHomeHandleEvent($iMsg)
        Case $hViewUnattend
            viewUnattendHandleEvent($iMsg)
        Case $hViewApps
            viewAppsHandleEvent($iMsg)
        Case $hViewDrivers
            viewDriversHandleEvent($iMsg)
        Case $hViewConfwin
            viewConfwinHandleEvent($iMsg)
        Case $hViewExtract
            viewExtractHandleEvent($iMsg)
        Case $hViewVentoy
            viewVentoyHandleEvent($iMsg)
        Case $hViewSettings
            viewSettingsHandleEvent($iMsg)
        Case $hViewHelp
            viewHelpHandleEvent($iMsg)
    EndSwitch
WEnd

GUIDelete($hMain)
