FUNCTION_BLOCK fbDlmsEasy
VAR_INPUT
    I_Port : WagoAppCom.WagoTypesCom.I_WagoSysComBase;
    xOpen : BOOL := 1;
    bAddress : BYTE;
    sPassword : STRING(8);
    udiBaudrate : UDINT := 9600;
    usiDataBits : USINT := 8;
    eParity : WagoAppCom.WagoTypesCom.eTTYParity := WagoAppCom.WagoTypesCom.eTTYParity.None;
    eStopBits : WagoAppCom.WagoTypesCom.eTTYStopBits := WagoAppCom.WagoTypesCom.eTTYStopBits.One;
    eHandshake : WagoAppCom.WagoTypesCom.eTTYHandshake := WagoAppCom.WagoTypesCom.eTTYHandshake.None;
    ePhysical : WagoAppCom.WagoTypesCom.eTTYPhysicalLayer := WagoAppCom.WagoTypesCom.eTTYPhysicalLayer.RS485_HalfDuplex;
    aObisCodes : ARRAY[0..20] OF STRING;
    xDebug : BOOL := FALSE;
END_VAR
VAR_OUTPUT
    xIsOpen : BOOL;
    xError : BOOL;
    xDLMS_timeout : BOOL;
    aValues : ARRAY[0..30] OF typValue;
END_VAR
VAR
    debugLogger : FbLogger;
    mySysLogChannel : FbLogChSysUdp;
    xIsInit : BOOL;
    myComportLogger : FbComportLogger;
    aUT_Requests : ARRAY[0..30] OF typRequest;
    uiNumberOfRequests : UINT;
    bAddressCalculated : BYTE;
    aAddressBytes : ARRAY[0..1] OF BYTE := [16#2, 16#23];
    SerialInterface : FbSerialInterface_cpt;
    xTxTrigger : BOOL;
    TxBuffer : POINTER TO BYTE;
    udiTxNBytes : UDINT;
    RxBuffer : ARRAY[0..Constants.MAX_RESPONSE_SIZE] OF BYTE;
    udiRxIndex : UDINT;
    step : UINT;
    tempRequest : typRequest;
    pDwordTemporary : POINTER TO DWORD;
    pLwordTemporary : POINTER TO LWORD;
    delay : TON;
    watchdog : TON;
    xInit : BOOL := TRUE;
    sMessage : STRING;
    counter : INT;
    k : UDINT;
    i : INT;
    iObisGenerator : INT;
    iSequence : INT;
END_VAR

actInit();
actSerialMaster();
IF xOpen THEN
	CASE step OF
		0: 
			xDLMS_timeout:=FALSE;
			tempRequest:=aUT_Requests[0];
			actSendRequest();
		1:	actWaitForDummyResponse();
		2: 
			tempRequest:=aUT_Requests[1];
			actSendRequest();
		3:	actWaitForDummyResponse();
			i:=2;
			iSequence:=0;
		4: 
			IF i<uiNumberOfRequests THEN
					tempRequest:=aUT_Requests[i];
					actSendRequest();
			ELSE
				step:=6;
			END_IF
		5:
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
					aValues[i-2].sOBIS:=aObisCodes[i-2];
					aValues[i-2].dtLastUpdated:=FuGetLocalDateAndTime();
					IF udiRxIndex<24 THEN
						pDwordTemporary:=ADR(RxBuffer[udiRxIndex-5]);
						aValues[i-2].wVal:=  mSwapBytesInword(pDword:=pDwordTemporary );
						aValues[i-2].eType:=edatatype.TYP_WORD;
						
					ELSIF udiRxIndex=24 THEN
						pDwordTemporary:=ADR(RxBuffer[udiRxIndex-7]);
						aValues[i-2].dwVal:= mSwapBytesInDword(pDword:=pDwordTemporary );
						aValues[i-2].eType:=edatatype.TYP_DWORD;
					
					ELSIF udiRxIndex>24 THEN
						pLwordTemporary:=ADR(RxBuffer[udiRxIndex-11]);
						aValues[i-2].lwVal:=mSwapBytesInLword(pDword:=pLwordTemporary );
						aValues[i-2].eType:=edatatype.TYP_LWORD;
				
					END_IF
						watchdog.IN:=FALSE;
						mClearRxBuffer();
						i:=i+1;
						step:=4;
				END_IF
			END_IF
			
		6: 
			tempRequest:=mGetLogOutRequest();
			actSendRequest();
		7:	
		
			IF NOT xTxTrigger THEN
				IF watchdog.Q THEN
					watchdog.IN:=FALSE;
					xDLMS_timeout:=TRUE;
					step:=8;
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
		8:
			mClearRxBuffer();
			delay.IN:=TRUE;
			step:=step+1;
		9:
			IF delay.Q THEN
				delay.IN:=FALSE;
				step:=0;
			END_IF	
	END_CASE
	
END_IF

delay(IN:= , PT:=T#3S , Q=> , ET=> );
watchdog(IN:= , PT:=T#5S , Q=> , ET=> );

END_FUNCTION_BLOCK
