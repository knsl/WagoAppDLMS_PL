// Sends the plain APDU in aApduTx as HDLC I-frame. bGloTag <> 0 protects it with the service specific
// global ciphering tag first (glo-get-request C8, glo-action-request CB).
METHOD PRIVATE privSendApdu
VAR_INPUT
    uiLength : UINT;
    bGloTag : BYTE;
    eWaitState : eDlmsState;
END_VAR
VAR
    pData : POINTER TO BYTE;
    uiDataLength : UINT;
END_VAR

IF uiLength = 0 THEN
    RETURN;
END_IF

IF bGloTag <> 0 THEN
    privTapApdu(eRecord := eDlmsTapRecord.APDU_TX, pData := ADR(aApduTx), uiLength := uiLength);
    uiDataLength := privCipherApdu(bTag := bGloTag, pPlain := ADR(aApduTx), uiPlainLength := uiLength,
                                   pOut := ADR(aApduCiphered), uiOutSize := SIZEOF(aApduCiphered));
    IF uiDataLength = 0 THEN
        RETURN; // privCipherApdu reported the error
    END_IF
    pData := ADR(aApduCiphered);
ELSE
    pData := ADR(aApduTx);
    uiDataLength := uiLength;
END_IF

// I-frame control: RRR P SSS 0, P = 1. APDUs longer than the negotiated max info tx are sent in segments
// (Green Book Ed.10, 8.4.5.4.4); privSendSegment sends the first one, privHandleIFrame the rest after each RR.
pTxSegData := pData;
uiTxSegLength := uiDataLength;
uiTxSegOffset := 0;
uiApduRxLength := 0;
usiRetry := 0;
privSendSegment(eWaitState);

END_METHOD
