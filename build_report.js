// build_report.js — generates Project_Report.docx for L-SEC
// Run:   node build_report.js
// Output: D:\COAL_FA23-BCS-130_FinalProject\Project_Report.docx

const fs = require('fs');
const path = require('path');
const {
  Document, Packer, Paragraph, TextRun, AlignmentType, Footer, PageNumber,
  PageOrientation,
} = require(path.join(process.env.APPDATA, 'npm', 'node_modules', 'docx'));

// ---------- text-style helpers ----------
const FONT_BODY = "Times New Roman";
const FONT_CODE = "Consolas";

function body(text, opts = {}) {
  return new Paragraph({
    alignment: opts.align || AlignmentType.JUSTIFIED,
    spacing: { before: opts.before || 0, after: opts.after || 80, line: 260 },
    children: [new TextRun({
      text, font: FONT_BODY, size: 20,
      bold: !!opts.bold, italics: !!opts.italics,
    })],
  });
}

function heading(text) {
  return new Paragraph({
    alignment: AlignmentType.LEFT,
    spacing: { before: 160, after: 80, line: 240 },
    children: [new TextRun({
      text, font: FONT_BODY, size: 24, bold: true, color: "1F3864",
    })],
  });
}

function title(text) {
  return new Paragraph({
    alignment: AlignmentType.CENTER,
    spacing: { after: 60 },
    children: [new TextRun({ text, font: FONT_BODY, size: 30, bold: true })],
  });
}

function center(text, sz) {
  return new Paragraph({
    alignment: AlignmentType.CENTER,
    spacing: { after: 30, line: 220 },
    children: [new TextRun({ text, font: FONT_BODY, size: sz || 18 })],
  });
}

function codeLine(line) {
  return new Paragraph({
    alignment: AlignmentType.LEFT,
    spacing: { before: 0, after: 0, line: 200 },
    children: [new TextRun({
      text: line.length === 0 ? " " : line,
      font: FONT_CODE, size: 14, color: "1A1A1A",
    })],
  });
}

function codeBlock(blob) { return blob.split('\n').map(codeLine); }

function codeCaption(text) {
  return new Paragraph({
    alignment: AlignmentType.LEFT,
    spacing: { before: 80, after: 30 },
    children: [new TextRun({ text, font: FONT_BODY, size: 18, bold: true, italics: true })],
  });
}

// ---------- content ----------

const intro =
"L-SEC is a symmetric encryption utility written in x86 assembly using the Irvine32 library. It " +
"encrypts a message by XOR-ing each byte against a cycling key and rotating the result right by " +
"three bits, then writes the ciphertext back to the same memory address. Decryption reverses both " +
"operations on the same buffer. The program runs as a Windows console executable, presents a " +
"five-option menu, can encrypt either a typed string or a file on disk, and uses console colour and " +
"an animated step-by-step walkthrough mode to make the cipher visible. It was built as the " +
"fourth-semester final project for the Computer Organization and Assembly Language (COAL) course, " +
"and demonstrates register conventions, bitwise instructions, in-place memory operations, and " +
"modular assembly across multiple source files linked through a single Visual Studio 2022 project.";

const litreview =
"The idea behind XOR encryption goes back to Gilbert Vernam, who patented the technique in 1919 for " +
"use with teletype machines at AT&T. Claude Shannon proved in his 1949 paper Communication Theory " +
"of Secrecy Systems that the Vernam scheme, when used with a truly random key as long as the " +
"message and never reused, is unconditionally secure. This is the one-time pad result. The trouble " +
"in practice is that storing and distributing such long keys is impossible at scale, so real systems " +
"use a short key and stretch it. When a short key is simply repeated, as in L-SEC, the cipher " +
"becomes vulnerable to Kasiski examination: repeated plaintext patterns produce repeated cipher " +
"patterns, the gaps between them reveal the key length, and a frequency analysis on each " +
"key-aligned position then recovers the key byte by byte. Modern stream ciphers like ChaCha20 and " +
"RC4 still XOR the key stream into the plaintext as their final step; the difference is that they " +
"generate that stream through a complex pseudorandom process rather than by repeating a short key.";

const relatedwork =
"XOR-based obfuscation appears in many real systems. The traditional ZIP password format, save " +
"files in older video games, and basic ROM anti-tamper schemes all use repeating-key XOR. In " +
"education, CrypTool and most introductory cryptography courses begin with an XOR cipher because " +
"it cleanly isolates one bitwise operation. Within the COAL curriculum specifically, similar " +
"projects appear every semester, usually around either an XOR cipher or a Caesar shift. The Irvine " +
"textbook itself uses XOR examples in its chapter on bit manipulation. What L-SEC adds beyond a " +
"typical demo is the surrounding structure: a multi-file build with shared declarations through a " +
".inc header, file I/O with full error checking, an animated visualisation that pauses between " +
"steps so the user can watch the cipher form, a printable-byte filter that prevents the terminal " +
"from being corrupted by cipher output, and a coloured menu interface.";

const stateofart =
"Modern symmetric cryptography is dominated by the Advanced Encryption Standard, a block cipher " +
"standardised by NIST in 2001 with 128, 192, or 256-bit keys. AES is used in disk encryption " +
"products like BitLocker and FileVault, in TLS, and in most file encryption tools. For " +
"stream-cipher use cases ChaCha20 is now preferred where AES hardware acceleration is not " +
"available. Both ultimately mix their generated key stream into the plaintext using the same XOR " +
"operation L-SEC uses. Concern about quantum computing has pushed NIST to standardise post-quantum " +
"algorithms for asymmetric primitives; the symmetric ciphers AES and ChaCha20 only require doubled " +
"key sizes to retain their security margin. Outside cryptography, XOR underlies error-correcting " +
"codes, parity bits in memory and disks, the RAID 4 and 5 striping schemes, and the CRC checks " +
"used in network protocols. L-SEC implements the same primitive in the simplest possible form.";

const corefuncs1 =
"The source is split across four assembly files and one shared include. main.asm holds the entry " +
"point, the banner, the menu loop, the two demonstration procedures, and the data buffers " +
"(plainBuf at 4 KB, keyBuf at 64 bytes, fileBuf at 64 KB). It exports its data through PUBLIC " +
"declarations so the other modules can reach them via EXTERN.";

const corefuncs2 =
"cipher.asm contains EncryptStr and DecryptStr. Both procedures take a buffer pointer in ESI and a " +
"byte count in ECX, with the key accessed globally through keyBuf and keyLen. Encryption is XOR " +
"followed by ROR by 3 bits; decryption is ROL by 3 bits followed by XOR, in reverse order because " +
"rotate and XOR do not commute. The key index in EBX wraps back to zero whenever it reaches " +
"keyLen, and the loop terminates via DEC followed by JNZ rather than the LOOP instruction because " +
"DEC/JNZ is faster on modern processors.";

const corefuncs3 =
"io.asm holds the eight colour wrappers, the hex-printing helpers, the xxd-style hex dump, the " +
"printable filter, the animated walkthrough, and the safe input wrapper. WriteCharSafe replaces " +
"any byte outside the printable ASCII range with a period so the terminal cannot be corrupted by " +
"stray control characters. DumpHexAscii prints an eight-digit offset, sixteen hex bytes per row " +
"with a visual gap after the eighth byte, and an ASCII gutter on the right. AnimatedWalk shows " +
"the first sixteen XOR operations one per line with a 200 ms delay so the user can watch the " +
"cipher form on screen.";

const corefuncs4 =
"fileio.asm contains EncryptFile and DecryptFile. Both read a file using OpenInputFile and " +
"ReadFromFile, encrypt or decrypt the buffer in place by calling the cipher procedures, then " +
"write the result with CreateOutputFile and WriteToFile. All four error paths (cannot open input, " +
"empty file, file too big, cannot create output) display a red message and return to the menu " +
"without crashing.";

const conclusion =
"The cipher itself is fifteen instructions; most of the work in this project was the " +
"infrastructure that surrounds it. Reading input safely, displaying non-printable bytes without " +
"corrupting the terminal, splitting the code across files cleanly, and handling all the things " +
"that can go wrong during file I/O each took more thought than the cipher loop. The biggest " +
"practical lesson was that the register conventions and bitwise instructions the textbook spends " +
"chapters on are only a small fraction of even a small program. The cipher is not " +
"cryptographically secure because the key cycles; a few hundred bytes of typical English text can " +
"be broken in seconds through Kasiski examination. The project does not claim otherwise. What it " +
"demonstrates is the underlying primitive on which every modern symmetric cipher still ultimately " +
"depends.";

const refs = [
  "Irvine, K. R. (2014). Assembly Language for x86 Processors, 7th edition. Pearson.",
  "Stallings, W. (2017). Cryptography and Network Security: Principles and Practice, 7th edition. Pearson.",
  "Schneier, B. (1996). Applied Cryptography, 2nd edition. John Wiley and Sons.",
  "Shannon, C. E. (1949). Communication Theory of Secrecy Systems. Bell System Technical Journal, 28(4), 656-715.",
  "Bernstein, D. J. (2008). ChaCha, a variant of Salsa20. Workshop record of SASC, State of the Art of Stream Ciphers.",
  "National Institute of Standards and Technology. (2001). FIPS Publication 197: Advanced Encryption Standard.",
  "Microsoft Corporation. (2024). Microsoft Macro Assembler Reference (MASM). Microsoft Learn documentation.",
];

// ---------- code excerpts ----------

const incCode =
`; L_SEC.inc - shared declarations for the L-SEC project
BUF_MAX     =  4096
KEY_MAX     =    64
LINE_HEX    =    16
FILEBUF_MAX = 65536
WALK_LIMIT  =    16
ANIM_DELAY  =   200

C_DEFAULT = white        + (black * 16)
C_BANNER  = lightMagenta + (black * 16)
C_PROMPT  = yellow       + (black * 16)
C_HEADER  = lightCyan    + (black * 16)
C_OK      = lightGreen   + (black * 16)
C_WARN    = lightRed     + (black * 16)
C_DIM     = lightGray    + (black * 16)
C_HEX     = lightBlue    + (black * 16)

EncryptStr      PROTO        ; XOR then ROR 3, in place
DecryptStr      PROTO        ; ROL 3 then XOR, in place
ColorReset      PROTO
ColorBanner     PROTO
ColorPrompt     PROTO
ColorHeader     PROTO
ColorOk         PROTO
ColorWarn       PROTO
ColorDim        PROTO
ColorHex        PROTO
WriteByteHex    PROTO        ; AL -> two hex chars
WriteDwordHex   PROTO        ; EAX -> 8 hex chars
WriteCharSafe   PROTO        ; AL -> WriteChar or '.' if not printable
DumpHexAscii    PROTO        ; xxd-style dump
WriteBufFiltered PROTO
ShowKeyHex      PROTO
AnimatedWalk    PROTO
ReadStringSafe  PROTO
EncryptFile     PROTO
DecryptFile     PROTO`;

const cipherCode =
`INCLUDE Irvine32.inc
INCLUDE L_SEC.inc
EXTERN keyBuf : BYTE
EXTERN keyLen : DWORD
.code

EncryptStr PROC                  ; ESI = buf, ECX = count
    pushad
    test    ecx, ecx
    jz      enc_done
    mov     edi, OFFSET keyBuf
    xor     ebx, ebx             ; key index
enc_loop:
    mov     al, [esi]
    xor     al, [edi + ebx]      ; XOR with key[ebx]
    ror     al, 3                ; then rotate right by 3
    mov     [esi], al
    inc     esi
    inc     ebx
    cmp     ebx, keyLen
    jb      enc_no_wrap
    xor     ebx, ebx             ; wrap key index
enc_no_wrap:
    dec     ecx                  ; DEC/JNZ : faster than LOOP
    jnz     enc_loop
enc_done:
    popad
    ret
EncryptStr ENDP

DecryptStr PROC                  ; ROL 3 then XOR (reverse order)
    pushad
    test    ecx, ecx
    jz      dec_done
    mov     edi, OFFSET keyBuf
    xor     ebx, ebx
dec_loop:
    mov     al, [esi]
    rol     al, 3                ; undo ROR first
    xor     al, [edi + ebx]      ; then undo XOR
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
END`;

const mainCode =
`INCLUDE Irvine32.inc
INCLUDE L_SEC.inc
INCLUDELIB Irvine32.lib
INCLUDELIB Kernel32.Lib
INCLUDELIB User32.Lib
PUBLIC msgLen, keyLen, fileLen, plainBuf, keyBuf, fileBuf, hex_chars

.data
banner    BYTE "L-SEC : XOR + ROR  -  Abdullah Asghar  -  FA23-BCS-130", 0Dh,0Ah, 0
menu_text BYTE 0Dh,0Ah, "[1] Encrypt+Decrypt string  [2] Animated walk", 0Dh,0Ah
          BYTE "[3] Encrypt file  [4] Decrypt file  [5] Exit", 0Dh,0Ah, 0
hex_chars BYTE "0123456789ABCDEF"
msgLen    DWORD ?
keyLen    DWORD ?
fileLen   DWORD ?

.data?
plainBuf  BYTE (BUF_MAX + 1)  DUP(?)
keyBuf    BYTE (KEY_MAX + 1)  DUP(?)
fileBuf   BYTE  FILEBUF_MAX   DUP(?)

.code
main PROC
    call    Clrscr
    call    ColorBanner
    mov     edx, OFFSET banner
    call    WriteString
    call    ColorReset
menu_loop:
    mov     edx, OFFSET menu_text
    call    WriteString
    call    ReadChar
    cmp     al, '1' \\ je do_string
    cmp     al, '2' \\ je do_walk
    cmp     al, '3' \\ je do_enc_file
    cmp     al, '4' \\ je do_dec_file
    cmp     al, '5' \\ je do_exit
    jmp     menu_loop
do_string:    call RunStringDemo  \\ jmp menu_loop
do_walk:      call RunAnimatedDemo \\ jmp menu_loop
do_enc_file:  call EncryptFile    \\ jmp menu_loop
do_dec_file:  call DecryptFile    \\ jmp menu_loop
do_exit:      exit
main ENDP
END main`;

const ioCode =
`; io.asm  -  selected helpers (full module has 8 colour wrappers,
;            hex helpers, xxd dump, animated walk, safe input)

WriteCharSafe PROC               ; AL -> WriteChar or '.'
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

WriteByteHex PROC                ; AL -> two hex chars
    push    eax
    push    ebx
    movzx   ebx, al              ; widen; XOR EBX,EBX + MOV BL,AL also OK
    push    ebx
    shr     ebx, 4               ; upper nibble
    mov     al, hex_chars[ebx]
    call    WriteChar
    pop     ebx
    and     ebx, 0Fh             ; lower nibble
    mov     al, hex_chars[ebx]
    call    WriteChar
    pop     ebx
    pop     eax
    ret
WriteByteHex ENDP

ReadStringSafe PROC              ; EDX=buf, ECX=max, EBX=prompt ptr
    push    esi                  ; out: EAX = chars read (> 0)
    push    edi
    mov     esi, edx
    mov     edi, ecx
rss_again:
    push    ebx
    mov     edx, ebx
    call    ColorPrompt
    call    WriteString
    call    ColorReset
    pop     ebx
    mov     edx, esi
    mov     ecx, edi
    call    ReadString
    cmp     eax, 0
    jne     rss_got
    call    ColorWarn
    mov     edx, OFFSET rss_warn
    call    WriteString
    call    ColorReset
    jmp     rss_again
rss_got:
    pop     edi
    pop     esi
    ret
ReadStringSafe ENDP`;

const fileioCode =
`; fileio.asm  -  EncryptFile shown; DecryptFile mirrors it
;                with DecryptStr in place of EncryptStr.
EncryptFile PROC
    pushad
    mov     edx, OFFSET inFileName
    mov     ecx, 259
    mov     ebx, OFFSET ask_in_file
    call    ReadStringSafe

    mov     edx, OFFSET inFileName
    call    OpenInputFile
    cmp     eax, INVALID_HANDLE
    je      enc_err_open_in
    mov     inHandle, eax

    mov     edx, OFFSET fileBuf
    mov     ecx, FILEBUF_MAX
    call    ReadFromFile         ; EAX = bytes read
    mov     fileLen, eax
    mov     eax, inHandle
    call    CloseFile

    cmp     fileLen, 0
    je      enc_err_empty
    cmp     fileLen, FILEBUF_MAX
    jae     enc_err_too_big

    mov     edx, OFFSET keyBuf   ; ask for key
    mov     ecx, KEY_MAX
    mov     ebx, OFFSET ask_key
    call    ReadStringSafe
    mov     keyLen, eax

    mov     edx, OFFSET outFileName
    mov     ecx, 259
    mov     ebx, OFFSET ask_out_file
    call    ReadStringSafe

    mov     esi, OFFSET fileBuf  ; encrypt the buffer in place
    mov     ecx, fileLen
    call    EncryptStr

    mov     edx, OFFSET outFileName
    call    CreateOutputFile
    cmp     eax, INVALID_HANDLE
    je      enc_err_open_out
    mov     outHandle, eax
    mov     edx, OFFSET fileBuf
    mov     ecx, fileLen
    call    WriteToFile          ; EAX = bytes written
    push    eax
    mov     eax, outHandle
    call    CloseFile
    pop     eax
    call    ColorOk
    mov     edx, OFFSET ok_enc
    call    WriteString
    call    WriteDec             ; report byte count
    call    Crlf
    call    ColorReset
    call    WaitMsg
    jmp     enc_end
    ; error labels print a red message and fall through to enc_end ...
enc_end:
    popad
    ret
EncryptFile ENDP`;

// ---------- assemble children ----------

const children = [];

children.push(title("L-SEC: Bitwise Symmetric Encryption Utility"));
children.push(center("Final Semester Project Report", 20));
children.push(center("Computer Organization and Assembly Language (COAL)"));
children.push(center("Abdullah Asghar  |  FA23-BCS-130  |  BCS-4A"));
children.push(center("Department of Computer Science, COMSATS University Islamabad"));

children.push(heading("1.  Introduction"));
children.push(body(intro));

children.push(heading("2.  Literature Review"));
children.push(body(litreview));

children.push(heading("3.  Related Work"));
children.push(body(relatedwork));

children.push(heading("4.  State of the Artwork"));
children.push(body(stateofart));

children.push(heading("5.  Core Functions (Developed by Student)"));
children.push(body(corefuncs1));
children.push(body(corefuncs2));
children.push(body(corefuncs3));
children.push(body(corefuncs4));

children.push(heading("6.  Complete Code"));
children.push(body(
"The full source for all five files is in the project folder. The cipher procedures are reproduced " +
"in full because they are the project's core contribution; the remaining files are shown in " +
"abbreviated form, with the structure and key helper procedures highlighted."
));
children.push(codeCaption("L_SEC.inc  (shared prototypes, constants, colour codes)"));
codeBlock(incCode).forEach(p => children.push(p));
children.push(codeCaption("cipher.asm  (the core algorithm  -  shown in full)"));
codeBlock(cipherCode).forEach(p => children.push(p));
children.push(codeCaption("main.asm  (entry point and menu loop  -  abbreviated)"));
codeBlock(mainCode).forEach(p => children.push(p));
children.push(codeCaption("io.asm  (selected helpers)"));
codeBlock(ioCode).forEach(p => children.push(p));
children.push(codeCaption("fileio.asm  (file mode  -  EncryptFile shown)"));
codeBlock(fileioCode).forEach(p => children.push(p));

children.push(heading("7.  Conclusion"));
children.push(body(conclusion));

children.push(heading("8.  References"));
refs.forEach((r, i) => {
  children.push(new Paragraph({
    alignment: AlignmentType.JUSTIFIED,
    spacing: { before: 0, after: 30, line: 240 },
    children: [new TextRun({
      text: `[${i + 1}]  ${r}`, font: FONT_BODY, size: 18,
    })],
  }));
});

// ---------- doc ----------

const doc = new Document({
  styles: {
    default: { document: { run: { font: FONT_BODY, size: 20 } } },
  },
  sections: [{
    properties: {
      page: {
        size: { width: 11906, height: 16838 },   // A4 portrait
        margin: { top: 900, bottom: 900, left: 1000, right: 1000 },   // ~0.65" / 0.7"
      },
    },
    footers: {
      default: new Footer({
        children: [new Paragraph({
          alignment: AlignmentType.CENTER,
          children: [new TextRun({
            children: ["Page ", PageNumber.CURRENT, " of ", PageNumber.TOTAL_PAGES],
            font: FONT_BODY, size: 16, color: "555555",
          })],
        })],
      }),
    },
    children: children,
  }],
});

Packer.toBuffer(doc).then(buf => {
  const out = 'D:\\COAL_FA23-BCS-130_FinalProject\\Project_Report.docx';
  fs.writeFileSync(out, buf);
  console.log("Wrote " + out + "  (" + buf.length + " bytes)");
});
