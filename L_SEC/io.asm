; ================================================================
; io.asm  -  display helpers, hex output, animated walk, safe input.
;
; Most procs in here take ESI = buffer ptr and ECX = byte count
; (same convention as the cipher procs). The colour wrappers
; just call SetTextColor with one of the C_* constants from
; L_SEC.inc and preserve EAX so callers don't get surprised.
; ================================================================

INCLUDE Irvine32.inc
INCLUDE L_SEC.inc

EXTERN msgLen   : DWORD
EXTERN keyLen   : DWORD
EXTERN plainBuf : BYTE
EXTERN keyBuf   : BYTE
EXTERN hex_chars: BYTE

;================================================================
.data

rss_warn     BYTE 0Dh,0Ah, "   You did not type anything, try again.", 0Dh,0Ah, 0

;================================================================
.code

;----------------------------------------------------------------
; Colour wrappers -- one line each, just so the call sites read
; "ColorPrompt / WriteString / ColorReset" instead of having
; raw SetTextColor calls scattered everywhere.
;----------------------------------------------------------------
ColorReset PROC
    push    eax
    mov     eax, C_DEFAULT
    call    SetTextColor
    pop     eax
    ret
ColorReset ENDP

ColorBanner PROC
    push    eax
    mov     eax, C_BANNER
    call    SetTextColor
    pop     eax
    ret
ColorBanner ENDP

ColorPrompt PROC
    push    eax
    mov     eax, C_PROMPT
    call    SetTextColor
    pop     eax
    ret
ColorPrompt ENDP

ColorHeader PROC
    push    eax
    mov     eax, C_HEADER
    call    SetTextColor
    pop     eax
    ret
ColorHeader ENDP

ColorOk PROC
    push    eax
    mov     eax, C_OK
    call    SetTextColor
    pop     eax
    ret
ColorOk ENDP

ColorWarn PROC
    push    eax
    mov     eax, C_WARN
    call    SetTextColor
    pop     eax
    ret
ColorWarn ENDP

ColorDim PROC
    push    eax
    mov     eax, C_DIM
    call    SetTextColor
    pop     eax
    ret
ColorDim ENDP

ColorHex PROC
    push    eax
    mov     eax, C_HEX
    call    SetTextColor
    pop     eax
    ret
ColorHex ENDP

;----------------------------------------------------------------
; WriteByteHex
;   Input  AL = byte to print.
;   Output: two hex chars (uppercase) using the hex_chars table.
;----------------------------------------------------------------
WriteByteHex PROC
    push    eax
    push    ebx

    movzx   ebx, al                 ; widen the byte for indexing.
                                    ; MOVZX is fine; XOR EBX,EBX + MOV BL,AL
                                    ; would also work and avoids the old
                                    ; MOVZX latency penalty on P4-era CPUs.
    push    ebx                     ; save the byte for the lower nibble

    shr     ebx, 4                  ; upper nibble (0..15)
    mov     al, hex_chars[ebx]
    call    WriteChar

    pop     ebx                     ; byte back
    and     ebx, 0Fh                ; lower nibble
    mov     al, hex_chars[ebx]
    call    WriteChar

    pop     ebx
    pop     eax
    ret
WriteByteHex ENDP

;----------------------------------------------------------------
; WriteDwordHex
;   Input  EAX = 32-bit value.
;   Output: 8 hex chars, most significant first. Used by the
;           xxd-style dump to print the offset column.
;----------------------------------------------------------------
WriteDwordHex PROC
    pushad
    mov     ebx, eax                ; keep the value in EBX, we rotate it
    mov     ecx, 8                  ; 8 nibbles
wdh_loop:
    rol     ebx, 4                  ; bring the next-highest nibble to the bottom
    mov     eax, ebx
    and     eax, 0Fh                ; isolate it
    push    ebx
    mov     ebx, eax
    mov     al, hex_chars[ebx]
    call    WriteChar
    pop     ebx
    dec     ecx                     ; DEC/JNZ instead of LOOP (LOOP is microcoded)
    jnz     wdh_loop
    popad
    ret
WriteDwordHex ENDP

;----------------------------------------------------------------
; WriteCharSafe
;   Input  AL = byte. Printable ASCII (32..126) goes through
;   WriteChar; anything else gets shown as '.' so a stray 0x07
;   does not beep the terminal and 0x08 does not backspace it.
;----------------------------------------------------------------
WriteCharSafe PROC
    push    eax
    cmp     al, 32
    jb      wcs_dot
    cmp     al, 126
    ja      wcs_dot
    jmp     wcs_show
wcs_dot:
    mov     al, '.'
wcs_show:
    call    WriteChar
    pop     eax
    ret
WriteCharSafe ENDP

;----------------------------------------------------------------
; WriteBufFiltered
;   Print ECX bytes from [ESI] one at a time using WriteCharSafe.
;   Used instead of WriteString on cipher output because the
;   ciphertext often contains 0 bytes that would cut WriteString
;   short.
;----------------------------------------------------------------
WriteBufFiltered PROC
    pushad
    test    ecx, ecx
    jz      wbf_done
wbf_loop:
    mov     al, [esi]
    call    WriteCharSafe
    inc     esi
    dec     ecx
    jnz     wbf_loop                ; DEC/JNZ -- same reason as everywhere else
wbf_done:
    popad
    ret
WriteBufFiltered ENDP

;----------------------------------------------------------------
; ShowKeyHex
;   Print the key as space-separated hex bytes. Useful for the
;   user to actually see what bytes their key is, e.g.
;       73 65 63 72 65 74         for "secret"
;----------------------------------------------------------------
ShowKeyHex PROC
    pushad
    mov     ecx, keyLen
    test    ecx, ecx
    jz      skh_done
    mov     esi, OFFSET keyBuf
    call    ColorHex
skh_loop:
    mov     al, ' '
    call    WriteChar
    mov     al, [esi]
    call    WriteByteHex
    inc     esi
    dec     ecx
    jnz     skh_loop
    call    ColorReset
skh_done:
    popad
    ret
ShowKeyHex ENDP

;----------------------------------------------------------------
; DumpHexAscii
;   xxd-style dump:
;       00000000:  68 65 6C 6C 6F 20 77 6F  72 6C 64                hello world
;   16 bytes per row, an extra space after byte 8 for visual
;   grouping, then an ASCII gutter on the right with non
;   printables shown as '.' via WriteCharSafe.
;
;   ESI = data ptr, ECX = total bytes.
;----------------------------------------------------------------
DumpHexAscii PROC
    pushad
    test    ecx, ecx
    jz      dha_done

    xor     ebx, ebx                ; EBX = running offset (also the value
                                    ;       printed in the offset column)
dha_row:
    ; bytes in this row = min(ECX, LINE_HEX)
    mov     edx, ecx
    cmp     edx, LINE_HEX
    jbe     dha_have_count
    mov     edx, LINE_HEX
dha_have_count:

    ; -- offset column --
    call    ColorDim
    mov     eax, ebx
    call    WriteDwordHex
    mov     al, ':'
    call    WriteChar
    mov     al, ' '
    call    WriteChar
    call    ColorReset

    ; remember row start so we can read the bytes again for the ASCII gutter
    push    esi
    push    edx

    ; -- hex slots (16 fixed slots, real bytes or padding) --
    xor     edi, edi                ; slot index 0..15
dha_slot:
    cmp     edi, LINE_HEX
    je      dha_slot_end

    mov     al, ' '
    call    WriteChar

    cmp     edi, edx
    jae     dha_pad                 ; out of real bytes -> pad

    call    ColorHex
    mov     al, [esi]
    call    WriteByteHex
    call    ColorReset
    inc     esi
    jmp     dha_slot_next

dha_pad:
    mov     al, ' '
    call    WriteChar
    mov     al, ' '
    call    WriteChar

dha_slot_next:
    cmp     edi, 7
    jne     dha_no_mid              ; extra space after the 8th byte
    mov     al, ' '
    call    WriteChar
dha_no_mid:
    inc     edi
    jmp     dha_slot

dha_slot_end:
    ; gap before the ASCII gutter
    mov     al, ' '
    call    WriteChar
    mov     al, ' '
    call    WriteChar

    ; -- ASCII gutter: re-read EDX bytes from the saved start --
    pop     edx                     ; bytes in this row
    pop     esi                     ; row start again
    xor     edi, edi
dha_ascii:
    cmp     edi, edx
    je      dha_ascii_end
    mov     al, [esi]
    call    WriteCharSafe
    inc     esi
    inc     edi
    jmp     dha_ascii
dha_ascii_end:

    call    Crlf

    ; advance: ESI is already at the next row start (ASCII loop advanced it)
    add     ebx, edx
    sub     ecx, edx
    test    ecx, ecx
    jnz     dha_row

dha_done:
    popad
    ret
DumpHexAscii ENDP

;----------------------------------------------------------------
; AnimatedWalk
;   For the first min(msgLen, WALK_LIMIT) bytes, print one line:
;       [03]  6C XOR 72 = 1E
;   with a small Delay between lines, so the user can watch the
;   cipher running. Does NOT mutate plainBuf -- it just shows
;   what the XOR step would produce.
;----------------------------------------------------------------
AnimatedWalk PROC
    pushad

    mov     ecx, msgLen
    cmp     ecx, WALK_LIMIT
    jbe     aw_have_count
    mov     ecx, WALK_LIMIT
aw_have_count:
    test    ecx, ecx
    jz      aw_done

    mov     esi, OFFSET plainBuf    ; ESI walks plain
    mov     edi, OFFSET keyBuf      ; EDI base of key
    xor     ebx, ebx                ; key index
    xor     edx, edx                ; display index (the [NN])

aw_loop:
    push    ecx                     ; save outer counter

    ; "  ["
    call    ColorDim
    mov     al, ' '
    call    WriteChar
    mov     al, ' '
    call    WriteChar
    mov     al, '['
    call    WriteChar
    call    ColorReset

    ; 2-digit decimal index (zero pad if < 10)
    push    eax
    mov     eax, edx
    cmp     eax, 10
    jae     aw_no_zero
    push    eax
    mov     al, '0'
    call    WriteChar
    pop     eax
aw_no_zero:
    call    WriteDec
    pop     eax

    call    ColorDim
    mov     al, ']'
    call    WriteChar
    mov     al, ' '
    call    WriteChar
    mov     al, ' '
    call    WriteChar
    call    ColorReset

    ; plain byte
    call    ColorHex
    mov     al, [esi]
    call    WriteByteHex
    call    ColorReset

    ; " XOR "
    mov     al, ' '
    call    WriteChar
    mov     al, 'X'
    call    WriteChar
    mov     al, 'O'
    call    WriteChar
    mov     al, 'R'
    call    WriteChar
    mov     al, ' '
    call    WriteChar

    ; key byte
    call    ColorHex
    mov     al, [edi + ebx]
    call    WriteByteHex
    call    ColorReset

    ; " = "
    mov     al, ' '
    call    WriteChar
    mov     al, '='
    call    WriteChar
    mov     al, ' '
    call    WriteChar

    ; result (does NOT write back -- this is read-only display)
    call    ColorOk
    mov     al, [esi]
    xor     al, [edi + ebx]
    call    WriteByteHex
    call    ColorReset

    call    Crlf

    ; small pause so the user can read the line forming
    mov     eax, ANIM_DELAY
    call    Delay

    ; advance
    inc     esi
    inc     edx
    inc     ebx
    cmp     ebx, keyLen
    jb      aw_no_wrap
    xor     ebx, ebx
aw_no_wrap:
    pop     ecx
    dec     ecx
    jnz     aw_loop

aw_done:
    popad
    ret
AnimatedWalk ENDP

;----------------------------------------------------------------
; ReadStringSafe
;   Wrapper around Irvine's ReadString that re-prompts when the
;   user just hits Enter without typing anything. The caller
;   never has to handle EAX = 0.
;
;   in : EDX = buffer pointer
;        ECX = max chars to read
;        EBX = pointer to a 0-terminated prompt string
;   out: EAX = chars actually read (always > 0)
;----------------------------------------------------------------
ReadStringSafe PROC
    push    esi
    push    edi
    mov     esi, edx                ; save buffer ptr
    mov     edi, ecx                ; save max chars

rss_again:
    ; show the prompt in yellow
    push    ebx
    mov     edx, ebx
    call    ColorPrompt
    call    WriteString
    call    ColorReset
    pop     ebx

    ; read into the saved buffer
    mov     edx, esi
    mov     ecx, edi
    call    ReadString              ; returns chars in EAX
    cmp     eax, 0
    jne     rss_got

    ; empty -> red warning and try again
    call    ColorWarn
    push    ebx
    mov     edx, OFFSET rss_warn
    call    WriteString
    pop     ebx
    call    ColorReset
    jmp     rss_again

rss_got:
    pop     edi
    pop     esi
    ret
ReadStringSafe ENDP

END
