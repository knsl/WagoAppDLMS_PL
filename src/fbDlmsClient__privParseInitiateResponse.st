// xDLMS InitiateResponse (A-XDR): 08 | negotiated-QoS OPTIONAL | version | 5F 1F 04 00 conformance(3)
//                                   | server-max-receive-pdu-size(2) | vaa-name(2)
METHOD PRIVATE privParseInitiateResponse : BOOL
VAR_INPUT
    pData : POINTER TO BYTE;
    uiLength : UINT;
END_VAR
VAR
    uiPos : UINT;
END_VAR

privParseInitiateResponse := FALSE;
IF pData^ = gvlDlmsConst.TAG_CONFIRMED_SERVICE_ERROR THEN
    privSetError(eDlmsError.AARE_REJECTED, CONCAT('confirmed service error ', funDlmsBytesToHex(pData := pData, uiLength := MIN(uiLength, 4), xSeparator := TRUE)));
    RETURN;
END_IF
IF pData^ <> gvlDlmsConst.TAG_INITIATE_RESPONSE OR uiLength < 13 THEN
    privSetError(eDlmsError.FRAME_FORMAT, 'invalid InitiateResponse');
    RETURN;
END_IF

uiPos := 1;
IF pData[uiPos] <> 0 THEN
    uiPos := uiPos + 2; // negotiated-quality-of-service present
ELSE
    uiPos := uiPos + 1;
END_IF
IF uiPos + 10 > uiLength OR pData[uiPos + 1] <> 16#5F OR pData[uiPos + 2] <> 16#1F OR pData[uiPos + 3] <> 16#04 THEN
    privSetError(eDlmsError.FRAME_FORMAT, 'invalid InitiateResponse conformance block');
    RETURN;
END_IF
IF pData[uiPos] <> gvlDlmsConst.DLMS_VERSION THEN
    privLog(CONCAT('server DLMS version ', BYTE_TO_STRING(pData[uiPos])));
END_IF
dwNegotiatedConformance := SHL(BYTE_TO_DWORD(pData[uiPos + 5]), 16) OR SHL(BYTE_TO_DWORD(pData[uiPos + 6]), 8) OR BYTE_TO_DWORD(pData[uiPos + 7]);
uiServerMaxReceivePdu := SHL(BYTE_TO_UINT(pData[uiPos + 8]), 8) OR BYTE_TO_UINT(pData[uiPos + 9]);
privParseInitiateResponse := TRUE;

END_METHOD
