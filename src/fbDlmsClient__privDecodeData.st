// Decodes A-XDR Data (Green Book Ed.10, 9.5 Data ::= CHOICE; Blue Book Ed.14, 4.1.5) into stValue.
// Simple types are converted to numbers / text; complex types (array, structure, compact-array) are kept as
// raw bytes and shown as hex in sText.
METHOD PRIVATE privDecodeData : BOOL
VAR_INPUT
    pData : POINTER TO BYTE;
    uiLength : UINT;
END_VAR
VAR_IN_OUT
    stValue : typDlmsValue;
END_VAR
VAR
    bTag : BYTE;
    uiIndex : UINT;
    uiCopy : UINT;
    uiSize : UINT;
    uiHeader : UINT;
    uiContent : UINT;
    xNumeric : BOOL;
    xText : BOOL;
    ulValue : ULINT;
    dwValue : DWORD;
    lwValue : LWORD;
    pReal : POINTER TO REAL;
    pLreal : POINTER TO LREAL;
    pText : POINTER TO BYTE;
    lrFactor : LREAL;
    siCount : SINT;
END_VAR

privDecodeData := FALSE;
stValue.uiRawLength := uiLength;
IF pData = 0 OR uiLength = 0 THEN
    stValue.eDataTag := eDlmsDataTag.UNKNOWN;
    stValue.sText := 'empty data';
    RETURN;
END_IF

uiCopy := MIN(uiLength, gvlDlmsConst.VALUE_RAW_SIZE);
FOR uiIndex := 0 TO uiCopy - 1 DO
    stValue.aRaw[uiIndex] := pData[uiIndex];
END_FOR

bTag := pData[0];
stValue.eDataTag := bTag;
xNumeric := FALSE;
xText := FALSE;

// fixed size types: size of the value after the tag
CASE bTag OF
eDlmsDataTag.BOOLEAN, eDlmsDataTag.INTEGER, eDlmsDataTag.UNSIGNED, eDlmsDataTag.ENUM_DATA, eDlmsDataTag.BCD:
    uiSize := 1;
eDlmsDataTag.LONG, eDlmsDataTag.LONG_UNSIGNED:
    uiSize := 2;
eDlmsDataTag.DOUBLE_LONG, eDlmsDataTag.DOUBLE_LONG_UNSIGNED, eDlmsDataTag.FLOAT32, eDlmsDataTag.TIME_DATA:
    uiSize := 4;
eDlmsDataTag.DATE_DATA:
    uiSize := 5;
eDlmsDataTag.LONG64, eDlmsDataTag.LONG64_UNSIGNED, eDlmsDataTag.FLOAT64:
    uiSize := 8;
eDlmsDataTag.DATE_TIME_DATA:
    uiSize := 12;
ELSE
    uiSize := 0;
END_CASE
IF uiSize > 0 AND uiLength < 1 + uiSize THEN
    stValue.sText := 'truncated data';
    RETURN;
END_IF

CASE bTag OF
eDlmsDataTag.NULL_DATA:
    stValue.sText := 'null-data';

eDlmsDataTag.BOOLEAN:
    xNumeric := TRUE;
    stValue.liRawValue := SEL(pData[1] <> 0, 0, 1);

eDlmsDataTag.INTEGER:
    xNumeric := TRUE;
    stValue.liRawValue := SINT_TO_LINT(BYTE_TO_SINT(pData[1]));

eDlmsDataTag.LONG:
    xNumeric := TRUE;
    stValue.liRawValue := INT_TO_LINT(WORD_TO_INT(ULINT_TO_WORD(funDlmsGetUnsigned(pData := pData + 1, usiCount := 2))));

eDlmsDataTag.DOUBLE_LONG:
    xNumeric := TRUE;
    stValue.liRawValue := DINT_TO_LINT(DWORD_TO_DINT(ULINT_TO_DWORD(funDlmsGetUnsigned(pData := pData + 1, usiCount := 4))));

eDlmsDataTag.LONG64:
    xNumeric := TRUE;
    stValue.liRawValue := LWORD_TO_LINT(ULINT_TO_LWORD(funDlmsGetUnsigned(pData := pData + 1, usiCount := 8)));

eDlmsDataTag.UNSIGNED, eDlmsDataTag.ENUM_DATA, eDlmsDataTag.LONG_UNSIGNED, eDlmsDataTag.DOUBLE_LONG_UNSIGNED, eDlmsDataTag.LONG64_UNSIGNED:
    xNumeric := TRUE;
    ulValue := funDlmsGetUnsigned(pData := pData + 1, usiCount := UINT_TO_USINT(uiSize));
    stValue.liRawValue := ULINT_TO_LINT(ulValue);

eDlmsDataTag.BCD:
    xNumeric := TRUE;
    stValue.liRawValue := BYTE_TO_LINT(SHR(pData[1], 4)) * 10 + BYTE_TO_LINT(pData[1] AND 16#0F);

eDlmsDataTag.FLOAT32:
    xNumeric := TRUE;
    dwValue := ULINT_TO_DWORD(funDlmsGetUnsigned(pData := pData + 1, usiCount := 4));
    pReal := ADR(dwValue);
    stValue.lrRawValue := REAL_TO_LREAL(pReal^);
    stValue.liRawValue := LREAL_TO_LINT(stValue.lrRawValue);

eDlmsDataTag.FLOAT64:
    xNumeric := TRUE;
    lwValue := ULINT_TO_LWORD(funDlmsGetUnsigned(pData := pData + 1, usiCount := 8));
    pLreal := ADR(lwValue);
    stValue.lrRawValue := pLreal^;
    stValue.liRawValue := LREAL_TO_LINT(stValue.lrRawValue);

eDlmsDataTag.DATE_TIME_DATA, eDlmsDataTag.DATE_DATA, eDlmsDataTag.TIME_DATA:
    stValue.sText := funDlmsDateTimeToString(pData := pData + 1, eKind := bTag);

eDlmsDataTag.OCTET_STRING, eDlmsDataTag.VISIBLE_STRING, eDlmsDataTag.UTF8_STRING, eDlmsDataTag.BIT_STRING:
    IF NOT funDlmsBerDecodeLength(pData := pData + 1, uiAvailable := uiLength - 1, uiValue => uiContent, uiHeaderLength => uiHeader) THEN
        stValue.sText := 'invalid length';
        RETURN;
    END_IF
    IF bTag = eDlmsDataTag.BIT_STRING THEN
        uiContent := (uiContent + 7) / 8; // length is given in bits
    END_IF
    IF 1 + uiHeader + uiContent > uiLength THEN
        stValue.sText := 'truncated data';
        RETURN;
    END_IF
    pData := pData + 1 + uiHeader;

    IF bTag = eDlmsDataTag.OCTET_STRING AND uiContent = 12 AND (stValue.uiClassId = 8 OR (stValue.uiClassId = 4 AND stValue.usiAttribute = 5)) THEN
        // clock time / capture time: date-time encoded as octet-string (Blue Book 4.1.6.1)
        stValue.sText := funDlmsDateTimeToString(pData := pData, eKind := eDlmsDataTag.DATE_TIME_DATA);
    ELSE
        xText := bTag = eDlmsDataTag.VISIBLE_STRING OR bTag = eDlmsDataTag.UTF8_STRING;
        IF bTag = eDlmsDataTag.OCTET_STRING AND uiContent > 0 THEN
            // octet strings with printable content (e.g. serial number) are shown as text
            xText := TRUE;
            FOR uiIndex := 0 TO uiContent - 1 DO
                IF pData[uiIndex] < 16#20 OR pData[uiIndex] > 16#7E THEN
                    xText := FALSE;
                END_IF
            END_FOR
        END_IF
        IF xText THEN
            uiCopy := MIN(uiContent, 80);
            pText := ADR(stValue.sText);
            IF uiCopy > 0 THEN
                FOR uiIndex := 0 TO uiCopy - 1 DO
                    pText[uiIndex] := pData[uiIndex];
                END_FOR
            END_IF
            pText[uiCopy] := 0;
        ELSE
            stValue.sText := funDlmsBytesToHex(pData := pData, uiLength := MIN(uiContent, 40), xSeparator := FALSE);
        END_IF
    END_IF

ELSE
    // array, structure, compact-array and unknown types: raw hex
    stValue.sText := funDlmsBytesToHex(pData := pData, uiLength := MIN(uiLength, 40), xSeparator := FALSE);
END_CASE

IF xNumeric THEN
    IF bTag <> eDlmsDataTag.FLOAT32 AND bTag <> eDlmsDataTag.FLOAT64 THEN
        IF bTag = eDlmsDataTag.LONG64_UNSIGNED THEN
            stValue.lrRawValue := ULINT_TO_LREAL(ulValue);
        ELSE
            stValue.lrRawValue := LINT_TO_LREAL(stValue.liRawValue);
        END_IF
    END_IF
    lrFactor := 1.0;
    IF stValue.xScalerUnitValid THEN
        IF stValue.siScaler > 0 THEN
            FOR siCount := 1 TO stValue.siScaler DO
                lrFactor := lrFactor * 10.0;
            END_FOR
        ELSIF stValue.siScaler < 0 THEN
            FOR siCount := stValue.siScaler TO -1 DO
                lrFactor := lrFactor / 10.0;
            END_FOR
        END_IF
    END_IF
    stValue.lrValue := stValue.lrRawValue * lrFactor;
    stValue.sText := LREAL_TO_STRING(stValue.lrValue);
ELSE
    stValue.lrValue := 0.0;
    stValue.lrRawValue := 0.0;
    stValue.liRawValue := 0;
END_IF
privDecodeData := TRUE;

END_METHOD
