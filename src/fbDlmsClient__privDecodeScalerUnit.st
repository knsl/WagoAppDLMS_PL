// scaler_unit ::= structure { scaler: integer, unit: enum } = 02 02 0F sc 16 un (Blue Book Ed.14, 4.3.2)
METHOD PRIVATE privDecodeScalerUnit : BOOL
VAR_INPUT
    pData : POINTER TO BYTE;
    uiLength : UINT;
END_VAR
VAR_IN_OUT
    stValue : typDlmsValue;
END_VAR

privDecodeScalerUnit := FALSE;
IF pData = 0 OR uiLength < 6 THEN
    RETURN;
END_IF
IF pData[0] <> eDlmsDataTag.STRUCTURE OR pData[1] <> 2 OR pData[2] <> eDlmsDataTag.INTEGER OR pData[4] <> eDlmsDataTag.ENUM_DATA THEN
    RETURN;
END_IF
stValue.siScaler := BYTE_TO_SINT(pData[3]);
stValue.usiUnit := BYTE_TO_USINT(pData[5]);
stValue.xScalerUnitValid := TRUE;
privDecodeScalerUnit := TRUE;

END_METHOD
