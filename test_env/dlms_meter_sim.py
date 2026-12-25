#!/usr/bin/env python3
"""DLMS/COSEM meter (server) simulator, HDLC profile, for testing the CODESYS client without a meter.

Transports:
  tcp     raw HDLC bytes over TCP (PLC simulation bridge, or a serial-to-Ethernet converter)
  serial  RS-232/RS-485 via a USB adapter (needs `pip install pyserial`), e.g. connected to the PLC COM port

Supported: SNRM/UA parameter negotiation, I-frame sequence numbers with retransmission handling, HDLC segmentation
of long responses (RR driven), AARQ/AARE with no authentication, LLS and HLS-GMAC (mechanism 5), security suite 0
service specific global ciphering (authentication, encryption or both), GET normal and GET with data blocks,
DISC/DM. Error injection (dropped/corrupted frames, wrong password) for testing the client's recovery.

Examples:
  python dlms_meter_sim.py tcp --port 4061
  python dlms_meter_sim.py tcp --port 4061 --ek 000102030405060708090A0B0C0D0E0F --ak D0D1D2D3D4D5D6D7D8D9DADBDCDDDEDF
  python dlms_meter_sim.py serial --port COM5 --baud 9600 --drop-rate 0.1
"""
from __future__ import annotations

import argparse
import datetime
import os
import random
import socket
import struct
import sys
import time
from dataclasses import dataclass, field
from typing import Callable, Dict, List, Optional, Tuple

from dlms_codec import (LLC_REQUEST, LLC_RESPONSE, CipherError, HdlcStreamAssembler, ber_decode_length, ber_length,
                        build_frame, build_hdlc_params, cipher_apdu, decipher_apdu, decode_address, describe_apdu,
                        enc_datetime, enc_octet_string, enc_scaler_unit, enc_u16, enc_u32, enc_visible_string,
                        encode_client_address, encode_server_address, hexs, hls_gmac, obis_to_str, parse_ber_elements,
                        parse_frame, parse_hdlc_params, parse_hex)

PUBLIC_CLIENT = 16
CIPHER_TAG_FOR_PLAIN = {0xC0: 0xC8, 0xC1: 0xC9, 0xC3: 0xCB, 0xC4: 0xCC, 0xC5: 0xCD, 0xC7: 0xCF, 0x01: 0x21, 0x08: 0x28}
PLAIN_TAG_FOR_CIPHER = {v: k for k, v in CIPHER_TAG_FOR_PLAIN.items()}


@dataclass
class MeterConfig:
    logical_address: int = 1
    physical_address: int = 17
    password: bytes = b'12345678'
    ek: Optional[bytes] = None
    ak: Optional[bytes] = None
    system_title: bytes = bytes.fromhex('5741474F00000001')  # 'WAGO' + serial
    max_info: int = 128            # server's own HDLC max information field length (both directions)
    max_pdu: int = 1024            # server max receive PDU size
    conformance: int = 0x007E1F    # server supported conformance
    block_size: int = 0            # >0: force GET block transfer with blocks of this raw data size
    drop_rate: float = 0.0         # probability to ignore a received frame
    corrupt_rate: float = 0.0      # probability to corrupt one byte of a sent frame
    initial_client_ic: int = 0
    seed: Optional[int] = None


class Objects:
    """Simulated COSEM objects: (class, OBIS, attribute) -> callable returning encoded Data."""

    def __init__(self, meter: 'MeterSim'):
        self.m = meter
        t0 = time.time()

        def energy(base, rate):
            return lambda: enc_u32(int(base + (time.time() - t0) * rate))

        def clock():
            n = datetime.datetime.now()
            return enc_datetime(n.year, n.month, n.day, n.hour, n.minute, n.second, -60, 0)

        self.table: Dict[Tuple[int, str, int], Callable[[], bytes]] = {
            (8, '0.0.1.0.0.255', 2): clock,
            (1, '0.0.42.0.0.255', 2): lambda: enc_octet_string(b'WAG0012345678901'),
            (1, '0.0.96.1.0.255', 2): lambda: enc_visible_string('SIM-METER-0001'),
            (1, '0.0.43.1.0.255', 2): lambda: enc_u32(self.m.last_client_ic),
            (3, '1.0.1.8.0.255', 2): energy(1234567, 3.0),
            (3, '1.0.1.8.0.255', 3): lambda: enc_scaler_unit(1, 30),      # x10 Wh
            (3, '1.0.2.8.0.255', 2): energy(4321, 0.5),
            (3, '1.0.2.8.0.255', 3): lambda: enc_scaler_unit(0, 30),
            (3, '1.0.32.7.0.255', 2): lambda: enc_u16(2300 + random.randint(-15, 15)),
            (3, '1.0.32.7.0.255', 3): lambda: enc_scaler_unit(-1, 35),    # 0.1 V
            (3, '1.0.31.7.0.255', 2): lambda: b'\x17' + struct.pack('>f', 5.25),
            (3, '1.0.31.7.0.255', 3): lambda: enc_scaler_unit(0, 33),
            (1, '0.0.96.99.0.255', 2): lambda: enc_octet_string(bytes(range(256)) + bytes(range(44))),  # 300 bytes
        }

    def get(self, cls: int, obis: str, attr: int) -> Tuple[int, bytes]:
        if attr == 1:
            if any(k[1] == obis for k in self.table):
                return 0, enc_octet_string(bytes(int(x) for x in obis.split('.')))
            return 4, b''
        fn = self.table.get((cls, obis, attr))
        if fn is None:
            if any(k[1] == obis for k in self.table):
                return 9 if all(k[0] != cls for k in self.table if k[1] == obis) else 4, b''
            return 4, b''  # object-undefined
        return 0, fn()


class MeterSim:
    def __init__(self, cfg: MeterConfig, log: Callable[[str], None] = print):
        self.cfg = cfg
        self.log = log
        self.rng = random.Random(cfg.seed)
        self.objects = Objects(self)
        self.last_client_ic = cfg.initial_client_ic
        self.server_ic = 0x00000100
        self.reset_link()

    # ------------------------------------------------------------------ link layer
    def reset_link(self):
        self.connected = False
        self.ns = 0
        self.nr = 0
        self.client_addr = b''
        self.server_addr = b''
        self.max_info_tx = 128
        self.max_info_rx = 128
        self.tx_segments: List[bytes] = []
        self.last_response: List[bytes] = []
        self.rx_segments = bytearray()
        self.reset_association()

    def reset_association(self):
        self.associated = False
        self.hls_pending = False
        self.client_id = 0
        self.ciphered = False
        self.sc = 0
        self.client_title: Optional[bytes] = None
        self.ctos = b''
        self.stoc = b''
        self.client_max_pdu = 0xFFFF
        self.block_data = b''
        self.block_number = 0
        self.block_invoke = 0

    def address_matches(self, dst: bytes) -> bool:
        try:
            upper, lower = decode_address(dst)
        except ValueError:
            return False
        if upper not in (self.cfg.logical_address, 0x7F, 0x3FFF):
            return False
        return lower is None or lower in (self.cfg.physical_address, 0x7F, 0x3FFF)

    def i_control(self) -> int:
        c = (self.nr << 5) | (self.ns << 1) | 0x10
        self.ns = (self.ns + 1) % 8
        return c

    def frame(self, control: int, info: bytes = b'', segmented: bool = False) -> bytes:
        raw = build_frame(self.client_addr, self.server_addr, control, info, segmented)
        if self.cfg.corrupt_rate and self.rng.random() < self.cfg.corrupt_rate:
            pos = self.rng.randrange(3, len(raw) - 1)
            raw = raw[:pos] + bytes([raw[pos] ^ 0x5A]) + raw[pos + 1:]
            self.log('  !! corrupted outgoing frame (error injection)')
        return raw

    def on_frame(self, raw: bytes) -> List[bytes]:
        f = parse_frame(raw)
        if not f.valid:
            self.log(f'  !! invalid frame ignored: {f.describe()}')
            return []
        if not self.address_matches(f.dst):
            self.log(f'  -- frame for another server ignored: dst={hexs(f.dst, "")}')
            return []
        if self.cfg.drop_rate and self.rng.random() < self.cfg.drop_rate:
            self.log(f'  !! frame dropped (error injection): {f.describe()}')
            return []
        kind = f.kind
        if kind == 'SNRM':
            self.reset_link()
            self.client_addr, self.server_addr = f.src, f.dst
            p = parse_hdlc_params(f.info)
            self.max_info_tx = min(p.get('max_info_rx', 128), self.cfg.max_info)
            self.max_info_rx = min(p.get('max_info_tx', 128), self.cfg.max_info)
            self.connected = True
            self.log(f'  link connected, client={decode_address(f.src)[0]} max_info tx={self.max_info_tx} '
                     f'rx={self.max_info_rx}')
            return [self.frame(0x73, build_hdlc_params(self.max_info_tx, self.max_info_rx))]
        if f.src != self.client_addr and self.connected:
            self.log('  -- frame from another client while connected, answered with DM')
            return [build_frame(f.src, f.dst, 0x1F)]
        if kind == 'DISC':
            was = self.connected
            self.reset_link()
            self.client_addr, self.server_addr = f.src, f.dst
            return [self.frame(0x73 if was else 0x1F)]
        if not self.connected:
            self.client_addr, self.server_addr = f.src, f.dst
            return [self.frame(0x1F)]  # DM
        if kind == 'RR':
            if f.nr == self.ns and self.tx_segments:
                seg = self.tx_segments.pop(0)
                out = [self.frame(self.i_control(), seg, segmented=bool(self.tx_segments))]
                self.last_response = out
                return out
            if f.nr == (self.ns - 1) % 8 and self.last_response:
                self.log('  -- RR repeats the previous N(R): retransmitting last frame')
                return self.last_response
            return [self.frame((self.nr << 5) | 0x11)]
        if f.is_i:
            if f.ns != self.nr:
                if f.ns == (self.nr - 1) % 8 and self.last_response:
                    self.log('  -- duplicate I-frame (client retry): retransmitting last response')
                    return self.last_response
                self.log(f'  !! I-frame N(S)={f.ns} expected {self.nr}: FRMR')
                return [self.frame(0x97)]
            self.nr = (self.nr + 1) % 8
            self.rx_segments += f.info
            if f.segmented:
                return [self.frame((self.nr << 5) | 0x11)]
            info = bytes(self.rx_segments)
            self.rx_segments = bytearray()
            if not info.startswith(LLC_REQUEST):
                self.log(f'  !! LLC header missing: {hexs(info[:3])}')
                return []
            apdu = info[3:]
            self.log(f'  >> {describe_apdu(apdu)}')
            resp = self.on_apdu(apdu)
            if resp is None:
                return []
            self.log(f'  << {describe_apdu(resp)}')
            data = LLC_RESPONSE + resp
            segs = [data[i:i + self.max_info_tx] for i in range(0, len(data), self.max_info_tx)]
            first = segs.pop(0)
            self.tx_segments = segs
            out = [self.frame(self.i_control(), first, segmented=bool(segs))]
            self.last_response = out
            return out
        self.log(f'  !! unsupported frame {f.describe()}')
        return []

    # ------------------------------------------------------------------ application layer
    def keys_ok(self) -> bool:
        return self.cfg.ek is not None and self.cfg.ak is not None

    def accept_ic(self, ic: int, what: str) -> bool:
        if ic <= self.last_client_ic and self.last_client_ic != 0:
            self.log(f'  !! {what}: client invocation counter {ic} not above {self.last_client_ic} (replay)')
            return False
        self.last_client_ic = ic
        return True

    def next_server_ic(self) -> int:
        self.server_ic += 1
        return self.server_ic

    def protect(self, plain: bytes) -> bytes:
        if not self.ciphered:
            return plain
        return cipher_apdu(CIPHER_TAG_FOR_PLAIN[plain[0]], self.sc, self.next_server_ic(), self.cfg.system_title,
                           self.cfg.ek, self.cfg.ak, plain)

    def unprotect(self, apdu: bytes) -> Optional[bytes]:
        if apdu[0] not in PLAIN_TAG_FOR_CIPHER:
            if self.ciphered:
                self.log('  !! plaintext request in a ciphered association')
                return None
            return apdu
        if not self.ciphered or not self.keys_ok():
            self.log('  !! ciphered request in a non-ciphered association')
            return None
        try:
            d = decipher_apdu(apdu, self.client_title, self.cfg.ek, self.cfg.ak)
        except CipherError as e:
            self.log(f'  !! decipher failed: {e}')
            return None
        if d.sc != self.sc:
            self.log(f'  !! security control {d.sc:02X} differs from the association ({self.sc:02X})')
            return None
        if d.tag_ok is False:
            self.log('  !! authentication tag mismatch')
            return None
        if not self.accept_ic(d.ic, 'request'):
            return None
        self.log(f'  >> deciphered (IC={d.ic}): {describe_apdu(d.plain)}')
        return d.plain

    @staticmethod
    def exception(state_error: int = 1, service_error: int = 2) -> bytes:
        return bytes([0xD8, state_error, service_error])

    def on_apdu(self, apdu: bytes) -> Optional[bytes]:
        tag = apdu[0]
        if tag == 0x60:
            return self.on_aarq(apdu)
        if tag == 0x62:
            self.reset_association()
            return bytes([0x63, 0x03, 0x80, 0x01, 0x00])
        if not self.associated and not self.hls_pending:
            return self.exception(1, 1)  # service-not-allowed
        plain = self.unprotect(apdu)
        if plain is None:
            # state-error service-not-allowed, service-error deciphering-error / operation-not-possible
            return self.exception(1, 5) if self.ciphered else self.exception(1, 1)
        if self.hls_pending:
            return self.on_hls_reply(plain)
        if plain[0] == 0xC0:
            return self.protect(self.on_get(plain))
        if plain[0] == 0xC3:
            return self.protect(bytes([0xC7, 0x01, plain[2], 0x0B, 0x00]))  # object-unavailable
        return self.exception(1, 2)

    def aare(self, result: int, diag: int, mech: int, user_info: bytes, stoc: bytes = b'') -> bytes:
        ctx = 3 if self.ciphered else 1
        body = bytes([0xA1, 0x09, 0x06, 0x07, 0x60, 0x85, 0x74, 0x05, 0x08, 0x01, ctx])
        body += bytes([0xA2, 0x03, 0x02, 0x01, result])
        body += bytes([0xA3, 0x05, 0xA1, 0x03, 0x02, 0x01, diag])
        if self.ciphered or mech == 5:
            body += bytes([0xA4, 0x0A, 0x04, 0x08]) + self.cfg.system_title
        if mech:
            body += bytes([0x88, 0x02, 0x07, 0x80, 0x89, 0x07, 0x60, 0x85, 0x74, 0x05, 0x08, 0x02, mech])
        if stoc:
            body += bytes([0xAA, len(stoc) + 2, 0x80, len(stoc)]) + stoc
        body += bytes([0xBE]) + ber_length(len(user_info) + 2) + bytes([0x04, len(user_info)]) + user_info
        return bytes([0x61]) + ber_length(len(body)) + body

    def on_aarq(self, apdu: bytes) -> bytes:
        self.reset_association()
        self.client_id = decode_address(self.client_addr)[0]
        length, hl = ber_decode_length(apdu, 1)
        el = dict(parse_ber_elements(apdu, 1 + hl, 1 + hl + length))
        ctx = el.get(0xA1, b'\0')[-1]
        mech = el[0x8B][-1] if 0x8B in el else 0
        auth_value = el[0xAC][2:] if 0xAC in el else b''
        if 0xA6 in el:
            self.client_title = el[0xA6][2:]
        user_info = el.get(0xBE, b'')[2:]
        self.ciphered = ctx == 3
        reject_ui = bytes([0x0E, 0x01, 0x00, 0x00])  # initiateError: other

        if ctx not in (1, 3) or (self.ciphered and (not self.keys_ok() or self.client_title is None)):
            self.log('  !! application context not supported (ciphering needs EK/AK and calling-AP-title)')
            self.ciphered = False
            return self.aare(1, 2, 0, reject_ui)
        if mech == 1 and auth_value != self.cfg.password:
            self.log(f'  !! LLS password mismatch: {auth_value!r}')
            return self.aare(1, 13, mech, reject_ui)
        if mech == 5 and (not self.keys_ok() or self.client_title is None or len(auth_value) < 8):
            return self.aare(1, 13, mech, reject_ui)
        if mech not in (0, 1, 5):
            return self.aare(1, 11, mech, reject_ui)
        if mech == 0 and self.client_id != PUBLIC_CLIENT:
            self.log('  !! management client without authentication rejected')
            return self.aare(1, 12, mech, reject_ui)

        initiate = user_info
        if user_info and user_info[0] == 0x21:
            try:
                d = decipher_apdu(user_info, self.client_title, self.cfg.ek, self.cfg.ak)
            except CipherError as e:
                self.log(f'  !! glo-initiate-request: {e}')
                return self.aare(1, 1, mech, reject_ui)
            if d.tag_ok is False or not self.accept_ic(d.ic, 'glo-initiate-request'):
                return self.aare(1, 1, mech, reject_ui)
            self.sc = d.sc
            initiate = d.plain
            self.log(f'  >> deciphered InitiateRequest SC={d.sc:02X} IC={d.ic}')
        elif self.ciphered:
            self.log('  !! ciphered context without glo-initiate-request')
            return self.aare(1, 1, mech, reject_ui)
        if not initiate or initiate[0] != 0x01:
            return self.aare(1, 1, mech, reject_ui)
        conf = int.from_bytes(initiate[-6:-2][1:], 'big')
        self.client_max_pdu = struct.unpack('>H', initiate[-2:])[0]
        negotiated = conf & self.cfg.conformance
        resp = bytes([0x08, 0x00, 0x06, 0x5F, 0x1F, 0x04, 0x00]) + negotiated.to_bytes(3, 'big') + \
            struct.pack('>HH', self.cfg.max_pdu, 0x0007)
        resp_ui = self.protect(resp) if self.ciphered else resp

        if mech == 5:
            self.ctos = auth_value
            self.stoc = os.urandom(16)
            self.hls_pending = True
            return self.aare(0, 14, mech, resp_ui, self.stoc)
        self.associated = True
        return self.aare(0, 0, mech, resp_ui)

    def on_hls_reply(self, plain: bytes) -> bytes:
        self.hls_pending = False
        fail = bytes([0xC7, 0x01, plain[2] if len(plain) > 2 else 0xC1, 0xFA, 0x00])
        if len(plain) < 32 or plain[0] != 0xC3 or plain[3:11] != bytes([0x00, 0x0F, 0, 0, 0x28, 0, 0, 0xFF]) \
                or plain[11] != 1 or plain[12] != 1 or plain[13:15] != b'\x09\x11':
            self.log('  !! reply_to_HLS_authentication expected')
            return self.protect(fail)
        f_stoc = plain[15:32]
        ic = struct.unpack('>I', f_stoc[1:5])[0]
        expected = hls_gmac(self.cfg.ek, self.cfg.ak, self.client_title, ic, self.stoc)
        if f_stoc != expected:
            self.log(f'  !! f(StoC) mismatch: got {hexs(f_stoc, "")} expected {hexs(expected, "")}')
            return self.protect(fail)
        if not self.ciphered and not self.accept_ic(ic, 'f(StoC)'):
            return self.protect(fail)
        self.associated = True
        f_ctos = hls_gmac(self.cfg.ek, self.cfg.ak, self.cfg.system_title, self.next_server_ic(), self.ctos)
        self.log('  HLS pass 3 ok, client authenticated')
        return self.protect(bytes([0xC7, 0x01, plain[2], 0x00, 0x01, 0x00, 0x09, 0x11]) + f_ctos)

    def on_get(self, req: bytes) -> bytes:
        kind, invoke = req[1], req[2]
        if kind == 2:
            block = struct.unpack('>I', req[3:7])[0]
            if not self.block_data or block != self.block_number:
                return bytes([0xC4, 0x02, invoke, 0x01]) + struct.pack('>I', block) + bytes([0x01, 19])
            return self.next_block(invoke)
        if kind != 1 or len(req) < 13:
            return bytes([0xC4, 0x01, invoke, 0x01, 250])
        cls = struct.unpack('>H', req[3:5])[0]
        obis = obis_to_str(req[5:11])
        attr = req[11]
        dar, data = self.objects.get(cls, obis, attr)
        if dar:
            return bytes([0xC4, 0x01, invoke, 0x01, dar])
        normal = bytes([0xC4, 0x01, invoke, 0x00]) + data
        limit = min(self.client_max_pdu, 0xFFFF) - (30 if self.ciphered else 0)
        if (self.cfg.block_size and len(data) > self.cfg.block_size) or len(normal) > limit:
            self.block_data = data
            self.block_number = 0
            return self.next_block(invoke)
        return normal

    def next_block(self, invoke: int) -> bytes:
        size = self.cfg.block_size or max(16, min(self.client_max_pdu, 1024) - 64)
        chunk, self.block_data = self.block_data[:size], self.block_data[size:]
        self.block_number += 1
        last = 0 if self.block_data else 1
        return bytes([0xC4, 0x02, invoke, last]) + struct.pack('>I', self.block_number) + b'\x00' + \
            ber_length(len(chunk)) + chunk


# ---------------------------------------------------------------------- transports
def serve_tcp(meter: MeterSim, host: str, port: int, log):
    srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    srv.bind((host, port))
    srv.listen(1)
    log(f'meter simulator listening on {host}:{port} (raw HDLC over TCP)')
    while True:
        conn, addr = srv.accept()
        log(f'connection from {addr[0]}:{addr[1]}')
        asm = HdlcStreamAssembler()
        meter.reset_link()
        with conn:
            while True:
                try:
                    data = conn.recv(4096)
                except OSError:
                    break
                if not data:
                    break
                for raw in asm.feed(data):
                    log(f'RX {hexs(raw)}')
                    for out in meter.on_frame(raw):
                        log(f'TX {hexs(out)}')
                        conn.sendall(out)
        log('connection closed')


def serve_serial(meter: MeterSim, port: str, baud: int, parity: str, log):
    try:
        import serial  # type: ignore
    except ImportError:
        sys.exit('pyserial missing: pip install pyserial')
    ser = serial.Serial(port, baud, bytesize=8, parity=parity, stopbits=1, timeout=0.05)
    log(f'meter simulator on {port} {baud} 8{parity}1')
    asm = HdlcStreamAssembler()
    while True:
        data = ser.read(4096)
        if not data:
            continue
        for raw in asm.feed(data):
            log(f'RX {hexs(raw)}')
            for out in meter.on_frame(raw):
                log(f'TX {hexs(out)}')
                ser.write(out)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest='transport', required=True)
    t = sub.add_parser('tcp')
    t.add_argument('--host', default='0.0.0.0')
    t.add_argument('--port', type=int, default=4061)
    s = sub.add_parser('serial')
    s.add_argument('--port', required=True)
    s.add_argument('--baud', type=int, default=9600)
    s.add_argument('--parity', default='N', choices=['N', 'E', 'O'])
    for p in (t, s):
        p.add_argument('--logical', type=int, default=1, help='server logical address (upper HDLC address)')
        p.add_argument('--physical', type=int, default=17, help='server physical address (lower HDLC address)')
        p.add_argument('--password', default='12345678', help='LLS password')
        p.add_argument('--ek', help='global unicast encryption key (hex)')
        p.add_argument('--ak', help='authentication key (hex)')
        p.add_argument('--system-title', default='5741474F00000001', help='server system title (hex, 8 bytes)')
        p.add_argument('--max-info', type=int, default=128, help='server HDLC max information field length')
        p.add_argument('--max-pdu', type=int, default=1024)
        p.add_argument('--block-size', type=int, default=0, help='force GET data blocks of this size')
        p.add_argument('--drop-rate', type=float, default=0.0)
        p.add_argument('--corrupt-rate', type=float, default=0.0)
        p.add_argument('--client-ic', type=int, default=0, help='last client invocation counter seen')
        p.add_argument('--seed', type=int)
        p.add_argument('--log', help='also write the log to this file')
    a = ap.parse_args(argv)

    logf = open(a.log, 'a', encoding='utf-8') if a.log else None

    def log(msg):
        line = f'{datetime.datetime.now().strftime("%H:%M:%S.%f")[:-3]} {msg}'
        print(line, flush=True)
        if logf:
            logf.write(line + '\n')
            logf.flush()

    cfg = MeterConfig(logical_address=a.logical, physical_address=a.physical, password=a.password.encode(),
                      ek=parse_hex(a.ek) if a.ek else None, ak=parse_hex(a.ak) if a.ak else None,
                      system_title=parse_hex(a.system_title), max_info=a.max_info, max_pdu=a.max_pdu,
                      block_size=a.block_size, drop_rate=a.drop_rate, corrupt_rate=a.corrupt_rate,
                      initial_client_ic=a.client_ic, seed=a.seed)
    meter = MeterSim(cfg, log)
    try:
        if a.transport == 'tcp':
            serve_tcp(meter, a.host, a.port, log)
        else:
            serve_serial(meter, a.port, a.baud, a.parity, log)
    except KeyboardInterrupt:
        pass


if __name__ == '__main__':
    main()
