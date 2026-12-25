METHOD mGetPasswordRequest : typRequest
VAR
    tempRequest : typRequest;
    i : UINT;
    aRawData : ARRAY[0..Constants.MAX_REQUEST_SIZE] OF WORD;
    aHeaderData : ARRAY[0..5] OF WORD;
    wHeaderCRC : WORD;
    wCRC : WORD;
    aPasswordBytes : POINTER TO ARRAY[0..7] OF BYTE;
END_VAR

tempRequest.uiSize:=Constants.PASSWORD_REQUEST.uiSize;
FOR i:=0 TO tempRequest.uiSize DO
	tempRequest.aRequest[i]:=Constants.PASSWORD_REQUEST.aRequest[i];
END_FOR
aPasswordBytes:=adr(sPassword);
FOR i:=42 TO 42+7 DO
	tempRequest.aRequest[i]:=aPasswordBytes^[i-42];
END_FOR

tempRequest.aRequest[4]:=bAddressCalculated;
FOR i:=1 TO 6 DO
	aHeaderData[i-1]:=tempRequest.aRequest[i];
END_FOR
wHeaderCRC:=funCRC_DLMS(pData:=ADR(aHeaderData) , uiDataLenght:=6 );
tempRequest.aRequest[7]:=funGetMsbFromWord(wInput:= wHeaderCRC);
tempRequest.aRequest[8]:=funGetLsbFromWord(wInput:= wHeaderCRC);

funGetRawFrameFromRequest(typRequest:=tempRequest,pOutPut:=ADR(aRawData) );
wCRC:=funCRC_DLMS(pData:=ADR(aRawData) , uiDataLenght:=tempRequest.uiSize-4 );
tempRequest.aRequest[tempRequest.uiSize-3]:=funGetMsbFromWord(wInput:= wCRC);
tempRequest.aRequest[tempRequest.uiSize-2]:=funGetLsbFromWord(wInput:= wCRC);



mGetPasswordRequest:=tempRequest;

END_METHOD
