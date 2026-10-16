;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; File:     gui/views/home.au3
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
#include "../modules/ini.au3"
#include "../modules/xml.au3"
#include "../modules/scroll.au3"
#include "../../apps/download.au3"

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Views/Home
;
; A read-only summary of what the USB drive will do, refreshed every time the view is shown.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

Global $hViewHome = 0
Global $idViewHomeTitle = 0
Global $idViewHomeIntroLbl = 0
Global $hViewHomeGroup = 0
Global $idViewHomeStatusLbl = 0
Global $hViewHomeStepsGroup = 0
Global $idViewHomeStepsLbl = 0

Func viewHomeCreate($hViewPort, $iW, $iH)
    #forceref $iW, $iH
    Local $iContentW = scrollGetContentWidth($iP)
    Local $iGroupH = $iLblH * 8 + $iP * 3
    Local $iStepsH = $iLblH * 8 + $iP * 3
    Local $iCanvasH = $iH
    If $iCanvasH < $iLblH * 5 + $iP * 6 + $iGroupH + $iStepsH Then $iCanvasH = $iLblH * 5 + $iP * 6 + $iGroupH + $iStepsH

    $hViewHome = scrollCreateCanvas($hViewport, $iCanvasH)
    GUISwitch($hViewHome)

    Local $iX = $iP
    Local $iY = $iP
    $idViewHomeTitle = GUICtrlCreateLabel("", $iX, $iY, $iContentW, $iLblH * 2)
    GUICtrlSetFont(-1, $iHeader, 700, 0, $UI_FONT)

    $iY += $iLblH * 2 + $iP
    $idViewHomeIntroLbl = GUICtrlCreateLabel("", $iX, $iY, $iContentW, $iLblH * 3)

    $iY += $iLblH * 3 + $iP
    $hViewHomeGroup = uiCard("", $iX, $iY, $iContentW, $iGroupH)
    $idViewHomeStatusLbl = GUICtrlCreateLabel("", $iP * 3, $iY + $iP * 3, $iContentW - $iP * 6, $iLblH * 8 - $iP)
    uiCardEnd()

    $iY += $iGroupH + $iP * 2
    $hViewHomeStepsGroup = uiCard("", $iX, $iY, $iContentW, $iStepsH)
    $idViewHomeStepsLbl = GUICtrlCreateLabel("", $iP * 3, $iY + $iP * 3, $iContentW - $iP * 6, $iStepsH - $iP * 4)
    uiCardEnd()

    scrollSetContentHeight($hViewHome, $iY + $iStepsH + $iP * 2)

    viewHomeApplyLang()
    viewHomeApplyTheme()
    Return $hViewHome
EndFunc

; "yes" or "no" label of a switch
Func _viewHomeOnOff($bOn)
    Return $bOn ? i18nGet("home.status.on", "enabled") : i18nGet("home.status.off", "disabled")
EndFunc

Func viewHomeRefresh()
    ; Windows setup
    Local $sSetup = i18nGet("home.status.unattend.none", "not saved yet (the sample template is used)")
    If FileExists($rUnattendAutoXml) Then
        Local $aTime = FileGetTime($rUnattendAutoXml)
        If IsArray($aTime) Then $sSetup = i18nGet("home.status.unattend.saved", "saved ") & $aTime[0] & "-" & $aTime[1] & "-" & $aTime[2] & " " & $aTime[3] & ":" & $aTime[4]
    EndIf

    ; Applications
    Local $iSelected = 0, $iReady = 0
    Local $aSections = IniReadSectionNames(downloadGetConfigPath())
    If Not @error Then
        For $i = 1 To $aSections[0]
            If $aSections[$i] = "Configuration" Then ContinueLoop
            If StringLower(IniRead(downloadGetConfigPath(), $aSections[$i], "install", "false")) <> "true" Then ContinueLoop
            $iSelected += 1
            If downloadIsAppReady($aSections[$i]) Then $iReady += 1
        Next
    EndIf

    ; USB drive
    Local $sUsb = i18nGet("home.status.usb.none", "no removable drive found")
    Local $aDrives = DriveGetDrive("REMOVABLE")
    If Not @error Then
        $sUsb = StringUpper($aDrives[1]) & " " & DriveGetLabel($aDrives[1])
    EndIf

    Local $sSdio = (driversFindSdio() <> "") ? "SDIO" : "Windows Update"
    GUICtrlSetData($idViewHomeStatusLbl, _
        i18nGet("home.status.unattend", "Windows setup (AutoInstaller.xml): ") & $sSetup & @CRLF & @CRLF & _
        i18nGet("home.status.apps", "Applications: ") & $iSelected & i18nGet("home.status.apps.selected", " selected, ") & $iReady & i18nGet("home.status.apps.ready", " with a setup file ready") & @CRLF & @CRLF & _
        i18nGet("home.status.confwin", "Windows configuration: ") & _viewHomeOnOff(iniReadBool($rRunConfigPath, "Run", "confwin", True)) & @CRLF & @CRLF & _
        i18nGet("home.status.drivers", "Drivers: ") & _viewHomeOnOff(iniReadBool($rRunConfigPath, "Run", "drivers", True)) & " (" & $sSdio & ")" & @CRLF & @CRLF & _
        i18nGet("home.status.usb", "USB drive: ") & $sUsb)
EndFunc

Func viewHomeApplyLang()
    GUICtrlSetData($idViewHomeTitle, i18nGet("home.title", "Welcome to AutoInstaller"))
    GUICtrlSetData($idViewHomeIntroLbl, i18nGet("home.intro", "Prepare a USB drive that installs Windows 10 or 11 and then your applications, settings and drivers without any input. Set each part in the views on the left, then copy everything to the USB drive in the Extract view."))
    GUICtrlSetData($hViewHomeGroup, i18nGet("home.group.title", "Current plan"))
    GUICtrlSetData($hViewHomeStepsGroup, i18nGet("home.steps.title", "How it works"))
    GUICtrlSetData($idViewHomeStepsLbl, i18nGet("home.steps.1", "1. Unattend, Apps, Drivers, Configure: choose what to set up, then press Save all.") & @CRLF & @CRLF & _
        i18nGet("home.steps.2", "2. Apps: tick the applications and press Download. Office 2016 uses your own files in apps/Office2016.") & @CRLF & @CRLF & _
        i18nGet("home.steps.3", "3. Extract: pick the Ventoy USB drive, press Copy to USB, then Copy Windows ISO if the drive has none.") & @CRLF & @CRLF & _
        i18nGet("home.steps.4", "4. Boot the PC from the USB drive, choose Windows 10 or 11 and press Enter. Everything else is automatic."))
    viewHomeRefresh()
EndFunc

Func viewHomeToolBar()
    viewHomeRefresh()
EndFunc

Func viewHomeApplyTheme()
    GUISetBkColor(themeColor("main.page.bg"), $hViewHome)

    GUICtrlSetColor($idViewHomeTitle, themeColor("text.primary"))
    GUICtrlSetBkColor($idViewHomeTitle, themeColor("main.page.bg"))
    GUICtrlSetColor($idViewHomeIntroLbl, themeColor("text.secondary"))
    GUICtrlSetBkColor($idViewHomeIntroLbl, themeColor("main.view.bg"))
    GUICtrlSetColor($idViewHomeStatusLbl, themeColor("text.primary"))
    GUICtrlSetBkColor($idViewHomeStatusLbl, themeColor("main.view.bg"))
    GUICtrlSetColor($idViewHomeStepsLbl, themeColor("text.secondary"))
    GUICtrlSetBkColor($idViewHomeStepsLbl, themeColor("main.view.bg"))
EndFunc

Func viewHomeHandleEvent($idMsg)
    #forceref $idMsg
EndFunc
