{attribute 'qualified_only'}
VAR_GLOBAL CONSTANT
    // Library identification, reported to the debug tap on connect
    LIB_VERSION : STRING(15) := '1.0.0';

    // Buffer dimensions. APDU_BUFFER_SIZE also limits the client max-receive-pdu-size proposed in the AARQ.
    APDU_BUFFER_SIZE : UINT := 2048;
    // Largest HDLC frame: 11-bit frame length (format..FCS) plus two flags
    FRAME_BUFFER_SIZE : UINT := 2050;
    RX_STREAM_SIZE : UINT := 2048;
    // Largest HDLC information field accepted in the configuration
    HDLC_MAX_INFO_LENGTH : UINT := 2030;
    HDLC_DEFAULT_INFO_LENGTH : UINT := 128;
    // Number of entries in the object / value arrays of fbDlmsClient
    MAX_OBJECTS : UINT := 32;
    VALUE_RAW_SIZE : UINT := 64;

    // HDLC (Green Book Ed.10, 8.4)
    HDLC_FLAG : BYTE := 16#7E;
    HDLC_FORMAT_TYPE3 : BYTE := 16#A0;
    HDLC_SEGMENT_BIT : BYTE := 16#08;
    HDLC_PF_BIT : BYTE := 16#10;
    HDLC_CTRL_SNRM : BYTE := 16#93;
    HDLC_CTRL_DISC : BYTE := 16#53;
    HDLC_CTRL_UA : BYTE := 16#63;   // compare with P/F bit masked out
    HDLC_CTRL_DM : BYTE := 16#0F;   // compare with P/F bit masked out
    HDLC_CTRL_FRMR : BYTE := 16#87; // compare with P/F bit masked out
    HDLC_CTRL_RR : BYTE := 16#11;   // plus N(R) << 5
    LLC_DST_LSAP : BYTE := 16#E6;
    LLC_SRC_LSAP_REQUEST : BYTE := 16#E6;
    LLC_SRC_LSAP_RESPONSE : BYTE := 16#E7;
    LLC_QUALITY : BYTE := 16#00;

    // xDLMS APDU tags (Green Book Ed.10, 9.5 ASN.1 COSEM APDUs)
    TAG_AARQ : BYTE := 16#60;
    TAG_AARE : BYTE := 16#61;
    TAG_INITIATE_REQUEST : BYTE := 16#01;
    TAG_INITIATE_RESPONSE : BYTE := 16#08;
    TAG_CONFIRMED_SERVICE_ERROR : BYTE := 16#0E;
    TAG_GLO_INITIATE_REQUEST : BYTE := 16#21;
    TAG_GLO_INITIATE_RESPONSE : BYTE := 16#28;
    TAG_GET_REQUEST : BYTE := 16#C0;
    TAG_ACTION_REQUEST : BYTE := 16#C3;
    TAG_GET_RESPONSE : BYTE := 16#C4;
    TAG_ACTION_RESPONSE : BYTE := 16#C7;
    TAG_GLO_GET_REQUEST : BYTE := 16#C8;
    TAG_GLO_ACTION_REQUEST : BYTE := 16#CB;
    TAG_GLO_GET_RESPONSE : BYTE := 16#CC;
    TAG_GLO_ACTION_RESPONSE : BYTE := 16#CF;
    TAG_EXCEPTION_RESPONSE : BYTE := 16#D8;
    TAG_GENERAL_GLO_CIPHERING : BYTE := 16#DB;
    // invoke-id-and-priority: priority high, service class confirmed, invoke-id 1
    INVOKE_ID_AND_PRIORITY : BYTE := 16#C1;
    DLMS_VERSION : BYTE := 6;

    // Security (Green Book Ed.10, 9.2.7.2.4: security control byte, AES-GCM-128)
    SC_AUTHENTICATION_BIT : BYTE := 16#10;
    SC_ENCRYPTION_BIT : BYTE := 16#20;
    GCM_TAG_LENGTH : UINT := 12;
    SYSTEM_TITLE_LENGTH : UINT := 8;
    HLS_CHALLENGE_LENGTH : UINT := 16;
    MAX_PASSWORD_LENGTH : UINT := 32;

    // Debug tap
    TAP_RING_SIZE : UDINT := 16384;
    TAP_TX_CHUNK : UDINT := 1460;
    TAP_RECORD_MARKER : BYTE := 16#A5;
    TAP_HEADER_LENGTH : UINT := 8;
    TAP_MAX_PAYLOAD : UINT := 2100;

    AES_SBOX : ARRAY[0..255] OF BYTE := [
        16#63, 16#7C, 16#77, 16#7B, 16#F2, 16#6B, 16#6F, 16#C5, 16#30, 16#01, 16#67, 16#2B, 16#FE, 16#D7, 16#AB, 16#76,
        16#CA, 16#82, 16#C9, 16#7D, 16#FA, 16#59, 16#47, 16#F0, 16#AD, 16#D4, 16#A2, 16#AF, 16#9C, 16#A4, 16#72, 16#C0,
        16#B7, 16#FD, 16#93, 16#26, 16#36, 16#3F, 16#F7, 16#CC, 16#34, 16#A5, 16#E5, 16#F1, 16#71, 16#D8, 16#31, 16#15,
        16#04, 16#C7, 16#23, 16#C3, 16#18, 16#96, 16#05, 16#9A, 16#07, 16#12, 16#80, 16#E2, 16#EB, 16#27, 16#B2, 16#75,
        16#09, 16#83, 16#2C, 16#1A, 16#1B, 16#6E, 16#5A, 16#A0, 16#52, 16#3B, 16#D6, 16#B3, 16#29, 16#E3, 16#2F, 16#84,
        16#53, 16#D1, 16#00, 16#ED, 16#20, 16#FC, 16#B1, 16#5B, 16#6A, 16#CB, 16#BE, 16#39, 16#4A, 16#4C, 16#58, 16#CF,
        16#D0, 16#EF, 16#AA, 16#FB, 16#43, 16#4D, 16#33, 16#85, 16#45, 16#F9, 16#02, 16#7F, 16#50, 16#3C, 16#9F, 16#A8,
        16#51, 16#A3, 16#40, 16#8F, 16#92, 16#9D, 16#38, 16#F5, 16#BC, 16#B6, 16#DA, 16#21, 16#10, 16#FF, 16#F3, 16#D2,
        16#CD, 16#0C, 16#13, 16#EC, 16#5F, 16#97, 16#44, 16#17, 16#C4, 16#A7, 16#7E, 16#3D, 16#64, 16#5D, 16#19, 16#73,
        16#60, 16#81, 16#4F, 16#DC, 16#22, 16#2A, 16#90, 16#88, 16#46, 16#EE, 16#B8, 16#14, 16#DE, 16#5E, 16#0B, 16#DB,
        16#E0, 16#32, 16#3A, 16#0A, 16#49, 16#06, 16#24, 16#5C, 16#C2, 16#D3, 16#AC, 16#62, 16#91, 16#95, 16#E4, 16#79,
        16#E7, 16#C8, 16#37, 16#6D, 16#8D, 16#D5, 16#4E, 16#A9, 16#6C, 16#56, 16#F4, 16#EA, 16#65, 16#7A, 16#AE, 16#08,
        16#BA, 16#78, 16#25, 16#2E, 16#1C, 16#A6, 16#B4, 16#C6, 16#E8, 16#DD, 16#74, 16#1F, 16#4B, 16#BD, 16#8B, 16#8A,
        16#70, 16#3E, 16#B5, 16#66, 16#48, 16#03, 16#F6, 16#0E, 16#61, 16#35, 16#57, 16#B9, 16#86, 16#C1, 16#1D, 16#9E,
        16#E1, 16#F8, 16#98, 16#11, 16#69, 16#D9, 16#8E, 16#94, 16#9B, 16#1E, 16#87, 16#E9, 16#CE, 16#55, 16#28, 16#DF,
        16#8C, 16#A1, 16#89, 16#0D, 16#BF, 16#E6, 16#42, 16#68, 16#41, 16#99, 16#2D, 16#0F, 16#B0, 16#54, 16#BB, 16#16
    ];
    AES_RCON : ARRAY[1..10] OF BYTE := [16#01, 16#02, 16#04, 16#08, 16#10, 16#20, 16#40, 16#80, 16#1B, 16#36];
END_VAR
