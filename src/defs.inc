; TIKI-100 monitor ROM 2.03 W, reassemblable source.
; The code is (c) Per B. Jensen / Tiki-Data A/S. Names and comments are not original.
;
; Hardware ports, RAM variables and text codes.

; ---- Ports

KBD             equ 0x00        ; read: next keyboard column; write: back to column 0
DART_A_DATA     equ 0x04        ; serial A
DART_B_DATA     equ 0x05        ; serial B
DART_A_CTL      equ 0x06
DART_B_CTL      equ 0x07
GFX_MODE        equ 0x0C        ; bit 7 write palette, 5-4 mode, 3-0 palette entry
FDC_CMD         equ 0x10        ; FD1767: command, read: status
FDC_TRACK       equ 0x11
FDC_SECTOR      equ 0x12
FDC_DATA        equ 0x13
GFX_COLOUR      equ 0x14        ; RRRGGGBB, inverted
AY_REG          equ 0x16        ; sound chip: register number
AY_DATA         equ 0x17        ; and data. Register 14 = scroll
CTC_0           equ 0x18        ; serial A clock
CTC_1           equ 0x19        ; serial B clock
CTC_2           equ 0x1A
CTC_3           equ 0x1B        ; timer interrupt
SYSREG_PORT     equ 0x1C        ; system register, see below
HD_DATA         equ 0x20        ; hard disk card, WD1010
HD_PRECOMP      equ 0x21
HD_SECTOR       equ 0x23
HD_CYL_LO       equ 0x24
HD_CYL_HI       equ 0x25
HD_SDH          equ 0x26        ; sector size, drive, head
HD_CMD          equ 0x27        ; command, read: status

; System register bits (cleared by reset):
;   7 lamp LOCK, 0 = lit         3 graphics memory on
;   6 floppy motor               2 ROM off
;   5 lamp GRAFIKK, 0 = lit      1 floppy drive 1
;   4 single density             0 floppy drive 0

; ---- Memory

ROM_U9          equ 0x2000      ; second ROM socket; called at start-up if it holds a JP
FD_IDBUF        equ 0xFAF0      ; sector address from fd_read_address, 6 bytes
BOOTBUF         equ 0xFB00      ; the boot sector is read to and run at this address

INT_VECTORS     equ 0xFF00      ; interrupt vectors, 22 words (I = FF)
INT_STACK       equ 0xFF4A      ; top of the interrupt stack
INT_SP          equ 0xFF4C      ; SP of the interrupted program
BREAK_SP        equ 0xFF4E      ; SP at RST 38
KBD_STATE       equ 0xFF51      ; see below
KBD_MODE        equ 0xFF52      ; see below
KBD_MATRIX      equ 0xFF53      ; the matrix, 12 bytes, 1 = pressed
KBD_CHAR        equ 0xFF5F      ; character that waits or repeats
KBD_TIMER       equ 0xFF60      ; ticks to the next step
KBD_REPKEY      equ 0xFF61      ; its key number
KBD_KEY         equ 0xFF62      ; key number of the last change (column x 8 + bit)
FD_DRIVE        equ 0xFF65      ; drive in use, 1 or 2 (FF = none); FF66-67: their tracks (FF = unknown)
FD_STEP         equ 0xFF6A      ; step rate, bits 1-0 of the command
FD_MOTOR        equ 0xFF6C      ; seconds until the motor stops
FD_TRACK        equ 0xFF6D      ; track
FD_SECTOR       equ 0xFF6E      ; sector
FD_CMD          equ 0xFF6F      ; read or write command
FD_TRIES        equ 0xFF70      ; tries left
FD_BUF          equ 0xFF71      ; address of the data
FD_SELECT       equ 0xFF73      ; system register with the drive select bits
FD_FF_TRIES     equ 0xFF74      ; tries left for fd_find_format
FD_CURRENT      equ 0xFF75      ; drive for the format routines, 1 or 2
FD_FORMAT       equ 0xFF76      ; format: bits 1-0 size code, bit 7 no double steps
FD_SIDE         equ 0xFF77      ; bit 1: side. FF78-FF79: format of each drive
FD_NO_DOUBLE    equ 0xFF88      ; 1: no double steps
FD_RECORDS      equ 0xFF89      ; 128-byte records per sector
TICKS           equ 0xFF8C      ; 32-bit tick count, low word
TICKS_HI        equ 0xFF8E      ; and high word
DIV_25          equ 0xFF90      ; divides 125 Hz by 25
DIV_5           equ 0xFF91      ; and by 5
SECONDS         equ 0xFF92      ; seconds
KBQ_BUF         equ 0xFF95      ; keyboard queue, 16 bytes
KBQ             equ 0xFFA5      ; its count, in and out
SERA_BUF        equ 0xFFA8      ; serial A receive queue
SERB_BUF        equ 0xFFB8      ; serial B receive queue
SYSREG          equ 0xFFC8      ; copy of the system register
SERA_Q          equ 0xFFC9      ; count, in and out for serial A
SERB_Q          equ 0xFFCC      ; and for serial B
FD_OLD_SYSREG   equ 0xFFD0      ; system register before a drive change
FD_OLD_DRIVE    equ 0xFFD1      ; and the drive
FD_OLD_TRACK    equ 0xFFD2      ; track register before the step test
FREE_PTR        equ 0xFFD3      ; address of the first free byte after the monitor
STACK_TOP       equ 0xFFFC      ; the stack starts here; CTRL+/ leaves the interrupted address here
RAM_RESULT      equ 0xFFFE      ; 0 = RAM OK, else the bad bits; also set to FF by boot_disk
ROM_RESULT      equ 0xFFFF      ; 0 = ROM checksum OK

; KBD_STATE bits:
;   0 CTRL held                  4 a character key has been used since start-up
;   1 SHIFT held or locked       5 a character waits in KBD_CHAR
;   2 LOCK on                    6 last change: pressed
;   3 GRAFIKK on                 7 last change: a character key
; KBD_MODE bits:
;   2 LOCK works on letters only
;   3 GRAFIKK works only while held
;   4 no auto-repeat

; ---- Codes in texts

CH_END          equ 0x04        ; ends a text
CH_COLOUR       equ 0x06        ; next text colour
CH_BELL         equ 0x07
CH_LF           equ 0x0A
CH_CR           equ 0x0D
CH_NORMAL       equ 0x0F        ; back to normal text
CH_ESC          equ 0x1B
