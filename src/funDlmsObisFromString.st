// Parses a logical name (OBIS) into 6 bytes. Accepted: '1.0.1.8.0.255', '1-0:1.8.0*255', '1,0,1,8,0,255'.
// Returns FALSE (and leaves the destination unchanged) if the string has not exactly 6 groups of 0..255.
FUNCTION funDlmsObisFromString : BOOL
VAR_INPUT
    sObis : STRING(23);
    pObis : POINTER TO ARRAY[0..5] OF BYTE;
END_VAR
VAR
    aGroups : ARRAY[0..5] OF BYTE;
    uiLength : UINT;
    uiPos : UINT;
    uiGroup : UINT;
    uiValue : UINT;
    xDigit : BOOL;
    bChar : BYTE;
END_VAR

funDlmsObisFromString := FALSE;
IF pObis = 0 THEN
    RETURN;
END_IF
uiLength := INT_TO_UINT(LEN(sObis));
IF uiLength = 0 THEN
    RETURN;
END_IF

uiGroup := 0;
uiValue := 0;
xDigit := FALSE;
FOR uiPos := 0 TO uiLength - 1 DO
    bChar := sObis[uiPos];
    IF bChar >= 16#30 AND bChar <= 16#39 THEN
        uiValue := uiValue * 10 + BYTE_TO_UINT(bChar - 16#30);
        IF uiValue > 255 THEN
            RETURN;
        END_IF
        xDigit := TRUE;
    ELSIF bChar = 16#2E OR bChar = 16#2D OR bChar = 16#3A OR bChar = 16#2A OR bChar = 16#2C THEN
        IF NOT xDigit OR uiGroup >= 5 THEN
            RETURN;
        END_IF
        aGroups[uiGroup] := UINT_TO_BYTE(uiValue);
        uiGroup := uiGroup + 1;
        uiValue := 0;
        xDigit := FALSE;
    ELSIF bChar <> 16#20 THEN
        RETURN;
    END_IF
END_FOR

IF NOT xDigit OR uiGroup <> 5 THEN
    RETURN;
END_IF
aGroups[5] := UINT_TO_BYTE(uiValue);
pObis^ := aGroups;
funDlmsObisFromString := TRUE;

END_FUNCTION
