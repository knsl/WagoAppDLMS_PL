FUNCTION funConvertWordsToBytes : ARRAY[0..Constants.MAX_REQUEST_SIZE] OF BYTE
VAR_INPUT
    aDataFrame : ARRAY[0..Constants.MAX_REQUEST_SIZE] OF WORD;
END_VAR
VAR
    aDataFrameTemp : ARRAY[0..Constants.MAX_REQUEST_SIZE] OF BYTE;
    i : UINT;
END_VAR

FOR i:=0 TO Constants.MAX_REQUEST_SIZE DO
	aDataFrameTemp[i]:=WORD_TO_BYTE(aDataFrame[i]);
END_FOR
funConvertWordsToBytes:=aDataFrameTemp;

END_FUNCTION
