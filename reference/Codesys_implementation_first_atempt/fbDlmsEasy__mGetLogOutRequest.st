METHOD mGetLogOutRequest : typRequest
VAR
    tempRequest : typRequest;
    i : UINT;
    aRawData : ARRAY[0..Constants.MAX_REQUEST_SIZE] OF WORD;
    wCRC : WORD;
END_VAR

tempRequest.uiSize:=Constants.LOGOUT_REQUEST.uiSize;
FOR i:=0 TO tempRequest.uiSize DO
	tempRequest.aRequest[i]:=Constants.LOGOUT_REQUEST.aRequest[i];
END_FOR

tempRequest.aRequest[4]:=bAddressCalculated;

funGetRawFrameFromRequest(typRequest:=tempRequest,pOutPut:=ADR(aRawData) );
wCRC:=funCRC_DLMS(pData:=ADR(aRawData) , uiDataLenght:=tempRequest.uiSize-4 );
tempRequest.aRequest[tempRequest.uiSize-3]:=funGetMsbFromWord(wInput:= wCRC);
tempRequest.aRequest[tempRequest.uiSize-2]:=funGetLsbFromWord(wInput:= wCRC);

mGetLogOutRequest:=tempRequest;

END_METHOD
