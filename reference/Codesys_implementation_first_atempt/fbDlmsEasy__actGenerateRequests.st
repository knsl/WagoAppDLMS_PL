ACTION actGenerateRequests:
IF xInit THEN
			aUT_Requests[0]:=mGetInitRequest();
			IF xDebug THEN
				debuglogger.writeHexDump(
					sClassName:='DLMS' , 
					ePriority:=wagotypeslog.eSysLogPriority.LOG_INFO , 
					sMessage:='Init' , 
					pData:=ADR(aUT_Requests[0].aRequest) , 
					usiNBytes:=UINT_TO_USINT(aUT_Requests[0].uiSize ));
			END_IF
			uiNumberOfRequests:=uiNumberOfRequests+1;
			aUT_Requests[1]:=mGetPasswordRequest();
			IF xDebug THEN
				debuglogger.writeHexDump(
					sClassName:='DLMS' , 
					ePriority:=wagotypeslog.eSysLogPriority.LOG_INFO , 
					sMessage:='Pass' , 
					pData:=ADR(aUT_Requests[1].aRequest) , 
					usiNBytes:=UINT_TO_USINT(aUT_Requests[1].uiSize) );
			END_IF	
			uiNumberOfRequests:=uiNumberOfRequests+1;
			iSequence:=0;
			WHILE iObisGenerator<20 DO
				IF aObisCodes[iObisGenerator]<>'' THEN
					aUT_Requests[uiNumberOfRequests]:=mGetObisDataRequest(sampleRequest:=Constants.GET_DATA_REQUEST,sObis:=gvl.aObisCodes[iObisGenerator] );
				IF xDebug THEN
					sMessage:=concat('OBIS:', gvl.aObisCodes[iObisGenerator])	;
					debuglogger.writeHexDump(
					sClassName:='DLMS' , 
					ePriority:=wagotypeslog.eSysLogPriority.LOG_INFO , 
					sMessage:=sMessage , 
					pData:=ADR(aUT_Requests[uiNumberOfRequests].aRequest) , 
					usiNBytes:=UINT_TO_USINT(aUT_Requests[uiNumberOfRequests].uiSize ));
				END_IF
					iObisGenerator:=iObisGenerator+1;
					uiNumberOfRequests:=uiNumberOfRequests+1;
				ELSE
					EXIT;
				END_IF
			END_WHILE
			aUT_Requests[uiNumberOfRequests]:=mGetLogOutRequest();
			IF xDebug THEN
				debuglogger.writeHexDump(
					sClassName:='DLMS' , 
					ePriority:=wagotypeslog.eSysLogPriority.LOG_INFO , 
					sMessage:='Logout' , 
					pData:=ADR(aUT_Requests[uiNumberOfRequests].aRequest) , 
					usiNBytes:=UINT_TO_USINT(aUT_Requests[uiNumberOfRequests].uiSize) );
			END_IF
		xinit:=FALSE;
END_IF
END_ACTION
