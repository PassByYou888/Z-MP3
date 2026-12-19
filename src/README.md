# Z-Mp3 技术笔记

> English version: [README_en.md](README_en.md)

本文件记录 `src\` 中独立 `MP3.*` 单元的内部实现。开仓库的目的、快速开始与构建命令见 [..\README.md](..\README.md)。

## 依赖边界

库只依赖编译器与 RTL：

- `SysUtils`、`Classes`、`Math`（以及隐式的 `System`），不引用 `Z.Core`、`Z.Define.inc`、Z 光栅、Z 网络或 Z 统计单元。
- `MP3.Define.inc` 自包含，所有单元都会包含它。它为 FPC 设置 Delphi 模式与 IEEE 错误处理，在两个编译器上设置枚举大小 4、长字符串、短路布尔，并在 DSP 代码中关闭范围/溢出/I/O 检查。
- 流是标准 `TStream`；文件辅助函数包装 `TFileStream`；异常使用 `Exception`。
- 内存拷贝统一经过 `MP3.Types.pas` 的 `MP3CopyMemory(const aSrc, aDst: Pointer; aSize: NativeUInt)`。参数顺序是源在前、目标在后，与原代码的 `CopyPtr` 调用点保持一致。

## 单元图

1. `MP3.Types.pas` — 结果码、帧头解析、ID3v2 跳过、首帧扫描、文本辅助与 `MP3CopyMemory`。
2. `MP3.Tables.pas` 与 `MP3.Tables.inc` — 常量表：缩放因子带、Huffman 码本与合成窗。
3. `MP3.BitWriter.pas` — MSB 优先的可增长位写入器（`TMP3BitWriter`）。
4. `MP3.Huffman.pas` — Huffman 码表与编码端码本搜索。
5. `MP3.Filterbank.pas` 与 `MP3.Filterbank.Tables.inc` — 多相分析、MDCT、混叠抑制、IMDCT 与合成，以及冻结的窗表。
6. `MP3.Simd.pas` 与 `MP3.Simd.Obj.inc` — 可选 SSE2 合成内核、运行时开关，以及 Delphi Win64 的外部对象链接。
7. `MP3.Encoder.pas` — `TMP3Encoder`、granule 循环、量化、side info、成帧、CBR 码率控制与 VBR 选择。
8. `MP3.Decoder.pas` — `TMP3Decoder`、帧解析、side info、bit reservoir、Huffman/反量化、立体声处理、IMDCT、合成、Xing/LAME 处理与 Seek；同时导出单帧辅助函数（`MP3DecodeFrame`、`MP3StateSize`、`MP3StateInit`）。
9. `MP3.pas` — 编码器/解码器的门面，提供 WAV/MP3 流与文件辅助、探针、PCM 编码及 SIMD 开关。

## 帧头与容器层

`MP3ParseHeader` 解码 32 位 MPEG 音频帧头并填充 `TMP3FrameHeader`（版本、层、CRC 标志、码率、采样率、填充、声道模式，以及派生的帧字节数、声道数和每帧采样数）。它会拒绝失步、保留版本/层值以及非法码率或采样率索引。`MP3HeaderFrameBytes` 对自由格式帧返回 0——这类帧的大小必须通过扫描确定。`MP3HeaderSideInfoBytes` 返回 Layer III side information 的大小（单声道 17 字节、立体声 32 字节，不受 CRC 影响）。

`MP3SkipID3v2` 返回 ID3v2 标签之后的偏移（包含 footer 标志）；标签不存在或格式错误时返回 0。`MP3ScanFirstFrame` 搜索一个有效帧头，并在后续数据足够时确认下一帧的版本、层与采样率一致。

门面的 WAV 读取器接受单声道/立体声 8、16、24、32 位 PCM 及 32 位 IEEE float，并按声明大小跳过未知 RIFF chunk，同时处理字对齐。WAV 写出器输出 16 位 PCM，并在写出前校验参数、RIFF 大小上限与非有限浮点样本。

## 编码器流水线

- 输入是交错 float32 PCM；一个实例一次编码一帧且**不可重入**，每个线程使用独立的 `TMP3Encoder`。
- 配置：采样率 32000/44100/48000，声道 1/2，CBR 码率 32..320 kbps（不在 Layer III 表中的值会吸附到最近合法项）。
- 多相分析滤波器组产生 32 个子带；默认使用长窗。短块及其 start/stop 过渡窗已实现，但默认关闭（`MP3EncoderShortThreshold = 0.0`）。
- 码率控制对每个 granule 的单个全局增益做二分，再把帧内剩余比特分给两个 granule。按带缩放因子、心理声学掩蔽模型与联合立体声已经实现并测量过，但因为没有按带增益时没有带来质量提升，所以被有意保留为关闭状态。
- CBR 路径使用 Layer III bit reservoir：一帧的主数据可以从前面帧未用完的负载空间开始。VBR 路径（`VbrTargetSnr` 在 20..80）按计划为每帧选择码率，并保持 `main_data_begin = 0`，不从 reservoir 借位。
- `MP3_ENC_TOP_LINES_ZERO` 会省略最后两条 MDCT 线（44.1 kHz 下约 22 kHz），因为第三方解码器对此存在分歧；这样可以让编码器的输出流与其他解码器保持一致。
- 可选的 Xing/Info 帧（`WriteInfoFrame`）保存帧数与 LAME delay/padding，用于无缝播放。

## 解码器流水线

- 语法与滤波流程遵循 miniaudio/minimp3 血统，对应 ISO/IEC 11172-3 与 13818-3；解码 MPEG-1/2/2.5 Layer III，并保留同帧头的 Layer I/II 路径。
- `TMP3Decoder.InitStream` / `InitFile` / `InitMemory` 加载流，跳过 ID3v2，解析 Xing/Info 与 LAME 标签，检测无缝延迟/填充，并计算 PCM 帧数。`ReadPcmFrames` 返回交错 float32 样本，`SeekToPcmFrame` 重新定位游标。
- 每帧流程：帧头解析、Layer III side info、bit reservoir 恢复、Huffman 解码、反量化、立体声处理、混叠抑制、IMDCT 与多相合成；四种块类型都已处理。
- 存在 Xing/LAME 信息时，无缝输出会裁掉编码器延迟与填充。LAME 标签搜索限制在当前 Xing/Info 帧内，避免后续音频帧中的文本被误认为 delay/padding。
- `MP3DetectStream` 是给文件选择器与容器解复用器用的嗅探辅助函数，会恢复流位置。

## SIMD 开关

- `MP3SetSimdEnabled(True/False)` 切换 SSE2 合成内核；`MP3SimdAvailable` 报告当前构建的目标是否携带内核，`MP3SimdStatus` 返回人类可读的摘要。
- FPC x86/x64 构建使用内联汇编内核；Delphi Win64 无法编译内联汇编，因此 `MP3.Simd.Obj.inc` 链接预编译的 `mp3_sse2_win64.obj`（源为 `mp3_sse2_win64.s`，由 `build_obj.ps1` / `build_obj.sh` 从 `mp3_sse2_x64.s.in` 生成）。
- 其它目标原样编译可移植 Pascal 路径。
- 环境变量覆盖：`MP3_SIMD=1` 在初始化后启用内核；`MP3_SIMD_FORCE_PASCAL=1` 永不启用它们，即使 CPU 支持。
- 当构建链接了内核且 CPU 支持 SSE2 时，开关初始开启；`MP3SetSimdEnabled(False)` 可在运行时强制走参考 Pascal 路径。

## 独立化过程中修复的正确性问题

这些缺陷是在审查与回归测试剥离后的代码时发现的；每项修复在源码中也有行内说明：

1. `MP3.BitWriter.MP3BWPutBits`：缓冲区扩容后，清零从 `needBytes` 开始，而不是从旧长度开始，留下未清零的新字节，导致后续 OR 写入读到堆垃圾。现在会记录旧长度并清零所有新增字节。
2. `MP3.pas ParseWav`：奇数大小的未知 chunk 在跳过路径与 chunk 循环结束后各加了一次 pad，导致下一个 chunk 错位。现在每个非 data chunk 只加一次 pad。
3. `MP3ProbeWavStream`：现在会拒绝 8/16/24/32 之外的位深以及 0 声道，与读取器支持范围一致。
4. `MP3WriteWavStream`：拒绝写出后 RIFF 大小字段会溢出的 PCM 数据，而不是写出回绕的头。
5. `MP3.Decoder.ParseXing`：LAME 标签搜索限制在 Xing/Info 帧内。
6. `TMP3Decoder.ReadPcmFrames`：源偏移使用 `NativeInt` 运算，避免超过 2 GB 的文件出现 32 位溢出。
7. `TMP3Encoder.EncodeAll`：帧数记账使用 64 位运算，避免接近 `High(Integer)` 时溢出。
8. `MP3EncodeWavStream`：收窄为 `Integer` 之前检查帧数是否超过 `High(Integer) div Channels`。
9. `MP3WriteWavStream` 与编码器输入级：NaN 检测改用 `IsNan` / `IsInfinite`，而不是 `(x <> x)` 写法——FPC 会把后者折叠为 False，让 NaN 流入 `Round` 或 DSP 循环。非有限样本变为静音；WAV 写出器中的无穷大按范围比较钳位。

## 已知限制

- 编码器每个 granule 只有一个全局增益，没有启用的心理声学模型、缩放因子或联合立体声。普通音乐在 128 kbps 及以上可接受；高密度噪声立体声在 128 kbps 会丢失细节。回归测试中单音与普通音乐的相关度约为 1.0。
- 约 160 kbps 以上，由于最细的量化方案已经能装下，额外码率大多不会被用掉；要利用余量需要每带更多增益级。
- 短块已实现但默认关闭。`subblock_gain` 输出为 0，因为实测非零值更差；具体原因尚未完全弄清。
- VBR 不使用 bit reservoir；CBR 使用。
- 编码器一个实例只能用于一个线程；解码器实例可重入。
- 门面 WAV 读取器只接受单声道/立体声，门面写出器固定输出 16 位 PCM。
- Delphi Win64 使用链接的 SSE2 对象而不是内联汇编；其它目标使用可移植 Pascal 路径。
- `TMP3SimdInfo.Sse2` 报告 CPU 能力，`AsmLinked` 与 `Active` 报告构建/运行时状态；需要一起读。

## 验证摘要

Windows x64，FPC 3.2.2 + Lazarus 4.8 与 Delphi 13 Win64：

- 完整回归套件：200 项检查，两个编译器均为 `200 pass, 0 fail`、`RESULT: PASS`。
- CBR 128 kbps 输出与解码 WAV 的 SHA-256 与原 `Z.MP3` 库一致（哈希见根 README）。
- 全部 12 个 demo 已由 `pmmake` 重构工程并构建通过，`--selftest` 全部 PASS。