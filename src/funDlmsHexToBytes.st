// Converts a hex string ('000102...' or '00 01 02', separators ' ', ':' and '-' ignored) into bytes.
// Returns the number of bytes written or -1 on invalid character, odd digit count or too small destination.
FUNCTION funDlmsHexToBytes : INT
VAR_INPUT
    sHex : STRING(80);
    pDest : POINTER TO BYTE;
    uiDestSize : UINT;
END_VAR
VAR
    uiLength : UINT;
    uiPos : UINT;
    bChar : BYTE;
    bNibble : BYTE;
    bHigh : BYTE;
    xHighNibble : BOOL;
    uiCount : UINT;
END_VAR

funDlmsHexToBytes := -1;
IF pDest = 0 THEN
    RETURN;
END_IF
uiLength := INT_TO_UINT(LEN(sHex));
xHighNibble := TRUE;
uiCount := 0;

IF uiLength > 0 THEN
    FOR uiPos := 0 TO uiLength - 1 DO
        bChar := sHex[uiPos];
        IF bChar = 16#20 OR bChar = 16#3A OR bChar = 16#2D THEN
            CONTINUE;
        ELSIF bChar >= 16#30 AND bChar <= 16#39 THEN
            bNibble := bChar - 16#30;
        ELSIF bChar >= 16#41 AND bChar <= 16#46 THEN
            bNibble := bChar - 16#37;
        ELSIF bChar >= 16#61 AND bChar <= 16#66 THEN
            bNibble := bChar - 16#57;
        ELSE
            RETURN;
        END_IF

        IF xHighNibble THEN
            bHigh := SHL(bNibble, 4);
            xHighNibble := FALSE;
        ELSE
            IF uiCount >= uiDestSize THEN
                RETURN;
            END_IF
            pDest[uiCount] := bHigh OR bNibble;
            uiCount := uiCount + 1;
            xHighNibble := TRUE;
        END_IF
    END_FOR
END_IF

IF xHighNibble THEN
    funDlmsHexToBytes := UINT_TO_INT(uiCount);
END_IF

END_FUNCTION
