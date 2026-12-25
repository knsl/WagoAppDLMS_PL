// Called after DISC was answered (UA / DM) or timed out: selects the next state of the cycle.
METHOD PRIVATE privSessionEnd
VAR
END_VAR

xLinkUp := FALSE;
xAssociated := FALSE;
tStateStart := tNow;

IF xAbort THEN
    xAbort := FALSE;
    privLog('session aborted (xEnable = FALSE)');
    eState := eDlmsState.IDLE;
ELSIF xErrorExit THEN
    xErrorExit := FALSE;
    eState := eDlmsState.ERROR_DELAY;
ELSIF xSyncPhase THEN
    // continue with the configured client and the synchronised invocation counter
    eState := eDlmsState.START_SESSION;
ELSE
    xDone := TRUE;
    xError := FALSE;
    eError := eDlmsError.NONE;
    sErrorText := '';
    udiCycleCount := udiCycleCount + 1;
    tLastCycleTime := tNow - tCycleStart;
    privLog(CONCAT('read cycle finished in ', TIME_TO_STRING(tLastCycleTime)));
    eState := eDlmsState.POLL_DELAY;
END_IF

END_METHOD
