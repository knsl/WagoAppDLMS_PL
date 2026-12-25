// AES-128 encryption of one 16 byte block (FIPS 197, 5.1). Only the forward cipher is needed by GCM.
// pIn and pOut may point to the same block.
FUNCTION funDlmsAesEncryptBlock : BOOL
VAR_INPUT
    pRoundKeys : POINTER TO ARRAY[0..175] OF BYTE;
    pIn : POINTER TO ARRAY[0..15] OF BYTE;
    pOut : POINTER TO ARRAY[0..15] OF BYTE;
END_VAR
VAR
    aState : ARRAY[0..15] OF BYTE;
    aShifted : ARRAY[0..15] OF BYTE;
    uiRound : UINT;
    uiIndex : UINT;
    uiRow : UINT;
    uiColumn : UINT;
    b0 : BYTE;
    b1 : BYTE;
    b2 : BYTE;
    b3 : BYTE;
END_VAR

funDlmsAesEncryptBlock := FALSE;
IF pRoundKeys = 0 OR pIn = 0 OR pOut = 0 THEN
    RETURN;
END_IF

// state[r + 4c] = in[r + 4c] (column major), AddRoundKey(0)
FOR uiIndex := 0 TO 15 DO
    aState[uiIndex] := pIn^[uiIndex] XOR pRoundKeys^[uiIndex];
END_FOR

FOR uiRound := 1 TO 10 DO
    // SubBytes and ShiftRows: row r is rotated left by r columns
    FOR uiColumn := 0 TO 3 DO
        FOR uiRow := 0 TO 3 DO
            aShifted[uiRow + 4 * uiColumn] := gvlDlmsConst.AES_SBOX[BYTE_TO_UINT(aState[uiRow + 4 * ((uiColumn + uiRow) MOD 4)])];
        END_FOR
    END_FOR

    IF uiRound < 10 THEN
        // MixColumns
        FOR uiColumn := 0 TO 3 DO
            b0 := aShifted[4 * uiColumn];
            b1 := aShifted[4 * uiColumn + 1];
            b2 := aShifted[4 * uiColumn + 2];
            b3 := aShifted[4 * uiColumn + 3];
            aState[4 * uiColumn] := funDlmsXtime(b0) XOR funDlmsXtime(b1) XOR b1 XOR b2 XOR b3;
            aState[4 * uiColumn + 1] := b0 XOR funDlmsXtime(b1) XOR funDlmsXtime(b2) XOR b2 XOR b3;
            aState[4 * uiColumn + 2] := b0 XOR b1 XOR funDlmsXtime(b2) XOR funDlmsXtime(b3) XOR b3;
            aState[4 * uiColumn + 3] := funDlmsXtime(b0) XOR b0 XOR b1 XOR b2 XOR funDlmsXtime(b3);
        END_FOR
    ELSE
        aState := aShifted;
    END_IF

    // AddRoundKey
    FOR uiIndex := 0 TO 15 DO
        aState[uiIndex] := aState[uiIndex] XOR pRoundKeys^[uiRound * 16 + uiIndex];
    END_FOR
END_FOR

pOut^ := aState;
funDlmsAesEncryptBlock := TRUE;

END_FUNCTION
