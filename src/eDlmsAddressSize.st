{attribute 'qualified_only'}
{attribute 'strict'}
TYPE eDlmsAddressSize :
(
    ONE_BYTE := 1,  // upper HDLC address only
    TWO_BYTES := 2, // upper and lower address, 7 bit each
    FOUR_BYTES := 4 // upper and lower address, 14 bit each
) USINT;
END_TYPE
