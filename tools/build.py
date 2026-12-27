# SPDX-License-Identifier: GPL-3.0-or-later
"""Assemble src/ twice and ext/ once into build/:
  tikirom-2.03w.rom  must be exactly the original, CRC32 79662476
  tikirom-new.rom    2.04ar; the checksum byte is set here
  tikiext.rom        extension ROM for socket U9
  eprom/             the same for larger chips, 27128 and 27256: see README.md
Usage: python build.py    Needs z88dk (z88dk-z80asm)."""
import os, shutil, subprocess, sys
from pathlib import Path
from tikirom import CRC_203W, crc, checksum, fix_checksum

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"

def assemble(name, *defines, folder="src", source="tikirom"):
    exe = shutil.which("z88dk-z80asm") or r"C:\z88dk\bin\z88dk-z80asm.exe"
    if not Path(exe).exists(): sys.exit("z88dk-z80asm not found (put it on PATH or in C:\\z88dk\\bin)")
    env = dict(os.environ); env.setdefault("ZCCCFG", r"C:\z88dk\lib\config")
    BUILD.mkdir(exist_ok=True)
    out = BUILD / f"{name}.bin"
    out.unlink(missing_ok=True)         # never report on an old build
    r = subprocess.run([exe, "-b", "-m", "-l", *defines, f"-O{BUILD}", f"-o{name}.bin", f"{source}.asm"], cwd=ROOT / folder, env=env)
    if r.returncode or not out.exists(): sys.exit(f"{name}: assembly failed")
    (BUILD / f"{source}.lis").replace(BUILD / f"{name}.lis")
    rom = bytearray(out.read_bytes())
    if len(rom) != 8192: sys.exit(f"{name}: {len(rom)} bytes, must be 8192")
    return rom

def save(name, rom):
    (BUILD / f"{name}.rom").write_bytes(rom)
    print(f"ok  build/{name}.rom: CRC32 {crc(rom):08x}, checksum {checksum(rom):02x}")

def save_eproms(old, new, ext):
    """Images for a 27128 (2 banks of 8 KB) and a 27256 (4 banks). The banks are chosen by pin 26
    (A13) and pin 27 (A14). Plain: the same in every bank, so those pins do not matter. Switch:
    pin 26 low or high chooses, and pin 27 does not matter."""
    empty = b"\xff" * 8192                          # what an empty U9 socket reads as
    (BUILD / "eprom").mkdir(exist_ok=True)
    for name, low, high in (("u10-new", new, new), ("u10-switch", old, new), ("u9-ext", ext, ext), ("u9-switch", empty, ext)):
        for chip, pairs in (("27128", 1), ("27256", 2)):
            data = (bytes(low) + bytes(high)) * pairs
            (BUILD / "eprom" / f"{name}-{chip}.rom").write_bytes(data)
            print(f"ok  build/eprom/{name}-{chip}.rom: {len(data)} bytes, CRC32 {crc(data):08x}")

if __name__ == "__main__":
    if len(sys.argv) > 1: sys.exit(__doc__)
    old = assemble("tikirom-2.03w", "-DV203W")
    if crc(old) != CRC_203W: sys.exit(f"FAIL: with V203W the CRC32 is {crc(old):08x}, must be {CRC_203W:08x}")
    save("tikirom-2.03w", old)
    new = assemble("tikirom-new")
    fix_checksum(new)
    save("tikirom-new", new)
    print(sum(a != b for a, b in zip(old, new)), "bytes differ")
    ext = assemble("tikiext", folder="ext", source="tikiext")
    (BUILD / "tikiext.rom").write_bytes(ext)
    print(f"ok  build/tikiext.rom: CRC32 {crc(ext):08x}")
    save_eproms(old, new, ext)
