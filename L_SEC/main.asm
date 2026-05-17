; ================================================================
; main.asm  -  L-SEC entry point and menu loop.
;
;   Course   : Computer Organization and Assembly Language (COAL)
;   Project  : Final Semester Project
;   Name     : Abdullah Asghar
;   Reg. No. : FA23-BCS-130
;   Section  : BCS-4A
;
; The cipher itself lives in cipher.asm, all display / hex
; helpers in io.asm and the file mode in fileio.asm. This file
; only owns the menu, the banner, and the shared data buffers
; (declared PUBLIC so the other modules can EXTERN them).
; ================================================================

INCLUDE Irvine32.inc
INCLUDE L_SEC.inc

INCLUDELIB Irvine32.lib
INCLUDELIB Kernel32.Lib
INCLUDELIB User32.Lib

; -- everything other modules need to see --
PUBLIC msgLen, keyLen, fileLen
PUBLIC plainBuf, keyBuf, fileBuf
PUBLIC hex_chars
PUBLIC ask_plain, ask_key

;================================================================
.data

banner       BYTE "==================================================", 0Dh,0Ah,
                  "   L-SEC : XOR + ROR Symmetric Encryption Utility",  0Dh,0Ah,
                  "   Abdullah Asghar   -   FA23-BCS-130   -   BCS-4A", 0Dh,0Ah,
                  "==================================================", 0Dh,0Ah, 0

menu_text    BYTE 0Dh,0Ah, "  Menu", 0Dh,0Ah
             BYTE "  -----", 0Dh,0Ah
             BYTE "   [1]  Encrypt + decrypt a string  (interactive demo)", 0Dh,0Ah
             BYTE "   [2]  Animated XOR walkthrough    (step by step)", 0Dh,0Ah
             BYTE "   [3]  Encrypt a file", 0Dh,0Ah
             BYTE "   [4]  Decrypt a file", 0Dh,0Ah
             BYTE "   [5]  Exit", 0Dh,0Ah, 0

ask_choice   BYTE 0Dh,0Ah, "   Your choice >> ", 0
bad_choice   BYTE          "   Pick 1 to 5.", 0Dh,0Ah, 0
bye_text     BYTE 0Dh,0Ah, "   Closing L-SEC. Have a good one.", 0Dh,0Ah, 0

; -- prompts (PUBLIC so io.asm / fileio.asm can re-use them) --
ask_plain    BYTE 0Dh,0Ah, "   Enter the message (up to 4096 chars) : ", 0
ask_key      BYTE          "   Enter the key     (1 .. 64 chars)    : ", 0

; -- section headers shown around the cipher output --
hdr_keyhex   BYTE 0Dh,0Ah, "   -- Key as raw bytes --", 0Dh,0Ah, 0
hdr_hex      BYTE 0Dh,0Ah, "   -- Cipher text as HEX dump --", 0Dh,0Ah, 0
hdr_ascii    BYTE 0Dh,0Ah, "   -- Cipher text as ASCII (non printable shown as '.') --", 0Dh,0Ah, 0
hdr_dump     BYTE 0Dh,0Ah, "   -- CPU snapshot after encryption --", 0Dh,0Ah, 0
hdr_recover  BYTE 0Dh,0Ah, "   -- Recovered plain text after decryption --", 0Dh,0Ah, 0
hdr_walk     BYTE 0Dh,0Ah, "   -- XOR step-by-step (first 16 bytes) --", 0Dh,0Ah, 0

; hex lookup table - uppercase for readability of the nibbles.
; To go lowercase you just change the literal below; no other
; code change is needed because WriteByteHex indexes into this.
hex_chars    BYTE "0123456789ABCDEF"

msgLen       DWORD ?
keyLen       DWORD ?
fileLen      DWORD ?

;================================================================
.data?

plainBuf     BYTE (BUF_MAX + 1)  DUP(?)
keyBuf       BYTE (KEY_MAX + 1)  DUP(?)
fileBuf      BYTE  FILEBUF_MAX   DUP(?)

;================================================================
.code

;----------------------------------------------------------------
; main : show banner once, then loop on the menu until exit.
;----------------------------------------------------------------
main PROC
    call    Clrscr
    call    ColorBanner
    mov     edx, OFFSET banner
    call    WriteString
    call    ColorReset

menu_loop:
    call    ColorHeader
    mov     edx, OFFSET menu_text
    call    WriteString
    call    ColorReset

    call    ColorPrompt
    mov     edx, OFFSET ask_choice
    call    WriteString
    call    ColorReset

    call    ReadChar
    call    WriteChar              ; echo what the user pressed
    call    Crlf

    cmp     al, '1'
    je      do_string
    cmp     al, '2'
    je      do_walk
    cmp     al, '3'
    je      do_enc_file
    cmp     al, '4'
    je      do_dec_file
    cmp     al, '5'
    je      do_exit

    call    ColorWarn
    mov     edx, OFFSET bad_choice
    call    WriteString
    call    ColorReset
    jmp     menu_loop

do_string:
    call    RunStringDemo
    jmp     menu_loop

do_walk:
    call    RunAnimatedDemo
    jmp     menu_loop

do_enc_file:
    call    EncryptFile
    jmp     menu_loop

do_dec_file:
    call    DecryptFile
    jmp     menu_loop

do_exit:
    call    ColorOk
    mov     edx, OFFSET bye_text
    call    WriteString
    call    ColorReset
    exit
main ENDP

;----------------------------------------------------------------
; RunStringDemo
;   Full interactive cycle :  ask -> encrypt -> show ciphertext
;   in two views -> DumpRegs -> decrypt -> show recovered text.
;----------------------------------------------------------------
RunStringDemo PROC
    pushad

    ; -- ask for plain text (ReadStringSafe re-prompts if empty) --
    mov     edx, OFFSET plainBuf
    mov     ecx, BUF_MAX
    mov     ebx, OFFSET ask_plain
    call    ReadStringSafe
    mov     msgLen, eax

    ; -- ask for key --
    mov     edx, OFFSET keyBuf
    mov     ecx, KEY_MAX
    mov     ebx, OFFSET ask_key
    call    ReadStringSafe
    mov     keyLen, eax

    ; -- show the key as raw bytes so the user sees what they typed --
    call    ColorHeader
    mov     edx, OFFSET hdr_keyhex
    call    WriteString
    call    ColorReset
    call    ShowKeyHex
    call    Crlf

    ; -- encrypt in place: ESI = data, ECX = byte count --
    mov     esi, OFFSET plainBuf
    mov     ecx, msgLen
    call    EncryptStr

    ; -- hex view (always safe to print) --
    call    ColorHeader
    mov     edx, OFFSET hdr_hex
    call    WriteString
    call    ColorReset
    mov     esi, OFFSET plainBuf
    mov     ecx, msgLen
    call    DumpHexAscii

    ; -- raw view, but with non-printables replaced by '.' --
    call    ColorHeader
    mov     edx, OFFSET hdr_ascii
    call    WriteString
    call    ColorReset
    mov     esi, OFFSET plainBuf
    mov     ecx, msgLen
    call    WriteBufFiltered
    call    Crlf

    ; -- DumpRegs : the debug view the scope asks for --
    call    ColorHeader
    mov     edx, OFFSET hdr_dump
    call    WriteString
    call    ColorReset
    call    DumpRegs
    call    WaitMsg

    ; -- decrypt (ROL 3 then XOR) and show the recovered text --
    mov     esi, OFFSET plainBuf
    mov     ecx, msgLen
    call    DecryptStr

    call    ColorOk
    mov     edx, OFFSET hdr_recover
    call    WriteString
    call    ColorReset
    mov     edx, OFFSET plainBuf
    call    WriteString
    call    Crlf
    call    WaitMsg

    popad
    ret
RunStringDemo ENDP

;----------------------------------------------------------------
; RunAnimatedDemo
;   Same input flow but instead of mutating the buffer we walk
;   through it slowly and print every XOR step, so the user can
;   actually watch the cipher run.
;----------------------------------------------------------------
RunAnimatedDemo PROC
    pushad

    mov     edx, OFFSET plainBuf
    mov     ecx, BUF_MAX
    mov     ebx, OFFSET ask_plain
    call    ReadStringSafe
    mov     msgLen, eax

    mov     edx, OFFSET keyBuf
    mov     ecx, KEY_MAX
    mov     ebx, OFFSET ask_key
    call    ReadStringSafe
    mov     keyLen, eax

    call    ColorHeader
    mov     edx, OFFSET hdr_keyhex
    call    WriteString
    call    ColorReset
    call    ShowKeyHex
    call    Crlf

    call    ColorHeader
    mov     edx, OFFSET hdr_walk
    call    WriteString
    call    ColorReset
    call    AnimatedWalk

    call    WaitMsg
    popad
    ret
RunAnimatedDemo ENDP

END main
