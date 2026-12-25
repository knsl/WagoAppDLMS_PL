// Requests transmission of aTxFrame and switches to the wait state. Stale receive data is discarded.
METHOD PRIVATE privSendFrame
VAR_INPUT
    eWaitState : eDlmsState;
END_VAR

pTxData := ADR(aTxFrame);
uiTxLen := uiTxFrameLength;
xTxRequest := TRUE;
tTxStart := TIME();
tWaitStart := tTxStart;
eState := eWaitState;

uiRxStreamLength := 0;
uiRxStreamPos := 0;
usiAssemblerState := 0;
uiRxFrameLength := 0;

END_METHOD
