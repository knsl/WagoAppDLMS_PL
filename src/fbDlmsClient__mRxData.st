// Passes received transport bytes to the client. Call before the FB body. Returns FALSE if bytes had to be
// dropped because the receive stream buffer is full (counted in udiRxBytesDropped).
METHOD mRxData : BOOL
VAR_INPUT
    pData : POINTER TO BYTE;
    uiLength : UINT;
END_VAR
VAR
    uiIndex : UINT;
    uiRemaining : UINT;
    uiCopy : UINT;
END_VAR

mRxData := TRUE;
IF pData = 0 OR uiLength = 0 THEN
    RETURN;
END_IF

// Move not yet processed bytes to the start of the stream buffer
IF uiRxStreamPos > 0 THEN
    uiRemaining := uiRxStreamLength - uiRxStreamPos;
    IF uiRemaining > 0 THEN
        FOR uiIndex := 0 TO uiRemaining - 1 DO
            aRxStream[uiIndex] := aRxStream[uiRxStreamPos + uiIndex];
        END_FOR
    END_IF
    uiRxStreamLength := uiRemaining;
    uiRxStreamPos := 0;
END_IF

uiCopy := MIN(uiLength, gvlDlmsConst.RX_STREAM_SIZE - uiRxStreamLength);
IF uiCopy > 0 THEN
    FOR uiIndex := 0 TO uiCopy - 1 DO
        aRxStream[uiRxStreamLength + uiIndex] := pData[uiIndex];
    END_FOR
    uiRxStreamLength := uiRxStreamLength + uiCopy;
END_IF
IF uiCopy < uiLength THEN
    udiRxBytesDropped := udiRxBytesDropped + (uiLength - uiCopy);
    mRxData := FALSE;
END_IF

END_METHOD
