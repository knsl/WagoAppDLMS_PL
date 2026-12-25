METHOD mGetObisDataRequest : typRequest
VAR_INPUT
    sampleRequest : typRequest;
    sObis : STRING;
END_VAR
VAR
    tempRequest : typRequest;
    i : UINT;
    aRawData : ARRAY[0..Constants.MAX_REQUEST_SIZE] OF WORD;
    aObis : ARRAY[0..5] OF BYTE;
    aHeaderData : ARRAY[0..5] OF WORD;
    wHeaderCRC : WORD;
    wCRC : WORD;
END_VAR

tempRequest.uiSize:=sampleRequest.uiSize;
FOR i:=0 TO tempRequest.uiSize DO
	tempRequest.aRequest[i]:=sampleRequest.aRequest[i];
END_FOR

//typRequest.aRequest[3]:=aAddressBytes[0];
tempRequest.aRequest[4]:=bAddressCalculated;
tempRequest.aRequest[6]:=Constants.SEQUENCE_NUMBERS[iSequence];
FOR i:=1 TO 6 DO
	aHeaderData[i-1]:=tempRequest.aRequest[i];
END_FOR
wHeaderCRC:=funCRC_DLMS(pData:=ADR(aHeaderData) , uiDataLenght:=6 );
tempRequest.aRequest[7]:=funGetMsbFromWord(wInput:= wHeaderCRC);
tempRequest.aRequest[8]:=funGetLsbFromWord(wInput:= wHeaderCRC);
// 17 to 22 >> OBIS code
aObis:=privConvertObisStringToArray(sObisCode:=sObis );
FOR i:=17 TO 22 DO
	tempRequest.aRequest[i]:=aObis[i-17];
END_FOR


funGetRawFrameFromRequest(typRequest:=tempRequest,pOutPut:=ADR(aRawData) );
wCRC:=funCRC_DLMS(pData:=ADR(aRawData) , uiDataLenght:=tempRequest.uiSize-4 );
tempRequest.aRequest[tempRequest.uiSize-3]:=funGetMsbFromWord(wInput:= wCRC);
tempRequest.aRequest[tempRequest.uiSize-2]:=funGetLsbFromWord(wInput:= wCRC);
iSequence:=iSequence+1;
IF iSequence=8 THEN
	iSequence:=0;
END_IF
mGetObisDataRequest:=tempRequest;

END_METHOD
