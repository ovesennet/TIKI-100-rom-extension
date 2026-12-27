# TIKI-100 ROM upgrade

A new monitor ROM for the TIKI-100, based on 2.03 W, and an extension ROM for the empty socket U9.

Both work on a real TIKI-100 and on the ZX Spectrum Next.

- **All changes in detail, and how to use the new functions:** [documentation.md](documentation.md)
- **Using the ROMs on the ZX Spectrum Next:** the section [Using the ROMs on the ZX Spectrum Next](documentation.md#using-the-roms-on-the-zx-spectrum-next)
- **Memory map, entry points and technical notes:** [docs/rom-map.md](docs/rom-map.md) and [docs/technical-notes.md](docs/technical-notes.md)

## Fixed in the monitor ROM

The new ROM is version 2.04ar and goes in U10. These are all the changes from the original 2.03 W:

| # | What was wrong in 2.03 W | What 2.04ar does |
|---|---|---|
| 1 | A program that read or changed the key table with too high a number (above 287) crashed the machine or damaged the start-up code | Ignores such numbers |
| 2 | An error on serial port B was never cleared, because the ROM used port A's addresses | Clears the error on port B |
| 3 | "RAM FEIL" showed the wrong bits, and a memory error could go unreported | Shows exactly the bits that failed |
| 4 | One wrong checksum value (off by `FF`) was accepted as correct | Every wrong checksum gives "ROM FEIL", and the number shown is the checksum itself |
| 5 | After "ROM FEIL", most keys locked up the machine | Ignores other keys than Ctrl-G and F4, and waits for the next one |
| 6 | A data disk in drive A stopped the machine without a message at start-up | Does not run a disk with no system on it. Tries the hard disk, then asks for a TIKO disk |
| 7 | Insert line left a bit of the last text line behind, and cut off part of the one above | Moves all of the text correctly |
| 8 | Delete line on the last text line crashed the machine | Clears the line |

It also clears the screen faster (130 ms, before 193 ms) and scrolls faster (5.7 ms per line, before 8.0 ms).

The jump tables, variables and routine addresses that programs use are the same as in 2.03 W.

## Added by the extension ROM

The extension ROM is version 1.0.0 and goes in U9. It works with both 2.03 W and 2.04ar. Hold a key while the machine starts, until the text comes up:

| Key | Function | What it does |
|---|---|---|
| None | Start-up line | Shows the version and the keys below, and then the machine starts as usual |
| A | Start from floppy A | Tries only drive A |
| B | Start from floppy B | Tries only drive B. The two drives change places, so B becomes `A:`. ⚠ `NYPLATE` and `RÅKOPI` do not follow the change, see [Boot choice](documentation.md#boot-choice) |
| H | Start from the hard disk | Tries only the hard disk, even with a TIKO disk in A |
| K | Machine code monitor | Shows and changes memory and registers, reads and writes ports, and runs programs. Also starts when a program runs into `FF` (`RST 38h`) |
| M | Memory test | Tests all main and graphics memory in about 15 seconds, and tells which chip is bad. Also starts by itself if the monitor finds a memory error, unless one of the other keys is held |
| T | Test menu | The four tests and the game below |

| Test menu | What it does |
|---|---|
| 1 Keyboard | Shows the keyboard on the screen. Press every key once; it shows which are left, and finds keys that are dead or stuck |
| 2 Sound | The three sound channels one by one, noise, and all three together |
| 3 Picture | All levels of red, green and blue, and a fine 1024-dot pattern with a frame. Keys 1–4 choose the picture, RETURN goes back |
| 4 Memory | The same memory test as M |
| 5 ORMEN LANGE | A snake game with sound effects and nine levels. The arrow keys steer |

## Pictures

The screenshots are from MAME. They show version 0.7 of the extension ROM, which is the same as 1.0.0 except for the start-up line. Click a picture to see it in full size.

### At start-up

<table>
<tr>
<td width="50%" valign="top">
<a href="img/start-up-line.png"><img src="img/start-up-line.png" alt="Start-up line"></a><br>
The extension ROM adds the top line, with the keys you can hold. If you hold none, the machine starts as usual.
</td>
<td width="50%" valign="top">
<a href="img/start-floppy-b.png"><img src="img/start-floppy-b.png" alt="Start from floppy B"></a><br>
The two drives change places, and the yellow line warns that <code>NYPLATE</code> and <code>RÅKOPI</code> do not follow the change. The machine then waits for a key.
</td>
</tr>
<tr>
<td width="50%" valign="top">
<a href="img/start-hard-disk.png"><img src="img/start-hard-disk.png" alt="Start from the hard disk"></a><br>
TIKO's menu, started from the hard disk. MAME's own hard disk card does not work with these ROMs, so a script stood in for it here.
</td>
<td width="50%" valign="top">
<a href="img/data-disk.png"><img src="img/data-disk.png" alt="Data disk in drive A"></a><br>
Fix 6 in the first table. With 2.03 W, on the left, the machine just stops. 2.04ar asks for a TIKI disk, and B tries again.
</td>
</tr>
</table>

### Machine code monitor and memory test

<table>
<tr>
<td width="50%" valign="top">
<a href="img/machine-code-monitor.png"><img src="img/machine-code-monitor.png" alt="Machine code monitor"></a><br>
<code>D</code> shows memory, <code>E</code> writes a small program at <code>6000</code>, and <code>G</code> runs it. The program prints HEI, and then the registers are shown.
</td>
<td width="50%" valign="top">
<a href="img/stopped-program.png"><img src="img/stopped-program.png" alt="A stopped program"></a><br>
TIKO's menu ran into the byte <code>FF</code> at <code>0121</code>. The monitor shows the address and the registers. When the right byte is written back, the program can go on.
</td>
</tr>
<tr>
<td width="50%" valign="top">
<a href="img/memory-test.png"><img src="img/memory-test.png" alt="Memory test"></a><br>
The patterns on the screen are the test of the graphics memory. After that comes the main memory.
</td>
<td width="50%" valign="top">
<a href="img/memory-fault.png"><img src="img/memory-fault.png" alt="A bad memory chip"></a><br>
A fault was planted for this picture. The test tells the first bad address, the data bit, and which pin of U11 the bad chip is connected to.
</td>
</tr>
</table>

### Test menu

<table>
<tr>
<td width="50%" valign="top">
<a href="img/test-menu.png"><img src="img/test-menu.png" alt="Test menu"></a><br>
Four tests and a game. RETURN starts the machine from disk.
</td>
<td width="50%" valign="top">
<a href="img/keyboard-test.png"><img src="img/keyboard-test.png" alt="Keyboard test"></a><br>
Here 24 of the 91 keys have been pressed, and T is held down. The bottom line shows how many keys are left, and where the last new one is in the key matrix.
</td>
</tr>
<tr>
<td width="50%" valign="top">
<a href="img/sound-test.png"><img src="img/sound-test.png" alt="Sound test"></a><br>
The name of each sound comes up as it plays, so you can hear if one is missing.
</td>
<td width="50%" valign="top">
<a href="img/picture-colours.png"><img src="img/picture-colours.png" alt="Picture test: colours"></a><br>
Picture 1 of 4. The lower tones are only nearly grey, because the TIKI-100 has fewer levels of blue than of red and green.
</td>
</tr>
<tr>
<td width="50%" valign="top">
<a href="img/picture-red-green.png"><img src="img/picture-red-green.png" alt="Picture test: red and green"></a><br>
Picture 2 of 4. Every step should be visible. Picture 3, not shown here, has the four levels of blue, and white.
</td>
<td width="50%" valign="top">
<a href="img/picture-1024-dots.png"><img src="img/picture-1024-dots.png" alt="Picture test: 1024 dots"></a><br>
Picture 4 of 4. It shows if the monitor is sharp, and if it shows the whole picture. The grey half is single dots.
</td>
</tr>
<tr>
<td width="50%" valign="top">
<a href="img/ormen-lange.png"><img src="img/ormen-lange.png" alt="The game ORMEN LANGE"></a><br>
Level 5. The snake grows with each apple, and ten apples give a new level.
</td>
<td width="50%" valign="top">
<a href="img/ormen-lange-game-over.png"><img src="img/ormen-lange-game-over.png" alt="Game over"></a><br>
The snake ran into a wall, with a new record. Space starts a new game, and RETURN goes back to the game's first page.
</td>
</tr>
</table>

## Burning the ROMs

The rest of this page is about burning the ROMs for a real TIKI-100.

> A 27128 in U10 and a 27256 in U9 have worked in a real TIKI-100, without moving the jumper. The socket pins below are from the schematics, and other boards may differ. ⚠ The switch has not been tried in a real machine.

## Building

You need Python 3 and [z88dk](https://z88dk.org).

```
pip install -r tools/requirements.txt
python tools/build.py
```

Always burn the `.rom` files. The `.bin` files in `build/` are an intermediate step: `tikirom-new.bin` has the wrong checksum, and gives "ROM FEIL".

The original monitor ROM is © Per B. Jensen / Tiki-Data A/S. The source in `src/` and the ROM files made from it hold that code. See [Licence](#licence).

## Which file for which chip

Each socket takes a 28-pin EPROM. The TIKI-100 sees only 8 KB per socket, also when the chip is larger.

| Chip | Size | U10 (monitor) | U9 (extension) |
|---|---|---|---|
| 2764, 27C64 | 8 KB | `build/tikirom-new.rom` | `build/tikiext.rom` |
| 27128, 27C128 | 16 KB | `build/eprom/u10-new-27128.rom` | `build/eprom/u9-ext-27128.rom` |
| 27256, 27C256 | 32 KB | `build/eprom/u10-new-27256.rom` | `build/eprom/u9-ext-27256.rom` |

The extension ROM also works with the original 2.03 W in U10. So you can start with U9 only and leave U10 as it is.

In the programmer:

1. Choose the exact make and type of chip. The programming voltage differs between them.
2. Load the file as raw binary, from address 0. If only `.bin` files are listed, rename a copy.
3. Burn, and then verify.

## Larger chips

A 27128 or 27256 is a 2764 with one or two more address lines. They are on pins that a 2764 does not use for addresses:

| Pin | 2764 | 27128 | 27256 |
|---|---|---|---|
| 1 | Vpp: +5 V | Vpp: +5 V | Vpp: +5 V |
| 26 | Not used | A13 | A13 |
| 27 | PGM: +5 V | PGM: +5 V | A14 |
| 28 | +5 V | +5 V | +5 V |

The two pins choose which 8 KB of the chip is used, a *bank*. The files in the table above hold the same ROM in every bank, so the level on those pins does not matter.

**Check the board first**, with U9 empty. Pin 14 is ground:

- **Pins 1 and 27** should be at +5 V. The schematic does not show them. A 27256 does not need it on pin 27, but that pin must be connected to something, not left open.
- **Pin 26** goes to a jumper, shared by both sockets, that gives +5 V or address line A13. Either is fine for the files above, so leave the jumper as it is.

If pin 1 or 27 is not at +5 V, connect that pin of the chip to its pin 28, in the same way as pin 26 in the next section.

## A switch to choose between ROMs

With two different ROMs in one larger chip, a switch on pin 26 chooses between them. These files are made for that:

| File in `build/eprom/` | Switch closed (pin 26 low) | Switch open (pin 26 high) |
|---|---|---|
| `u10-switch-27128.rom`, `u10-switch-27256.rom` | 2.03 W, the original | 2.04ar, the new ROM |
| `u9-switch-27128.rom`, `u9-switch-27256.rom` | No extension, as with an empty socket | Extension ROM |

You can use one of them or both, each with its own switch. With both, 2.03 W and no extension is the same as the original machine.

### You need, for each chip

- a 27128 or 27256 (or 27C128, 27C256)
- a 28-pin IC socket, so you do not have to bend the pins of the chip
- a 10 kΩ resistor
- a small on/off switch, and two thin wires

### Wiring

```
                +5 V (pin 28)
                  |
                 [ ]  10 kΩ
                 [ ]
                  |
 pin 26 (A13) ----+-------- switch -------- ground (pin 14)
```

1. **Bend pin 26 of the extra socket straight out**, so that it does not go into the board. The other 27 pins go in as usual.
2. Solder the resistor between pin 26 and pin 28 of the extra socket.
3. Solder one wire to pin 26 and one to pin 14, and connect them to the switch.
4. **Before you put it in the machine**, measure on the extra socket without the chip. From pin 26 to pin 28: about 10 kΩ. From pin 26 to pin 14: 0 Ω with the switch closed, open with the switch open. From pin 28 to pin 14: no short, in either position.
5. Put the chip in the extra socket, and the extra socket in U10 or U9. The notch must point the same way as on the original chip. Check that nothing touches the parts around it, and that there is room above.

⚠ **Pin 26 must not touch the board's socket.** The jumper connects it to +5 V or to A13, which the processor and the other socket also use. A closed switch would short that to ground.

With a 27256, pin 27 does not matter with these files. It can go into the board as usual.

### Using it

**Turn the switch only when the machine is off.** The machine reads from the ROMs while it starts, and later whenever a program turns them on. If they change under it, it can crash.

To see which ROMs are in use, look at the start-up text. "Monitor - ver 2.03 W" or "Monitor - ver 2.04ar" is the monitor, and the line "Utvidelses-ROM …" above it comes only when the extension is on.

### Four ROMs in a 27256

A 27256 has room for four ROMs. That takes two switches: one on pin 26 as above, and the same again on pin 27, with its own resistor, and with pin 27 also bent out.

| Place in the file | Pin 27 (A14) | Pin 26 (A13) |
|---|---|---|
| First 8 KB | low | low |
| Second | low | high |
| Third | high | low |
| Fourth | high | high |

Low is a closed switch, high an open one. Join four 8 KB files in that order. In PowerShell, from the project folder:

```powershell
cmd /c "cd build && copy /b first.rom+second.rom+third.rom+fourth.rom eprom\u10-four-27256.rom"
```

All four must be made for the same socket: monitor ROMs for U10, extension ROMs for U9.

## Licence

- **The extension ROM and the tools** ([`ext/`](ext/) and [`tools/`](tools/)) are licensed under the **GNU General Public License version 3 or later** (`GPL-3.0-or-later`), see [ext/LICENSE](ext/LICENSE) and [tools/LICENSE](tools/LICENSE). `build/tikiext.rom` and the `u9-` files hold only code from `ext/`.
- **The monitor ROM** ([`src/`](src/), and the ROM files built from it) is not covered by that licence. The original code is © Per B. Jensen / Tiki-Data A/S.
