// Builds an HDLC frame type 3 in aTxFrame (Green Book Ed.10, 8.4.1):
// 7E | format(2) | server address | client address | control | [HCS | (LLC) info] | FCS | 7E
// HCS and FCS: CRC-16/X.25, transmitted least significant byte first.
METHOD PRIVATE privBuildFrame : BOOL
VAR_INPUT
    bControl : BYTE;
    pInfo : POINTER TO BYTE;
    uiInfoLength : UINT;
    // Prefix the information field with the LLC header E6 E6 00 (client request)
    xLlc : BOOL;
    // Set the segmentation bit S in the frame format field (more segments follow)
    xSegmented : BOOL;
END_VAR
VAR
    uiInfoTotal : UINT;
    uiFrameLength : UINT;
    uiIndex : UINT;
    uiPos : UINT;
    wCrc : WORD;
END_VAR

privBuildFrame := FALSE;
uiInfoTotal := uiInfoLength;
IF xLlc THEN
    uiInfoTotal := uiInfoTotal + 3;
END_IF
IF uiInfoTotal > uiMaxInfoTx OR (uiInfoLength > 0 AND pInfo = 0) THEN
    privSetError(eDlmsError.APDU_TOO_LONG, CONCAT('information field exceeds max info tx: ', UINT_TO_STRING(uiInfoTotal)));
    RETURN;
END_IF

// Frame length: format .. FCS, without flags
uiFrameLength := 2 + USINT_TO_UINT(usiServerAddressLength) + 1 + 1 + 2;
IF uiInfoTotal > 0 THEN
    uiFrameLength := uiFrameLength + 2 + uiInfoTotal;
END_IF

aTxFrame[0] := gvlDlmsConst.HDLC_FLAG;
aTxFrame[1] := gvlDlmsConst.HDLC_FORMAT_TYPE3 OR (UINT_TO_BYTE(SHR(uiFrameLength, 8)) AND 16#07);
IF xSegmented THEN
    aTxFrame[1] := aTxFrame[1] OR gvlDlmsConst.HDLC_SEGMENT_BIT;
END_IF
aTxFrame[2] := UINT_TO_BYTE(uiFrameLength);
uiPos := 3;
FOR uiIndex := 0 TO USINT_TO_UINT(usiServerAddressLength) - 1 DO
    aTxFrame[uiPos] := aServerAddress[uiIndex];
    uiPos := uiPos + 1;
END_FOR
aTxFrame[uiPos] := bClientAddress;
aTxFrame[uiPos + 1] := bControl;
uiPos := uiPos + 2;

IF uiInfoTotal > 0 THEN
    wCrc := funDlmsCrc16(pData := ADR(aTxFrame[1]), uiLength := uiPos - 1);
    aTxFrame[uiPos] := WORD_TO_BYTE(wCrc);
    aTxFrame[uiPos + 1] := WORD_TO_BYTE(SHR(wCrc, 8));
    uiPos := uiPos + 2;
    IF xLlc THEN
        aTxFrame[uiPos] := gvlDlmsConst.LLC_DST_LSAP;
        aTxFrame[uiPos + 1] := gvlDlmsConst.LLC_SRC_LSAP_REQUEST;
        aTxFrame[uiPos + 2] := gvlDlmsConst.LLC_QUALITY;
        uiPos := uiPos + 3;
    END_IF
    IF uiInfoLength > 0 THEN
        FOR uiIndex := 0 TO uiInfoLength - 1 DO
            aTxFrame[uiPos + uiIndex] := pInfo[uiIndex];
        END_FOR
        uiPos := uiPos + uiInfoLength;
    END_IF
END_IF

wCrc := funDlmsCrc16(pData := ADR(aTxFrame[1]), uiLength := uiPos - 1);
aTxFrame[uiPos] := WORD_TO_BYTE(wCrc);
aTxFrame[uiPos + 1] := WORD_TO_BYTE(SHR(wCrc, 8));
aTxFrame[uiPos + 2] := gvlDlmsConst.HDLC_FLAG;
uiTxFrameLength := uiPos + 3;
privBuildFrame := TRUE;

END_METHOD
