METHOD mClearRxBuffer : BOOL
VAR
    iterator : UINT;
END_VAR

FOR iterator:=0 TO Constants.MAX_RESPONSE_SIZE DO
	RxBuffer[iterator]:=0;
END_FOR
udiRxIndex:=0;

END_METHOD
