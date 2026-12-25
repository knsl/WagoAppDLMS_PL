// GET.request into aApduTx (Green Book Ed.10, 9.5):
//   normal: C0 01 C1 | class(2) | logical name(6) | attribute | 00 (no selective access)
//   next:   C0 02 C1 | block number(4)
METHOD PRIVATE privBuildGet : UINT
VAR_INPUT
    xNext : BOOL;
END_VAR
VAR
    uiIndex : UINT;
END_VAR

aApduTx[0] := gvlDlmsConst.TAG_GET_REQUEST;
aApduTx[2] := gvlDlmsConst.INVOKE_ID_AND_PRIORITY;
IF xNext THEN
    aApduTx[1] := 16#02;
    aApduTx[3] := UDINT_TO_BYTE(SHR(udiBlockNumber, 24));
    aApduTx[4] := UDINT_TO_BYTE(SHR(udiBlockNumber, 16));
    aApduTx[5] := UDINT_TO_BYTE(SHR(udiBlockNumber, 8));
    aApduTx[6] := UDINT_TO_BYTE(udiBlockNumber);
    privBuildGet := 7;
ELSE
    aApduTx[1] := 16#01;
    aApduTx[3] := UINT_TO_BYTE(SHR(uiGetClass, 8));
    aApduTx[4] := UINT_TO_BYTE(uiGetClass);
    FOR uiIndex := 0 TO 5 DO
        aApduTx[5 + uiIndex] := aGetObis[uiIndex];
    END_FOR
    aApduTx[11] := USINT_TO_BYTE(usiGetAttribute);
    aApduTx[12] := 16#00;
    privBuildGet := 13;
END_IF

END_METHOD
