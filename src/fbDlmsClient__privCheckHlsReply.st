// HLS pass 4: checks the ACTION.response with f(CtoS) = SC || IC || GMAC(SC || AK || CtoS) using the server
// system title. Expected: C7 01 xx | 00 (success) | 01 00 (return data) | 09 11 | 10 IC(4) T(12)
METHOD PRIVATE privCheckHlsReply : BOOL
VAR
    aTag : ARRAY[0..11] OF BYTE;
    udiServerIc : UDINT;
    uiIndex : UINT;
    xOk : BOOL;
END_VAR

privCheckHlsReply := FALSE;
IF pApdu^ = gvlDlmsConst.TAG_EXCEPTION_RESPONSE THEN
    privSetError(eDlmsError.HLS_FAILED, 'exception response to reply_to_HLS_authentication');
    RETURN;
END_IF
IF uiApduLength < 4 OR pApdu[0] <> gvlDlmsConst.TAG_ACTION_RESPONSE OR pApdu[1] <> 16#01 THEN
    privSetError(eDlmsError.UNEXPECTED_APDU, 'action-response-normal expected for HLS pass 4');
    RETURN;
END_IF
IF pApdu[3] <> 0 THEN
    privSetError(eDlmsError.HLS_FAILED, CONCAT('server rejected f(StoC), action result ', BYTE_TO_STRING(pApdu[3])));
    RETURN;
END_IF
IF uiApduLength < 25 OR pApdu[4] <> 16#01 OR pApdu[5] <> 16#00 OR pApdu[6] <> eDlmsDataTag.OCTET_STRING
    OR pApdu[7] <> 16#11 OR pApdu[8] <> gvlDlmsConst.SC_AUTHENTICATION_BIT
THEN
    privSetError(eDlmsError.HLS_FAILED, 'HLS pass 4 without valid f(CtoS)');
    RETURN;
END_IF

udiServerIc := DWORD_TO_UDINT(SHL(BYTE_TO_DWORD(pApdu[9]), 24) OR SHL(BYTE_TO_DWORD(pApdu[10]), 16)
                              OR SHL(BYTE_TO_DWORD(pApdu[11]), 8) OR BYTE_TO_DWORD(pApdu[12]));
privGmac(pSystemTitle := ADR(aServerSystemTitle), udiCounter := udiServerIc, pChallenge := ADR(aCtoS),
         uiChallengeLength := gvlDlmsConst.HLS_CHALLENGE_LENGTH, pTag := ADR(aTag));
xOk := TRUE;
FOR uiIndex := 0 TO 11 DO
    IF aTag[uiIndex] <> pApdu[13 + uiIndex] THEN
        xOk := FALSE;
    END_IF
END_FOR
IF NOT xOk THEN
    privSetError(eDlmsError.HLS_FAILED, 'server f(CtoS) invalid - server not authenticated (check AK / EK)');
    RETURN;
END_IF

privLog('HLS-GMAC mutual authentication successful');
privCheckHlsReply := TRUE;

END_METHOD
