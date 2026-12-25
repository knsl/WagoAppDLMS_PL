# DLMS test environment

Python 3.8+ tools for the CODESYS DLMS client in [`../src`](../src). They let you capture and analyse the PLC
debug tap, simulate a meter, and check the protocol code.

| File | Purpose |
|---|---|
| `dlms_tap_logger.py` | Connects to the PLC debug tap (PLC = TCP server), logs serial Rx/Tx and analyses captures offline |
| `dlms_meter_sim.py` | DLMS/COSEM meter simulator (HDLC, LLS, HLS-GMAC, security suite 0, block transfer) over TCP or serial |
| `dlms_codec.py` | Shared HDLC / APDU / AES-GCM codec used by the tools |
| `selftest.py` | Self-test: Green Book test vectors, a reference client against the simulator, and the logger |

Dependencies:
- `pip install cryptography` is required to decipher ciphered traffic and to run the HLS/ciphering simulation.
- `pip install pyserial` is needed only for `dlms_meter_sim.py serial`.

## 1. Capture traffic from the PLC

`fbDlmsSerialClient` (see `prgDlmsExample`) opens the debug tap on TCP port `wDebugTapPort` (default 10000)
when `xDebugTapEnable = TRUE`. Only one tap client can be connected at a time. Without a connected client, records are discarded.

```powershell
python dlms_tap_logger.py capture --host 192.168.1.17                 # Ctrl+C to stop, reconnects automatically
python dlms_tap_logger.py capture --host 192.168.1.17 --port 10000 --out-dir logs --quiet
```

Each capture writes two files to `--out-dir`:
- `dlms_<timestamp>.tap`: the raw tap stream;
- `dlms_<timestamp>.jsonl`: one JSON record per line (`host_time`, record `type`, `plc_ms`, payload `data` in hex).

The console shows the decoded frames live.

To see plaintext APDUs from a ciphered session without giving the keys to the PC, set
`xDebugTapPlaintext := TRUE` on the PLC. Use it for debugging only: it exposes the plaintext in the tap stream.

## 2. Analyse a capture

```powershell
python dlms_tap_logger.py analyze logs\dlms_20250101_120000.jsonl
python dlms_tap_logger.py analyze logs\dlms_20250101_120000.tap --listing --csv frames.csv `
    --ek 000102030405060708090A0B0C0D0E0F --ak D0D1D2D3D4D5D6D7D8D9DADBDCDDDEDF
```

`analyze` prints:
- frame counters by type, and bytes found outside frames;
- response latency (min / median / max);
- unanswered frames and identical retransmissions;
- sessions with their duration, reads, errors and end reason;
- results per object;
- errors and warnings, such as an AARE rejection with its diagnostic, decipher failures and FCS errors.

Options:
- `--listing` prints every decoded frame.
- `--ek` / `--ak` decipher `glo-*` APDUs.
- The system titles are taken from the AARQ/AARE. If those are not in the capture, give them with `--client-title` and `--server-title`.

## 3. Meter simulator

Over TCP, for a PC client or a serial-to-TCP gateway:

```powershell
python dlms_meter_sim.py tcp --port 4061 --password 12345678 `
    --ek 000102030405060708090A0B0C0D0E0F --ak D0D1D2D3D4D5D6D7D8D9DADBDCDDDEDF
```

On a serial port, connected to the PLC's RS-485/RS-232 through a USB adapter:

```powershell
python dlms_meter_sim.py serial --port COM5 --baud 9600 --parity N
```

Useful options:

| Option | Effect |
|---|---|
| `--max-info N` | Small server HDLC frames, which forces Rx segmentation in the client |
| `--block-size N` | GET data-block transfer |
| `--drop-rate` / `--corrupt-rate` | Lost or corrupted frames, to test the retransmission logic |
| `--client-ic N` | Replay protection for the invocation counter |
| `--logical` / `--physical` | Server HDLC address; the default is 1 / 17 |
| `--log` | Also writes the log to a file |

The simulator provides these objects:

| Object | Contents |
|---|---|
| `1.0.1.8.0.255`, `1.0.2.8.0.255`, `1.0.32.7.0.255` | Register class 3, with scaler_unit |
| `1.0.31.7.0.255` | Register class 3, float32 value 5.25 |
| `0.0.1.0.0.255` | Clock |
| `0.0.96.1.0.255` | Serial number |
| `0.0.42.0.0.255` | Logical device name |
| `0.0.43.1.0.255` | Invocation counter, readable by public client 16 |
| `0.0.96.99.0.255` | 300-byte octet string, for testing block transfer |

## 4. Self-test

```powershell
python selftest.py
```

The self-test runs the following without a PLC and exits with code 0 when every check passes:
- the HDLC/CRC, AES-128 and GCM test vectors from the Green Book;
- the association variants: LLS, HLS-GMAC, authenticated encryption and wrong password;
- segmentation, block transfer and error paths;
- the logger decoder.

## Tap record format

All integers in a record are big-endian. A capture is a sequence of these records:

```
A5 | type (1) | PLC time in ms, u32 (4) | payload length, u16 (2) | payload
```

| Type | Meaning |
|---|---|
| `T` | Bytes written to the serial port (PLC -> meter) |
| `R` | Bytes read from the serial port (meter -> PLC) |
| `t` / `r` | Plaintext APDU before ciphering / after deciphering. Sent only when `xDebugTapPlaintext = TRUE`. |
| `E` | Text event from the client state machine. The same text appears in `sLastEvent` and `sErrorText`. |
| `I` | Information text sent once when a tap client connects |
