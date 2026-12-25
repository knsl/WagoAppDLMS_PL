// Formats COSEM date-time (12 bytes), date (5 bytes) or time (4 bytes) (Blue Book Ed.14, 4.1.6.1)
// as 'YYYY-MM-DD hh:mm:ss', 'YYYY-MM-DD' or 'hh:mm:ss'. Not specified fields are printed as '*'.
// For date-time the deviation (minutes) is appended when specified, e.g. ' dev=-60'.
FUNCTION funDlmsDateTimeToString : STRING(40)
VAR_INPUT
    pData : POINTER TO BYTE;
    eKind : eDlmsDataTag;
END_VAR
VAR
    sResult : STRING(40);
    uiYear : UINT;
    uiTimeOffset : UINT;
    iDeviation : INT;
    xDate : BOOL;
    xTime : BOOL;
END_VAR

sResult := '';
IF pData = 0 THEN
    funDlmsDateTimeToString := sResult;
    RETURN;
END_IF

xDate := eKind = eDlmsDataTag.DATE_TIME_DATA OR eKind = eDlmsDataTag.DATE_DATA;
xTime := eKind = eDlmsDataTag.DATE_TIME_DATA OR eKind = eDlmsDataTag.TIME_DATA;
uiTimeOffset := SEL(eKind = eDlmsDataTag.TIME_DATA, 5, 0);

IF xDate THEN
    uiYear := WORD_TO_UINT(SHL(BYTE_TO_WORD(pData[0]), 8) OR BYTE_TO_WORD(pData[1]));
    sResult := CONCAT(funDlmsFormatNumber(uiYear, 4, uiYear = 16#FFFF), '-');
    sResult := CONCAT(sResult, funDlmsFormatNumber(BYTE_TO_UINT(pData[2]), 2, pData[2] >= 16#FD));
    sResult := CONCAT(sResult, '-');
    sResult := CONCAT(sResult, funDlmsFormatNumber(BYTE_TO_UINT(pData[3]), 2, pData[3] >= 16#FD));
END_IF

IF xTime THEN
    IF xDate THEN
        sResult := CONCAT(sResult, ' ');
    END_IF
    sResult := CONCAT(sResult, funDlmsFormatNumber(BYTE_TO_UINT(pData[uiTimeOffset]), 2, pData[uiTimeOffset] = 16#FF));
    sResult := CONCAT(sResult, ':');
    sResult := CONCAT(sResult, funDlmsFormatNumber(BYTE_TO_UINT(pData[uiTimeOffset + 1]), 2, pData[uiTimeOffset + 1] = 16#FF));
    sResult := CONCAT(sResult, ':');
    sResult := CONCAT(sResult, funDlmsFormatNumber(BYTE_TO_UINT(pData[uiTimeOffset + 2]), 2, pData[uiTimeOffset + 2] = 16#FF));
END_IF

IF eKind = eDlmsDataTag.DATE_TIME_DATA THEN
    // deviation 0x8000 = not specified
    IF pData[9] <> 16#80 OR pData[10] <> 16#00 THEN
        iDeviation := WORD_TO_INT(SHL(BYTE_TO_WORD(pData[9]), 8) OR BYTE_TO_WORD(pData[10]));
        sResult := CONCAT(sResult, ' dev=');
        sResult := CONCAT(sResult, INT_TO_STRING(iDeviation));
    END_IF
END_IF

funDlmsDateTimeToString := sResult;

END_FUNCTION
