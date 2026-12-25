FUNCTION funGetLsbFromWord : BYTE
VAR_INPUT
    wInput : WORD;
END_VAR
VAR
    paBytes : POINTER TO ARRAY[0..1] OF BYTE;
END_VAR

paBytes:=ADR(wInput);
funGetLsbFromWord:=paBytes^[0];

END_FUNCTION
