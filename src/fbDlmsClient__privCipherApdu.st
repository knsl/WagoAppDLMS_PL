// Service specific global ciphering, security suite 0 (Green Book Ed.10, 9.2.7.2.4 / 9.2.7.3):
//   tag | length | SC | IC(4) | information | [T(12) if authentication]
//   IV = client system title || IC, AAD = SC || AK (authenticated encryption) or SC || AK || P (authentication only)
// Uses the current invocation counter and increments it. Returns the protected length (0 = error).
METHOD PRIVATE privCipherApdu : UINT
VAR_INPUT
    bTag : BYTE;
    pPlain : POINTER TO BYTE;
    uiPlainLength : UINT;
    pOut : POINTER TO BYTE;
    uiOutSize : UINT;
END_VAR
VAR
    bSc : BYTE;
    xAuthentication : BOOL;
    xEncryption : BOOL;
    uiContentLength : UINT;
    uiPos : UINT;
    uiInfoPos : UINT;
    uiIndex : UINT;
    aIv : ARRAY[0..11] OF BYTE;
    aTag : ARRAY[0..11] OF BYTE;
    uiAadLength : UINT;
END_VAR

privCipherApdu := 0;
bSc := eSessionSecurity;
xAuthentication := (bSc AND gvlDlmsConst.SC_AUTHENTICATION_BIT) <> 0;
xEncryption := (bSc AND gvlDlmsConst.SC_ENCRYPTION_BIT) <> 0;

IF uiPlainLength = 0 OR pPlain = 0 OR pOut = 0 THEN
    RETURN;
END_IF
IF udiIc = 16#FFFFFFFF THEN
    privSetError(eDlmsError.INVOCATION_COUNTER_SYNC, 'invocation counter exhausted - new keys required');
    RETURN;
END_IF

uiContentLength := 5 + uiPlainLength;
IF xAuthentication THEN
    uiContentLength := uiContentLength + gvlDlmsConst.GCM_TAG_LENGTH;
END_IF
IF uiContentLength + 4 > uiOutSize OR uiPlainLength + 17 > SIZEOF(aScratch) THEN
    privSetError(eDlmsError.APDU_TOO_LONG, 'APDU too long for ciphering');
    RETURN;
END_IF

pOut[0] := bTag;
uiPos := 1 + funDlmsBerEncodeLength(pDest := pOut + 1, uiValue := uiContentLength);
pOut[uiPos] := bSc;
pOut[uiPos + 1] := UDINT_TO_BYTE(SHR(udiIc, 24));
pOut[uiPos + 2] := UDINT_TO_BYTE(SHR(udiIc, 16));
pOut[uiPos + 3] := UDINT_TO_BYTE(SHR(udiIc, 8));
pOut[uiPos + 4] := UDINT_TO_BYTE(udiIc);
uiInfoPos := uiPos + 5;

FOR uiIndex := 0 TO 7 DO
    aIv[uiIndex] := aClientSystemTitle[uiIndex];
END_FOR
FOR uiIndex := 0 TO 3 DO
    aIv[8 + uiIndex] := pOut[uiPos + 1 + uiIndex];
END_FOR

// AAD
aScratch[0] := bSc;
FOR uiIndex := 0 TO 15 DO
    aScratch[1 + uiIndex] := aAuthenticationKey[uiIndex];
END_FOR
uiAadLength := 17;

IF xEncryption THEN
    IF NOT xAuthentication THEN
        uiAadLength := 0;
    END_IF
    funDlmsGcm(pKey := ADR(aBlockCipherKey), pIv := ADR(aIv), pAad := ADR(aScratch), uiAadLength := uiAadLength,
               pInput := pPlain, pOutput := pOut + uiInfoPos, uiLength := uiPlainLength, xEncrypt := TRUE, pTag := ADR(aTag));
ELSE
    // authentication only: information in clear, tag over SC || AK || P
    FOR uiIndex := 0 TO uiPlainLength - 1 DO
        pOut[uiInfoPos + uiIndex] := pPlain[uiIndex];
        aScratch[17 + uiIndex] := pPlain[uiIndex];
    END_FOR
    uiAadLength := 17 + uiPlainLength;
    funDlmsGcm(pKey := ADR(aBlockCipherKey), pIv := ADR(aIv), pAad := ADR(aScratch), uiAadLength := uiAadLength,
               pInput := 0, pOutput := 0, uiLength := 0, xEncrypt := TRUE, pTag := ADR(aTag));
END_IF

uiPos := uiInfoPos + uiPlainLength;
IF xAuthentication THEN
    FOR uiIndex := 0 TO 11 DO
        pOut[uiPos + uiIndex] := aTag[uiIndex];
    END_FOR
    uiPos := uiPos + 12;
END_IF

udiIc := udiIc + 1;
privCipherApdu := uiPos;

END_METHOD
