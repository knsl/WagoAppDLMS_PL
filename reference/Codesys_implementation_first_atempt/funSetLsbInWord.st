FUNCTION funSetLsbInWord : BOOL
VAR_INPUT
    pWord : POINTER TO WORD;
    bByte : BYTE;
END_VAR
VAR
    paBytes : POINTER TO ARRAY[0..1] OF BYTE;
END_VAR

paBytes:=pWord;
paBytes^[0]:=bByte;
funSetLsbInWord:=TRUE;

END_FUNCTION
