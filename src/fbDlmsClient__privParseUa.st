// Evaluates the HDLC parameter negotiation result in the UA frame. Parameter direction is seen from the server:
// 05 = server transmit (= client receive), 06 = server receive (= client transmit). Missing = default 128.
METHOD PRIVATE privParseUa
VAR
    uiPos : UINT;
    uiEnd : UINT;
    usiId : USINT;
    usiLength : USINT;
    uiValue : UINT;
    uiIndex : UINT;
    uiServerTx : UINT;
    uiServerRx : UINT;
END_VAR

uiServerTx := gvlDlmsConst.HDLC_DEFAULT_INFO_LENGTH;
uiServerRx := gvlDlmsConst.HDLC_DEFAULT_INFO_LENGTH;

IF uiRxInfoLength >= 3 THEN
    uiPos := uiRxInfoStart;
    IF aRxFrame[uiPos] = 16#81 AND aRxFrame[uiPos + 1] = 16#80 THEN
        uiEnd := uiPos + 3 + BYTE_TO_UINT(aRxFrame[uiPos + 2]);
        IF uiEnd > uiRxInfoStart + uiRxInfoLength THEN
            uiEnd := uiRxInfoStart + uiRxInfoLength;
        END_IF
        uiPos := uiPos + 3;
        WHILE uiPos + 2 <= uiEnd DO
            usiId := BYTE_TO_USINT(aRxFrame[uiPos]);
            usiLength := BYTE_TO_USINT(aRxFrame[uiPos + 1]);
            uiPos := uiPos + 2;
            IF uiPos + USINT_TO_UINT(usiLength) > uiEnd OR usiLength > 4 THEN
                EXIT;
            END_IF
            uiValue := 0;
            FOR uiIndex := 1 TO USINT_TO_UINT(usiLength) DO
                uiValue := SHL(uiValue, 8) OR BYTE_TO_UINT(aRxFrame[uiPos + uiIndex - 1]);
            END_FOR
            IF usiId = 5 AND uiValue > 0 THEN
                uiServerTx := uiValue;
            ELSIF usiId = 6 AND uiValue > 0 THEN
                uiServerRx := uiValue;
            END_IF
            uiPos := uiPos + USINT_TO_UINT(usiLength);
        END_WHILE
    END_IF
END_IF

uiMaxInfoTx := MIN(uiServerRx, stConfig.uiHdlcMaxInfoTx, gvlDlmsConst.HDLC_MAX_INFO_LENGTH);
uiMaxInfoRx := MIN(uiServerTx, gvlDlmsConst.HDLC_MAX_INFO_LENGTH);

END_METHOD
