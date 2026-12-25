"""DLMS/COSEM codec helpers for the PLC debug tap tools (stdlib only).

Covers what the CODESYS client (src/fbDlmsClient*) uses:
  * HDLC frame format type 3 (Green Book Ed.10, 8.4), FCS/HCS CRC-16/X.25
  * LLC header, I/RR/SNRM/UA/DISC/DM/FRMR frames, segmentation bit
  * xDLMS APDUs: AARQ/AARE, Get/Action request/response, exception response
  * Security suite 0: AES-128-GCM with 12 byte tags (Green Book Ed.10, 9.2.7), HLS-GMAC (Table 42)
  * A-XDR Data decoding / encoding
  * Debug tap record stream (see src/fbDlmsDebugTap.st)
"""
from __future__ import annotations

import re
import struct
from dataclasses import dataclass
from typing import Iterator, List, Optional, Tuple

# ---------------------------------------------------------------------------------------------
# CRC-16/X.25 (HDLC FCS/HCS), transmitted LSB first
# ---------------------------------------------------------------------------------------------
_CRC_TABLE = []
for _i in range(256):
    _c = _i
    for _ in range(8):
        _c = (_c >> 1) ^ 0x8408 if _c & 1 else _c >> 1
    _CRC_TABLE.append(_c)


def crc16(data: bytes) -> int:
    crc = 0xFFFF
    for b in data:
        crc = (crc >> 8) ^ _CRC_TABLE[(crc ^ b) & 0xFF]
    return crc ^ 0xFFFF


def crc16_bytes(data: bytes) -> bytes:
    return struct.pack('<H', crc16(data))


# ---------------------------------------------------------------------------------------------
# AES-128 and GCM (pure Python, same algorithm as src/funDlmsAes* / src/funDlmsGcm*)
# ---------------------------------------------------------------------------------------------
def _build_sbox() -> List[int]:
    sbox = [0] * 256
    p = q = 1
    while True:
        p = p ^ ((p << 1) & 0xFF) ^ (0x1B if p & 0x80 else 0)
        q ^= q << 1
        q ^= q << 2
        q ^= q << 4
        q &= 0xFF
        if q & 0x80:
            q ^= 0x09
        x = q ^ ((q << 1) | (q >> 7)) ^ ((q << 2) | (q >> 6)) ^ ((q << 3) | (q >> 5)) ^ ((q << 4) | (q >> 4))
        sbox[p] = (x ^ 0x63) & 0xFF
        if p == 1:
            break
    sbox[0] = 0x63
    return sbox


SBOX = _build_sbox()


def _xtime(b: int) -> int:
    return ((b << 1) ^ 0x1B) & 0xFF if b & 0x80 else b << 1


def aes_key_expansion(key: bytes) -> List[List[int]]:
    if len(key) != 16:
        raise ValueError('AES-128 key must have 16 bytes')
    w = [list(key[i:i + 4]) for i in range(0, 16, 4)]
    rcon = 1
    for i in range(4, 44):
        t = list(w[i - 1])
        if i % 4 == 0:
            t = t[1:] + t[:1]
            t = [SBOX[x] for x in t]
            t[0] ^= rcon
            rcon = _xtime(rcon)
        w.append([w[i - 4][j] ^ t[j] for j in range(4)])
    return [sum(w[r * 4:r * 4 + 4], []) for r in range(11)]


def aes_encrypt_block(round_keys: List[List[int]], block: bytes) -> bytes:
    s = [block[i] ^ round_keys[0][i] for i in range(16)]
    for rnd in range(1, 11):
        s = [SBOX[x] for x in s]
        s = [s[(i + 4 * (i % 4)) % 16] for i in range(16)]  # ShiftRows, column-major state
        if rnd != 10:
            n = []
            for c in range(4):
                a = s[c * 4:c * 4 + 4]
                t = a[0] ^ a[1] ^ a[2] ^ a[3]
                n += [a[j] ^ t ^ _xtime(a[j] ^ a[(j + 1) % 4]) for j in range(4)]
            s = n
        s = [s[i] ^ round_keys[rnd][i] for i in range(16)]
    return bytes(s)


def _gf_mult(x: int, y: int) -> int:
    r = 0xE1 << 120
    z = 0
    v = y
    for i in range(127, -1, -1):
        if (x >> i) & 1:
            z ^= v
        v = (v >> 1) ^ r if v & 1 else v >> 1
    return z


def _ghash(h: int, aad: bytes, ct: bytes) -> int:
    y = 0
    for data in (aad, ct):
        for i in range(0, len(data), 16):
            y = _gf_mult(y ^ int.from_bytes(data[i:i + 16].ljust(16, b'\0'), 'big'), h)
    return _gf_mult(y ^ ((len(aad) * 8) << 64 | (len(ct) * 8)), h)


def gcm_crypt(key: bytes, iv: bytes, data: bytes, aad: bytes, encrypt: bool, tag_len: int = 12) -> Tuple[bytes, bytes]:
    """AES-128-GCM with a 96 bit IV. Returns (output, tag); for decryption the caller compares the tag."""
    if len(iv) != 12:
        raise ValueError('IV must have 12 bytes')
    rk = aes_key_expansion(key)
    h = int.from_bytes(aes_encrypt_block(rk, b'\0' * 16), 'big')
    out = bytearray()
    for i in range(0, len(data), 16):
        ks = aes_encrypt_block(rk, iv + struct.pack('>I', 2 + i // 16))
        out += bytes(a ^ b for a, b in zip(data[i:i + 16], ks))
    ct = bytes(out) if encrypt else data
    s = _ghash(h, aad, ct)
    tag = (int.from_bytes(aes_encrypt_block(rk, iv + b'\0\0\0\1'), 'big') ^ s).to_bytes(16, 'big')[:tag_len]
    return bytes(out), tag


SC_AUTH = 0x10
SC_ENC = 0x20


class CipherError(Exception):
    pass


def cipher_apdu(tag: int, sc: int, ic: int, system_title: bytes, ek: bytes, ak: bytes, plain: bytes) -> bytes:
    """Service specific glo-ciphering: tag | len | SC | IC | information | [T(12)] (Green Book Ed.10, 9.2.7.2.4)."""
    iv = system_title + struct.pack('>I', ic)
    auth, enc = bool(sc & SC_AUTH), bool(sc & SC_ENC)
    if enc:
        info, t = gcm_crypt(ek, iv, plain, bytes([sc]) + ak if auth else b'', True)
    else:
        info = plain
        _, t = gcm_crypt(ek, iv, b'', bytes([sc]) + ak + plain, True)
    content = bytes([sc]) + struct.pack('>I', ic) + info + (t if auth else b'')
    return bytes([tag]) + ber_length(len(content)) + content


@dataclass
class Deciphered:
    tag: int
    sc: int
    ic: int
    plain: bytes
    system_title: Optional[bytes] = None
    tag_ok: Optional[bool] = None


def decipher_apdu(apdu: bytes, system_title: Optional[bytes], ek: bytes, ak: bytes) -> Deciphered:
    """Deciphers a service specific glo APDU or general-glo-ciphering (DB). system_title = sender's title."""
    tag = apdu[0]
    pos = 1
    st = system_title
    if tag == 0xDB:
        if apdu[1] != 8:
            raise CipherError('general-glo-ciphering: invalid system title length')
        st = apdu[2:10]
        pos = 10
    length, hl = ber_decode_length(apdu, pos)
    pos += hl
    content = apdu[pos:pos + length]
    if len(content) != length or length < 5:
        raise CipherError('ciphered APDU truncated')
    if st is None:
        raise CipherError('system title of the sender unknown')
    sc = content[0]
    ic = struct.unpack('>I', content[1:5])[0]
    auth, enc = bool(sc & SC_AUTH), bool(sc & SC_ENC)
    info = content[5:]
    rx_tag = b''
    if auth:
        if len(info) < 12:
            raise CipherError('authentication tag missing')
        info, rx_tag = info[:-12], info[-12:]
    iv = st + struct.pack('>I', ic)
    if enc:
        plain, t = gcm_crypt(ek, iv, info, bytes([sc]) + ak if auth else b'', False)
    else:
        plain = info
        _, t = gcm_crypt(ek, iv, b'', bytes([sc]) + ak + info, True)
    return Deciphered(tag, sc, ic, plain, st, (t == rx_tag) if auth else None)


def hls_gmac(ek: bytes, ak: bytes, system_title: bytes, ic: int, challenge: bytes) -> bytes:
    """HLS mechanism 5: f(x) = SC || IC || GMAC(SC || AK || x), Green Book Ed.10, Table 42."""
    _, t = gcm_crypt(ek, system_title + struct.pack('>I', ic), b'', bytes([SC_AUTH]) + ak + challenge, True)
    return bytes([SC_AUTH]) + struct.pack('>I', ic) + t


# ---------------------------------------------------------------------------------------------
# BER / A-XDR helpers
# ---------------------------------------------------------------------------------------------
def ber_length(n: int) -> bytes:
    if n < 0x80:
        return bytes([n])
    if n < 0x100:
        return bytes([0x81, n])
    return bytes([0x82, n >> 8, n & 0xFF])


def ber_decode_length(data: bytes, pos: int) -> Tuple[int, int]:
    """Returns (value, header length)."""
    if pos >= len(data):
        raise ValueError('length missing')
    b = data[pos]
    if b < 0x80:
        return b, 1
    n = b & 0x7F
    if n == 0 or n > 2 or pos + n >= len(data):
        raise ValueError('unsupported length encoding')
    return int.from_bytes(data[pos + 1:pos + 1 + n], 'big'), 1 + n


def hexs(data: bytes, sep: str = ' ') -> str:
    return data.hex(sep).upper() if sep else data.hex().upper()


def parse_hex(text: str) -> bytes:
    return bytes.fromhex(''.join(ch for ch in text if ch not in ' :-_\t\r\n'))


def obis_to_str(b: bytes) -> str:
    return '.'.join(str(x) for x in b)


def obis_from_str(s: str) -> bytes:
    parts = [int(x) for x in re.split(r'[.\-:*,]', s) if x != '']
    if len(parts) != 6 or any(not 0 <= p <= 255 for p in parts):
        raise ValueError(f'invalid OBIS {s!r}')
    return bytes(parts)


TAG_NAMES = {
    0: 'null-data', 1: 'array', 2: 'structure', 3: 'boolean', 4: 'bit-string', 5: 'double-long',
    6: 'double-long-unsigned', 9: 'octet-string', 10: 'visible-string', 12: 'utf8-string', 13: 'bcd',
    15: 'integer', 16: 'long', 17: 'unsigned', 18: 'long-unsigned', 19: 'compact-array', 20: 'long64',
    21: 'long64-unsigned', 22: 'enum', 23: 'float32', 24: 'float64', 25: 'date-time', 26: 'date', 27: 'time',
}
_FIXED = {3: ('>?', 1), 5: ('>i', 4), 6: ('>I', 4), 13: ('>b', 1), 15: ('>b', 1), 16: ('>h', 2), 17: ('>B', 1),
          18: ('>H', 2), 20: ('>q', 8), 21: ('>Q', 8), 22: ('>B', 1), 23: ('>f', 4), 24: ('>d', 8)}


def format_datetime(b: bytes) -> str:
    """date-time (Blue Book Ed.14, 4.1.6.1) as text, not specified fields shown as dashes."""
    if len(b) != 12:
        return hexs(b, '')
    year = struct.unpack('>H', b[0:2])[0]
    y = '----' if year == 0xFFFF else f'{year:04d}'

    def f(v):
        return '--' if v >= 0xFD else f'{v:02d}'
    dev = struct.unpack('>h', b[9:11])[0]
    tz = '' if dev == -32768 else f' dev={dev}min'
    return f'{y}-{f(b[2])}-{f(b[3])} {f(b[5])}:{f(b[6])}:{f(b[7])}{tz} status={b[11]:02X}'


def _looks_like_datetime(raw: bytes) -> bool:
    return len(raw) == 12 and (1 <= raw[2] <= 12 or raw[2] >= 0xFD) and (1 <= raw[4] <= 7 or raw[4] == 0xFF)


def decode_data(data: bytes, pos: int = 0) -> Tuple[object, int]:
    """Decodes one A-XDR Data element. Returns (python value, new position)."""
    tag = data[pos]
    pos += 1
    if tag == 0:
        return None, pos
    if tag in (1, 2):
        n, hl = ber_decode_length(data, pos)
        pos += hl
        items = []
        for _ in range(n):
            v, pos = decode_data(data, pos)
            items.append(v)
        return items if tag == 1 else tuple(items), pos
    if tag in _FIXED:
        fmt, size = _FIXED[tag]
        if pos + size > len(data):
            raise ValueError('data truncated')
        return struct.unpack(fmt, data[pos:pos + size])[0], pos + size
    if tag in (9, 10, 12):
        n, hl = ber_decode_length(data, pos)
        pos += hl
        raw = data[pos:pos + n]
        if len(raw) != n:
            raise ValueError('string truncated')
        if tag == 9:
            if _looks_like_datetime(raw):
                return f'date-time {format_datetime(raw)}', pos + n
            return raw, pos + n
        return raw.decode('latin-1'), pos + n
    if tag == 4:
        nbits, hl = ber_decode_length(data, pos)
        pos += hl
        nbytes = (nbits + 7) // 8
        return f'bits[{nbits}]:{hexs(data[pos:pos + nbytes], "")}', pos + nbytes
    if tag == 25:
        return format_datetime(data[pos:pos + 12]), pos + 12
    if tag == 26:
        return hexs(data[pos:pos + 5], ''), pos + 5
    if tag == 27:
        return hexs(data[pos:pos + 4], ''), pos + 4
    raise ValueError(f'unsupported data tag {tag}')


def enc_octet_string(b: bytes) -> bytes:
    return b'\x09' + ber_length(len(b)) + b


def enc_visible_string(s: str) -> bytes:
    b = s.encode('latin-1')
    return b'\x0A' + ber_length(len(b)) + b


def enc_u32(v: int) -> bytes:
    return b'\x06' + struct.pack('>I', v)


def enc_i32(v: int) -> bytes:
    return b'\x05' + struct.pack('>i', v)


def enc_u16(v: int) -> bytes:
    return b'\x12' + struct.pack('>H', v)


def enc_i16(v: int) -> bytes:
    return b'\x10' + struct.pack('>h', v)


def enc_u64(v: int) -> bytes:
    return b'\x15' + struct.pack('>Q', v)


def enc_float32(v: float) -> bytes:
    return b'\x17' + struct.pack('>f', v)


def enc_scaler_unit(scaler: int, unit: int) -> bytes:
    """scaler_unit structure {integer scaler, enum unit} (Blue Book Ed.14, 4.3.2)."""
    return b'\x02\x02\x0F' + struct.pack('>b', scaler) + b'\x16' + bytes([unit])


def enc_datetime(year, month, day, hour, minute, second, deviation=-32768, status=0) -> bytes:
    import datetime
    try:
        dow = datetime.date(year, month, day).isoweekday()
    except ValueError:
        dow = 0xFF
    return b'\x09\x0C' + struct.pack('>HBBBBBBBhB', year, month, day, dow, hour, minute, second, 0xFF,
                                     deviation, status)


# ---------------------------------------------------------------------------------------------
# HDLC
# ---------------------------------------------------------------------------------------------
LLC_REQUEST = b'\xE6\xE6\x00'
LLC_RESPONSE = b'\xE6\xE7\x00'


def encode_server_address(logical: int, physical: int, size: int) -> bytes:
    """Server HDLC address with 1, 2 or 4 bytes (Green Book Ed.10, 8.4.2.2)."""
    if size == 1:
        return bytes([((logical << 1) | 1) & 0xFF])
    if size == 2:
        return bytes([(logical << 1) & 0xFE, ((physical << 1) | 1) & 0xFF])
    return bytes([((logical >> 7) << 1) & 0xFE, (logical << 1) & 0xFE,
                  ((physical >> 7) << 1) & 0xFE, ((physical << 1) | 1) & 0xFF])


def encode_client_address(client: int) -> bytes:
    return bytes([((client << 1) | 1) & 0xFF])


def decode_address(raw: bytes) -> Tuple[int, Optional[int]]:
    """Returns (upper, lower). One byte addresses have only an upper part."""
    vals = [b >> 1 for b in raw]
    if len(raw) == 1:
        return vals[0], None
    if len(raw) == 2:
        return vals[0], vals[1]
    if len(raw) == 4:
        return (vals[0] << 7) | vals[1], (vals[2] << 7) | vals[3]
    raise ValueError('invalid address length')


def take_address(data: bytes, pos: int) -> Tuple[bytes, int]:
    start = pos
    while pos < len(data) and pos - start < 4:
        if data[pos] & 1:
            return data[start:pos + 1], pos + 1
        pos += 1
    raise ValueError('address not terminated')


def control_name(c: int) -> str:
    pf = 'P/F' if c & 0x10 else ''
    if c & 1 == 0:
        return f'I(NS={(c >> 1) & 7},NR={(c >> 5) & 7}{"," + pf if pf else ""})'
    if c & 3 == 1:
        kind = {0x01: 'RR', 0x05: 'RNR'}.get(c & 0x0F, f'S{c & 0x0F:X}')
        return f'{kind}(NR={(c >> 5) & 7}{"," + pf if pf else ""})'
    u = c & 0xEF
    name = {0x83: 'SNRM', 0x43: 'DISC', 0x63: 'UA', 0x0F: 'DM', 0x87: 'FRMR', 0x03: 'UI'}.get(u, f'U{c:02X}')
    return name + (f'({pf})' if pf else '')


@dataclass
class HdlcFrame:
    raw: bytes
    segmented: bool = False
    dst: bytes = b''
    src: bytes = b''
    control: int = 0
    info: bytes = b''
    hcs_ok: Optional[bool] = None
    fcs_ok: bool = False
    error: str = ''

    @property
    def is_i(self) -> bool:
        return self.control & 1 == 0

    @property
    def ns(self) -> int:
        return (self.control >> 1) & 7

    @property
    def nr(self) -> int:
        return (self.control >> 5) & 7

    @property
    def kind(self) -> str:
        return control_name(self.control).split('(')[0]

    @property
    def valid(self) -> bool:
        return not self.error and self.fcs_ok and self.hcs_ok is not False

    def describe(self) -> str:
        s = f'{control_name(self.control)} dst={hexs(self.dst, "")} src={hexs(self.src, "")}'
        if self.segmented:
            s += ' SEG'
        if self.info:
            s += f' info={len(self.info)}B'
        if not self.fcs_ok:
            s += ' FCS-ERROR'
        if self.hcs_ok is False:
            s += ' HCS-ERROR'
        if self.error:
            s += f' [{self.error}]'
        return s


def parse_frame(raw: bytes) -> HdlcFrame:
    """raw includes both 7E flags."""
    f = HdlcFrame(raw=raw)
    try:
        if len(raw) < 9 or raw[0] != 0x7E or raw[-1] != 0x7E:
            raise ValueError('flags missing or frame too short')
        body = raw[1:-1]
        fmt = struct.unpack('>H', body[0:2])[0]
        if fmt & 0xF000 != 0xA000:
            raise ValueError(f'format type {fmt >> 12:X} is not 3')
        f.segmented = bool(fmt & 0x0800)
        length = fmt & 0x07FF
        if length != len(body):
            raise ValueError(f'length field {length} != {len(body)}')
        f.fcs_ok = crc16(body[:-2]) == struct.unpack('<H', body[-2:])[0]
        pos = 2
        f.dst, pos = take_address(body, pos)
        f.src, pos = take_address(body, pos)
        f.control = body[pos]
        pos += 1
        if len(body) > pos + 2:
            f.hcs_ok = crc16(body[:pos]) == struct.unpack('<H', body[pos:pos + 2])[0]
            f.info = body[pos + 2:-2]
    except (ValueError, IndexError, struct.error) as e:
        f.error = str(e)
    return f


def build_frame(dst: bytes, src: bytes, control: int, info: bytes = b'', segmented: bool = False) -> bytes:
    length = 2 + len(dst) + len(src) + 1 + (2 + len(info) if info else 0) + 2
    body = struct.pack('>H', 0xA000 | (0x0800 if segmented else 0) | length) + dst + src + bytes([control])
    if info:
        body += crc16_bytes(body) + info
    body += crc16_bytes(body)
    return b'\x7E' + body + b'\x7E'


class HdlcStreamAssembler:
    """Splits the byte stream of one direction into HDLC frames using the frame length field."""

    def __init__(self):
        self.buf = bytearray()
        self.garbage = 0

    def feed(self, data: bytes) -> Iterator[bytes]:
        self.buf += data
        while self.buf:
            if self.buf[0] != 0x7E:
                del self.buf[0]
                self.garbage += 1
                continue
            if len(self.buf) < 3:
                return
            if self.buf[1] == 0x7E:  # inter-frame fill / shared flag
                del self.buf[0]
                continue
            if self.buf[1] & 0xF0 != 0xA0:
                del self.buf[0]
                self.garbage += 1
                continue
            length = ((self.buf[1] & 0x07) << 8) | self.buf[2]
            total = length + 2
            if length < 7:
                del self.buf[0]
                self.garbage += 1
                continue
            if len(self.buf) < total:
                return
            if self.buf[total - 1] != 0x7E:
                del self.buf[0]
                self.garbage += 1
                continue
            frame = bytes(self.buf[:total])
            del self.buf[:total]
            yield frame


def parse_hdlc_params(info: bytes) -> dict:
    """SNRM / UA information field 81 80 len {id len value} (Green Book Ed.10, 8.4.5.3.2)."""
    names = {5: 'max_info_tx', 6: 'max_info_rx', 7: 'window_tx', 8: 'window_rx'}
    out = {}
    if len(info) < 3 or info[0] != 0x81 or info[1] != 0x80:
        return out
    pos, end = 3, min(3 + info[2], len(info))
    while pos + 2 <= end:
        pid, plen = info[pos], info[pos + 1]
        out[names.get(pid, f'p{pid:02X}')] = int.from_bytes(info[pos + 2:pos + 2 + plen], 'big')
        pos += 2 + plen
    return out


def build_hdlc_params(max_tx: int, max_rx: int, win_tx: int = 1, win_rx: int = 1) -> bytes:
    def p(pid, v):
        vb = struct.pack('>I', v) if pid in (7, 8) else (bytes([v]) if v < 256 else struct.pack('>H', v))
        return bytes([pid, len(vb)]) + vb
    body = p(5, max_tx) + p(6, max_rx) + p(7, win_tx) + p(8, win_rx)
    return b'\x81\x80' + bytes([len(body)]) + body


# ---------------------------------------------------------------------------------------------
# APDU description
# ---------------------------------------------------------------------------------------------
APDU_NAMES = {
    0x01: 'InitiateRequest', 0x08: 'InitiateResponse', 0x0E: 'ConfirmedServiceError',
    0x21: 'glo-InitiateRequest', 0x28: 'glo-InitiateResponse',
    0x60: 'AARQ', 0x61: 'AARE', 0x62: 'RLRQ', 0x63: 'RLRE',
    0xC0: 'Get-Request', 0xC1: 'Set-Request', 0xC3: 'Action-Request',
    0xC4: 'Get-Response', 0xC5: 'Set-Response', 0xC7: 'Action-Response',
    0xC8: 'glo-Get-Request', 0xC9: 'glo-Set-Request', 0xCB: 'glo-Action-Request',
    0xCC: 'glo-Get-Response', 0xCD: 'glo-Set-Response', 0xCF: 'glo-Action-Response',
    0xD8: 'ExceptionResponse', 0xDB: 'general-glo-ciphering', 0xDF: 'general-ciphering',
}
CIPHERED_TAGS = {0x21, 0x28, 0xC8, 0xC9, 0xCB, 0xCC, 0xCD, 0xCF, 0xDB}

DATA_ACCESS_RESULT = {
    0: 'success', 1: 'hardware-fault', 2: 'temporary-failure', 3: 'read-write-denied', 4: 'object-undefined',
    9: 'object-class-inconsistent', 11: 'object-unavailable', 12: 'type-unmatched', 13: 'scope-of-access-violated',
    14: 'data-block-unavailable', 15: 'long-get-aborted', 16: 'no-long-get-in-progress', 17: 'long-set-aborted',
    18: 'no-long-set-in-progress', 19: 'data-block-number-invalid', 250: 'other-reason',
}
ACSE_DIAG_USER = {0: 'null', 1: 'no-reason-given', 2: 'application-context-name-not-supported',
                  11: 'authentication-mechanism-name-not-recognised', 12: 'authentication-mechanism-name-required',
                  13: 'authentication-failure', 14: 'authentication-required'}


def parse_ber_elements(data: bytes, pos: int, end: int) -> List[Tuple[int, bytes]]:
    out = []
    while pos + 2 <= end:
        tag = data[pos]
        length, hl = ber_decode_length(data, pos + 1)
        start = pos + 1 + hl
        out.append((tag, data[start:start + length]))
        pos = start + length
    return out


def describe_initiate(data: bytes) -> str:
    try:
        if data[0] == 0x01:
            pos = 1
            pos += 2 + data[pos + 1] if data[pos] else 1   # dedicated-key
            pos += 2 if data[pos] else 1                   # response-allowed
            pos += 2 if data[pos] else 1                   # proposed-quality-of-service
            ver = data[pos]
            conf = data[pos + 4:pos + 8]
            maxpdu = struct.unpack('>H', data[pos + 8:pos + 10])[0]
            return f'InitiateRequest version={ver} conformance={hexs(conf[1:], "")} max_pdu={maxpdu}'
        if data[0] == 0x08:
            pos = 1
            pos += 2 if data[pos] else 1                   # negotiated-quality-of-service
            ver = data[pos]
            conf = data[pos + 4:pos + 8]
            maxpdu, vaa = struct.unpack('>HH', data[pos + 8:pos + 12])
            return f'InitiateResponse version={ver} conformance={hexs(conf[1:], "")} max_pdu={maxpdu} vaa=0x{vaa:04X}'
    except (IndexError, struct.error):
        pass
    return f'{APDU_NAMES.get(data[0], "?")} {hexs(data)}'


def describe_apdu(apdu: bytes) -> str:
    if not apdu:
        return 'empty'
    tag = apdu[0]
    name = APDU_NAMES.get(tag, f'tag {tag:02X}')
    try:
        if tag in (0x60, 0x61):
            parts = [name]
            length, hl = ber_decode_length(apdu, 1)
            for t, v in parse_ber_elements(apdu, 1 + hl, 1 + hl + length):
                if t == 0xA1:
                    parts.append({1: 'ctx=LN', 2: 'ctx=SN', 3: 'ctx=LN+ciphering', 4: 'ctx=SN+ciphering'}
                                 .get(v[-1], f'ctx={hexs(v, "")}'))
                elif t == 0xA2:
                    parts.append(f'result={v[-1]}')
                elif t == 0xA3:
                    parts.append(f'diag={ACSE_DIAG_USER.get(v[-1], v[-1]) if v[0] == 0xA1 else v[-1]}')
                elif t in (0xA4, 0xA6):
                    parts.append(f'system_title={hexs(v[2:], "")}')
                elif t in (0x8B, 0x89):
                    parts.append({1: 'mech=LLS', 5: 'mech=HLS-GMAC'}.get(v[-1], f'mech={v[-1]}'))
                elif t in (0xAC, 0xAA):
                    val = v[2:]
                    if t == 0xAC and all(32 <= c < 127 for c in val):
                        parts.append(f'auth="{val.decode()}"')
                    else:
                        parts.append(f'{"CtoS" if t == 0xAC else "StoC"}={hexs(val, "")}')
                elif t == 0xBE:
                    ui = v[2:]
                    if ui and ui[0] in (0x01, 0x08):
                        parts.append(describe_initiate(ui))
                    elif ui:
                        parts.append(f'user-info={describe_apdu(ui)}')
            return ' '.join(parts)
        if tag == 0xC0:
            kind, invoke = apdu[1], apdu[2]
            if kind == 1:
                cls = struct.unpack('>H', apdu[3:5])[0]
                sel = ' selective' if apdu[12] else ''
                return f'{name}-Normal id={invoke & 0x0F} class={cls} obis={obis_to_str(apdu[5:11])} attr={apdu[11]}{sel}'
            if kind == 2:
                return f'{name}-Next id={invoke & 0x0F} block={struct.unpack(">I", apdu[3:7])[0]}'
            return f'{name} kind={kind}'
        if tag == 0xC3:
            cls = struct.unpack('>H', apdu[3:5])[0]
            param = hexs(apdu[13:], '') if apdu[12] else 'none'
            return f'{name}-Normal id={apdu[2] & 0x0F} class={cls} obis={obis_to_str(apdu[5:11])} method={apdu[11]} param={param}'
        if tag == 0xC4:
            kind = apdu[1]
            if kind == 1:
                if apdu[3] == 0:
                    val, _ = decode_data(apdu, 4)
                    return f'{name}-Normal id={apdu[2] & 0x0F} data={val!r}'
                return f'{name}-Normal id={apdu[2] & 0x0F} DAR={DATA_ACCESS_RESULT.get(apdu[4], apdu[4])}'
            if kind == 2:
                last, block = apdu[3], struct.unpack('>I', apdu[4:8])[0]
                if apdu[8] == 0:
                    n, _ = ber_decode_length(apdu, 9)
                    return f'{name}-WithDatablock id={apdu[2] & 0x0F} last={last} block={block} raw={n}B'
                return f'{name}-WithDatablock block={block} DAR={DATA_ACCESS_RESULT.get(apdu[9], apdu[9])}'
            return f'{name} kind={kind}'
        if tag == 0xC7:
            extra = ''
            if len(apdu) > 5 and apdu[4] == 1 and apdu[5] == 0:
                val, _ = decode_data(apdu, 6)
                extra = f' return={val!r}'
            return f'{name}-Normal id={apdu[2] & 0x0F} result={apdu[3]}{extra}'
        if tag == 0xD8:
            return f'{name} state-error={apdu[1]} service-error={hexs(apdu[2:], "")}'
        if tag in CIPHERED_TAGS:
            off = 10 if tag == 0xDB else 1
            n, hl = ber_decode_length(apdu, off)
            sc = apdu[off + hl]
            ic = struct.unpack('>I', apdu[off + hl + 1:off + hl + 5])[0]
            return f'{name} SC={sc:02X} IC={ic} len={n}'
        if tag in (0x01, 0x08):
            return describe_initiate(apdu)
    except (IndexError, ValueError, struct.error) as e:
        return f'{name} (decode error: {e}) {hexs(apdu)}'
    return f'{name} {hexs(apdu)}'


# ---------------------------------------------------------------------------------------------
# Debug tap record stream (src/fbDlmsDebugTap.st)
# ---------------------------------------------------------------------------------------------
TAP_MARKER = 0xA5
TAP_TYPES = {ord('T'): 'SERIAL_TX', ord('R'): 'SERIAL_RX', ord('t'): 'APDU_TX', ord('r'): 'APDU_RX',
             ord('E'): 'EVENT', ord('I'): 'INFO'}
TAP_CODES = {v: k for k, v in TAP_TYPES.items()}


@dataclass
class TapRecord:
    rtype: str
    plc_ms: int
    payload: bytes
    host_time: Optional[float] = None

    @property
    def text(self) -> str:
        return self.payload.decode('latin-1', 'replace')


class TapStreamParser:
    """Parses the A5|type|ms_u32|len_u16|payload stream and resynchronises after garbage."""

    def __init__(self):
        self.buf = bytearray()
        self.resyncs = 0

    def feed(self, data: bytes) -> Iterator[TapRecord]:
        self.buf += data
        while self.buf:
            if self.buf[0] != TAP_MARKER or (len(self.buf) > 1 and self.buf[1] not in TAP_TYPES):
                idx = self.buf.find(bytes([TAP_MARKER]), 1)
                del self.buf[:idx if idx > 0 else len(self.buf)]
                self.resyncs += 1
                continue
            if len(self.buf) < 8:
                return
            rtype, ms, length = struct.unpack('>BIH', self.buf[1:8])
            if len(self.buf) < 8 + length:
                return
            payload = bytes(self.buf[8:8 + length])
            del self.buf[:8 + length]
            yield TapRecord(TAP_TYPES[rtype], ms, payload)


def encode_tap_record(rtype: str, plc_ms: int, payload: bytes) -> bytes:
    return struct.pack('>BBIH', TAP_MARKER, TAP_CODES[rtype], plc_ms & 0xFFFFFFFF, len(payload)) + payload
