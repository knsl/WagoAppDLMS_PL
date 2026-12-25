// Reads a BER / A-XDR length at pData. Returns FALSE for unsupported forms (indefinite, > 2 length bytes) or
// if the length field itself exceeds uiAvailable. The caller must check uiHeaderLength + uiValue against its buffer.
FUNCTION funDlmsBerDecodeLength : BOOL
VAR_INPUT
    pData : POINTER TO BYTE;
    uiAvailable : UINT;
END_VAR
VAR_OUTPUT
    uiValue : UINT;
    uiHeaderLength : UINT;
END_VAR
VAR
    bFirst : BYTE;
END_VAR

funDlmsBerDecodeLength := FALSE;
uiValue := 0;
uiHeaderLength := 0;
IF pData = 0 OR uiAvailable = 0 THEN
    RETURN;
END_IF

bFirst := pData[0];
IF bFirst < 16#80 THEN
    uiValue := BYTE_TO_UINT(bFirst);
    uiHeaderLength := 1;
ELSIF bFirst = 16#81 AND uiAvailable >= 2 THEN
    uiValue := BYTE_TO_UINT(pData[1]);
    uiHeaderLength := 2;
ELSIF bFirst = 16#82 AND uiAvailable >= 3 THEN
    uiValue := SHL(BYTE_TO_UINT(pData[1]), 8) OR BYTE_TO_UINT(pData[2]);
    uiHeaderLength := 3;
ELSE
    RETURN;
END_IF
funDlmsBerDecodeLength := TRUE;

END_FUNCTION
