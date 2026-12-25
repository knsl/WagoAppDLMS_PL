// Validates the assembled frame (FCS, HCS, addresses) and extracts control byte and information field.
// Frames for other addresses or with checksum errors are discarded (logged).
METHOD PRIVATE privParseFrame : BOOL
VAR
    uiPos : UINT;
    uiStart : UINT;
    wCrc : WORD;
    wReceived : WORD;
    uiIndex : UINT;
    xMatch : BOOL;
END_VAR

privParseFrame := FALSE;
xFrameReady := FALSE;

wCrc := funDlmsCrc16(pData := ADR(aRxFrame), uiLength := uiRxFrameLength - 2);
wReceived := BYTE_TO_WORD(aRxFrame[uiRxFrameLength - 2]) OR SHL(BYTE_TO_WORD(aRxFrame[uiRxFrameLength - 1]), 8);
IF wCrc <> wReceived THEN
    privLog('HDLC frame with FCS error discarded');
    RETURN;
END_IF

// Destination = client address (1 byte)
uiPos := 2;
IF aRxFrame[uiPos] <> bClientAddress THEN
    privLog(CONCAT('frame for other client address discarded: ', funDlmsBytesToHex(pData := ADR(aRxFrame[uiPos]), uiLength := 1, xSeparator := FALSE)));
    RETURN;
END_IF
uiPos := uiPos + 1;

// Source = server address (1, 2 or 4 bytes, last byte has LSB = 1)
uiStart := uiPos;
WHILE uiPos < uiRxFrameLength - 2 AND (aRxFrame[uiPos] AND 16#01) = 0 AND uiPos - uiStart < 4 DO
    uiPos := uiPos + 1;
END_WHILE
uiPos := uiPos + 1;
xMatch := (uiPos - uiStart) = USINT_TO_UINT(usiServerAddressLength);
IF xMatch THEN
    FOR uiIndex := 0 TO USINT_TO_UINT(usiServerAddressLength) - 1 DO
        IF aRxFrame[uiStart + uiIndex] <> aServerAddress[uiIndex] THEN
            xMatch := FALSE;
        END_IF
    END_FOR
END_IF
IF NOT xMatch THEN
    privLog(CONCAT('frame from other server address discarded: ', funDlmsBytesToHex(pData := ADR(aRxFrame[uiStart]), uiLength := uiPos - uiStart, xSeparator := FALSE)));
    RETURN;
END_IF

IF uiPos >= uiRxFrameLength - 2 THEN
    privLog('HDLC frame without control field discarded');
    RETURN;
END_IF
bRxControl := aRxFrame[uiPos];
uiPos := uiPos + 1;
xRxSegmented := (aRxFrame[0] AND gvlDlmsConst.HDLC_SEGMENT_BIT) <> 0;
uiRxInfoStart := uiPos;
uiRxInfoLength := 0;

IF uiPos < uiRxFrameLength - 2 THEN
    // HCS + information field
    IF uiPos + 2 > uiRxFrameLength - 2 THEN
        privLog('HDLC frame with truncated HCS discarded');
        RETURN;
    END_IF
    wCrc := funDlmsCrc16(pData := ADR(aRxFrame), uiLength := uiPos);
    wReceived := BYTE_TO_WORD(aRxFrame[uiPos]) OR SHL(BYTE_TO_WORD(aRxFrame[uiPos + 1]), 8);
    IF wCrc <> wReceived THEN
        privLog('HDLC frame with HCS error discarded');
        RETURN;
    END_IF
    uiRxInfoStart := uiPos + 2;
    uiRxInfoLength := uiRxFrameLength - 2 - uiRxInfoStart;
END_IF

xFrameReady := TRUE;
privParseFrame := TRUE;

END_METHOD
