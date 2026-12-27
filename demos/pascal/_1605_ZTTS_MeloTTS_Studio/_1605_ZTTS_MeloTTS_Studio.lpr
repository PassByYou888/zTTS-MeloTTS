program _1605_ZTTS_MeloTTS_Studio;
{ _1605_ZTTS_MeloTTS_Studio - zTTS-MeloTTS Studio (Lazarus + FPC + LCL).
  UI is defined in the paired .lfm design file; this program only boots it.
  Command line: --auto  --endpoint=ipc:tts  --shot=<png path> }
{$mode objfpc}{$H+}
{$CODEPAGE UTF8}

uses
  {$IFDEF UNIX}
  cthreads,
  {$ENDIF}
  SysUtils, Interfaces, Forms, ZTTSStudio.Form;
{$R *.res}

var
  ZTTSStudioForm: TZTTSStudioForm;
begin
  RequireDerivedFormResource := True;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'Melo Theatre - Bilingual Stage Desk';
  Application.CreateForm(TZTTSStudioForm, ZTTSStudioForm);
  Application.Run;
  ExitCode := GDemoExitCode;
end.