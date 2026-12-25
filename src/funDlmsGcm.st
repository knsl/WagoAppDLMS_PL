// AES-128-GCM with 96 bit IV and 96 bit tag (NIST SP 800-38D), as used by DLMS security suite 0.
// xEncrypt = TRUE : pOutput := E(pInput), tag over AAD and the produced ciphertext.
// xEncrypt = FALSE: pOutput := D(pInput), tag over AAD and the input ciphertext. Compare pTag with the received tag.
// uiLength = 0 gives GMAC over pAad only. pInput and pOutput may be the same buffer.
// Execution time grows linearly with uiAadLength + uiLength (one GF multiplication per 16 bytes).
FUNCTION funDlmsGcm : BOOL
VAR_INPUT
    pKey : POINTER TO ARRAY[0..15] OF BYTE;
    pIv : POINTER TO ARRAY[0..11] OF BYTE;
    pAad : POINTER TO BYTE;
    uiAadLength : UINT;
    pInput : POINTER TO BYTE;
    pOutput : POINTER TO BYTE;
    uiLength : UINT;
    xEncrypt : BOOL;
    pTag : POINTER TO ARRAY[0..11] OF BYTE;
END_VAR
VAR
    aRoundKeys : ARRAY[0..175] OF BYTE;
    aH : ARRAY[0..15] OF BYTE;
    aJ0 : ARRAY[0..15] OF BYTE;
    aCounter : ARRAY[0..15] OF BYTE;
    aKeyStream : ARRAY[0..15] OF BYTE;
    aX : ARRAY[0..15] OF BYTE;
    aBlock : ARRAY[0..15] OF BYTE;
    udiOffset : UDINT;
    uiCount : UINT;
    uiIndex : UINT;
    dwBits : DWORD;
    bIn : BYTE;
    bOut : BYTE;
END_VAR

funDlmsGcm := FALSE;
IF pKey = 0 OR pIv = 0 OR pTag = 0 OR (uiAadLength > 0 AND pAad = 0) OR (uiLength > 0 AND (pInput = 0 OR pOutput = 0)) THEN
    RETURN;
END_IF

funDlmsAesKeyExpansion(pKey := pKey, pRoundKeys := ADR(aRoundKeys));

// H = E(K, 0^128)
FOR uiIndex := 0 TO 15 DO
    aBlock[uiIndex] := 0;
    aX[uiIndex] := 0;
END_FOR
funDlmsAesEncryptBlock(pRoundKeys := ADR(aRoundKeys), pIn := ADR(aBlock), pOut := ADR(aH));

// J0 = IV || 0^31 || 1
FOR uiIndex := 0 TO 11 DO
    aJ0[uiIndex] := pIv^[uiIndex];
END_FOR
aJ0[12] := 0;
aJ0[13] := 0;
aJ0[14] := 0;
aJ0[15] := 1;

// GHASH over the additional authenticated data (zero padded to 16 bytes)
udiOffset := 0;
WHILE udiOffset < UINT_TO_UDINT(uiAadLength) DO
    uiCount := UDINT_TO_UINT(MIN(16, UINT_TO_UDINT(uiAadLength) - udiOffset));
    FOR uiIndex := 0 TO uiCount - 1 DO
        aX[uiIndex] := aX[uiIndex] XOR pAad[udiOffset + uiIndex];
    END_FOR
    funDlmsGcmMultiply(pX := ADR(aX), pH := ADR(aH));
    udiOffset := udiOffset + uiCount;
END_WHILE

// GCTR starting with inc32(J0), GHASH over the ciphertext
aCounter := aJ0;
udiOffset := 0;
WHILE udiOffset < UINT_TO_UDINT(uiLength) DO
    FOR uiIndex := 15 TO 12 BY -1 DO
        IF aCounter[uiIndex] = 16#FF THEN
            aCounter[uiIndex] := 0;
        ELSE
            aCounter[uiIndex] := USINT_TO_BYTE(BYTE_TO_USINT(aCounter[uiIndex]) + 1);
            EXIT;
        END_IF
    END_FOR
    funDlmsAesEncryptBlock(pRoundKeys := ADR(aRoundKeys), pIn := ADR(aCounter), pOut := ADR(aKeyStream));

    uiCount := UDINT_TO_UINT(MIN(16, UINT_TO_UDINT(uiLength) - udiOffset));
    FOR uiIndex := 0 TO uiCount - 1 DO
        bIn := pInput[udiOffset + uiIndex];
        bOut := bIn XOR aKeyStream[uiIndex];
        IF xEncrypt THEN
            aX[uiIndex] := aX[uiIndex] XOR bOut;
        ELSE
            aX[uiIndex] := aX[uiIndex] XOR bIn;
        END_IF
        pOutput[udiOffset + uiIndex] := bOut;
    END_FOR
    funDlmsGcmMultiply(pX := ADR(aX), pH := ADR(aH));
    udiOffset := udiOffset + uiCount;
END_WHILE

// Length block: [len(A) in bits]64 || [len(C) in bits]64
FOR uiIndex := 0 TO 15 DO
    aBlock[uiIndex] := 0;
END_FOR
dwBits := UDINT_TO_DWORD(UINT_TO_UDINT(uiAadLength) * 8);
aBlock[4] := DWORD_TO_BYTE(SHR(dwBits, 24));
aBlock[5] := DWORD_TO_BYTE(SHR(dwBits, 16));
aBlock[6] := DWORD_TO_BYTE(SHR(dwBits, 8));
aBlock[7] := DWORD_TO_BYTE(dwBits);
dwBits := UDINT_TO_DWORD(UINT_TO_UDINT(uiLength) * 8);
aBlock[12] := DWORD_TO_BYTE(SHR(dwBits, 24));
aBlock[13] := DWORD_TO_BYTE(SHR(dwBits, 16));
aBlock[14] := DWORD_TO_BYTE(SHR(dwBits, 8));
aBlock[15] := DWORD_TO_BYTE(dwBits);
FOR uiIndex := 0 TO 15 DO
    aX[uiIndex] := aX[uiIndex] XOR aBlock[uiIndex];
END_FOR
funDlmsGcmMultiply(pX := ADR(aX), pH := ADR(aH));

// T = MSB96(E(K, J0) XOR S)
funDlmsAesEncryptBlock(pRoundKeys := ADR(aRoundKeys), pIn := ADR(aJ0), pOut := ADR(aKeyStream));
FOR uiIndex := 0 TO 11 DO
    pTag^[uiIndex] := aKeyStream[uiIndex] XOR aX[uiIndex];
END_FOR

funDlmsGcm := TRUE;

END_FUNCTION
