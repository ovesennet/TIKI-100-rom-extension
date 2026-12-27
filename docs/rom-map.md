# Memory map and entry points

The same for 2.03 W and 2.04ar. The names are descriptions, not original labels. The commented source in `src/` has more detail.

## Blocks

| ROM | Runs at | Contents |
|---|---|---|
| `0000`–`00B9` | same | Reset, RAM test, ROM checksum, copy to RAM |
| `00BA`–`029A` | same | Keyboard scan, run from ROM inside the timer interrupt |
| `029B`–`03FB` | `C000` | One-time init, banner, error texts, init tables |
| `03FC`–`0DE4` | `F000`–`F9E8` | Resident monitor |
| `0DE5`–`10FF` | (`F9E9`) | Unused |
| `1100`–`1FFF` | `E000`–`EEFF` | Console driver, screen dump, font |

F000 block: ROM offset = address − `F000` + `03FC`. E000 block: address − `E000` + `1100`.

## Jump table F000

| Entry | Target | What |
|---|---|---|
| `F000` | `F187` | Cold start (back to ROM 0000) |
| `F003` | `F190` | Boot from disk |
| `F006` | `E023` | Console input status |
| `F009` | `E026` | Console input |
| `F00C` | `E029` | Console output |
| `F00F` | `F3F6` | Put a byte in a 16-byte queue |
| `F012`, `F015`, `F018` | `F2A4`, `F2AC`, `F2B8` | Serial B: input status, input, output |
| `F01B` | `F8FD` | Select drive in C (0–1 floppy, 4 and up hard disk) |
| `F01E` | `F92E` | Home |
| `F021` | `F968` | Seek to track BC |
| `F024` | `F978` | Read sector C to HL (bit 7 = side 1) |
| `F027` | `F9A0` | Write sector C from HL |
| `F02A` | `F364` | Is the key with code A pressed? |
| `F02D` | `F3A4` | Read or change key table entry DE (A = 0: read only) |
| `F030` | `F90F` | Find the disk format of drive C |
| `F033`, `F036`, `F039` | `F285`, `F28D`, `F299` | Serial A: input status, input, output |
| `F03C` | `E000` | Reset the console and screen |
| `F03F`, `F042` | `E003`, `E006` | Read / write a graphics byte at HL |
| `F045` | `E009` | Fill part of a graphics line |
| `F048` | `E012` | Scroll by IX+10 lines |
| `F04B`–`F050` | data | Font pointer (`F04B`), graphics mode (`F04D`), text width (`F04E`) and left margin (`F050`), the last two in 256-dot units. Filled in at start |
| `F051`, `F054` | `F3DB`, `F3E3` | Keyboard queue: status, get |
| `F057` | `E02C` | Cursor blink, called from the timer interrupt |
| `F05A` | `E02F` | Print the screen (Epson graphics) |
| `F05D`, `F060` | `F310`, `F322` | Console input / output, all registers saved |
| `F063` | `F336` | Read matrix positions with no key code (column 10 bit 7, column 11 bits 7–5) and column 12. Probably for a joystick |
| `F066` | – | `RET` |

`F067`–`F186`: three key tables of 96 bytes (normal, shift, control).

## Control codes (console output)

| Code | Handler | What |
|---|---|---|
| 01 | `E668` | Cursor off |
| 02 / 03 | `E093` / `E08E` | Palette black / restore |
| 04 / 05 | `E5C2` / `E5D1` | Clear line / clear to end of line |
| 06 | `E695` | Next text colour |
| 07 | `E6AA` | Bell |
| 08 / 18 | `E524` / `E506` | Cursor left / right |
| 09 | `E505` | Nothing (TAB is ignored) |
| 0A / 0B / 0C | `E570` / `E548` / `E579` | Line feed / down / scroll up |
| 0D | `E568` | Carriage return |
| 0E / 12 | `E677` / `E67F` | Underline / inverse |
| 0F | `E683` | Reset text attributes, colour and palette; cursor on |
| 10 / 11 | `E6A2` / `E69E` | Go to: next two bytes are row and column (with 11, both are sent with 20h added) |
| 14 / 1E | `E5EB` / `E62D` | Insert / delete line |
| 15 / 16 | `E673` / `E66E` | Alternative characters on / off |
| 17 | `E586` | Scroll down |
| 19 / 1A | `E59D` / `E5AA` | Clear screen / clear to end of screen |
| 1C / 1D | `E53A` / `E55F` | Up / home |
| 1F | `E6C8` | Send the screen size back as console input |

## Variables

| Address | What |
|---|---|
| `FF00`–`FF2B` | Interrupt vectors. `FF16` = CTC channel 3 = timer |
| `FF4A`, `FF4C`, `FF4E` | Top of interrupt stack, saved SP, SP at `RST 38h` |
| `FF51`, `FF52` | Keyboard state bits |
| `FF53`–`FF5E` | Key matrix, one byte per column |
| `FF6A` | Floppy step rate (0) |
| `FF6C` | Floppy motor countdown, seconds |
| `FF8C`–`FF8F` | 32-bit tick counter, 125 Hz, low word first |
| `FF92` | Seconds counter |
| `FF95`, `FFA5`–`FFA7` | Keyboard queue; count, in, out |
| `FFA8`, `FFC9`–`FFCB` | Serial A receive queue |
| `FFB8`, `FFCC`–`FFCE` | Serial B receive queue |
| `FFC8` | Copy of the system register (port 1C) |
| `FFD3` | Pointer to first free byte after the monitor (`F9E9`) |
| `FFFE`, `FFFF` | RAM and ROM test results from start-up |
| `E01D` | Screen saver on if not 0 |
| `F8FB` | Selected drive |
