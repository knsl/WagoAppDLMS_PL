// Evaluates a GET.response (pApdu / uiApduLength).
// Returns  1: result available - usiResultDar = 0: Data at pResultData / uiResultLength, else Data-Access-Result
//          0: block transfer in progress (GET.request-next sent)
//         -1: error (privSetError called)
//   C4 01 id | 00 Data | 01 DAR                                                   get-response-normal
//   C4 02 id | last-block | block-number(4) | 00 raw-data(octet string) | 01 DAR  get-response-with-datablock
//   D8 state-error service-error                                                  exception-response
METHOD PRIVATE privHandleGetResponse : INT
VAR
    xLastBlock : BOOL;
    udiReceivedBlock : UDINT;
    uiLength : UINT;
    uiHeader : UINT;
    uiIndex : UINT;
    uiRequestLength : UINT;
END_VAR

privHandleGetResponse := -1;
pResultData := 0;
uiResultLength := 0;
usiResultDar := 0;

IF pApdu^ = gvlDlmsConst.TAG_EXCEPTION_RESPONSE THEN
    privSetError(eDlmsError.EXCEPTION_RESPONSE, CONCAT('exception response ', funDlmsBytesToHex(pData := pApdu, uiLength := MIN(uiApduLength, 3), xSeparator := TRUE)));
    RETURN;
END_IF
IF pApdu^ <> gvlDlmsConst.TAG_GET_RESPONSE OR uiApduLength < 4 THEN
    privSetError(eDlmsError.UNEXPECTED_APDU, CONCAT('GET.response expected, received ', funDlmsBytesToHex(pData := pApdu, uiLength := MIN(uiApduLength, 8), xSeparator := TRUE)));
    RETURN;
END_IF
IF (pApdu[2] AND 16#0F) <> (gvlDlmsConst.INVOKE_ID_AND_PRIORITY AND 16#0F) THEN
    privLog('GET.response with different invoke-id');
END_IF

CASE pApdu[1] OF
16#01: // get-response-normal
    IF pApdu[3] = 0 THEN
        IF uiApduLength < 5 THEN
            privSetError(eDlmsError.FRAME_FORMAT, 'GET.response without data');
            RETURN;
        END_IF
        pResultData := pApdu + 4;
        uiResultLength := uiApduLength - 4;
    ELSE
        IF uiApduLength < 5 THEN
            privSetError(eDlmsError.FRAME_FORMAT, 'GET.response without data-access-result');
            RETURN;
        END_IF
        usiResultDar := BYTE_TO_USINT(pApdu[4]);
    END_IF
    privHandleGetResponse := 1;

16#02: // get-response-with-datablock
    IF uiApduLength < 10 THEN
        privSetError(eDlmsError.BLOCK_TRANSFER, 'datablock response too short');
        RETURN;
    END_IF
    xLastBlock := pApdu[3] <> 0;
    udiReceivedBlock := DWORD_TO_UDINT(SHL(BYTE_TO_DWORD(pApdu[4]), 24) OR SHL(BYTE_TO_DWORD(pApdu[5]), 16)
                                       OR SHL(BYTE_TO_DWORD(pApdu[6]), 8) OR BYTE_TO_DWORD(pApdu[7]));
    IF udiReceivedBlock <> udiBlockNumber + 1 THEN
        privSetError(eDlmsError.BLOCK_TRANSFER, CONCAT('unexpected block number ', UDINT_TO_STRING(udiReceivedBlock)));
        RETURN;
    END_IF
    IF pApdu[8] <> 0 THEN
        usiResultDar := BYTE_TO_USINT(pApdu[9]);
        privHandleGetResponse := 1;
        RETURN;
    END_IF
    IF NOT funDlmsBerDecodeLength(pData := pApdu + 9, uiAvailable := uiApduLength - 9, uiValue => uiLength, uiHeaderLength => uiHeader)
        OR 9 + uiHeader + uiLength > uiApduLength
    THEN
        privSetError(eDlmsError.BLOCK_TRANSFER, 'datablock raw-data length invalid');
        RETURN;
    END_IF
    IF uiBlockDataLength + uiLength > gvlDlmsConst.APDU_BUFFER_SIZE THEN
        privSetError(eDlmsError.BUFFER_OVERFLOW, 'block transfer result larger than APDU_BUFFER_SIZE');
        RETURN;
    END_IF
    IF uiLength > 0 THEN
        FOR uiIndex := 0 TO uiLength - 1 DO
            aBlockData[uiBlockDataLength + uiIndex] := pApdu[9 + uiHeader + uiIndex];
        END_FOR
        uiBlockDataLength := uiBlockDataLength + uiLength;
    END_IF
    udiBlockNumber := udiReceivedBlock;

    IF xLastBlock THEN
        pResultData := ADR(aBlockData);
        uiResultLength := uiBlockDataLength;
        privHandleGetResponse := 1;
    ELSE
        uiRequestLength := privBuildGet(xNext := TRUE);
        IF xSessionCiphered THEN
            privSendApdu(uiRequestLength, gvlDlmsConst.TAG_GLO_GET_REQUEST, eDlmsState.GET_WAIT);
        ELSE
            privSendApdu(uiRequestLength, 0, eDlmsState.GET_WAIT);
        END_IF
        privHandleGetResponse := 0;
    END_IF
ELSE
    privSetError(eDlmsError.UNEXPECTED_APDU, 'unsupported GET.response type');
END_CASE

END_METHOD
