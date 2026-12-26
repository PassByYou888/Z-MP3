# Z-Mp3

> **Z-series open-source navigation**: this project is part of the Z-series open-source ecosystem. Project entry [zpascal.net/capabilities.html?cat=media](https://zpascal.net/capabilities.html?cat=media) · Capability and download overview [zpascal.net](https://zpascal.net/) · Desktop workbench [Z-Studio](https://zpascal.net/zstudio.html) · GitHub [@PassByYou888](https://github.com/PassByYou888) · Feedback [Issues](https://github.com/PassByYou888/Z-MP3/issues)

> Chinese version: [README.md](README.md) | English version: [README_en.md](README_en.md)

> **Development philosophy: human-centered, AI-assisted.** All of Lao Zhang's projects follow this principle: without AI, people can still competently take over and continue the existing development. For example, you can take a repository's code and carry on development completely independently of AI, relying on the source code, documentation and standard engineering workflows; AI is a force that accelerates development, not a barrier to taking over a project.

**A standalone pure-Pascal MP3 codec library: MPEG-1 Layer III encoder + decoder with WAV / ID3 / Xing-LAME support, compatible with FPC 3.2.2 and Delphi 13, MIT.**

---

## What this repository is for

- **Complete MP3 codec capability**: MPEG-1 Layer III encoding (32 / 44.1 / 48 kHz, mono / stereo, CBR 32–320 kbps and VBR) and decoding (MPEG-1 / 2 / 2.5 Layer III, plus the Layer I/II paths sharing the frame header). The facade unit `MP3.pas` provides WAV read/write, stream/file wrappers, MP3 probing, ID3v1/v2 skipping, Xing/LAME gapless information and seeking; `TMP3Encoder` and `TMP3Decoder` are available directly for lower-level control.
- **Standard RTL only**: 9 `.pas` files + 4 `.inc` files, with no dependency on `Z.Core`, `Z.Define.inc`, Z renderer / raster / server / statistics modules and no external DLL or C library. Add `src\` to the project search path and use it.
- **Two compilers, verified**: the same source passes 200 regression checks under FPC 3.2.2 / Lazarus 4.8 and Delphi 13 (Win64), and produces byte-identical encoded MP3 and decoded WAV output to the original `Z.MP3` library by SHA-256. Optional SSE2 synthesis kernels have a runtime switch and otherwise fall back to the same portable Pascal path.
- **Modifiable, sliceable, integrable**: MIT licensed; suitable for copying into desktop tools, command-line programs, server components or learning projects. Clear unit boundaries let you keep only the encoder / decoder / WAV parts you need.
- **Lower integration cost and token overhead**: this is a finished component after stripping, with its API, verification results and demos already in place. Integrating it into a new project or letting an AI modify it does not require reading the original larger framework.

### When to use it

- Desktop tools, command-line tools and server components that need pure-Pascal MP3 encoding, decoding or WAV ↔ MP3 conversion.
- Projects that need MP3 only and do not want a large media framework, Z framework sources or external dynamic libraries.
- Projects sensitive to deployment size, source controllability, cross-compiler compatibility and auditability.
- Reference implementation for learning MPEG-1 Layer III frame structure, Huffman decoding, MDCT / filterbank processing and dual-compiler Pascal project organization.

If you also need container muxing, playback / capture, streaming or a full media pipeline, this repository does not cover those; choose a larger stack such as Z-MediaKit, MiniAudioPortPascal or FFmpeg. Z-Mp3 can also serve as the MP3 codec layer underneath those systems.

---

## Standalone component note

Z-Mp3 was originally the `Z.MP3.*` component deeply bound to the Z framework's foundation library. After renaming through Pascal Unit Rewrite and stripping the Z dependencies, it is an independent small project that can be copied, modified, distributed and integrated into any FPC / Lazarus or Delphi project without depending on or pulling in any Z framework unit.

---

## Algorithm, copyright and patents

> This section is not legal advice. For commercial use, consult a qualified lawyer in your jurisdiction.

- **Copyright and license**: the source code, documentation and build scripts in this repository were written by the author and are released under the MIT License in [`LICENSE`](LICENSE) at the repository root (Copyright (c) 2026 Lao Zhang). You may use, copy, modify, merge, publish, sublicense and sell it freely, provided the copyright notice and license text are retained in copies or substantial portions.
- **Format and implementation**: the implementation targets MP3 as defined by ISO/IEC 11172-3 (MPEG-1 Audio) and ISO/IEC 13818-3. This repository does not include the text of those standards, nor the C source code or external libraries of reference implementations such as miniaudio / minimp3; the decoder follows the CC0 miniaudio / minimp3 lineage and its constant tables come from their public reference tables.
- **Algorithms**: the filterbanks, MDCT, Huffman coding, quantisation and rate control used for MP3 encoding and decoding are public mathematical and engineering methods. Copyright generally protects specific code expression, not abstract algorithms, mathematical formulas or format ideas; the exact treatment varies by jurisdiction, and this note is not a legal guarantee.
- **Patents**: to the author's knowledge, Fraunhofer's MP3 patent licensing program ended in 2017 and the principal MP3 patents have expired; to the author's knowledge there is no current patent pool requiring royalty payments, and no claim is made that this implementation falls under any valid patent. Patents are territorial and time-limited, so the author cannot guarantee the patent status in any country or region. For large-scale commercial distribution, hardware embedding or entry into patent-active markets, perform your own search or obtain legal advice.
- **Names and marks**: `Z-Mp3` identifies this independent implementation and does not represent official certification, sponsorship or endorsement by Fraunhofer, ISO/IEC, MPEG or the original Z project; do not market it as an official implementation.
- **No warranty**: this project is provided "as is", without express or implied warranty; use is at your own risk. See [`LICENSE`](LICENSE).

---

## Repository layout and usage

```text
src/                    library: 9 .pas + 4 .inc (codec, facade, tables, optional SSE2)
  README.md             Chinese technical notes (dependency boundary, pipelines, fixes, limits)
  README_en.md          English technical notes
demos/                  6 Lazarus + 6 Delphi GUI demos and the pmmake build script
  pmmake.pms            generates / refactors all .lpi and .dproj files and builds them
  README.md             Chinese demo and build notes
  README_en.md          English demo and build notes
  screenshots/          6 quality-50 JPG UI screenshots (shown at the end of the root README)
README.md               Chinese README
README_en.md            English README (this file)
LICENSE                 MIT license
```

**Minimal usage**: add `src\` to the project search path (Lazarus `OtherUnitFiles`, or the Delphi global Library path / command-line `-U`), then:

```pascal
uses
  SysUtils, MP3;

var
  err: string;
begin
  if not MP3EncodeWavFile('input.wav', 'output.mp3', 128, err) then
    WriteLn('encode failed: ', err)
  else if not MP3DecodeToWavFile('output.mp3', 'decoded.wav', err) then
    WriteLn('decode failed: ', err);
end.
```

**Building and demos**: the repository includes 12 GUI demos (Lazarus `.lfm` + `.pas` and Delphi `.dfm` + `.pas`), all managed by `pmmake` (Z-PasMake) with relative paths only in project files:

```bat
:: Regenerate the 6 .lpi + 6 .dproj files only
pmmake demos\pmmake.pms

:: Generate and build Release (Delphi finds library sources via global settings / env)
set DCC_UnitSearchPath=..\..\..\src
pmmake demos\pmmake.pms --build --mode=Release
```

`.dproj` files store no library search path (`emitpaths = off`); alternatively add `src\` to the Delphi global Library path and omit the environment variable. Every demo supports `--selftest` (writes `<exe>_run.log`) and `--shot` (saves a screenshot and exits). See [`demos\README_en.md`](demos/README_en.md) and [`src\README_en.md`](src/README_en.md) for more detail.

---

## Project status and boundaries

- **Core capability**: ✅ MP3 encoding, MP3 decoding, WAV read/write, frame / MP3 probing, ID3v1/v2 skipping, Xing/LAME gapless information, seeking, stream and file facade APIs, optional SSE2 kernels.
- **Compiler verification**: ✅ FPC 3.2.2 + Lazarus 4.8 and Delphi 13 (Studio 37.0) Win64; 200 regression checks `200 pass, 0 fail`; encoded MP3 and decoded WAV SHA-256 match the original `Z.MP3` library.
- **Demo projects**: ✅ 12 demos (6 Lazarus + 6 Delphi) generated / refactored and built through `pmmake`, with `--selftest` 12/12 PASS.
- **Portability**: ⚠️ only Windows x64 has been tested with both compilers so far; Linux, macOS, FreeBSD, 32-bit x86 and AArch64 keep portable paths or assembly-object build scripts but need your own verification.
- **Capability boundary**: the encoder supports MPEG-1 Layer III at 32 / 44.1 / 48 kHz mono / stereo only, with a single global gain by default and no active psychoacoustic model, per-band scalefactors or joint stereo; the facade WAV reader accepts mono/stereo only and the writer always emits 16-bit PCM; there is no playback, recording, streaming, container muxing or other audio formats. Full limits are in [`src\README_en.md`](src\README_en.md).

---

## License

MIT — free to use, copy, modify, distribute, sublicense and sell, provided the copyright and license notices are retained; provided "as is" without warranty. See [`LICENSE`](LICENSE).

---

## Related projects: the Z audio/video technology family

The Z audio/video family consists of **audio/video application frameworks**, **basic video support libraries** and **basic audio support libraries**. The repositories have **no mandatory code dependency** on each other and each can be used standalone, yet they belong to one technical whole: the upper-layer application frameworks gather the codec libraries into a complete pure-Pascal media stack.

- **Audio/video application frameworks (upper layer, gathering the codec libraries)**
  - **[Z-MediaKit](https://github.com/PassByYou888/Z-MediaKit)** — pure-Pascal audio/video container, playback and streaming framework: natively muxes and demuxes MP4 / MKV / FLAC, drives the H.264 / H.265 video codecs and the MP3 / AAC / FLAC / Opus audio codecs (shipped in its `dep/` under their original `Z.*` names), and provides RTSP/RTMP push and pull plus an audio-master A/V-synchronised native player.
  - **[MiniAudioPortPascal](https://github.com/PassByYou888/MiniAudioPortPascal)** — application-level Pascal audio framework: gathers the four basic audio codec libraries (as `MA.MP3.*` / `MA.AAC.*` / `MA.FLAC.*` / `MA.Opus.*`) with the MiniAudio engine, playback/capture, mixing and spatial audio into one unified `MA.*` audio stack.
- **Basic video support libraries (video codecs, standalone repositories)**
  - **[Z-H264](https://github.com/PassByYou888/Z-H264)** — pure-Pascal H.264 Baseline codec library: Annex-B stream Reader/Writer facade, slice-parallel multithreaded encoder, multithreaded decoder, Win64 x64 SIMD, GPL-3.0-or-later.
  - **[Z-H265](https://github.com/PassByYou888/Z-H265)** — pure-Pascal H.265/HEVC intra-IRAP codec library: Annex-B stream Reader/Writer facade, 16x16-CTB intra encoder and decoder, slice-parallel multithreading and frame-batch decoding, Win64 x64 SIMD, GPL-3.0-or-later.
  - **[Z-GIF](https://gitee.com/passbyyou888/Z-GIF)** — pure-Pascal GIF87a/GIF89a codec library: full LZW, exact/median-cut 256-colour quantisation, Floyd-Steinberg dithering, transparency, interlacing, delta-optimised animation, frame compositing, TMRaster facade, GPL-3.0-or-later.
- **Basic audio support libraries (audio codecs, mutually independent)**
  - **[Z-MP3](https://github.com/PassByYou888/Z-MP3)** — standalone pure-Pascal MP3 codec library (MPEG-1 Layer III encoder + decoder with WAV / ID3 / Xing-LAME support).
  - **[Z-AAC](https://github.com/PassByYou888/Z-AAC)** — standalone pure-Pascal AAC-LC codec library (ADTS / M4A / WAV I/O).
  - **[Z-Flac](https://github.com/PassByYou888/Z-Flac)** — standalone pure-Pascal native FLAC codec library.
  - **[Z-Opus](https://github.com/PassByYou888/Z-Opus)** — standalone pure-Pascal Opus (CELT-only) and Ogg Opus codec library.
- **Build tool**: **[Z-PasMake / pmmake](https://github.com/PassByYou888/Z-PasMake)** — generates and builds the demo projects of these repositories.

**Where this repository fits**: this repository (Z-MP3) is a **basic audio support library** covering a single audio format; the four basic audio libraries do not depend on each other. [MiniAudioPortPascal](https://github.com/PassByYou888/MiniAudioPortPascal) is the application-level audio framework that gathers them; [Z-MediaKit](https://github.com/PassByYou888/Z-MediaKit) joins the audio codecs with video ([Z-H264](https://github.com/PassByYou888/Z-H264), [Z-H265](https://github.com/PassByYou888/Z-H265)), MP4 / MKV / FLAC container muxing, playback and RTSP/RTMP streaming (its `dep/` carries these audio codec units under the `Z.MP3.*` / `Z.AAC.*` / `Z.FLAC.*` / `Z.Opus.*` names).

---

## Technology Systems

Classified by source files:

- Audio Codec & Speech (S16)

---

## Code Statistics

- Code lines (non-empty, non-comment): 12,481
- Physical lines: 16,323
- Code files: 43
- Language breakdown: Pascal 12,011 (96.2%); ASM 281 (2.3%); Shell/Bat/PS 189 (1.5%)
- Counting rules: code lines are non-empty, non-comment lines; binaries and form/project descriptor files are excluded.

---

## Hypothetical AI Regeneration Cost Estimate

> Note: This repository was not necessarily written entirely by AI; much of the code may be human-written. The figures below are only a hypothetical budget for regenerating the entire codebase with AI from scratch, not actual expenses. Based on December 2026 API list prices (1 USD ≈ 7.1 CNY), assuming daytime work (no DeepSeek off-peak discount) and, based on statistical estimates, an average of 3 or more failed attempts per project; here we conservatively assume 3 failures (1 success + 3 failed retries = 4 attempts in total), with 5x source tokens for input and 2x for output per attempt, excluding caching and Batch discounts.
>
> No project is conjured out of thin air: every project is built through repeated failures, setbacks, and retries, which is the normal way an AI agent develops software. Before agents and the AI era became mainstream, the author also frequently overturned his own designs and architectures; each overturn was a step forward, and each overturn meant starting over from scratch. Traces of this evolution can be seen in projects such as ZServer4D and in the path from ZNet to ZNetV2.

- Source size: about 180,803 tokens (estimated at 3.34 characters/token)
- Estimated token consumption: about 3,616,060 input tokens, about 1,446,424 output tokens
- DeepSeek (deepseek-v4-pro daytime): about ¥71.60 ($10.08)
- Claude (Claude Sonnet 5.5/5.6): about ¥154 ($21.70)
- GPT (GPT-6.2 Sol): about ¥154 ($21.70)

---

## All demo screenshots

These screenshots come from the bundled MP3 GUI labs (the Lazarus and Delphi projects share the same UI and behaviour: 12 projects covering 6 UI layouts). They were converted to quality-50 JPG with the MemoryRaster library and stored under `demos\screenshots\`. Each image stands for both the Lazarus and the Delphi project of the same name.

**_990_MP3_HelloWorld**: quick-start self-test showing the library name, version and SIMD state, then encoding and decoding a 440 Hz test tone.

![](demos/screenshots/_990_MP3_HelloWorld.jpg)

**_991_MP3_Encode**: WAV-to-MP3 encoder with selectable bitrate and a live progress log.

![](demos/screenshots/_991_MP3_Encode.jpg)

**_992_MP3_Decode**: MP3-to-WAV decoder with probe and format information.

![](demos/screenshots/_992_MP3_Decode.jpg)

**_993_MP3_Batch**: batch encoding/decoding across modes and comparison of decoded output with the source.

![](demos/screenshots/_993_MP3_Batch.jpg)

**_994_MP3_SimdLab**: Pascal versus SSE2 kernel benchmark checking sample parity and reporting the speed-up.

![](demos/screenshots/_994_MP3_SimdLab.jpg)

**_995_MP3_BitrateCurve**: encodes a multi-partial test signal at several bitrates and plots the quality curve.

![](demos/screenshots/_995_MP3_BitrateCurve.jpg)

---

## About the author

Lao Zhang

Author of the Z foundation libraries; long-time Pascal / Delphi / FPC low-level component developer. This repository is a standalone MP3 component extracted from the author's own stack.

Issues, PRs and direct integration are welcome. Please compile and verify it against your actual use case before adopting it.

2026, maintained individually, updated as needed.
