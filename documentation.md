# TIKI-100 monitor ROM 2.04ar and extension ROM 1.0.0

What the new monitor ROM does differently from the original 2.03 W, and how to use the extension ROM.

- Pictures, burning the ROMs, larger chips, and a switch to choose between ROMs: [README.md](README.md)
- Memory map, entry points and control codes: [docs/rom-map.md](docs/rom-map.md)
- Technical notes on the ROM and the machine: [docs/technical-notes.md](docs/technical-notes.md)

"ROM" addresses are offsets in the 8 KB chip. "Runs at" is where the code is when the machine runs it.

## The monitor ROM (socket U10)

Version **2.04ar**, built from `src/` as `build/tikirom-new.rom`.

### Version text

The start-up banner says "Monitor - ver 2.04ar" where the original says "Monitor - ver 2.03 W" (the six characters at ROM `0328`–`032D`). The version number that programs can read with `F063` is still `0203`, in case a program tests for it.

### Bugs fixed

| # | What was wrong in 2.03 W | What the new ROM does | ROM | Runs at |
|---|---|---|---|---|
| 1 | Reading or changing a key table entry (`F02D`) with an index above 287 crashed. Index 288 overwrote a byte of the cold start code. | Returns A = 0 and changes nothing when the index is above 287. | `07A0`–`07B6` | `F3A4`–`F3BA` |
| 2 | The error handler for serial port B used port A's addresses, so an error on B was not cleared. | Uses port B: control `07`, data `05`. | `08C9`, `08CB` | `F4CD`, `F4CF` |
| 3 | "RAM FEIL" showed the wrong bits, and a RAM error could go unreported. | Shows exactly the bits that failed. | `005F` | `005F` |
| 4 | A checksum that was off by `FF` counted as correct. | Every wrong checksum gives "ROM FEIL". The number after it is now the checksum itself; 2.03 W showed it with all bits inverted. | `0078` | `0078` |
| 5 | After "ROM FEIL", any key but Ctrl-G or F4 locked up the machine. | Other keys are ignored, and the ROM waits for the next one. | `0378` | `C0DD` |
| 6 | The boot sector was run without any check. A data disk in A made the machine stop without a message. | A sector whose first 128 bytes are all the same is not run. The ROM tries the hard disk, and at last shows "Sett inn en TIKI diskett og trykk B". | `05F2`–`0680` | `F1F6`–`F284` |
| 7 | Insert line (code `14`) left the bottom scan line of the last text line behind, and cut off the right edge of the one above it. | Moves whole scan lines, so all of the text follows. | `16EB`–`171C` | `E5EB`–`E61C` |
| 8 | Delete line (code `1E`) on the last text line crashed the machine: it copied over all of the memory. | Clears the last line, as it should. | `173E`–`1747` | `E63E`–`E647` |

The checksum byte at ROM `0EFF` also changes, so that the ROM still adds up to 0.

### Faster clearing

`v_gfxfill` (`F045`) and everything that clears the screen use a faster fill routine, at ROM `11E2`–`1225` (runs at `E0E2`–`E125`). It pushes eight bytes per round instead of two.

| Without wait states | 2.03 W | New ROM |
|---|---|---|
| Clear screen | 135 ms | 85 ms |
| Clear a line | 5.8 ms | 3.8 ms |
| Line feed that scrolls | 6.0 ms | 3.7 ms |

With the wait states of the real machine, measured in a simulator, clearing the screen goes from 193 to 130 ms and a line feed that scrolls from 8.0 to 5.7 ms.

The result is the same to the last byte. After a fill of 0 or 1 byte, DE (and B, for 0 bytes) can hold another value than before; for longer fills all registers are the same. A very short fill takes up to 73 T-states (18 µs) longer. Insert and delete line take as long as before, about 170 ms.

### What has not changed

- Every address in the jump tables, every variable, and the start address of every routine.
- What a boot sector finds when it starts: registers, stack and memory.
- The I/O of a normal cold boot, and the text on the screen apart from the version.

Labels that have moved inside a routine, in case a program jumps into the middle of one: `boot_failed` and `boot_flush` (fix 6), `con_insert_page` (fix 7), and those inside `gfx_fill` (faster clearing). No known program does.

## The extension ROM (socket U9)

Version **1.0.0**, built from `ext/` as `build/tikiext.rom`. It works with both the original 2.03 W and 2.04ar in U10, because 2.03 W already calls U9 at start-up if it finds a ROM there.

At each start it prints one line above the banner: "Utvidelses-ROM 1.0.0. Hold: A/B diskett, H harddisk, K monitor, M minne, T test". Hold one of those keys while the machine starts, until the text comes up:

| Key | What happens |
|---|---|
| A | Starts from floppy A only |
| B | Starts from floppy B only, after a warning and a key press |
| H | Starts from the hard disk only, even with a TIKO disk in A |
| K | Machine code monitor |
| M | Memory test |
| T | Test menu: keyboard, sound, picture, memory, and a game |
| None | As before: floppy A and the hard disk in turn |

### Boot choice

If there is no system on the chosen drive, it says "Fant ikke noe system der" after about 4 to 8 seconds, and the machine starts as if no key was held. With 2.03 W in U10, a data disk in A can then still stop the machine (bug 6).

The key you hold is not passed on to TIKO.

**Starting from B:** TIKO always uses drive 0 as `A:`. So the two drives change places: `A:` is the drive marked B, and `B:` is the drive marked A. This lasts until the machine is switched off, reset or cold started with SHIFT+BRYT. CTRL+/ starts from B again.

**⚠ Danger: `NYPLATE` and `RÅKOPI` do not follow the change.** They control the drives themselves, and still use the marks on the machine. After a start from B, `DIR B:` shows the disk in drive A, but `NYPLATE B:` formats the disk in drive B, the one you started from. The ROM cannot prevent this, so it shows a warning and waits for a key. It is safest to start from A before you format or copy whole disks.

Disks that start without TIKO, such as some games and demos, may have their own floppy code. They can fail when started from B.

### Machine code monitor

**To start it:** hold K while the machine starts. It also starts when a program runs into the byte `FF` (`RST 38h`), or jumps there by mistake, for example into empty memory. That works after every start, also in TIKO, without holding a key.

It replaces the old question "AVBRUTT, adr: … Fortsett (j/N)?". The address is still shown, with all the registers. `G` does what J did, and `X` what N did.

| Command | What it does |
|---|---|
| `D 100 1FF` | Shows memory from `100` to `1FF`. Without the last address: 16 lines. `D` alone goes on. Any key stops it |
| `E 100 3E 05` | Writes `3E 05` from address `100` |
| `E 100` | Shows one byte at a time. Type one or more new values, or RETURN to leave it and go on. `.` ends |
| `I 7` | Reads port 7 |
| `O 7 30` | Writes `30` to port 7 |
| `G 100` | Runs from `100`. `G` alone goes on where the program stopped |
| `R` | Shows the registers. `R HL 1234` changes one, `R HL' 1234` one of the alternate set |
| `X` | Starts the machine from disk |
| `?` | Help |

All numbers are hexadecimal. A wrong line gives `?`, and nothing is done.

- **Small programs:** write one with `E`, start it with `G`, and end it with `C9` (`RET`). It comes back with "Ferdig" and the registers. The stack is ready to use.
- **To stop a program at an address:** note the byte there and write `FF` instead. When it stops, write the byte back and type `G` with that address. `G` alone would skip the byte.
- **Memory:** `D` and `E` work on RAM, also at `0000`–`3FFF` under the ROMs. They do not show the ROMs or graphics memory.
- **Port `1C`–`1F`, the system register:** lamps, motor and drive change at once. Bit 3 (graphics memory) changes when the program goes on, and bit 2 (ROMs off) is always 1.
- **What a stop changes:** the text on the screen, colours and palette, the 256 bytes at `EF00`–`EFFF`, and two bytes of the program's stack. TIKO does not use `EF00`–`EFFF`, but some games do, such as Choplifter and Flappy, and may fail after `G`. The rest of memory is not touched.
- **When it cannot stop a program:** `RST 38h` jumps through the RAM at `0038`. A program that writes over that, or over the monitor at `F000`, does not get here. Several games do.

### Memory test

**To start it:** hold M while the machine starts, until the picture fills with patterns. It also starts by itself if the monitor's own RAM test found an error, unless one of the other keys is held.

It takes about 15 seconds and tests all 64 KB of main RAM and all 32 KB of graphics RAM. **Everything in memory is lost.** Afterwards, M tests again, and any other key restarts the machine. That restart does not test again by itself, so a machine with a small RAM error can still be used.

| On the screen | Meaning |
|---|---|
| Grafikkminne: FEIL i U133 | That graphics RAM chip, a 4416, is bad. The line is shown twice, half a letter apart, because a bad chip also damages the letters. |
| Hovedminne 4000-FFFF: FEIL, først i 5008 | Main RAM is bad. 5008 is the first bad address the test met. |
| Hovedminne 0000-3FFF: ikke testet | Main RAM is too bad to run this part from. |
| Feil i databit: 3 | The chip for data bit 3 is bad. Each main RAM chip holds one bit. |
| Kretsens pin 14 går til U11 pin: 8 | How to find that chip: its pin 14 is connected to this pin of U11. The schematic does not number the main RAM chips. |
| Alle bit har feil | Probably not the RAM chips, but what they share: U5 and U6 (addresses), or U11. |

If all four graphics chips are listed, look at what they share in the same way. Both lamps are lit if anything is wrong.

It finds bits stuck at 0 or 1, address faults, and data bits that affect each other. It uses registers only, no RAM, except for the part that tests `0000`–`3FFF`.

What it cannot do: the monitor must get as far as calling U9, and its start-up code runs from RAM at `C000`. If a main RAM chip is completely dead, the test never starts. The lamp still blinks three times.

### Test menu

**To start it:** hold T while the machine starts. Choose with 1 to 5; RETURN starts from disk as usual. Nothing is written to any disk.

**1 Tastatur.** The screen shows the Tiki's keyboard. Press every key, one at a time:

| On the screen | Meaning |
|---|---|
| White frame | Not tested yet |
| Yellow frame | Down now |
| Blue text without a frame | Works |
| Igjen: 12 | Keys left, of 91. The two SHIFT keys are connected together and count as one, so try both and see that they turn yellow |
| Sist: kolonne 3, bit 5 | Where the last key is in the key matrix. Keys that fail together often share a column or a bit, which points to that line rather than the keys |

- A key counts only when it is the only one down. If one press turns several keys yellow, those lines probably touch each other.
- A key that is down from the start turns yellow, but counts only after it has been let go. If it stays yellow, it is stuck.
- To stop early, hold any key for 3 seconds.
- Key combinations such as SHIFT+BRYT do nothing during the test.
- On the ZX Spectrum Next, the core turns the Next's own keyboard into Tiki keys, and not every Tiki key can be pressed alone there: the 18 keys of the numeric keypad are missing, and CTRL only comes together with another key. So the best result there is "Igjen: 19". A PS/2 keyboard has all the keys: keypad % and = are F9 and F10, and tab left is F8.

**2 Lyd.** One second each of sound channel A (440 Hz), B (554 Hz) and C (659 Hz), then noise, then all three channels. Listen for all five.

**3 Bilde.** Keys 1 to 4 show a picture, also straight from another picture. RETURN goes back to the list, and from there to the menu. The pictures:

1. The eight basic colours, with grey tones below. They are only nearly grey: the Tiki has 8 levels of red and green, but 4 of blue.
2. Eight levels of red, and eight of green.
3. Four levels of blue, and white.
4. 1024 dots across: a pattern of single dots, lines, and a frame at the very edge of the picture.

**4 Minne.** The memory test above. The machine restarts afterwards.

**5 Spill: ORMEN LANGE.** A snake game. Space starts it, and the arrow keys steer.

- Each apple makes the snake three cells longer, and gives as many points as the number of the level.
- Ten apples give a new level. Levels 2 to 5 each add two walls, and up to level 9 the snake gets faster, from about 0.16 to 0.07 seconds per cell. After level 9 comes level 9 again.
- The snake dies if it runs into a wall or itself.
- Up to two turns are remembered, so two quick key presses both count. A key held down counts once.
- Space stops the game until another key is pressed. RETURN goes back.
- Sounds: a new level, an apple, the crash (with noise), and a fanfare for a new record. The game goes on while they play.
- The record is kept until the machine restarts. Nothing is written to disk.

## Using the ROMs on the ZX Spectrum Next

The [TIKI-100 core for the ZX Spectrum Next](https://github.com/ovesennet/TIKI-Next-Core) reads its ROMs from the SD card at every start, from `c:/machines/tiki100/`. Which files it reads is set in `core.cfg` in that folder.

1. Install `core3.bit` and `TIKIHELP.BIN` from the core's `platform/zxnext_ks3/sdcard/machines/tiki100/`, always both from the same build. Flash `core3.bit` from the cores menu. An older core works with the new monitor ROM, but not with a ROM in U9.
2. Copy the ROMs to `c:/machines/tiki100/`:

   | File in `build/` | Name on the card | Socket |
   |---|---|---|
   | `tikirom-new.rom` | `TIKI204.ROM` | U10, monitor |
   | `tikiext.rom` | `TIKIEXT.ROM` | U9, extension |

3. In `core.cfg` there, change `resource=TIKI203W.ROM,0` to `resource=TIKI204.ROM,0`, and add the line `resource=TIKIEXT.ROM,12`. Keep the other lines.

Every file named in `core.cfg` must be on the card, or the core does not start. Leave `TIKI203W.ROM` there: to go back to the original, change the first line back and remove the `TIKIEXT.ROM` line. A changed ROM or `core.cfg` needs a new start of the core, but no flashing.

## The files

| File | What it is |
|---|---|
| `src/` | The monitor ROM as commented source. With `V203W` defined it assembles to exactly the original 2.03 W; without it, to 2.04ar. Each change is marked `ifdef V203W` … `else` … `endif`, with the number of the fix |
| `src/fixed.inc` | Stops the build if an address that programs or the extension ROM depend on has moved |
| `ext/tikiext.asm` | The extension ROM: start-up line and choice of key |
| `ext/bootsel.asm`, `ext/mcode.asm`, `ext/memtest.asm`, `ext/tester.asm`, `ext/game.asm` | Boot choice, machine code monitor, memory test, test menu and game |
| `tools/build.py` | Builds everything in `build/`, and checks that the 2.03 W it makes is exactly the original |
| `tools/check_bugs.py` | Shows each bug in 2.03 W, and checks that 2.04ar fixes it |
| `tools/check_fill.py` | Compares the fill routine and all control codes with 2.03 W, and shows the times |
| `tools/check_ext.py` | Tests all of the extension ROM with both monitor ROMs, also with faults in the memory chips and the keyboard |
| `tools/disasm.py` | Writes a full disassembly of a ROM |
| `tools/emu.py`, `tools/bootsim.py`, `tools/tikirom.py` | Used by the others: a small emulator, stand-ins for the disks, and shared helpers |

## Building and testing

You need Python 3, and z88dk with `z88dk-z80asm` on the path or in `C:\z88dk`.

```
pip install -r tools/requirements.txt
python tools/build.py
python tools/check_bugs.py
python tools/check_fill.py
python tools/check_ext.py
```

The checks run in a small emulator, which has no disk controllers, interrupts or wait states. So try a changed ROM in MAME, on the Next or in a real machine too.

The finished ROMs, in `build/`:

| File | Contents | CRC32 |
|---|---|---|
| `tikirom-2.03w.rom` | The original monitor ROM | `79662476` |
| `tikirom-new.rom` | Monitor ROM 2.04ar | `a0fb5b81` |
| `tikiext.rom` | Extension ROM 1.0.0 | `ccb6aa63` |
| `eprom/u10-new-27128.rom` | 2.04ar twice | `6eb48ee8` |
| `eprom/u10-new-27256.rom` | 2.04ar four times | `5b511307` |
| `eprom/u10-switch-27128.rom` | 2.03 W, 2.04ar | `3f52d4c2` |
| `eprom/u10-switch-27256.rom` | 2.03 W, 2.04ar, 2.03 W, 2.04ar | `cfda5d86` |
| `eprom/u9-ext-27128.rom` | Extension twice | `ac4425d5` |
| `eprom/u9-ext-27256.rom` | Extension four times | `b31aeb24` |
| `eprom/u9-switch-27128.rom` | Only `FF`, extension | `1194a985` |
| `eprom/u9-switch-27256.rom` | Only `FF`, extension, only `FF`, extension | `c83c673f` |

## Changing the ROM

Existing programs depend on more than the jump tables. To stay compatible:

1. Keep the jump tables at `F000`–`F066` and `E000`–`E031`.
2. Keep the addresses and meaning of the variables and buffers in `FF00`–`FFFF`, and of the console variables from `E00D` and `E400`.
3. Keep the run-time address of every routine, in case programs call it directly. `src/fixed.inc` checks this.
4. Keep the registers and flags that each entry point returns.
5. The ROM bytes `0006`–`1FFF` must add up to 0 (mod 256). `tools/build.py` sets the checksum byte.
6. Do not put permanent code in RAM from `F9E9`. The ROM gives that address to other software, at `FFD3`, as the first free byte.
7. Give a changed ROM a new version text.

For the extension ROM:

- It must start with `C3`, two bytes and `TIKIEXT`. The monitor looks for the `C3`, and the core for the Next for all of it.
- Code that prints must run from RAM with the ROMs off, because the graphics memory is then at `0000`–`7FFF`, on top of the ROMs.
- 138 of the 8192 bytes are free. The game takes about 1250.
