TYPE typDlmsConfig :
STRUCT
    // --- HDLC addressing (Green Book Ed.10, 8.4.2.2) ---
    eAddressSize : eDlmsAddressSize := eDlmsAddressSize.TWO_BYTES;
    // Client SAP: 16 = public client, 1 = management client (meter specific)
    usiClientAddress : USINT := 1;
    // Server upper HDLC address = logical device address (1 = management logical device)
    uiServerLogicalAddress : UINT := 1;
    // Server lower HDLC address = physical device address. Many meters use 16 + last digits of serial number.
    uiServerPhysicalAddress : UINT := 17;
    // Proposed HDLC max info field lengths. 128 = default, SNRM is then sent without parameters.
    uiHdlcMaxInfoTx : UINT := 128;
    uiHdlcMaxInfoRx : UINT := 128;

    // --- Association ---
    eAuthentication : eDlmsAuthentication := eDlmsAuthentication.LOW;
    // LLS secret (ASCII, max 32 characters)
    sPassword : STRING(32) := '12345678';
    // Proposed conformance block (24 bit). Default: block-transfer get/set/action, multiple-references,
    // get, set, selective-access, action. Bit numbering per Green Book Ed.10, 9.4.6.1.
    dwConformance : DWORD := 16#001E1D;
    // Client max receive PDU size proposed in the InitiateRequest. Limited to gvlDlmsConst.APDU_BUFFER_SIZE.
    uiMaxReceivePduSize : UINT := 1024;

    // --- Security (security suite 0, AES-GCM-128) ---
    eSecurity : eDlmsSecurity := eDlmsSecurity.NONE;
    // Keys and system title as hex strings, spaces allowed. Needed for eSecurity <> NONE or HIGH_GMAC.
    sBlockCipherKey : STRING(47) := '';
    sAuthenticationKey : STRING(47) := '';
    sClientSystemTitle : STRING(23) := '';

    // --- Invocation counter synchronisation ---
    // If TRUE, before the secured association the client connects as public client (no security),
    // reads the invocation counter object and continues with value + 1.
    xSyncInvocationCounter : BOOL := FALSE;
    usiSyncClientAddress : USINT := 16;
    // Data object (class 1, attribute 2) holding the frame counter. The E field is meter / client specific.
    sInvocationCounterObis : STRING(23) := '0.0.43.1.0.255';

    // --- Timing ---
    tResponseTimeout : TIME := T#3S;
    usiRetries : USINT := 2;
    // Delay between two read cycles. T#0S = read continuously.
    tPollInterval : TIME := T#10S;
    tErrorDelay : TIME := T#5S;
END_STRUCT
END_TYPE
