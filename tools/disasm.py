# SPDX-License-Identifier: GPL-3.0-or-later
"""Linear disassembly with run-time addresses.   pip install z80dis
Usage: python disasm.py [rom] > listing.txt
Data (key tables, text after CALL F2D6, init tables, font) is disassembled as code."""
import sys
from z80dis import z80
from tikirom import load, BLOCKS

rom = load(sys.argv[1] if len(sys.argv) > 1 else None)
for start, end, org, what in BLOCKS:
    print(f"\n; ===== ROM {start:04X}-{end-1:04X}, runs at {org:04X}: {what}")
    p = start
    while p < end:
        pc = org + p - start
        try:
            d = z80.decode((rom[p:p+5] + bytes(5))[:5], pc)
            n, s = max(d.len, 1), z80.disasm(d)
        except Exception:
            n, s = 1, f"DB {rom[p]:02X}h"
        raw = rom[p:p+n]
        txt = "".join(chr(c) if 32 <= c < 127 else "." for c in raw)
        print(f"{p:04X}  {pc:04X}  {raw.hex():<10} {s:<28} ; {txt}")
        p += n
