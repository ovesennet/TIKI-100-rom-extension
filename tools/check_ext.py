# SPDX-License-Identifier: GPL-3.0-or-later
"""Test the extension ROM for socket U9 in a small emulator, with both monitor ROMs.
Usage: python check_ext.py    Run build.py first. Takes about 40 seconds.

1. A normal start: the extension prints its line, and nothing else changes.
2. Boot choice: A, B or H held at start-up, with stand-ins for the monitor's disk routines.
3. The machine code monitor: typed commands and programs, with stand-ins for the console.
4. The test menu: the keyboard test with every key, and with faults in the keyboard.
5. The game in the test menu: walls, steering, points, levels, sound and the end.
6. The memory test: with good memory, and with one fault at a time in the memory
   chips. The result is read from graphics memory, as text."""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import z80
from tikirom import load
from emu import cold_boot

BUILD = Path(__file__).resolve().parents[1] / "build"
LINE = b"Utvidelses-ROM 1.0.0. Hold: A/B diskett, H harddisk, K monitor, M minne, T test\r\n"
M_KEY, SPACE = (4, 7), (0, 4)                   # column, bit
A_KEY, B_KEY, H_KEY, K_KEY = (1, 3), (3, 7), (4, 2), (5, 2)
T_KEY = (3, 5)
NO_KEY = {(0, 7), (10, 7), (11, 5), (11, 6), (11, 7)}         # places in the matrix without a key
FONT = 0x1853                                   # in U10

def rom_pair(name):
    u10 = load() if name == "2.03 W" else (BUILD / "tikirom-new.rom").read_bytes()
    return bytes(u10), (BUILD / "tikiext.rom").read_bytes()

class Machine:
    """CPU, memory chips, system register, scroll and keyboard. Faster than emu.Tiki: the
    ROMs are read without a callback. rd(bank, addr, value) changes what is read, and
    line(bank, bit, addr) the address that one bit's chip sees. Banks: ram, gfx."""
    def __init__(self, u10, u9, rd=None, line=None, seed=0xA5):
        self.roms = u10 + u9
        self.mem = {"ram": bytearray([seed]) * 65536, "gfx": bytearray([seed ^ 0xFF]) * 32768}
        self.rd, self.line = rd, line
        self.sysreg, self.ay, self.scroll, self.col = 0, 0, 0x37, 0
        self.keys, self.out = set(), []
        m = self.m = z80.Z80Machine()
        m.set_read_callback(self._rd); m.set_write_callback(self._wr)
        m.set_input_callback(self._in); m.set_output_callback(self._out)
        m.mark_addrs(0x4000, 0xC000, m.READ_MARK | m.WRITE_MARK)
        m.set_memory_block(0, self.roms); m.mark_addrs(0, 0x4000, m.WRITE_MARK)

    def _where(self, a):
        s = self.sysreg
        if s & 8 and (a < 0x8000 if s & 4 else 0x4000 <= a < 0xC000):
            return "gfx", (a + self.scroll * 128) & 0x7FFF
        return ("ram", a) if s & 4 or a >= 0x4000 else (None, a)

    def _rd(self, a):
        b, x = self._where(a)
        if b is None: return self.roms[a]
        mem = self.mem[b]; v = mem[x]
        if self.line:
            for bit in range(8):
                y = self.line(b, bit, x)
                if y != x: v = v & ~(1 << bit) | mem[y] & 1 << bit
        return self.rd(b, x, v) if self.rd else v

    def _wr(self, a, v):
        b, x = self._where(a)
        if b is None: return
        mem = self.mem[b]
        if self.line:
            for bit in range(8):
                y = self.line(b, bit, x); mem[y] = mem[y] & ~(1 << bit) | v & 1 << bit
        else: mem[x] = v

    def _in(self, p):
        if p & 0xFF > 3: return 0xFF
        v = 0xFF
        for c, bit in self.keys:
            if c == self.col: v &= ~(1 << bit)
        self.col = (self.col + 1) & 15
        return v

    def _out(self, p, v):
        p &= 0xFF
        if p < 4: self.col = 0
        elif p == 0x16: self.ay = v
        elif p == 0x17 and self.ay == 14: self.scroll = v
        elif p >> 2 == 7:
            if (self.sysreg ^ v) & 4:
                mark = self.m.mark_addrs if v & 4 else self.m.unmark_addrs
                mark(0, 0x4000, self.m.READ_MARK)
            self.sysreg = v; self.out.append(v)

    def run_to(self, addr, seconds):
        """Run to addr. Returns False after that many seconds of Z80 time."""
        m = self.m; m.ticks_to_stop = 1; m.run()            # past a breakpoint here
        m.set_breakpoint(addr); self.time = 0
        for _ in range(int(seconds * 100)):
            m.ticks_to_stop = 40000
            m.run(); self.time += (40000 - m.ticks_to_stop) / 4e6
            if m.pc == addr: m.clear_breakpoint(addr); return True
        m.clear_breakpoint(addr); return False

    def screen(self):
        glyphs = {}
        for ch in range(0x20, 0x7F):
            o = FONT + 6 + 2 * (ch - 0x20); p = FONT + int.from_bytes(self.roms[o:o + 2], "little")
            rows = list(self.roms[p + 2:p + 2 + self.roms[p + 1]])
            glyphs[bytes(rows + [0] * (10 - len(rows)))] = chr(ch)
        def line(r, shift):
            text = ""
            for c in range(63):
                cell = []
                for y in range(10):
                    a = (r * 10 + y) * 128 + c * 2 + shift; w = self.mem["gfx"][a] | self.mem["gfx"][a + 1] << 8
                    cell.append(sum(0x80 >> d for d in range(8) if w >> 2 * d & 3))
                text += glyphs.get(bytes(cell), "?")
            return text.strip()
        lines = []
        for r in range(12):
            text = line(r, 0)
            if "?" in text and "?" not in line(r, 1): text = "(half a letter to the right) " + line(r, 1)
            if text: lines.append(text)
        return lines

# ---- Faults

def stuck(bank, addr, bit, value):
    m = 1 << bit
    return dict(rd=lambda b, a, v: (v | m if value else v & ~m) if b == bank and a == addr else v)
def dead(bank, bits, odd=None):
    return dict(rd=lambda b, a, v: v & ~bits if b == bank and (odd is None or a & 1 == odd) else v)
def chip_line(bank, bits, n, value, odd=None):
    """Address line n of the chips for these bits is stuck."""
    def line(b, bit, a):
        if b != bank or not bits >> bit & 1 or odd is not None and a & 1 != odd: return a
        return a | 1 << n if value else a & ~(1 << n)
    return dict(line=line)
def short(bank, b1, b2):
    """Two data lines touch: both read as the AND."""
    def rd(b, a, v):
        return v & ~(1 << b1 | 1 << b2) if b == bank and not (v >> b1 & 1 and v >> b2 & 1) else v
    return dict(rd=rd)

def text(gfx="OK", main="OK", low="OK", bits=()):
    """The result the memory test should show."""
    pins = (2, 4, 6, 8, 17, 15, 13, 11)
    t = ["TIKI-100 MINNETEST", "Grafikkminne:          " + gfx, "Hovedminne 4000-FFFF:  " + main, "Hovedminne 0000-3FFF:  " + low]
    if bits:
        t += [("Feil i databit (en RAM-krets hver):    " + "".join(f"{b:<3}" for b in bits)).strip(),
              ("Kretsens pin 14 g}r til U11 pin:       " + "".join(f"{pins[b]:<3}" for b in bits)).strip()]
    if len(bits) == 8: t.append("Alle bit har feil: sjekk f|rst U5 og U6 (adresser) og U11.")
    if gfx != "OK": t.append("(half a letter to the right) Grafikkminne:          " + gfx)
    return t + ["M = ny test, annen tast = start"]
def at(a): return f"FEIL, f|rst i {a:04X}"

FAULTS = {
    "no fault": ({}, text()),
    "main 5008 bit 3 stuck at 0": (stuck("ram", 0x5008, 3, 0), text(main=at(0x5008), bits=(3,))),
    "main 5008 bit 0 stuck at 1": (stuck("ram", 0x5008, 0, 1), text(main=at(0x5008), bits=(0,))),
    "main C010, on the page low_test is copied to": (stuck("ram", 0xC010, 7, 0), text(main=at(0xC010), bits=(7,))),
    "main FFFF bit 6 stuck at 1": (stuck("ram", 0xFFFF, 6, 1), text(main=at(0xFFFF), bits=(6,))),
    "main F123 bit 5, in the monitor's code": (stuck("ram", 0xF123, 5, 0), text(main=at(0xF123), bits=(5,))),
    "main 0000 bit 1 stuck at 1": (stuck("ram", 0, 1, 1), text(low="FEIL", bits=(1,))),
    "main 3FFF bit 4 stuck at 0": (stuck("ram", 0x3FFF, 4, 0), text(low="FEIL", bits=(4,))),
    "main bit 2 chip, A15 stuck at 0": (chip_line("ram", 4, 15, 0), text(main=at(0xC000), bits=(2,))),
    "main bit 2 chip, A14 stuck at 1": (chip_line("ram", 4, 14, 1), text(main=at(0xC000), bits=(2,))),
    "main bit 6 chip, A3 stuck at 0": (chip_line("ram", 0x40, 3, 0), text(main=at(0x4008), low="ikke testet", bits=(6,))),
    "main, A9 stuck at 0 for all chips": (chip_line("ram", 0xFF, 9, 0), text(main=at(0x4200), low="FEIL", bits=tuple(range(8)))),
    "main bit 5 chip dead": (dead("ram", 0x20), text(main=at(0x4000), low="ikke testet", bits=(5,))),
    "main, data lines 0 and 1 touch": (short("ram", 0, 1), text(main=at(0x4000), low="ikke testet", bits=(0, 1))),
    "graphics, U130 dead": (dead("gfx", 0x0F, 0), text(gfx="FEIL i U130")),
    "graphics 0123 bit 6 stuck at 1": (stuck("gfx", 0x7123, 6, 1), text(gfx="FEIL i U133")),
    "graphics 7000 bit 6 stuck at 0": (stuck("gfx", 0x7000, 6, 0), text(gfx="FEIL i U131")),
    # The letters are damaged too, so only the result registers are checked:
    "graphics, U132 A7 stuck at 0": (chip_line("gfx", 0x0F, 7, 0, 1), None),
    "graphics, data lines 4 and 5 touch": (short("gfx", 4, 5), text(gfx="FEIL i U131 U133")),
}

def fault_case(name):
    """Hold M, start at the hook, and compare the screen and the results."""
    fault, want = FAULTS[name]
    t = Machine(*rom_pair("new ROM"), **fault)
    m = t.m; m.pc, m.sp, t.sysreg, t.keys = 0x2000, 0xFFFA, 0xB1, {M_KEY}
    done = t.run_to(KEY, 40)
    alt = dict(main=m.alt_b, low=m.alt_e, even=m.alt_c, odd=m.alt_d, first=m.alt_hl, untested=m.iy)
    lamps = t.out[-1] if t.out else 0
    if want is None: ok = (alt["even"], alt["odd"], alt["main"], alt["low"]) == (0, 0x0F, 0, 0)     # screen not readable here
    else: ok = t.screen() == want
    return name, done and ok and lamps == (0xB1 if name == "no fault" else 0x11), alt, t.screen(), t.time

def find_key_wait():
    """Address of mt_key, found by its first instructions."""
    u9 = rom_pair("new ROM")[1]
    i = u9.index(bytes([0xDD, 0x21]), u9.index(b"annen tast"))
    while True:                                     # the first LD IX,.. JR LD IX,..
        if u9[i + 4] == 0x18 and u9[i + 6:i + 8] == b"\xDD\x21": return 0x2000 + i
        i = u9.index(bytes([0xDD, 0x21]), i + 1)
KEY = find_key_wait()

def normal_start(name):
    u10, u9 = rom_pair(name)
    (a, ok_a, text_a), (b, ok_b, text_b) = cold_boot(u10), cold_boot(u10 + u9)
    n = len(u9.rstrip(b"\xff"))
    regs = lambda t: (t.m.sp, t.sysreg, t.m.iff1, t.m.i)
    return [(f"{name}: prints the line first, then starts as usual", ok_a and ok_b and text_b == LINE + text_a),
            (f"{name}: same stack, system register and interrupts afterwards", regs(a) == regs(b))]

def full_run(name):
    """From reset: M held -> test, space -> restart and normal start. Then with a bad bit that
    the monitor finds: the test starts by itself, space -> the machine starts without testing."""
    res = []
    t = Machine(*rom_pair(name)); t.keys = {M_KEY}
    res.append((f"{name}: M held from reset starts the test", t.run_to(KEY, 40) and t.screen() == text()))
    t.run_to(KEY, 1)                                    # M still held: it waits
    t.keys = set(); t.run_to(KEY, 1); t.keys = {M_KEY}
    res.append((f"{name}: M again tests again", t.run_to(KEY, 40)))
    t.keys = set(); t.run_to(KEY, 1); t.keys = {SPACE}; t.run_to(0, 0.3); t.keys = set()
    res.append((f"{name}: space restarts", t.run_to(0, 5)))
    res.append((f"{name}: and the machine boots", t.run_to(0xF003, 20) and not t.mem["ram"][0xFFFE]))
    t = Machine(*rom_pair(name), **stuck("ram", 0x5008, 3, 0))
    res.append((f"{name}: a RAM error starts the test by itself",
                t.run_to(KEY, 40) and t.screen() == text(main=at(0x5008), bits=(3,)) and t.out[-1] == 0x11))
    t.run_to(KEY, 1); t.keys = {SPACE}; t.run_to(0, 0.3); t.keys = set()
    res.append((f"{name}: and space goes on without testing again", t.run_to(0, 5) and t.run_to(0xF003, 20)))
    return res

SYSTEM = bytes([0x31, 0x80, 0x00, 0x0E, 0x00]) + bytes(507)     # starts like TIKO's boot sector
DATA = b"\xe5" * 512

def boot(name, key, disks, result=0):
    """From reset with a key held, until a boot sector runs. disks: {"A", "B", "HD": sector}.
    Returns the drives tried, the drive started from, the text, and the machine."""
    t = Machine(*rom_pair(name)); m, ram = t.m, t.mem["ram"]
    t.keys = {key} if key else set()
    stops = (0xF030, 0xF01B, 0xF021, 0xF024, 0xF2C3, 0xF05D, 0xF060, 0xF003, 0xF006, 0xFB00)
    for a in stops: m.set_breakpoint(a)
    tries, text, t.waits, t.monitor_boot, drive = [], bytearray(), 0, False, None
    for _ in range(20000):
        here = m.pc                                     # past a breakpoint here
        if here in stops: m.clear_breakpoint(here)
        m.ticks_to_stop = 1; m.run()
        if here in stops: m.set_breakpoint(here)
        while m.pc not in stops: m.ticks_to_stop = 10**6; m.run()
        pc = m.pc
        if pc == 0xFB00: return tries, drive, text.decode("latin1"), t
        if pc == 0xF060: text.append(m.a)
        elif pc == 0xF003:
            t.monitor_boot = True
            if result: ram[0xFFFE] = result
        elif pc == 0xF006: m.a, m.f, m.pc = 0, 0x40, 0xF066     # no key waiting
        elif pc == 0xF2C3: m.pc = 0xF066
        elif pc == 0xF05D: t.waits += 1; m.a, m.pc = 0x20, 0xF066
        else:
            if pc in (0xF030, 0xF01B):
                assert bytes(ram[0xF576:0xF579]) == bytes(ram[0xF8D8:0xF8DB])
                bits = {0: 1, 1: 2}.get(m.c)            # what the monitor's AND FC, OR C gives, or its replacement
                if bits and ram[0xF576:0xF579] == b"\xf6\x03\xa9": bits = 3 ^ bits
                drive = {None: "HD", 1: "A", 2: "B"}[bits]
            if pc == 0xF030: tries.append(drive)
            ok = drive in disks
            if pc == 0xF024: ram[m.hl:m.hl + 512] = disks[drive]
            m.bc, m.de, m.hl = 0x1234, 0x5678, 0x9ABC
            if pc == 0xF030: m.f = 0 if ok else 1
            else: m.a, m.f = 0, 0x40
            m.pc = 0xF066
    return tries, None, text.decode("latin1"), t

def boot_choice(name):
    res = []
    every = {"A": SYSTEM, "B": SYSTEM, "HD": SYSTEM}
    state = lambda t: (t.m.a, t.m.bc, t.m.de, t.m.hl, t.m.sp, t.sysreg, bytes(t.mem["ram"][0x80:0x100]))
    tries, drive, text0, t0 = boot(name, None, every)
    res.append((f"{name}: no key: the monitor boots, A first", tries == ["A"] and drive == "A" and t0.monitor_boot))
    for key, want, words in ((A_KEY, "A", "Starter fra diskett A"), (B_KEY, "B", "NYPLATE"), (H_KEY, "HD", "Starter fra harddisken")):
        tries, drive, text, t = boot(name, key, every)
        res.append((f"{name}: {want} chosen: only that drive is read", tries == [want] and drive == want and words in text))
        res.append((f"{name}: {want}: the boot sector starts as from the monitor", state(t) == state(t0)))
        res.append((f"{name}: {want}: the key held is marked as seen", t.mem["ram"][0xFF53 + key[0]] == 1 << key[1]))
        res.append((f"{name}: {want}: waits for a key only for B", t.waits == (want == "B")))
        for what, disks in (("missing", {}), ("a data disk", {want: DATA})):
            if what != "missing" and name == "2.03 W" and want == "A": continue     # bug 6 takes over in the monitor's boot
            disks = {**{k: v for k, v in every.items() if k != want}, **disks}
            tries, drive, text, t = boot(name, key, disks)
            k = 8 if want == "HD" else 3
            res.append((f"{name}: {want} is {what}: tries it {k} times, then starts as usual",
                        tries[:k] == [want] * k and t.monitor_boot and drive == ("HD" if want == "A" else "A")
                        and "Fant ikke noe system der" in text and t.mem["ram"][0xF576:0xF579] == b"\xe6\xfc\xb1"))
    return res

class Session:
    """The machine code monitor, with stand-ins for console input and output. While its
    code in U9 runs, interrupts must be off; while the console runs, the ROMs must be off."""
    def __init__(self, name, key=K_KEY):
        self.t = Machine(*rom_pair(name)); self.ram, self.bad = self.t.mem["ram"], []
        self.t.keys = {key} if key else set()
        self.ok = self.t.run_to(0xF003 if not key else 0xF05D, 20)      # start of boot, or the first prompt
    def type(self, text="", stop=()):
        """Type the text. Returns what is printed until it waits for more, or PC is in stop."""
        m, t, out, keys = self.t.m, self.t, bytearray(), list(text.replace("~", "\r").encode("latin1"))
        stops = {0xF05D, 0xF060, 0xF006, *stop}
        for a in stops: m.set_breakpoint(a)
        def end(at):
            for a in stops: m.clear_breakpoint(a)
            self.at = at; return out.decode("latin1")
        for _ in range(100_000):
            pc = m.pc
            if 0x2000 <= pc < 0x4000 and not t.sysreg & 4 and m.iff1: self.bad.append(f"interrupts on at {pc:04X}")
            if pc in (0xF05D, 0xF060, 0xF006) and not (t.sysreg & 4 and m.iff1): self.bad.append(f"ROMs on at {pc:04X}")
            if pc in stop: return end(pc)
            if pc == 0xF05D:
                if not keys: return end(pc)
                m.a, m.pc = keys.pop(0), 0xF066
            elif pc == 0xF060: out.append(m.a); m.pc = 0xF066
            elif pc == 0xF006: m.a, m.f, m.bc, m.de, m.hl, m.pc = 0, 0x40, 0x1111, 0x2222, 0x3333, 0xF066
            m.ticks_to_stop = 997; m.run()          # also stops here and there in between
        return end(None)

def monitor(name):
    res = []
    check = lambda what, ok: res.append((f"{name}: monitor: {what}", bool(ok)))
    s = Session(name); ram = s.ram
    check("K held from reset gives a prompt", s.ok and s.t.mem["ram"][0xFF53 + 5] == 4)
    echo = lambda cmd: cmd.upper() + "\r\n"
    def do(cmd, want, what):
        got = s.type(cmd + "~"); ok = got == echo(cmd) + want + ">"
        check(what, ok)
        if not ok: print("     got", repr(got))
    rst = bytes(ram[0x38:0x3B])
    ram[0:0x4000] = bytes((i * 7 + (i >> 8)) & 255 for i in range(0x4000))      # RAM under the ROMs,
    ram[0x38:0x3B] = rst                            # but for the jump that RST 38 uses
    def dump(a, b, n=16):
        text = ""
        while a <= b:
            d = ram[a:min(a + n, b + 1)]
            text += f"{a:04X} " + "".join(f" {x:02X}" for x in d) + "   " * (n - len(d)) + "  " + "".join(chr(x) if 32 <= x < 127 else "." for x in d) + "\r\n"; a += n
        return text
    do("d 0 2f", dump(0, 0x2F), "D shows RAM under the ROMs")
    do("D 3FF8 4003", dump(0x3FF8, 0x4003), "D with a short last line")
    do("D 100", dump(0x100, 0x1FF), "D with one address shows 256 bytes")
    do("D", dump(0x200, 0x2FF), "D alone goes on")
    do("D FFF0 FFFF", dump(0xFFF0, 0xFFFF), "D up to FFFF stops there")
    do("D 100 FF", "?\r\n", "D backwards is refused")
    ram[0xE016:0xE018] = b"\x78\x00"
    do("D 100", dump(0x100, 0x17F, 8), "D with 8 bytes per line on a narrow screen")
    ram[0xE016:0xE018] = b"\xf0\x00"
    before = bytes(ram[:0xEF00])
    for bad in ("Q", "D 12345", "D 1G", "E", "E 100 3E 100", "E 100 3E XX", "I", "I 7 7", "O 7", "O 7 100", "G XYZ", "R", "R QQ 1", "R HL", "R H", "X 1", "D 1 2 3"):
        if bad != "R": do(bad, "?\r\n", f"{bad!r} is refused")
    check("and nothing is written then", bytes(ram[:0xEF00]) == before)
    do("E 100 3e 5 C9", "", "E with bytes"); check("and they are in RAM, only there", ram[0x100:0x104] == b"\x3e\x05\xc9" + before[0x103:0x104])
    old = [f"{x:02X}" for x in ram[0x3FFE:0x4006]]
    got = s.type("E 3FFE~11~~22 33~zz~44~.~")
    check("E one at a time: value, RETURN, two values, an error, end", got == echo("E 3FFE") + f"3FFE  {old[0]}  11\r\n3FFF  {old[1]}  \r\n4000  {old[2]}  22 33\r\n4002  {old[4]}  ZZ\r\n?\r\n4002  {old[4]}  44\r\n4003  {old[5]}  .\r\n>")
    check("and the bytes are right", ram[0x3FFE:0x4004].hex() == "11" + old[1].lower() + "223344" + old[5].lower())
    got = s.type("D 00\x7f\x08\x7f\x7f\x7f\x7f\x7f~")
    check("SLETT and left arrow, also at the start of the line", got == "D 00" + "\b \b" * 4 + "\r\n>")
    long = "D" + " " * 80; got = s.type(long + "~"); check("a long line is cut off at 60", got.startswith("D" + " " * 59 + "\r\n")); 
    ports = []; t = s.t; m = t.m
    m.set_input_callback(lambda p: (ports.append(("in", p)), 0x5A)[1])
    m.set_output_callback(lambda p, v: (ports.append(("out", p & 0xFF, v)), t._out(p, v)))
    do("I 1234", "5A\r\n", "I shows the port"); check("and reads it once, with the high byte on A15-A8", [p for p in ports if p[0] == "in"] == [("in", 0x1234)])
    ports.clear(); do("O 7 A1", "", "O"); check("writes once", [p for p in ports if p[1] != 0x1C] == [("out", 7, 0xA1)])
    do("O 1C 9D", "", "O to the system register does not crash"); check("lamp and drive bits are set", ram[0xFFC8] & 0xF3 == 0x91)
    do("O 1C B1", "", "and back")
    m.set_input_callback(t._in); m.set_output_callback(t._out)
    regs = lambda pc, sp, *r, f="--------", i="EI": "".join(f"{n}={v:04X} " for n, v in zip("PC SP AF BC DE HL IX IY".split(), (pc, sp) + r[:8])) + "\r\n" \
        + "".join(f"{n}'={v:04X} " for n, v in zip("AF BC DE HL".split(), r[6:])) + "Flagg=" + "".join(x if r[0] >> b & 1 else "-" for x, b in zip("SZHPNC", (7, 6, 4, 2, 1, 0))) + f" {i}\r\n"
    do("R", regs(0xF003, 0xFFFA, *[0] * 10), "R at the start")
    names = "AF BC DE HL IX IY AF' BC' DE' HL'".split(); val = [0x12D7, 0x2345, 0x3456, 0x4567, 0x5678, 0x6789, 0x789A, 0x89AB, 0x9ABC, 0xABCD]
    now = [0] * 10
    for i, n in enumerate(names):
        now[i] = val[i]; do(f"R {n} {val[i]:X}", regs(0xF003, 0xFFFA, *now), f"R {n}")
    # A program under the ROMs. It stores every register it got, changes them all, and stops at FF
    #  0200: ld (1000),sp / ld sp,1020 / push af,bc,de,hl,ix,iy / ex af,af' / exx / push af,bc,de,hl / ld a,i / push af
    #  0221: ld sp,1100 / ld a,55 / ld bc,1111 / di / rst 38 / inc a / ld (0fff),a / ld sp,(1000) / ret
    prog = "ED73 0010 31 2010 F5 C5 D5 E5 DDE5 FDE5 08 D9 F5 C5 D5 E5 ED57 F5 31 0011 3E55 01 1111 F3 FF 3C 32 FF0F ED7B 0010 C9".replace(" ", "")
    for i in range(0, len(prog), 32): do(f"E {0x200 + i // 2:X} " + " ".join(prog[i:i + 32][j:j + 2] for j in range(0, len(prog[i:i + 32]), 2)), "", "the program goes in")
    got = s.type("G 200~"); stop = 0x200 + len(bytes.fromhex(prog)) - 9
    w = lambda a: ram[a] | ram[a + 1] << 8
    check("G gives the program all its registers", [w(0x101E - 2 * i) for i in range(10)] == val and w(0x1000) == 0xFFFA)
    check("and interrupts on", ram[0x100A] & 4)
    check("the program's stack is not used, but for the RST", ram[0x1000:0x10FE][0x20:] == bytes((i * 7 + (i >> 8)) & 255 for i in range(0x1020, 0x10FE)) and w(0x10FE) == stop)
    want = echo("G 200") + "\x0f\r\n\x07\x06" + f"AVBRUTT, adr: {stop - 1:04X}\x0f  G = fortsett, X = start fra disk, ? = hjelp\r\n"
    sw = val[6:] ; f = got[len(want):]
    check("RST 38 shows the address", got.startswith(want))
    check("and the registers: changed, swapped, interrupts off", f.startswith(f"PC={stop:04X} SP=1100 AF=55") and "BC=1111 DE=9ABC HL=ABCD IX=5678 IY=6789" in f and "AF'=12D7 BC'=2345 DE'=3456 HL'=4567" in f and " DI\r\n>" in f)
    check("(BREAK_SP) as in the monitor ROM", w(0xFF4E) == 0x10FE)
    got = s.type("R AF 7F00~G~")
    check("G alone goes on after the RST, with the changed A", ram[0xFFF] == 0x80)
    check("and the program returns to the monitor", got.endswith(">") and "\x0f\r\nFerdig\r\nPC=F003 SP=FFFA AF=80" in got)
    s.type("G 200~"); check("it can run again", s.type("G~").count("Ferdig") == 1)
    s.type("E 300 C9~"); check("a program that only returns", "Ferdig" in s.type("G 300~") and "Ferdig" in s.type("G 300~"))
    # Graphics memory and mode on when the program stops (it must then be above 7FFF)
    s.type("E 9000 F3 3E BD 32 C8 FF D3 1C 3E 30 32 4D F0 D3 C CD 98 F1~E 9013 3A C8 FF 32 0 A0 3A 4D F0 32 1 A0 3E B5 32 C8 FF~E 9023 D3 1C C9~")
    got = s.type("G 9000~"); check("stopped with graphics memory on: RAM is shown", "adr: 9011" in got and s.type("D 100 100~").startswith("D 100 100\r\n0100  3E") and ram[0xF04D] == 0x20)
    s.type("G~"); check("and it is on again for the program, with its mode", ram[0xA000] == 0xBD and ram[0xA001] == 0x30)
    check("? lists every command", all(f" {c} " in s.type("?~").replace("\r\n", " ") for c in "DEIOGRX"))
    s.type("X~", stop={0xF003}); check("X boots", s.at == 0xF003)
    check("ROMs off for the console and interrupts off in U9, all the time", not s.bad)
    if s.bad: print("    ", s.bad[:5])
    s = Session(name); s.type("G~", stop={0xF003}); check("G at the start boots too", s.at == 0xF003)
    # A normal start, then a program that hits FF
    s = Session(name, None); m = s.t.m
    check("no key: the boot starts, with the new break routine in place", s.ok and s.ram[0xF198:0xF19C] == b"\xed\x73\x4e\xff" and s.ram[0x38:0x3B] == b"\xc3\x98\xf1")
    s.t._out(0x1C, 0xB5); s.ram[0xFFC8] = 0xB5; s.ram[0x5000:0x5003] = b"\x00\xff\x00"
    m.pc, m.sp, m.iff1, m.hl = 0x5000, 0x6000, 1, 0xBEEF
    got = s.type(); check("FF stops a program after a normal start", "adr: 5001" in got and "PC=5002 SP=6000" in got and "HL=BEEF" in got and " EI\r\n>" in got)
    s.type("G~", stop={0x5002}); check("and G goes on, everything as before", s.at == 0x5002 and (m.sp, m.hl, m.iff1, s.t.sysreg) == (0x6000, 0xBEEF, 1, 0xB5))
    return res

class Tester:
    """The test menu, with stand-ins for console input and output and for the 10 ms delay."""
    PREV, CUR, DOWN, DONE = 0xB000, 0xB00C, 0xB018, 0xB024      # tables in ext/tester.asm
    LEFT = 0xB04A
    def __init__(self, name):
        self.t = Machine(*rom_pair(name)); self.ram, self.m = self.t.mem["ram"], self.t.m
        self.t.keys = {T_KEY}; self.ok = self.t.run_to(0xF05D, 20); self.stuck = set()
    def run(self, ticks=10**9, key=None):
        """Run for that many delays, or until it waits for console input. key answers a wait it stands at."""
        m, out = self.m, bytearray(); stops = (0xF05D, 0xF060, 0xF2C3, 0xF003)
        if key is not None: m.a, m.pc = ord(key), 0xF066
        for a in stops: m.set_breakpoint(a)
        for _ in range(3_000_000):
            m.ticks_to_stop = 10**6; m.run()
            if m.pc == 0xF060:
                out.append(m.a)
                if m.a == 0x19: self.t.mem["gfx"][:] = bytes(32768)         # clear screen
            elif m.pc == 0xF2C3: ticks -= 1
            elif m.pc in (0xF05D, 0xF003): break
            else: continue
            m.pc = 0xF066
            if ticks <= 0: break
        for a in stops: m.clear_breakpoint(a)
        self.menu = m.pc == 0xF05D; return out.decode("latin1")
    def press(self, *keys, ticks=5):
        self.t.keys = self.stuck | set(keys); a = self.run(ticks)
        self.t.keys = set(self.stuck); return a if self.menu else a + self.run(ticks)
    def table(self, at): return {(c, b) for c in range(12) for b in range(8) if self.ram[at + c] >> b & 1}

def tester(name):
    res = []
    check = lambda what, ok: res.append((f"{name}: tester: {what}", bool(ok)))
    every = [(c, b) for c in range(12) for b in range(8) if (c, b) not in NO_KEY]
    s = Tester(name); ram = s.ram; vector = bytes(ram[0xFF16:0xFF18])
    check("T held from reset gives the menu, and T is marked as seen", s.ok and ram[0xFF53 + 3] == 0x20)
    s.t.keys = {(1, 1)}; s.run(400, key="1")
    check("the menu key, still held, is shown as down but not tested, and does not end the test",
          not s.menu and s.table(s.DOWN) == {(1, 1)} and not s.table(s.DONE) and ram[s.LEFT] == 91)
    s.press((2, 0), (2, 1)); check("two keys at once do not count", not s.table(s.DONE) and not s.table(s.DOWN))
    good, said = True, ""
    for i, k in enumerate(every):
        said = s.press(k); good &= s.table(s.DONE) == set(every[:i + 1]) and ram[s.LEFT] == 90 - i and not s.table(s.DOWN)
        if i < 90: good &= f"kolonne {k[0]}, bit {k[1]} " in said
    check("each of the 91 keys counts, one at a time, with its column and bit", good and len(every) == 91)
    check("then it says that all keys work", "Alle tastene virker" in said and not s.menu)
    s.press((0, 4)); s.run(9)
    check("a key goes back to the menu, with the monitor's keyboard as before",
          s.menu and bytes(ram[0xFF16:0xFF18]) == vector and not any(ram[0xFF53:0xFF5F]) and not ram[0xFF60] and not ram[0xFFA5])
    s.run(5, key="1"); s.t.keys = {(0, 1), (0, 2)}; s.run(250)
    check("SHIFT and BRYT held for 2.5 s: still testing", not s.menu and s.table(s.DOWN) == {(0, 1), (0, 2)})
    s.run(60); s.t.keys = set(); s.run(9); check("keys held for 3 s end it", s.menu)
    s.stuck = {(4, 0)}; s.t.keys = set(s.stuck); s.run(5, key="1")
    for k in every:
        if k not in s.stuck: s.press(k)
    check("a key that is stuck is the only one left", ram[s.LEFT] == 1 and s.table(s.DOWN) == s.stuck and not s.menu)
    s.stuck = set(); s.press((5, 5), ticks=300); check("and the test can still be ended", s.menu)
    # The picture test. palette(): graphics mode and the colours last written to all 16 entries
    colours, regs = [None] * 16, [0, 0]; out = s.t._out
    def note(p, v):
        if p & 0xFF == 0x14: regs[0] = v ^ 0xFF
        elif p & 0xFF == 0x0C:
            regs[1] = v >> 4 & 3
            if v & 0x80: colours[v & 15] = regs[0]
        out(p, v)
    s.m.set_output_callback(note)
    want = {"1": (3, [0, 3, 0x1C, 0x1F, 0xE0, 0xE3, 0xFC, 0xFF, 0, 0x24, 0x49, 0x6D, 0x92, 0xB6, 0xDB, 0xFF]),
            "2": (3, [i << 5 for i in range(8)] + [i << 2 for i in range(8)]),
            "3": (3, [0, 0, 1, 1, 2, 2, 3, 3] + [0xFF] * 8), "4": (1, [0, 0xFF] * 8)}
    gfx = lambda: bytes(s.t.mem["gfx"])
    fields = b"".join(bytes(f * 0x11 for f in range(8 * h, 8 * h + 8) for _ in range(16)) * 128 for h in (0, 1))
    said = s.run(key="3"); check("3 lists the pictures", "Trykk 1-4" in said and s.menu)
    good = True
    for k in "1432124134":                          # from the list, then every kind of change
        s.run(key=k); good &= s.menu and (regs[1], colours) == want[k] and (gfx() == fields) == (k != "4")
    check("1-4 show that picture, from the list and from any other", good)
    before = gfx(); s.run(key="5"); s.run(key=" ")
    check("other keys do nothing there", (regs[1], colours) == want["4"] and gfx() == before)
    said = s.run(key="\r"); check("RETUR sets the console's palette and goes back to the list", said[:1] == "\x03" and "BILDETEST" in said)
    check("other keys do nothing in the list", s.run(key="5") == "" and s.menu)
    check("and RETUR goes back to the menu", "TIKI-100 TESTER" in s.run(key="\r"))
    s.run(key="\r"); check("RETUR starts from disk, ROMs off", s.m.pc == 0xF003 and s.t.sysreg == 0xB5)
    s = Tester(name); s.m.a, s.m.pc = ord("4"), 0xF066; s.t.keys = set()
    check("4 runs the memory test", s.t.run_to(KEY, 40) and s.t.screen() == text())
    return res

def game(name):
    res = []
    check = lambda what, ok: res.append((f"{name}: game: {what}", bool(ok)))
    RIGHT, DOWN, LEFT, UP = "\x18", "\x0B", "\x08", "\x1C"
    MAP, DIR, HEAD, GROW, TODO, LEVEL, SCORE = 0xA000, 0xB050, 0xB054, 0xB058, 0xB059, 0xB05A, 0xB05B      # in ext/game.asm
    WALL, APPLE, START = 5, 6, 22 * 32 + 3
    lines = [(1, 0, 1, 32), (24, 0, 1, 32), (2, 0, 32, 22), (2, 31, 32, 22), (8, 8, 1, 16), (17, 8, 1, 16), (6, 4, 32, 14),
             (6, 27, 32, 14), (12, 10, 1, 5), (13, 17, 1, 5), (2, 10, 32, 4), (2, 21, 32, 4)]      # row, column, step, length
    walls = lambda level: {r * 32 + c + step * i for r, c, step, n in lines[:2 + 2 * min(level, 5)] for i in range(n)}
    s = Tester(name); s.t.keys = set(); ram, gfx = s.ram, s.t.mem["gfx"]
    word = lambda a: ram[a] | ram[a + 1] << 8
    head = lambda: word(HEAD) - MAP
    cells = lambda *v: {i for i in range(32, 800) if ram[MAP + i] in v}
    snake = lambda: cells(1, 2, 3, 4)
    def key(*ks):                                   # as the keyboard interrupt does it
        for k in ks:
            ram[0xFFA5] += 1; ram[0xFFA6] = ram[0xFFA6] + 1 & 15; ram[0xFF95 + ram[0xFFA6]] = ord(k)
    def step(n=1): return s.run(n * (15 - ram[LEVEL]))
    def apple(cell):                                # move the apple there, in the map only
        for i in cells(APPLE):
            ram[MAP + i] = 0; a = (i >> 5) * 1280 + (i & 31) * 4
            for y in range(10): gfx[a + 128 * y:a + 128 * y + 4] = bytes(4)
        ram[MAP + cell] = APPLE
    def picture(i):
        a = (i >> 5) * 1280 + (i & 31) * 4
        return b"".join(bytes(gfx[a + 128 * y:a + 128 * y + 4]) for y in range(10))
    def drawn(moved=False):                                    # does the picture agree with the map?
        wall, body = {picture(i) for i in cells(WALL)}, {picture(i) for i in snake() - {head()}}
        return (len(wall) == 1 and len(body) <= 1 and not any(any(picture(i)) for i in cells(0))
                and any(picture(head())) and picture(head()) not in wall | body and (moved or all(any(picture(i)) for i in cells(APPLE))))
    ay, reg, out = {}, [0], s.t._out
    notes = []
    def note(p, v):
        if p & 0xFF == 0x16: reg[0] = v
        elif p & 0xFF == 0x17:
            ay[reg[0]] = v
            if reg[0] == 1: notes.append(ay[0] | v << 8)
        out(p, v)
    s.m.set_output_callback(note)
    silent = lambda: ay.get(7) == 0xFF or not ay.get(8)
    before = bytes(ram); used = [(0xA000, 0xA400), (0xB050, 0xB062)]

    said = s.run(key="5"); check("5 shows how to play", "ORMEN LANGE" in said and "piltastene" in said and s.menu)
    check("other keys do nothing there", s.run(key="5") == "" and s.menu)
    said = s.run(1, key=" ")
    check("space starts level 1", "Bane 1 " in said and "Poeng 0000" in said and "Rekord 0000" in said and ram[LEVEL] == 1 and head() == START)
    check("the frame is right, with one apple", cells(WALL) == walls(1) and len(cells(APPLE)) == 1 and drawn())
    s.run(59); apple(100); step(); step(3)
    check("after 0.6 s it goes right, one cell in 0.14 s, and grows to 4", head() == START + 4 and snake() == set(range(START + 1, START + 5)))
    key(LEFT, RIGHT, "x"); step(); check("straight back, straight on and other keys do nothing", head() == START + 5 and ram[DIR] == 0)
    key(UP, UP, UP, LEFT); step(); a = head(); step(); b = head(); step()
    check("two turns wait in line, and a repeated key counts once", (a, b, head()) == (START - 27, START - 28, START - 29))
    key(DOWN, RIGHT); step(2); key(UP, LEFT); a = START - 28 in snake(); step(); b = head(); step()
    check("the head may take the place the tail leaves", a and (b, head()) == (START - 28, START - 29) and len(snake()) == 4)
    key(UP); step(2)
    key(" "); s.run(300); at = head()
    check("space stops it, without sound", s.menu and silent())
    s.run(20, key=" "); check("space again does not start it", s.menu and head() == at)
    s.run(28, key="x"); check("another key does", not s.menu and head() != at)

    # one apple: straight ahead
    ahead = lambda: head() + (1, 32, -1, -32)[ram[DIR]]
    apple(ahead()); notes.clear(); said = step()
    check("an apple gives a point and a sound", word(SCORE) == 1 and "0001" in said and ram[TODO] == 9)
    check("and there is a new apple in an empty place", len(cells(APPLE)) == 1 and drawn())
    apple(100); step(5); check("the snake is 3 cells longer", len(snake()) == 7 and drawn(moved=True))
    check("the sound is two notes, then silence", notes == [4 * 47, 4 * 30] and silent())

    good, fair, points = True, True, 1
    for level in range(1, 11):                      # through all the levels, with the last apple straight ahead
        now = min(level, 9); ram[TODO] = 1; apple(ahead()); step(); points += now
        nxt = min(level + 1, 9); w = walls(nxt)
        good &= ram[LEVEL] == nxt and cells(WALL) == w and word(SCORE) == int(str(points), 16) and head() == START and drawn() and ram[TODO] == 10
        free = set(range(32, 800)) - w; near = lambda i: [i + d for d in (1, -1, 32, -32) if i + d in free]
        seen, todo = {START}, [START]
        while todo:
            for j in near(todo.pop()):
                if j not in seen: seen.add(j); todo.append(j)
        fair &= seen == free and all(len(near(i)) > 1 for i in free) and all(START + i in free for i in range(5))
        s.run(60)
    check("levels 2-9 have the right walls and points, and 9 comes again", good)
    check("every place can be reached, and none is a dead end", fair)
    step(3); a = head(); s.run(6 * 4); check("one cell in 0.06 s on level 9", head() == a + 4)
    spots = set()
    for _ in range(300):                            # a new apple each time
        apple(ahead()); ram[TODO] = 10; ram[GROW] = 0; before_apple = snake() | cells(WALL)
        if ram[MAP + ahead()] in (1, 2, 3, 4, WALL) or (head() & 31) > 24: break
        step(); spots |= cells(APPLE); good &= len(cells(APPLE)) == 1 and not cells(APPLE) & before_apple
    check("new apples only in empty places", good and len(spots) > 5)

    s.run(key=None, ticks=1); key("\r"); said = s.run()
    check("RETUR stops the game, silent, with the console's palette", said[:1] == "\x03" and s.menu and ay[7] == 0xFF and not ay[8])
    s.run(60, key=" "); apple(100); notes.clear(); said = s.run(14 * 40)
    check("the wall ends the game", "AU!" in said and "NY REKORD" not in said and head() & 31 == 30 and word(SCORE) == 0 and not s.menu)
    check("with its own sound, then silence", notes == [4 * n for n in (60, 80, 100, 130, 160, 190, 220, 250)] and silent())
    key(RIGHT, UP, "x"); at = head(); s.run(10); check("arrow keys do not start a new game", head() == at)
    key(" "); said = s.run(60); check("space does", "Poeng 0000" in said and head() == START)
    apple(100); step(3); ram[MAP + ahead()] = APPLE; step(5)
    key(UP); step(); key(LEFT); step(); key(DOWN); said = s.run(150)
    check("the snake's own body ends it too, and a new record is shown", "AU!" in said and "NY REKORD" in said and head() & 31 < 20)
    check("with a fanfare", notes[-6:] == [4 * n for n in (60, 47, 40, 30, 40, 30)])
    key(" "); check("the record stays", "Rekord 0001" in s.run(1))
    key("\r"); s.run(); check("RETUR goes back to the menu", "TIKI-100 TESTER" in s.run(key="\r") and s.menu)
    changed = [i for i in range(0x9100, 0xE000) if ram[i] != before[i] and not any(a <= i < b for a, b in used)]
    check("no other memory was changed", not changed)
    s.run(key="\r"); check("and from there it starts from disk", s.m.pc == 0xF003 and s.t.sysreg == 0xB5)
    return res

if __name__ == "__main__":
    fails = 0
    def check(name, ok):
        global fails
        fails += not ok; print(f"{'ok  ' if ok else 'FAIL'} {name}")
    u9 = rom_pair("new ROM")[1]
    check("8192 bytes, starts with JP", len(u9) == 8192 and u9[0] == 0xC3)
    with ProcessPoolExecutor(8) as pool:
        jobs = [pool.submit(f, n) for f in (full_run, normal_start, boot_choice, monitor, tester, game) for n in ("2.03 W", "new ROM")]
        cases = list(pool.map(fault_case, FAULTS))
        for j in jobs[2:] + jobs[:2]:
            for name, ok in j.result(): check(name, ok)
    print(f"The test takes {cases[0][4]:.1f} s of Z80 time, without wait states. With one fault at a time:")
    for name, ok, alt, screen, _ in cases:
        check(name, ok)
        if not ok: print("    ", alt, *("      |" + x for x in screen), sep="\n")
    sys.exit(1 if fails else 0)
