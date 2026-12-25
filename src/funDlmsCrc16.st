// HDLC frame check sequence CRC-16/X.25 (Green Book Ed.10, 8.4.1.4 and RFC 1662).
// Polynomial 0x1021 reflected (0x8408), init 0xFFFF, final XOR 0xFFFF.
// The result is transmitted LSB first: frame[n] := LSB, frame[n+1] := MSB.
FUNCTION funDlmsCrc16 : WORD
VAR_INPUT
    pData : POINTER TO BYTE;
    uiLength : UINT;
END_VAR
VAR
    wCrc : WORD;
    uiIndex : UINT;
    usiBit : USINT;
END_VAR

wCrc := 16#FFFF;
IF pData = 0 OR uiLength = 0 THEN
    funDlmsCrc16 := 0;
    RETURN;
END_IF

FOR uiIndex := 0 TO uiLength - 1 DO
    wCrc := wCrc XOR BYTE_TO_WORD(pData[uiIndex]);
    FOR usiBit := 1 TO 8 DO
        IF (wCrc AND 16#0001) <> 0 THEN
            wCrc := SHR(wCrc, 1) XOR 16#8408;
        ELSE
            wCrc := SHR(wCrc, 1);
        END_IF
    END_FOR
END_FOR

funDlmsCrc16 := wCrc XOR 16#FFFF;

END_FUNCTION
