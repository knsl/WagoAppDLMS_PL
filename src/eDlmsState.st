{attribute 'qualified_only'}
{attribute 'strict'}
TYPE eDlmsState :
(
    IDLE := 0,
    START_SESSION := 10,
    SNRM_SEND := 20,
    SNRM_WAIT := 21,
    AARQ_SEND := 30,
    AARQ_WAIT := 31,
    HLS_SEND := 40,
    HLS_WAIT := 41,
    NEXT_OBJECT := 50,
    GET_SEND := 60,
    GET_WAIT := 61,
    DISC_SEND := 70,
    DISC_WAIT := 71,
    POLL_DELAY := 80,
    ERROR_DELAY := 90
) UINT;
END_TYPE
