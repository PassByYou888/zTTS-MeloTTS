program _1609_ZTTS_MeloTTS_Diag;
{ _1609_ZTTS_MeloTTS_Diag - zTTS-MeloTTS Diag (Lazarus + FPC + LCL).
  UI is defined in the paired .lfm design file; this program only boots it.
  Command line: --auto  --endpoint=ipc:tts  --shot=<png path> }
{$mode objfpc}{$H+}
{$CODEPAGE UTF8}

uses
  {$IFDEF UNIX}
  cthreads,
  {$ENDIF}
  SysUtils, Interfaces, Forms, ZTTSDiag.Form;
{$R *.res}

var
  ZTTSDiagForm: TZTTSDiagForm;
begin
  RequireDerivedFormResource := True;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'Melo Theatre - Stage Monitor';
  Application.CreateForm(TZTTSDiagForm, ZTTSDiagForm);
  Application.Run;
  ExitCode := GDemoExitCode;
end.