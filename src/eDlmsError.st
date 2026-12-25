{attribute 'qualified_only'}
{attribute 'strict'}
TYPE eDlmsError :
(
    NONE := 0,
    TIMEOUT := 1,               // no (complete) answer within tResponseTimeout after all retries
    DISCONNECTED_MODE := 2,     // server answered SNRM with DM
    FRAME_REJECT := 3,          // server answered with FRMR
    FRAME_FORMAT := 4,          // malformed HDLC frame / LLC header / sequence numbers
    AARE_REJECTED := 5,         // association rejected, see sErrorText for the diagnostic
    HLS_FAILED := 6,            // HLS-GMAC pass 3/4 failed or server proof invalid
    APDU_TOO_LONG := 7,         // APDU does not fit into the negotiated HDLC info field or the buffer
    DECRYPT_FAILED := 8,        // GCM authentication tag mismatch or malformed ciphered APDU
    INVALID_CONFIG := 9,        // keys, system title, password, addresses or object list invalid
    EXCEPTION_RESPONSE := 10,   // server returned exception-response
    BUFFER_OVERFLOW := 11,      // received data larger than the internal buffers
    UNEXPECTED_APDU := 12,      // APDU type or invoke-id does not match the request
    TRANSPORT := 13,            // transport did not confirm transmission
    INVOCATION_COUNTER_SYNC := 14, // reading the invocation counter failed
    BLOCK_TRANSFER := 15        // block number sequence error in get-response-with-datablock
) UINT;
END_TYPE
