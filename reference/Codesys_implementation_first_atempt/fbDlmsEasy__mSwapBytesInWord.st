METHOD mSwapBytesInWord : WORD
VAR_INPUT
    pDword : POINTER TO ARRAY[0..1] OF BYTE;
END_VAR
VAR
    tab : ARRAY[0..1] OF BYTE;
    pPoint : POINTER TO WORD;
    i : INT;
END_VAR

pPoint:=ADR(tab);
FOR i:=0 TO 1 DO
	tab[i]:=pDword^[1-i];
END_FOR
mSwapBytesInWord:=pPoint^;

END_METHOD
