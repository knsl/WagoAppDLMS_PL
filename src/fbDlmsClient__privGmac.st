// HLS mechanism 5 tag: GMAC(SC || AK || challenge) with SC = 0x10, IV = system title || IC (Green Book Ed.10, Table 42).
METHOD PRIVATE privGmac : BOOL
VAR_INPUT
    pSystemTitle : POINTER TO ARRAY[0..7] OF BYTE;
    udiCounter : UDINT;
    pChallenge : POINTER TO BYTE;
    uiChallengeLength : UINT;
    pTag : POINTER TO ARRAY[0..11] OF BYTE;
END_VAR
VAR
    aIv : ARRAY[0..11] OF BYTE;
    uiIndex : UINT;
END_VAR

privGmac := FALSE;
IF uiChallengeLength = 0 OR uiChallengeLength > 64 THEN
    RETURN;
END_IF
FOR uiIndex := 0 TO 7 DO
    aIv[uiIndex] := pSystemTitle^[uiIndex];
END_FOR
aIv[8] := UDINT_TO_BYTE(SHR(udiCounter, 24));
aIv[9] := UDINT_TO_BYTE(SHR(udiCounter, 16));
aIv[10] := UDINT_TO_BYTE(SHR(udiCounter, 8));
aIv[11] := UDINT_TO_BYTE(udiCounter);

aScratch[0] := gvlDlmsConst.SC_AUTHENTICATION_BIT;
FOR uiIndex := 0 TO 15 DO
    aScratch[1 + uiIndex] := aAuthenticationKey[uiIndex];
END_FOR
FOR uiIndex := 0 TO uiChallengeLength - 1 DO
    aScratch[17 + uiIndex] := pChallenge[uiIndex];
END_FOR

privGmac := funDlmsGcm(pKey := ADR(aBlockCipherKey), pIv := ADR(aIv), pAad := ADR(aScratch), uiAadLength := 17 + uiChallengeLength,
                       pInput := 0, pOutput := 0, uiLength := 0, xEncrypt := TRUE, pTag := pTag);

END_METHOD
