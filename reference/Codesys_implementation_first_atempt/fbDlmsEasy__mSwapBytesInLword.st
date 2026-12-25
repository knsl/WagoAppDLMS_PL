METHOD mSwapBytesInLword : LWORD
VAR_INPUT
    pDword : POINTER TO ARRAY[0..7] OF BYTE;
END_VAR
VAR
    tab : ARRAY[0..7] OF BYTE;
    pPoint : POINTER TO LWORD;
    i : INT;
END_VAR

pPoint:=ADR(tab);
FOR i:=0 TO 7 DO
	tab[i]:=pDword^[7-i];
END_FOR
mSwapBytesInLword:=pPoint^;

END_METHOD
