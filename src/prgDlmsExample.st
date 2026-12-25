// Example: reads a DLMS meter on COM1 (RS-485, 9600 8N1) every 10 s and provides a debug tap on TCP port 10000.
// Default: LLS (password) without ciphering, like the first implementation.
// For a ciphered association (HLS-GMAC + authenticated encryption) see the commented block in the init section.
PROGRAM prgDlmsExample
VAR
    fbDlms : fbDlmsSerialClient;
    stConfig : typDlmsConfig;
    aObjects : ARRAY[1..gvlDlmsConst.MAX_OBJECTS] OF typDlmsObject;
    aValues : ARRAY[1..gvlDlmsConst.MAX_OBJECTS] OF typDlmsValue;
    xInit : BOOL;
    xEnable : BOOL := TRUE;
    xReadNow : BOOL;

    lrActiveEnergyImport : LREAL;   // 1.0.1.8.0.255 (scaled, unit from aValues[1].usiUnit)
    lrActiveEnergyExport : LREAL;   // 1.0.2.8.0.255
    lrVoltageL1 : LREAL;            // 1.0.32.7.0.255
    sMeterTime : STRING(80);        // 0.0.1.0.0.255
END_VAR
VAR RETAIN
    // The server rejects already used invocation counters: keep the counter over power cycles
    udiInvocationCounter : UDINT;
END_VAR

IF NOT xInit THEN
    xInit := TRUE;

    stConfig.eAddressSize := eDlmsAddressSize.TWO_BYTES;
    stConfig.usiClientAddress := 1;
    stConfig.uiServerLogicalAddress := 1;
    stConfig.uiServerPhysicalAddress := 17;
    stConfig.eAuthentication := eDlmsAuthentication.LOW;
    stConfig.sPassword := '12345678';
    stConfig.eSecurity := eDlmsSecurity.NONE;

    (* Ciphered association, security suite 0 (keys are examples from Green Book Ed.10, Table 123):
    stConfig.usiClientAddress := 1;
    stConfig.eAuthentication := eDlmsAuthentication.HIGH_GMAC;
    stConfig.eSecurity := eDlmsSecurity.AUTHENTICATED_ENCRYPTION;
    stConfig.sBlockCipherKey := '000102030405060708090A0B0C0D0E0F';
    stConfig.sAuthenticationKey := 'D0D1D2D3D4D5D6D7D8D9DADBDCDDDEDF';
    stConfig.sClientSystemTitle := '4D4D4D0000000001';
    stConfig.xSyncInvocationCounter := TRUE;          // read 0.0.43.1.0.255 with the public client (16) first
    stConfig.usiSyncClientAddress := 16;
    stConfig.sInvocationCounterObis := '0.0.43.1.0.255';
    *)

    stConfig.tResponseTimeout := T#3S;
    stConfig.usiRetries := 2;
    stConfig.tPollInterval := T#10S;
    stConfig.tErrorDelay := T#5S;

    aObjects[1].xEnabled := TRUE;
    aObjects[1].uiClassId := 3;
    aObjects[1].sObis := '1.0.1.8.0.255';
    aObjects[1].usiAttribute := 2;

    aObjects[2].xEnabled := TRUE;
    aObjects[2].uiClassId := 3;
    aObjects[2].sObis := '1.0.2.8.0.255';
    aObjects[2].usiAttribute := 2;

    aObjects[3].xEnabled := TRUE;
    aObjects[3].uiClassId := 3;
    aObjects[3].sObis := '1.0.32.7.0.255';
    aObjects[3].usiAttribute := 2;

    aObjects[4].xEnabled := TRUE;
    aObjects[4].uiClassId := 8;
    aObjects[4].sObis := '0.0.1.0.0.255';
    aObjects[4].usiAttribute := 2;
    aObjects[4].xReadScalerUnit := FALSE;
END_IF

fbDlms(
    xEnable := xEnable,
    xReadNow := xReadNow,
    stConfig := stConfig,
    I_Port := COM1,
    udiBaudrate := 9600,
    usiDataBits := 8,
    eParity := WagoAppCom.WagoTypesCom.eTTYParity.None,
    eStopBits := WagoAppCom.WagoTypesCom.eTTYStopBits.One,
    eHandshake := WagoAppCom.WagoTypesCom.eTTYHandshake.None,
    ePhysical := WagoAppCom.WagoTypesCom.eTTYPhysicalLayer.RS485_HalfDuplex,
    xDebugTapEnable := TRUE,
    wDebugTapPort := 10000,
    xDebugTapPlaintext := FALSE,
    aObjects := aObjects,
    aValues := aValues,
    udiInvocationCounter := udiInvocationCounter);

IF aValues[1].xValid THEN
    lrActiveEnergyImport := aValues[1].lrValue;
END_IF
IF aValues[2].xValid THEN
    lrActiveEnergyExport := aValues[2].lrValue;
END_IF
IF aValues[3].xValid THEN
    lrVoltageL1 := aValues[3].lrValue;
END_IF
IF aValues[4].xValid THEN
    sMeterTime := aValues[4].sText;
END_IF

END_PROGRAM
