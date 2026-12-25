// Stores the result of a GET for object uiObjectIndex and selects the next step.
METHOD PRIVATE privStoreResult
VAR_INPUT
    // attribute configured for the object (read after the scaler_unit)
    usiValueAttribute : USINT;
END_VAR
VAR_IN_OUT
    stValue : typDlmsValue;
END_VAR

IF xScalerPhase THEN
    axScalerDone[uiObjectIndex] := TRUE;
    IF usiResultDar = 0 AND privDecodeScalerUnit(pData := pResultData, uiLength := uiResultLength, stValue := stValue) THEN
        ;
    ELSE
        stValue.xScalerUnitValid := FALSE;
        privLog(CONCAT(stValue.sObis, ': scaler_unit not available, value read without scaling'));
    END_IF
    xScalerPhase := FALSE;
    usiGetAttribute := usiValueAttribute;
    eState := eDlmsState.GET_SEND;
    RETURN;
END_IF

stValue.usiDataAccessResult := usiResultDar;
IF usiResultDar = 0 AND privDecodeData(pData := pResultData, uiLength := uiResultLength, stValue := stValue) THEN
    stValue.xValid := TRUE;
    stValue.udiTimestampMs := TIME_TO_UDINT(tNow);
    stValue.udiReadCount := stValue.udiReadCount + 1;
ELSE
    stValue.xValid := FALSE;
    stValue.udiErrorCount := stValue.udiErrorCount + 1;
    IF usiResultDar <> 0 THEN
        stValue.sText := CONCAT('data-access-result ', USINT_TO_STRING(usiResultDar));
    END_IF
    privLog(CONCAT(CONCAT(stValue.sObis, ': read failed, '), stValue.sText));
END_IF
eState := eDlmsState.NEXT_OBJECT;

END_METHOD
