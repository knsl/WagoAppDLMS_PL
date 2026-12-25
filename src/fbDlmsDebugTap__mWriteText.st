// Queues a text record (event or info).
METHOD mWriteText : BOOL
VAR_INPUT
    eRecord : eDlmsTapRecord;
    sText : STRING(200);
END_VAR

mWriteText := mWrite(eRecord := eRecord, pData := ADR(sText), uiLength := INT_TO_UINT(LEN(sText)));

END_METHOD
