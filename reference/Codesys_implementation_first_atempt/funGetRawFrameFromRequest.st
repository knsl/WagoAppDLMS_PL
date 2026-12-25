FUNCTION funGetRawFrameFromRequest : BOOL
VAR_INPUT
    typRequest : typRequest;
    pOutput : POINTER TO ARRAY[0..Constants.MAX_REQUEST_SIZE] OF WORD;
END_VAR
VAR
    i : UINT;
END_VAR

FOR i:=1TO typrequest.uiSize-3 DO
	pOutput^[i-1]:=typrequest.aRequest[i];
END_FOR

END_FUNCTION
