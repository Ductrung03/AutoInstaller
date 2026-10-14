;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; File:     gui/modules/ini.au3
; Author:   1172005thinh
; Repo:     github.com/1172005thinh/AutoInstaller
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

#include-once

; Libraries
#include <FileConstants.au3>

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Const
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

Global Const $rRunConfigPath = @ScriptDir & "\config.ini"

; Row layout of iniLoadOptions()
Global Enum $INI_SECTION, $INI_KEY, $INI_VALUE, $INI_DESC, $INI_CHOICES, $INI_COLS

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Modules/Ini
;
; Reads and edits the UTF-8 configuration files whose options are documented by comment lines
; (confwin/config.ini). AutoIt's own Ini* functions read such files as ANSI and would damage
; non-ASCII values, so the file is edited line by line instead.
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

; Boolean option of a simple ANSI config such as the root config.ini
Func iniReadBool($sPath, $sSection, $sKey, $bDefault = True)
    Return StringLower(IniRead($sPath, $sSection, $sKey, $bDefault ? "true" : "false")) = "true"
EndFunc

Func iniWriteBool($sPath, $sSection, $sKey, $bValue)
    IniWrite($sPath, $sSection, $sKey, $bValue ? "true" : "false")
EndFunc

; Read the file as lines (UTF-8, BOM removed); returns 0 when it cannot be read
Func _iniReadLines($sPath)
    Local $hFile = FileOpen($sPath, BitOR($FO_READ, $FO_UTF8_NOBOM))
    If $hFile = -1 Then Return 0
    Local $sText = FileRead($hFile)
    FileClose($hFile)
    Return StringSplit(StringStripCR($sText), @LF, 2)
EndFunc

; Strip the trailing ";" statement terminator and surrounding quotes of a value
Func _iniCleanValue($sValue)
    $sValue = StringStripWS($sValue, 3)
    If StringRight($sValue, 1) = ";" Then $sValue = StringStripWS(StringTrimRight($sValue, 1), 3)
    Return $sValue
EndFunc

; Options of a commented config file as a 2D array [section, key, value, description, choices]:
;   "# 3. Description"        becomes the description of the next option
;   "# Options: a | b | c"    becomes the choices (quotes removed, "(note)" suffixes dropped)
; Returns 0 when the file cannot be read.
Func iniLoadOptions($sPath)
    Local $aLines = _iniReadLines($sPath)
    If Not IsArray($aLines) Then Return 0

    Local $aRows[UBound($aLines)][$INI_COLS]
    Local $iCount = 0
    Local $sSection = "", $sDesc = "", $sChoices = ""

    For $i = 0 To UBound($aLines) - 1
        Local $sLine = StringStripWS($aLines[$i], 3)
        If $sLine = "" Then ContinueLoop

        If StringLeft($sLine, 1) = "#" Then
            Local $sComment = StringStripWS(StringTrimLeft($sLine, 1), 3)
            If StringRegExp($sComment, "^\d+\.\s") Then
                $sDesc = StringRegExpReplace($sComment, "^\d+\.\s*", "")
                $sChoices = ""
            ElseIf StringLeft($sComment, 8) = "Options:" Then
                Local $aParts = StringSplit(StringStripWS(StringTrimLeft($sComment, 8), 3), "|", 2)
                $sChoices = ""
                For $sPart In $aParts
                    $sPart = StringStripWS(StringRegExpReplace($sPart, "\s*\(.*\)\s*$", ""), 3)
                    $sPart = StringReplace($sPart, '"', "")
                    If $sPart <> "" Then $sChoices &= ($sChoices = "" ? "" : "|") & $sPart
                Next
            EndIf
            ContinueLoop
        EndIf

        If StringLeft($sLine, 1) = "[" And StringRight($sLine, 1) = "]" Then
            $sSection = StringTrimRight(StringTrimLeft($sLine, 1), 1)
            $sDesc = ""
            $sChoices = ""
            ContinueLoop
        EndIf

        Local $iEq = StringInStr($sLine, "=")
        If $iEq < 2 Then ContinueLoop
        $aRows[$iCount][$INI_SECTION] = $sSection
        $aRows[$iCount][$INI_KEY] = StringStripWS(StringLeft($sLine, $iEq - 1), 3)
        $aRows[$iCount][$INI_VALUE] = _iniCleanValue(StringMid($sLine, $iEq + 1))
        $aRows[$iCount][$INI_DESC] = $sDesc
        $aRows[$iCount][$INI_CHOICES] = $sChoices
        $iCount += 1
        $sDesc = ""
        $sChoices = ""
    Next

    If $iCount = 0 Then Return 0
    ReDim $aRows[$iCount][$INI_COLS]
    Return $aRows
EndFunc

; Set one value in place, keeping comments, order, encoding (UTF-8 with BOM) and the ";" terminator style
Func iniSetValue($sPath, $sSection, $sKey, $sValue)
    Local $aLines = _iniReadLines($sPath)
    If Not IsArray($aLines) Then Return False

    Local $sCurrent = ""
    Local $bFound = False
    For $i = 0 To UBound($aLines) - 1
        Local $sLine = StringStripWS($aLines[$i], 3)
        If StringLeft($sLine, 1) = "[" And StringRight($sLine, 1) = "]" Then
            $sCurrent = StringTrimRight(StringTrimLeft($sLine, 1), 1)
        ElseIf $sCurrent = $sSection And StringLeft($sLine, 1) <> "#" Then
            Local $iEq = StringInStr($sLine, "=")
            If $iEq > 1 And StringStripWS(StringLeft($sLine, $iEq - 1), 3) = $sKey Then
                Local $sTail = (StringRight(StringStripWS(StringMid($sLine, $iEq + 1), 3), 1) = ";") ? ";" : ""
                $aLines[$i] = $sKey & "=" & $sValue & $sTail
                $bFound = True
                ExitLoop
            EndIf
        EndIf
    Next
    If Not $bFound Then Return False

    Local $sOut = ""
    For $i = 0 To UBound($aLines) - 1
        $sOut &= $aLines[$i] & ($i < UBound($aLines) - 1 ? @CRLF : "")
    Next
    Local $hFile = FileOpen($sPath, BitOR($FO_OVERWRITE, $FO_UTF8))
    If $hFile = -1 Then Return False
    FileWrite($hFile, $sOut)
    FileClose($hFile)
    Return True
EndFunc
