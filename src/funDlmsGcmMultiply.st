// GHASH multiplication X := X * H in GF(2^128) (NIST SP 800-38D, 6.3, Algorithm 1).
FUNCTION funDlmsGcmMultiply : BOOL
VAR_INPUT
    pX : POINTER TO ARRAY[0..15] OF BYTE;
    pH : POINTER TO ARRAY[0..15] OF BYTE;
END_VAR
VAR
    aZ : ARRAY[0..3] OF DWORD;
    aV : ARRAY[0..3] OF DWORD;
    uiWord : UINT;
    uiBit : UINT;
    bByte : BYTE;
    xLsb : BOOL;
END_VAR

funDlmsGcmMultiply := FALSE;
IF pX = 0 OR pH = 0 THEN
    RETURN;
END_IF

FOR uiWord := 0 TO 3 DO
    aZ[uiWord] := 0;
    aV[uiWord] := SHL(BYTE_TO_DWORD(pH^[4 * uiWord]), 24)
               OR SHL(BYTE_TO_DWORD(pH^[4 * uiWord + 1]), 16)
               OR SHL(BYTE_TO_DWORD(pH^[4 * uiWord + 2]), 8)
               OR BYTE_TO_DWORD(pH^[4 * uiWord + 3]);
END_FOR

FOR uiBit := 0 TO 127 DO
    bByte := pX^[uiBit / 8];
    IF (SHR(bByte, 7 - (uiBit MOD 8)) AND 16#01) <> 0 THEN
        aZ[0] := aZ[0] XOR aV[0];
        aZ[1] := aZ[1] XOR aV[1];
        aZ[2] := aZ[2] XOR aV[2];
        aZ[3] := aZ[3] XOR aV[3];
    END_IF
    // V := V >> 1, reduced with R = 11100001 || 0^120
    xLsb := (aV[3] AND 16#00000001) <> 0;
    aV[3] := SHR(aV[3], 1) OR SHL(aV[2], 31);
    aV[2] := SHR(aV[2], 1) OR SHL(aV[1], 31);
    aV[1] := SHR(aV[1], 1) OR SHL(aV[0], 31);
    aV[0] := SHR(aV[0], 1);
    IF xLsb THEN
        aV[0] := aV[0] XOR 16#E1000000;
    END_IF
END_FOR

FOR uiWord := 0 TO 3 DO
    pX^[4 * uiWord] := DWORD_TO_BYTE(SHR(aZ[uiWord], 24));
    pX^[4 * uiWord + 1] := DWORD_TO_BYTE(SHR(aZ[uiWord], 16));
    pX^[4 * uiWord + 2] := DWORD_TO_BYTE(SHR(aZ[uiWord], 8));
    pX^[4 * uiWord + 3] := DWORD_TO_BYTE(aZ[uiWord]);
END_FOR
funDlmsGcmMultiply := TRUE;

END_FUNCTION
