# SPDX-License-Identifier: GPL-3.0-or-later
"""Run the ROM's own disk boot (F003) in emu.py, with the disk routines and the
keyboard replaced by stand-ins at their jump table addresses."""
from emu import Tiki

class Boot:
    """disks: {drive: boot sector}. keys: codes waiting; on_prompt(boot) runs when the ROM waits for a key."""
    def __init__(self, base, disks, result=0, keys=(), on_prompt=None):
        t = self.t = Tiki(b""); t.rom = base.rom
        t.ram[:] = base.ram; t.sysreg = base.sysreg
        t.ram[0xFFFE] = t.ram[0xFFFF] = result
        t.m.pc = 0xF003
        self.disks, self.keys, self.on_prompt = dict(disks), list(keys), on_prompt
        self.tries, self.reads, self.text, self.taken, self.stuck = [], [], bytearray(), [], False

    def hook(self, t):
        m, pc = t.m, t.m.pc
        if pc == 0xF060: self.text.append(m.a)
        if pc in (0xF030, 0xF01B, 0xF021, 0xF024):
            if pc == 0xF030: self.drive = m.c; self.tries.append(m.c)
            ok = self.drive in self.disks
            if pc == 0xF024:
                s = self.disks[self.drive]; self.reads.append(self.drive)
                t.ram[m.hl:m.hl + len(s)] = s
            m.bc, m.de, m.hl = 0x1234, 0x5678, 0x9ABC           # the real ones change these too
            if pc == 0xF030: m.f = 0 if ok else 1               # carry = no disk
            else: m.a, m.f = 0, 0x40
            m.pc = 0xF066                                       # RET
        elif pc == 0xF006:                                      # is a key waiting?
            m.a, m.f = (0xFF, 0) if self.keys else (0, 0x40); m.pc = 0xF066
        elif pc == 0xF05D:                                      # get a key
            if not self.keys:
                if self.on_prompt: self.on_prompt(self)
                if not self.keys: self.stuck = True; return
            self.taken.append(self.keys.pop(0)); m.a, m.f = self.taken[-1], 0; m.pc = 0xF066

    def run(self, limit=400_000):
        """True when the boot sector is run, False when the ROM waits for a key that never comes."""
        for _ in range(limit):
            if self.t.m.pc == 0xFB00: return True
            self.hook(self.t)
            if self.stuck: return False
            self.t.step()
        raise RuntimeError(f"boot neither ran nor asked, PC = {self.t.m.pc:04X}")

    def state(self):
        """What the boot sector can see when it starts."""
        m = self.t.m
        return (m.a, m.f, m.bc, m.de, m.hl, m.sp, self.t.sysreg, bytes(self.t.ram[0x80:0x100]), bytes(self.t.ram[0xFB00:0xFF00]))
