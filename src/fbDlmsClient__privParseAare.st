// Parses the AARE (pApdu / uiApduLength). Returns TRUE if the association is accepted (for HLS: pass 2 done).
//   61 L | A1 application-context-name | A2 03 02 01 result | A3 05 A1|A2 03 02 01 diagnostic
//        | A4 0A 04 08 responding-AP-title | 88 / 89 | AA L 80 l StoC | BE L 04 l <08 | 28 | 0E>
METHOD PRIVATE privParseAare : BOOL
VAR
    uiPos : UINT;
    uiEnd : UINT;
    uiLength : UINT;
    uiHeader : UINT;
    bTag : BYTE;
    usiResult : USINT := 255;
    usiDiagnostic : USINT;
    sDiagnosticText : STRING(120);
    pUserInfo : POINTER TO BYTE;
    uiUserInfoLength : UINT;
    uiIndex : UINT;
    iPlainLength : INT;
END_VAR

privParseAare := FALSE;
pUserInfo := 0;
uiUserInfoLength := 0;
uiStoCLength := 0;

IF pApdu^ = gvlDlmsConst.TAG_EXCEPTION_RESPONSE THEN
    privSetError(eDlmsError.EXCEPTION_RESPONSE, CONCAT('exception response to AARQ: ', funDlmsBytesToHex(pData := pApdu, uiLength := MIN(uiApduLength, 8), xSeparator := TRUE)));
    RETURN;
END_IF
IF pApdu^ <> gvlDlmsConst.TAG_AARE OR uiApduLength < 2 THEN
    privSetError(eDlmsError.UNEXPECTED_APDU, CONCAT('AARE expected, received tag ', funDlmsBytesToHex(pData := pApdu, uiLength := 1, xSeparator := FALSE)));
    RETURN;
END_IF
IF NOT funDlmsBerDecodeLength(pData := pApdu + 1, uiAvailable := uiApduLength - 1, uiValue => uiLength, uiHeaderLength => uiHeader)
    OR 1 + uiHeader + uiLength > uiApduLength
THEN
    privSetError(eDlmsError.FRAME_FORMAT, 'AARE length invalid');
    RETURN;
END_IF
uiPos := 1 + uiHeader;
uiEnd := uiPos + uiLength;

WHILE uiPos + 2 <= uiEnd DO
    bTag := pApdu[uiPos];
    IF NOT funDlmsBerDecodeLength(pData := pApdu + uiPos + 1, uiAvailable := uiEnd - uiPos - 1, uiValue => uiLength, uiHeaderLength => uiHeader)
        OR uiPos + 1 + uiHeader + uiLength > uiEnd
    THEN
        privSetError(eDlmsError.FRAME_FORMAT, 'AARE element length invalid');
        RETURN;
    END_IF
    uiPos := uiPos + 1 + uiHeader;

    CASE bTag OF
    16#A2: // result: INTEGER
        IF uiLength = 3 AND pApdu[uiPos] = 16#02 THEN
            usiResult := BYTE_TO_USINT(pApdu[uiPos + 2]);
        END_IF
    16#A3: // result-source-diagnostic: A1 (acse-service-user) / A2 (acse-service-provider) 03 02 01 xx
        IF uiLength = 5 THEN
            usiDiagnostic := BYTE_TO_USINT(pApdu[uiPos + 4]);
        END_IF
    16#A4: // responding-AP-title: OCTET STRING with the server system title
        IF uiLength = 10 AND pApdu[uiPos] = 16#04 AND pApdu[uiPos + 1] = 8 THEN
            FOR uiIndex := 0 TO 7 DO
                aServerSystemTitle[uiIndex] := pApdu[uiPos + 2 + uiIndex];
            END_FOR
            xServerSystemTitleValid := TRUE;
            sServerSystemTitle := funDlmsBytesToHex(pData := ADR(aServerSystemTitle), uiLength := 8, xSeparator := FALSE);
        END_IF
    16#AA: // responding-authentication-value: [0] GraphicString = StoC
        IF uiLength >= 2 AND pApdu[uiPos] = 16#80 THEN
            uiStoCLength := MIN(BYTE_TO_UINT(pApdu[uiPos + 1]), uiLength - 2, 64);
            IF uiStoCLength > 0 THEN
                FOR uiIndex := 0 TO uiStoCLength - 1 DO
                    aStoC[uiIndex] := pApdu[uiPos + 2 + uiIndex];
                END_FOR
            END_IF
        END_IF
    16#BE: // user-information: [30] EXPLICIT OCTET STRING
        IF uiLength >= 3 AND pApdu[uiPos] = 16#04 THEN
            IF funDlmsBerDecodeLength(pData := pApdu + uiPos + 1, uiAvailable := uiLength - 1, uiValue => uiUserInfoLength, uiHeaderLength => uiHeader) THEN
                IF 1 + uiHeader + uiUserInfoLength <= uiLength THEN
                    pUserInfo := pApdu + uiPos + 1 + uiHeader;
                ELSE
                    uiUserInfoLength := 0;
                END_IF
            END_IF
        END_IF
    END_CASE
    uiPos := uiPos + uiLength;
END_WHILE

IF usiResult <> 0 THEN
    // associate-source-diagnostic, acse-service-user (Green Book Ed.10, 9.5 abstract syntax of COSEM PDUs)
    CASE usiDiagnostic OF
    1: sDiagnosticText := ' (no-reason-given)';
    2: sDiagnosticText := ' (application-context-name-not-supported)';
    11: sDiagnosticText := ' (authentication-mechanism-name-not-recognised)';
    12: sDiagnosticText := ' (authentication-mechanism-name-required)';
    13: sDiagnosticText := ' (authentication-failure)';
    14: sDiagnosticText := ' (authentication-required)';
    ELSE
        sDiagnosticText := '';
    END_CASE
    sDiagnosticText := CONCAT(CONCAT(CONCAT('association rejected, result ', USINT_TO_STRING(usiResult)),
                              CONCAT(', diagnostic ', USINT_TO_STRING(usiDiagnostic))), sDiagnosticText);
    IF pUserInfo <> 0 AND uiUserInfoLength >= 4 AND pUserInfo^ = gvlDlmsConst.TAG_CONFIRMED_SERVICE_ERROR THEN
        sDiagnosticText := CONCAT(CONCAT(sDiagnosticText, ', initiate error '),
                                  funDlmsBytesToHex(pData := pUserInfo, uiLength := MIN(uiUserInfoLength, 4), xSeparator := TRUE));
    END_IF
    privSetError(eDlmsError.AARE_REJECTED, sDiagnosticText);
    RETURN;
END_IF

IF pUserInfo = 0 OR uiUserInfoLength = 0 THEN
    privSetError(eDlmsError.FRAME_FORMAT, 'AARE without InitiateResponse');
    RETURN;
END_IF

// glo-initiate-response is deciphered into aApduPlain (pApdu points to aApduRx for the AARE)
IF pUserInfo^ = gvlDlmsConst.TAG_GLO_INITIATE_RESPONSE THEN
    iPlainLength := privDecipherData(pData := pUserInfo, uiLength := uiUserInfoLength, pOut := ADR(aApduPlain));
    IF iPlainLength <= 0 THEN
        RETURN;
    END_IF
    pUserInfo := ADR(aApduPlain);
    uiUserInfoLength := INT_TO_UINT(iPlainLength);
ELSIF xSessionCiphered THEN
    privSetError(eDlmsError.DECRYPT_FAILED, 'InitiateResponse not ciphered in a ciphered association');
    RETURN;
END_IF
IF NOT privParseInitiateResponse(pData := pUserInfo, uiLength := uiUserInfoLength) THEN
    RETURN;
END_IF

IF eSessionAuthentication = eDlmsAuthentication.HIGH_GMAC THEN
    IF uiStoCLength < 8 THEN
        privSetError(eDlmsError.HLS_FAILED, 'AARE without server challenge StoC (8..64 bytes)');
        RETURN;
    END_IF
    IF NOT xServerSystemTitleValid THEN
        privSetError(eDlmsError.HLS_FAILED, 'AARE without server system title');
        RETURN;
    END_IF
END_IF

privLog(CONCAT('AARE accepted, max PDU ', UINT_TO_STRING(uiServerMaxReceivePdu)));
privParseAare := TRUE;

END_METHOD
