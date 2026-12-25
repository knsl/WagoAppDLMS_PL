// Builds the AARQ APDU in aApduTx (Green Book Ed.10, 9.5 ASN.1 and 11.x encoding examples):
//   60 L
//     A1 09 06 07 60 85 74 05 08 01 0x             application-context-name (01 LN, 03 LN with ciphering)
//     A6 0A 04 08 <client system title>            calling-AP-title (ciphering or HLS)
//     8A 02 07 80                                  sender-acse-requirements: authentication
//     8B 07 60 85 74 05 08 02 0m                   mechanism-name (01 LLS, 05 HLS-GMAC)
//     AC L 80 l <password | CtoS>                  calling-authentication-value
//     BE L 04 l <xDLMS InitiateRequest | glo-initiate-request>
// Returns the APDU length (0 = error).
METHOD PRIVATE privBuildAarq : UINT
VAR
    aInitiate : ARRAY[0..15] OF BYTE;
    uiInitiateLength : UINT;
    aGloInitiate : ARRAY[0..63] OF BYTE;
    pUserInfo : POINTER TO BYTE;
    uiUserInfoLength : UINT;
    uiPos : UINT;
    uiIndex : UINT;
    uiMaxPdu : UINT;
END_VAR

privBuildAarq := 0;

// xDLMS InitiateRequest: tag, dedicated-key absent, response-allowed default, proposed-QoS absent,
// proposed-dlms-version 6, proposed-conformance [APPLICATION 30] bit string, client-max-receive-pdu-size
uiMaxPdu := MIN(stConfig.uiMaxReceivePduSize, gvlDlmsConst.APDU_BUFFER_SIZE);
aInitiate[0] := gvlDlmsConst.TAG_INITIATE_REQUEST;
aInitiate[1] := 16#00;
aInitiate[2] := 16#00;
aInitiate[3] := 16#00;
aInitiate[4] := gvlDlmsConst.DLMS_VERSION;
aInitiate[5] := 16#5F;
aInitiate[6] := 16#1F;
aInitiate[7] := 16#04;
aInitiate[8] := 16#00;
aInitiate[9] := DWORD_TO_BYTE(SHR(stConfig.dwConformance, 16));
aInitiate[10] := DWORD_TO_BYTE(SHR(stConfig.dwConformance, 8));
aInitiate[11] := DWORD_TO_BYTE(stConfig.dwConformance);
aInitiate[12] := UINT_TO_BYTE(SHR(uiMaxPdu, 8));
aInitiate[13] := UINT_TO_BYTE(uiMaxPdu);
uiInitiateLength := 14;

IF xSessionCiphered THEN
    privTapApdu(eRecord := eDlmsTapRecord.APDU_TX, pData := ADR(aInitiate), uiLength := uiInitiateLength);
    uiUserInfoLength := privCipherApdu(bTag := gvlDlmsConst.TAG_GLO_INITIATE_REQUEST, pPlain := ADR(aInitiate),
                                       uiPlainLength := uiInitiateLength, pOut := ADR(aGloInitiate), uiOutSize := SIZEOF(aGloInitiate));
    IF uiUserInfoLength = 0 THEN
        RETURN;
    END_IF
    pUserInfo := ADR(aGloInitiate);
ELSE
    pUserInfo := ADR(aInitiate);
    uiUserInfoLength := uiInitiateLength;
END_IF

aApduTx[0] := gvlDlmsConst.TAG_AARQ;
uiPos := 2;

// application-context-name
aApduTx[uiPos] := 16#A1;
aApduTx[uiPos + 1] := 16#09;
aApduTx[uiPos + 2] := 16#06;
aApduTx[uiPos + 3] := 16#07;
aApduTx[uiPos + 4] := 16#60;
aApduTx[uiPos + 5] := 16#85;
aApduTx[uiPos + 6] := 16#74;
aApduTx[uiPos + 7] := 16#05;
aApduTx[uiPos + 8] := 16#08;
aApduTx[uiPos + 9] := 16#01;
IF xSessionCiphered THEN
    aApduTx[uiPos + 10] := 16#03;
ELSE
    aApduTx[uiPos + 10] := 16#01;
END_IF
uiPos := uiPos + 11;

// calling-AP-title
IF xSessionCiphered OR eSessionAuthentication = eDlmsAuthentication.HIGH_GMAC THEN
    aApduTx[uiPos] := 16#A6;
    aApduTx[uiPos + 1] := 16#0A;
    aApduTx[uiPos + 2] := 16#04;
    aApduTx[uiPos + 3] := 16#08;
    FOR uiIndex := 0 TO 7 DO
        aApduTx[uiPos + 4 + uiIndex] := aClientSystemTitle[uiIndex];
    END_FOR
    uiPos := uiPos + 12;
END_IF

IF eSessionAuthentication <> eDlmsAuthentication.NONE THEN
    // sender-acse-requirements
    aApduTx[uiPos] := 16#8A;
    aApduTx[uiPos + 1] := 16#02;
    aApduTx[uiPos + 2] := 16#07;
    aApduTx[uiPos + 3] := 16#80;
    // mechanism-name
    aApduTx[uiPos + 4] := 16#8B;
    aApduTx[uiPos + 5] := 16#07;
    aApduTx[uiPos + 6] := 16#60;
    aApduTx[uiPos + 7] := 16#85;
    aApduTx[uiPos + 8] := 16#74;
    aApduTx[uiPos + 9] := 16#05;
    aApduTx[uiPos + 10] := 16#08;
    aApduTx[uiPos + 11] := 16#02;
    aApduTx[uiPos + 12] := eSessionAuthentication;
    uiPos := uiPos + 13;

    // calling-authentication-value: GraphicString [0]
    aApduTx[uiPos] := 16#AC;
    aApduTx[uiPos + 2] := 16#80;
    IF eSessionAuthentication = eDlmsAuthentication.LOW THEN
        aApduTx[uiPos + 1] := UINT_TO_BYTE(uiPasswordLength + 2);
        aApduTx[uiPos + 3] := UINT_TO_BYTE(uiPasswordLength);
        FOR uiIndex := 0 TO uiPasswordLength - 1 DO
            aApduTx[uiPos + 4 + uiIndex] := aPassword[uiIndex];
        END_FOR
        uiPos := uiPos + 4 + uiPasswordLength;
    ELSE
        aApduTx[uiPos + 1] := UINT_TO_BYTE(gvlDlmsConst.HLS_CHALLENGE_LENGTH + 2);
        aApduTx[uiPos + 3] := UINT_TO_BYTE(gvlDlmsConst.HLS_CHALLENGE_LENGTH);
        FOR uiIndex := 0 TO gvlDlmsConst.HLS_CHALLENGE_LENGTH - 1 DO
            aCtoS[uiIndex] := privRandom();
            aApduTx[uiPos + 4 + uiIndex] := aCtoS[uiIndex];
        END_FOR
        uiPos := uiPos + 4 + gvlDlmsConst.HLS_CHALLENGE_LENGTH;
    END_IF
END_IF

// user-information: [30] EXPLICIT OCTET STRING
aApduTx[uiPos] := 16#BE;
aApduTx[uiPos + 1] := UINT_TO_BYTE(uiUserInfoLength + 2);
aApduTx[uiPos + 2] := 16#04;
aApduTx[uiPos + 3] := UINT_TO_BYTE(uiUserInfoLength);
FOR uiIndex := 0 TO uiUserInfoLength - 1 DO
    aApduTx[uiPos + 4 + uiIndex] := pUserInfo[uiIndex];
END_FOR
uiPos := uiPos + 4 + uiUserInfoLength;

// all elements are short, so the AARQ length is always below 128 (short form)
IF uiPos - 2 > 127 THEN
    privSetError(eDlmsError.APDU_TOO_LONG, 'AARQ longer than 127 bytes');
    RETURN;
END_IF
aApduTx[1] := UINT_TO_BYTE(uiPos - 2);
privBuildAarq := uiPos;

END_METHOD
