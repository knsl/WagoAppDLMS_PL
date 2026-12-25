// DLMS/COSEM client over a WAGO serial interface (WagoAppCom.FbSerialInterface_cpt) with debug tap.
// Every byte sent to / received from the serial port is mirrored to the TCP debug tap (PLC = TCP server,
// default port 10000, records see fbDlmsDebugTap). Use test_env/dlms_tap_logger.py to capture and analyse.
FUNCTION_BLOCK fbDlmsSerialClient
VAR_INPUT
    xEnable : BOOL;
    // Rising edge: start the next read cycle immediately
    xReadNow : BOOL;
    stConfig : typDlmsConfig;

    // Serial interface, e.g. COM1 from the device tree
    I_Port : WagoAppCom.WagoTypesCom.I_WagoSysComBase;
    udiBaudrate : UDINT := 9600;
    usiDataBits : USINT := 8;
    eParity : WagoAppCom.WagoTypesCom.eTTYParity := WagoAppCom.WagoTypesCom.eTTYParity.None;
    eStopBits : WagoAppCom.WagoTypesCom.eTTYStopBits := WagoAppCom.WagoTypesCom.eTTYStopBits.One;
    eHandshake : WagoAppCom.WagoTypesCom.eTTYHandshake := WagoAppCom.WagoTypesCom.eTTYHandshake.None;
    ePhysical : WagoAppCom.WagoTypesCom.eTTYPhysicalLayer := WagoAppCom.WagoTypesCom.eTTYPhysicalLayer.RS485_HalfDuplex;

    // Debug tap (TCP server). The port is applied when the tap is enabled.
    xDebugTapEnable : BOOL := TRUE;
    wDebugTapPort : WORD := 10000;
    // Also send deciphered APDUs to the tap. Exposes plaintext data on Ethernet - commissioning only.
    xDebugTapPlaintext : BOOL := FALSE;
END_VAR
VAR_IN_OUT
    aObjects : ARRAY[1..gvlDlmsConst.MAX_OBJECTS] OF typDlmsObject;
    aValues : ARRAY[1..gvlDlmsConst.MAX_OBJECTS] OF typDlmsValue;
    // Keep in RETAIN / PERSISTENT memory when ciphering or HLS is used
    udiInvocationCounter : UDINT;
END_VAR
VAR_OUTPUT
    eState : eDlmsState;
    xBusy : BOOL;
    xAssociated : BOOL;
    xDone : BOOL;
    xError : BOOL;
    eError : eDlmsError;
    sErrorText : STRING(120);
    sLastEvent : STRING(120);
    udiCycleCount : UDINT;
    udiErrorCount : UDINT;
    tLastCycleTime : TIME;
    sServerSystemTitle : STRING(16);

    xPortOpen : BOOL;
    xPortError : BOOL;
    udiSerialTxBytes : UDINT;
    udiSerialRxBytes : UDINT;

    xTapListening : BOOL;
    xTapClientConnected : BOOL;
    sTapClientIp : STRING(20);
    udiTapRecordsDropped : UDINT;
END_VAR
VAR
    fbSerial : WagoAppCom.FbSerialInterface_cpt;
    fbClient : fbDlmsClient;
    fbTap : fbDlmsDebugTap;
    aSerialTx : ARRAY[0..gvlDlmsConst.FRAME_BUFFER_SIZE - 1] OF BYTE;
    aSerialRx : ARRAY[0..511] OF BYTE;
    udiTxBytes : UDINT;
    udiRxIndex : UDINT;
    xTxTrigger : BOOL;
    xTxBusy : BOOL;
    uiIndex : UINT;
    uiRxLength : UINT;
END_VAR

fbSerial(
    xOpen := xEnable,
    I_Port := I_Port,
    udiBaudrate := udiBaudrate,
    usiDataBits := usiDataBits,
    eParity := eParity,
    eStopBits := eStopBits,
    eHandshake := eHandshake,
    ePhysical := ePhysical,
    pTxBuffer := ADR(aSerialTx),
    udiTxNBytes := udiTxBytes,
    pRxBuffer := ADR(aSerialRx),
    udiRxBufferSize := SIZEOF(aSerialRx),
    xTxTrigger := xTxTrigger,
    udiRxIndex := udiRxIndex);
xPortOpen := fbSerial.xIsOpen;
xPortError := fbSerial.xError;

// Receive: serial -> client and tap
IF udiRxIndex > 0 THEN
    uiRxLength := UDINT_TO_UINT(MIN(udiRxIndex, SIZEOF(aSerialRx)));
    fbClient.mRxData(pData := ADR(aSerialRx), uiLength := uiRxLength);
    fbTap.mWrite(eRecord := eDlmsTapRecord.SERIAL_RX, pData := ADR(aSerialRx), uiLength := uiRxLength);
    udiSerialRxBytes := udiSerialRxBytes + UINT_TO_UDINT(uiRxLength);
    udiRxIndex := 0;
END_IF

// Transmission finished: the serial FB resets xTxTrigger
IF xTxBusy AND NOT xTxTrigger THEN
    xTxBusy := FALSE;
    fbClient.mTxDone();
END_IF
IF NOT fbSerial.xIsOpen THEN
    xTxBusy := FALSE;
    xTxTrigger := FALSE;
END_IF

IF xDebugTapEnable THEN
    fbClient.pTap := ADR(fbTap);
ELSE
    fbClient.pTap := 0;
END_IF
fbClient(
    xEnable := xEnable,
    xReadNow := xReadNow,
    xTransportReady := fbSerial.xIsOpen,
    stConfig := stConfig,
    xTapPlaintext := xDebugTapPlaintext,
    aObjects := aObjects,
    aValues := aValues,
    udiInvocationCounter := udiInvocationCounter);

// Transmit request: client -> serial and tap
IF fbClient.xTxRequest AND NOT xTxBusy AND fbSerial.xIsOpen AND fbClient.pTxData <> 0
    AND fbClient.uiTxLen > 0 AND fbClient.uiTxLen <= gvlDlmsConst.FRAME_BUFFER_SIZE
THEN
    FOR uiIndex := 0 TO fbClient.uiTxLen - 1 DO
        aSerialTx[uiIndex] := fbClient.pTxData[uiIndex];
    END_FOR
    udiTxBytes := UINT_TO_UDINT(fbClient.uiTxLen);
    xTxTrigger := TRUE;
    xTxBusy := TRUE;
    udiSerialTxBytes := udiSerialTxBytes + udiTxBytes;
    fbTap.mWrite(eRecord := eDlmsTapRecord.SERIAL_TX, pData := ADR(aSerialTx), uiLength := fbClient.uiTxLen);
END_IF

fbTap(xEnable := xDebugTapEnable, wPort := wDebugTapPort);

eState := fbClient.eState;
xBusy := fbClient.xBusy;
xAssociated := fbClient.xAssociated;
xDone := fbClient.xDone;
xError := fbClient.xError;
eError := fbClient.eError;
sErrorText := fbClient.sErrorText;
sLastEvent := fbClient.sLastEvent;
udiCycleCount := fbClient.udiCycleCount;
udiErrorCount := fbClient.udiErrorCount;
tLastCycleTime := fbClient.tLastCycleTime;
sServerSystemTitle := fbClient.sServerSystemTitle;
xTapListening := fbTap.xListening;
xTapClientConnected := fbTap.xClientConnected;
sTapClientIp := fbTap.sClientIp;
udiTapRecordsDropped := fbTap.udiRecordsDropped;

END_FUNCTION_BLOCK
