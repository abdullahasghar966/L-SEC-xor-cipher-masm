; ================================================================
; cipher.asm  -  the two cipher procs.
;
; Algorithm (per byte):
;     Encrypt :   c = ROR( p XOR k, 3 )
;     Decrypt :   p = ROL( c , 3 ) XOR k
;
; ROR is added after the XOR so the cipher is not just byte-wise
; XOR (which is too predictable). Decrypt has to undo the rotate
; first, then undo the XOR -- so encrypt and decrypt are NOT the
; same proc any more, unlike in the plain-XOR version.
;
; Calling convention for both procs :
;     ESI  -  pointer to the buffer to transform in place
;     ECX  -  number of bytes to process
;     (keyBuf / keyLen are global, accessed via EXTERN)
; All registers are preserved by pushad / popad.
; ================================================================

INCLUDE Irvine32.inc
INCLUDE L_SEC.inc

EXTERN keyBuf  : BYTE
EXTERN keyLen  : DWORD

.code

;----------------------------------------------------------------
; EncryptStr
;   ESI walks the data, EDI is the base of the key, EBX is the
;   current key index (wraps at keyLen), ECX counts bytes left.
;----------------------------------------------------------------
EncryptStr PROC
    pushad
    test    ecx, ecx
    jz      enc_done            ; empty buffer? nothing to do

    mov     edi, OFFSET keyBuf
    xor     ebx, ebx            ; key index starts at 0

enc_loop:
    mov     al, [esi]
    xor     al, [edi + ebx]     ; XOR with key[ebx]
    ror     al, 3               ; then rotate right by 3 -- the extra step
    mov     [esi], al

    inc     esi
    inc     ebx
    cmp     ebx, keyLen
    jb      enc_no_wrap
    xor     ebx, ebx            ; wrap key index back to start

enc_no_wrap:
    dec     ecx                 ; DEC/JNZ instead of LOOP -- LOOP is
    jnz     enc_loop            ; microcoded and slower on modern CPUs

enc_done:
    popad
    ret
EncryptStr ENDP

;----------------------------------------------------------------
; DecryptStr
;   Reverses EncryptStr step-for-step: rotate left by 3 first
;   (undoes the ROR), then XOR with the same key byte.
;----------------------------------------------------------------
DecryptStr PROC
    pushad
    test    ecx, ecx
    jz      dec_done

    mov     edi, OFFSET keyBuf
    xor     ebx, ebx

dec_loop:
    mov     al, [esi]
    rol     al, 3               ; undo the ROR from encryption first
    xor     al, [edi + ebx]     ; then undo the XOR
    mov     [esi], al

    inc     esi
    inc     ebx
    cmp     ebx, keyLen
    jb      dec_no_wrap
    xor     ebx, ebx

dec_no_wrap:
    dec     ecx
    jnz     dec_loop

dec_done:
    popad
    ret
DecryptStr ENDP

END
