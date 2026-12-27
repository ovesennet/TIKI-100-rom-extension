# SPDX-License-Identifier: GPL-3.0-or-later
"""Compare the faster fill routine with 2.03 W: every fill must leave the same graphics,
memory, registers and I/O, and every control code the same screen.
Usage: python check_fill.py    Run build.py first: this tests build/tikirom-new.rom"""
import random, sys
from pathlib import Path
from tikirom import load
from emu import Tiki, cold_boot

NEW = (Path(__file__).resolve().parents[1] / "build" / "tikirom-new.rom").read_bytes()
rnd, fails = random.Random(1), 0
RET = 0x1234

def check(name, ok):
    global fails
    fails += not ok; print(f"{'ok  ' if ok else 'FAIL'} {name}")

def start(rom):
    t = cold_boot(rom)[0]; t.m.set_breakpoint(RET); return t

def call(t, addr, sp=0xEFFC, **regs):
    """Call addr. Returns T-states, without wait states."""
    m = t.m
    for k, v in regs.items(): setattr(m, k, v)
    m.sp = sp; t.ram[sp], t.ram[sp + 1] = RET & 0xFF, RET >> 8
    m.pc = addr; t.io.clear(); total = 0
    for _ in range(100):
        m.ticks_to_stop = 1_000_000; m.run(); total += 1_000_000 - m.ticks_to_stop
        if m.pc == RET: return total
    sys.exit(f"{addr:04X} did not return")

old, new = start(load()), start(NEW)
def regs(t): m = t.m; return m.a, m.bc, m.de, m.hl, m.ix, m.iy, m.sp, m.f & 0x41       # Z and C
def compare(addr, ram=True, **kw):
    ticks = [call(t, addr, **kw) for t in (old, new)]
    same = old.gfx == new.gfx and old.io == new.io and old.sysreg == new.sysreg
    return ticks, same, regs(old) == regs(new)

# ---- v_gfxfill, F045: first the corners, then at random
cases = [(line, col, n) for line in (0, 1, 127, 128, 255) for col in (0, 1, 2, 63, 126, 127) for n in (0, 1, 2, 3, 7, 8, 9, 64, 127, 128, 129, 255)]
cases += [(rnd.randrange(256), rnd.randrange(128), rnd.randrange(256)) for _ in range(6000)]
bad, odd, slower = [], set(), 0
kept = [bytes(t.ram[:0xEF00]) + bytes(t.ram[0xF000:]) for t in (old, new)]      # all but the test's stack
for i, (line, col, n) in enumerate(cases):
    if i % 500 == 0: old.gfx[:] = rnd.randbytes(32768); new.gfx[:] = old.gfx
    hl = line * 128 + col + rnd.choice((0, 0x8000)); a = rnd.randrange(256); count = min(n, 128 - col)
    before = bytes(new.gfx[:]) if i % 20 == 0 else None
    (x, y), same, reg = compare(0xF045, a=a, b=n, c=0x5A, de=0x1357, hl=hl)
    if before is not None:
        g = line * 128 + col; same &= bytes(new.gfx) == before[:g] + bytes([a]) * count + before[g + count:]
    if not same: bad.append((line, col, n))
    if not reg: odd.add(count)
    if new.m.hl != line * 128 + col + count: bad.append(("hl", line, col, n))
    slower = max(slower, y - x)
check(f"fill: same graphics, I/O and end address in {len(cases)} cases", not bad)
if bad: print(bad[:10])
check(f"fill: all registers the same for 2 bytes or more (different for {sorted(odd)})", odd <= {0, 1})
print(f"     at most {slower} T-states slower, for a short fill")
check("fill: no RAM changed", kept == [bytes(t.ram[:0xEF00]) + bytes(t.ram[0xF000:]) for t in (old, new)])

# ---- every control code, and the console reset, on a screen of random dots
def out(code):
    for t in (old, new): t.ram[0xE412] = 0        # con_out_count, as after a key read: no pause in the output
    return compare(0xF00C, c=code, a=code)
def workspace(t): return bytes(t.ram[0xE00D:0xE012] + t.ram[0xE015:0xE023] + t.ram[0xE043:0xE047] + t.ram[0xE400:0xE413])
for ch in b"Hei": out(ch)
times, bad = {}, []
for code in list(range(0x20)) + [0x41]:
    for row, column in ((0, 0), (0, 40), (11, 7), (23, 84), (24, 0), (24, 84)):
        if code == 0x1E and row == 24: continue                    # bug 8: 2.03 W crashes
        for c in (0x0F, 0x10, row, column): out(c)
        old.gfx[:] = rnd.randbytes(32768); new.gfx[:] = old.gfx
        t, same, reg = out(code)
        if code in (0x10, 0x11): out(0); out(0)
        if not (same and reg) or workspace(old) != workspace(new): bad.append((code, row, column, same, reg))
        times.setdefault(code, []).append(t)
# insert line is not compared: fix 7 changes its picture
check("control codes 00-1F and a letter: same graphics, I/O, registers and variables", not [b for b in bad if b[0] != 0x14])
if [b for b in bad if b[0] != 0x14]: print(bad[:10])
for t in (old, new): t.ram[0xE045] = 0           # con_y: the reset clears from the cursor line
t, same, reg = compare(0xF03C); times["reset"] = [t]
check("console reset: same graphics, I/O and registers", same and reg)

print("\nT-states at 4 MHz without wait states:   2.03 W        new")
for name, code, i in (("clear screen (19)", 0x19, 0), ("clear to end of screen (1A), row 11", 0x1A, 2), ("clear line (04)", 4, 0),
                      ("scroll up (0C)", 0x0C, 0), ("insert line (14), row 0", 0x14, 0), ("delete line (1E), row 0", 0x1E, 0), ("console reset", "reset", 0)):
    x, y = times[code][i]; print(f"  {name:37} {x / 4000:7.1f} ms {y / 4000:7.1f} ms   {x / y:.2f} times as fast")
sys.exit(1 if fails else 0)
