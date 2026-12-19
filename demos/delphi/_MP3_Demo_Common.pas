unit _MP3_Demo_Common;

{ Shared support for the _990.._995 demos.

  Everything here exists for one of two reasons:

    1. The demos must be portable. A demo, its input and its output all sit in
       one folder, and the folder can be copied anywhere and still work. So
       every path in this unit is derived from ParamStr(0) at run time - the
       exe's own directory - and never from an absolute path written into the
       code. Nothing is read from or written to %TEMP%, because the build box
       has several and a demo that hides its files there cannot be inspected.

    2. The file names must say which program made them. A file is
       "<exe base>_<what it is>.<ext>", e.g.
         _991_MP3_Encode_input.wav
         _991_MP3_Encode_run.log
         _991_MP3_Encode_screen.png
       so a folder holding several demos stays readable.

  On the screenshot: this machine has no usable desktop compositor - a screen
  copy and PrintWindow both come back as a blank sheet - while WM_PRINT with
  PRF_CHILDREN renders the real window, native child controls included. The
  capture routine therefore tries the methods in turn, scores each result and
  keeps the best, and the score is written to the run log so a blank picture
  can never pass silently. }

{$H+}

interface

uses
  SysUtils, Classes, Types,
  Vcl.Forms, Vcl.Controls, Vcl.StdCtrls, Vcl.Graphics;

const
  { Every test tone in the demos is written at this rate; MPEG-1 Layer III only
    carries 32/44.1/48 kHz and 44.1 is the least surprising one. }
  DEMO_TONE_RATE = 44100;

type
  { The bitmap the capture code renders into. It carries one name here so the
    capture code reads the same whether or not the unit name is qualified. }
  TDemoBitmap = Vcl.Graphics.TBitmap;

{ ---------------------------------------------------------------------------
  Paths. All of them resolve against the folder the exe sits in, so copying the
  exe plus its input files to another machine keeps every demo working.
  --------------------------------------------------------------------------- }

{ The exe file name without extension, e.g. "_991_MP3_Encode". }
function DemoBaseName: string;

{ The exe's folder, with a trailing delimiter, or '' when the exe was started
  with a bare name and the folder is the current one. }
function DemoDir: string;

{ "<exe folder><exe base>_<aTag><aExt>". aTag is a lower case word that says
  what the file holds, aExt carries its own dot. }
function DemoFile(const aTag, aExt: string): string;

{ The two files every demo leaves behind when it is driven headless. }
function DemoRunLog: string;
function DemoScreenShot: string;

{ ---------------------------------------------------------------------------
  Logging
  --------------------------------------------------------------------------- }

{ Truncates the run log, called once at the start of a headless run so repeated
  runs do not pile up. }
procedure DemoLogReset;

{ One log line. Headless goes to the run log next to the exe (a GUI binary has
  no stdout), interactive goes to the memo. The file is opened and closed per
  line on purpose: a demo that is killed mid-run still leaves a complete log. }
procedure DemoLogLine(aHeadless: Boolean; aMemo: TMemo; const aText: string);

{ ---------------------------------------------------------------------------
  Small helpers shared by the demos
  --------------------------------------------------------------------------- }

{ Writes a WAV of aFrames frames per channel, 16 bit PCM, aFreq Hz sine. }
function DemoMakeToneWav(const aFileName: string; aFrames, aRate, aChannels: Integer;
  aFreq, aAmp: Double): Boolean;

function DemoFileSize(const aFile: string): Int64;

function DemoSizeText(aBytes: Int64): string;

{ Human readable duration of aFrames at aRate. }
function DemoDurationText(aFrames: Int64; aRate: Integer): string;

{ Milliseconds since boot, for the timings the demos print. }
function DemoTickCount: Int64;

{ ---------------------------------------------------------------------------
  Window capture and the two scripted entry points
  --------------------------------------------------------------------------- }

{ Renders aForm into aFile as PNG and returns True only when the picture carries
  detail, i.e. it is not a blank sheet. The method that won and its score are
  appended to the run log when aHeadless is set. }
function DemoCaptureForm(aForm: TForm; const aFile: string;
  aHeadless: Boolean; aMemo: TMemo): Boolean;

{ True when the command line carries aSwitch, e.g. '--selftest'. }
function DemoHasSwitch(const aSwitch: string): Boolean;

{ Diagnostic: writes every control's class, name, bounds and anchors to aFile.
  Temporary, used to find out why a layout that reads correctly in the resource
  file lands in the wrong place at run time. }
procedure DemoDumpUi(aForm: TForm; const aFile: string);

implementation

uses
  Vcl.Imaging.pngimage;

const
  WM_PRINT_MSG = $0317;
  { PRF_NONCLIENT | PRF_CLIENT | PRF_CHILDREN | PRF_ERASEBKGND. The frame comes
    along so that the children, which are placed in window coordinates, stay in
    step with the client area; the clip from the visible frame removes the
    shadow margin afterwards. }
  DEMO_PRF_ALL = $02 or $04 or $10 or $08;
  DWMWA_EXTENDED_FRAME_BOUNDS = 9;
  { Below this a capture counts as a blank sheet. A form with any text at all
    scores in the thousands, so the margin is wide and there is no tuning here. }
  DEMO_MIN_DETAIL = 200;

{ The two Win32 entry points are bound by name instead of pulling in the
  Windows unit: in the FPC Windows unit a type named TBitmap is also in scope,
  and an unqualified TBitmap.Create in this unit then stops compiling. Binding
  three symbols is cheaper than qualifying every bitmap in every demo. }
function DemoGetWindowRect(hWnd: NativeUInt; var aRect: TRect): LongBool; stdcall;
  external 'user32' name 'GetWindowRect';
function DemoSendMessage(hWnd: NativeUInt; aMsg: Cardinal; aWParam: NativeUInt;
  aLParam: NativeInt): NativeInt; stdcall; external 'user32' name 'SendMessageW';
function DemoGetDC(hWnd: NativeUInt): NativeUInt; stdcall;
  external 'user32' name 'GetDC';
function DemoReleaseDC(hWnd, aDC: NativeUInt): Integer; stdcall;
  external 'user32' name 'ReleaseDC';
function DemoBitBlt(aDest: NativeUInt; aX, aY, aW, aH: Integer; aSrc: NativeUInt;
  aSrcX, aSrcY: Integer; aRop: Cardinal): LongBool; stdcall;
  external 'gdi32' name 'BitBlt';
function DemoGetTickCount64: UInt64; stdcall; external 'kernel32' name 'GetTickCount64';
function DemoPrintWindow(hWnd, aDC: NativeUInt; aFlags: Cardinal): LongBool; stdcall;
  external 'user32' name 'PrintWindow';
function DemoSetViewportOrgEx(aDC: NativeUInt; aX, aY: Integer;
  aOld: Pointer): LongBool; stdcall; external 'gdi32' name 'SetViewportOrgEx';
function DemoDwmGetWindowAttribute(hWnd: NativeUInt; aAttr: Cardinal;
  aValue: Pointer; aSize: Cardinal): Integer; stdcall;
  external 'dwmapi' name 'DwmGetWindowAttribute';

function DemoBaseName: string;
begin
  Result := ChangeFileExt(ExtractFileName(ParamStr(0)), '');
  if Result = '' then
    Result := 'demo';
end;

function DemoDir: string;
begin
  { ExtractFilePath already ends with the delimiter, or is empty when the exe
    was started as a bare name. }
  Result := ExtractFilePath(ParamStr(0));
end;

function DemoFile(const aTag, aExt: string): string;
begin
  Result := DemoDir + DemoBaseName + '_' + aTag + aExt;
end;

function DemoRunLog: string;
begin
  Result := DemoFile('run', '.log');
end;

function DemoScreenShot: string;
begin
  Result := DemoFile('screen', '.png');
end;

procedure DemoLogReset;
var
  fs: TFileStream;
begin
  { Opening with fmCreate and closing at once is the truncate; the file must
    exist afterwards so the first append finds it. }
  fs := TFileStream.Create(DemoRunLog, fmCreate);
  try
  finally
    fs.Free;
  end;
end;

procedure DemoLogLine(aHeadless: Boolean; aMemo: TMemo; const aText: string);
var
  fs: TFileStream;
  s: UTF8String;
  fn: string;
begin
  if not aHeadless then
  begin
    if aMemo <> nil then
    begin
      aMemo.Lines.Add(aText);
      { Keep the caret at the end so the newest line is the visible one. }
      aMemo.SelStart := Length(aMemo.Text);
      aMemo.SelLength := 0;
    end;
    Exit;
  end;
  fn := DemoRunLog;
  if FileExists(fn) then
    fs := TFileStream.Create(fn, fmOpenReadWrite or fmShareDenyNone)
  else
    fs := TFileStream.Create(fn, fmCreate);
  try
    fs.Seek(0, soEnd);
    s := UTF8String(aText) + sLineBreak;
    if Length(s) > 0 then
      fs.WriteBuffer(s[1], Length(s));
  finally
    fs.Free;
  end;
end;

function DemoMakeToneWav(const aFileName: string; aFrames, aRate, aChannels: Integer;
  aFreq, aAmp: Double): Boolean;
var
  fs: TFileStream;
  i, ch: Integer;
  dataBytes, riffBytes, byteRate, tag32: LongWord;
  blockAlign, bits, fmtTag, tag16: Word;
  v: SmallInt;
  tag: array [0 .. 3] of AnsiChar;
begin
  Result := False;
  if (aFrames <= 0) or (aRate <= 0) or (aChannels <= 0) then
    Exit;
  blockAlign := aChannels * 2;
  byteRate := LongWord(aRate) * blockAlign;
  dataBytes := LongWord(aFrames) * blockAlign;
  riffBytes := 36 + dataBytes;
  fs := TFileStream.Create(aFileName, fmCreate);
  try
    tag := 'RIFF'; fs.WriteBuffer(tag, 4);
    tag32 := riffBytes; fs.WriteBuffer(tag32, 4);
    tag := 'WAVE'; fs.WriteBuffer(tag, 4);
    tag := 'fmt '; fs.WriteBuffer(tag, 4);
    tag32 := 16; fs.WriteBuffer(tag32, 4);
    fmtTag := 1; fs.WriteBuffer(fmtTag, 2);
    tag16 := Word(aChannels); fs.WriteBuffer(tag16, 2);
    tag32 := LongWord(aRate); fs.WriteBuffer(tag32, 4);
    tag32 := byteRate; fs.WriteBuffer(tag32, 4);
    tag16 := blockAlign; fs.WriteBuffer(tag16, 2);
    bits := 16; fs.WriteBuffer(bits, 2);
    tag := 'data'; fs.WriteBuffer(tag, 4);
    tag32 := dataBytes; fs.WriteBuffer(tag32, 4);
    for i := 0 to aFrames - 1 do
    begin
      v := Round(32767.0 * aAmp * Sin(2.0 * Pi * aFreq * i / aRate));
      for ch := 0 to aChannels - 1 do
        fs.WriteBuffer(v, 2);
    end;
  finally
    fs.Free;
  end;
  Result := True;
end;

function DemoFileSize(const aFile: string): Int64;
var
  fs: TFileStream;
begin
  Result := 0;
  if not FileExists(aFile) then
    Exit;
  { The stream knows its own size, which avoids FindFirst and the name clash it
    brings on both compilers. }
  fs := TFileStream.Create(aFile, fmOpenRead or fmShareDenyNone);
  try
    Result := fs.Size;
  finally
    fs.Free;
  end;
end;

function DemoSizeText(aBytes: Int64): string;
begin
  if aBytes >= 1024 * 1024 then
    Result := Format('%.2f MB', [aBytes / (1024 * 1024)])
  else if aBytes >= 1024 then
    Result := Format('%.1f KB', [aBytes / 1024])
  else
    Result := Format('%d B', [aBytes]);
end;

function DemoDurationText(aFrames: Int64; aRate: Integer): string;
begin
  if aRate <= 0 then
    Result := 'n/a'
  else
    Result := Format('%.2f s', [aFrames / aRate]);
end;

function DemoTickCount: Int64;
begin
  Result := Int64(DemoGetTickCount64);
end;

function DemoHasSwitch(const aSwitch: string): Boolean;
var
  i: Integer;
begin
  Result := False;
  for i := 1 to ParamCount do
    if SameText(ParamStr(i), aSwitch) then
      Exit(True);
end;

procedure DemoDumpUi(aForm: TForm; const aFile: string);
var
  i, j: Integer;
  c: TControl;
  sl: TStringList;
  flags: string;
begin
  sl := TStringList.Create;
  try
    sl.Add(Format('form %s client=%dx%d ppi=%d font.height=%d',
      [aForm.ClassName, aForm.ClientWidth, aForm.ClientHeight,
       aForm.PixelsPerInch, aForm.Font.Height]));
    for i := 0 to aForm.ControlCount - 1 do
    begin
      c := aForm.Controls[i];
      flags := '';
      if akLeft in c.Anchors then
        flags := flags + 'L';
      if akTop in c.Anchors then
        flags := flags + 'T';
      if akRight in c.Anchors then
        flags := flags + 'R';
      if akBottom in c.Anchors then
        flags := flags + 'B';
      sl.Add(Format('%-12s %-14s l=%4d t=%4d w=%4d h=%4d anchor=%s',
        [c.ClassName, c.Name, c.Left, c.Top, c.Width, c.Height, flags]));
    end;
    { Sibling overlap: the one defect a screenshot cannot be trusted to show
      after it has been scaled, and the one that makes a demo look broken. }
    for i := 0 to aForm.ControlCount - 1 do
      for j := i + 1 to aForm.ControlCount - 1 do
        with aForm.Controls[i] do
          if (aForm.Controls[i].Visible and aForm.Controls[j].Visible) and
             (Left < aForm.Controls[j].Left + aForm.Controls[j].Width) and
             (aForm.Controls[j].Left < Left + Width) and
             (Top < aForm.Controls[j].Top + aForm.Controls[j].Height) and
             (aForm.Controls[j].Top < Top + Height) then
            sl.Add('OVERLAP ' + aForm.Controls[i].Name + ' <-> ' +
              aForm.Controls[j].Name);
    sl.SaveToFile(aFile);
  finally
    sl.Free;
  end;
end;

{ How much a captured bitmap actually carries. A blank sheet scores 0; a real
  render of a form with a memo full of text scores in the thousands. Only every
  other pixel is sampled, which is plenty for the decision and keeps the cost
  off the run time. }
function DemoDetailScore(aBmp: TDemoBitmap): Integer;
var
  x, y: Integer;
  c, bg: Cardinal;
  r, g, b: Integer;
begin
  Result := 0;
  if (aBmp.Width < 8) or (aBmp.Height < 8) then
    Exit;
  bg := Cardinal(aBmp.Canvas.Pixels[2, 2]);
  y := 2;
  while y < aBmp.Height do
  begin
    x := 2;
    while x < aBmp.Width do
    begin
      c := Cardinal(aBmp.Canvas.Pixels[x, y]);
      r := Abs(Integer(c and $FF) - Integer(bg and $FF));
      g := Abs(Integer((c shr 8) and $FF) - Integer((bg shr 8) and $FF));
      b := Abs(Integer((c shr 16) and $FF) - Integer((bg shr 16) and $FF));
      if r + g + b > 60 then
        Inc(Result);
      Inc(x, 2);
    end;
    Inc(y, 2);
  end;
end;

function DemoSavePng(aBmp: TDemoBitmap; const aFile: string): Boolean;
var
  png: TPngImage;
begin
  png := TPngImage.Create;
  try
    try
      png.Assign(aBmp);
      png.SaveToFile(aFile);
      Result := True;
    except
      { A capture that cannot be written is not fatal: the demo keeps running
        and the log says so, so the caller gets a plain False instead of an
        exception escaping from a close handler. }
      Result := False;
    end;
  finally
    png.Free;
  end;
end;

function DemoCaptureForm(aForm: TForm; const aFile: string;
  aHeadless: Boolean; aMemo: TMemo): Boolean;
var
  wr, vr: TRect;
  ox, oy: Integer;
  p0: TPoint;
  w, h, i, score, best: Integer;
  bmp: TDemoBitmap;
  dc: NativeUInt;
  method: string;
  bestBmp: TDemoBitmap;
begin
  Result := False;
  if (aForm = nil) or not aForm.HandleAllocated then
    Exit;

  { Geometry first, because the two coordinate systems are not the same one:
    the window paints its own client area at the DC origin, while PRF_CHILDREN
    positions the child windows in window coordinates. Painting the client area
    alone therefore lands every edit and button one title bar too low, on top of
    the label above it. The capture is painted in window coordinates instead -
    frame included - and clipped to the visible frame.

    The visible frame is not GetWindowRect: on Windows 10 and 11 that rectangle
    also covers the drop shadow, and painting into it leaves strips of whatever
    was behind the window along the edges. DWM knows the real bounds. }
  DemoGetWindowRect(NativeUInt(aForm.Handle), wr);
  vr := wr;
  if DemoDwmGetWindowAttribute(NativeUInt(aForm.Handle),
    DWMWA_EXTENDED_FRAME_BOUNDS, @vr, SizeOf(vr)) <> 0 then
    vr := wr;
  w := vr.Right - vr.Left;
  h := vr.Bottom - vr.Top;
  if (w < 8) or (h < 8) then
    Exit;
  { How far the visible frame starts inside the window rectangle; painting is
    shifted by this so the frame lands at 0,0 of the bitmap. }
  ox := vr.Left - wr.Left;
  oy := vr.Top - wr.Top;
  p0 := aForm.ClientToScreen(Point(0, 0));

  best := -1;
  bestBmp := nil;
  method := 'none';
  try
    for i := 0 to 2 do
    begin
      bmp := TDemoBitmap.Create;
      try
        { 24 bit: a 32 bit canvas carries alpha 0, and the PNG then saves as a
          blank sheet even when the colour channels hold the picture. }
        bmp.PixelFormat := pf24bit;
        bmp.SetSize(w, h);
        bmp.Canvas.Brush.Color := clWhite;
        bmp.Canvas.FillRect(Rect(0, 0, w, h));

        case i of
          0:
            begin
              { The window renders itself and its children into our canvas; no
                desktop compositor involved, which is why this one works on a
                session where a screen copy comes back white. }
              method := 'WmPrint';
              DemoSetViewportOrgEx(NativeUInt(bmp.Canvas.Handle), -ox, -oy, nil);
              DemoSendMessage(NativeUInt(aForm.Handle), WM_PRINT_MSG,
                NativeUInt(bmp.Canvas.Handle), DEMO_PRF_ALL);
              DemoSetViewportOrgEx(NativeUInt(bmp.Canvas.Handle), 0, 0, nil);
            end;
          1:
            begin
              method := 'PrintWindow';
              DemoSetViewportOrgEx(NativeUInt(bmp.Canvas.Handle), -ox, -oy, nil);
              DemoPrintWindow(NativeUInt(aForm.Handle),
                NativeUInt(bmp.Canvas.Handle), 2);
              DemoSetViewportOrgEx(NativeUInt(bmp.Canvas.Handle), 0, 0, nil);
            end;
        else
          begin
            method := 'ScreenBitBlt';
            dc := DemoGetDC(0);
            try
              DemoBitBlt(NativeUInt(bmp.Canvas.Handle), 0, 0, w, h, dc,
                vr.Left, vr.Top, $00CC0020);
            finally
              DemoReleaseDC(0, dc);
            end;
          end;
        end;

        score := DemoDetailScore(bmp);
        if aHeadless then
          DemoLogLine(aHeadless, aMemo, Format('shot: %s detail=%d',
            [method, score]));
        { The first method that renders something wins. Ranking by score would
          pick whichever attempt happened to catch more noise; the order below is
          the order of trust, and a method that returns a blank sheet is simply
          skipped. }
        if score >= DEMO_MIN_DETAIL then
        begin
          best := score;
          bestBmp := bmp;
          bmp := nil;
          Break;
        end;
      finally
        bmp.Free;
      end;
    end;

    if (bestBmp <> nil) and (best > 0) then
      Result := DemoSavePng(bestBmp, aFile);
    if aHeadless and not Result then
      DemoLogLine(aHeadless, aMemo,
        Format('shot: nothing rendered, best detail=%d, file not written', [best]));
  finally
    bestBmp.Free;
  end;
end;

end.
