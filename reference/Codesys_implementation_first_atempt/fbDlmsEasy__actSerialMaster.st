ACTION actSerialMaster:
SerialInterface( 
	xOpen:=xOpen , 
	xIsOpen=>xIsOpen , 
	xError=>xError , 
	xTxTrigger:=xTxTrigger , 
	pTxBuffer:=TxBuffer , 
	udiTxNBytes:= udiTxNBytes, 
	pRxBuffer:=ADR(RxBuffer) , 
	udiRxBufferSize:=Constants.MAX_RESPONSE_SIZE , 
	udiRxIndex:=udiRxIndex , 
	xRxBufferFull=> , 
	xRxOverflow=> , 
	xResetStatus:= , 
	I_Port:= I_Port, 
	udiBaudrate:=udiBaudrate , 
	usiDataBits:= usiDataBits, 
	eParity:=eParity , 
	eStopBits:=eStopBits , 
	eHandshake:= eHandshake, 
	ePhysical:= ePhysical);
END_ACTION
