program _1607_ZTTS_MeloTTS_Batch;
{ _1607_ZTTS_MeloTTS_Batch - zTTS-MeloTTS Batch (Lazarus + FPC + LCL).
  UI is defined in the paired .lfm design file; this program only boots it.
  Command line: --auto  --endpoint=ipc:tts  --shot=<png path> }
{$mode objfpc}{$H+}
{$CODEPAGE UTF8}

uses
  {$IFDEF UNIX}
  cthreads,
  {$ENDIF}
  SysUtils, Interfaces, Forms, ZTTSBatch.Form;
{$R *.res}

var
  ZTTSBatchForm: TZTTSBatchForm;
begin
  RequireDerivedFormResource := True;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'Melo Theatre - Rehearsal Queue';
  Application.CreateForm(TZTTSBatchForm, ZTTSBatchForm);
  Application.Run;
  ExitCode := GDemoExitCode;
end.