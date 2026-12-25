TYPE typDlmsValue :
STRUCT
    // Copy of the request this value belongs to
    sObis : STRING(23);
    uiClassId : UINT;
    usiAttribute : USINT;

    // TRUE when the last read returned data
    xValid : BOOL;
    // Data-Access-Result of the last read (0 = success)
    usiDataAccessResult : USINT;
    eDataTag : eDlmsDataTag := eDlmsDataTag.UNKNOWN;

    // Numeric value with scaler applied (if known), raw numeric value and raw integer value
    lrValue : LREAL;
    lrRawValue : LREAL;
    liRawValue : LINT;

    // scaler_unit (class 3/4/5)
    xScalerUnitValid : BOOL;
    siScaler : SINT;
    usiUnit : USINT;

    // Text representation: strings, date/time 'YYYY-MM-DD hh:mm:ss', otherwise hex
    sText : STRING(80);

    // Encoded Data (including the type tag); uiRawLength > VALUE_RAW_SIZE means truncated
    aRaw : ARRAY[0..gvlDlmsConst.VALUE_RAW_SIZE - 1] OF BYTE;
    uiRawLength : UINT;

    // PLC time (TIME() in ms) of the last successful read, counters
    udiTimestampMs : UDINT;
    udiReadCount : UDINT;
    udiErrorCount : UDINT;
END_STRUCT
END_TYPE
