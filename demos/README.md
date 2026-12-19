# Z-Mp3 演示程序

> English version: [README_en.md](README_en.md)

本目录为两套编译器各提供 6 个 GUI demo：

- `lazarus\` — Lazarus/FPC 工程（`.lpr` + `.lpi`，LCL 窗体 `.lfm` + `.pas`）
- `delphi\` — Delphi VCL 工程（`.dpr` + `.dproj`，VCL 窗体 `.dfm` + `.pas`）

两棵目录的用户可见行为一致，都支持 `--selftest` / `--shot` 开关，并直接使用 `..\src` 的库源码，不复制编解码器代码。所有路径均为相对路径。

## Demo 列表

| 目录 | 演示内容 |
|---|---|
| `_990_MP3_HelloWorld` | 显示库名、版本与 SIMD 状态，编码并解码一段测试音 |
| `_991_MP3_Encode` | WAV 转 MP3 编码界面，可选码率并显示进度日志 |
| `_992_MP3_Decode` | MP3 转 WAV 解码界面，显示探针与格式信息 |
| `_993_MP3_Batch` | 多模式批量编码/解码，并与源信号比较结果 |
| `_994_MP3_SimdLab` | Pascal 与 SSE2 内核基准，检查样本一致性并报告加速比 |
| `_995_MP3_BitrateCurve` | 在多个码率下编码多分音测试信号并输出质量曲线 |

每个目录包含窗体单元（`*_Frm.pas` + `.lfm`/`.dfm`）、主工程文件和 Delphi 的资源文件（`.rc` + `.RES`）。公共辅助单元 `_MP3_Demo_Common.pas` 位于各语言目录的 demo 文件夹旁边。

## 用 Pascal Make 生成并构建全部工程

在仓库根目录执行（`pmmake.exe` 来自 Z-PasMake：<https://github.com/PassByYou888/Z-PasMake>，放到 `PATH` 或直接调用其路径）：

```bat
:: 只重新生成 6 个 .lpi + 6 个 .dproj
pmmake demos\pmmake.pms

:: 生成并构建 Release（Delphi 通过全局库路径 / 环境变量找到库源码）
set DCC_UnitSearchPath=..\..\..\src
pmmake demos\pmmake.pms --build --mode=Release
```

`demos\pmmake.pms` 的行为：

- 用 `discover` 扫描 `lazarus\` 与 `delphi\` 下的每个主工程；
- `missing = generate; existing = replace`：缺少时生成，已存在时按脚本完整重构，避免残留旧路径或旧字段（每次生成结果确定、可重复）；
- `unitpath = '..\src'`：Lazarus `.lpi` 写入相对路径 `OtherUnitFiles = ..\..\..\src`；
- `emitpaths = off`：Delphi `.dproj` **不写入** `DCC_UnitSearchPath`，符合“Delphi 用全局编译参数管理库路径”的工作方式；
- 可执行文件输出到 `bin\lazarus\` 与 `bin\delphi\`；
- 编译中间文件按工程隔离到 `build\lazarus\<project>` 与 `build\delphi\<project>`；
- `modes = Debug, Release`，`defaultmode = Release`，优化级别 2，开启调试信息。

关于 Delphi 库路径：

- 命令行执行 `pmmake --build` 时，设置 `DCC_UnitSearchPath=..\..\..\src`；该值相对于每个 `.dproj` 所在目录，仓库复制到别处仍然有效。
- 如果你的 Delphi 全局 Library path 已经包含本仓库的 `src\`，可以省略这一行。
- 用 Delphi IDE 打开单个 `.dproj` 时，把本仓库的 `src\` 加入 IDE 的全局 Library path；项目文件里不写搜索路径。

所有工程文件中的路径都相对于工程文件自身，不包含机器相关的绝对路径；Lazarus 用 `lazbuild` 构建，Delphi 用 `msbuild` 的 Win64 Release 配置构建。

## 在 IDE 中打开单个工程

- **Lazarus**：打开 `.lpi`；生成的工程已带 `OtherUnitFiles = ..\..\..\src`，无需手改。
- **Delphi**：打开 `.dproj`；工程包含 Debug / Release 两个标准配置，默认 Release，Win64 目标；库搜索路径由 Delphi 全局 Library path 或命令行 `-U` / 环境变量提供，`.dproj` 本身不保存搜索路径。DCU 输出为相对路径 `..\..\build\delphi\<project>`，可执行文件输出为 `..\..\bin\delphi`。

## 运行时开关

每个 demo 都支持两个命令行开关：

- `--selftest` — 无界面运行自检，不等待用户操作；日志写到可执行文件同目录的 `<exe>_run.log`，成功时最后一行为 `RESULT: PASS`（SIMD 实验台还会附带帧数）。退出码 0 表示成功。
- `--shot` — 创建并显示窗体，渲染保存到 `<exe>_screen.png` 后退出，用于自动化视觉检查。

demo 运行时生成的文件（测试 WAV/MP3、日志、截图）留在可执行文件旁边的 `bin\<compiler>\`。批量 demo 还会使用 `demos\Temp\_993_MP3_Batch`（相对路径）并在完成后清理自己的文件。

## 界面与自动化

- 窗体分别在 Lazarus 窗体设计器（`.lfm`）与 Delphi 窗体设计器（`.dfm`）中设计，不使用纯代码搭 UI。
- 控件使用 `Anchor`，拖动或缩放窗口时布局跟随伸缩；正文不小于 12 pt。
- 界面文字为英文，每个窗体写明用途与操作路径；`--shot` 截图用于检查文字截断、控件重叠与前景/背景对比度。
- 无界面自检与截图均由程序自身完成，适合自动化回归。