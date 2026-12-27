; TIKI-100 monitor ROM, versions 2.03 W (the original) and 2.04ar, for socket U10.
; The code is (c) Per B. Jensen / Tiki-Data A/S. Names and comments are not original.
; Build: python tools/build.py
;
; With V203W defined this is exactly 2.03 W. Without it, it is 2.04ar. Each change is
; marked "ifdef V203W". The bug and fix numbers are those in documentation.md.
;
; The ROM holds blocks that run at other addresses than where they are stored.
; "phase" gives the code its run-time addresses; labels ending in _rom are ROM
; offsets.

    include "defs.inc"

    org 0
    include "reset.asm"             ; ROM 0000, runs there
    include "keyscan.asm"           ; ROM 00BA, runs there

init_rom:                           ; ROM 029B
    phase 0xC000
    include "init.asm"
init_end:
    dephase

monitor_rom:                        ; ROM 03FC
    phase 0xF000
monitor:
    include "monitor.asm"
monitor_end:
    dephase

    include "leftovers.asm"         ; ROM 0DE5
    assert checksum_byte == 0x0EFF, "tools/tikirom.py has the address of the checksum byte"

console_rom:                        ; ROM 1100
    phase 0xE000
console:
    include "console.asm"
    include "font.asm"
console_end:
    dephase

    include "fixed.inc"
