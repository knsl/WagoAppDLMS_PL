{attribute 'qualified_only'}
TYPE eDlmsAuthentication :
(
    NONE := 0,      // lowest level security, no authentication
    LOW := 1,       // LLS, password (mechanism id 1)
    HIGH_GMAC := 5  // HLS with GMAC (mechanism id 5), needs EK, AK and system title
) USINT;
END_TYPE
