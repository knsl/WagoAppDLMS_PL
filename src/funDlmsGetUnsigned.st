// Reads an unsigned big-endian integer of 1..8 bytes.
FUNCTION funDlmsGetUnsigned : ULINT
VAR_INPUT
    pData : POINTER TO BYTE;
    usiCount : USINT;
END_VAR
VAR
    usiIndex : USINT;
    ulValue : ULINT;
END_VAR

ulValue := 0;
IF pData <> 0 AND usiCount > 0 AND usiCount <= 8 THEN
    FOR usiIndex := 0 TO usiCount - 1 DO
        ulValue := SHL(ulValue, 8) OR BYTE_TO_ULINT(pData[usiIndex]);
    END_FOR
END_IF
funDlmsGetUnsigned := ulValue;

END_FUNCTION
