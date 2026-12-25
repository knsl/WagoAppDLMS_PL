FUNCTION funSwapBytes : WORD
VAR_INPUT
    wInput : WORD;
END_VAR
VAR
    paArray : POINTER TO ARRAY[0..1] OF BYTE;
    bTemp : BYTE;
END_VAR

paArray:=ADR(wInput);
bTemp:=paArray^[0];
paArray^[0]:=paArray^[1];
paArray^[1]:=bTemp;
funSwapBytes:=winput;

END_FUNCTION
