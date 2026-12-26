# Z-Mp3

> **Z 系开源项目导航**：本项目属于 Z 系开源生态。项目入口 [zpascal.net/capabilities.html?cat=media](https://zpascal.net/capabilities.html?cat=media) · 能力与下载总览 [zpascal.net](https://zpascal.net/) · 桌面工作台 [Z-Studio](https://zpascal.net/zstudio.html) · 开源主页 [GitHub @PassByYou888](https://github.com/PassByYou888) · 问题反馈 [Issues](https://github.com/PassByYou888/Z-MP3/issues)

> 中文版：[README.md](README.md) | English version: [README_en.md](README_en.md)

> **开发理念：以人类为中心，借助 AI 的力量。** 老张的所有项目都坚持这一原则：离开 AI 之后，人类仍然可以胜任并接手现有的开发。例如，你现在使用一个仓库的代码继续开发，可以完全脱离 AI，依靠源码、文档和常规工程流程独立完成；AI 只是加速开发的力量，不是接手项目的门槛。

**一个独立的纯 Pascal MP3 编解码库：MPEG-1 Layer III 编码器 + 解码器，支持 WAV / ID3 / Xing-LAME，兼容 FPC 3.2.2 与 Delphi 13，MIT。**

---

## 这个仓库有什么用

- **完整 MP3 编解码能力**：提供 MPEG-1 Layer III 编码（32 / 44.1 / 48 kHz，单声道 / 立体声，CBR 32–320 kbps 与 VBR）与解码（MPEG-1 / 2 / 2.5 Layer III，含同帧头的 Layer I/II 路径）；门面单元 `MP3.pas` 提供 WAV 读写、流 / 文件包装、MP3 探针、ID3v1/v2 跳过、Xing/LAME 无缝信息与 Seek；底层可直接使用 `TMP3Encoder`、`TMP3Decoder`。
- **只依赖标准 RTL**：9 个 `.pas` + 4 个 `.inc`，不依赖 `Z.Core`、`Z.Define.inc`、Z 渲染 / 光栅 / 服务器 / 统计模块，也不链接外部 DLL 或 C 库；把 `src\` 加入工程搜索路径即可使用。
- **双编译器、可验证**：同一份源码在 FPC 3.2.2 / Lazarus 4.8 与 Delphi 13（Win64）下通过 200 项回归检查，并与原 `Z.MP3` 库保持编码 / 解码输出的 SHA-256 一致；可选 SSE2 合成内核带运行时开关，未启用时走同一套可移植 Pascal 路径。
- **可修改、可裁剪、可集成**：MIT 许可，适合直接拷进桌面工具、命令行程序、服务端组件或学习工程；单元边界清晰，可以只保留需要的编码 / 解码 / WAV 部分。
- **降低集成成本与 token 开销**：这是一个剥离后的完善组件，接口、验证结论和演示都已就绪；接入新项目或让 AI 继续修改时，不需要重新阅读原有大体系。

### 适用场景

- 需要纯 Pascal 的 MP3 编码、解码或 WAV ↔ MP3 转换的桌面工具、命令行工具与服务端组件。
- 只需要 MP3 能力，不想引入大型媒体框架、Z 体系源码或外部动态库的项目。
- 对部署体积、源码可控性、跨编译器兼容性和可审计性敏感的项目。
- 作为学习 MPEG-1 Layer III 帧结构、Huffman 解码、MDCT / 滤波器组与双编译器 Pascal 工程组织的参考实现。

如果还需要容器封装、播放 / 采集、推流或复杂媒体管线，本仓库不承担这些职责，应选择更完整的体系，例如 Z-MediaKit、MiniAudioPortPascal 或 FFmpeg。Z-Mp3 也可以作为这些体系底层的 MP3 编解码组件使用。

---

## 独立组件说明

Z-Mp3 原本是 Z 系中深度绑定基础库的 `Z.MP3.*` 组件；经过 Pascal Unit Rewrite 改名与 Z 系剥离后，它成为一个独立小项目，可以直接复制、修改、分发并集成到任意 FPC / Lazarus 或 Delphi 工程中，不依赖也不再引入 Z 体系的任何单元。

---

## 算法、著作权与专利说明

> 本节不是法律意见。商业使用请结合所在法域咨询专业律师。

- **著作权与许可**：本仓库的源码、文档与构建脚本由作者编写，按根目录 [`LICENSE`](LICENSE) 中的 MIT 协议发布（Copyright (c) 2026 老张）。你可以自由使用、复制、修改、合并、发布、再许可和销售，只需在副本或重要部分保留版权声明与许可文本。
- **格式与实现**：实现对象是由 ISO/IEC 11172-3（MPEG-1 Audio）与 ISO/IEC 13818-3 定义的 MP3 格式。本仓库不包含这些标准文档的原文，也不包含 miniaudio / minimp3 等参考实现的 C 源码或外部库；解码器算法遵循 CC0 的 miniaudio / minimp3 血统，常量表取自其公开参考表。
- **算法**：MP3 编码与解码涉及的滤波器组、MDCT、Huffman 编码、量化与码率控制都是公开的数学与工程方法。著作权通常保护具体代码表达，不延及抽象算法、数学公式或格式思想；不同法域的具体认定不同，本说明不构成法律保证。
- **专利**：就作者所知，Fraunhofer 的 MP3 专利许可计划已于 2017 年结束，主要相关专利已到期；就作者所知未发现需要支付许可费的现行专利池，也不主张本实现落入任何有效专利。专利具有地域性和时效性，作者无法对任何国家或地区的专利状况作保证；计划大规模商业分发、硬件嵌入或进入专利活跃市场时，请自行检索或寻求法律意见。
- **名称与标识**：`Z-Mp3` 用于表明这是一个独立实现，不代表 Fraunhofer、ISO/IEC、MPEG 或 Z 系原项目的官方认证、赞助或背书，请勿以官方实现的名义宣传。
- **无担保**：本项目按“现状”提供，不提供任何明示或暗示担保，使用风险由使用者自行承担，详见 [`LICENSE`](LICENSE)。

---

## 仓库结构与使用

```text
src/                    库本体：9 个 .pas + 4 个 .inc（编解码、门面、常量表、可选 SSE2）
  README.md             中文技术笔记（依赖边界、流水线、修复记录、限制）
  README_en.md          English technical notes
demos/                  6 个 Lazarus + 6 个 Delphi GUI demo，以及 pmmake 构建脚本
  pmmake.pms            生成 / 重构全部 .lpi 与 .dproj 并构建
  README.md             中文演示与构建说明
  README_en.md          English demo and build notes
  screenshots/          6 张 q50 JPG 界面截图（首页 README 末尾直接展示）
README.md               中文说明（本文件）
README_en.md            英文说明
LICENSE                 MIT 许可证
```

**最小使用方式**：把 `src\` 加入工程搜索路径（Lazarus 的 `OtherUnitFiles`，或 Delphi 的全局 Library path / 命令行 `-U`），然后：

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

**构建与演示**：仓库附带 12 个界面 demo（Lazarus `.lfm` + `.pas` 与 Delphi `.dfm` + `.pas`），全部由 `pmmake`（Z-PasMake）管理，工程文件只使用相对路径：

```bat
:: 只重新生成 6 个 .lpi + 6 个 .dproj
pmmake demos\pmmake.pms

:: 生成并构建 Release（Delphi 通过全局库路径 / 环境变量找到库源码）
set DCC_UnitSearchPath=..\..\..\src
pmmake demos\pmmake.pms --build --mode=Release
```

`.dproj` 不写入库搜索路径（`emitpaths = off`）；也可在 Delphi 全局 Library path 中加入 `src\` 后省略环境变量。每个 demo 支持 `--selftest`（结果写 `<exe>_run.log`）与 `--shot`（自动截图后退出）。更多细节见 [`demos\README.md`](demos/README.md) 与 [`src\README.md`](src/README.md)。

---

## 项目状态与边界

- **核心能力**：✅ MP3 编码、MP3 解码、WAV 读写、帧头 / MP3 探针、ID3v1/v2 跳过、Xing/LAME 无缝信息、Seek、流与文件门面 API、可选 SSE2 内核。
- **编译器验证**：✅ FPC 3.2.2 + Lazarus 4.8、Delphi 13（Studio 37.0）Win64；200 项回归检查 `200 pass, 0 fail`；编码 MP3 与解码 WAV 的 SHA-256 与原 `Z.MP3` 库一致。
- **演示工程**：✅ 12 个 demo（6 Lazarus + 6 Delphi）由 `pmmake` 统一生成 / 重构并构建通过，`--selftest` 12/12 PASS。
- **跨平台**：⚠️ 当前仅 Windows x64 完成双编译器实测；Linux、macOS、FreeBSD、32 位 x86、AArch64 等目标保留可移植路径或汇编对象生成脚本，但需自行验证。
- **能力边界**：编码器仅支持 MPEG-1 Layer III 的 32 / 44.1 / 48 kHz 单声道 / 立体声，默认单全局增益，无启用的心理声学模型、按带缩放因子或联合立体声；门面 WAV 读取仅单声道 / 立体声，写出固定 16 位 PCM；不提供播放、录制、流媒体、容器封装或其他音频格式。完整限制见 [`src\README.md`](src/README.md)。

---

## 许可证

MIT —— 允许自由使用、复制、修改、分发、再许可与销售，仅需保留版权声明与许可文本；软件按“现状”提供，不附带担保。详见 [`LICENSE`](LICENSE)。

---

## 相关项目：Z 系音视频技术体系

Z 系音视频技术体系由**音视频应用框架**、**基础视频支持库**和**基础音频支持库**组成。各仓库之间**没有强制代码依赖**，都能单独复制使用；但在技术体系上它们同属一个整体，由上层应用框架把编解码库集结成一套完整的纯 Pascal 媒体栈。

- **音视频应用框架（上层，集结编解码库）**
  - **[Z-MediaKit](https://github.com/PassByYou888/Z-MediaKit)** —— 纯 Pascal 音视频容器、播放与流媒体框架：原生完成 MP4 / MKV / FLAC 的封装与解封装，调度 H.264 / H.265 视频编解码与 MP3 / AAC / FLAC / Opus 音频编解码（在 `dep/` 中以 `Z.*` 原名随库提供），支持 RTSP / RTMP 推流拉流和以音频为主时钟的原生播放器。
  - **[MiniAudioPortPascal](https://github.com/PassByYou888/MiniAudioPortPascal)** —— 应用级 Pascal 音频框架：把 MP3 / AAC / FLAC / Opus 四个基础音频编解码库（以 `MA.MP3.*` / `MA.AAC.*` / `MA.FLAC.*` / `MA.Opus.*` 形态）连同 MiniAudio 引擎、播放与采集、混音和空间音效集结为一套统一的 `MA.*` 音频栈。
- **基础视频支持库（视频编解码，独立仓库）**
  - **[Z-H264](https://github.com/PassByYou888/Z-H264)** —— 纯 Pascal H.264 Baseline 编解码库：Annex-B 裸流读写门面、片级并行多线程编码、多线程解码、Win64 x64 SIMD，GPL-3.0-or-later。
  - **[Z-H265](https://github.com/PassByYou888/Z-H265)** —— 纯 Pascal H.265/HEVC 帧内 IRAP 编解码库：Annex-B 裸流读写门面、16x16 CTB 帧内编码与解码、片级并行多线程和帧级批解码、Win64 x64 SIMD，GPL-3.0-or-later。
  - **[Z-GIF](https://gitee.com/passbyyou888/Z-GIF)** —— 纯 Pascal GIF87a/GIF89a 编解码库：完整 LZW、精确/中位切分 256 色量化、Floyd-Steinberg 抖动、透明、隔行、delta 动画优化、逐帧合成、TMRaster 门面，GPL-3.0-or-later。
- **基础音频支持库（音频编解码，四个库互不依赖）**
  - **[Z-MP3](https://github.com/PassByYou888/Z-MP3)** —— 独立的纯 Pascal MP3 编解码库（MPEG-1 Layer III 编码器 + 解码器，支持 WAV / ID3 / Xing-LAME）。
  - **[Z-AAC](https://github.com/PassByYou888/Z-AAC)** —— 独立的纯 Pascal AAC-LC 编解码库（支持 ADTS / M4A / WAV 读写）。
  - **[Z-Flac](https://github.com/PassByYou888/Z-Flac)** —— 独立的纯 Pascal 原生 FLAC 编解码库。
  - **[Z-Opus](https://github.com/PassByYou888/Z-Opus)** —— 独立的纯 Pascal Opus（CELT-only）与 Ogg Opus 编解码库。
- **构建工具**：**[Z-PasMake / pmmake](https://github.com/PassByYou888/Z-PasMake)** —— 上述仓库的演示工程统一由 pmmake 生成与构建。

**本仓库在体系中的位置**：本仓库（Z-MP3）是**基础音频支持库**，只解决一种音频格式的编解码；四个基础音频库之间互不依赖。把它们集结成应用级音频框架的是 [MiniAudioPortPascal](https://github.com/PassByYou888/MiniAudioPortPascal)；把音频编解码与视频（[Z-H264](https://github.com/PassByYou888/Z-H264)、[Z-H265](https://github.com/PassByYou888/Z-H265)）连同 MP4 / MKV / FLAC 容器封装、播放与 RTSP / RTMP 推拉流连成一体的是 [Z-MediaKit](https://github.com/PassByYou888/Z-MediaKit)（其 `dep/` 中以 `Z.MP3.*` / `Z.AAC.*` / `Z.FLAC.*` / `Z.Opus.*` 形态带入这些音频编解码单元）。

---

## 技术体系构成

按项目源码文件归类：

- 音频编解码与语音体系（S16）

---

## 代码量统计

- 代码行（非空、非注释）：12,481 行
- 物理行：16,323 行
- 代码文件：43 个
- 语言构成：Pascal 12,011 行（96.2%）；ASM 281 行（2.3%）；Shell/Bat/PS 189 行（1.5%）
- 统计口径：代码行为非空且非注释行，不统计二进制、窗体与工程描述文件。

---

## AI 重生成成本假设估算

> 说明：本仓库代码不一定是全部由 AI 生成，很多可能由人工编写；以下仅为“如果本项目全部代码由 AI 从零重新生成”的假设性估算，不代表实际发生费用。价格按 2026 年 12 月 API 标价（1 美元 ≈ 7.1 元人民币）；假设白天工作（不使用 DeepSeek 夜间空闲折扣），按统计学估算，平均每个项目会失败 3 次以上；这里按 3 次失败保守计算（1 次成功 + 3 次失败重试，共 4 次尝试），每轮尝试按源码 token 的输入 5 倍、输出 2 倍计算，不含缓存与 Batch 折扣。
>
> 所有项目都不是凭空造出来的，而是在反反复复的失败、跌倒与重试中不断尝试做出来的，这也是 AI 智能体开发项目的常态。在智能体与 AI 时代普及之前，作者经常推翻自己的设计与架构；每一次推翻都是一次进步，每一次推翻也都是从头再来。大家可以从 ZServer4D，以及从 ZNet 到 ZNetV2 等项目的演进中看到这种蛛丝马迹。

- 源码规模：约 180,803 tokens（按 3.34 字符/token 抽样换算）
- 假设 token 消耗：输入约 3,616,060 tokens、输出约 1,446,424 tokens
- DeepSeek（deepseek-v4-pro 白天价）：约 ¥71.60（$10.08）
- Claude（Claude Sonnet 5.5/5.6）：约 ¥154（$21.70）
- GPT（GPT-6.2 Sol）：约 ¥154（$21.70）

---

## 全部 Demo 界面截图

以下截图来自仓库自带的 MP3 GUI 实验台（Lazarus 与 Delphi 两套工程共享同一套界面与行为，共 12 个工程、6 类界面），已用 MemoryRaster 光栅库转为质量 50 的 JPG，保存在 `demos\screenshots\`。每张图同时对应 Lazarus 与 Delphi 两个同名工程。

**_990_MP3_HelloWorld**：入门自检台，显示库名、版本与 SIMD 状态，编码并解码一段 440 Hz 测试音。

![](demos/screenshots/_990_MP3_HelloWorld.jpg)

**_991_MP3_Encode**：WAV 转 MP3 编码台，可选码率并实时显示进度日志。

![](demos/screenshots/_991_MP3_Encode.jpg)

**_992_MP3_Decode**：MP3 转 WAV 解码台，显示探针与格式信息。

![](demos/screenshots/_992_MP3_Decode.jpg)

**_993_MP3_Batch**：多模式批量编码/解码，并与源信号比较结果。

![](demos/screenshots/_993_MP3_Batch.jpg)

**_994_MP3_SimdLab**：Pascal 与 SSE2 内核基准，检查样本一致性并报告加速比。

![](demos/screenshots/_994_MP3_SimdLab.jpg)

**_995_MP3_BitrateCurve**：在多个码率下编码多分音测试信号并输出质量曲线。

![](demos/screenshots/_995_MP3_BitrateCurve.jpg)

---

## 授权与法律风险自评清单

> 本清单为工程自评，不构成法律意见，也不构成权利无瑕疵担保；使用或分发前请阅读根 `LICENSE`、`THIRD_PARTY_NOTICES.md` 与 `LICENSES/`。

- **根许可**：MIT（见根目录 `LICENSE`）；第三方组件（如有）保留其原许可。
- **源码再分发**：保留根 `LICENSE`、版权声明、源文件头归属与第三方许可提示；修改第三方文件须保留原声明并注明修改。
- **二进制与模型分发**：随包附带本仓库的许可与第三方声明；若 Release 附件包含第三方库/模型，按上游要求附带其许可全文与归属。
- **商业/闭源分发**：可保留版权与许可声明后使用原创部分；如包含 GPL/LGPL/专有第三方文件，须先逐项核对其义务并替换或取得授权。
- **专利与标准**：如涉及编解码、算法、模型或行业标准，仓库许可不授予专利许可，商业分发前自行做 FTO/专利评估。
- **无担保**：软件按“现状”提供，不附带适销性、特定用途适用性或不侵权担保，使用风险自担。
- **结论**：如不能接受上述任一残余风险，请先替换相关组件、取得授权或停止使用/分发。

## 关于作者

老张

Z 系基础库作者，长期使用 Pascal / Delphi / FPC 编写底层组件；本仓库是从自用体系中剥离出来的独立 MP3 组件。

欢迎提 Issue、PR 或直接拿去集成。采用前请务必自行编译并验证你的实际场景。

2026，个人维护，按需更新。
