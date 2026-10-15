;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; File:     gui/views/apps.au3
; Author:   1172005thinh
; Repo:     github.com/1172005thinh/AutoInstaller
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

#include-once

; Libraries
#include <GUIConstantsEx.au3>
#include <WindowsConstants.au3>
#include <MsgBoxConstants.au3>
#include <ProgressConstants.au3>
#include <ComboConstants.au3>
#include <EditConstants.au3>
#include <GuiListView.au3>

; Controls

; Modules
#include "../modules/i18n.au3"
#include "../modules/theme.au3"
#include "../modules/config.au3"
#include "../modules/data.au3"
#include "../modules/scroll.au3"
#include "../../apps/download.au3"

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Global View Controls & State
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

Global $hViewApps = 0
Global $idViewAppsTitle = 0
Global $hViewAppsGroup = 0
Global $idViewAppsAvailableLbl = 0
Global $idViewAppsResetBtn = 0

Global $idViewAppsTable = 0
Global $hViewAppsTable = 0

Global $idViewAppsShortcutCmb = 0

Global $idViewAppsDownloadBtn = 0
Global $idViewAppsProgressBar = 0

Global $idViewAppsMaxIterLbl = 0
Global $idViewAppsMaxIterInput = 0
Global $idViewAppsMaxIterUpDown = 0

Global $idViewAppsLogPathLbl = 0
Global $idViewAppsLogPathInput = 0

Global $g_aViewAppsAppIds[64]
Global $g_iViewAppsAppCount = 0
Global $g_iViewAppsSelectedRow = -1
Global $g_bViewAppsCancel = False
Global $g_aViewAppsChecked[64]
Global $g_hViewAppsSyncTimer = TimerInit()

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; View Creation
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

Func viewAppsCreate($hViewport, $iW, $iH)
    #forceref $iW, $iH
    Local $iContentW = scrollGetContentWidth($iP)
    Local $iContentH = $iH
    If $iContentH < 680 Then $iContentH = 680

    $hViewApps = scrollCreateCanvas($hViewport, $iContentH)
    GUISwitch($hViewApps)

    Local $iPx = $iLblH * 20 / 100
    Local $iRowH = $iLblH + $iP * 2

    ; 1. Title
    Local $iX = $iP
    Local $iY = $iP
    Local $iCtrlW = $iContentW
    Local $iCtrlH = $iLblH * 2
    $idViewAppsTitle = GUICtrlCreateLabel("", $iX, $iY, $iCtrlW, $iCtrlH)
    GUICtrlSetFont(-1, $iHeader, 700, 0, $UI_FONT)

    ; 2. Group Box
    $iY += $iCtrlH + $iP
    Local $iGroupH = $iRowH * 14 + $iP * 8
    $hViewAppsGroup = uiCard("", $iX, $iY, $iContentW, $iGroupH)

    ; 3. Table Header & Reset Button Row
    $iX = $iP * 3
    Local $iItemY = $iY + $iP * 3
    Local $iTableW = $iContentW - $iP * 4
    Local $iBtnW = 100

    $idViewAppsAvailableLbl = GUICtrlCreateLabel("", $iX, $iItemY + $iPx, $iTableW - $iBtnW - $iP, $iLblH)
    $idViewAppsResetBtn = uiButton(i18nGet("apps.btn.reset", "Reset"), ($iX + $iTableW) - $iBtnW, $iItemY - $iPx, $iBtnW, $iBtnH)
    GUICtrlSetTip($idViewAppsResetBtn, i18nGet("apps.btn.reset.tip", "Deselect all applications for installation"))

    ; 4. Applications Table Control (10 rows visible)
    $iItemY += $iRowH + $iP
    Local $iTableH = $iRowH * 9 + $iP * 2
    $idViewAppsTable = GUICtrlCreateListView("", $iX, $iItemY, $iTableW, $iTableH, _
        BitOR($LVS_REPORT, $LVS_SHOWSELALWAYS, $WS_BORDER), _
        BitOR($LVS_EX_CHECKBOXES, $LVS_EX_FULLROWSELECT, $LVS_EX_GRIDLINES, $LVS_EX_DOUBLEBUFFER))
    $hViewAppsTable = GUICtrlGetHandle($idViewAppsTable)

    Local $iCol0W = Int($iTableW * 27 / 100) ; Name (27%)
    Local $iCol1W = Int($iTableW * 37 / 100) ; Description (37%)
    Local $iCol2W = Int($iTableW * 13 / 100) ; Version (13%)
    Local $iCol3W = Int($iTableW * 13 / 100) ; Shortcut (13%)
    Local $iCol4W = $iTableW - ($iCol0W + $iCol1W + $iCol2W + $iCol3W) - $iPx ; Ready

    _GUICtrlListView_InsertColumn($idViewAppsTable, 0, i18nGet("apps.col.name", "Name"), $iCol0W)
    _GUICtrlListView_InsertColumn($idViewAppsTable, 1, i18nGet("apps.col.description", "Description"), $iCol1W)
    _GUICtrlListView_InsertColumn($idViewAppsTable, 2, i18nGet("apps.col.version", "Version"), $iCol2W)
    _GUICtrlListView_InsertColumn($idViewAppsTable, 3, i18nGet("apps.col.shortcut", "Shortcut"), $iCol3W)
    _GUICtrlListView_InsertColumn($idViewAppsTable, 4, i18nGet("apps.col.ready", "Ready"), $iCol4W)
    GUICtrlSetTip($idViewAppsTable, i18nGet("apps.tbl.tip", "Interactive software catalog: check apps to install, view readiness and versions"))

    ; 5. Row 1 below Table: Input Fields (Shortcut ComboBox aligned with Column 3)
    $iItemY += $iTableH + $iP
    Local $iShortcutX = $iX + $iCol0W + $iCol1W + $iCol2W + $iPx
    Local $iShortcutW = $iCol3W - 2 * $iPx
    $idViewAppsShortcutCmb = GUICtrlCreateCombo("", $iShortcutX, $iItemY, $iShortcutW, $iBtnH, $CBS_DROPDOWNLIST)
    GUICtrlSetData($idViewAppsShortcutCmb, i18nGet("apps.status.yes", "Yes") & "|" & i18nGet("apps.status.no", "No"), i18nGet("apps.status.no", "No"))
    GUICtrlSetTip($idViewAppsShortcutCmb, i18nGet("apps.entry.shortcut.tip", "Create desktop shortcut after installation"))

    ; 6. Row 2 below Table: Download Component (Download button + Progress Bar)
    $iItemY += $iRowH + $iP
    Local $iDlBtnW = 110
    $idViewAppsDownloadBtn = uiButton(i18nGet("apps.entry.download.btn", "Download"), $iX, $iItemY, $iDlBtnW, $iBtnH, $UI_BTN_PRIMARY)
    GUICtrlSetTip($idViewAppsDownloadBtn, i18nGet("apps.entry.download.tip", "Download setup file for the selected application"))

    $idViewAppsProgressBar = GUICtrlCreateProgress($iX + $iDlBtnW + $iP, $iItemY + $iPx, $iTableW - $iDlBtnW - $iP, $iBtnH - $iPx * 2, $PBS_SMOOTH)
    GUICtrlSetTip($idViewAppsProgressBar, i18nGet("apps.entry.progress.tip", "Real-time download progress for the selected application"))

    ; 7. Row 3 below Table: Configuration Settings (Max Iteration + Log Path)
    $iItemY += $iRowH + $iP
    Local $iMaxIterLblW = 130
    Local $iMaxIterInputW = 60
    $idViewAppsMaxIterLbl = GUICtrlCreateLabel(i18nGet("apps.maxiter.label", "Max Iteration: "), $iX, $iItemY + $iPx, $iMaxIterLblW, $iLblH)
    $idViewAppsMaxIterInput = GUICtrlCreateInput("2", $iX + $iMaxIterLblW, $iItemY, $iMaxIterInputW, $iBtnH, $ES_NUMBER)
    $idViewAppsMaxIterUpDown = GUICtrlCreateUpdown($idViewAppsMaxIterInput)
    GUICtrlSetLimit($idViewAppsMaxIterUpDown, 5, 1)

    Local $iLogPathLblW = 130
    Local $iLogX = $iX + $iMaxIterLblW + $iMaxIterInputW + $iP * 3
    $idViewAppsLogPathLbl = GUICtrlCreateLabel(i18nGet("apps.logpath.label", "Log Path: "), $iLogX, $iItemY + $iPx, $iLogPathLblW, $iLblH)
    $idViewAppsLogPathInput = GUICtrlCreateInput("C:\AutoInstaller\apps.log", $iLogX + $iLogPathLblW, $iItemY, ($iX + $iTableW) - ($iLogX + $iLogPathLblW), $iBtnH)

    Local $iTotalContentH = $iY + $iGroupH + $iP * 2
    scrollSetContentHeight($hViewApps, $iTotalContentH)

    ; Load table data from apps.csv and config.ini
    viewAppsLoadData()

    viewAppsApplyLang()
    viewAppsApplyTheme()
    Return $hViewApps
EndFunc

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Data Population & State Management
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

Func viewAppsLoadData()
    _GUICtrlListView_DeleteAllItems($hViewAppsTable)
    $g_iViewAppsAppCount = 0
    $g_iViewAppsSelectedRow = -1

    Local $sConfig = downloadGetConfigPath()
    Local $aApps = dataLoadCsv("apps.csv")
    If Not IsArray($aApps) Or UBound($aApps, 1) < 2 Then Return

    For $i = 1 To UBound($aApps, 1) - 1
        Local $sApp = $aApps[$i][0]
        Local $sName = $aApps[$i][1]
        Local $sDesc = i18nGet("apps.desc." & $sApp, $aApps[$i][2])
        Local $sVer = downloadGetAppVersion($sApp)
        If $sVer = "Unknown" Then $sVer = i18nGet("apps.status.unknown", "Unknown")

        Local $bInstall = (StringLower(IniRead($sConfig, $sApp, "install", "false")) = "true")
        Local $bShortcut = (StringLower(IniRead($sConfig, $sApp, "shortcut", "false")) = "true")
        Local $sShortcut = $bShortcut ? i18nGet("apps.status.yes", "Yes") : i18nGet("apps.status.no", "No")

        Local $bReady = downloadIsAppReady($sApp)
        Local $sReady = $bReady ? i18nGet("apps.status.yes", "Yes") : i18nGet("apps.status.no", "No")

        Local $iItem = _GUICtrlListView_AddItem($hViewAppsTable, $sName)
        _GUICtrlListView_AddSubItem($hViewAppsTable, $iItem, $sDesc, 1)
        _GUICtrlListView_AddSubItem($hViewAppsTable, $iItem, $sVer, 2)
        _GUICtrlListView_AddSubItem($hViewAppsTable, $iItem, $sShortcut, 3)
        _GUICtrlListView_AddSubItem($hViewAppsTable, $iItem, $sReady, 4)

        _GUICtrlListView_SetItemChecked($hViewAppsTable, $iItem, $bInstall)

        $g_aViewAppsAppIds[$g_iViewAppsAppCount] = $sApp
        $g_iViewAppsAppCount += 1
    Next

    For $i = 0 To $g_iViewAppsAppCount - 1
        $g_aViewAppsChecked[$i] = _GUICtrlListView_GetItemChecked($hViewAppsTable, $i)
    Next

    ; Read max_iteration and log_path
    Local $sMaxIter = IniRead($sConfig, "Configuration", "max_iteration", "2")
    GUICtrlSetData($idViewAppsMaxIterInput, $sMaxIter)

    Local $sLogPath = IniRead($sConfig, "Configuration", "log_path", "C:\AutoInstaller\apps.log")
    GUICtrlSetData($idViewAppsLogPathInput, $sLogPath)

    If $g_iViewAppsAppCount > 0 Then
        _GUICtrlListView_SetItemSelected($hViewAppsTable, 0, True, True)
        _ViewAppsOnSelectRow(0)
    EndIf
EndFunc

Func viewAppsSaveData()
    Local $sConfig = downloadGetConfigPath()
    If Not FileExists($sConfig) Then Return False

    For $i = 0 To $g_iViewAppsAppCount - 1
        Local $sApp = $g_aViewAppsAppIds[$i]
        Local $bChecked = _GUICtrlListView_GetItemChecked($hViewAppsTable, $i)
        Local $sSc = _GUICtrlListView_GetItemText($hViewAppsTable, $i, 3)
        Local $bShortcut = ($sSc = i18nGet("apps.status.yes", "Yes") Or StringLower($sSc) = "yes")

        IniWrite($sConfig, $sApp, "install", $bChecked ? "true" : "false")
        IniWrite($sConfig, $sApp, "shortcut", $bShortcut ? "true" : "false")
    Next

    ; Save max_iteration and log_path
    Local $sMaxIter = GUICtrlRead($idViewAppsMaxIterInput)
    Local $iMaxIter = Int($sMaxIter)
    If $iMaxIter < 1 Then $iMaxIter = 1
    If $iMaxIter > 5 Then $iMaxIter = 5
    IniWrite($sConfig, "Configuration", "max_iteration", String($iMaxIter))

    Local $sLogPath = GUICtrlRead($idViewAppsLogPathInput)
    If $sLogPath <> "" Then IniWrite($sConfig, "Configuration", "log_path", $sLogPath)

    Return True
EndFunc

; Ticking an application turns its desktop shortcut on, unticking it turns it off (the Shortcut box below the
; table still allows a different choice per application)
Func _ViewAppsSyncChecks()
    For $i = 0 To $g_iViewAppsAppCount - 1
        Local $bChecked = _GUICtrlListView_GetItemChecked($hViewAppsTable, $i)
        If $bChecked = $g_aViewAppsChecked[$i] Then ContinueLoop
        $g_aViewAppsChecked[$i] = $bChecked
        _GUICtrlListView_SetItemText($hViewAppsTable, $i, $bChecked ? i18nGet("apps.status.yes", "Yes") : i18nGet("apps.status.no", "No"), 3)
        If $i = $g_iViewAppsSelectedRow Then GUICtrlSetData($idViewAppsShortcutCmb, $bChecked ? i18nGet("apps.status.yes", "Yes") : i18nGet("apps.status.no", "No"))
    Next
EndFunc

Func _ViewAppsOnSelectRow($iIdx = -1)
    If $iIdx < 0 Then
        Local $sSel = _GUICtrlListView_GetSelectedIndices($hViewAppsTable)
        If $sSel = "" Then Return
        $iIdx = Number($sSel)
    EndIf
    If $iIdx < 0 Or $iIdx >= $g_iViewAppsAppCount Then Return

    $g_iViewAppsSelectedRow = $iIdx
    Local $sApp = $g_aViewAppsAppIds[$iIdx]

    ; Check readiness
    Local $bReady = downloadIsAppReady($sApp)
    If $bReady Then
        GUICtrlSetData($idViewAppsProgressBar, 100)
    Else
        GUICtrlSetData($idViewAppsProgressBar, 0)
    EndIf

    ; Sync shortcut combo
    Local $sSc = _GUICtrlListView_GetItemText($hViewAppsTable, $iIdx, 3)
    If $sSc = i18nGet("apps.status.yes", "Yes") Or StringLower($sSc) = "yes" Then
        GUICtrlSetData($idViewAppsShortcutCmb, i18nGet("apps.status.yes", "Yes"))
    Else
        GUICtrlSetData($idViewAppsShortcutCmb, i18nGet("apps.status.no", "No"))
    EndIf
EndFunc

; Download the setup file of one table row and refresh that row; False when it fails or is canceled
Func _ViewAppsDownloadRow($iRow)
    Local $sApp = $g_aViewAppsAppIds[$iRow]
    _GUICtrlListView_SetItemSelected($hViewAppsTable, $iRow, True, True)
    _ViewAppsOnSelectRow($iRow)
    appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("apps.status.downloading", "Downloading setup file...") & " (" & $sApp & ")")

    If downloadApp($sApp, True, "_ViewAppsDownloadCallback") Then
        _GUICtrlListView_SetItemText($hViewAppsTable, $iRow, i18nGet("apps.status.yes", "Yes"), 4)
        Local $sVer = downloadGetAppVersion($sApp)
        If $sVer <> "Unknown" Then _GUICtrlListView_SetItemText($hViewAppsTable, $iRow, $sVer, 2)
        Return True
    EndIf

    GUICtrlSetData($idViewAppsProgressBar, 0)
    _GUICtrlListView_SetItemText($hViewAppsTable, $iRow, i18nGet("apps.status.no", "No"), 4)
    Return False
EndFunc

; Enable or disable the controls that start a download or edit the catalog while one is running
Func _ViewAppsSetBusy($bBusy)
    Local $iState = $bBusy ? $GUI_DISABLE : $GUI_ENABLE
    GUICtrlSetState($idViewAppsDownloadBtn, $iState)
    GUICtrlSetState($idViewAppsResetBtn, $iState)
    GUICtrlSetState($a_idToolBarBtn[0], $iState)
    GUICtrlSetState($a_idToolBarBtn[1], $iState)
    GUICtrlSetState($a_idToolBarBtn[2], $iState)
    $g_bViewAppsCancel = False
EndFunc

Func _ViewAppsDownloadSelectedRow()
    If $g_iViewAppsSelectedRow < 0 Or $g_iViewAppsSelectedRow >= $g_iViewAppsAppCount Then Return

    Local $sApp = $g_aViewAppsAppIds[$g_iViewAppsSelectedRow]
    If IniRead(downloadGetConfigPath(), $sApp, "url", "") = "" Then
        ; Applications such as Office 2016 are installed from files the user provides
        MsgBox(BitOR($MB_ICONINFORMATION, $MB_OK), i18nGet("info.dialog.title", "Information"), StringReplace(i18nGet("apps.local.msg", "%1 has no download link: it is installed from files you provide. Copy them into the apps folder of the application (see apps/README.md)."), "%1", $sApp))
        Return
    EndIf
    _ViewAppsSetBusy(True)
    Local $bOk = _ViewAppsDownloadRow($g_iViewAppsSelectedRow)
    Local $bCanceled = $g_bViewAppsCancel
    _ViewAppsSetBusy(False)

    If $bOk Then
        appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("apps.status.download_done", "Download completed successfully") & " (" & $sApp & ")")
    ElseIf $bCanceled Then
        appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("apps.status.download_canceled", "Download canceled") & " (" & $sApp & ")")
    Else
        MsgBox(BitOR($MB_ICONERROR, $MB_OK), i18nGet("error.dialog.title", "Error"), i18nGet("apps.status.download_failed", "Failed to download setup file") & " (" & $sApp & ")")
        appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("apps.status.download_failed", "Failed to download setup file"))
    EndIf
EndFunc

; Called by downloadApp() on every progress tick: keeps the window responsive and returns True to cancel
Func _ViewAppsDownloadCallback($iPercent, $iBytes, $iTotal)
    #forceref $iBytes, $iTotal
    GUICtrlSetData($idViewAppsProgressBar, $iPercent)
    If GUIGetMsg() = $GUI_EVENT_CLOSE Then $g_bViewAppsCancel = True
    Return $g_bViewAppsCancel
EndFunc

Func _ViewAppsResetSelection()
    For $i = 0 To $g_iViewAppsAppCount - 1
        _GUICtrlListView_SetItemChecked($hViewAppsTable, $i, False)
        $g_aViewAppsChecked[$i] = False
        _GUICtrlListView_SetItemText($hViewAppsTable, $i, i18nGet("apps.status.no", "No"), 3)
    Next
    GUICtrlSetData($idViewAppsShortcutCmb, i18nGet("apps.status.no", "No"))
    appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("apps.status.reset", "Reset all application selections"))
EndFunc

Func _ViewAppsDownloadAllSelected()
    Local $iSelectedCount = 0
    For $i = 0 To $g_iViewAppsAppCount - 1
        If _GUICtrlListView_GetItemChecked($hViewAppsTable, $i) Then $iSelectedCount += 1
    Next

    If $iSelectedCount = 0 Then
        appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("apps.status.no_updates", "All applications are already up to date"))
        Return
    EndIf

    _ViewAppsSetBusy(True)
    Local $iDownloaded = 0
    For $i = 0 To $g_iViewAppsAppCount - 1
        If Not _GUICtrlListView_GetItemChecked($hViewAppsTable, $i) Then ContinueLoop
        If IniRead(downloadGetConfigPath(), $g_aViewAppsAppIds[$i], "url", "") = "" Then
            ; installed from the user's own files: nothing to download
            If downloadIsAppReady($g_aViewAppsAppIds[$i]) Then
                $iDownloaded += 1
            Else
                appLog(StringReplace(i18nGet("apps.local.missing", "%1: the setup files you provide are missing from its apps folder."), "%1", $g_aViewAppsAppIds[$i]))
            EndIf
            ContinueLoop
        EndIf
        If _ViewAppsDownloadRow($i) Then $iDownloaded += 1
        If $g_bViewAppsCancel Then ExitLoop
    Next
    Local $bCanceled = $g_bViewAppsCancel
    _ViewAppsSetBusy(False)

    Local $sResult = $bCanceled ? i18nGet("apps.status.download_canceled", "Download canceled") : i18nGet("apps.status.download_batch_done", "Downloaded all selected applications successfully")
    appSetStatus(i18nGet("status.title", "Status: ") & $sResult & " (" & $iDownloaded & "/" & $iSelectedCount & ")")
EndFunc

Func _ViewAppsUpdateManifest()
    Local $iUpdated = downloadUpdateManifest()
    If $iUpdated > 0 Then
        viewAppsLoadData()
        appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("apps.status.updates_checked", "Checked for updates: updated application URLs") & " (" & $iUpdated & ")")
    Else
        appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("apps.status.no_updates", "All applications are already up to date"))
    EndIf
EndFunc

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Localization & Theming
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

Func viewAppsApplyLang()
    GUICtrlSetData($idViewAppsTitle, i18nGet("apps.title", "Customize App Installation"))
    GUICtrlSetData($hViewAppsGroup, i18nGet("apps.group.title", "Applications Installation"))
    GUICtrlSetTip($hViewAppsGroup, i18nGet("apps.group.tip", "Manage and select applications to deploy during setup"))

    GUICtrlSetData($idViewAppsAvailableLbl, i18nGet("apps.available.label", "Available Applications: "))
    GUICtrlSetTip($idViewAppsAvailableLbl, i18nGet("apps.available.tip", "List of software applications available in the library"))
    GUICtrlSetData($idViewAppsResetBtn, i18nGet("apps.btn.reset", "Reset"))
    GUICtrlSetTip($idViewAppsResetBtn, i18nGet("apps.btn.reset.tip", "Deselect all applications for installation"))

    _GUICtrlListView_SetColumn($idViewAppsTable, 0, i18nGet("apps.col.name", "Name"))
    _GUICtrlListView_SetColumn($idViewAppsTable, 1, i18nGet("apps.col.description", "Description"))
    _GUICtrlListView_SetColumn($idViewAppsTable, 2, i18nGet("apps.col.version", "Version"))
    _GUICtrlListView_SetColumn($idViewAppsTable, 3, i18nGet("apps.col.shortcut", "Shortcut"))
    _GUICtrlListView_SetColumn($idViewAppsTable, 4, i18nGet("apps.col.ready", "Ready"))

    GUICtrlSetData($idViewAppsDownloadBtn, i18nGet("apps.entry.download.btn", "Download"))
    GUICtrlSetTip($idViewAppsDownloadBtn, i18nGet("apps.entry.download.tip", "Download setup file for the selected application"))
    GUICtrlSetTip($idViewAppsProgressBar, i18nGet("apps.entry.progress.tip", "Real-time download progress for the selected application"))

    Local $sCurSc = GUICtrlRead($idViewAppsShortcutCmb)
    Local $bWasYes = ($sCurSc = "Yes" Or $sCurSc = i18nGet("apps.status.yes", "Yes"))
    GUICtrlSetData($idViewAppsShortcutCmb, "|" & i18nGet("apps.status.yes", "Yes") & "|" & i18nGet("apps.status.no", "No"), $bWasYes ? i18nGet("apps.status.yes", "Yes") : i18nGet("apps.status.no", "No"))
    GUICtrlSetTip($idViewAppsShortcutCmb, i18nGet("apps.entry.shortcut.tip", "Create desktop shortcut after installation"))

    ; Max Iteration controls
    GUICtrlSetData($idViewAppsMaxIterLbl, i18nGet("apps.maxiter.label", "Max Iteration: "))
    GUICtrlSetTip($idViewAppsMaxIterLbl, i18nGet("apps.maxiter.tip", "Maximum number of installation attempts for each application. Increasing this value may help with applications that fail to install on the first attempt."))
    GUICtrlSetTip($idViewAppsMaxIterInput, i18nGet("apps.maxiter.tip", "Maximum number of installation attempts for each application. Increasing this value may help with applications that fail to install on the first attempt."))
    GUICtrlSetTip($idViewAppsMaxIterUpDown, i18nGet("apps.maxiter.tip", "Maximum number of installation attempts for each application. Increasing this value may help with applications that fail to install on the first attempt."))

    ; Log Path controls
    GUICtrlSetData($idViewAppsLogPathLbl, i18nGet("apps.logpath.label", "Log Path: "))
    GUICtrlSetTip($idViewAppsLogPathLbl, i18nGet("apps.logpath.tip", "File path where installation logs will be saved. Changing this value may help with troubleshooting installation issues."))
    GUICtrlSetTip($idViewAppsLogPathInput, i18nGet("apps.logpath.tip", "File path where installation logs will be saved. Changing this value may help with troubleshooting installation issues."))

    ; Reload descriptions in table for current language
    Local $aApps = dataLoadCsv("apps.csv")
    If IsArray($aApps) Then
        For $j = 1 To UBound($aApps, 1) - 1
            Local $sDesc = i18nGet("apps.desc." & $aApps[$j][0], $aApps[$j][2])
            _GUICtrlListView_SetItemText($hViewAppsTable, $j - 1, $sDesc, 1)
        Next
    EndIf

    If $g_hCurrentView = $hViewApps Then viewAppsToolBar()
EndFunc

Func viewAppsToolBar()
    appToolBarSet(0, i18nGet("reset.btn.title", "Reset"), i18nGet("apps.btn.reset.tip", "Deselect all applications for installation"))
    appToolBarSet(1, i18nGet("download.btn.title", "Download"), i18nGet("apps.toolbar.download.tip", "Download setup files for all selected applications"))
    appToolBarSet(2, i18nGet("update.btn.title", "Update"), i18nGet("apps.toolbar.update.tip", "Update URLs and check for newer versions across the library"))
    appToolBarSet($iToolBarBtnCol - 2, i18nGet("save.btn.title", "Save"), i18nGet("apps.toolbar.save.tip", "Save application configuration to config.ini"))
    appToolBarSet($iToolBarBtnCol - 1, i18nGet("cancel.btn.title", "Cancel"), i18nGet("cancel.btn.tip", "Discard changes and reload saved configuration"))
EndFunc

Func viewAppsApplyTheme()
    GUISetBkColor(themeColor("main.view.bg"), $hViewApps)

    GUICtrlSetColor($idViewAppsTitle, themeColor("text.primary"))
    GUICtrlSetBkColor($idViewAppsTitle, themeColor("main.view.bg"))

    GUICtrlSetColor($idViewAppsAvailableLbl, themeColor("text.primary"))
    GUICtrlSetBkColor($idViewAppsAvailableLbl, themeColor("main.view.bg"))

    GUICtrlSetColor($idViewAppsMaxIterLbl, themeColor("text.primary"))
    GUICtrlSetBkColor($idViewAppsMaxIterLbl, themeColor("main.view.bg"))

    GUICtrlSetColor($idViewAppsLogPathLbl, themeColor("text.primary"))
    GUICtrlSetBkColor($idViewAppsLogPathLbl, themeColor("main.view.bg"))

    GUICtrlSetColor($idViewAppsMaxIterInput, themeColor("text.primary"))
    GUICtrlSetBkColor($idViewAppsMaxIterInput, themeColor("main.view.bg"))

    GUICtrlSetColor($idViewAppsLogPathInput, themeColor("text.primary"))
    GUICtrlSetBkColor($idViewAppsLogPathInput, themeColor("main.view.bg"))

    uiStyleTable($idViewAppsTable)
    _GUICtrlListView_SetTextColor($idViewAppsTable, themeColor("text.primary"))
    _GUICtrlListView_SetTextBkColor($idViewAppsTable, themeColor("main.view.bg"))
    _GUICtrlListView_SetBkColor($idViewAppsTable, themeColor("main.view.bg"))
EndFunc

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Event Handling
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

Func viewAppsHandleEvent($idMsg)
    ; Ticks made with the keyboard raise no event, so the check marks are compared a few times a second
    If TimerDiff($g_hViewAppsSyncTimer) > 250 Then
        _ViewAppsSyncChecks()
        $g_hViewAppsSyncTimer = TimerInit()
    EndIf

    Switch $idMsg
        ; In-View Reset Button
        Case $idViewAppsResetBtn
            _ViewAppsResetSelection()

        ; Table selection
        Case $idViewAppsTable
            _ViewAppsSyncChecks()
            _ViewAppsOnSelectRow()

        ; Single app download button
        Case $idViewAppsDownloadBtn
            _ViewAppsDownloadSelectedRow()

        ; Shortcut combo change
        Case $idViewAppsShortcutCmb
            If $g_iViewAppsSelectedRow >= 0 And $g_iViewAppsSelectedRow < $g_iViewAppsAppCount Then
                Local $sNewSc = GUICtrlRead($idViewAppsShortcutCmb)
                _GUICtrlListView_SetItemText($hViewAppsTable, $g_iViewAppsSelectedRow, $sNewSc, 3)
            EndIf

        ; Toolbar Button 0: [Reset]
        Case $a_idToolBarBtn[0]
            _ViewAppsResetSelection()

        ; Toolbar Button 1: [Download]
        Case $a_idToolBarBtn[1]
            _ViewAppsDownloadAllSelected()

        ; Toolbar Button 2: [Update]
        Case $a_idToolBarBtn[2]
            _ViewAppsUpdateManifest()

        ; Toolbar Button 6: [Save]
        Case $a_idToolBarBtn[$iToolBarBtnCol - 2]
            If viewAppsSaveData() Then
                appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("apps.status.saved", "Saved application configuration successfully"))
            Else
                appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("status.error", "Error"))
            EndIf

        ; Toolbar Button 7: [Cancel]
        Case $a_idToolBarBtn[$iToolBarBtnCol - 1]
            viewAppsLoadData()
            appSetStatus(i18nGet("status.title", "Status: ") & i18nGet("apps.status.canceled", "Reverted application selections to saved configuration"))
    EndSwitch
EndFunc