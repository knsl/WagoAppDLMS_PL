// Records a session error. With an open HDLC link the link is closed with DISC first, then ERROR_DELAY.
METHOD PRIVATE privSetError
VAR_INPUT
    eErrorCode : eDlmsError;
    sText : STRING(120);
END_VAR

xError := TRUE;
eError := eErrorCode;
sErrorText := sText;
udiErrorCount := udiErrorCount + 1;
xAssociated := FALSE;
privLog(CONCAT('ERROR: ', sText));

// A rejected association or failed security check may be caused by a stale invocation counter
IF eErrorCode = eDlmsError.AARE_REJECTED OR eErrorCode = eDlmsError.HLS_FAILED
    OR eErrorCode = eDlmsError.DECRYPT_FAILED OR eErrorCode = eDlmsError.INVOCATION_COUNTER_SYNC
THEN
    xIcSynced := FALSE;
END_IF

IF xLinkUp AND eErrorCode <> eDlmsError.DISCONNECTED_MODE AND eErrorCode <> eDlmsError.TRANSPORT THEN
    xErrorExit := TRUE;
    usiRetry := 0;
    eState := eDlmsState.DISC_SEND;
ELSE
    xLinkUp := FALSE;
    eState := eDlmsState.ERROR_DELAY;
    tStateStart := TIME();
END_IF

END_METHOD
