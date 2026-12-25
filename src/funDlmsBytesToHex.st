// Converts bytes into an upper case hex string. With xSeparator a space is inserted between bytes.
// Output is limited to 255 characters; longer input is cut and terminated with '..'.
FUNCTION funDlmsBytesToHex : STRING(255)
VAR_INPUT
    pData : POINTER TO BYTE;
    uiLength : UINT;
    xSeparator : BOOL;
END_VAR
VAR
    sResult : STRING(255);
    pOut : POINTER TO BYTE;
    uiIndex : UINT;
    uiOut : UINT;
    uiStep : UINT;
    bNibble : BYTE;
END_VAR

sResult := '';
pOut := ADR(sResult);
uiOut := 0;
uiStep := SEL(xSeparator, 2, 3);

IF pData <> 0 AND uiLength > 0 THEN
    FOR uiIndex := 0 TO uiLength - 1 DO
        IF uiOut + uiStep > 253 THEN
            pOut[uiOut] := 16#2E;
            pOut[uiOut + 1] := 16#2E;
            uiOut := uiOut + 2;
            EXIT;
        END_IF
        IF xSeparator AND uiIndex > 0 THEN
            pOut[uiOut] := 16#20;
            uiOut := uiOut + 1;
        END_IF
        bNibble := SHR(pData[uiIndex], 4);
        IF bNibble < 10 THEN
            pOut[uiOut] := bNibble + 16#30;
        ELSE
            pOut[uiOut] := bNibble + 16#37;
        END_IF
        bNibble := pData[uiIndex] AND 16#0F;
        IF bNibble < 10 THEN
            pOut[uiOut + 1] := bNibble + 16#30;
        ELSE
            pOut[uiOut + 1] := bNibble + 16#37;
        END_IF
        uiOut := uiOut + 2;
    END_FOR
END_IF
pOut[uiOut] := 0;

funDlmsBytesToHex := sResult;

END_FUNCTION
