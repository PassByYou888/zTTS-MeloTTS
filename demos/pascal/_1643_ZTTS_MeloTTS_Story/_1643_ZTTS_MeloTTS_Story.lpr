program _1643_ZTTS_MeloTTS_Story;
{ _1643_ZTTS_MeloTTS_Story - zTTS-MeloTTS Story (Lazarus + FPC + LCL).
  UI is defined in the paired .lfm design file; this program only boots it.
  Command line: --auto  --endpoint=ipc:tts  --shot=<png path> }
{$mode objfpc}{$H+}
{$CODEPAGE UTF8}

uses
  {$IFDEF UNIX}
  cthreads,
  {$ENDIF}
  SysUtils, Interfaces, Forms, ZTTSStory.Form;
{$R *.res}

var
  ZTTSStoryForm: TZTTSStoryForm;
begin
  RequireDerivedFormResource := True;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'Melo Theatre - Act Storyboard';
  Application.CreateForm(TZTTSStoryForm, ZTTSStoryForm);
  Application.Run;
  ExitCode := GDemoExitCode;
end.