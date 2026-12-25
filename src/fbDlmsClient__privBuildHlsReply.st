// HLS pass 3: ACTION.request on the current association (class 15, 0.0.40.0.0.255, method 1 reply_to_HLS_authentication)
// with octet-string f(StoC) = SC(10) || IC || GMAC(SC || AK || StoC). Builds into aApduTx, returns the length.
//   C3 01 C1 | 00 0F | 00 00 28 00 00 FF | 01 | 01 | 09 11 | 10 IC(4) T(12)
METHOD PRIVATE privBuildHlsReply : UINT
VAR
    aTag : ARRAY[0..11] OF BYTE;
    uiIndex : UINT;
END_VAR

privBuildHlsReply := 0;
IF udiIc = 16#FFFFFFFF THEN
    privSetError(eDlmsError.INVOCATION_COUNTER_SYNC, 'invocation counter exhausted - new keys required');
    RETURN;
END_IF
IF NOT privGmac(pSystemTitle := ADR(aClientSystemTitle), udiCounter := udiIc, pChallenge := ADR(aStoC),
                uiChallengeLength := uiStoCLength, pTag := ADR(aTag))
THEN
    privSetError(eDlmsError.HLS_FAILED, 'GMAC calculation failed');
    RETURN;
END_IF

aApduTx[0] := gvlDlmsConst.TAG_ACTION_REQUEST;
aApduTx[1] := 16#01; // action-request-normal
aApduTx[2] := gvlDlmsConst.INVOKE_ID_AND_PRIORITY;
aApduTx[3] := 16#00;
aApduTx[4] := 16#0F;
aApduTx[5] := 16#00;
aApduTx[6] := 16#00;
aApduTx[7] := 16#28;
aApduTx[8] := 16#00;
aApduTx[9] := 16#00;
aApduTx[10] := 16#FF;
aApduTx[11] := 16#01; // method 1
aApduTx[12] := 16#01; // method-invocation-parameters present
aApduTx[13] := eDlmsDataTag.OCTET_STRING;
aApduTx[14] := 16#11;
aApduTx[15] := gvlDlmsConst.SC_AUTHENTICATION_BIT;
aApduTx[16] := UDINT_TO_BYTE(SHR(udiIc, 24));
aApduTx[17] := UDINT_TO_BYTE(SHR(udiIc, 16));
aApduTx[18] := UDINT_TO_BYTE(SHR(udiIc, 8));
aApduTx[19] := UDINT_TO_BYTE(udiIc);
FOR uiIndex := 0 TO 11 DO
    aApduTx[20 + uiIndex] := aTag[uiIndex];
END_FOR
udiIc := udiIc + 1;
privBuildHlsReply := 32;

END_METHOD
