// Stores the invocation counter read by the public client and closes the synchronisation session.
METHOD PRIVATE privStoreSync
VAR
END_VAR

IF usiResultDar = 0 AND privDecodeData(pData := pResultData, uiLength := uiResultLength, stValue := stSyncValue)
    AND stSyncValue.liRawValue >= 0 AND stSyncValue.liRawValue < 16#FFFFFFFF
THEN
    udiIc := LINT_TO_UDINT(stSyncValue.liRawValue) + 1;
    xIcSynced := TRUE;
    privLog(CONCAT('invocation counter synchronised: ', UDINT_TO_STRING(udiIc)));
    eState := eDlmsState.DISC_SEND;
ELSE
    privSetError(eDlmsError.INVOCATION_COUNTER_SYNC, CONCAT('invocation counter object not readable: ', stConfig.sInvocationCounterObis));
END_IF

END_METHOD
