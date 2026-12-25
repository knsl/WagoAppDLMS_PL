// GF(2^8) multiplication by x (AES MixColumns helper, FIPS 197, 4.2.1).
FUNCTION funDlmsXtime : BYTE
VAR_INPUT
    bValue : BYTE;
END_VAR

IF (bValue AND 16#80) <> 0 THEN
    funDlmsXtime := WORD_TO_BYTE(SHL(BYTE_TO_WORD(bValue), 1) AND 16#00FF) XOR 16#1B;
ELSE
    funDlmsXtime := WORD_TO_BYTE(SHL(BYTE_TO_WORD(bValue), 1) AND 16#00FF);
END_IF

END_FUNCTION
