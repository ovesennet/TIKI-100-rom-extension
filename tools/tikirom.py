# SPDX-License-Identifier: GPL-3.0-or-later
"""Shared helpers: load the original ROM, map ROM offsets to run-time addresses, checksum."""
import sys, zlib
from pathlib import Path

DEFAULT_ROM = Path(__file__).resolve().parents[1] / "build" / "tikirom-2.03w.rom"      # build.py checks that it is the original
CRC_203W = 0x79662476
CHECKSUM_BYTE = 0x0EFF   # ROM offset. In the unused area, not copied to RAM

# (ROM start, ROM end, run-time address, what)
BLOCKS = [
    (0x0000, 0x00BA, 0x0000, "reset, RAM test, ROM checksum, copy to RAM"),
    (0x00BA, 0x029B, 0x00BA, "keyboard scan, runs from ROM inside the timer interrupt"),
    (0x029B, 0x03FC, 0xC000, "one-time init, banner, RAM/ROM error text, init tables"),
    (0x03FC, 0x0DE5, 0xF000, "resident monitor: jump table, keyboard, serial, boot, floppy, hard disk"),
    (0x0DE5, 0x1100, 0xF9E9, "UNUSED: assembler leftovers (only up to 0EE4 is copied to RAM)"),
    (0x1100, 0x2000, 0xE000, "console driver, screen dump, font"),
]

def load(path=None):
    path = Path(path) if path else DEFAULT_ROM
    if not path.exists(): sys.exit(f"{path} not found: run python tools/build.py first")
    rom = path.read_bytes()
    if len(rom) != 8192:
        sys.exit(f"{path}: expected 8192 bytes, got {len(rom)}")
    return rom

def crc(rom): return zlib.crc32(rom) & 0xFFFFFFFF
def checksum(rom): return sum(rom[6:0x2000]) & 0xFF     # must be 0
def fix_checksum(rom):
    rom[CHECKSUM_BYTE] = 0
    rom[CHECKSUM_BYTE] = -checksum(rom) & 0xFF
