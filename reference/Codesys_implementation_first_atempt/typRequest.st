TYPE typRequest :
STRUCT
    aRequest : ARRAY[0..Constants.MAX_REQUEST_SIZE] OF BYTE;
    uiSize : UINT;
END_STRUCT
END_TYPE
