ACTION actWaitForDummyResponse:
IF NOT xTxTrigger THEN
	IF watchdog.Q THEN
		watchdog.IN:=FALSE;
		xDLMS_timeout:=TRUE;
		step:=Constants.TIMEOUT_STEP;
	END_IF
	counter:=0;
	FOR k:=0 TO udiRxIndex DO
		IF RxBuffer[k]=16#7E THEN
			counter:=counter+1;
		END_IF
	END_FOR
	IF counter=2 AND RxBuffer[udiRxIndex]=0 THEN
		watchdog.IN:=FALSE;
		mClearRxBuffer();
		step:=step+1;
	END_IF
END_IF
END_ACTION
