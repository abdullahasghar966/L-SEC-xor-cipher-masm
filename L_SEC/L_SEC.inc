; ================================================================
; L_SEC.inc - shared declarations for the L-SEC project.
;
; Every .asm file in this project does:
;     INCLUDE Irvine32.inc
;     INCLUDE L_SEC.inc
;
; This file lists the procs each module exports, the buffer
; size constants, and the colour combinations used for output.
; Actual data lives in main.asm and is brought in by EXTERN
; declarations inside the modules that need it.
; ================================================================

; -- Buffer sizes --------------------------------------------------
BUF_MAX       =  4096          ; max chars for an interactive message
KEY_MAX       =    64          ; max chars in a key
LINE_HEX      =    16          ; bytes per row in the hex dump
FILEBUF_MAX   = 65536          ; 64 KB - file ops use this buffer
WALK_LIMIT    =    16          ; how many bytes the animated walk shows
ANIM_DELAY    =   200          ; ms between animated walk steps

; -- Colour combinations (Irvine: foreground + background * 16) ---
; black,blue,green,cyan,red,magenta,brown,lightGray,gray,lightBlue,
; lightGreen,lightCyan,lightRed,lightMagenta,yellow,white -- all
; defined in Irvine32.inc, so include Irvine32.inc BEFORE this file.

C_DEFAULT  = white        + (black * 16)
C_BANNER   = lightMagenta + (black * 16)
C_PROMPT   = yellow       + (black * 16)
C_HEADER   = lightCyan    + (black * 16)
C_OK       = lightGreen   + (black * 16)
C_WARN     = lightRed     + (black * 16)
C_DIM      = lightGray    + (black * 16)
C_HEX      = lightBlue    + (black * 16)

; -- Cipher (cipher.asm) ------------------------------------------
EncryptStr      PROTO            ; XOR then ROR 3, in place
DecryptStr      PROTO            ; ROL 3 then XOR, in place

; -- Display helpers (io.asm) -------------------------------------
ColorReset      PROTO
ColorBanner     PROTO
ColorPrompt     PROTO
ColorHeader     PROTO
ColorOk         PROTO
ColorWarn       PROTO
ColorDim        PROTO
ColorHex        PROTO

WriteByteHex    PROTO            ; AL -> two hex chars
WriteDwordHex   PROTO            ; EAX -> 8 hex chars (used for offsets)
WriteCharSafe   PROTO            ; AL -> WriteChar, but '.' if not printable

DumpHexAscii    PROTO            ; xxd-style dump of msgLen bytes from plainBuf
WriteBufFiltered PROTO           ; like WriteString on plainBuf but null-safe and filtered
ShowKeyHex      PROTO            ; print keyBuf as space-separated hex bytes
AnimatedWalk    PROTO            ; step-by-step XOR display for first WALK_LIMIT bytes

ReadStringSafe  PROTO            ; ReadString wrapper with explicit bounds and re-prompt

; -- File ops (fileio.asm) ----------------------------------------
EncryptFile     PROTO
DecryptFile     PROTO
