FUNCTION funCRC_DLMS : WORD
VAR_INPUT
    pData : POINTER TO WORD;
    uiDataLenght : UINT;
END_VAR
VAR
    paData : POINTER TO ARRAY[0..Constants.MAX_REQUEST_SIZE] OF WORD;
    iCounter : INT;
    wInitValue : WORD := Constants.CRC_INIT_VAUE;
    wOut : WORD;
END_VAR

IF uiDataLenght>Constants.MAX_REQUEST_SIZE OR uiDataLenght=0 THEN
	funCRC_DLMS:=0;
ELSE
	paData:=pData;
	WHILE iCounter<uiDataLenght DO
		wInitValue:=funHDLC_CRC(ADR(Constants.CRC_TABLE),wInitValue,ADR(paData^[iCounter]));
		iCounter:=iCounter+1;
	END_WHILE
	wOut:=wInitValue XOR 16#FFFF;
	funCRC_DLMS:=funSwapBytes(wInput:=wOut);
END_IF

END_FUNCTION
