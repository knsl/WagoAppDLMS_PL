METHOD mSwapBytesInDword : DWORD
VAR_INPUT
    pDword : POINTER TO ARRAY[0..3] OF BYTE;
END_VAR
VAR
    tab : ARRAY[0..4] OF BYTE;
    pPoint : POINTER TO DWORD;
    i : INT;
END_VAR

pPoint:=ADR(tab);
FOR i:=0 TO 3 DO
	tab[i]:=pDword^[3-i];
END_FOR
mSwapBytesInDword:=pPoint^;

END_METHOD
