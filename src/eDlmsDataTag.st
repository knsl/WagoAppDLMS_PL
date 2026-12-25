{attribute 'qualified_only'}
// A-XDR Data CHOICE tags, Green Book Ed.10, 9.5 (Data ::= CHOICE)
TYPE eDlmsDataTag :
(
    NULL_DATA := 0,
    ARRAY_DATA := 1,
    STRUCTURE := 2,
    BOOLEAN := 3,
    BIT_STRING := 4,
    DOUBLE_LONG := 5,
    DOUBLE_LONG_UNSIGNED := 6,
    OCTET_STRING := 9,
    VISIBLE_STRING := 10,
    UTF8_STRING := 12,
    BCD := 13,
    INTEGER := 15,
    LONG := 16,
    UNSIGNED := 17,
    LONG_UNSIGNED := 18,
    COMPACT_ARRAY := 19,
    LONG64 := 20,
    LONG64_UNSIGNED := 21,
    ENUM_DATA := 22,
    FLOAT32 := 23,
    FLOAT64 := 24,
    DATE_TIME_DATA := 25,
    DATE_DATA := 26,
    TIME_DATA := 27,
    UNKNOWN := 255
) BYTE;
END_TYPE
