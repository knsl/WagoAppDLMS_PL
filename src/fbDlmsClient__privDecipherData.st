// Deciphers / authenticates one ciphered APDU, security suite 0 (Green Book Ed.10, 9.2.7.2.4, 9.2.7.3).
//   service specific:     tag | length | SC | IC(4) | information | [T(12)]
//   general-glo-ciphering: DB | 08 | system title(8) | length | SC | IC(4) | information | [T(12)]
// IV = server system title || IC. Returns the plaintext length written to pOut, or -1 (privSetError called).
METHOD PRIVATE privDecipherData : INT
VAR_INPUT
    pData : POINTER TO BYTE;
    uiLength : UINT;
    pOut : POINTER TO BYTE;
END_VAR
VAR
    uiPos : UINT;
    uiContentLength : UINT;
    uiHeader : UINT;
    bSc : BYTE;
    xAuthentication : BOOL;
    xEncryption : BOOL;
    udiRxIc : UDINT;
    uiInfoPos : UINT;
    uiInfoLength : UINT;
    uiIndex : UINT;
    aIv : ARRAY[0..11] OF BYTE;
    aTag : ARRAY[0..11] OF BYTE;
    uiAadLength : UINT;
    xTagOk : BOOL;
END_VAR

privDecipherData := -1;
uiPos := 1;

IF pData[0] = gvlDlmsConst.TAG_GENERAL_GLO_CIPHERING THEN
    IF uiLength < 10 OR pData[1] <> 8 THEN
        privSetError(eDlmsError.DECRYPT_FAILED, 'general-glo-ciphering: invalid system title');
        RETURN;
    END_IF
    FOR uiIndex := 0 TO 7 DO
        aServerSystemTitle[uiIndex] := pData[2 + uiIndex];
    END_FOR
    xServerSystemTitleValid := TRUE;
    sServerSystemTitle := funDlmsBytesToHex(pData := ADR(aServerSystemTitle), uiLength := 8, xSeparator := FALSE);
    uiPos := 10;
END_IF

IF NOT funDlmsBerDecodeLength(pData := pData + uiPos, uiAvailable := uiLength - uiPos, uiValue => uiContentLength, uiHeaderLength => uiHeader) THEN
    privSetError(eDlmsError.DECRYPT_FAILED, 'ciphered APDU: invalid length');
    RETURN;
END_IF
uiPos := uiPos + uiHeader;
IF uiPos + uiContentLength > uiLength OR uiContentLength < 5 THEN
    privSetError(eDlmsError.DECRYPT_FAILED, 'ciphered APDU: truncated');
    RETURN;
END_IF

bSc := pData[uiPos];
xAuthentication := (bSc AND gvlDlmsConst.SC_AUTHENTICATION_BIT) <> 0;
xEncryption := (bSc AND gvlDlmsConst.SC_ENCRYPTION_BIT) <> 0;
// bits 0..3 security suite (0 only), bit 6 key set (unicast only), bit 7 compression (not supported)
IF (bSc AND 16#CF) <> 0 OR NOT (xAuthentication OR xEncryption) THEN
    privSetError(eDlmsError.DECRYPT_FAILED, CONCAT('unsupported security control byte ', funDlmsBytesToHex(pData := ADR(bSc), uiLength := 1, xSeparator := FALSE)));
    RETURN;
END_IF
IF (eSessionSecurity AND gvlDlmsConst.SC_AUTHENTICATION_BIT) <> 0 AND NOT xAuthentication THEN
    privSetError(eDlmsError.DECRYPT_FAILED, 'response not authenticated although required by the security policy');
    RETURN;
END_IF
IF NOT xServerSystemTitleValid THEN
    privSetError(eDlmsError.DECRYPT_FAILED, 'server system title unknown (missing in AARE)');
    RETURN;
END_IF

udiRxIc := DWORD_TO_UDINT(SHL(BYTE_TO_DWORD(pData[uiPos + 1]), 24) OR SHL(BYTE_TO_DWORD(pData[uiPos + 2]), 16)
                          OR SHL(BYTE_TO_DWORD(pData[uiPos + 3]), 8) OR BYTE_TO_DWORD(pData[uiPos + 4]));
uiInfoPos := uiPos + 5;
uiInfoLength := uiContentLength - 5;
IF xAuthentication THEN
    IF uiInfoLength < gvlDlmsConst.GCM_TAG_LENGTH THEN
        privSetError(eDlmsError.DECRYPT_FAILED, 'ciphered APDU: authentication tag missing');
        RETURN;
    END_IF
    uiInfoLength := uiInfoLength - gvlDlmsConst.GCM_TAG_LENGTH;
END_IF
IF uiInfoLength = 0 OR uiInfoLength + 17 > SIZEOF(aScratch) THEN
    privSetError(eDlmsError.DECRYPT_FAILED, 'ciphered APDU: invalid information length');
    RETURN;
END_IF

FOR uiIndex := 0 TO 7 DO
    aIv[uiIndex] := aServerSystemTitle[uiIndex];
END_FOR
FOR uiIndex := 0 TO 3 DO
    aIv[8 + uiIndex] := pData[uiPos + 1 + uiIndex];
END_FOR
aScratch[0] := bSc;
FOR uiIndex := 0 TO 15 DO
    aScratch[1 + uiIndex] := aAuthenticationKey[uiIndex];
END_FOR

IF xEncryption THEN
    uiAadLength := 17;
    IF NOT xAuthentication THEN
        uiAadLength := 0;
    END_IF
    funDlmsGcm(pKey := ADR(aBlockCipherKey), pIv := ADR(aIv), pAad := ADR(aScratch), uiAadLength := uiAadLength,
               pInput := pData + uiInfoPos, pOutput := pOut, uiLength := uiInfoLength, xEncrypt := FALSE, pTag := ADR(aTag));
ELSE
    FOR uiIndex := 0 TO uiInfoLength - 1 DO
        pOut[uiIndex] := pData[uiInfoPos + uiIndex];
        aScratch[17 + uiIndex] := pData[uiInfoPos + uiIndex];
    END_FOR
    funDlmsGcm(pKey := ADR(aBlockCipherKey), pIv := ADR(aIv), pAad := ADR(aScratch), uiAadLength := 17 + uiInfoLength,
               pInput := 0, pOutput := 0, uiLength := 0, xEncrypt := FALSE, pTag := ADR(aTag));
END_IF

IF xAuthentication THEN
    xTagOk := TRUE;
    FOR uiIndex := 0 TO 11 DO
        IF aTag[uiIndex] <> pData[uiInfoPos + uiInfoLength + uiIndex] THEN
            xTagOk := FALSE;
        END_IF
    END_FOR
    IF NOT xTagOk THEN
        privSetError(eDlmsError.DECRYPT_FAILED, 'authentication tag mismatch (wrong keys or system title)');
        RETURN;
    END_IF
END_IF

// Replay protection within the association: the server invocation counter must increase
IF xServerIcValid AND udiRxIc <= udiServerInvocationCounter THEN
    privSetError(eDlmsError.DECRYPT_FAILED, CONCAT('replayed server invocation counter ', UDINT_TO_STRING(udiRxIc)));
    RETURN;
END_IF
udiServerInvocationCounter := udiRxIc;
xServerIcValid := TRUE;

privTapApdu(eRecord := eDlmsTapRecord.APDU_RX, pData := pOut, uiLength := uiInfoLength);
privDecipherData := UINT_TO_INT(uiInfoLength);

END_METHOD
