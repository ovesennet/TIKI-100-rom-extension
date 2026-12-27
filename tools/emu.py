# SPDX-License-Identifier: GPL-3.0-or-later
"""Small Tiki-100 stand-in for running ROM code.   pip install z80
CPU, memory map and system register only. All other ports read FF and nothing
interrupts, so passing here does not prove that it works on a real machine."""
import z80

class Tiki:
    def __init__(self, rom, fill=0xA5, fault=None):
        self.rom = bytes(rom) + b"\xff" * 0x2000      # U9 empty
        self.ram = bytearray([fill]) * 65536
        self.gfx = bytearray(32768)                   # no scroll offset
        self.sysreg, self.io, self.fault = 0, [], fault
        m = self.m = z80.Z80Machine()
        m.set_read_callback(self._rd); m.set_write_callback(self._wr)
        m.set_input_callback(self._in); m.set_output_callback(self._out)
        m.mark_addrs(0, 0x10000, m.READ_MARK | m.WRITE_MARK)

    def _is_gfx(self, a):
        if not self.sysreg & 8: return False
        return a < 0x8000 if self.sysreg & 4 else 0x4000 <= a < 0xC000

    def _rd(self, a):
        if self._is_gfx(a): return self.gfx[a & 0x7FFF]
        if not self.sysreg & 4 and a < 0x4000: return self.rom[a]
        return self.fault(a, self.ram[a]) if self.fault else self.ram[a]

    def _wr(self, a, v):
        if self._is_gfx(a): self.gfx[a & 0x7FFF] = v
        elif self.sysreg & 4 or a >= 0x4000: self.ram[a] = v

    def _in(self, p):
        self.io.append(("in", p & 0xFF, 0xFF)); return 0xFF

    def _out(self, p, v):
        p &= 0xFF; self.io.append(("out", p, v))
        if 0x1C <= p <= 0x1F: self.sysreg = v

    def step(self):
        self.m.ticks_to_stop = 1; self.m.run()

    def until(self, targets, limit=8_000_000, hook=None):
        """Run to one of the addresses. Returns it, or None at the step limit."""
        for _ in range(limit):
            if self.m.pc in targets: return self.m.pc
            if hook: hook(self)
            self.step()
        return None

    def call(self, addr, limit=5000, **regs):
        for k, v in regs.items(): setattr(self.m, k, v)
        self.m.sp = 0xEFFC
        self.ram[0xEFFC], self.ram[0xEFFD] = 0x34, 0x12
        self.m.pc = addr; self.io.clear()
        return self.until({0x1234}, limit) is not None

def cold_boot(rom, key=None, **kw):
    """Boot up to JP F003 (start of disk boot). key answers the ROM error prompt."""
    t, text = Tiki(rom, **kw), bytearray()
    t.prompts = 0
    def hook(s):
        if s.m.pc == 0xF060: text.append(s.m.a)
        if s.m.pc == 0xF05D and key is not None:
            s.prompts += 1; s.m.a = key(s.prompts); s.m.pc = 0xF066
    ok = t.until({0xF003}, hook=hook) is not None
    return t, ok, bytes(text)
