// Removes the protection of a received APDU (aApduRx) and sets pApdu / uiApduLength to the plain APDU.
// Ciphered: glo-get-response CC, glo-set-response CD, glo-action-response CF, general-glo-ciphering DB.
METHOD PRIVATE privDecipherApdu : BOOL
VAR
    bTag : BYTE;
    iLength : INT;
END_VAR

privDecipherApdu := FALSE;
IF uiApduRxLength = 0 THEN
    privSetError(eDlmsError.FRAME_FORMAT, 'empty APDU received');
    RETURN;
END_IF

bTag := aApduRx[0];
IF bTag = gvlDlmsConst.TAG_GLO_GET_RESPONSE OR bTag = 16#CD OR bTag = gvlDlmsConst.TAG_GLO_ACTION_RESPONSE
    OR bTag = gvlDlmsConst.TAG_GENERAL_GLO_CIPHERING
THEN
    iLength := privDecipherData(pData := ADR(aApduRx), uiLength := uiApduRxLength, pOut := ADR(aApduPlain));
    IF iLength <= 0 THEN
        RETURN;
    END_IF
    pApdu := ADR(aApduPlain);
    uiApduLength := INT_TO_UINT(iLength);
ELSE
    IF xSessionCiphered AND (bTag = gvlDlmsConst.TAG_GET_RESPONSE OR bTag = gvlDlmsConst.TAG_ACTION_RESPONSE) THEN
        privSetError(eDlmsError.DECRYPT_FAILED, 'unprotected response in a ciphered association rejected');
        RETURN;
    END_IF
    pApdu := ADR(aApduRx);
    uiApduLength := uiApduRxLength;
END_IF
privDecipherApdu := TRUE;

END_METHOD
