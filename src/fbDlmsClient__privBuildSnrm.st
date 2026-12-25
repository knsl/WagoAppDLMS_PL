// SNRM with optional HDLC parameter negotiation (Green Book Ed.10, 8.4.5.3.2). The information field is only
// sent when the configured maximum information field lengths differ from the default 128 (window size 1).
METHOD PRIVATE privBuildSnrm : BOOL
VAR
    aInfo : ARRAY[0..31] OF BYTE;
    uiPos : UINT;
END_VAR

IF stConfig.uiHdlcMaxInfoTx = gvlDlmsConst.HDLC_DEFAULT_INFO_LENGTH AND stConfig.uiHdlcMaxInfoRx = gvlDlmsConst.HDLC_DEFAULT_INFO_LENGTH THEN
    privBuildSnrm := privBuildFrame(bControl := gvlDlmsConst.HDLC_CTRL_SNRM, pInfo := 0, uiInfoLength := 0, xLlc := FALSE, xSegmented := FALSE);
    RETURN;
END_IF

aInfo[0] := 16#81;
aInfo[1] := 16#80;
uiPos := 3;
// 05: maximum information field length - transmit (client -> server)
aInfo[uiPos] := 16#05;
IF stConfig.uiHdlcMaxInfoTx <= 16#80 THEN
    aInfo[uiPos + 1] := 1;
    aInfo[uiPos + 2] := UINT_TO_BYTE(stConfig.uiHdlcMaxInfoTx);
    uiPos := uiPos + 3;
ELSE
    aInfo[uiPos + 1] := 2;
    aInfo[uiPos + 2] := UINT_TO_BYTE(SHR(stConfig.uiHdlcMaxInfoTx, 8));
    aInfo[uiPos + 3] := UINT_TO_BYTE(stConfig.uiHdlcMaxInfoTx);
    uiPos := uiPos + 4;
END_IF
// 06: maximum information field length - receive (server -> client)
aInfo[uiPos] := 16#06;
IF stConfig.uiHdlcMaxInfoRx <= 16#80 THEN
    aInfo[uiPos + 1] := 1;
    aInfo[uiPos + 2] := UINT_TO_BYTE(stConfig.uiHdlcMaxInfoRx);
    uiPos := uiPos + 3;
ELSE
    aInfo[uiPos + 1] := 2;
    aInfo[uiPos + 2] := UINT_TO_BYTE(SHR(stConfig.uiHdlcMaxInfoRx, 8));
    aInfo[uiPos + 3] := UINT_TO_BYTE(stConfig.uiHdlcMaxInfoRx);
    uiPos := uiPos + 4;
END_IF
// 07 / 08: window size transmit / receive = 1
aInfo[uiPos] := 16#07;
aInfo[uiPos + 1] := 4;
aInfo[uiPos + 2] := 0;
aInfo[uiPos + 3] := 0;
aInfo[uiPos + 4] := 0;
aInfo[uiPos + 5] := 1;
aInfo[uiPos + 6] := 16#08;
aInfo[uiPos + 7] := 4;
aInfo[uiPos + 8] := 0;
aInfo[uiPos + 9] := 0;
aInfo[uiPos + 10] := 0;
aInfo[uiPos + 11] := 1;
uiPos := uiPos + 12;
aInfo[2] := UINT_TO_BYTE(uiPos - 3);

// The SNRM itself is short enough for the default info length
uiMaxInfoTx := gvlDlmsConst.HDLC_DEFAULT_INFO_LENGTH;
privBuildSnrm := privBuildFrame(bControl := gvlDlmsConst.HDLC_CTRL_SNRM, pInfo := ADR(aInfo), uiInfoLength := uiPos, xLlc := FALSE, xSegmented := FALSE);

END_METHOD
