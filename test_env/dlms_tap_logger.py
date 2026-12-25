#!/usr/bin/env python3
"""Capture and analyse the DLMS debug tap of the PLC (src/fbDlmsDebugTap.st).

The PLC is the TCP server (default port 10000) and mirrors every byte sent to / received from the serial port,
optionally the plaintext APDUs and the client's state machine events. Record stream format (big-endian):
    A5 | type ('T' serial Tx, 'R' serial Rx, 't' APDU Tx, 'r' APDU Rx, 'E' event, 'I' info) | PLC ms u32 | len u16 | payload

Commands:
  capture  connect to the PLC, print decoded traffic live and store it (.tap raw stream + .jsonl with host time)
  analyze  decode a stored capture: HDLC/APDU listing, deciphering, timing, retries, errors, CSV export

Examples:
  python dlms_tap_logger.py capture --host 192.168.1.17
  python dlms_tap_logger.py capture --host 192.168.1.17 --ek 000102030405060708090A0B0C0D0E0F --ak D0D1D2D3D4D5D6D7D8D9DADBDCDDDEDF
  python dlms_tap_logger.py analyze logs/dlms_20250101_120000.jsonl --ek ... --ak ... --csv frames.csv --listing
"""
from __future__ import annotations

import argparse
import base64
import csv
import datetime
import json
import os
import socket
import statistics
import sys
import time
from collections import Counter, defaultdict
from dataclasses import dataclass, field
from typing import Dict, Iterable, List, Optional

from dlms_codec import (CIPHERED_TAGS, DATA_ACCESS_RESULT, LLC_REQUEST, LLC_RESPONSE, CipherError, HdlcFrame,
                        HdlcStreamAssembler, TapRecord, TapStreamParser, decipher_apdu, decode_address, describe_apdu,
                        hexs, obis_to_str, parse_ber_elements, parse_frame, parse_hdlc_params, parse_hex,
                        ber_decode_length)


# ---------------------------------------------------------------------------------------------
# Decoder shared by live view and analysis
# ---------------------------------------------------------------------------------------------
@dataclass
class FrameEvent:
    plc_ms: int
    host_time: Optional[float]
    direction: str          # 'TX' (PLC -> meter) or 'RX' (meter -> PLC)
    frame: HdlcFrame
    apdu: Optional[bytes] = None
    apdu_text: str = ''
    plain_text: str = ''
    note: str = ''


class TrafficDecoder:
    def __init__(self, ek: Optional[bytes] = None, ak: Optional[bytes] = None,
                 client_title: Optional[bytes] = None, server_title: Optional[bytes] = None):
        self.ek, self.ak = ek, ak
        self.client_title, self.server_title = client_title, server_title
        self.asm = {'TX': HdlcStreamAssembler(), 'RX': HdlcStreamAssembler()}
        self.rx_segments = bytearray()
        self.tx_segments = bytearray()
        self._inner: Optional[bytes] = None
        self.last_decipher_error = ''

    def feed(self, rec: TapRecord) -> List[FrameEvent]:
        direction = 'TX' if rec.rtype == 'SERIAL_TX' else 'RX'
        out = []
        for raw in self.asm[direction].feed(rec.payload):
            ev = FrameEvent(rec.plc_ms, rec.host_time, direction, parse_frame(raw))
            self._decode_info(ev)
            out.append(ev)
        return out

    def _decode_info(self, ev: FrameEvent):
        f = ev.frame
        if not f.valid:
            return
        if f.kind in ('SNRM', 'UA') and f.info:
            ev.apdu_text = f'HDLC parameters {parse_hdlc_params(f.info)}'
            return
        if not f.is_i:
            return
        seg = self.tx_segments if ev.direction == 'TX' else self.rx_segments
        seg += f.info
        if f.segmented:
            ev.note = f'segment ({len(seg)} bytes so far)'
            return
        info = bytes(seg)
        seg.clear()
        llc = LLC_REQUEST if ev.direction == 'TX' else LLC_RESPONSE
        if not info.startswith(llc):
            ev.note = f'LLC header {hexs(info[:3])} unexpected'
            return
        apdu = info[3:]
        ev.apdu = apdu
        ev.apdu_text = describe_apdu(apdu)
        self._learn_titles(apdu)
        plain = self._decipher(apdu, ev.direction)
        if plain is not None:
            ev.plain_text = describe_apdu(plain)
        elif self.last_decipher_error:
            ev.note = self.last_decipher_error

    def _learn_titles(self, apdu: bytes):
        try:
            if apdu[0] in (0x60, 0x61):
                length, hl = ber_decode_length(apdu, 1)
                for t, v in parse_ber_elements(apdu, 1 + hl, 1 + hl + length):
                    if t == 0xA6 and len(v) == 10:
                        self.client_title = v[2:]
                    elif t == 0xA4 and len(v) == 10:
                        self.server_title = v[2:]
                    elif t == 0xBE and len(v) > 2:
                        ui = v[2:]
                        if ui[0] in CIPHERED_TAGS:
                            self._inner = ui
            elif apdu[0] == 0xDB and len(apdu) > 10:
                self.server_title = apdu[2:10]
        except (ValueError, IndexError):
            pass

    def _decipher(self, apdu: bytes, direction: str) -> Optional[bytes]:
        self.last_decipher_error = ''
        target = apdu
        if apdu[0] in (0x60, 0x61):
            target, self._inner = self._inner, None
            if target is None:
                return None
        if target[0] not in CIPHERED_TAGS or self.ek is None or self.ak is None:
            return None
        title = self.client_title if direction == 'TX' else self.server_title
        if title is None and target[0] != 0xDB:
            self.last_decipher_error = 'system title unknown (AARQ/AARE not captured, use --client/--server-title)'
            return None
        try:
            d = decipher_apdu(target, title, self.ek, self.ak)
        except (CipherError, ValueError, IndexError) as e:
            self.last_decipher_error = f'decipher failed: {e}'
            return None
        if d.tag_ok is False:
            self.last_decipher_error = 'authentication tag mismatch (wrong AK/EK or system title)'
            return None
        return d.plain


def format_event(ev: FrameEvent, t0: Optional[int] = None) -> str:
    ts = ev.plc_ms - t0 if t0 is not None else ev.plc_ms
    arrow = 'PLC->MTR' if ev.direction == 'TX' else 'MTR->PLC'
    line = f'{ts:>10} ms {arrow} {ev.frame.describe()}'
    if ev.apdu_text:
        line += f'\n{"":>14}{ev.apdu_text}'
    if ev.plain_text:
        line += f'\n{"":>14}deciphered: {ev.plain_text}'
    if ev.note:
        line += f'\n{"":>14}{ev.note}'
    return line


# ---------------------------------------------------------------------------------------------
# Capture
# ---------------------------------------------------------------------------------------------
def cmd_capture(a):
    os.makedirs(a.out_dir, exist_ok=True)
    stamp = datetime.datetime.now().strftime('%Y%m%d_%H%M%S')
    base = os.path.join(a.out_dir, f'dlms_{stamp}')
    tap_file = open(base + '.tap', 'ab')
    jsonl = open(base + '.jsonl', 'a', encoding='utf-8')
    print(f'writing {base}.tap and {base}.jsonl (Ctrl+C to stop)')
    dec = TrafficDecoder(parse_hex(a.ek) if a.ek else None, parse_hex(a.ak) if a.ak else None)
    t0 = None
    records = 0
    try:
        while True:
            try:
                sock = socket.create_connection((a.host, a.port), timeout=5)
            except OSError as e:
                print(f'connect to {a.host}:{a.port} failed: {e} - retry in 2 s')
                time.sleep(2)
                continue
            print(f'connected to {a.host}:{a.port}')
            sock.settimeout(1.0)
            parser = TapStreamParser()
            try:
                while True:
                    try:
                        data = sock.recv(65536)
                    except socket.timeout:
                        continue
                    if not data:
                        print('connection closed by the PLC')
                        break
                    now = time.time()
                    tap_file.write(data)
                    tap_file.flush()
                    for rec in parser.feed(data):
                        rec.host_time = now
                        records += 1
                        jsonl.write(json.dumps({'host_time': now, 'type': rec.rtype, 'plc_ms': rec.plc_ms,
                                                'data': rec.payload.hex()}) + '\n')
                        if t0 is None:
                            t0 = rec.plc_ms
                        if a.quiet:
                            continue
                        if rec.rtype in ('SERIAL_TX', 'SERIAL_RX'):
                            for ev in dec.feed(rec):
                                print(format_event(ev, t0))
                        elif rec.rtype in ('APDU_TX', 'APDU_RX'):
                            print(f'{rec.plc_ms - t0:>10} ms {"APDU-TX " if rec.rtype == "APDU_TX" else "APDU-RX "}'
                                  f'(plaintext from PLC) {describe_apdu(rec.payload)}')
                        else:
                            print(f'{rec.plc_ms - t0:>10} ms {rec.rtype:<8} {rec.text}')
                    jsonl.flush()
            except OSError as e:
                print(f'connection error: {e}')
            finally:
                sock.close()
            if not a.reconnect:
                break
            time.sleep(1)
    except KeyboardInterrupt:
        pass
    finally:
        tap_file.close()
        jsonl.close()
        print(f'{records} records stored in {base}.jsonl')


# ---------------------------------------------------------------------------------------------
# Analysis
# ---------------------------------------------------------------------------------------------
def load_records(path: str) -> List[TapRecord]:
    recs = []
    if path.endswith('.jsonl'):
        with open(path, encoding='utf-8') as f:
            for line in f:
                line = line.strip()
                if not line:
                    continue
                o = json.loads(line)
                recs.append(TapRecord(o['type'], o['plc_ms'], bytes.fromhex(o['data']), o.get('host_time')))
    else:
        parser = TapStreamParser()
        with open(path, 'rb') as f:
            recs = list(parser.feed(f.read()))
    return recs


@dataclass
class Stats:
    frames: Counter = field(default_factory=Counter)
    errors: List[str] = field(default_factory=list)
    latencies: List[int] = field(default_factory=list)
    retries: int = 0
    timeouts: int = 0
    sessions: List[dict] = field(default_factory=list)
    reads: Dict[str, Counter] = field(default_factory=lambda: defaultdict(Counter))
    last_values: Dict[str, str] = field(default_factory=dict)
    events: Counter = field(default_factory=Counter)


def analyze(records: List[TapRecord], dec: TrafficDecoder, listing: bool, csv_path: Optional[str]):
    st = Stats()
    rows = []
    t0 = records[0].plc_ms if records else 0
    pending_tx: Optional[FrameEvent] = None
    last_tx_raw: Optional[bytes] = None
    session: Optional[dict] = None
    pending_get: Optional[str] = None

    def close_session(reason, ms):
        nonlocal session
        if session:
            session['end'] = ms
            session['reason'] = reason
            st.sessions.append(session)
            session = None

    for rec in records:
        if rec.rtype in ('EVENT', 'INFO'):
            st.events[rec.rtype] += 1
            low = rec.text.lower()
            if any(w in low for w in ('error', 'fail', 'timeout', 'reject', 'invalid', 'mismatch', 'overflow')):
                st.errors.append(f'{rec.plc_ms - t0:>10} ms PLC {rec.rtype}: {rec.text}')
            if listing:
                print(f'{rec.plc_ms - t0:>10} ms {rec.rtype:<8} {rec.text}')
            continue
        if rec.rtype in ('APDU_TX', 'APDU_RX'):
            if listing:
                print(f'{rec.plc_ms - t0:>10} ms {rec.rtype:<8} {describe_apdu(rec.payload)}')
            continue
        for ev in dec.feed(rec):
            f = ev.frame
            st.frames[f'{ev.direction} {f.kind}'] += 1
            if not f.valid:
                st.errors.append(f'{ev.plc_ms - t0:>10} ms {ev.direction} invalid frame: {f.describe()} {hexs(f.raw)}')
            if ev.direction == 'TX':
                if pending_tx is not None:
                    st.timeouts += 1
                    if f.raw == last_tx_raw:
                        st.retries += 1
                        ev.note = (ev.note + ' ' if ev.note else '') + 'RETRY (no answer to the previous frame)'
                    else:
                        ev.note = (ev.note + ' ' if ev.note else '') + 'previous frame unanswered'
                pending_tx = ev
                last_tx_raw = f.raw
                if f.kind == 'SNRM':
                    close_session('new SNRM', ev.plc_ms)
                    session = {'start': ev.plc_ms, 'client': decode_address(f.src)[0] if f.src else None,
                               'auth': '', 'result': '', 'reads': 0, 'errors': 0}
                if ev.apdu and ev.apdu[0] == 0x60 and session is not None:
                    session['auth'] = ev.apdu_text
                text = ev.plain_text or ev.apdu_text
                if 'Get-Request-Normal' in text and 'class=' in text:
                    pending_get = 'class=' + text.split('class=', 1)[1].strip()
            else:
                if pending_tx is not None:
                    st.latencies.append(ev.plc_ms - pending_tx.plc_ms)
                    pending_tx = None
                if f.kind == 'UA' and session is not None and session.get('disc'):
                    close_session('DISC', ev.plc_ms)
                if f.kind == 'DM':
                    st.errors.append(f'{ev.plc_ms - t0:>10} ms meter answered DM (disconnected mode)')
                    close_session('DM', ev.plc_ms)
                if f.kind == 'FRMR':
                    st.errors.append(f'{ev.plc_ms - t0:>10} ms meter answered FRMR (frame reject)')
                text = ev.plain_text or ev.apdu_text
                if ev.apdu is not None and ev.apdu[0] == 0x61:
                    if session is not None:
                        session['result'] = ev.apdu_text
                    if 'result=0' not in ev.apdu_text:
                        st.errors.append(f'{ev.plc_ms - t0:>10} ms association rejected: {ev.apdu_text}')
            if ev.apdu is not None and dec.ek and not ev.plain_text and dec.last_decipher_error:
                st.errors.append(f'{ev.plc_ms - t0:>10} ms {ev.direction} {ev.apdu_text}: {dec.last_decipher_error}')
            if ev.direction == 'RX':
                if 'ExceptionResponse' in text:
                    st.errors.append(f'{ev.plc_ms - t0:>10} ms {text}')
                if 'Get-Response' in text and pending_get:
                    key = pending_get
                    if 'DAR=' in text:
                        dar = text.split('DAR=', 1)[1].split()[0]
                        st.reads[key][dar] += 1
                        if session:
                            session['errors'] += 1
                    elif 'WithDatablock' in text and 'last=0' in text:
                        pass
                    else:
                        st.reads[key]['ok'] += 1
                        if 'data=' in text:
                            st.last_values[key] = text.split('data=', 1)[1][:80]
                        if session:
                            session['reads'] += 1
                    if 'last=0' not in text:
                        pending_get = None
            if ev.direction == 'TX' and f.kind == 'DISC' and session is not None:
                session['disc'] = True
            rows.append({'plc_ms': ev.plc_ms, 'rel_ms': ev.plc_ms - t0, 'host_time': ev.host_time or '',
                         'dir': ev.direction, 'frame': f.describe(), 'apdu': ev.apdu_text, 'plain': ev.plain_text,
                         'note': ev.note, 'raw': hexs(f.raw, '')})
            if listing:
                print(format_event(ev, t0))
    close_session('end of capture', records[-1].plc_ms if records else 0)

    print('\n=== summary ===')
    if records:
        print(f'records: {len(records)}, PLC time span: {(records[-1].plc_ms - t0) / 1000:.1f} s')
    for k, v in sorted(st.frames.items()):
        print(f'  {k:<12} {v}')
    garbage = sum(a.garbage for a in dec.asm.values())
    print(f'bytes outside frames: {garbage}')
    if st.latencies:
        print(f'response latency (Tx record -> first Rx frame, PLC ms, task cycle resolution): '
              f'min {min(st.latencies)} / median {statistics.median(st.latencies):.0f} / max {max(st.latencies)} ms '
              f'(n={len(st.latencies)})')
    print(f'unanswered frames: {st.timeouts}, identical retransmissions: {st.retries}')
    print(f'sessions: {len(st.sessions)}')
    for s in st.sessions[-10:]:
        print(f'  {(s["start"] - t0):>10} ms client={s["client"]} duration={s["end"] - s["start"]} ms '
              f'reads={s["reads"]} errors={s["errors"]} end={s["reason"]}')
    if st.reads:
        print('reads:')
        for key, c in sorted(st.reads.items()):
            print(f'  {key:<55} {dict(c)}  last={st.last_values.get(key, "-")}')
    if st.errors:
        print(f'errors / warnings ({len(st.errors)}):')
        for e in st.errors[:200]:
            print('  ' + e)
    if csv_path:
        with open(csv_path, 'w', newline='', encoding='utf-8') as f:
            w = csv.DictWriter(f, fieldnames=list(rows[0].keys()) if rows else ['plc_ms'])
            w.writeheader()
            w.writerows(rows)
        print(f'CSV written: {csv_path}')
    return st


def cmd_analyze(a):
    records = load_records(a.file)
    dec = TrafficDecoder(parse_hex(a.ek) if a.ek else None, parse_hex(a.ak) if a.ak else None,
                         parse_hex(a.client_title) if a.client_title else None,
                         parse_hex(a.server_title) if a.server_title else None)
    analyze(records, dec, a.listing, a.csv)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest='cmd', required=True)
    c = sub.add_parser('capture', help='connect to the PLC debug tap and log')
    c.add_argument('--host', required=True, help='PLC IP address')
    c.add_argument('--port', type=int, default=10000)
    c.add_argument('--out-dir', default='logs')
    c.add_argument('--quiet', action='store_true', help='do not print decoded traffic')
    c.add_argument('--no-reconnect', dest='reconnect', action='store_false')
    an = sub.add_parser('analyze', help='analyse a stored capture (.jsonl or .tap)')
    an.add_argument('file')
    an.add_argument('--listing', action='store_true', help='print every decoded frame')
    an.add_argument('--csv', help='export frames to CSV')
    an.add_argument('--client-title', help='client system title (hex) if the AARQ is not in the capture')
    an.add_argument('--server-title', help='server system title (hex) if the AARE is not in the capture')
    for p in (c, an):
        p.add_argument('--ek', help='global unicast encryption key (hex) to decipher')
        p.add_argument('--ak', help='authentication key (hex)')
    a = ap.parse_args(argv)
    if a.cmd == 'capture':
        cmd_capture(a)
    else:
        cmd_analyze(a)


if __name__ == '__main__':
    main()
