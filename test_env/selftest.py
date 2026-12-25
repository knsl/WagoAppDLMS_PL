#!/usr/bin/env python3
"""Offline self-test of the test environment (no PLC needed).

1. Codec checks against the DLMS UA Green Book Ed. 10 examples (CRC, §12.2 glo-initiateRequest, Table 43 HLS GMAC).
2. AES-GCM cross-check against the 'cryptography' package (skipped when it is not installed).
3. Tap stream round trip including resynchronisation after garbage.
4. End-to-end sessions of a small Python reference client (same frame sequence as fbDlmsClient) against
   dlms_meter_sim: LLS, HLS-GMAC + authenticated encryption, segmented HDLC, GET block transfer, error paths.
   Every exchanged frame is recorded as tap records and analysed with dlms_tap_logger.

Run:  python selftest.py      (exit code 0 = all tests passed)
"""
from __future__ import annotations

import io
import os
import struct
import sys
import traceback
from contextlib import redirect_stdout
from typing import List, Optional

from dlms_codec import (LLC_REQUEST, SC_AUTH, SC_ENC, TapStreamParser, build_frame, build_hdlc_params, ber_length,
                        cipher_apdu, crc16, decipher_apdu, decode_data, encode_client_address, encode_server_address,
                        encode_tap_record, gcm_crypt, hls_gmac, obis_from_str, parse_frame, parse_hdlc_params,
                        parse_hex, HdlcStreamAssembler, ber_decode_length, parse_ber_elements)
from dlms_meter_sim import MeterConfig, MeterSim
import dlms_tap_logger

GB_EK = parse_hex('000102030405060708090A0B0C0D0E0F')
GB_AK = parse_hex('D0D1D2D3D4D5D6D7D8D9DADBDCDDDEDF')

results: List[tuple] = []


def check(name: str, cond: bool, detail: str = ''):
    results.append((name, bool(cond), detail))
    print(f'  [{"PASS" if cond else "FAIL"}] {name}{(" - " + detail) if detail and not cond else ""}')


# ---------------------------------------------------------------------------------------------
def test_codec():
    print('codec vectors')
    check('CRC-16/X.25 check value', crc16(b'123456789') == 0x906E, f'{crc16(b"123456789"):04X}')
    snrm = build_frame(encode_server_address(1, 17, 2), encode_client_address(1), 0x93)
    check('SNRM frame', snrm.hex().upper() == '7EA00802230393' + snrm.hex().upper()[14:18] + '7E'
          and parse_frame(snrm).valid, snrm.hex())

    title = parse_hex('4D4D4D0000BC614E')
    plain = parse_hex('01011000112233445566778899AABBCCDDEEFF0000065F1F0400007E1F04B0')
    expected = parse_hex('21303001234567801302FF8A7874133D414CED25B42534D28DB0047720606B17'
                         '5BD52211BE6841DB204D39EE6FDB8E356855')
    ct = cipher_apdu(0x21, SC_AUTH | SC_ENC, 0x01234567, title, GB_EK, GB_AK, plain)
    check('GB 12.2 glo-initiateRequest ciphering', ct == expected, ct.hex())
    d = decipher_apdu(expected, title, GB_EK, GB_AK)
    check('GB 12.2 deciphering + tag', d.plain == plain and d.tag_ok is True and d.ic == 0x01234567)
    bad = expected[:-1] + bytes([expected[-1] ^ 1])
    check('tampered tag detected', decipher_apdu(bad, title, GB_EK, GB_AK).tag_ok is False)

    f_stoc = hls_gmac(GB_EK, GB_AK, parse_hex('4D4D4D0000000001'), 1, b'P6wRJ21F')
    check('GB Table 43 f(StoC)', f_stoc.hex().upper() == '10000000011A52FE7DD3E72748973C1E28', f_stoc.hex())
    f_ctos = hls_gmac(GB_EK, GB_AK, title, 0x01234567, b'K56iVagY')
    check('GB Table 43 f(CtoS)', f_ctos.hex().upper() == '1001234567FE1466AFB3DBCD4F9389E2B7', f_ctos.hex())

    p = build_hdlc_params(128, 256)
    check('HDLC parameter round trip', parse_hdlc_params(p) == {'max_info_tx': 128, 'max_info_rx': 256,
                                                                'window_tx': 1, 'window_rx': 1}, str(parse_hdlc_params(p)))
    for n in (0, 127, 128, 255, 256, 1000):
        check(f'BER length {n}', ber_decode_length(ber_length(n), 0) == (n, len(ber_length(n))))
    val, _ = decode_data(bytes([0x02, 0x02, 0x0F, 0xFF, 0x16, 0x1E]))
    check('decode scaler_unit structure', val == (-1, 30), repr(val))


def test_gcm_crosscheck():
    print('AES-GCM cross-check')
    try:
        from cryptography.hazmat.primitives.ciphers.aead import AESGCM
    except ImportError:
        print('  [SKIP] cryptography package not installed')
        return
    ok = True
    for n in range(0, 101, 7):
        iv = os.urandom(12)
        key = os.urandom(16)
        data = os.urandom(n)
        aad = os.urandom(17)
        c, t = gcm_crypt(key, iv, data, aad, True, 16)
        ref = AESGCM(key).encrypt(iv, data, aad)
        ok &= (c + t) == ref
    check('gcm_crypt == cryptography.AESGCM (lengths 0..98)', ok)


def test_tap_parser():
    print('tap stream')
    recs = [('INFO', 1, b'hello'), ('SERIAL_TX', 1000, b'\x7e\xa0\x08'), ('SERIAL_RX', 0xFFFFFFFF, bytes(300))]
    stream = b'\x00\x11garbage' + b''.join(encode_tap_record(*r) for r in recs)
    p = TapStreamParser()
    out = []
    for i in range(0, len(stream), 5):          # feed in small chunks like a TCP stream
        out += list(p.feed(stream[i:i + 5]))
    check('tap round trip', [(r.rtype, r.plc_ms, r.payload) for r in out] == recs)
    check('tap resync counted', p.resyncs > 0)


# ---------------------------------------------------------------------------------------------
class PyClient:
    """Minimal DLMS HDLC client used to drive the meter simulator (mirrors fbDlmsClient's sequence)."""

    def __init__(self, meter: MeterSim, client=1, logical=1, physical=17, max_info=128, password=b'12345678',
                 ek=None, ak=None, title=parse_hex('4D4D4D0000000001'), ic=1, auth=1, cipher=False):
        self.meter, self.ek, self.ak, self.title = meter, ek, ak, title
        self.dst = encode_server_address(logical, physical, 2)
        self.src = encode_client_address(client)
        self.max_info, self.password, self.auth, self.cipher = max_info, password, auth, cipher
        self.ic = ic
        self.ns = self.nr = 0
        self.tap = bytearray()
        self.ms = 0
        self.server_title: Optional[bytes] = None
        self.invoke = 0

    def _xfer(self, frame: bytes) -> List[bytes]:
        self.ms += 10
        self.tap += encode_tap_record('SERIAL_TX', self.ms, frame)
        out = self.meter.on_frame(frame)
        self.ms += 25
        for r in out:
            self.tap += encode_tap_record('SERIAL_RX', self.ms, r)
        return [r for r in out]

    def snrm(self):
        resp = self._xfer(build_frame(self.dst, self.src, 0x93, build_hdlc_params(self.max_info, self.max_info)))
        f = parse_frame(resp[0])
        assert f.kind == 'UA', f.describe()
        self.ns = self.nr = 0
        return parse_hdlc_params(f.info)

    def disc(self):
        return parse_frame(self._xfer(build_frame(self.dst, self.src, 0x53))[0]).kind

    def request(self, apdu: bytes) -> bytes:
        data = LLC_REQUEST + apdu
        segs = [data[i:i + self.max_info] for i in range(0, len(data), self.max_info)]
        for i, seg in enumerate(segs):
            more = i < len(segs) - 1
            ctrl = (self.nr << 5) | 0x10 | (self.ns << 1)
            self.ns = (self.ns + 1) % 8
            resp = self._xfer(build_frame(self.dst, self.src, ctrl, seg, more))
            assert resp, 'no response'
            f = parse_frame(resp[0])
            if more:
                assert f.kind == 'RR', f.describe()
        info = bytearray()
        while True:
            assert f.valid and f.is_i, f.describe()
            self.nr = (f.ns + 1) % 8
            info += f.info
            if not f.segmented:
                break
            f = parse_frame(self._xfer(build_frame(self.dst, self.src, (self.nr << 5) | 0x11))[0])
        assert bytes(info[:3]) == b'\xE6\xE7\x00'
        return bytes(info[3:])

    def protect(self, plain: bytes, tag: int) -> bytes:
        if not self.cipher:
            return plain
        out = cipher_apdu(tag, SC_AUTH | SC_ENC, self.ic, self.title, self.ek, self.ak, plain)
        self.ic += 1
        return out

    def unprotect(self, apdu: bytes) -> bytes:
        if not self.cipher:
            return apdu
        d = decipher_apdu(apdu, self.server_title, self.ek, self.ak)
        assert d.tag_ok is True, 'response tag mismatch'
        return d.plain

    def aarq(self, ctos: bytes = b'K56iVagY'):
        initiate = bytes([0x01, 0x00, 0x00, 0x00, 0x06, 0x5F, 0x1F, 0x04, 0x00, 0x00, 0x1E, 0x1D, 0x04, 0x00])
        ui = self.protect(initiate, 0x21)
        body = bytes([0xA1, 0x09, 0x06, 0x07, 0x60, 0x85, 0x74, 0x05, 0x08, 0x01, 3 if self.cipher else 1])
        if self.cipher or self.auth == 5:
            body += bytes([0xA6, 0x0A, 0x04, 0x08]) + self.title
        if self.auth:
            value = self.password if self.auth == 1 else ctos
            body += bytes([0x8A, 0x02, 0x07, 0x80, 0x8B, 0x07, 0x60, 0x85, 0x74, 0x05, 0x08, 0x02, self.auth])
            body += bytes([0xAC, len(value) + 2, 0x80, len(value)]) + value
        body += bytes([0xBE]) + ber_length(len(ui) + 2) + bytes([0x04, len(ui)]) + ui
        aare = self.request(bytes([0x60]) + ber_length(len(body)) + body)
        length, hl = ber_decode_length(aare, 1)
        el = dict(parse_ber_elements(aare, 1 + hl, 1 + hl + length))
        if 0xA4 in el:
            self.server_title = el[0xA4][2:]
        result, diag = el[0xA2][-1], el[0xA3][-1]
        if result == 0 and self.auth == 5:
            stoc = el[0xAA][2:]
            f_stoc = hls_gmac(self.ek, self.ak, self.title, self.ic, stoc)
            self.ic += 1
            self.invoke = (self.invoke + 1) & 0x0F
            act = bytes([0xC3, 0x01, 0xC0 | self.invoke, 0x00, 0x0F, 0, 0, 0x28, 0, 0, 0xFF, 0x01, 0x01, 0x09, 0x11]) + f_stoc
            resp = self.unprotect(self.request(self.protect(act, 0xCB)))
            if resp[3] != 0:
                return 1, 'action-result %d' % resp[3]
            f_ctos = resp[8:25]
            ic = struct.unpack('>I', f_ctos[1:5])[0]
            if f_ctos != hls_gmac(self.ek, self.ak, self.server_title, ic, ctos):
                return 1, 'f(CtoS) mismatch'
        return result, diag

    def get(self, cls: int, obis: str, attr: int):
        self.invoke = (self.invoke + 1) & 0x0F
        req = bytes([0xC0, 0x01, 0xC0 | self.invoke]) + struct.pack('>H', cls) + obis_from_str(obis) + bytes([attr, 0])
        resp = self.unprotect(self.request(self.protect(req, 0xC8)))
        if resp[0] == 0xD8:
            return 'exception', resp
        if resp[1] == 1:
            if resp[3] != 0:
                return 'dar', resp[4]
            return 'ok', decode_data(resp, 4)[0]
        raw = bytearray()
        blocks = 0
        while True:
            assert resp[1] == 2, resp.hex()
            last, block = resp[3], struct.unpack('>I', resp[4:8])[0]
            if resp[8] != 0:
                return 'dar', resp[9]
            n, hl = ber_decode_length(resp, 9)
            raw += resp[9 + hl:9 + hl + n]
            blocks += 1
            if last:
                break
            nxt = bytes([0xC0, 0x02, 0xC0 | self.invoke]) + struct.pack('>I', block)
            resp = self.unprotect(self.request(self.protect(nxt, 0xC8)))
        return 'ok-blocks', (decode_data(bytes(raw), 0)[0], blocks)


def run_logger_analysis(tap: bytes, ek=None, ak=None):
    recs = list(TapStreamParser().feed(tap))
    dec = dlms_tap_logger.TrafficDecoder(ek, ak)
    buf = io.StringIO()
    with redirect_stdout(buf):
        st = dlms_tap_logger.analyze(recs, dec, listing=True, csv_path=None)
    return st, buf.getvalue()


def quiet(_msg):
    pass


def test_sessions():
    print('meter simulator sessions')
    # --- LLS, plain, segmented responses (max_info 64) and GET block transfer
    m = MeterSim(MeterConfig(block_size=100, seed=1), log=quiet)
    c = PyClient(m, max_info=64)
    p = c.snrm()
    check('SNRM/UA negotiated max_info', p.get('max_info_tx') == 64 and p.get('max_info_rx') == 64, str(p))
    check('LLS AARQ accepted', c.aarq() == (0, 0))
    r = c.get(3, '1.0.1.8.0.255', 2)
    check('GET energy register', r[0] == 'ok' and isinstance(r[1], int), repr(r))
    r = c.get(3, '1.0.32.7.0.255', 3)
    check('GET scaler_unit', r == ('ok', (-1, 35)), repr(r))
    r = c.get(1, '0.0.96.99.0.255', 2)
    check('GET 300 B (304 B encoded) via 4 data blocks + HDLC segmentation',
          r[0] == 'ok-blocks' and len(r[1][0]) == 300 and r[1][1] == 4, repr(r)[-40:])
    r = c.get(3, '9.9.9.9.9.9', 2)
    check('GET undefined object -> DAR object-undefined', r == ('dar', 4), repr(r))
    check('DISC -> UA', c.disc() == 'UA')
    st, listing = run_logger_analysis(bytes(c.tap))
    check('logger: no errors in LLS session', not st.errors, '; '.join(st.errors))
    check('logger: 1 session, reads counted', len(st.sessions) == 1 and st.sessions[0]['reads'] == 3,
          str(st.sessions))
    check('logger: segmented frames decoded', 'segment (' in listing)

    # --- wrong password
    m = MeterSim(MeterConfig(seed=2), log=quiet)
    c = PyClient(m, password=b'wrong')
    c.snrm()
    check('LLS wrong password -> rejected, diag 13', c.aarq() == (1, 13))
    st, _ = run_logger_analysis(bytes(c.tap))
    check('logger: rejection reported', any('association rejected' in e for e in st.errors))

    # --- HLS-GMAC with authenticated encryption (Green Book keys)
    m = MeterSim(MeterConfig(ek=GB_EK, ak=GB_AK, seed=3), log=quiet)
    c = PyClient(m, ek=GB_EK, ak=GB_AK, auth=5, cipher=True, ic=100)
    c.snrm()
    check('HLS-GMAC + ciphered association', c.aarq() == (0, 14))
    r = c.get(3, '1.0.31.7.0.255', 2)
    check('ciphered GET float32', r == ('ok', 5.25), repr(r))
    r = c.get(1, '0.0.43.1.0.255', 2)
    check('meter tracks client IC', r[0] == 'ok' and r[1] == c.ic - 1, repr(r))
    c.disc()
    st, listing = run_logger_analysis(bytes(c.tap), GB_EK, GB_AK)
    check('logger: ciphered traffic deciphered', 'deciphered: Get-Request-Normal' in listing
          and 'deciphered: Get-Response-Normal' in listing and 'deciphered: InitiateResponse' in listing)
    check('logger: no errors in ciphered session', not st.errors, '; '.join(st.errors))
    st, _ = run_logger_analysis(bytes(c.tap), GB_EK, parse_hex('00' * 16))
    check('logger: wrong AK reported', any('tag mismatch' in e for e in st.errors))

    # --- replayed invocation counter
    m = MeterSim(MeterConfig(ek=GB_EK, ak=GB_AK, initial_client_ic=500, seed=4), log=quiet)
    c = PyClient(m, ek=GB_EK, ak=GB_AK, auth=1, cipher=True, ic=10)
    c.snrm()
    check('replayed IC -> AARQ rejected', c.aarq()[0] == 1)

    # --- duplicate I-frame (lost response): meter retransmits, logger detects retry
    m = MeterSim(MeterConfig(seed=5), log=quiet)
    c = PyClient(m)
    c.snrm()
    c.aarq()
    c.invoke = 1
    req = bytes([0xC0, 0x01, 0xC1, 0x00, 0x03]) + obis_from_str('1.0.1.8.0.255') + bytes([2, 0])
    ctrl = (c.nr << 5) | 0x10 | (c.ns << 1)
    frame = build_frame(c.dst, c.src, ctrl, LLC_REQUEST + req)
    c.ms += 10
    c.tap += encode_tap_record('SERIAL_TX', c.ms, frame)
    m.on_frame(frame)                      # response "lost": not recorded
    c.ms += 3000
    resp = c._xfer(frame)                  # client retry with identical frame
    check('duplicate I-frame -> last response repeated', parse_frame(resp[0]).is_i)
    st, _ = run_logger_analysis(bytes(c.tap))
    check('logger: retry detected', st.retries == 1, f'retries={st.retries}')

    # --- corrupted frame detection
    m = MeterSim(MeterConfig(corrupt_rate=1.0, seed=6), log=quiet)
    c = PyClient(m)
    out = m.on_frame(build_frame(c.dst, c.src, 0x93, build_hdlc_params(128, 128)))
    check('corrupted frame fails FCS/HCS', not parse_frame(out[0]).valid)
    tap = encode_tap_record('SERIAL_RX', 1, out[0])
    st, _ = run_logger_analysis(tap)
    check('logger: invalid frame reported', any('invalid frame' in e for e in st.errors))

    # --- stream assembler with frames split / glued as the serial driver delivers them
    a = HdlcStreamAssembler()
    frames = [build_frame(c.dst, c.src, 0x93), build_frame(c.src, c.dst, 0x73)]
    stream = b'\x00' + frames[0] + frames[1]
    got = []
    for i in range(0, len(stream), 3):
        got += list(a.feed(stream[i:i + 3]))
    check('HDLC stream assembler', got == frames and a.garbage == 1, f'{len(got)} frames, garbage={a.garbage}')


def main():
    for fn in (test_codec, test_gcm_crosscheck, test_tap_parser, test_sessions):
        try:
            fn()
        except Exception:
            traceback.print_exc()
            results.append((fn.__name__, False, 'exception'))
    failed = [r for r in results if not r[1]]
    print(f'\n{len(results) - len(failed)}/{len(results)} checks passed')
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main())
