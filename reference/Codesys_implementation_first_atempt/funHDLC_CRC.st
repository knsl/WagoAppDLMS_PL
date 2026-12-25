FUNCTION funHDLC_CRC : WORD
VAR_INPUT
    pCRC_table : POINTER TO ARRAY[0..255] OF WORD;
    wInitValue : WORD;
    pData : POINTER TO WORD;
END_VAR
VAR
    tempIntermediateCRCWord : WORD;
    wOut : WORD;
END_VAR

tempIntermediateCRCWord:=pCRC_table^[WORD_TO_BYTE(pData^) XOR funGetLsbFromWord(wInput:=wInitValue)];
funSetMsbInWord(pWord:= ADR(wOut), bByte:=funGetMsbFromWord(wInput:=tempIntermediateCRCWord) );
funSetLsbInWord(pWord:= ADR(wOut), bByte:=funGetLsbFromWord(wInput:=tempIntermediateCRCWord) XOR funGetMsbFromWord(wInput:=wInitValue) );
funHDLC_CRC:=wOut;

END_FUNCTION
