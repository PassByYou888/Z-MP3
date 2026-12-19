program _992_MP3_Decode;

{ Z-Mp3 decoder, Delphi only. The library is the one in the library src folder, found through
  the unit search path (the IDE's own or -U on the command line); the project
  names the units and carries no path. The one shared demo unit sits beside this
  folder and is named relatively.

    --selftest  MP3 -> WAV, then the WAV measured, result in <exe>_run.log
    --shot      show the window, render it to <exe>_screen.png, exit }

uses
  SysUtils,
  Vcl.Forms,
  _992_MP3_Decode_Frm in '_992_MP3_Decode_Frm.pas' {_992_MP3_Decode_Form},
  _MP3_Demo_Common in '..\_MP3_Demo_Common.pas',
  MP3.Types, MP3.Tables, MP3.BitWriter, MP3.Huffman,
  MP3.Filterbank, MP3.Simd, MP3.Encoder, MP3.Decoder, MP3;

{$R *.res}

begin
  Application.Initialize;
  Application.Title := 'Z-Mp3 Decoder';
  Application.CreateForm(T_992_MP3_Decode_Form, _992_MP3_Decode_Form);

  if DemoHasSwitch('--selftest') then
  begin
    _992_MP3_Decode_Form.Headless := True;
    DemoLogReset;
    try
      if _992_MP3_Decode_Form.RunSelfTest then
        Halt(0)
      else
        Halt(1);
    except
      on E: Exception do
      begin
        DemoLogLine(True, nil, 'EXCEPTION: ' + E.ClassName + ': ' + E.Message);
        Halt(2);
      end;
    end;
  end
  else if DemoHasSwitch('--shot') then
  begin
    _992_MP3_Decode_Form.Show;
    Application.ProcessMessages;
    if DemoHasSwitch('--dumpui') then
      DemoDumpUi(_992_MP3_Decode_Form, DemoFile('ui', '.log'));
    _992_MP3_Decode_Form.SaveExitArtifacts;
    Halt(0);
  end;

  Application.Run;
end.
