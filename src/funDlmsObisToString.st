// Formats a logical name (6 bytes) as 'A.B.C.D.E.F'.
FUNCTION funDlmsObisToString : STRING(23)
VAR_INPUT
    pObis : POINTER TO ARRAY[0..5] OF BYTE;
END_VAR
VAR
    sResult : STRING(23);
    uiIndex : UINT;
END_VAR

sResult := '';
IF pObis <> 0 THEN
    FOR uiIndex := 0 TO 5 DO
        IF uiIndex > 0 THEN
            sResult := CONCAT(sResult, '.');
        END_IF
        sResult := CONCAT(sResult, USINT_TO_STRING(BYTE_TO_USINT(pObis^[uiIndex])));
    END_FOR
END_IF
funDlmsObisToString := sResult;

END_FUNCTION
