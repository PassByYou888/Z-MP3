# Z-Mp3 Technical Notes

> 中文版：[README.md](README.md)

This file documents the internals of the standalone `MP3.*` units in `src\`. See [..\README_en.md](..\README_en.md) for the purpose, quick start and build commands.

## Dependency boundary

The library depends only on the compiler and the RTL:

- `SysUtils`, `Classes`, `Math` (and `System` implicitly). No `Z.Core`, `Z.Define.inc`, Z raster, Z network or Z statistics unit is referenced.
- `MP3.Define.inc` is self-contained and included by every unit. It sets Delphi mode and IEEE error handling for FPC, enum size 4 on both compilers, long strings, short-circuit booleans, and disables range/overflow/I/O checks in the DSP code.
- Streams are plain `TStream`; file helpers wrap `TFileStream`; exceptions use `Exception`.
- Memory copies go through `MP3CopyMemory(const aSrc, aDst: Pointer; aSize: NativeUInt)` in `MP3.Types.pas`. The argument order is source first, destination second, matching `CopyPtr` call sites from the original code.

## Unit map

1. `MP3.Types.pas` — result codes, frame header parser, ID3v2 skip, first-frame scanner, text helpers and `MP3CopyMemory`.
2. `MP3.Tables.pas` and `MP3.Tables.inc` — constant tables: scalefactor bands, Huffman codebooks and synthesis windows.
3. `MP3.BitWriter.pas` — MSB-first growable bit writer (`TMP3BitWriter`).
4. `MP3.Huffman.pas` — Huffman code tables and encoder codebook search.
5. `MP3.Filterbank.pas` and `MP3.Filterbank.Tables.inc` — polyphase analysis, MDCT, alias reduction, IMDCT and synthesis, plus the frozen window tables.
6. `MP3.Simd.pas` and `MP3.Simd.Obj.inc` — optional SSE2 synthesis kernels, runtime switch and external object linkage for Delphi Win64.
7. `MP3.Encoder.pas` — `TMP3Encoder`, granule loop, quantisation, side info, frame assembly, CBR rate control and VBR selection.
8. `MP3.Decoder.pas` — `TMP3Decoder`, frame parsing, side info, bit reservoir, Huffman/dequantisation, stereo processing, IMDCT, synthesis, Xing/LAME handling and seeking. Also exports single-frame helpers (`MP3DecodeFrame`, `MP3StateSize`, `MP3StateInit`).
9. `MP3.pas` — facade over the encoder/decoder with WAV/MP3 stream and file helpers, probing, PCM encode and the SIMD switch.

## Header and container layer

`MP3ParseHeader` decodes the 32-bit MPEG audio header and fills `TMP3FrameHeader` (version, layer, CRC flag, bitrate, sample rate, padding, channel mode, derived frame bytes, channels and samples per frame). It rejects lost sync, reserved version/layer values and invalid bitrate or sample-rate indices. `MP3HeaderFrameBytes` returns 0 for free-format frames whose size must be discovered by scanning. `MP3HeaderSideInfoBytes` returns the Layer III side-information size (17 bytes for mono, 32 for stereo, unaffected by CRC).

`MP3SkipID3v2` returns the offset after an ID3v2 tag, including the footer flag, and 0 when the tag is absent or malformed. `MP3ScanFirstFrame` searches for a valid header whose successor frame, when enough data is present, agrees on version, layer and sample rate.

The facade WAV reader accepts mono/stereo 8, 16, 24 and 32-bit PCM and 32-bit IEEE float, and skips unknown RIFF chunks by their declared size with word alignment. The WAV writer emits 16-bit PCM and validates arguments, RIFF size limits and non-finite float samples before writing.

## Encoder pipeline

- Input is interleaved float32 PCM; one instance encodes one frame at a time and is not reentrant, so use one `TMP3Encoder` per thread.
- Config: sample rate 32000/44100/48000, channels 1/2, CBR bitrate 32..320 kbps (values not in the Layer III table snap to the nearest valid entry).
- A polyphase analysis bank produces 32 subbands; blocks default to long windows. Short blocks and their start/stop transition windows are implemented but switched off by default (`MP3EncoderShortThreshold = 0.0`).
- Rate control bisects a single global gain per granule, then splits leftover frame bits between granules. Per-band scalefactors, the psychoacoustic masking model and joint stereo were implemented, measured and deliberately left off: without per-band gains they did not improve quality.
- The CBR path uses the Layer III bit reservoir: a frame may begin its main data in unused payload space left by earlier frames. The VBR path (`VbrTargetSnr` in 20..80) chooses a per-frame bitrate from the plan and keeps `main_data_begin = 0`; it does not borrow from the reservoir.
- `MP3_ENC_TOP_LINES_ZERO` omits the last two MDCT lines (about 22 kHz at 44.1 kHz), where independent decoders disagreed; this keeps the encoder's streams consistent with other decoders.
- An optional Xing/Info frame (`WriteInfoFrame`) stores frame count and LAME delay/padding for gapless playback.

## Decoder pipeline

- Follows the miniaudio/minimp3 lineage of ISO/IEC 11172-3 and 13818-3. It decodes MPEG-1/2/2.5 Layer III and keeps the Layer I/II paths that share the frame header.
- `TMP3Decoder.InitStream` / `InitFile` / `InitMemory` load the stream, skip ID3v2, parse Xing/Info and LAME tags, detect gapless delay/padding and build the PCM frame count. `ReadPcmFrames` returns interleaved float32 samples and `SeekToPcmFrame` repositions the cursor.
- Per frame: header parsing, Layer III side info, bit-reservoir restoration, Huffman decoding, requantisation, stereo processing, alias reduction, IMDCT and polyphase synthesis. All four block types are handled.
- Gapless output trims encoder delay and padding when Xing/LAME information is present. The LAME tag search is bounded to the current Xing/Info frame so text inside later audio frames cannot be mistaken for delay/padding.
- `MP3DetectStream` is a sniffing helper for file pickers and container demuxers; it restores the stream position.

## SIMD switch

- `MP3SetSimdEnabled(True/False)` toggles the SSE2 synthesis kernels; `MP3SimdAvailable` reports whether this build carries kernels for the target and `MP3SimdStatus` returns a human-readable summary.
- FPC x86/x64 builds use inline assembly kernels. Delphi Win64 cannot compile inline assembly, so `MP3.Simd.Obj.inc` links the prebuilt `mp3_sse2_win64.obj` (source: `mp3_sse2_win64.s`, generated from `mp3_sse2_x64.s.in` by `build_obj.ps1` / `build_obj.sh`).
- Other targets compile the portable Pascal path unchanged.
- Environment overrides: `MP3_SIMD=1` enables kernels after initialization; `MP3_SIMD_FORCE_PASCAL=1` never enables them, even if the CPU supports them.
- Where a build links kernels and the CPU has SSE2, the switch starts enabled; `MP3SetSimdEnabled(False)` forces the reference Pascal path at runtime.

## Correctness fixes made during the standalone conversion

These defects were found while auditing and regression testing the stripped code; each fix is also explained inline:

1. `MP3.BitWriter.MP3BWPutBits`: after growing the buffer, zeroing started at `needBytes` instead of the old length, leaving fresh bytes untouched so the following OR read heap garbage. It now records the old length and zeroes all added bytes.
2. `MP3.pas ParseWav`: odd-sized unknown chunks added the pad byte twice (once in the skip path and again after the chunk loop), misaligning the next chunk. The pad is now applied once for every non-data chunk.
3. `MP3ProbeWavStream`: now rejects bit depths other than 8/16/24/32 and zero channels, matching what the reader supports.
4. `MP3WriteWavStream`: rejects PCM data whose RIFF size fields would overflow 32 bits instead of writing a wrapped header.
5. `MP3.Decoder.ParseXing`: LAME tag search is bounded to the Xing/Info frame.
6. `TMP3Decoder.ReadPcmFrames`: source offset is computed with `NativeInt` arithmetic to avoid 32-bit overflow on files larger than 2 GB.
7. `TMP3Encoder.EncodeAll`: frame-count bookkeeping uses 64-bit arithmetic to avoid overflow near `High(Integer)`.
8. `MP3EncodeWavStream`: checks frame count against `High(Integer) div Channels` before narrowing to `Integer`.
9. `MP3WriteWavStream` and the encoder's input stage: NaN detection uses `IsNan`/`IsInfinite` instead of the `(x <> x)` idiom, which FPC folds to False and which let NaN reach `Round` or the DSP loop. Non-finite samples become silence; infinities clamp in the WAV writer.

## Known limitations

- The encoder has one global gain per granule and no active psychoacoustic model, scalefactors or joint stereo. Music is acceptable at 128 kbps and above; dense noisy stereo at 128 kbps loses detail. Tones and normal music correlate around 1.0 in the regression tests.
- Above roughly 160 kbps the extra bits are mostly not spent because the finest quantisation plan already fits; more gain levels per band would be needed to use the headroom.
- Short blocks are implemented but off by default. `subblock_gain` is emitted as zero because non-zero values measured worse; the reason is not fully understood.
- VBR does not use the bit reservoir; CBR does.
- The encoder is one instance per thread; decoder instances are reentrant.
- The facade WAV reader accepts mono/stereo only, and the facade writer always writes 16-bit PCM.
- Delphi Win64 uses the linked SSE2 object instead of inline assembly; all other targets use the portable Pascal path.
- `TMP3SimdInfo.Sse2` reports CPU capability, while `AsmLinked` and `Active` report build/runtime state; read them together.

## Verification summary

On Windows x64 with FPC 3.2.2 + Lazarus 4.8 and Delphi 13 Win64:

- Full regression suite: 200 checks, `200 pass, 0 fail`, `RESULT: PASS` on both compilers.
- CBR 128 kbps output and decoded WAV are SHA-256 identical to the original `Z.MP3` library (hashes in the root README).
- All 12 demo projects were regenerated and built with `pmmake`, and every `--selftest` returned PASS.