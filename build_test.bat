@echo off
REM Standalone build test using whatever MASM is available on the machine.
REM Calls vcvars32 to set up the 32-bit MASM environment, then assembles + links.

setlocal

set "VCVARS=C:\Program Files\Microsoft Visual Studio\18\Insiders\VC\Auxiliary\Build\vcvars32.bat"
if not exist "%VCVARS%" (
    echo Could not find vcvars32.bat at "%VCVARS%"
    exit /b 1
)

call "%VCVARS%" >nul

set "IRV=D:\Irvine32"
set "SRC=D:\COAL_FA23-BCS-130_FinalProject\L_SEC\main.asm"
set "OUTDIR=D:\COAL_FA23-BCS-130_FinalProject\bin\CmdLine"
if not exist "%OUTDIR%" mkdir "%OUTDIR%"

pushd "%OUTDIR%"

echo === Assembling main.asm ===
ml /c /coff /nologo /I "%IRV%" /Fo "%OUTDIR%\main.obj" "%SRC%"
if errorlevel 1 ( echo ASSEMBLE FAILED & popd & exit /b 1 )

echo === Linking ===
link /SUBSYSTEM:CONSOLE /MACHINE:X86 /SAFESEH:NO /NOLOGO ^
     /LIBPATH:"%IRV%" ^
     /OUT:"%OUTDIR%\L_SEC.exe" ^
     "%OUTDIR%\main.obj" Irvine32.lib Kernel32.Lib User32.Lib
if errorlevel 1 ( echo LINK FAILED & popd & exit /b 1 )

echo.
echo === BUILD OK : %OUTDIR%\L_SEC.exe ===
dir "%OUTDIR%\L_SEC.exe"
popd
endlocal
