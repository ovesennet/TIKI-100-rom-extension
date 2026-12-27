# Technical notes

About monitor ROM 2.03 W and the TIKI-100. The eight bugs in 2.03 W and their fixes are listed in [documentation.md](../documentation.md#bugs-fixed). Unless something else is said, the notes below hold for 2.04ar too.

## The bugs in more detail

ROM addresses are offsets in the chip, and the others are where the code runs.

1. **Key table, `F3A4`:** above index 287, the routine returned with `AF` still on the stack. Index 288 was let through and overwrote the byte at `F187`.
2. **Serial B error, `F4C2`:** the handler is a copy of the one for port A, and still used ports `06` and `04` instead of `07` and `05`.
3. **RAM error value, ROM `005F`:** it was XORed with the old contents of the memory. Bit 3 stuck at 0 could show `AD` instead of `08`. The value could also become 0, and then there was no message.
4. **ROM checksum, ROM `0078`:** a `CPL` turned a sum of `FF` into 0, which means "no error".
5. **Key after "ROM FEIL", `C0DD`:** with any key but Ctrl-G or F4, a jump went to itself for ever.
6. **Boot sector, `F222`:** it was run without any check, also when it was all `E5`.
7. **Insert line, `E5F5`:** the end address was 80h too low, and in the last column instead of at the end of the scan line. So the bottom scan line of the last text line did not move, and the one above lost its right edge. It shows with inverse text and characters 10 rows high.
8. **Delete line, `E646`:** on the last text line there is nothing to move, but the page counter started at 0 and ran 256 times. That copied over all of the memory.

## Boot sectors

- Disks that can boot start with `31` (TIKO), `F3` or `18`, and the second byte differs from the first.
- On data disks the whole boot sector is normally `E5`.

2.04ar therefore refuses a sector only if its first 128 bytes, the sector size of 90 KB disks, are all the same. It does not depend on which byte a boot sector starts with. A refused disk counts as a failed try, so the ROM goes on to the hard disk, and at last asks for a TIKI disk. A disk with other data in the boot sector is still run.

## Weaknesses

- **RAM test** (`0048`–`005B`): covers `4000`–`FFFF` only. Each cell gets one value (the low byte of the count), so a bit stuck at that value is missed. Each byte is read back at once, so address faults are missed.
- **Boot** (`F1F6`): 18 tries alternating floppy A and the hard disk. Floppy B is never tried. "Trykk B" accepts any key.
- **Floppy**: interrupts are off for the whole sector transfer, including the wait for the sector, so clock ticks are lost. There is no timeout if the controller gives neither DRQ nor an error.
- **Hard disk** (`F959`): waits for BUSY for ever. Ten tries, but no RESTORE between them. The write sends data without checking DRQ.
- **Console speed**, without wait states: a character takes 0.7 ms, and insert or delete line about 170 ms. For clearing and scrolling, see [documentation.md](../documentation.md#faster-clearing).
- **Insert and delete line** use `LDIR`/`LDDR`, 21 T-states a byte. An unrolled copy would be at most 17 % faster, and there is no free RAM for one.

## Useful details

- **Free space**: ROM `0DE5`–`10FF`, 795 bytes of assembler leftovers. `0DE5`–`0EE4` is copied to `F9E9`–`FAE8`; the rest is not copied.
- **Do not run code from the ROM with graphics memory on** (system register bit 3 = 1, bit 2 = 0). By the decoding PROM, the ROMs are then at `0000`–`3FFF` and graphics memory at `4000`–`BFFF`, as in MAME and the FPGA core. The manual's table says otherwise, and some emulators show graphics memory at `0000`–`7FFF` instead, so such code would crash there. The extension ROM's memory test uses that mode.
- **Extension hook** (`C044`): `LD A,(2000)`, and `CALL 2000` if it is `C3`. At that point the ROM is on, interrupts are off, `SP` = `FFFC`, the I/O chips and jump tables are set up, and the banner has not been printed.
- **RAM chips** (Noratom 29095-1, -3 and -4): main RAM is eight 64K × 1 chips, one per data bit. The schematic gives them no U numbers. Pin 14 of each goes to an input of U11: bits 0–7 to pins 2, 4, 6, 8, 17, 15, 13, 11. Graphics RAM is four 4416: even addresses are U130 (bits 0–3) and U131 (bits 4–7), odd ones U132 and U133.
- **Which drive TIKO uses**: its boot sector starts with `LD C,0` / `CALL F01B` (`LD C,4` on a hard disk), so it always goes on from drive 0, whichever drive the boot sector came from. TIKO itself uses the monitor for all disk access. The monitor sets the drive select bits in two places, `F576` and `F8D8`.
- **Programs with their own floppy code**: TIKO's `NYPLATE` and `RÅKOPI` set the drive select bits themselves, from `FFC8`. So do some demos and games that boot without TIKO.
- The copy to `E000` is 256 bytes too long, so the first 256 bytes of U9 end up at `EF00`–`EFFF`. TIKO does not use that page, but these games do: Asteroids Deluxe, Bomb Jack, Choplifter, Fjellflukt, Flappy and tikiplay.
- **Break at `RST 38h`**: `0038` jumps to `F198`. TIKO leaves both alone, but some games and demos that start without TIKO change them.
- **Screen saver**: with `E01D` non-zero, the palette goes black after about 24 minutes without output.
- **Clock**: CTC channel 3 uses prescaler 256 and constant 125. The ROM divides by 25 and by 5, which gives exactly one second if the CTC runs at 4 MHz (125 Hz).
- **Version number**: `F063` always returns DE = `0203`, probably the monitor version.
- **Keys with CTRL**: `/` boots again, GRAFIKK prints the screen, keypad `+` and `-` change how LOCK and GRAFIKK work, keypad `*` turns auto-repeat off and on. SHIFT+BRYT is a cold start. `/` and SHIFT+BRYT do nothing until a character key has been used.
- **Lamps**: the ROM uses system register bit 7 for LOCK and bit 5 for GRAFIKK.
- **Lamp at power-on**: 1 blink = OK, 2 = ROM error, 3 = RAM error, 4 = both.
