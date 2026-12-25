// Sends the next HDLC I-frame of the APDU prepared by privSendApdu (pTxSegData / uiTxSegLength / uiTxSegOffset).
// The first segment carries the LLC header E6 E6 00. All but the last segment have the segmentation bit set;
// the server confirms each of them with RR (Green Book Ed.10, 8.4.5.4.4).
METHOD PRIVATE privSendSegment
VAR_INPUT
    eWaitState : eDlmsState;
END_VAR
VAR
    xFirst : BOOL;
    uiChunk : UINT;
    uiRemaining : UINT;
    bControl : BYTE;
END_VAR

xFirst := uiTxSegOffset = 0;
uiRemaining := uiTxSegLength - uiTxSegOffset;
IF xFirst THEN
    IF uiMaxInfoTx <= 3 THEN
        privSetError(eDlmsError.APDU_TOO_LONG, 'max info tx too small for the LLC header');
        RETURN;
    END_IF
    uiChunk := MIN(uiRemaining, uiMaxInfoTx - 3);
ELSE
    uiChunk := MIN(uiRemaining, uiMaxInfoTx);
END_IF
xTxSegActive := uiChunk < uiRemaining;

bControl := USINT_TO_BYTE(SHL(usiReceiveSeq, 5) OR SHL(usiSendSeq, 1)) OR gvlDlmsConst.HDLC_PF_BIT;
IF privBuildFrame(bControl := bControl, pInfo := pTxSegData + uiTxSegOffset, uiInfoLength := uiChunk,
                  xLlc := xFirst, xSegmented := xTxSegActive) THEN
    usiSendSeq := (usiSendSeq + 1) AND 16#07;
    uiTxSegOffset := uiTxSegOffset + uiChunk;
    privSendFrame(eWaitState);
ELSE
    xTxSegActive := FALSE;
END_IF

END_METHOD
