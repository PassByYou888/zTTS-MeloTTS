program _1606_ZTTS_MeloTTS_Presets;
{ _1606_ZTTS_MeloTTS_Presets - zTTS-MeloTTS Presets (Lazarus + FPC + LCL).
  UI is defined in the paired .lfm design file; this program only boots it.
  Command line: --auto  --endpoint=ipc:tts  --shot=<png path> }
{$mode objfpc}{$H+}
{$CODEPAGE UTF8}

uses
  {$IFDEF UNIX}
  cthreads,
  {$ENDIF}
  SysUtils, Interfaces, Forms, ZTTSPresets.Form;
{$R *.res}

var
  ZTTSPresetsForm: TZTTSPresetsForm;
begin
  RequireDerivedFormResource := True;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'Melo Theatre - Playbill Presets';
  Application.CreateForm(TZTTSPresetsForm, ZTTSPresetsForm);
  Application.Run;
  ExitCode := GDemoExitCode;
end.