// Response timeout supervision: repeats the last frame (same N(S)/N(R)) up to stConfig.usiRetries times.
METHOD PRIVATE privCheckTimeout
VAR
END_VAR

IF tNow - tWaitStart >= stConfig.tResponseTimeout THEN
    IF usiRetry < stConfig.usiRetries THEN
        usiRetry := usiRetry + 1;
        privLog(CONCAT('response timeout, repeat ', USINT_TO_STRING(usiRetry)));
        privSendFrame(eState);
    ELSE
        privSetError(eDlmsError.TIMEOUT, CONCAT('no response in state ', UINT_TO_STRING(eState)));
    END_IF
END_IF

END_METHOD
