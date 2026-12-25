// Converts and validates the configuration for the next session. Decides whether the invocation counter
// is synchronised first (public client without security).
METHOD PRIVATE privPrepareSession : BOOL
VAR
    xNeedKeys : BOOL;
    xNeedAuthenticationKey : BOOL;
    uiUpper : UINT;
    uiLower : UINT;
    uiLength : UINT;
    uiIndex : UINT;
    aObisCheck : ARRAY[0..5] OF BYTE;
END_VAR

privPrepareSession := FALSE;

xNeedKeys := stConfig.eSecurity <> eDlmsSecurity.NONE OR stConfig.eAuthentication = eDlmsAuthentication.HIGH_GMAC;
xNeedAuthenticationKey := (stConfig.eSecurity AND gvlDlmsConst.SC_AUTHENTICATION_BIT) <> 0
                          OR stConfig.eAuthentication = eDlmsAuthentication.HIGH_GMAC;
xSyncPhase := stConfig.xSyncInvocationCounter AND xNeedKeys AND NOT xIcSynced;

IF xSyncPhase THEN
    bClientAddress := USINT_TO_BYTE(SHL(stConfig.usiSyncClientAddress, 1) OR 1);
    eSessionAuthentication := eDlmsAuthentication.NONE;
    eSessionSecurity := eDlmsSecurity.NONE;
    IF stConfig.usiSyncClientAddress = 0 OR stConfig.usiSyncClientAddress > 127 THEN
        privSetError(eDlmsError.INVALID_CONFIG, 'usiSyncClientAddress must be 1..127');
        RETURN;
    END_IF
    IF NOT funDlmsObisFromString(sObis := stConfig.sInvocationCounterObis, pObis := ADR(aObisCheck)) THEN
        privSetError(eDlmsError.INVALID_CONFIG, 'sInvocationCounterObis is not a valid OBIS code');
        RETURN;
    END_IF
ELSE
    bClientAddress := USINT_TO_BYTE(SHL(stConfig.usiClientAddress, 1) OR 1);
    eSessionAuthentication := stConfig.eAuthentication;
    eSessionSecurity := stConfig.eSecurity;
END_IF
xSessionCiphered := eSessionSecurity <> eDlmsSecurity.NONE;

IF stConfig.usiClientAddress = 0 OR stConfig.usiClientAddress > 127 THEN
    privSetError(eDlmsError.INVALID_CONFIG, 'usiClientAddress must be 1..127');
    RETURN;
END_IF
IF stConfig.eSecurity <> eDlmsSecurity.NONE AND stConfig.eSecurity <> eDlmsSecurity.AUTHENTICATION
    AND stConfig.eSecurity <> eDlmsSecurity.ENCRYPTION AND stConfig.eSecurity <> eDlmsSecurity.AUTHENTICATED_ENCRYPTION
THEN
    privSetError(eDlmsError.INVALID_CONFIG, 'eSecurity invalid');
    RETURN;
END_IF

// Server HDLC address (Green Book Ed.10, 8.4.2.2): 7 bit groups shifted left, LSB = 1 marks the last byte
uiUpper := stConfig.uiServerLogicalAddress;
uiLower := stConfig.uiServerPhysicalAddress;
CASE stConfig.eAddressSize OF
eDlmsAddressSize.ONE_BYTE:
    IF uiUpper > 127 THEN
        privSetError(eDlmsError.INVALID_CONFIG, 'server logical address > 127');
        RETURN;
    END_IF
    aServerAddress[0] := UINT_TO_BYTE(SHL(uiUpper, 1) OR 1);
    usiServerAddressLength := 1;
eDlmsAddressSize.TWO_BYTES:
    IF uiUpper > 127 OR uiLower > 127 THEN
        privSetError(eDlmsError.INVALID_CONFIG, 'server address > 127 for 2 byte addressing');
        RETURN;
    END_IF
    aServerAddress[0] := UINT_TO_BYTE(SHL(uiUpper, 1));
    aServerAddress[1] := UINT_TO_BYTE(SHL(uiLower, 1) OR 1);
    usiServerAddressLength := 2;
eDlmsAddressSize.FOUR_BYTES:
    IF uiUpper > 16383 OR uiLower > 16383 THEN
        privSetError(eDlmsError.INVALID_CONFIG, 'server address > 16383 for 4 byte addressing');
        RETURN;
    END_IF
    aServerAddress[0] := UINT_TO_BYTE(SHL(SHR(uiUpper, 7) AND 16#7F, 1));
    aServerAddress[1] := UINT_TO_BYTE(SHL(uiUpper AND 16#7F, 1));
    aServerAddress[2] := UINT_TO_BYTE(SHL(SHR(uiLower, 7) AND 16#7F, 1));
    aServerAddress[3] := UINT_TO_BYTE(SHL(uiLower AND 16#7F, 1) OR 1);
    usiServerAddressLength := 4;
ELSE
    privSetError(eDlmsError.INVALID_CONFIG, 'eAddressSize invalid');
    RETURN;
END_CASE

IF xNeedKeys THEN
    IF funDlmsHexToBytes(sHex := stConfig.sBlockCipherKey, pDest := ADR(aBlockCipherKey), uiDestSize := 16) <> 16 THEN
        privSetError(eDlmsError.INVALID_CONFIG, 'sBlockCipherKey must be 16 bytes hex');
        RETURN;
    END_IF
    IF funDlmsHexToBytes(sHex := stConfig.sClientSystemTitle, pDest := ADR(aClientSystemTitle), uiDestSize := 8) <> 8 THEN
        privSetError(eDlmsError.INVALID_CONFIG, 'sClientSystemTitle must be 8 bytes hex');
        RETURN;
    END_IF
END_IF
IF xNeedAuthenticationKey THEN
    IF funDlmsHexToBytes(sHex := stConfig.sAuthenticationKey, pDest := ADR(aAuthenticationKey), uiDestSize := 16) <> 16 THEN
        privSetError(eDlmsError.INVALID_CONFIG, 'sAuthenticationKey must be 16 bytes hex');
        RETURN;
    END_IF
END_IF

IF eSessionAuthentication = eDlmsAuthentication.LOW THEN
    uiLength := INT_TO_UINT(LEN(stConfig.sPassword));
    IF uiLength = 0 OR uiLength > gvlDlmsConst.MAX_PASSWORD_LENGTH THEN
        privSetError(eDlmsError.INVALID_CONFIG, 'sPassword must have 1..32 characters for LLS');
        RETURN;
    END_IF
    FOR uiIndex := 0 TO uiLength - 1 DO
        aPassword[uiIndex] := stConfig.sPassword[uiIndex];
    END_FOR
    uiPasswordLength := uiLength;
ELSIF eSessionAuthentication <> eDlmsAuthentication.NONE AND eSessionAuthentication <> eDlmsAuthentication.HIGH_GMAC THEN
    privSetError(eDlmsError.INVALID_CONFIG, 'eAuthentication not supported');
    RETURN;
END_IF

IF stConfig.uiMaxReceivePduSize < 64 THEN
    privSetError(eDlmsError.INVALID_CONFIG, 'uiMaxReceivePduSize must be >= 64');
    RETURN;
END_IF
IF stConfig.uiHdlcMaxInfoTx < 32 OR stConfig.uiHdlcMaxInfoTx > gvlDlmsConst.HDLC_MAX_INFO_LENGTH
    OR stConfig.uiHdlcMaxInfoRx < 32 OR stConfig.uiHdlcMaxInfoRx > gvlDlmsConst.HDLC_MAX_INFO_LENGTH
THEN
    privSetError(eDlmsError.INVALID_CONFIG, 'HDLC max info length must be 32..2030');
    RETURN;
END_IF

// Defaults until the UA has been received
uiMaxInfoTx := gvlDlmsConst.HDLC_DEFAULT_INFO_LENGTH;
uiMaxInfoRx := gvlDlmsConst.HDLC_DEFAULT_INFO_LENGTH;
xServerSystemTitleValid := FALSE;
xServerIcValid := FALSE;
xLinkUp := FALSE;
xAssociated := FALSE;
xTxSegActive := FALSE;
usiSendSeq := 0;
usiReceiveSeq := 0;

IF xSyncPhase THEN
    privLog('session start: invocation counter synchronisation (public client)');
ELSE
    privLog(CONCAT('session start, invocation counter ', UDINT_TO_STRING(udiIc)));
END_IF
privPrepareSession := TRUE;

END_METHOD
