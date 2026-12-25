METHOD PRIVATE privLog
VAR_INPUT
    sText : STRING(200);
END_VAR

sLastEvent := sText;
IF pTap <> 0 THEN
    pTap^.mWriteText(eRecord := eDlmsTapRecord.EVENT, sText := sText);
END_IF

END_METHOD
