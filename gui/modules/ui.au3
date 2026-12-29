;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; File:     gui/modules/ui.au3
; Author:   1172005thinh
; Repo:     github.com/1172005thinh/AutoInstaller
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Includes
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

#include-once

; Libraries
#include <GUIConstantsEx.au3>
#include <StaticConstants.au3>
#include <WindowsConstants.au3>

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Const
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

; Flat widgets drawn with labels: buttons, cards and sidebar entries (the native controls cannot be restyled)
Global Const $UI_FONT = "Segoe UI"
Global Const $UI_ICON_FONT = "Segoe MDL2 Assets"

Global Const $UI_BTN_SECONDARY = 0
Global Const $UI_BTN_PRIMARY = 1

Global Const $UI_MAX_BTN = 160
Global Const $UI_MAX_CARD = 48
Global Const $UI_MAX_NAV = 16

; Button registry columns
Global Enum $UI_B_ID, $UI_B_HWND, $UI_B_KIND, $UI_B_STATE, $UI_B_COUNT
Global $g_aUiBtn[$UI_MAX_BTN][$UI_B_COUNT]
Global $g_iUiBtnCount = 0

; Card registry: border, fill, title
Global $g_aUiCard[$UI_MAX_CARD][3]
Global $g_iUiCardCount = 0

; Sidebar entries: background, accent bar, icon, text (+ the window handles of the three clickable parts)
Global Enum $UI_N_BG, $UI_N_BAR, $UI_N_ICON, $UI_N_TEXT, $UI_N_HBG, $UI_N_HICON, $UI_N_HTEXT, $UI_N_COUNT
Global $g_aUiNav[$UI_MAX_NAV][$UI_N_COUNT]
Global $g_iUiNavCount = 0
Global $g_iUiNavActive = -1
Global $g_iUiNavHover = -1

Global $g_hUiLastHover = 0
Global $g_hUiRefreshTimer = TimerInit()

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Modules/UI - rounded corners
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

; The window region of a control is reset when its GUI window is shown, so the shapes are only recorded here
; and applied by uiApplyRegions() once the windows are visible (after the first show and on every view change)
Global Const $UI_MAX_ROUND = 600
Global $g_aUiRound[$UI_MAX_ROUND][4]
Global $g_iUiRoundCount = 0

; Round the corners of a label of $iW x $iH with radius $iR
Func _uiRound($id, $iW, $iH, $iR)
    If $g_iUiRoundCount >= $UI_MAX_ROUND Then Return
    $g_aUiRound[$g_iUiRoundCount][0] = $id
    $g_aUiRound[$g_iUiRoundCount][1] = $iW
    $g_aUiRound[$g_iUiRoundCount][2] = $iH
    $g_aUiRound[$g_iUiRoundCount][3] = $iR
    $g_iUiRoundCount += 1
EndFunc

; Ask for the regions to be applied from the main loop a moment from now: showing a window completes
; asynchronously and would reset regions set right after GUISetState
Global $g_hUiRegionTimer = 0
Func uiRequestRegions()
    $g_hUiRegionTimer = TimerInit()
EndFunc

; Clip every recorded control to its rounded rectangle (the window region)
Func uiApplyRegions()
    For $i = 0 To $g_iUiRoundCount - 1
        Local $hCtrl = GUICtrlGetHandle($g_aUiRound[$i][0])
        If Not IsHWnd($hCtrl) Then ContinueLoop
        Local $iR2 = $g_aUiRound[$i][3] * 2
        Local $aRgn = DllCall("gdi32.dll", "handle", "CreateRoundRectRgn", "int", 0, "int", 0, "int", $g_aUiRound[$i][1] + 1, "int", $g_aUiRound[$i][2] + 1, "int", $iR2, "int", $iR2)
        If @error Or Not IsArray($aRgn) Then ContinueLoop
        DllCall("user32.dll", "int", "SetWindowRgn", "hwnd", $hCtrl, "handle", $aRgn[0], "bool", True)
    Next
EndFunc

; Keep decorative labels behind interactive controls. Static labels can still win the
; child-window hit test even when disabled, so explicitly move them to the bottom
; of their canvas z-order after creation.
Func _uiSendToBack($id)
    Local $hCtrl = GUICtrlGetHandle($id)
    If Not IsHWnd($hCtrl) Then Return
    DllCall("user32.dll", "bool", "SetWindowPos", "hwnd", $hCtrl, "hwnd", 1, _
        "int", 0, "int", 0, "int", 0, "int", 0, _
        "uint", BitOR(0x0001, 0x0002, 0x0010, 0x0040))
EndFunc

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Modules/UI - colors
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

; Colors of a button for its kind and state ($iState: 0 normal, 1 hover, 2 disabled)
Func _uiBtnColors($iKind, $iState, ByRef $iBg, ByRef $iFg)
    If $iKind = $UI_BTN_PRIMARY Then
        $iBg = ($iState = 1) ? themeColor("ui.accent.hover") : themeColor("ui.accent")
        $iFg = themeColor("ui.accent.text")
        If $iState = 2 Then
            $iBg = themeColor("ui.btn.bg")
            $iFg = themeColor("ui.btn.disabled.text")
        EndIf
    Else
        $iBg = ($iState = 1) ? themeColor("ui.btn.hover") : themeColor("ui.btn.bg")
        $iFg = ($iState = 2) ? themeColor("ui.btn.disabled.text") : themeColor("ui.btn.text")
    EndIf
EndFunc

Func _uiPaintBtn($i, $iState)
    Local $iBg, $iFg
    _uiBtnColors($g_aUiBtn[$i][$UI_B_KIND], $iState, $iBg, $iFg)
    Local $id = $g_aUiBtn[$i][$UI_B_ID]
    GUICtrlSetBkColor($id, $iBg)
    GUICtrlSetColor($id, $iFg)
    $g_aUiBtn[$i][$UI_B_STATE] = $iState
EndFunc

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Modules/UI - buttons
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

; Drop-in replacement for GUICtrlCreateButton: a flat button with hover and disabled colors
Func uiButton($sText, $iX, $iY, $iW, $iH, $iKind = 0)
    Local $id = GUICtrlCreateLabel($sText, $iX, $iY, $iW, $iH, BitOR($SS_CENTER, $SS_CENTERIMAGE, $SS_NOTIFY))
    GUICtrlSetFont($id, 9, $iKind = $UI_BTN_PRIMARY ? 700 : 400, 0, $UI_FONT)
    GUICtrlSetCursor($id, 0)
    _uiRound($id, $iW, $iH, 9)
    If $g_iUiBtnCount < $UI_MAX_BTN Then
        Local $n = $g_iUiBtnCount
        $g_aUiBtn[$n][$UI_B_ID] = $id
        $g_aUiBtn[$n][$UI_B_HWND] = GUICtrlGetHandle($id)
        $g_aUiBtn[$n][$UI_B_KIND] = $iKind
        $g_iUiBtnCount += 1
        _uiPaintBtn($n, 0)
    EndIf
    Return $id
EndFunc

Func _uiFindBtn($id)
    For $i = 0 To $g_iUiBtnCount - 1
        If $g_aUiBtn[$i][$UI_B_ID] = $id Then Return $i
    Next
    Return -1
EndFunc

Func uiSetKind($id, $iKind)
    Local $i = _uiFindBtn($id)
    If $i < 0 Then Return
    $g_aUiBtn[$i][$UI_B_KIND] = $iKind
    GUICtrlSetFont($id, 9, $iKind = $UI_BTN_PRIMARY ? 700 : 400, 0, $UI_FONT)
    _uiPaintBtn($i, 0)
EndFunc

; Hide or show a button (the label is the whole widget)
; Explorer look for a list view (flat header, soft selection) and double buffering against flicker
Func uiStyleTable($id)
    Local $hList = GUICtrlGetHandle($id)
    If Not IsHWnd($hList) Then Return
    DllCall("uxtheme.dll", "long", "SetWindowTheme", "hwnd", $hList, "wstr", "Explorer", "ptr", 0)
    DllCall("user32.dll", "lresult", "SendMessageW", "hwnd", $hList, "uint", 0x1036, "wparam", 0x10000, "lparam", 0x10000)
EndFunc

Func uiSetVisible($id, $bVisible)
    GUICtrlSetState($id, $bVisible ? $GUI_SHOW : $GUI_HIDE)
EndFunc

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Modules/UI - cards
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

; Drop-in replacement for GUICtrlCreateGroup: a bordered card with its title inside. The native group is kept
; (hidden) so the radio buttons created after it still form their own set. Returns the title label, which is
; what the views fill with the group text.
Func uiCard($sTitle, $iX, $iY, $iW, $iH)
    Local $idBorder = GUICtrlCreateLabel("", $iX, $iY, $iW, $iH)
    Local $idFill = GUICtrlCreateLabel("", $iX + 1, $iY + 1, $iW - 2, $iH - 2)
    ; Decorative backgrounds must not intercept mouse clicks on the controls inside the card.
    GUICtrlSetState($idBorder, $GUI_DISABLE)
    GUICtrlSetState($idFill, $GUI_DISABLE)
    _uiSendToBack($idBorder)
    _uiSendToBack($idFill)
    _uiRound($idBorder, $iW, $iH, 14)
    _uiRound($idFill, $iW - 2, $iH - 2, 13)
    ; Only the creation order matters for the grouping, so the group is a hidden 1x1 control
    Local $idGroup = GUICtrlCreateGroup("", $iX, $iY, 1, 1)
    GUICtrlSetState($idGroup, $GUI_HIDE)
    Local $idTitle = GUICtrlCreateLabel($sTitle, $iX + 12, $iY + 6, $iW - 24, 18)
    GUICtrlSetFont($idTitle, 9, 700, 0, $UI_FONT)
    If $g_iUiCardCount < $UI_MAX_CARD Then
        $g_aUiCard[$g_iUiCardCount][0] = $idBorder
        $g_aUiCard[$g_iUiCardCount][1] = $idFill
        $g_aUiCard[$g_iUiCardCount][2] = $idTitle
        $g_iUiCardCount += 1
    EndIf
    _uiPaintCard($idBorder, $idFill, $idTitle)
    Return $idTitle
EndFunc

; Close a card (replaces GUICtrlCreateGroup("", -99, -99, -99, -99), whose control would show up as a stray frame)
Func uiCardEnd()
    Local $idEnd = GUICtrlCreateGroup("", -99, -99, -99, -99)
    GUICtrlSetState($idEnd, $GUI_HIDE)
EndFunc

Func _uiPaintCard($idBorder, $idFill, $idTitle)
    GUICtrlSetBkColor($idBorder, themeColor("ui.card.border"))
    GUICtrlSetBkColor($idFill, themeColor("main.view.bg"))
    GUICtrlSetBkColor($idTitle, themeColor("main.view.bg"))
    GUICtrlSetColor($idTitle, themeColor("text.primary"))
EndFunc

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Modules/UI - sidebar entries
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

; A sidebar entry: icon glyph and caption on a highlight bar. Returns its index.
Func uiNavItem($sGlyph, $sText, $iX, $iY, $iW, $iH)
    If $g_iUiNavCount >= $UI_MAX_NAV Then Return -1
    Local $n = $g_iUiNavCount
    Local $idBg = GUICtrlCreateLabel("", $iX, $iY, $iW, $iH, $SS_NOTIFY)
    _uiRound($idBg, $iW, $iH, 11)
    Local $idBar = GUICtrlCreateLabel("", $iX, $iY + 8, 3, $iH - 16)
    Local $idIcon = GUICtrlCreateLabel($sGlyph, $iX + 12, $iY, 30, $iH, BitOR($SS_CENTER, $SS_CENTERIMAGE, $SS_NOTIFY))
    GUICtrlSetFont($idIcon, 12, 400, 0, $UI_ICON_FONT)
    Local $idText = GUICtrlCreateLabel($sText, $iX + 48, $iY, $iW - 56, $iH, BitOR($SS_CENTERIMAGE, $SS_NOTIFY))
    GUICtrlSetFont($idText, 10, 500, 0, $UI_FONT)
    GUICtrlSetCursor($idBg, 0)
    GUICtrlSetCursor($idIcon, 0)
    GUICtrlSetCursor($idText, 0)
    $g_aUiNav[$n][$UI_N_BG] = $idBg
    $g_aUiNav[$n][$UI_N_BAR] = $idBar
    $g_aUiNav[$n][$UI_N_ICON] = $idIcon
    $g_aUiNav[$n][$UI_N_TEXT] = $idText
    $g_aUiNav[$n][$UI_N_HBG] = GUICtrlGetHandle($idBg)
    $g_aUiNav[$n][$UI_N_HICON] = GUICtrlGetHandle($idIcon)
    $g_aUiNav[$n][$UI_N_HTEXT] = GUICtrlGetHandle($idText)
    $g_iUiNavCount += 1
    _uiPaintNav($n)
    Return $n
EndFunc

Func uiNavSetText($iIdx, $sText)
    If $iIdx >= 0 And $iIdx < $g_iUiNavCount Then GUICtrlSetData($g_aUiNav[$iIdx][$UI_N_TEXT], $sText)
EndFunc

; Index of the sidebar entry a click belongs to, -1 for none
Func uiNavHit($idMsg)
    If $idMsg <= 0 Then Return -1
    For $i = 0 To $g_iUiNavCount - 1
        If $idMsg = $g_aUiNav[$i][$UI_N_BG] Or $idMsg = $g_aUiNav[$i][$UI_N_ICON] Or $idMsg = $g_aUiNav[$i][$UI_N_TEXT] Then Return $i
    Next
    Return -1
EndFunc

Func uiNavSetActive($iIdx)
    Local $iOld = $g_iUiNavActive
    $g_iUiNavActive = $iIdx
    If $iOld >= 0 And $iOld < $g_iUiNavCount Then _uiPaintNav($iOld)
    If $iIdx >= 0 And $iIdx < $g_iUiNavCount Then _uiPaintNav($iIdx)
EndFunc

Func _uiPaintNav($i)
    Local $bActive = ($i = $g_iUiNavActive)
    Local $bHover = ($i = $g_iUiNavHover)
    Local $iBg = themeColor("ui.side.bg")
    If $bActive Then
        $iBg = themeColor("ui.side.active")
    ElseIf $bHover Then
        $iBg = themeColor("ui.side.hover")
    EndIf
    Local $iFg = $bActive ? themeColor("ui.side.active.text") : themeColor("ui.side.text")
    GUICtrlSetBkColor($g_aUiNav[$i][$UI_N_BG], $iBg)
    GUICtrlSetBkColor($g_aUiNav[$i][$UI_N_ICON], $iBg)
    GUICtrlSetBkColor($g_aUiNav[$i][$UI_N_TEXT], $iBg)
    GUICtrlSetColor($g_aUiNav[$i][$UI_N_ICON], $bActive ? themeColor("ui.accent.side") : $iFg)
    GUICtrlSetColor($g_aUiNav[$i][$UI_N_TEXT], $iFg)
    GUICtrlSetBkColor($g_aUiNav[$i][$UI_N_BAR], themeColor("ui.accent.side"))
    GUICtrlSetState($g_aUiNav[$i][$UI_N_BAR], $bActive ? $GUI_SHOW : $GUI_HIDE)
EndFunc

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Modules/UI - theme and hover
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

; Repaint every widget after the theme changed
Func uiApplyTheme()
    For $i = 0 To $g_iUiBtnCount - 1
        _uiPaintBtn($i, 0)
    Next
    For $i = 0 To $g_iUiCardCount - 1
        _uiPaintCard($g_aUiCard[$i][0], $g_aUiCard[$i][1], $g_aUiCard[$i][2])
    Next
    For $i = 0 To $g_iUiNavCount - 1
        _uiPaintNav($i)
    Next
EndFunc

Func _uiWindowUnderCursor()
    Local $aPos = MouseGetPos()
    If @error Then Return 0
    ; POINT by value on x64: x in the low 32 bits, y in the high 32 bits (BitShift is 32-bit, so multiply instead)
    Local $iPacked = BitAND($aPos[0], 0xFFFFFFFF) + $aPos[1] * 4294967296
    Local $aRet = DllCall("user32.dll", "hwnd", "WindowFromPoint", "int64", $iPacked)
    If @error Or Not IsArray($aRet) Then Return 0
    Return $aRet[0]
EndFunc

; Call from the main loop: hover colors, and the disabled look of buttons whose state was changed with GUICtrlSetState
Func uiTick()
    If $g_hUiRegionTimer <> 0 And TimerDiff($g_hUiRegionTimer) > 150 Then
        $g_hUiRegionTimer = 0
        uiApplyRegions()
    EndIf
    Local $hWnd = _uiWindowUnderCursor()
    Local $bRefresh = (TimerDiff($g_hUiRefreshTimer) > 300)

    If $hWnd <> $g_hUiLastHover Or $bRefresh Then
        $g_hUiLastHover = $hWnd
        For $i = 0 To $g_iUiBtnCount - 1
            Local $iState = 0
            If BitAND(GUICtrlGetState($g_aUiBtn[$i][$UI_B_ID]), $GUI_DISABLE) Then
                $iState = 2
            ElseIf $hWnd <> 0 And $hWnd = $g_aUiBtn[$i][$UI_B_HWND] Then
                $iState = 1
            EndIf
            If $iState <> $g_aUiBtn[$i][$UI_B_STATE] Then _uiPaintBtn($i, $iState)
        Next

        Local $iNavHover = -1
        For $i = 0 To $g_iUiNavCount - 1
            If $hWnd <> 0 And ($hWnd = $g_aUiNav[$i][$UI_N_HBG] Or $hWnd = $g_aUiNav[$i][$UI_N_HICON] Or $hWnd = $g_aUiNav[$i][$UI_N_HTEXT]) Then $iNavHover = $i
        Next
        If $iNavHover <> $g_iUiNavHover Then
            Local $iPrev = $g_iUiNavHover
            $g_iUiNavHover = $iNavHover
            If $iPrev >= 0 Then _uiPaintNav($iPrev)
            If $iNavHover >= 0 Then _uiPaintNav($iNavHover)
        EndIf
        If $bRefresh Then $g_hUiRefreshTimer = TimerInit()
    EndIf
EndFunc
