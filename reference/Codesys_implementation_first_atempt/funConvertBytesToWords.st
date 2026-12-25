FUNCTION funConvertBytesToWords : BOOL
VAR_INPUT
    aDataFrame : ARRAY[0..Constants.MAX_REQUEST_SIZE] OF BYTE;
    pOutPut : POINTER TO ARRAY[0..Constants.MAX_REQUEST_SIZE] OF WORD;
END_VAR
VAR
    aDataFrameTemp : ARRAY[0..Constants.MAX_REQUEST_SIZE] OF WORD;
    i : UINT;
END_VAR

FOR i:=0 TO Constants.MAX_REQUEST_SIZE DO
	pOutPut^[i]:=BYTE_TO_WORD(aDataFrame[i]);
END_FOR
//funConvertBytesToWords:=aDataFrameTemp;

END_FUNCTION
