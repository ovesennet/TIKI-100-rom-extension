# TIKI-100 ROM upgrade

Start with `README.md` and `documentation.md`, then `docs/technical-notes.md` and `docs/rom-map.md`.

- Do not commit ROM images: they are copyrighted. `src/` holds the same code as text.
- With `V203W` defined, `src/` must assemble to exactly the original 2.03 W (CRC32 79662476). Put changes in `ifdef V203W` … `else` … `endif`.
- Follow "Changing the ROM" in `documentation.md` for every ROM change.
- Keep `documentation.md` up to date: every change to the ROMs or the tools goes in there, with the new CRC32s.
- ROM offsets and run-time addresses differ. Say which one you mean.
- `tools/emu.py` is a simple emulator. Passing there is not proof for real hardware.

Tools (Python 3, `pip install -r tools/requirements.txt`):

- `python tools/build.py` – builds all ROMs in `build/` (needs z88dk). Run it before the checks
- `python tools/check_bugs.py` – shows the bugs in 2.03 W and tests the fixes (about 20 seconds)
- `python tools/check_fill.py` – compares the fill routine and all control codes with 2.03 W (about 10 seconds)
- `python tools/check_ext.py` – tests the extension ROM with both monitor ROMs (about 40 seconds)
- `python tools/disasm.py > listing.txt` – full disassembly
