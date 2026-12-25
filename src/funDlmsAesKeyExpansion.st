// AES-128 key expansion (FIPS 197, 5.2): 16 byte key -> 11 round keys (176 bytes).
FUNCTION funDlmsAesKeyExpansion : BOOL
VAR_INPUT
    pKey : POINTER TO ARRAY[0..15] OF BYTE;
    pRoundKeys : POINTER TO ARRAY[0..175] OF BYTE;
END_VAR
VAR
    uiWord : UINT;
    uiByte : UINT;
    aTemp : ARRAY[0..3] OF BYTE;
    bSwap : BYTE;
END_VAR

funDlmsAesKeyExpansion := FALSE;
IF pKey = 0 OR pRoundKeys = 0 THEN
    RETURN;
END_IF

FOR uiByte := 0 TO 15 DO
    pRoundKeys^[uiByte] := pKey^[uiByte];
END_FOR

FOR uiWord := 4 TO 43 DO
    FOR uiByte := 0 TO 3 DO
        aTemp[uiByte] := pRoundKeys^[(uiWord - 1) * 4 + uiByte];
    END_FOR
    IF (uiWord MOD 4) = 0 THEN
        // RotWord, SubWord, Rcon
        bSwap := aTemp[0];
        aTemp[0] := gvlDlmsConst.AES_SBOX[BYTE_TO_UINT(aTemp[1])] XOR gvlDlmsConst.AES_RCON[uiWord / 4];
        aTemp[1] := gvlDlmsConst.AES_SBOX[BYTE_TO_UINT(aTemp[2])];
        aTemp[2] := gvlDlmsConst.AES_SBOX[BYTE_TO_UINT(aTemp[3])];
        aTemp[3] := gvlDlmsConst.AES_SBOX[BYTE_TO_UINT(bSwap)];
    END_IF
    FOR uiByte := 0 TO 3 DO
        pRoundKeys^[uiWord * 4 + uiByte] := pRoundKeys^[(uiWord - 4) * 4 + uiByte] XOR aTemp[uiByte];
    END_FOR
END_FOR

funDlmsAesKeyExpansion := TRUE;

END_FUNCTION
