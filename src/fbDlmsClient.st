// DLMS/COSEM client (HDLC profile, logical name referencing) - transport independent protocol engine.
//
// Cycle: SNRM/UA -> AARQ/AARE -> [HLS-GMAC pass 3/4] -> GET for each enabled object -> DISC/UA -> poll delay.
// Security suite 0 (AES-GCM-128) with service specific global ciphering (glo-get / glo-action / glo-initiate),
// security policy given by stConfig.eSecurity. LLS (password) or HLS-GMAC authentication.
//
// Transport contract (see fbDlmsSerialClient):
//  - When xTxRequest is TRUE, send uiTxLen bytes at pTxData, then call mTxDone(). The data stays valid
//    until mTxDone() is called. The response timeout starts at mTxDone().
//  - Pass every received byte with mRxData() before calling the FB body.
//
// Values are written to aValues[i] for aObjects[i]. udiInvocationCounter must be kept in RETAIN/PERSISTENT
// memory by the caller when ciphering or HLS is used: the server rejects counters that were already used.
FUNCTION_BLOCK fbDlmsClient
VAR_INPUT
    xEnable : BOOL;
    // Rising edge starts the next read cycle immediately (POLL_DELAY / ERROR_DELAY)
    xReadNow : BOOL;
    xTransportReady : BOOL := TRUE;
    stConfig : typDlmsConfig;
    // Optional debug tap for events and plaintext APDUs (0 = off)
    pTap : POINTER TO fbDlmsDebugTap;
    // Mirror deciphered / not yet ciphered APDUs to the tap. Exposes plaintext on Ethernet - debugging only.
    xTapPlaintext : BOOL;
END_VAR
VAR_IN_OUT
    aObjects : ARRAY[1..gvlDlmsConst.MAX_OBJECTS] OF typDlmsObject;
    aValues : ARRAY[1..gvlDlmsConst.MAX_OBJECTS] OF typDlmsValue;
    udiInvocationCounter : UDINT;
END_VAR
VAR_OUTPUT
    // Transport request
    xTxRequest : BOOL;
    pTxData : POINTER TO BYTE;
    uiTxLen : UINT;

    eState : eDlmsState := eDlmsState.IDLE;
    xBusy : BOOL;
    xAssociated : BOOL;
    // TRUE for one call after a completed read cycle
    xDone : BOOL;
    // Session error of the last cycle; reset by the next completed cycle
    xError : BOOL;
    eError : eDlmsError := eDlmsError.NONE;
    sErrorText : STRING(120);
    sLastEvent : STRING(120);
    udiCycleCount : UDINT;
    udiErrorCount : UDINT;
    tLastCycleTime : TIME;
    // Negotiated parameters of the last association
    uiServerMaxReceivePdu : UINT;
    dwNegotiatedConformance : DWORD;
    uiHdlcMaxInfoTx : UINT;
    uiHdlcMaxInfoRx : UINT;
    sServerSystemTitle : STRING(16);
    udiServerInvocationCounter : UDINT;
    udiRxBytesDropped : UDINT;
END_VAR
VAR
    // ---------- time / edges ----------
    tNow : TIME;
    tWaitStart : TIME;
    tTxStart : TIME;
    tStateStart : TIME;
    tCycleStart : TIME;
    xEnableOld : BOOL;
    xReadNowOld : BOOL;
    xReadNowEdge : BOOL;

    // ---------- session ----------
    udiIc : UDINT;
    eSessionAuthentication : eDlmsAuthentication;
    eSessionSecurity : eDlmsSecurity;
    xSessionCiphered : BOOL;
    xSyncPhase : BOOL;
    xSyncRequested : BOOL;
    xIcSynced : BOOL;
    xLinkUp : BOOL;
    xErrorExit : BOOL;
    xAbort : BOOL;
    usiRetry : USINT;
    usiSendSeq : USINT;     // N(S) of the next I-frame
    usiReceiveSeq : USINT;  // N(R) = expected N(S) of the next server I-frame
    uiMaxInfoTx : UINT;
    uiMaxInfoRx : UINT;

    // ---------- configuration in binary form ----------
    bClientAddress : BYTE;
    aServerAddress : ARRAY[0..3] OF BYTE;
    usiServerAddressLength : USINT;
    aBlockCipherKey : ARRAY[0..15] OF BYTE;
    aAuthenticationKey : ARRAY[0..15] OF BYTE;
    aClientSystemTitle : ARRAY[0..7] OF BYTE;
    aServerSystemTitle : ARRAY[0..7] OF BYTE;
    xServerSystemTitleValid : BOOL;
    xServerIcValid : BOOL;
    aPassword : ARRAY[0..31] OF BYTE;
    uiPasswordLength : UINT;
    aCtoS : ARRAY[0..15] OF BYTE;
    aStoC : ARRAY[0..63] OF BYTE;
    uiStoCLength : UINT;
    dwRandom : DWORD := 16#2545F491;

    // ---------- current request ----------
    uiObjectIndex : UINT;
    uiGetClass : UINT;
    aGetObis : ARRAY[0..5] OF BYTE;
    usiGetAttribute : USINT;
    xScalerPhase : BOOL;
    axScalerDone : ARRAY[1..gvlDlmsConst.MAX_OBJECTS] OF BOOL;
    udiBlockNumber : UDINT;
    pResultData : POINTER TO BYTE;
    uiResultLength : UINT;
    usiResultDar : USINT;
    stSyncValue : typDlmsValue;

    // ---------- receive path ----------
    aRxStream : ARRAY[0..gvlDlmsConst.RX_STREAM_SIZE - 1] OF BYTE;
    uiRxStreamLength : UINT;
    uiRxStreamPos : UINT;
    aRxFrame : ARRAY[0..gvlDlmsConst.FRAME_BUFFER_SIZE - 1] OF BYTE;
    uiRxFrameLength : UINT;
    uiRxFrameExpected : UINT;
    usiAssemblerState : USINT;
    xFrameReady : BOOL;
    bRxControl : BYTE;
    xRxSegmented : BOOL;
    uiRxInfoStart : UINT;
    uiRxInfoLength : UINT;
    aApduRx : ARRAY[0..gvlDlmsConst.APDU_BUFFER_SIZE - 1] OF BYTE;
    uiApduRxLength : UINT;
    aApduPlain : ARRAY[0..gvlDlmsConst.APDU_BUFFER_SIZE - 1] OF BYTE;
    pApdu : POINTER TO BYTE;
    uiApduLength : UINT;
    aBlockData : ARRAY[0..gvlDlmsConst.APDU_BUFFER_SIZE - 1] OF BYTE;
    uiBlockDataLength : UINT;

    // ---------- transmit path ----------
    aTxFrame : ARRAY[0..gvlDlmsConst.FRAME_BUFFER_SIZE - 1] OF BYTE;
    uiTxFrameLength : UINT;
    aApduTx : ARRAY[0..gvlDlmsConst.APDU_BUFFER_SIZE - 1] OF BYTE;
    aApduCiphered : ARRAY[0..gvlDlmsConst.APDU_BUFFER_SIZE + 31] OF BYTE;
    // AAD scratch: SC || AK || plaintext (authentication only)
    aScratch : ARRAY[0..gvlDlmsConst.APDU_BUFFER_SIZE + 31] OF BYTE;
    // HDLC transmit segmentation (APDU larger than the negotiated max info tx)
    pTxSegData : POINTER TO BYTE;
    uiTxSegLength : UINT;
    uiTxSegOffset : UINT;
    xTxSegActive : BOOL;

    // ---------- temporaries ----------
    uiIndex : UINT;
    uiLength : UINT;
    iResult : INT;
    xFrame : BOOL;
    xFound : BOOL;
    bControl : BYTE;
    usiScalerAttribute : USINT;
END_VAR

// ===================== copy-in, edges =====================
udiIc := udiInvocationCounter;
xDone := FALSE;
tNow := TIME();
xReadNowEdge := xReadNow AND NOT xReadNowOld;
xReadNowOld := xReadNow;

IF xEnable AND NOT xEnableOld THEN
    FOR uiIndex := 1 TO gvlDlmsConst.MAX_OBJECTS DO
        axScalerDone[uiIndex] := FALSE;
    END_FOR
    xIcSynced := FALSE;
    xError := FALSE;
    eError := eDlmsError.NONE;
    sErrorText := '';
END_IF
xEnableOld := xEnable;

// ===================== transmit supervision =====================
IF xTxRequest THEN
    IF tNow - tTxStart > stConfig.tResponseTimeout + T#2S THEN
        xTxRequest := FALSE;
        xLinkUp := FALSE;
        privSetError(eDlmsError.TRANSPORT, 'transport did not confirm the transmission');
    END_IF
ELSE
    // ===================== receive path =====================
    xFrame := privAssembleRx();
    IF xFrame THEN
        xFrame := privParseFrame();
    END_IF

    // ===================== disable handling =====================
    IF NOT xEnable THEN
        CASE eState OF
            eDlmsState.IDLE, eDlmsState.DISC_SEND, eDlmsState.DISC_WAIT:
                ;
            eDlmsState.START_SESSION, eDlmsState.POLL_DELAY, eDlmsState.ERROR_DELAY, eDlmsState.SNRM_SEND:
                eState := eDlmsState.IDLE;
        ELSE
            IF xLinkUp THEN
                xAbort := TRUE;
                usiRetry := 0;
                eState := eDlmsState.DISC_SEND;
            ELSE
                eState := eDlmsState.IDLE;
            END_IF
        END_CASE
    END_IF

    // ===================== state machine =====================
    CASE eState OF
    eDlmsState.IDLE:
        xAssociated := FALSE;
        xLinkUp := FALSE;
        xAbort := FALSE;
        IF xEnable AND xTransportReady THEN
            eState := eDlmsState.START_SESSION;
        END_IF

    eDlmsState.START_SESSION:
        IF xTransportReady THEN
            xErrorExit := FALSE;
            xAbort := FALSE;
            IF privPrepareSession() THEN
                tCycleStart := tNow;
                uiObjectIndex := 0;
                xScalerPhase := FALSE;
                xSyncRequested := FALSE;
                eState := eDlmsState.SNRM_SEND;
            END_IF
        END_IF

    eDlmsState.SNRM_SEND:
        IF privBuildSnrm() THEN
            usiRetry := 0;
            privSendFrame(eDlmsState.SNRM_WAIT);
        END_IF

    eDlmsState.SNRM_WAIT:
        IF xFrame THEN
            bControl := bRxControl AND NOT gvlDlmsConst.HDLC_PF_BIT;
            IF bControl = gvlDlmsConst.HDLC_CTRL_UA THEN
                privParseUa();
                xLinkUp := TRUE;
                usiSendSeq := 0;
                usiReceiveSeq := 0;
                privLog(CONCAT('UA received, max info tx/rx ', CONCAT(UINT_TO_STRING(uiMaxInfoTx), CONCAT('/', UINT_TO_STRING(uiMaxInfoRx)))));
                eState := eDlmsState.AARQ_SEND;
            ELSIF bControl = gvlDlmsConst.HDLC_CTRL_DM THEN
                privSetError(eDlmsError.DISCONNECTED_MODE, 'SNRM answered with DM (server busy or wrong address)');
            ELSIF bControl = gvlDlmsConst.HDLC_CTRL_FRMR THEN
                privSetError(eDlmsError.FRAME_REJECT, 'SNRM answered with FRMR');
            ELSE
                privLog('unexpected frame while waiting for UA ignored');
            END_IF
        ELSE
            privCheckTimeout();
        END_IF

    eDlmsState.AARQ_SEND:
        uiLength := privBuildAarq();
        IF uiLength > 0 THEN
            privSendApdu(uiLength, 0, eDlmsState.AARQ_WAIT);
        END_IF

    eDlmsState.AARQ_WAIT:
        IF xFrame THEN
            iResult := privHandleIFrame();
            IF iResult = 1 THEN
                IF privParseAare() THEN
                    IF eSessionAuthentication = eDlmsAuthentication.HIGH_GMAC THEN
                        eState := eDlmsState.HLS_SEND;
                    ELSE
                        privAssociated();
                    END_IF
                END_IF
            END_IF
        ELSE
            privCheckTimeout();
        END_IF

    eDlmsState.HLS_SEND:
        uiLength := privBuildHlsReply();
        IF uiLength > 0 THEN
            IF xSessionCiphered THEN
                privSendApdu(uiLength, gvlDlmsConst.TAG_GLO_ACTION_REQUEST, eDlmsState.HLS_WAIT);
            ELSE
                privSendApdu(uiLength, 0, eDlmsState.HLS_WAIT);
            END_IF
        END_IF

    eDlmsState.HLS_WAIT:
        IF xFrame THEN
            iResult := privHandleIFrame();
            IF iResult = 1 THEN
                IF privCheckHlsReply() THEN
                    privAssociated();
                END_IF
            END_IF
        ELSE
            privCheckTimeout();
        END_IF

    eDlmsState.NEXT_OBJECT:
        IF xSyncPhase THEN
            IF NOT xSyncRequested THEN
                xSyncRequested := TRUE;
                uiGetClass := 1;
                usiGetAttribute := 2;
                xScalerPhase := FALSE;
                funDlmsObisFromString(sObis := stConfig.sInvocationCounterObis, pObis := ADR(aGetObis));
                eState := eDlmsState.GET_SEND;
            ELSE
                eState := eDlmsState.DISC_SEND;
            END_IF
        ELSE
            xFound := FALSE;
            WHILE NOT xFound AND uiObjectIndex < gvlDlmsConst.MAX_OBJECTS DO
                uiObjectIndex := uiObjectIndex + 1;
                IF aObjects[uiObjectIndex].xEnabled THEN
                    IF aValues[uiObjectIndex].sObis <> aObjects[uiObjectIndex].sObis
                        OR aValues[uiObjectIndex].uiClassId <> aObjects[uiObjectIndex].uiClassId
                        OR aValues[uiObjectIndex].usiAttribute <> aObjects[uiObjectIndex].usiAttribute
                    THEN
                        // object definition changed: forget old value and scaler
                        aValues[uiObjectIndex].sObis := aObjects[uiObjectIndex].sObis;
                        aValues[uiObjectIndex].uiClassId := aObjects[uiObjectIndex].uiClassId;
                        aValues[uiObjectIndex].usiAttribute := aObjects[uiObjectIndex].usiAttribute;
                        aValues[uiObjectIndex].xValid := FALSE;
                        aValues[uiObjectIndex].xScalerUnitValid := FALSE;
                        aValues[uiObjectIndex].siScaler := 0;
                        aValues[uiObjectIndex].usiUnit := 0;
                        axScalerDone[uiObjectIndex] := FALSE;
                    END_IF
                    IF funDlmsObisFromString(sObis := aObjects[uiObjectIndex].sObis, pObis := ADR(aGetObis)) THEN
                        xFound := TRUE;
                    ELSE
                        aValues[uiObjectIndex].xValid := FALSE;
                        aValues[uiObjectIndex].sText := 'invalid OBIS code';
                        aValues[uiObjectIndex].udiErrorCount := aValues[uiObjectIndex].udiErrorCount + 1;
                    END_IF
                END_IF
            END_WHILE

            IF xFound THEN
                uiGetClass := aObjects[uiObjectIndex].uiClassId;
                usiScalerAttribute := privScalerAttribute(uiClassId := uiGetClass, usiAttribute := aObjects[uiObjectIndex].usiAttribute);
                IF aObjects[uiObjectIndex].xReadScalerUnit AND usiScalerAttribute <> 0 AND NOT axScalerDone[uiObjectIndex] THEN
                    xScalerPhase := TRUE;
                    usiGetAttribute := usiScalerAttribute;
                ELSE
                    xScalerPhase := FALSE;
                    usiGetAttribute := aObjects[uiObjectIndex].usiAttribute;
                END_IF
                eState := eDlmsState.GET_SEND;
            ELSE
                eState := eDlmsState.DISC_SEND;
            END_IF
        END_IF

    eDlmsState.GET_SEND:
        uiBlockDataLength := 0;
        udiBlockNumber := 0;
        uiLength := privBuildGet(xNext := FALSE);
        IF xSessionCiphered THEN
            privSendApdu(uiLength, gvlDlmsConst.TAG_GLO_GET_REQUEST, eDlmsState.GET_WAIT);
        ELSE
            privSendApdu(uiLength, 0, eDlmsState.GET_WAIT);
        END_IF

    eDlmsState.GET_WAIT:
        IF xFrame THEN
            iResult := privHandleIFrame();
            IF iResult = 1 THEN
                iResult := privHandleGetResponse();
                IF iResult = 1 THEN
                    IF xSyncPhase THEN
                        privStoreSync();
                    ELSE
                        privStoreResult(usiValueAttribute := aObjects[uiObjectIndex].usiAttribute, stValue := aValues[uiObjectIndex]);
                    END_IF
                END_IF
            END_IF
        ELSE
            privCheckTimeout();
        END_IF

    eDlmsState.DISC_SEND:
        IF privBuildFrame(bControl := gvlDlmsConst.HDLC_CTRL_DISC, pInfo := 0, uiInfoLength := 0, xLlc := FALSE, xSegmented := FALSE) THEN
            usiRetry := 0;
            privSendFrame(eDlmsState.DISC_WAIT);
        END_IF

    eDlmsState.DISC_WAIT:
        IF xFrame THEN
            bControl := bRxControl AND NOT gvlDlmsConst.HDLC_PF_BIT;
            IF bControl = gvlDlmsConst.HDLC_CTRL_UA OR bControl = gvlDlmsConst.HDLC_CTRL_DM THEN
                privSessionEnd();
            END_IF
        ELSIF tNow - tWaitStart >= stConfig.tResponseTimeout THEN
            IF usiRetry < stConfig.usiRetries THEN
                usiRetry := usiRetry + 1;
                privSendFrame(eDlmsState.DISC_WAIT);
            ELSE
                privLog('no answer to DISC, link considered closed');
                privSessionEnd();
            END_IF
        END_IF

    eDlmsState.POLL_DELAY:
        IF xReadNowEdge OR tNow - tStateStart >= stConfig.tPollInterval THEN
            eState := eDlmsState.START_SESSION;
        END_IF

    eDlmsState.ERROR_DELAY:
        IF xReadNowEdge OR tNow - tStateStart >= stConfig.tErrorDelay THEN
            eState := eDlmsState.START_SESSION;
        END_IF
    END_CASE
END_IF

// A received frame is consumed in this cycle or dropped
xFrameReady := FALSE;

// ===================== copy-out =====================
udiInvocationCounter := udiIc;
xBusy := eState <> eDlmsState.IDLE AND eState <> eDlmsState.POLL_DELAY AND eState <> eDlmsState.ERROR_DELAY;
uiHdlcMaxInfoTx := uiMaxInfoTx;
uiHdlcMaxInfoRx := uiMaxInfoRx;

END_FUNCTION_BLOCK
