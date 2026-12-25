{attribute 'qualified_only'}
// Record type in the debug tap stream (ASCII letters for readability in a hex dump)
TYPE eDlmsTapRecord :
(
    SERIAL_TX := 16#54,     // 'T' raw bytes written to the serial port
    SERIAL_RX := 16#52,     // 'R' raw bytes read from the serial port
    APDU_TX := 16#74,       // 't' plaintext APDU before ciphering (optional)
    APDU_RX := 16#72,       // 'r' plaintext APDU after deciphering (optional)
    EVENT := 16#45,         // 'E' text event from the client state machine
    INFO := 16#49           // 'I' text sent once after a tap client connects
) BYTE;
END_TYPE
