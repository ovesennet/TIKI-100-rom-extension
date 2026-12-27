; Font. Runs at E753, right after the console code.
;
; Header, then one offset from "font" for each character, then the characters:
; width, number of rows, rows with the leftmost dot in bit 7. The cell is 6 x 10.
; con_draw_char draws all dots up to the last 1 in a row, whatever the width says.

font:
    defw font_end-font              ; size
    defb 0x20                       ; first character
    defb 0xE0                       ; number of characters
    defb 0                          ; ?
    defb 10                         ; probably the cell height

    defw glyph_20-font              ; 20 space
    defw glyph_21-font              ; 21 '!'
    defw glyph_22-font              ; 22 '"'
    defw glyph_23-font              ; 23 '#'
    defw glyph_24-font              ; 24 '$'
    defw glyph_25-font              ; 25 '%'
    defw glyph_26-font              ; 26 '&'
    defw glyph_27-font              ; 27 '''
    defw glyph_28-font              ; 28 '('
    defw glyph_29-font              ; 29 ')'
    defw glyph_2A-font              ; 2A '*'
    defw glyph_2B-font              ; 2B '+'
    defw glyph_2C-font              ; 2C ','
    defw glyph_2D-font              ; 2D '-'
    defw glyph_2E-font              ; 2E '.'
    defw glyph_2F-font              ; 2F '/'
    defw glyph_30-font              ; 30 '0'
    defw glyph_31-font              ; 31 '1'
    defw glyph_32-font              ; 32 '2'
    defw glyph_33-font              ; 33 '3'
    defw glyph_34-font              ; 34 '4'
    defw glyph_35-font              ; 35 '5'
    defw glyph_36-font              ; 36 '6'
    defw glyph_37-font              ; 37 '7'
    defw glyph_38-font              ; 38 '8'
    defw glyph_39-font              ; 39 '9'
    defw glyph_3A-font              ; 3A ':'
    defw glyph_3B-font              ; 3B ';'
    defw glyph_3C-font              ; 3C '<'
    defw glyph_3D-font              ; 3D '='
    defw glyph_3E-font              ; 3E '>'
    defw glyph_3F-font              ; 3F '?'
    defw glyph_40-font              ; 40 '@'
    defw glyph_41-font              ; 41 'A'
    defw glyph_42-font              ; 42 'B'
    defw glyph_43-font              ; 43 'C'
    defw glyph_44-font              ; 44 'D'
    defw glyph_45-font              ; 45 'E'
    defw glyph_46-font              ; 46 'F'
    defw glyph_47-font              ; 47 'G'
    defw glyph_48-font              ; 48 'H'
    defw glyph_49-font              ; 49 'I'
    defw glyph_4A-font              ; 4A 'J'
    defw glyph_4B-font              ; 4B 'K'
    defw glyph_4C-font              ; 4C 'L'
    defw glyph_4D-font              ; 4D 'M'
    defw glyph_4E-font              ; 4E 'N'
    defw glyph_4F-font              ; 4F 'O'
    defw glyph_50-font              ; 50 'P'
    defw glyph_51-font              ; 51 'Q'
    defw glyph_52-font              ; 52 'R'
    defw glyph_53-font              ; 53 'S'
    defw glyph_54-font              ; 54 'T'
    defw glyph_55-font              ; 55 'U'
    defw glyph_56-font              ; 56 'V'
    defw glyph_57-font              ; 57 'W'
    defw glyph_58-font              ; 58 'X'
    defw glyph_59-font              ; 59 'Y'
    defw glyph_5A-font              ; 5A 'Z'
    defw glyph_5B-font              ; 5B AE
    defw glyph_5C-font              ; 5C OE
    defw glyph_5D-font              ; 5D AA
    defw glyph_5E-font              ; 5E '^'
    defw glyph_5F-font              ; 5F '_'
    defw glyph_60-font              ; 60 '`'
    defw glyph_61-font              ; 61 'a'
    defw glyph_62-font              ; 62 'b'
    defw glyph_63-font              ; 63 'c'
    defw glyph_64-font              ; 64 'd'
    defw glyph_65-font              ; 65 'e'
    defw glyph_66-font              ; 66 'f'
    defw glyph_67-font              ; 67 'g'
    defw glyph_68-font              ; 68 'h'
    defw glyph_69-font              ; 69 'i'
    defw glyph_6A-font              ; 6A 'j'
    defw glyph_6B-font              ; 6B 'k'
    defw glyph_6C-font              ; 6C 'l'
    defw glyph_6D-font              ; 6D 'm'
    defw glyph_6E-font              ; 6E 'n'
    defw glyph_6F-font              ; 6F 'o'
    defw glyph_70-font              ; 70 'p'
    defw glyph_71-font              ; 71 'q'
    defw glyph_72-font              ; 72 'r'
    defw glyph_73-font              ; 73 's'
    defw glyph_74-font              ; 74 't'
    defw glyph_75-font              ; 75 'u'
    defw glyph_76-font              ; 76 'v'
    defw glyph_77-font              ; 77 'w'
    defw glyph_78-font              ; 78 'x'
    defw glyph_79-font              ; 79 'y'
    defw glyph_7A-font              ; 7A 'z'
    defw glyph_7B-font              ; 7B ae
    defw glyph_7C-font              ; 7C oe
    defw glyph_7D-font              ; 7D aa
    defw glyph_7E-font              ; 7E '~'
    defw glyph_7F-font              ; 7F
    defw glyph_80-font              ; 80
    defw glyph_81-font              ; 81
    defw glyph_82-font              ; 82
    defw glyph_83-font              ; 83
    defw glyph_84-font              ; 84
    defw glyph_85-font              ; 85
    defw glyph_86-font              ; 86
    defw glyph_none-font            ; 87
    defw glyph_88-font              ; 88
    defw glyph_89-font              ; 89
    defw glyph_none-font            ; 8A
    defw glyph_8B-font              ; 8B
    defw glyph_8C-font              ; 8C
    defw glyph_8D-font              ; 8D
    defw glyph_none-font            ; 8E
    defw glyph_none-font            ; 8F
    defw glyph_5B-font              ; 90
    defw glyph_5C-font              ; 91
    defw glyph_5D-font              ; 92
    defw glyph_7B-font              ; 93
    defw glyph_7C-font              ; 94
    defw glyph_7D-font              ; 95
    defw glyph_7E-font              ; 96
    defw glyph_97-font              ; 97
    defw glyph_98-font              ; 98
    defw glyph_none-font            ; 99
    defw glyph_none-font            ; 9A
    defw glyph_none-font            ; 9B
    defw glyph_9C-font              ; 9C
    defw glyph_9D-font              ; 9D
    defw glyph_none-font            ; 9E
    defw glyph_9F-font              ; 9F
    defw glyph_none-font            ; A0
    defw glyph_A1-font              ; A1
    defw glyph_60-font              ; A2
    defw glyph_A3-font              ; A3
    defw glyph_A4-font              ; A4
    defw glyph_none-font            ; A5
    defw glyph_A6-font              ; A6
    defw glyph_A7-font              ; A7
    defw glyph_none-font            ; A8
    defw glyph_none-font            ; A9
    defw glyph_AA-font              ; AA
    defw glyph_AB-font              ; AB
    defw glyph_AC-font              ; AC
    defw glyph_AD-font              ; AD
    defw glyph_AE-font              ; AE
    defw glyph_AF-font              ; AF
    defw glyph_B0-font              ; B0
    defw glyph_B1-font              ; B1
    defw glyph_B2-font              ; B2
    defw glyph_B3-font              ; B3
    defw glyph_B4-font              ; B4
    defw glyph_B5-font              ; B5
    defw glyph_B6-font              ; B6
    defw glyph_B7-font              ; B7
    defw glyph_B8-font              ; B8
    defw glyph_B9-font              ; B9
    defw glyph_none-font            ; BA
    defw glyph_none-font            ; BB
    defw glyph_BC-font              ; BC
    defw glyph_BD-font              ; BD
    defw glyph_BE-font              ; BE
    defw glyph_40-font              ; BF
    defw glyph_C0-font              ; C0
    defw glyph_C1-font              ; C1
    defw glyph_none-font            ; C2
    defw glyph_C3-font              ; C3
    defw glyph_C4-font              ; C4
    defw glyph_C5-font              ; C5
    defw glyph_none-font            ; C6
    defw glyph_none-font            ; C7
    defw glyph_none-font            ; C8
    defw glyph_none-font            ; C9
    defw glyph_none-font            ; CA
    defw glyph_none-font            ; CB
    defw glyph_none-font            ; CC
    defw glyph_CD-font              ; CD
    defw glyph_CE-font              ; CE
    defw glyph_CF-font              ; CF
    defw glyph_none-font            ; D0
    defw glyph_none-font            ; D1
    defw glyph_none-font            ; D2
    defw glyph_D3-font              ; D3
    defw glyph_D4-font              ; D4
    defw glyph_D5-font              ; D5
    defw glyph_none-font            ; D6
    defw glyph_none-font            ; D7
    defw glyph_none-font            ; D8
    defw glyph_none-font            ; D9
    defw glyph_DA-font              ; DA
    defw glyph_DB-font              ; DB
    defw glyph_DC-font              ; DC
    defw glyph_none-font            ; DD
    defw glyph_DE-font              ; DE
    defw glyph_none-font            ; DF
    defw glyph_E0-font              ; E0
    defw glyph_E1-font              ; E1
    defw glyph_E2-font              ; E2
    defw glyph_E3-font              ; E3
    defw glyph_E4-font              ; E4
    defw glyph_E5-font              ; E5
    defw glyph_E6-font              ; E6
    defw glyph_none-font            ; E7
    defw glyph_none-font            ; E8
    defw glyph_none-font            ; E9
    defw glyph_none-font            ; EA
    defw glyph_none-font            ; EB
    defw glyph_none-font            ; EC
    defw glyph_ED-font              ; ED
    defw glyph_EE-font              ; EE
    defw glyph_none-font            ; EF
    defw glyph_F0-font              ; F0
    defw glyph_none-font            ; F1
    defw glyph_none-font            ; F2
    defw glyph_F3-font              ; F3
    defw glyph_F4-font              ; F4
    defw glyph_F5-font              ; F5
    defw glyph_F6-font              ; F6
    defw glyph_none-font            ; F7
    defw glyph_none-font            ; F8
    defw glyph_F9-font              ; F9
    defw glyph_FA-font              ; FA
    defw glyph_FB-font              ; FB
    defw glyph_FC-font              ; FC
    defw glyph_none-font            ; FD
    defw glyph_FE-font              ; FE
    defw glyph_none-font            ; FF

glyph_20:                           ; 20 space
    defb 6, 1
    defb %00000000

glyph_21:                           ; 21 '!'
    defb 6, 7
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00000000
    defb %00100000

glyph_22:                           ; 22 '"'
    defb 6, 3
    defb %01010000
    defb %01010000
    defb %01010000

glyph_23:                           ; 23 '#'
    defb 6, 7
    defb %01010000
    defb %01010000
    defb %11111000
    defb %01010000
    defb %11111000
    defb %01010000
    defb %01010000

glyph_24:                           ; 24 '$'
    defb 6, 7
    defb %00100000
    defb %01111000
    defb %10100000
    defb %01110000
    defb %00101000
    defb %11110000
    defb %00100000

glyph_25:                           ; 25 '%'
    defb 6, 7
    defb %11000000
    defb %11001000
    defb %00010000
    defb %00100000
    defb %01000000
    defb %10011000
    defb %00011000

glyph_26:                           ; 26 '&'
    defb 6, 7
    defb %00100000
    defb %01010000
    defb %01010000
    defb %01100000
    defb %10101000
    defb %10010000
    defb %01101000

glyph_27:                           ; 27 '''
    defb 6, 3
    defb %00100000
    defb %00100000
    defb %01000000

glyph_28:                           ; 28 '('
    defb 6, 7
    defb %00010000
    defb %00100000
    defb %01000000
    defb %01000000
    defb %01000000
    defb %00100000
    defb %00010000

glyph_29:                           ; 29 ')'
    defb 6, 7
    defb %01000000
    defb %00100000
    defb %00010000
    defb %00010000
    defb %00010000
    defb %00100000
    defb %01000000

glyph_2A:                           ; 2A '*'
    defb 6, 6
    defb %00000000
    defb %00100000
    defb %10101000
    defb %01110000
    defb %10101000
    defb %00100000

glyph_2B:                           ; 2B '+'
    defb 6, 6
    defb %00000000
    defb %00100000
    defb %00100000
    defb %11111000
    defb %00100000
    defb %00100000

glyph_2C:                           ; 2C ','
    defb 6, 9
    defb %00000000
    defb %00000000
    defb %00000000
    defb %00000000
    defb %00000000
    defb %01100000
    defb %01100000
    defb %00100000
    defb %01000000

glyph_2D:                           ; 2D '-'
    defb 6, 4
    defb %00000000
    defb %00000000
    defb %00000000
    defb %01111000

glyph_2E:                           ; 2E '.'
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %00000000
    defb %00000000
    defb %00000000
    defb %01100000
    defb %01100000

glyph_2F:                           ; 2F '/'
    defb 6, 6
    defb %00000000
    defb %00001000
    defb %00010000
    defb %00100000
    defb %01000000
    defb %10000000

glyph_30:                           ; 30 '0'
    defb 6, 7
    defb %01100000
    defb %10010000
    defb %10010000
    defb %10010000
    defb %10010000
    defb %10010000
    defb %01100000

glyph_31:                           ; 31 '1'
    defb 6, 7
    defb %00100000
    defb %01100000
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00100000
    defb %01110000

glyph_32:                           ; 32 '2'
    defb 6, 7
    defb %01110000
    defb %10001000
    defb %00001000
    defb %00110000
    defb %01000000
    defb %10000000
    defb %11111000

glyph_33:                           ; 33 '3'
    defb 6, 7
    defb %11111000
    defb %00001000
    defb %00010000
    defb %00110000
    defb %00001000
    defb %10001000
    defb %01110000

glyph_34:                           ; 34 '4'
    defb 6, 7
    defb %00010000
    defb %00110000
    defb %01010000
    defb %10010000
    defb %11111000
    defb %00010000
    defb %00010000

glyph_35:                           ; 35 '5'
    defb 6, 7
    defb %11111000
    defb %10000000
    defb %11110000
    defb %00001000
    defb %00001000
    defb %10001000
    defb %01110000

glyph_36:                           ; 36 '6'
    defb 6, 7
    defb %00111000
    defb %01000000
    defb %10000000
    defb %11110000
    defb %10001000
    defb %10001000
    defb %01110000

glyph_37:                           ; 37 '7'
    defb 6, 7
    defb %11111000
    defb %00001000
    defb %00010000
    defb %00100000
    defb %01000000
    defb %01000000
    defb %01000000

glyph_38:                           ; 38 '8'
    defb 6, 7
    defb %01110000
    defb %10001000
    defb %10001000
    defb %01110000
    defb %10001000
    defb %10001000
    defb %01110000

glyph_39:                           ; 39 '9'
    defb 6, 7
    defb %01110000
    defb %10001000
    defb %10001000
    defb %01111000
    defb %00001000
    defb %00010000
    defb %11100000

glyph_3A:                           ; 3A ':'
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %01100000
    defb %01100000
    defb %00000000
    defb %01100000
    defb %01100000

glyph_3B:                           ; 3B ';'
    defb 6, 9
    defb %00000000
    defb %00000000
    defb %01100000
    defb %01100000
    defb %00000000
    defb %01100000
    defb %01100000
    defb %00100000
    defb %01000000

glyph_3C:                           ; 3C '<'
    defb 6, 7
    defb %00010000
    defb %00100000
    defb %01000000
    defb %10000000
    defb %01000000
    defb %00100000
    defb %00010000

glyph_3D:                           ; 3D '='
    defb 6, 5
    defb %00000000
    defb %00000000
    defb %11111000
    defb %00000000
    defb %11111000

glyph_3E:                           ; 3E '>'
    defb 6, 7
    defb %01000000
    defb %00100000
    defb %00010000
    defb %00001000
    defb %00010000
    defb %00100000
    defb %01000000

glyph_3F:                           ; 3F '?'
    defb 6, 7
    defb %01110000
    defb %10001000
    defb %00001000
    defb %00010000
    defb %00100000
    defb %00000000
    defb %00100000

glyph_40:                           ; 40 '@', BF
    defb 6, 7
    defb %01110000
    defb %10001000
    defb %10111000
    defb %10101000
    defb %10111000
    defb %10000000
    defb %01110000

glyph_41:                           ; 41 'A'
    defb 6, 7
    defb %00100000
    defb %01010000
    defb %10001000
    defb %10001000
    defb %11111000
    defb %10001000
    defb %10001000

glyph_42:                           ; 42 'B'
    defb 6, 7
    defb %11110000
    defb %10001000
    defb %10001000
    defb %11110000
    defb %10001000
    defb %10001000
    defb %11110000

glyph_43:                           ; 43 'C'
    defb 6, 7
    defb %01110000
    defb %10001000
    defb %10000000
    defb %10000000
    defb %10000000
    defb %10001000
    defb %01110000

glyph_44:                           ; 44 'D'
    defb 6, 7
    defb %11110000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %11110000

glyph_45:                           ; 45 'E'
    defb 6, 7
    defb %11111000
    defb %10000000
    defb %10000000
    defb %11110000
    defb %10000000
    defb %10000000
    defb %11111000

glyph_46:                           ; 46 'F'
    defb 6, 7
    defb %11111000
    defb %10000000
    defb %10000000
    defb %11110000
    defb %10000000
    defb %10000000
    defb %10000000

glyph_47:                           ; 47 'G'
    defb 6, 7
    defb %01110000
    defb %10001000
    defb %10000000
    defb %10000000
    defb %10011000
    defb %10001000
    defb %01111000

glyph_48:                           ; 48 'H'
    defb 6, 7
    defb %10001000
    defb %10001000
    defb %10001000
    defb %11111000
    defb %10001000
    defb %10001000
    defb %10001000

glyph_49:                           ; 49 'I'
    defb 6, 7
    defb %01110000
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00100000
    defb %01110000

glyph_4A:                           ; 4A 'J'
    defb 6, 7
    defb %00001000
    defb %00001000
    defb %00001000
    defb %00001000
    defb %00001000
    defb %10001000
    defb %01110000

glyph_4B:                           ; 4B 'K'
    defb 6, 7
    defb %10001000
    defb %10010000
    defb %10100000
    defb %11000000
    defb %10100000
    defb %10010000
    defb %10001000

glyph_4C:                           ; 4C 'L'
    defb 6, 7
    defb %10000000
    defb %10000000
    defb %10000000
    defb %10000000
    defb %10000000
    defb %10000000
    defb %11111000

glyph_4D:                           ; 4D 'M'
    defb 6, 7
    defb %10001000
    defb %11011000
    defb %10101000
    defb %10101000
    defb %10001000
    defb %10001000
    defb %10001000

glyph_4E:                           ; 4E 'N'
    defb 6, 7
    defb %10001000
    defb %10001000
    defb %11001000
    defb %10101000
    defb %10011000
    defb %10001000
    defb %10001000

glyph_4F:                           ; 4F 'O'
    defb 6, 7
    defb %01110000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %01110000

glyph_50:                           ; 50 'P'
    defb 6, 7
    defb %11110000
    defb %10001000
    defb %10001000
    defb %11110000
    defb %10000000
    defb %10000000
    defb %10000000

glyph_51:                           ; 51 'Q'
    defb 6, 7
    defb %01110000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %10101000
    defb %10010000
    defb %01101000

glyph_52:                           ; 52 'R'
    defb 6, 7
    defb %11110000
    defb %10001000
    defb %10001000
    defb %11110000
    defb %10100000
    defb %10010000
    defb %10001000

glyph_53:                           ; 53 'S'
    defb 6, 7
    defb %01110000
    defb %10001000
    defb %10000000
    defb %01110000
    defb %00001000
    defb %10001000
    defb %01110000

glyph_54:                           ; 54 'T'
    defb 6, 7
    defb %11111000
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00100000

glyph_55:                           ; 55 'U'
    defb 6, 7
    defb %10001000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %01110000

glyph_56:                           ; 56 'V'
    defb 6, 7
    defb %10001000
    defb %10001000
    defb %10001000
    defb %01010000
    defb %01010000
    defb %00100000
    defb %00100000

glyph_57:                           ; 57 'W'
    defb 6, 7
    defb %10001000
    defb %10001000
    defb %10001000
    defb %10101000
    defb %10101000
    defb %10101000
    defb %01010000

glyph_58:                           ; 58 'X'
    defb 6, 7
    defb %10001000
    defb %10001000
    defb %01010000
    defb %00100000
    defb %01010000
    defb %10001000
    defb %10001000

glyph_59:                           ; 59 'Y'
    defb 6, 7
    defb %10001000
    defb %10001000
    defb %01010000
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00100000

glyph_5A:                           ; 5A 'Z'
    defb 6, 7
    defb %11111000
    defb %00001000
    defb %00010000
    defb %00100000
    defb %01000000
    defb %10000000
    defb %11111000

glyph_5B:                           ; 5B AE, 90
    defb 6, 7
    defb %01111000
    defb %10100000
    defb %10100000
    defb %11110000
    defb %10100000
    defb %10100000
    defb %10111000

glyph_5C:                           ; 5C OE, 91
    defb 6, 7
    defb %01110000
    defb %10001000
    defb %10011000
    defb %10101000
    defb %11001000
    defb %10001000
    defb %01110000

glyph_5D:                           ; 5D AA, 92
    defb 6, 7
    defb %01110000
    defb %00100000
    defb %01010000
    defb %10001000
    defb %11111000
    defb %10001000
    defb %10001000

glyph_5E:                           ; 5E '^'
    defb 6, 3
    defb %00100000
    defb %01010000
    defb %10001000

glyph_5F:                           ; 5F '_'
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %00000000
    defb %00000000
    defb %00000000
    defb %00000000
    defb %11111000

glyph_60:                           ; 60 '`', A2
    defb 6, 3
    defb %00100000
    defb %00100000
    defb %00010000

glyph_61:                           ; 61 'a'
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %01110000
    defb %00001000
    defb %01111000
    defb %10001000
    defb %01111000

glyph_62:                           ; 62 'b'
    defb 6, 7
    defb %10000000
    defb %10000000
    defb %11110000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %11110000

glyph_63:                           ; 63 'c'
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %01111000
    defb %10000000
    defb %10000000
    defb %10000000
    defb %01111000

glyph_64:                           ; 64 'd'
    defb 6, 7
    defb %00001000
    defb %00001000
    defb %01111000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %01111000

glyph_65:                           ; 65 'e'
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %01110000
    defb %10001000
    defb %11111000
    defb %10000000
    defb %01110000

glyph_66:                           ; 66 'f'
    defb 6, 7
    defb %00010000
    defb %00100000
    defb %00100000
    defb %01110000
    defb %00100000
    defb %00100000
    defb %00100000

glyph_67:                           ; 67 'g'
    defb 6, 9
    defb %00000000
    defb %00000000
    defb %01111000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %01111000
    defb %00001000
    defb %01110000

glyph_68:                           ; 68 'h'
    defb 6, 7
    defb %10000000
    defb %10000000
    defb %11110000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %10001000

glyph_69:                           ; 69 'i'
    defb 6, 7
    defb %00100000
    defb %00000000
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00100000

glyph_6A:                           ; 6A 'j'
    defb 6, 9
    defb %00010000
    defb %00000000
    defb %00010000
    defb %00010000
    defb %00010000
    defb %00010000
    defb %00010000
    defb %01010000
    defb %00100000

glyph_6B:                           ; 6B 'k'
    defb 6, 7
    defb %01000000
    defb %01000000
    defb %01001000
    defb %01010000
    defb %01100000
    defb %01010000
    defb %01001000

glyph_6C:                           ; 6C 'l'
    defb 6, 7
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00010000

glyph_6D:                           ; 6D 'm'
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %11010000
    defb %10101000
    defb %10101000
    defb %10101000
    defb %10101000

glyph_6E:                           ; 6E 'n'
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %11110000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %10001000

glyph_6F:                           ; 6F 'o'
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %01110000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %01110000

glyph_70:                           ; 70 'p'
    defb 6, 9
    defb %00000000
    defb %00000000
    defb %11110000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %11110000
    defb %10000000
    defb %10000000

glyph_71:                           ; 71 'q'
    defb 6, 9
    defb %00000000
    defb %00000000
    defb %01111000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %01111000
    defb %00001000
    defb %00001000

glyph_72:                           ; 72 'r'
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %01011000
    defb %01100000
    defb %01000000
    defb %01000000
    defb %01000000

glyph_73:                           ; 73 's'
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %01111000
    defb %10000000
    defb %01110000
    defb %00001000
    defb %11110000

glyph_74:                           ; 74 't'
    defb 6, 7
    defb %00000000
    defb %00100000
    defb %01110000
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00010000

glyph_75:                           ; 75 'u'
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %01111000

glyph_76:                           ; 76 'v'
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %10001000
    defb %10001000
    defb %01010000
    defb %01010000
    defb %00100000

glyph_77:                           ; 77 'w'
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %10101000
    defb %01010000

glyph_78:                           ; 78 'x'
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %10001000
    defb %01010000
    defb %00100000
    defb %01010000
    defb %10001000

glyph_79:                           ; 79 'y'
    defb 6, 9
    defb %00000000
    defb %00000000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %01111000
    defb %00001000
    defb %01110000

glyph_7A:                           ; 7A 'z'
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %11111000
    defb %00010000
    defb %00100000
    defb %01000000
    defb %11111000

glyph_7B:                           ; 7B ae, 93
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %01110000
    defb %10101000
    defb %10111000
    defb %10100000
    defb %01110000

glyph_7C:                           ; 7C oe, 94
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %01110000
    defb %10011000
    defb %10101000
    defb %11001000
    defb %01110000

glyph_7D:                           ; 7D aa, 95
    defb 6, 7
    defb %01110000
    defb %00000000
    defb %01110000
    defb %00001000
    defb %01111000
    defb %10001000
    defb %01111000

glyph_7E:                           ; 7E '~', 96
    defb 6, 10
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00100000

glyph_7F:                           ; 7F
    defb 6, 10
    defb %11111100
    defb %11111100
    defb %11111100
    defb %11111100
    defb %11111100
    defb %11111100
    defb %11111100
    defb %11111100
    defb %11111100
    defb %11111100

glyph_80:                           ; 80
    defb 6, 7
    defb %01111000
    defb %01000000
    defb %01000000
    defb %01000000
    defb %01000000
    defb %01000000
    defb %01111000

glyph_81:                           ; 81
    defb 6, 6
    defb %00000000
    defb %10000000
    defb %01000000
    defb %00100000
    defb %00010000
    defb %00001000

glyph_82:                           ; 82
    defb 6, 7
    defb %11110000
    defb %00010000
    defb %00010000
    defb %00010000
    defb %00010000
    defb %00010000
    defb %11110000

glyph_83:                           ; 83
    defb 6, 7
    defb %00011000
    defb %00100000
    defb %00100000
    defb %01000000
    defb %00100000
    defb %00100000
    defb %00011000

glyph_84:                           ; 84
    defb 6, 7
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00000000
    defb %00100000
    defb %00100000
    defb %00100000

glyph_85:                           ; 85
    defb 6, 7
    defb %11000000
    defb %00100000
    defb %00100000
    defb %00010000
    defb %00100000
    defb %00100000
    defb %11000000

glyph_86:                           ; 86
    defb 6, 3
    defb %01000000
    defb %10101000
    defb %00010000

glyph_none:                         ; all characters without a shape
    defb 6, 1
    defb %00000000

glyph_88:                           ; 88
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %00100000
    defb %01000000
    defb %11111000
    defb %01000000
    defb %00100000

glyph_89:                           ; 89
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %01001000
    defb %00101000
    defb %11111000
    defb %00101000
    defb %01001000

glyph_8B:                           ; 8B
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %00100000
    defb %00100000
    defb %10101000
    defb %01110000
    defb %00100000

glyph_8C:                           ; 8C
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %00100000
    defb %01110000
    defb %11011000
    defb %01010000
    defb %01010000

glyph_8D:                           ; 8D
    defb 6, 8
    defb %00001000
    defb %00001000
    defb %00001000
    defb %00101000
    defb %01001000
    defb %11111000
    defb %01000000
    defb %00100000

glyph_97:                           ; 97
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %01010000
    defb %01010000
    defb %11011000
    defb %01110000
    defb %00100000

glyph_98:                           ; 98
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %00100000
    defb %00010000
    defb %11111000
    defb %00010000
    defb %00100000

glyph_9C:                           ; 9C
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %00100000
    defb %01110000
    defb %10101000
    defb %00100000
    defb %00100000

glyph_9D:                           ; 9D
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %11100000
    defb %11000000
    defb %10100000
    defb %00010000
    defb %00001000

glyph_9F:                           ; 9F
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %10010000
    defb %10100000
    defb %11111100
    defb %10100000
    defb %10010000

glyph_A1:                           ; A1
    defb 6, 7
    defb %00100000
    defb %01110000
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00100000
    defb %00100000

glyph_A3:                           ; A3
    defb 6, 7
    defb %00110000
    defb %01001000
    defb %01000000
    defb %11100000
    defb %01000000
    defb %01001000
    defb %11110000

glyph_A4:                           ; A4
    defb 6, 7
    defb %00000000
    defb %10001000
    defb %01110000
    defb %10001000
    defb %10001000
    defb %01110000
    defb %10001000

glyph_A6:                           ; A6
    defb 6, 7
    defb %11111000
    defb %10001000
    defb %01000000
    defb %00100000
    defb %01000000
    defb %10001000
    defb %11111000

glyph_A7:                           ; A7
    defb 6, 3
    defb %01100000
    defb %10010000
    defb %01100000

glyph_AA:                           ; AA
    defb 6, 5
    defb %00000000
    defb %00000000
    defb %00000000
    defb %00110000
    defb %00110000

glyph_AB:                           ; AB
    defb 6, 7
    defb %00100000
    defb %00100000
    defb %11111000
    defb %00100000
    defb %00100000
    defb %00000000
    defb %11111000

glyph_AC:                           ; AC
    defb 6, 10
    defb %11111100
    defb %10000000
    defb %10000000
    defb %10000000
    defb %10000000
    defb %10000000
    defb %10000000
    defb %10000000
    defb %10000000
    defb %10000000

glyph_AD:                           ; AD
    defb 6, 1
    defb %11111100

glyph_AE:                           ; AE
    defb 6, 1
    defb %10000000

glyph_AF:                           ; AF
    defb 6, 10
    defb %10000000
    defb %10000000
    defb %10000000
    defb %10000000
    defb %10000000
    defb %10000000
    defb %10000000
    defb %10000000
    defb %10000000
    defb %10000000

glyph_B0:                           ; B0
    defb 6, 5
    defb %01000000
    defb %10100000
    defb %10100000
    defb %10100000
    defb %01000000

glyph_B1:                           ; B1
    defb 6, 5
    defb %11000000
    defb %01000000
    defb %01000000
    defb %01000000
    defb %11100000

glyph_B2:                           ; B2
    defb 6, 5
    defb %11100000
    defb %00100000
    defb %01100000
    defb %10000000
    defb %11100000

glyph_B3:                           ; B3
    defb 6, 5
    defb %11100000
    defb %00100000
    defb %11100000
    defb %00100000
    defb %11100000

glyph_B4:                           ; B4
    defb 6, 5
    defb %10100000
    defb %10100000
    defb %11100000
    defb %00100000
    defb %00100000

glyph_B5:                           ; B5
    defb 6, 5
    defb %11100000
    defb %10000000
    defb %11100000
    defb %00100000
    defb %11100000

glyph_B6:                           ; B6
    defb 6, 5
    defb %01100000
    defb %10000000
    defb %11100000
    defb %10100000
    defb %11100000

glyph_B7:                           ; B7
    defb 6, 5
    defb %11100000
    defb %00100000
    defb %01000000
    defb %01000000
    defb %01000000

glyph_B8:                           ; B8
    defb 6, 5
    defb %11100000
    defb %10100000
    defb %11100000
    defb %10100000
    defb %11100000

glyph_B9:                           ; B9
    defb 6, 5
    defb %11100000
    defb %10100000
    defb %11100000
    defb %00100000
    defb %11000000

glyph_BC:                           ; BC
    defb 6, 6
    defb %00010000
    defb %00100000
    defb %01000000
    defb %11111000
    defb %00000000
    defb %11111000

glyph_BD:                           ; BD
    defb 6, 6
    defb %00000000
    defb %01000000
    defb %10101000
    defb %00010000
    defb %00000000
    defb %11111000

glyph_BE:                           ; BE
    defb 6, 6
    defb %01000000
    defb %00100000
    defb %00010000
    defb %11111000
    defb %00000000
    defb %11111000

glyph_C0:                           ; C0
    defb 6, 8
    defb %01110000
    defb %10001000
    defb %01100000
    defb %10010000
    defb %01001000
    defb %00110000
    defb %10001000
    defb %01110000

glyph_C1:                           ; C1
    defb 6, 7
    defb %00110000
    defb %01000000
    defb %00100000
    defb %01010000
    defb %10001000
    defb %11111000
    defb %10001000

glyph_C3:                           ; C3
    defb 6, 7
    defb %01010000
    defb %01111000
    defb %10000000
    defb %10000000
    defb %10000000
    defb %10000000
    defb %01111000

glyph_C4:                           ; C4
    defb 6, 7
    defb %01110000
    defb %01001000
    defb %01001000
    defb %11101000
    defb %01001000
    defb %01001000
    defb %01110000

glyph_C5:                           ; C5
    defb 6, 7
    defb %00010000
    defb %00100000
    defb %11111000
    defb %10000000
    defb %11110000
    defb %10000000
    defb %11111000

glyph_CD:                           ; CD
    defb 6, 7
    defb %11011000
    defb %01010000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %01110000

glyph_CE:                           ; CE
    defb 6, 9
    defb %10001000
    defb %10001000
    defb %11001000
    defb %10101000
    defb %10011000
    defb %10001000
    defb %10001000
    defb %00001000
    defb %00110000

glyph_CF:                           ; CF
    defb 6, 7
    defb %01110000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %01010000
    defb %11011000

glyph_D3:                           ; D3
    defb 6, 7
    defb %01010000
    defb %01111000
    defb %10000000
    defb %01110000
    defb %00001000
    defb %00001000
    defb %11110000

glyph_D4:                           ; D4
    defb 6, 7
    defb %11111000
    defb %00100000
    defb %00100000
    defb %01110000
    defb %00100000
    defb %00100000
    defb %00100000

glyph_D5:                           ; D5
    defb 6, 7
    defb %10001000
    defb %00000000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %01110000

glyph_DA:                           ; DA
    defb 6, 7
    defb %01010000
    defb %11111000
    defb %00010000
    defb %00100000
    defb %01000000
    defb %10000000
    defb %11111000

glyph_DB:                           ; DB
    defb 6, 7
    defb %10001000
    defb %00100000
    defb %01010000
    defb %10001000
    defb %11111000
    defb %10001000
    defb %10001000

glyph_DC:                           ; DC
    defb 6, 7
    defb %10001000
    defb %01110000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %01110000

glyph_DE:                           ; DE
    defb 6, 1
    defb %10001000

glyph_E0:                           ; E0
    defb 6, 7
    defb %01111000
    defb %10000100
    defb %10110100
    defb %10100100
    defb %10110100
    defb %10000100
    defb %01111000

glyph_E1:                           ; E1
    defb 6, 7
    defb %00010000
    defb %00100000
    defb %01110000
    defb %00001000
    defb %01111000
    defb %10001000
    defb %01111000

glyph_E2:                           ; E2
    defb 6, 9
    defb %00000000
    defb %00000000
    defb %01111000
    defb %10000000
    defb %10000000
    defb %10000000
    defb %01111000
    defb %00010000
    defb %00110000

glyph_E3:                           ; E3
    defb 6, 7
    defb %01010000
    defb %00100000
    defb %01111000
    defb %10000000
    defb %10000000
    defb %10000000
    defb %01111000

glyph_E4:                           ; E4
    defb 6, 7
    defb %01000000
    defb %01111000
    defb %00010000
    defb %01111000
    defb %10001000
    defb %10001000
    defb %01110000

glyph_E5:                           ; E5
    defb 6, 7
    defb %00100000
    defb %01000000
    defb %01110000
    defb %10001000
    defb %11111000
    defb %10000000
    defb %01110000

glyph_E6:                           ; E6
    defb 6, 7
    defb %01000000
    defb %00100000
    defb %01110000
    defb %10001000
    defb %11111000
    defb %10000000
    defb %01110000

glyph_ED:                           ; ED
    defb 6, 9
    defb %00000000
    defb %00000000
    defb %10010000
    defb %10010000
    defb %10010000
    defb %10010000
    defb %11111000
    defb %10000000
    defb %10000000

glyph_EE:                           ; EE
    defb 6, 9
    defb %00000000
    defb %00000000
    defb %11110000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %00001000
    defb %00110000

glyph_F0:                           ; F0
    defb 6, 7
    defb %00000000
    defb %00000000
    defb %11111000
    defb %10010000
    defb %10010000
    defb %10010000
    defb %10001000

glyph_F3:                           ; F3
    defb 6, 7
    defb %01010000
    defb %00100000
    defb %01111000
    defb %10000000
    defb %01110000
    defb %00001000
    defb %11110000

glyph_F4:                           ; F4
    defb 6, 7
    defb %00100000
    defb %01110000
    defb %00100000
    defb %01110000
    defb %00100000
    defb %00100000
    defb %00010000

glyph_F5:                           ; F5
    defb 6, 7
    defb %10001000
    defb %00000000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %01111000

glyph_F6:                           ; F6
    defb 6, 7
    defb %00100000
    defb %01000000
    defb %00000000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %01111000

glyph_F9:                           ; F9
    defb 6, 8
    defb %00110000
    defb %01001000
    defb %01110000
    defb %01001000
    defb %01001000
    defb %01001000
    defb %01110000
    defb %10000000

glyph_FA:                           ; FA
    defb 6, 7
    defb %01010000
    defb %00100000
    defb %11111000
    defb %00010000
    defb %00100000
    defb %01000000
    defb %11111000

glyph_FB:                           ; FB
    defb 6, 7
    defb %10001000
    defb %00000000
    defb %01110000
    defb %00001000
    defb %01111000
    defb %10001000
    defb %01111000

glyph_FC:                           ; FC
    defb 6, 7
    defb %10001000
    defb %00000000
    defb %01110000
    defb %10001000
    defb %10001000
    defb %10001000
    defb %01110000

glyph_FE:                           ; FE
    defb 6, 7
    defb %01001000
    defb %01001000
    defb %01001000
    defb %01001000
    defb %01001000
    defb %01001000
    defb %01001000
font_end:

; Leftovers to the end of the ROM.
    defb 0x40, 0x70, 0x88, 0xF8, 0x80, 0x70, 0x06, 0x07, 0x40, 0x20, 0x70, 0x88, 0xF8, 0x80
