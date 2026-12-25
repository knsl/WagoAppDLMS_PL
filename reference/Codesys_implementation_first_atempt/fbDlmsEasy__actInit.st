ACTION actInit:
IF xDebug THEN
	IF NOT xIsInit THEN
		debugLogger.RegisterLogChannel(mySysLogChannel);
	END_IF
	myComportLogger( I_Port := I_Port );

END_IF
actCalculateAddressByte();

actGenerateRequests();
END_ACTION
