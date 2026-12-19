# Z-Mp3 Demos

> 中文版：[README.md](README.md)

Six GUI demos are provided for each compiler:

- `lazarus\` — Lazarus/FPC projects (`.lpr` + `.lpi`, LCL forms `.lfm` + `.pas`)
- `delphi\` — Delphi VCL projects (`.dpr` + `.dproj`, VCL forms `.dfm` + `.pas`)

Both trees have the same user-facing behaviour, the same `--selftest` / `--shot` switches, and use the library directly from `..\src` without copying codec sources. All paths are relative.

## Demo list

| Folder | What it demonstrates |
|---|---|
| `_990_MP3_HelloWorld` | shows the library banner, version and SIMD state, then encodes and decodes a short test tone |
| `_991_MP3_Encode` | WAV-to-MP3 encoder with selectable bitrate and progress log |
| `_992_MP3_Decode` | MP3-to-WAV decoder with probe and format information |
| `_993_MP3_Batch` | batch encode/decode across modes, compares decoded output with the source |
| `_994_MP3_SimdLab` | Pascal vs SSE2 kernel benchmark, checks sample parity and reports speed-up |
| `_995_MP3_BitrateCurve` | encodes a multi-partial test signal at several bitrates and prints a quality curve |

Each folder contains the form unit (`*_Frm.pas` + `.lfm`/`.dfm`), the main project file, and for Delphi the resource files (`.rc` + `.RES`). The shared helper unit `_MP3_Demo_Common.pas` sits beside the demo folders in each tree.

## Generating and building all projects with Pascal Make

Run from the repository root (`pmmake.exe` comes from Z-PasMake: <https://github.com/PassByYou888/Z-PasMake>; put it on `PATH` or invoke it directly):

```bat
:: Regenerate the 6 .lpi + 6 .dproj files only
pmmake demos\pmmake.pms

:: Generate and build Release (Delphi finds library sources via global settings / env)
set DCC_UnitSearchPath=..\..\..\src
pmmake demos\pmmake.pms --build --mode=Release
```

What `demos\pmmake.pms` does:

- uses `discover` over every main source under `lazarus\` and `delphi\`;
- `missing = generate; existing = replace`: creates missing project files and fully regenerates existing ones from the script so no stale paths or fields survive (deterministic and repeatable);
- `unitpath = '..\src'`: Lazarus `.lpi` files get the relative `OtherUnitFiles = ..\..\..\src`;
- `emitpaths = off`: Delphi `.dproj` files do **not** embed `DCC_UnitSearchPath`, matching the workflow where global Delphi compiler settings own library paths;
- executables go to `bin\lazarus\` and `bin\delphi\`;
- intermediate files are isolated per project under `build\lazarus\<project>` and `build\delphi\<project>`;
- `modes = Debug, Release`, `defaultmode = Release`, optimisation level 2, debug information on.

About Delphi library paths:

- For command-line `pmmake --build`, set `DCC_UnitSearchPath=..\..\..\src`; the value is relative to each `.dproj` directory and remains valid after copying the repository.
- If the Delphi global Library path already contains this repository's `src\`, the `set` line can be omitted.
- When opening a single `.dproj` in the Delphi IDE, add this repository's `src\` to the IDE global Library path; project files store no search path.

Every path in the project files is relative to the project file itself and contains no machine-specific absolute path. Lazarus builds through `lazbuild`; Delphi builds through `msbuild` using the Win64 Release configuration.

## Opening one project in an IDE

- **Lazarus**: open the `.lpi`; the generated project already carries `OtherUnitFiles = ..\..\..\src`.
- **Delphi**: open the `.dproj`; it ships standard Debug and Release configurations, default Release, target Win64. The library search path comes from the Delphi global Library path, command-line `-U`, or the environment variable; the `.dproj` itself stores no search path. DCU output is the relative `..\..\build\delphi\<project>` and the executable output is `..\..\bin\delphi`.

## Runtime switches

Every demo accepts two command-line switches:

- `--selftest` — run headless checks without user interaction, write the log beside the executable as `<exe>_run.log`, and exit. The last line is `RESULT: PASS` on success (the SIMD lab appends its frame count). Exit code 0 means success.
- `--shot` — create and show the form, render it to `<exe>_screen.png`, save the screenshot and exit, for automated visual review.

Runtime files created by the demos (test WAV/MP3 outputs, logs, screenshots) stay beside the executable in `bin\<compiler>\`. The batch demo also uses `demos\Temp\_993_MP3_Batch` (relative path) and cleans its own files.

## UI and automation

- Forms are designed in the Lazarus form designer (`.lfm`) and Delphi form designer (`.dfm`), never built purely from code.
- Controls use `Anchor`, so the layout follows window moves and resizes; body text is at least 12 pt.
- UI text is English and each form shows its purpose and action path; `--shot` screenshots check clipped text, overlapping controls and foreground/background contrast.
- Both headless selftests and screenshots are produced by the programs themselves for automated regression.