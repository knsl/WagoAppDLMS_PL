{attribute 'qualified_only'}
// Value = security control byte with security suite 0 (AES-GCM-128), Green Book Ed.10, 9.2.7.2.4.
TYPE eDlmsSecurity :
(
    NONE := 16#00,                      // no ciphering, application context "LN referencing, no ciphering"
    AUTHENTICATION := 16#10,            // authenticated only (GMAC over plaintext)
    ENCRYPTION := 16#20,                // encrypted only
    AUTHENTICATED_ENCRYPTION := 16#30   // encrypted and authenticated
) BYTE;
END_TYPE
