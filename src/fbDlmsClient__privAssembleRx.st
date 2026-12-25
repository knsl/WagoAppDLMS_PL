// HDLC frame assembler. Searches the receive stream for 7E | A?xx ... | 7E using the frame length of the format
// field. Stores format .. FCS (without flags) in aRxFrame. Processing stops after one complete frame; the rest of
// the stream is kept for the next call. Returns TRUE if a frame is ready.
METHOD PRIVATE privAssembleRx : BOOL
VAR
    bByte : BYTE;
END_VAR

privAssembleRx := FALSE;
WHILE uiRxStreamPos < uiRxStreamLength DO
    bByte := aRxStream[uiRxStreamPos];
    uiRxStreamPos := uiRxStreamPos + 1;

    CASE usiAssemblerState OF
    0: // hunt for opening flag
        IF bByte = gvlDlmsConst.HDLC_FLAG THEN
            usiAssemblerState := 1;
        END_IF

    1: // flag seen, expect format byte
        IF bByte = gvlDlmsConst.HDLC_FLAG THEN
            ; // inter-frame fill
        ELSIF (bByte AND 16#F0) = gvlDlmsConst.HDLC_FORMAT_TYPE3 THEN
            aRxFrame[0] := bByte;
            uiRxFrameLength := 1;
            usiAssemblerState := 2;
        ELSE
            usiAssemblerState := 0;
        END_IF

    2: // collect format .. FCS
        aRxFrame[uiRxFrameLength] := bByte;
        uiRxFrameLength := uiRxFrameLength + 1;
        IF uiRxFrameLength = 2 THEN
            uiRxFrameExpected := SHL(BYTE_TO_UINT(aRxFrame[0] AND 16#07), 8) OR BYTE_TO_UINT(aRxFrame[1]);
            IF uiRxFrameExpected < 7 OR uiRxFrameExpected > gvlDlmsConst.FRAME_BUFFER_SIZE - 2 THEN
                privLog('HDLC frame with invalid length field discarded');
                usiAssemblerState := 0;
            END_IF
        ELSIF uiRxFrameLength >= uiRxFrameExpected THEN
            usiAssemblerState := 3;
        END_IF

    3: // closing flag
        IF bByte = gvlDlmsConst.HDLC_FLAG THEN
            // the closing flag may also open the next frame
            usiAssemblerState := 1;
            privAssembleRx := TRUE;
            RETURN;
        ELSE
            privLog('HDLC frame without closing flag discarded');
            usiAssemblerState := 0;
        END_IF
    ELSE
        usiAssemblerState := 0;
    END_CASE
END_WHILE

END_METHOD
