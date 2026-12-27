# SPDX-License-Identifier: GPL-3.0-or-later
"""Show each bug on 2.03 W and that the new ROM fixes it.
Usage: python check_bugs.py [rom]    Run build.py first: this tests build/tikirom-new.rom"""
import random, sys
from pathlib import Path
from tikirom import load, checksum, crc
from emu import Tiki, cold_boot
from bootsim import Boot

ORIG = load(sys.argv[1] if len(sys.argv) > 1 else None)
BUILT = Path(__file__).resolve().parents[1] / "build" / "tikirom-new.rom"
if not BUILT.exists(): sys.exit("no build/tikirom-new.rom: run python tools/build.py first")
NEW = BUILT.read_bytes()
print(f"testing {BUILT.name}, CRC32 {crc(NEW):08x}")
fails = 0

def report(name, bug_seen, fixed):
    global fails
    ok = bug_seen and fixed; fails += not ok
    print(f"{'ok  ' if ok else 'FAIL'} {name}: bug on 2.03 W {'seen' if bug_seen else 'NOT SEEN'}, new ROM {'fixed' if fixed else 'NOT FIXED'}")

def spoil(rom, add):
    r = bytearray(rom); r[0x0EFF] = (r[0x0EFF] + add) & 0xFF; return bytes(r)

base = {}
for tag, rom in (("old", ORIG), ("new", NEW)):
    t, ok, text = cold_boot(rom); base[tag] = (t, ok, text, list(t.io))
same = base["old"][1] and base["new"][1] and base["old"][3] == base["new"][3]
same &= base["old"][2].count(b"2.03 W") == 1 and base["old"][2].replace(b"2.03 W", b"2.04ar") == base["new"][2]
fails += not same
print(f"{'ok  ' if same else 'FAIL'} normal boot: same I/O on both, and same text but for the version, 2.04ar")

def booted(tag):
    t = Tiki(ORIG if tag == "old" else NEW)
    t.ram[:] = base[tag][0].ram; t.sysreg = base[tag][0].sysreg; return t

def ram_msg(rom):
    return b"RAM FEIL: 08" in cold_boot(rom, fault=lambda a, x: x & ~8 if a == 0x5008 else x)[2]
report("RAM FEIL bits", not ram_msg(ORIG), ram_msg(NEW))

report("ROM FEIL, sum off by FF", b"ROM FEIL" not in cold_boot(spoil(ORIG, 0xFF), key=lambda n: 7)[2],
       b"ROM FEIL" in cold_boot(spoil(NEW, 0xFF), key=lambda n: 7)[2])

second = lambda n: 7 if n == 2 else 0x20      # wrong key first, then Ctrl-G
def gets_past(rom):
    t = Tiki(spoil(rom, 4)); n = [0]
    def hook(s):
        if s.m.pc == 0xF05D: n[0] += 1; s.m.a = second(n[0]); s.m.pc = 0xF066
    return t.until({0xF003}, 1_500_000, hook) is not None
report("ROM FEIL key prompt", not gets_past(ORIG), gets_past(NEW))

def keymap(tag):
    good = True
    for de in (0, 5, 287):
        t = booted(tag); old = t.ram[0xF067 + de]
        good &= t.call(0xF02D, a=0x41, de=de) and t.m.a == old and t.ram[0xF067 + de] == 0x41
    for de in (288, 289, 0xFFFF):
        t = booted(tag); before = bytes(t.ram[0xF000:0xFB00])
        good &= t.call(0xF02D, a=0x41, de=de) and t.m.a == 0 and bytes(t.ram[0xF000:0xFB00]) == before
    return good
report("key table entry F02D", not keymap("old"), keymap("new"))

def ports(tag):
    t = booted(tag); t.call(0xF4C2, 40); return [x[1] for x in t.io[:2]]
report("DART handler F4C2", ports("old") == [6, 4], ports("new") == [7, 5])

BOOT = bytes.fromhex("3180000e00cd1bf0") + bytes(504)       # starts as a TIKO boot sector does
def boots(tag, disks, **kw):
    b = Boot(base[tag][0], disks, **kw); return b, b.run()

def refuses(tag):
    return all(not boots(tag, {0: bytes([x]) * 512})[1] for x in (0xE5, 0x00, 0xFF))
report("empty boot sector is run", not refuses("old"), refuses("new"))

def inserts(tag, row):
    """Insert a line in a screen full of random dots. Does exactly the right part move?"""
    t = booted(tag)
    for c in (0x01, 0x10, row, 0): t.call(0xF060, 200_000, a=c)       # cursor off, go to the row
    old = t.gfx[:] = bytearray(random.Random(row).randbytes(32768))
    old = bytes(old); top, end = row * 1280, 25 * 1280                # 10 scan lines of 128 bytes per row
    return t.call(0xF060, 200_000, a=0x14) and bytes(t.gfx) == old[:top] + bytes(1280) + old[top:end - 1280] + old[end:]
ROWS = (0, 11, 22, 23)
report("insert line", not any(inserts("old", r) for r in ROWS), all(inserts("new", r) for r in ROWS))

def deletes(tag, row):
    """Delete a line in a screen full of random dots. Does exactly the right part move, and no RAM change?"""
    t = booted(tag)
    for c in (0x01, 0x10, row, 0): t.call(0xF060, 200_000, a=c)
    old = t.gfx[:] = bytearray(random.Random(row).randbytes(32768)); ram = bytes(t.ram[:0xE000])
    old = bytes(old); top, end = row * 1280, 25 * 1280
    return (t.call(0xF060, 200_000, a=0x1E) and bytes(t.ram[:0xE000]) == ram
            and bytes(t.gfx) == old[:top] + old[top + 1280:end] + bytes(1280) + old[end:])
report("delete line on the last row", not deletes("old", 24), deletes("new", 24))

def check(name, ok):
    global fails
    fails += not ok; print(f"{'ok  ' if ok else 'FAIL'} {name}")

same = True
for result in (0, 0xFF):                      # FF: an error text is on the screen
    for disks in ({0: BOOT}, {4: BOOT}, {0: BOOT[:128]}):
        (a, x), (b, y) = (boots(tag, disks, result=result) for tag in ("old", "new"))
        same &= x and y and a.state() == b.state() and a.text == b.text and a.tries == b.tries
check("insert line on the last row: same on both, and right", inserts("old", 24) and inserts("new", 24))
check("delete line on other rows: right on both", all(deletes(tag, r) for tag in ("old", "new") for r in (0, 11, 23)))
check("good boot sector: same tries, text, registers and memory on both", same)
check("one different byte, at any of the 128 places, is enough to boot",
      all(boots("new", {0: bytes([0xE5]) * i + b"\0" + bytes([0xE5]) * (511 - i)})[1] for i in range(128)))
b, ran = boots("new", {0: bytes([0xE5]) * 512, 4: BOOT})
check("data disk in A: boots from the hard disk", ran and b.reads == [0, 4])

def asks(tag, first):                         # wrong disk or none, two keys typed ahead, then a good disk
    def put_in(b): b.disks[0] = BOOT; b.keys.append(0x20)
    b, ran = boots(tag, first, keys=(1, 2), on_prompt=put_in)
    return ran, b.tries, bytes(b.text), b.taken, b.state()
none = asks("old", {})
check("no disk, then a good one: same on both", none[0] and none[3] == [1, 2, 0x20] and none == asks("new", {}))
check("data disk, then a good one: same as with no disk", asks("new", {0: bytes([0xE5]) * 512}) == none)

fails += checksum(NEW) != 0
print("checksum", f"{checksum(NEW):02x}")
sys.exit(1 if fails else 0)
