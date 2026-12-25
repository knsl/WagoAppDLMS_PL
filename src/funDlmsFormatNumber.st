// Formats an unsigned number with leading zeros. xUnspecified prints '*' characters (COSEM "not specified").
FUNCTION funDlmsFormatNumber : STRING(10)
VAR_INPUT
    uiValue : UINT;
    usiDigits : USINT;
    xUnspecified : BOOL;
END_VAR
VAR
    sResult : STRING(10);
END_VAR

IF xUnspecified THEN
    sResult := LEFT('**********', USINT_TO_INT(usiDigits));
ELSE
    sResult := UINT_TO_STRING(uiValue);
    WHILE LEN(sResult) < USINT_TO_INT(usiDigits) AND LEN(sResult) < 10 DO
        sResult := CONCAT('0', sResult);
    END_WHILE
END_IF
funDlmsFormatNumber := sResult;

END_FUNCTION
