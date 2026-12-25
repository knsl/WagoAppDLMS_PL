// Next value of the xorshift32 pseudo random generator mixed with the PLC time.
// NOT a cryptographically strong source; used for the HLS challenge CtoS only.
METHOD PRIVATE privRandom : BYTE
VAR
END_VAR

dwRandom := dwRandom XOR TIME_TO_DWORD(TIME());
dwRandom := dwRandom XOR SHL(dwRandom, 13);
dwRandom := dwRandom XOR SHR(dwRandom, 17);
dwRandom := dwRandom XOR SHL(dwRandom, 5);
IF dwRandom = 0 THEN
    dwRandom := 16#2545F491;
END_IF
privRandom := DWORD_TO_BYTE(SHR(dwRandom, 11));

END_METHOD
