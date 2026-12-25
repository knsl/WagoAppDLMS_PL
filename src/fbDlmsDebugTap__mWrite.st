// Queues one record. Returns FALSE if no client is connected or the ring buffer is full (record dropped).
METHOD mWrite : BOOL
VAR_INPUT
    eRecord : eDlmsTapRecord;
    pData : POINTER TO BYTE;
    uiLength : UINT;
END_VAR
VAR
    aHeader : ARRAY[0..7] OF BYTE;
    udiTimestamp : UDINT;
    udiNeeded : UDINT;
    uiIndex : UINT;
END_VAR

mWrite := FALSE;
IF NOT xClientConnected THEN
    RETURN;
END_IF
IF uiLength > gvlDlmsConst.TAP_MAX_PAYLOAD OR (uiLength > 0 AND pData = 0) THEN
    udiRecordsDropped := udiRecordsDropped + 1;
    RETURN;
END_IF

udiNeeded := gvlDlmsConst.TAP_HEADER_LENGTH + UINT_TO_UDINT(uiLength);
IF udiNeeded > gvlDlmsConst.TAP_RING_SIZE - udiUsed THEN
    udiRecordsDropped := udiRecordsDropped + 1;
    RETURN;
END_IF

udiTimestamp := TIME_TO_UDINT(TIME());
aHeader[0] := gvlDlmsConst.TAP_RECORD_MARKER;
aHeader[1] := eRecord;
aHeader[2] := UDINT_TO_BYTE(SHR(udiTimestamp, 24));
aHeader[3] := UDINT_TO_BYTE(SHR(udiTimestamp, 16));
aHeader[4] := UDINT_TO_BYTE(SHR(udiTimestamp, 8));
aHeader[5] := UDINT_TO_BYTE(udiTimestamp);
aHeader[6] := UINT_TO_BYTE(SHR(uiLength, 8));
aHeader[7] := UINT_TO_BYTE(uiLength);

FOR uiIndex := 0 TO 7 DO
    aRing[udiHead] := aHeader[uiIndex];
    udiHead := udiHead + 1;
    IF udiHead >= gvlDlmsConst.TAP_RING_SIZE THEN
        udiHead := 0;
    END_IF
END_FOR
IF uiLength > 0 THEN
    FOR uiIndex := 0 TO uiLength - 1 DO
        aRing[udiHead] := pData[uiIndex];
        udiHead := udiHead + 1;
        IF udiHead >= gvlDlmsConst.TAP_RING_SIZE THEN
            udiHead := 0;
        END_IF
    END_FOR
END_IF
udiUsed := udiUsed + udiNeeded;
udiRecordsWritten := udiRecordsWritten + 1;
mWrite := TRUE;

END_METHOD
