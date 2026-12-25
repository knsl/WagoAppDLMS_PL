// Writes a BER / A-XDR length (Green Book Ed.10, 9.5 / ISO/IEC 8825-1): < 128 short form, else 81 xx or 82 xx xx.
// Returns the number of bytes written.
FUNCTION funDlmsBerEncodeLength : UINT
VAR_INPUT
    pDest : POINTER TO BYTE;
    uiValue : UINT;
END_VAR

IF pDest = 0 THEN
    funDlmsBerEncodeLength := 0;
ELSIF uiValue < 128 THEN
    pDest[0] := UINT_TO_BYTE(uiValue);
    funDlmsBerEncodeLength := 1;
ELSIF uiValue < 256 THEN
    pDest[0] := 16#81;
    pDest[1] := UINT_TO_BYTE(uiValue);
    funDlmsBerEncodeLength := 2;
ELSE
    pDest[0] := 16#82;
    pDest[1] := UINT_TO_BYTE(SHR(uiValue, 8));
    pDest[2] := UINT_TO_BYTE(uiValue);
    funDlmsBerEncodeLength := 3;
END_IF

END_FUNCTION
