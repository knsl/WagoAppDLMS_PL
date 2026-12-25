TYPE typDlmsObject :
STRUCT
    xEnabled : BOOL := FALSE;
    // COSEM interface class, e.g. 1 Data, 3 Register, 4 Extended register, 5 Demand register, 8 Clock
    uiClassId : UINT := 3;
    // Logical name, accepted formats: '1.0.1.8.0.255' or '1-0:1.8.0*255'
    sObis : STRING(23) := '';
    usiAttribute : USINT := 2;
    // Read scaler_unit once per enable for class 3/4/5 and apply it to lrValue
    xReadScalerUnit : BOOL := TRUE;
END_STRUCT
END_TYPE
