// Debug tap: mirrors records (serial Tx/Rx, optional plaintext APDUs, events) to one TCP client.
// The PLC is the TCP server (WagoAppSocket.FbTcpServerSingleConnect). Records are queued in a ring buffer
// and only while a client is connected; without a client, records are discarded.
// Record format (all integers big-endian):
//   [0]    16#A5 marker
//   [1]    record type (eDlmsTapRecord, ASCII 'T','R','t','r','E','I')
//   [2..5] PLC time stamp in ms (TIME() as UDINT, wraps after ~49 days)
//   [6..7] payload length
//   [8..]  payload
FUNCTION_BLOCK fbDlmsDebugTap
VAR_INPUT
    xEnable : BOOL := TRUE;
    // Listening port, applied on the rising edge of xEnable
    wPort : WORD := 10000;
END_VAR
VAR_OUTPUT
    xListening : BOOL;
    xClientConnected : BOOL;
    sClientIp : STRING(20);
    xError : BOOL;
    udiRecordsWritten : UDINT;
    udiRecordsDropped : UDINT;
    udiBytesSent : UDINT;
    udiBufferLevel : UDINT;
END_VAR
VAR
    fbServer : WagoAppSocket.FbTcpServerSingleConnect;
    aRing : ARRAY[0..gvlDlmsConst.TAP_RING_SIZE - 1] OF BYTE;
    udiHead : UDINT;
    udiTail : UDINT;
    udiUsed : UDINT;
    aTxBuffer : ARRAY[0..gvlDlmsConst.TAP_TX_CHUNK - 1] OF BYTE;
    xTxTrigger : BOOL;
    xTxBusy : BOOL;
    udiTxBytes : UDINT;
    aRxBuffer : ARRAY[0..255] OF BYTE;
    udiRxIndex : UDINT;
    xConnectedOld : BOOL;
    udiDroppedReported : UDINT;
    udiIndex : UDINT;
    udiCount : UDINT;
    sInfo : STRING(200);
END_VAR

fbServer(
    xOpen := xEnable,
    wPort := wPort,
    pTxBuffer := ADR(aTxBuffer),
    udiTxNBytes := udiTxBytes,
    pRxBuffer := ADR(aRxBuffer),
    udiRxBufferSize := SIZEOF(aRxBuffer),
    xTxTrigger := xTxTrigger,
    udiRxIndex := udiRxIndex);

xListening := fbServer.xIsOpen;
xClientConnected := fbServer.xConnected;
xError := fbServer.xError;
sClientIp := fbServer.sClientIP;

// Data from the tap client is not used
udiRxIndex := 0;

IF xTxBusy AND NOT xTxTrigger THEN
    xTxBusy := FALSE;
    udiBytesSent := udiBytesSent + udiTxBytes;
END_IF

IF NOT xClientConnected THEN
    udiHead := 0;
    udiTail := 0;
    udiUsed := 0;
    xTxBusy := FALSE;
    xTxTrigger := FALSE;
    udiDroppedReported := udiRecordsDropped;
ELSIF NOT xConnectedOld THEN
    sInfo := CONCAT('fbDlmsDebugTap ', gvlDlmsConst.LIB_VERSION);
    sInfo := CONCAT(sInfo, ' record=A5|type|ms_u32|len_u16|payload');
    mWriteText(eDlmsTapRecord.INFO, sInfo);
END_IF
xConnectedOld := xClientConnected;

IF xClientConnected AND udiRecordsDropped <> udiDroppedReported THEN
    sInfo := CONCAT('tap buffer overflow, records dropped: ', UDINT_TO_STRING(udiRecordsDropped - udiDroppedReported));
    IF mWriteText(eDlmsTapRecord.EVENT, sInfo) THEN
        udiDroppedReported := udiRecordsDropped;
    END_IF
END_IF

IF xClientConnected AND NOT xTxBusy AND udiUsed > 0 THEN
    udiCount := MIN(udiUsed, gvlDlmsConst.TAP_TX_CHUNK);
    FOR udiIndex := 0 TO udiCount - 1 DO
        aTxBuffer[udiIndex] := aRing[udiTail];
        udiTail := udiTail + 1;
        IF udiTail >= gvlDlmsConst.TAP_RING_SIZE THEN
            udiTail := 0;
        END_IF
    END_FOR
    udiUsed := udiUsed - udiCount;
    udiTxBytes := udiCount;
    xTxTrigger := TRUE;
    xTxBusy := TRUE;
END_IF

udiBufferLevel := udiUsed;

END_FUNCTION_BLOCK
