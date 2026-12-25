METHOD privConvertObisStringToArray : ARRAY[0..5] OF BYTE
VAR_INPUT
    sObisCode : STRING(80);
END_VAR
VAR
    _aObisCode : ARRAY[0..5] OF BYTE;
    _iCnt : INT;
    _iPosition : INT;
END_VAR

FOR _iCnt := 0 TO 5 DO
	_iPosition := FIND(sObisCode, '.');
	
	IF _iPosition = 0 THEN 
		_aObisCode[_iCnt] := STRING_TO_BYTE(LEFT(sObisCode, len(sObisCode)));
	ELSE
		_aObisCode[_iCnt] := STRING_TO_BYTE(LEFT(sObisCode, _iPosition));
	END_IF

	sObisCode := DELETE(sObisCode,_iPosition ,1);
END_FOR

privConvertObisStringToArray := _aObisCode;

END_METHOD
