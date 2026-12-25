// Handles a received frame while an APDU response is expected.
// Returns  1: complete (deciphered) APDU available at pApdu / uiApduLength
//          0: segment received (RR sent) or frame ignored - keep waiting
//         -1: error (privSetError called)
METHOD PRIVATE privHandleIFrame : INT
VAR
    bMasked : BYTE;
    usiNs : USINT;
    uiStart : UINT;
    uiLength : UINT;
    uiIndex : UINT;
END_VAR

privHandleIFrame := 0;
bMasked := bRxControl AND NOT gvlDlmsConst.HDLC_PF_BIT;

IF (bRxControl AND 16#01) = 0 THEN
    // I-frame: RRR P SSS 0
    usiNs := BYTE_TO_USINT(SHR(bRxControl, 1) AND 16#07);
    IF usiNs <> usiReceiveSeq THEN
        privLog(CONCAT('I-frame with unexpected N(S) ignored: ', USINT_TO_STRING(usiNs)));
        RETURN;
    END_IF
    usiReceiveSeq := (usiReceiveSeq + 1) AND 16#07;

    uiStart := uiRxInfoStart;
    uiLength := uiRxInfoLength;
    IF uiApduRxLength = 0 THEN
        // first segment carries the LLC header E6 E7 00
        IF uiLength < 3 OR aRxFrame[uiStart] <> gvlDlmsConst.LLC_DST_LSAP OR aRxFrame[uiStart + 1] <> gvlDlmsConst.LLC_SRC_LSAP_RESPONSE THEN
            privSetError(eDlmsError.FRAME_FORMAT, 'I-frame without LLC header E6 E7 00');
            privHandleIFrame := -1;
            RETURN;
        END_IF
        uiStart := uiStart + 3;
        uiLength := uiLength - 3;
    END_IF
    IF uiApduRxLength + uiLength > gvlDlmsConst.APDU_BUFFER_SIZE THEN
        privSetError(eDlmsError.BUFFER_OVERFLOW, 'response APDU larger than APDU_BUFFER_SIZE');
        privHandleIFrame := -1;
        RETURN;
    END_IF
    IF uiLength > 0 THEN
        FOR uiIndex := 0 TO uiLength - 1 DO
            aApduRx[uiApduRxLength + uiIndex] := aRxFrame[uiStart + uiIndex];
        END_FOR
        uiApduRxLength := uiApduRxLength + uiLength;
    END_IF

    IF xRxSegmented THEN
        // request the next segment with RR
        IF privBuildFrame(bControl := USINT_TO_BYTE(SHL(usiReceiveSeq, 5)) OR gvlDlmsConst.HDLC_CTRL_RR, pInfo := 0, uiInfoLength := 0, xLlc := FALSE, xSegmented := FALSE) THEN
            usiRetry := 0;
            privSendFrame(eState);
        END_IF
        RETURN;
    END_IF

    IF privDecipherApdu() THEN
        privHandleIFrame := 1;
    ELSE
        privHandleIFrame := -1;
    END_IF

ELSIF (bMasked AND 16#0F) = 16#01 AND xTxSegActive THEN
    // RR (RRR P 0001) confirming a transmitted segment: send the next one
    IF BYTE_TO_USINT(SHR(bRxControl, 5)) = usiSendSeq THEN
        usiRetry := 0;
        privSendSegment(eState);
    ELSE
        privLog('RR with unexpected N(R) during segmented transmission ignored');
    END_IF
ELSIF bMasked = gvlDlmsConst.HDLC_CTRL_DM THEN
    xLinkUp := FALSE;
    privSetError(eDlmsError.DISCONNECTED_MODE, 'server answered with DM (link not connected)');
    privHandleIFrame := -1;
ELSIF bMasked = gvlDlmsConst.HDLC_CTRL_FRMR THEN
    privSetError(eDlmsError.FRAME_REJECT, 'server answered with FRMR');
    privHandleIFrame := -1;
ELSE
    privLog(CONCAT('unexpected HDLC frame ignored, control ', funDlmsBytesToHex(pData := ADR(bRxControl), uiLength := 1, xSeparator := FALSE)));
END_IF

END_METHOD
