ACTION actSendRequest:
TxBuffer:=ADR(tempRequest.aRequest);
udiTxNBytes:=tempRequest.uiSize;
xTxTrigger:=TRUE; watchdog.IN:=TRUE;
step:=step+1;
END_ACTION
