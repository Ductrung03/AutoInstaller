;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; File:     gui/modules/xml.au3
; Author:   1172005thinh
; Repo:     github.com/1172005thinh/AutoInstaller
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Includes
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

#include-once

; Libraries
#include <FileConstants.au3>

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Const
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

Global Const $rUnattendDir = @ScriptDir & "/unattend/"
Global Const $rUnattendSampleXml = $rUnattendDir & "sample.xml"
Global Const $rUnattendAutoXml = $rUnattendDir & "AutoInstaller.xml"

; XPath roots of the unattend components this project reads and writes
Global Const $XP_PE_SETUP = "//u:settings[@pass='windowsPE']/u:component[@name='Microsoft-Windows-Setup']"
Global Const $XP_PE_INTL = "//u:settings[@pass='windowsPE']/u:component[@name='Microsoft-Windows-International-Core-WinPE']"
Global Const $XP_SPEC_SHELL = "//u:settings[@pass='specialize']/u:component[@name='Microsoft-Windows-Shell-Setup']"
Global Const $XP_OOBE_INTL = "//u:settings[@pass='oobeSystem']/u:component[@name='Microsoft-Windows-International-Core']"
Global Const $XP_OOBE_SHELL = "//u:settings[@pass='oobeSystem']/u:component[@name='Microsoft-Windows-Shell-Setup']"

; Dictionary keys of the Windows 11 setup checks that can be bypassed, and of the OOBE pages that can be hidden
Global Const $g_aBypassKeys[6] = ["BypassTPMCheck", "BypassRAMCheck", "BypassSecureBootCheck", "BypassCPUCheck", "BypassStorageCheck", "BypassDiskCheck"]
Global Const $g_aOOBEHideKeys[4] = ["HideEULAPage", "HideLocalAccountScreen", "HideOnlineAccountScreens", "HideWirelessSetupInOOBE"]

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Modules/XML
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

; Ensure AutoInstaller.xml exists by copying sample.xml if missing
Func xmlEnsureFile()
    If Not FileExists($rUnattendAutoXml) And FileExists($rUnattendSampleXml) Then
        FileCopy($rUnattendSampleXml, $rUnattendAutoXml, $FC_CREATEPATH)
    EndIf
    Return FileExists($rUnattendAutoXml)
EndFunc

; Initialize and configure MSXML2.DOMDocument object
Func xmlCreateDoc()
    Local $oDoc = ObjCreate("MSXML2.DOMDocument.6.0")
    If Not IsObj($oDoc) Then
        $oDoc = ObjCreate("MSXML2.DOMDocument")
    EndIf
    If IsObj($oDoc) Then
        $oDoc.async = False
        $oDoc.preserveWhiteSpace = True
        $oDoc.setProperty("SelectionNamespaces", "xmlns:u='urn:schemas-microsoft-com:unattend' xmlns:wcm='http://schemas.microsoft.com/WMIConfig/2002/State'")
    EndIf
    Return $oDoc
EndFunc

; Get node text safely
Func _xmlGetText($oDoc, $sXPath, $sDefault = "")
    Local $oNode = $oDoc.selectSingleNode($sXPath)
    If IsObj($oNode) Then Return $oNode.text
    Return $sDefault
EndFunc

; Set node text safely
Func _xmlSetText($oDoc, $sXPath, $sText)
    Local $oNode = $oDoc.selectSingleNode($sXPath)
    If IsObj($oNode) Then
        $oNode.text = $sText
        Return True
    EndIf
    Return False
EndFunc

; Remove the first node matching an XPath
Func _xmlRemoveNode($oDoc, $sXPath)
    Local $oNode = $oDoc.selectSingleNode($sXPath)
    If Not IsObj($oNode) Then Return False
    $oNode.parentNode.removeChild($oNode)
    Return True
EndFunc

; Validate XML file format and root unattend node
Func xmlIsValid($sFilePath)
    If Not FileExists($sFilePath) Then Return False
    Local $oDoc = xmlCreateDoc()
    If Not IsObj($oDoc) Then Return False
    If Not $oDoc.load($sFilePath) Then Return False
    Local $oRoot = $oDoc.documentElement
    If Not IsObj($oRoot) Then Return False
    If $oRoot.baseName <> "unattend" Then Return False
    Return True
EndFunc

; Helper to create an element in unattend namespace with optional wcm:action attribute
Func _xmlCreateElement($oDoc, $sTagName, $sText = "", $sWcmAction = "")
    Local $oNode = $oDoc.createNode(1, $sTagName, "urn:schemas-microsoft-com:unattend")
    If $sWcmAction <> "" Then
        Local $oAttr = $oDoc.createNode(2, "wcm:action", "http://schemas.microsoft.com/WMIConfig/2002/State")
        $oAttr.value = $sWcmAction
        $oNode.setAttributeNode($oAttr)
    EndIf
    If $sText <> "" Then $oNode.text = $sText
    Return $oNode
EndFunc
