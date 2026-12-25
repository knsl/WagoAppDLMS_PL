// Mirrors a plaintext APDU to the debug tap if enabled.
METHOD PRIVATE privTapApdu
VAR_INPUT
    eRecord : eDlmsTapRecord;
    pData : POINTER TO BYTE;
    uiLength : UINT;
END_VAR

IF pTap <> 0 AND xTapPlaintext THEN
    pTap^.mWrite(eRecord := eRecord, pData := pData, uiLength := uiLength);
END_IF

END_METHOD
