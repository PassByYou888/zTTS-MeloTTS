program _1644_ZTTS_MeloTTS_Duel;
{ _1644_ZTTS_MeloTTS_Duel - zTTS-MeloTTS Duel (Lazarus + FPC + LCL).
  UI is defined in the paired .lfm design file; this program only boots it.
  Command line: --auto  --endpoint=ipc:tts  --shot=<png path> }
{$mode objfpc}{$H+}
{$CODEPAGE UTF8}

uses
  {$IFDEF UNIX}
  cthreads,
  {$ENDIF}
  SysUtils, Interfaces, Forms, ZTTSDuel.Form;
{$R *.res}

var
  ZTTSDuelForm: TZTTSDuelForm;
begin
  RequireDerivedFormResource := True;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'Melo Theatre - Bilingual Duel';
  Application.CreateForm(TZTTSDuelForm, ZTTSDuelForm);
  Application.Run;
  ExitCode := GDemoExitCode;
end.