# L-SEC — XOR + ROR Symmetric Encryption Utility

A small console encryption tool written in x86 MASM with the Irvine32 library. Built as the final semester project for the Computer Organization and Assembly Language (COAL) course.

**Author:** Abdullah Asghar — FA23-BCS-130, BCS-4A — COMSATS University Islamabad

## What it does

Encrypts a typed string or a file on disk by XOR-ing each byte against a cycling key and rotating the result right by three bits. Decryption reverses both operations on the same buffer. The cipher works in place — no second buffer is allocated for the transformed bytes.

Per byte:

- **Encrypt:** `c = ROR( p XOR k , 3 )`
- **Decrypt:** `p = ROL( c , 3 ) XOR k`

Same key encrypts and decrypts. The order of operations matters during decryption because rotate and XOR do not commute.

## Five-option menu

1. Encrypt + decrypt a string (interactive demo with xxd-style hex dump, ASCII view, and DumpRegs)
2. Animated XOR walkthrough — step-by-step display of the first 16 bytes
3. Encrypt a file (up to 64 KB)
4. Decrypt a file
5. Exit

Console output uses colour to group prompts (yellow), section headers (cyan), success messages (green), warnings (red), and hex bytes (blue).

## File structure

```
L_SEC/
  L_SEC.inc        Shared prototypes, constants, color codes
  main.asm         Entry point, banner, menu loop, shared data buffers
  cipher.asm       EncryptStr (XOR then ROR), DecryptStr (ROL then XOR)
  io.asm           Color wrappers, hex helpers, xxd dump, animated walk, safe input
  fileio.asm       EncryptFile / DecryptFile with file I/O and error handling
  L_SEC.vcxproj    Visual Studio 2022 project file (MASM build customizations)
L_SEC.sln          Solution file
bin/Release/L_SEC.exe   Pre-built 32-bit Windows console executable
build_test.bat     Standalone command-line build (no IDE needed)
Project_Report.docx     Project report (4 pages)
build_report.js    Node script that regenerates the report .docx
```

## Building

Requires Visual Studio 2022 with the C++ Desktop Development workload (which includes MASM), and the Irvine32 library. The project expects Irvine at `D:\Irvine32\` — change the `IncludePath` and `LibraryPath` in `L_SEC/L_SEC.vcxproj` to wherever yours is installed.

### From Visual Studio

Open `L_SEC.sln`, set platform to Win32, hit Ctrl+F5.

### From the command line

```cmd
"D:\Microsoft\MSBuild\Current\Bin\MSBuild.exe" L_SEC.sln /p:Configuration=Release /p:Platform=Win32 /m:1
```

Or use the standalone batch file, which calls `ml.exe` and `link.exe` directly:

```cmd
build_test.bat
```

The `/m:1` flag forces single-process build — useful if MSBuild hits OutOfMemoryException during the link phase on low-RAM machines.

## Running

```cmd
bin\Release\L_SEC.exe
```

Don't pipe input — Irvine32's `ReadString` and `ReadChar` read directly from the Win32 console handle, not stdin. Run interactively in a real console window.

## Algorithm notes

The cipher demonstrates the bitwise primitives that underlie modern stream ciphers like ChaCha20. It is **not cryptographically secure**: a repeating short key is vulnerable to Kasiski examination, which can break a few hundred bytes of typical English text in seconds. The project's value is pedagogical — register conventions, bitwise instructions, in-place memory operations, and modular MASM across multiple source files.

## Concepts on display

- General-purpose register conventions (EAX/EBX/ECX/EDX/ESI/EDI per their classical roles)
- Bitwise operations: XOR, ROR, ROL, SHR, AND
- Addressing modes: direct, register-indirect, base-plus-index, indexed-with-label
- In-place buffer transformation
- Key cycling without MOD or DIV
- Procedure call discipline via pushad/popad
- Multi-file MASM with PUBLIC / EXTERN linkage
- Irvine32 console I/O and file I/O
- Linker setup for MASM + Irvine32 + Windows API stubs

## License

Provided as-is for educational reference. Free to study, modify, and learn from. The Irvine32 library has its own licence terms (educational use, see Kip Irvine's website).
