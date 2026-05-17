; ================================================================
; fileio.asm  -  EncryptFile and DecryptFile.
;
; Same cipher as the interactive mode, just sourced from a file
; on disk instead of from ReadString. Uses Irvine's:
;     OpenInputFile     EDX = name ptr     ->  EAX = handle or -1
;     ReadFromFile      EAX = handle, EDX = buf, ECX = max
;                                         ->  EAX = bytes read
;     CreateOutputFile  EDX = name ptr     ->  EAX = handle or -1
;     WriteToFile       EAX = handle, EDX = buf, ECX = count
;                                         ->  EAX = bytes written
;     CloseFile         EAX = handle
;
; The whole file is slurped into fileBuf (64 KB), encrypted in
; place by calling EncryptStr (or DecryptStr), then written
; back out to the user-supplied output path.
; ================================================================

INCLUDE Irvine32.inc
INCLUDE L_SEC.inc

EXTERN keyBuf  : BYTE
EXTERN keyLen  : DWORD
EXTERN fileBuf : BYTE
EXTERN fileLen : DWORD
EXTERN ask_key : BYTE

;================================================================
.data

ask_in_file  BYTE 0Dh,0Ah, "   Path of the input file  : ", 0
ask_out_file BYTE          "   Path of the output file : ", 0

err_open_in  BYTE 0Dh,0Ah, "   ! Could not open the input file.",  0Dh,0Ah, 0
err_open_out BYTE 0Dh,0Ah, "   ! Could not create the output file.",0Dh,0Ah, 0
err_too_big  BYTE 0Dh,0Ah, "   ! File is larger than 64 KB. Use a smaller one.", 0Dh,0Ah, 0
err_empty    BYTE 0Dh,0Ah, "   ! That file is empty.", 0Dh,0Ah, 0

ok_enc       BYTE 0Dh,0Ah, "   File encrypted. Bytes written : ", 0
ok_dec       BYTE 0Dh,0Ah, "   File decrypted. Bytes written : ", 0

INVALID_HANDLE = -1

inFileName   BYTE 260 DUP(?)        ; MAX_PATH on Windows is 260
outFileName  BYTE 260 DUP(?)
inHandle     DWORD ?
outHandle    DWORD ?

;================================================================
.code

;----------------------------------------------------------------
; EncryptFile
;   Prompt for filenames + key, load input, EncryptStr in place,
;   write to output. All three prompts use the same safe reader.
;----------------------------------------------------------------
EncryptFile PROC
    pushad

    ; -- ask for input filename --
    mov     edx, OFFSET inFileName
    mov     ecx, 259
    mov     ebx, OFFSET ask_in_file
    call    ReadStringSafe

    ; -- open it --
    mov     edx, OFFSET inFileName
    call    OpenInputFile
    cmp     eax, INVALID_HANDLE
    je      enc_err_open_in
    mov     inHandle, eax

    ; -- slurp up to FILEBUF_MAX bytes --
    mov     edx, OFFSET fileBuf
    mov     ecx, FILEBUF_MAX
    call    ReadFromFile
    mov     fileLen, eax

    ; -- close input regardless of what we do next --
    mov     eax, inHandle
    call    CloseFile

    ; -- sanity checks on the read --
    cmp     fileLen, 0
    je      enc_err_empty
    cmp     fileLen, FILEBUF_MAX
    jae     enc_err_too_big         ; either truncated or way too big

    ; -- ask for key --
    mov     edx, OFFSET keyBuf
    mov     ecx, KEY_MAX
    mov     ebx, OFFSET ask_key
    call    ReadStringSafe
    mov     keyLen, eax

    ; -- ask for output filename --
    mov     edx, OFFSET outFileName
    mov     ecx, 259
    mov     ebx, OFFSET ask_out_file
    call    ReadStringSafe

    ; -- encrypt the buffer in place --
    mov     esi, OFFSET fileBuf
    mov     ecx, fileLen
    call    EncryptStr

    ; -- open output and write --
    mov     edx, OFFSET outFileName
    call    CreateOutputFile
    cmp     eax, INVALID_HANDLE
    je      enc_err_open_out
    mov     outHandle, eax

    mov     eax, outHandle
    mov     edx, OFFSET fileBuf
    mov     ecx, fileLen
    call    WriteToFile             ; returns bytes written in EAX

    push    eax                     ; save bytes-written for the report
    mov     eax, outHandle
    call    CloseFile
    pop     eax

    ; -- success message --
    push    eax
    call    ColorOk
    mov     edx, OFFSET ok_enc
    call    WriteString
    pop     eax
    call    WriteDec
    call    Crlf
    call    ColorReset
    call    WaitMsg
    jmp     enc_end

enc_err_open_in:
    call    ColorWarn
    mov     edx, OFFSET err_open_in
    call    WriteString
    call    ColorReset
    call    WaitMsg
    jmp     enc_end

enc_err_open_out:
    call    ColorWarn
    mov     edx, OFFSET err_open_out
    call    WriteString
    call    ColorReset
    call    WaitMsg
    jmp     enc_end

enc_err_empty:
    call    ColorWarn
    mov     edx, OFFSET err_empty
    call    WriteString
    call    ColorReset
    call    WaitMsg
    jmp     enc_end

enc_err_too_big:
    call    ColorWarn
    mov     edx, OFFSET err_too_big
    call    WriteString
    call    ColorReset
    call    WaitMsg
    jmp     enc_end

enc_end:
    popad
    ret
EncryptFile ENDP

;----------------------------------------------------------------
; DecryptFile
;   Same flow as EncryptFile, just calls DecryptStr instead of
;   EncryptStr so the ROL + XOR order undoes the encryption.
;----------------------------------------------------------------
DecryptFile PROC
    pushad

    mov     edx, OFFSET inFileName
    mov     ecx, 259
    mov     ebx, OFFSET ask_in_file
    call    ReadStringSafe

    mov     edx, OFFSET inFileName
    call    OpenInputFile
    cmp     eax, INVALID_HANDLE
    je      dec_err_open_in
    mov     inHandle, eax

    mov     edx, OFFSET fileBuf
    mov     ecx, FILEBUF_MAX
    call    ReadFromFile
    mov     fileLen, eax

    mov     eax, inHandle
    call    CloseFile

    cmp     fileLen, 0
    je      dec_err_empty
    cmp     fileLen, FILEBUF_MAX
    jae     dec_err_too_big

    mov     edx, OFFSET keyBuf
    mov     ecx, KEY_MAX
    mov     ebx, OFFSET ask_key
    call    ReadStringSafe
    mov     keyLen, eax

    mov     edx, OFFSET outFileName
    mov     ecx, 259
    mov     ebx, OFFSET ask_out_file
    call    ReadStringSafe

    mov     esi, OFFSET fileBuf
    mov     ecx, fileLen
    call    DecryptStr

    mov     edx, OFFSET outFileName
    call    CreateOutputFile
    cmp     eax, INVALID_HANDLE
    je      dec_err_open_out
    mov     outHandle, eax

    mov     eax, outHandle
    mov     edx, OFFSET fileBuf
    mov     ecx, fileLen
    call    WriteToFile

    push    eax
    mov     eax, outHandle
    call    CloseFile
    pop     eax

    push    eax
    call    ColorOk
    mov     edx, OFFSET ok_dec
    call    WriteString
    pop     eax
    call    WriteDec
    call    Crlf
    call    ColorReset
    call    WaitMsg
    jmp     dec_end

dec_err_open_in:
    call    ColorWarn
    mov     edx, OFFSET err_open_in
    call    WriteString
    call    ColorReset
    call    WaitMsg
    jmp     dec_end

dec_err_open_out:
    call    ColorWarn
    mov     edx, OFFSET err_open_out
    call    WriteString
    call    ColorReset
    call    WaitMsg
    jmp     dec_end

dec_err_empty:
    call    ColorWarn
    mov     edx, OFFSET err_empty
    call    WriteString
    call    ColorReset
    call    WaitMsg
    jmp     dec_end

dec_err_too_big:
    call    ColorWarn
    mov     edx, OFFSET err_too_big
    call    WriteString
    call    ColorReset
    call    WaitMsg
    jmp     dec_end

dec_end:
    popad
    ret
DecryptFile ENDP

END
