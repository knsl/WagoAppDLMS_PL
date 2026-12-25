// Confirms that the frame requested with xTxRequest has been transmitted. Starts the response timeout.
METHOD mTxDone
VAR_INPUT
END_VAR

xTxRequest := FALSE;
tWaitStart := TIME();

END_METHOD
