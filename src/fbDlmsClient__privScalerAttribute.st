// Attribute holding scaler_unit for a value attribute (Blue Book Ed.14, 4.3.2 Register, 4.3.3 Extended register,
// 4.3.4 Demand register). Returns 0 if the attribute is not scaled.
METHOD PRIVATE privScalerAttribute : USINT
VAR_INPUT
    uiClassId : UINT;
    usiAttribute : USINT;
END_VAR

privScalerAttribute := 0;
IF (uiClassId = 3 OR uiClassId = 4) AND usiAttribute = 2 THEN
    privScalerAttribute := 3;
ELSIF uiClassId = 5 AND (usiAttribute = 2 OR usiAttribute = 3) THEN
    privScalerAttribute := 4;
END_IF

END_METHOD
