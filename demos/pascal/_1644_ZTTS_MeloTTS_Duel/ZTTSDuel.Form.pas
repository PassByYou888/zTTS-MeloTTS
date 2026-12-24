unit ZTTSDuel.Form;
{ ============================================================================
  zTTS-MeloTTS Voice Duel Lab - A/B comparison over one LingoFuse endpoint.
  Same sentence, two selected voices, two side-by-side result cards.
  ============================================================================ }
{$mode objfpc}{$H+}
{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Controls, Forms, StdCtrls, ExtCtrls, ComCtrls, Graphics,
  Z.Core, Z.PascalStrings, Z.UPascalStrings,
  TTS.Types, TTS.Client, TTS.Service.Manager, TTSDemo.Kit, TTSGui.Core, TTSGui.Theme;

var
  GDemoExitCode: Integer = 1;

type
  TZTTSDuelForm = class(TForm)
    PnlHeader: TPanel;
    PaintBoxHeader: TPaintBox;
    LblTitle: TLabel;
    LblBadge: TLabel;
    LblPurpose: TLabel;
    PnlMain: TPanel;
    PnlLeft: TPanel;
    LblTextCap: TLabel;
    MemoText: TMemo;
    LblVACap: TLabel;
    CmbVoiceA: TComboBox;
    LblVBCap: TLabel;
    CmbVoiceB: TComboBox;
    LblSpeedCap: TLabel;
    LblSpeedVal: TLabel;
    TrkSpeed: TTrackBar;
    BtnDuel: TButton;
    BtnFolder: TButton;
    ProgressBusy: TProgressBar;
    LblStatus: TLabel;
    LblTip: TLabel;
    PnlRight: TPanel;
    PnlA: TPanel;
    LblACap: TLabel;
    LblAVoice: TLabel;
    MemoA: TMemo;
    BtnPlayA: TButton;
    PnlB: TPanel;
    LblBCap: TLabel;
    LblBVoice: TLabel;
    MemoB: TMemo;
    BtnPlayB: TButton;
    LblDuelLogCap: TLabel;
    MemoLog: TMemo;
    TimerPoll: TTimer;
  private
    FEndpoint: string;
    FManager: TTTSServiceManager;
    FInfo: TTTSServiceInfo;
    FVoices: TTTSVoiceList;
    FVoiceIds: TStringList;
    FWorker: TTTSOneShotThread;
    FServiceReady: Boolean;
    FServiceMsg: string;
    FInitDone: Boolean;
    FBusy: Boolean;
    FAuto: Boolean;
    FAutoPhase: Integer;
    FAutoTicks: Integer;
    FPhase: Integer;
    FLastVoice: string;
    FLastText: string;
    FAudioPathA: string;
    FAudioPathB: string;
    FResultA: TTTSSynthResult;
    FResultB: TTTSSynthResult;
    FLastResult: TTTSSynthResult;
    FLastPath: string;
    FLog: string;
    FShotPath: string;
    FExitCode: Integer;
    FPassed: Integer;
    FTotal: Integer;
    published
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormDestroy(Sender: TObject);
    procedure TimerPollTimer(Sender: TObject);
    procedure PaintBoxHeaderPaint(Sender: TObject);
    procedure BtnDuelClick(Sender: TObject);
    procedure BtnPlayAClick(Sender: TObject);
    procedure BtnPlayBClick(Sender: TObject);
    procedure BtnFolderClick(Sender: TObject);
    procedure TrkSpeedChange(Sender: TObject);
    private
    procedure InitService;
    procedure FillVoices(C: TTTSClient);
    procedure StartWorker(const AText, AVoice, AOutPath: string);
    procedure StartDuel;
    procedure PollWorker;
    procedure FinishDuel;
    procedure FinishAuto;
    function CurrentVoiceA: string;
    function CurrentVoiceB: string;
    function CurrentVoiceLabelA: string;
    function CurrentVoiceLabelB: string;
    function CurrentSpeed: Double;
    function FormatDuelResult(const ALabel: string; const R: TTTSSynthResult): string;
    procedure AddLog(const S: string);
    procedure SetStatus(const S: string; AOk: Boolean);
  public
  end;

implementation

{$R *.lfm}

const
  CEngineId = 'melotts';
  CEngineTitle = 'MeloTTS';
  CRepoName = 'zTTS-MeloTTS';
  CEngineShort = 'MeloTTS';
  CDuelText = 'The theatre is quiet tonight, yet every empty seat still holds a story.';

procedure TZTTSDuelForm.FormCreate(Sender: TObject);
begin
  FEndpoint := CmdValue('endpoint', TTS_DEFAULT_ENDPOINT);
  FAuto := HasCmd('auto');
  FShotPath := CmdValue('shot', '');
  FExitCode := 1;
  FInitDone := False;
  FBusy := False;
  FServiceReady := False;
  FPhase := 0;
  FLastResult.Ok := False;
  FResultA.Ok := False;
  FResultB.Ok := False;
  FAudioPathA := '';
  FAudioPathB := '';
  FVoiceIds := TStringList.Create;
  FLog := '';
  MemoLog.Clear;
  MemoA.Clear;
  MemoB.Clear;
  MemoText.Text := CDuelText;
  CmbVoiceA.Items.Add('Automatic default voice');
  CmbVoiceB.Items.Add('Automatic default voice');
  CmbVoiceA.ItemIndex := 0;
  CmbVoiceB.ItemIndex := 0;
  LblSpeedVal.Caption := '1.00x';
end;

procedure TZTTSDuelForm.FormShow(Sender: TObject);
begin
  if not FInitDone then TimerPoll.Enabled := True;
end;

procedure TZTTSDuelForm.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  if FWorker <> nil then
    begin
      FWorker.Terminate;
      FWorker.WaitFor;
      FreeAndNil(FWorker);
    end;
  GDemoExitCode := FExitCode;
end;

procedure TZTTSDuelForm.FormDestroy(Sender: TObject);
begin
  if FWorker <> nil then FreeAndNil(FWorker);
  if FVoiceIds <> nil then FreeAndNil(FVoiceIds);
  if FManager <> nil then
    begin
      DisposeObject(FManager);
      FManager := nil;
    end;
end;

procedure TZTTSDuelForm.PaintBoxHeaderPaint(Sender: TObject);
begin
  PaintTSHeader(PaintBoxHeader, C32(74, 16, 40), C32(107, 23, 55), C32(225, 29, 72), 1);
end;

procedure TZTTSDuelForm.AddLog(const S: string);
var
  line: string;
begin
  line := FormatDateTime('hh:nn:ss', Now) + '  ' + S;
  FLog := FLog + line + #13#10;
  MemoLog.Lines.Add(line);
end;

procedure TZTTSDuelForm.SetStatus(const S: string; AOk: Boolean);
begin
  LblStatus.Caption := S;
  if AOk then LblStatus.Font.Color := C32(22, 163, 74)
  else LblStatus.Font.Color := C32(220, 38, 38);
  AddLog(S);
end;

function TZTTSDuelForm.CurrentSpeed: Double;
begin
  Result := TrkSpeed.Position / 100.0;
end;

function TZTTSDuelForm.CurrentVoiceA: string;
begin
  Result := '';
  if (CmbVoiceA.ItemIndex >= 0) and (CmbVoiceA.ItemIndex < FVoiceIds.Count) then
    Result := FVoiceIds[CmbVoiceA.ItemIndex];
end;

function TZTTSDuelForm.CurrentVoiceB: string;
begin
  Result := '';
  if (CmbVoiceB.ItemIndex >= 0) and (CmbVoiceB.ItemIndex < FVoiceIds.Count) then
    Result := FVoiceIds[CmbVoiceB.ItemIndex];
end;

function TZTTSDuelForm.CurrentVoiceLabelA: string;
begin
  if CmbVoiceA.ItemIndex >= 0 then Result := CmbVoiceA.Items[CmbVoiceA.ItemIndex]
  else Result := 'Automatic default voice';
end;

function TZTTSDuelForm.CurrentVoiceLabelB: string;
begin
  if CmbVoiceB.ItemIndex >= 0 then Result := CmbVoiceB.Items[CmbVoiceB.ItemIndex]
  else Result := 'Automatic default voice';
end;

function TZTTSDuelForm.FormatDuelResult(const ALabel: string; const R: TTTSSynthResult): string;
begin
  if R.Ok then
    Result :=
      '状态: 成功' + #13#10 +
      '声线: ' + ALabel + #13#10 +
      '音色: ' + string(R.Voice.Text) + #13#10 +
      '时长: ' + FormatFloat('0.00', R.DurationS) + ' s' + #13#10 +
      '合成耗时: ' + FormatFloat('0.00', R.SynthS) + ' s' + #13#10 +
      'RTF: ' + FormatFloat('0.00', R.Rtf) + #13#10 +
      '文件: ' + ExtractFileName(string(R.AudioPath.Text)) + #13#10 +
      '大小: ' + IntToStr(R.FileBytes) + ' B'
  else
    Result := '状态: 失败' + #13#10 + string(R.ErrorCode.Text) + ': ' + string(R.ErrorMessage.Text);
end;

procedure TZTTSDuelForm.FillVoices(C: TTTSClient);
var
  i, defaultIdx, secondIdx: Integer;
  item: string;
begin
  FVoices := C.ListVoices(CEngineId);
  CmbVoiceA.Items.Clear;
  CmbVoiceB.Items.Clear;
  FVoiceIds.Clear;
  defaultIdx := 0;
  if FVoices.Ok and (FVoices.Count > 0) then
    begin
      for i := 0 to FVoices.Count - 1 do
        begin
          item := string(FVoices.Voices[i].Name.Text) + ' (' + string(FVoices.Voices[i].Id.Text) + ')';
          CmbVoiceA.Items.Add(item);
          CmbVoiceB.Items.Add(item);
          FVoiceIds.Add(string(FVoices.Voices[i].Id.Text));
          if FVoices.Voices[i].Id = FVoices.DefaultVoice then defaultIdx := i;
        end;
      secondIdx := defaultIdx;
      if FVoices.Count > 1 then
        secondIdx := (defaultIdx + 1) mod FVoices.Count;
      CmbVoiceA.ItemIndex := defaultIdx;
      CmbVoiceB.ItemIndex := secondIdx;
    end
  else
    begin
      CmbVoiceA.Items.Add('Automatic default voice');
      CmbVoiceB.Items.Add('Automatic default voice');
      FVoiceIds.Add('');
      CmbVoiceA.ItemIndex := 0;
      CmbVoiceB.ItemIndex := 0;
    end;
  LblAVoice.Caption := 'A: ' + CurrentVoiceLabelA;
  LblBVoice.Caption := 'B: ' + CurrentVoiceLabelB;
end;

procedure TZTTSDuelForm.InitService;
var
  C: TTTSClient;
begin
  LblStatus.Caption := '正在查找或启动 ' + CRepoName + ' 服务...';
  LblStatus.Font.Color := 15984636;
  if not TTSEnsureService(GuiExeDir, FEndpoint, FManager, FServiceMsg) then
    begin
      FServiceReady := False;
      SetStatus('服务未就绪：' + FServiceMsg, False);
      Exit;
    end;
  C := TTTSClient.Create(FEndpoint, TTS_SERVICE_APP_NAME);
  try
    try
      if not C.Connect then
        begin
          FServiceReady := False;
          SetStatus('连接失败：' + string(C.LastError.Text), False);
          Exit;
        end;
      try
        FInfo := TTSServiceHealth(C);
        if not FInfo.Ok then FInfo := C.Info;
        if not FInfo.Ok then
          begin
            FServiceReady := False;
            SetStatus('服务信息读取失败：' + string(FInfo.ErrorMessage.Text), False);
            Exit;
          end;
        FillVoices(C);
        try
          TTSClientBye(C, 'duel init', TTS_TIMEOUT_FAST_MS);
        except
        end;
        FServiceReady := True;
        ProgressBusy.Position := 100;
        SetStatus('服务已就绪：' + FServiceMsg, True);
        AddLog('service ' + string(FInfo.Summary.Text));
        AddLog('voices ' + IntToStr(CmbVoiceA.Items.Count));
      finally
        C.Disconnect;
      end;
    except
      on e: Exception do
        begin
          FServiceReady := False;
          SetStatus('初始化异常：' + e.Message, False);
        end;
    end;
  finally
    C.Free;
  end;
end;

procedure TZTTSDuelForm.StartWorker(const AText, AVoice, AOutPath: string);
begin
  if FWorker <> nil then Exit;
  FWorker := TTTSOneShotThread.Create(True);
  FWorker.Endpoint := FEndpoint;
  FWorker.Engine := CEngineId;
  FWorker.Voice := AVoice;
  FWorker.Speed := CurrentSpeed;
  FWorker.Text := TPascalString(AText);
  FWorker.OutPath := AOutPath;
  FWorker.Start;
  TimerPoll.Enabled := True;
end;

procedure TZTTSDuelForm.StartDuel;
begin
  if FBusy or (FWorker <> nil) then Exit;
  if not FServiceReady then
    begin
      SetStatus('服务尚未就绪，无法开始对决。', False);
      Exit;
    end;
  if Trim(MemoText.Text) = '' then
    begin
      SetStatus('请输入要对比的台词。', False);
      Exit;
    end;
  FBusy := True;
  BtnDuel.Enabled := False;
  FPhase := 1;
  FResultA.Ok := False;
  FResultB.Ok := False;
  FAudioPathA := '';
  FAudioPathB := '';
  FLastText := Trim(MemoText.Text);
  FLastVoice := CurrentVoiceA;
  MemoA.Text := 'A 声线合成中，请稍候...';
  MemoB.Text := '等待 A 完成后自动开始 B。';
  LblAVoice.Caption := 'A: ' + CurrentVoiceLabelA;
  LblBVoice.Caption := 'B: ' + CurrentVoiceLabelB;
  ProgressBusy.Position := 10;
  SetStatus('A 声线合成中...', True);
  StartWorker(FLastText, CurrentVoiceA, TTSSideFile('_duel_A.wav'));
end;

procedure TZTTSDuelForm.PollWorker;
var
  w: TTTSOneShotThread;
begin
  if FWorker = nil then Exit;
  if not FWorker.Done then Exit;
  w := FWorker;
  FWorker := nil;
  if FPhase = 1 then
    begin
      FResultA := w.Result;
      FAudioPathA := string(w.Result.AudioPath.Text);
      w.Free;
      MemoA.Text := FormatDuelResult('A', FResultA);
      AddLog('A: ' + Format('ok=%s duration=%.2fs rtf=%.2f', [BoolWord(FResultA.Ok), FResultA.DurationS, FResultA.Rtf]));
      if FResultA.Ok then
        begin
          FPhase := 2;
          ProgressBusy.Position := 55;
          SetStatus('B 声线合成中...', True);
          StartWorker(FLastText, CurrentVoiceB, TTSSideFile('_duel_B.wav'));
          Exit;
        end;
      FinishDuel;
    end
  else if FPhase = 2 then
    begin
      FResultB := w.Result;
      FAudioPathB := string(w.Result.AudioPath.Text);
      w.Free;
      MemoB.Text := FormatDuelResult('B', FResultB);
      AddLog('B: ' + Format('ok=%s duration=%.2fs rtf=%.2f', [BoolWord(FResultB.Ok), FResultB.DurationS, FResultB.Rtf]));
      FinishDuel;
    end;
end;

procedure TZTTSDuelForm.FinishDuel;
begin
  FPhase := 0;
  FBusy := False;
  BtnDuel.Enabled := True;
  ProgressBusy.Position := 100;
  FPassed := 0;
  FTotal := 2;
  if FResultA.Ok then Inc(FPassed);
  if FResultB.Ok then Inc(FPassed);
  if FResultB.Ok then FLastResult := FResultB
  else if FResultA.Ok then FLastResult := FResultA
  else FLastResult := FResultB;
  FLastPath := string(FLastResult.AudioPath.Text);
  if FPassed >= 2 then
    SetStatus('A/B 对决完成：两边声线均合成成功。', True)
  else
    SetStatus(Format('A/B 对决完成：%d/2 成功，请查看结果卡片与日志。', [FPassed]), False);
  if FAuto then
    begin
      FAutoPhase := 3;
      FAutoTicks := 0;
    end;
end;

procedure TZTTSDuelForm.FinishAuto;
var
  shot, detail, extra, resFile, logFile, detailText: string;
  shotOk: Boolean;
begin
  if FAutoPhase = 9 then Exit;
  FAutoPhase := 9;
  TimerPoll.Enabled := False;
  shot := FShotPath;
  if shot = '' then shot := TTSSideFile('_screen.png');
  shotOk := TTSCaptureForm(Self, shot, detail);
  AddLog('screenshot=' + BoolWord(shotOk) + ' ' + ExtractFileName(shot) + ' ' + detail);
  resFile := TTSSideFile('_result.json');
  logFile := TTSSideFile('_run.log');
  detailText := Format('A ok=%s (%.2fs, rtf %.2f); B ok=%s (%.2fs, rtf %.2f)',
    [BoolWord(FResultA.Ok), FResultA.DurationS, FResultA.Rtf,
     BoolWord(FResultB.Ok), FResultB.DurationS, FResultB.Rtf]);
  extra := '{"checks":[' +
    '{"name":"service_ready","ok":' + BoolJson(FServiceReady) + ',"detail":"' + JsonEsc(FServiceMsg) + '"},' +
    '{"name":"duel_a","ok":' + BoolJson(FResultA.Ok) + ',"detail":"' + JsonEsc(FormatDuelResult('A', FResultA)) + '"},' +
    '{"name":"duel_b","ok":' + BoolJson(FResultB.Ok) + ',"detail":"' + JsonEsc(FormatDuelResult('B', FResultB)) + '"}' +
    ']}';
  WriteRunLog(logFile, FLog);
  SaveGuiResult(resFile, 'duel', CEngineId, CEngineTitle, FServiceReady, FServiceMsg,
    FLastVoice, FLastText, FLastPath, extra, FLog, shot, FLastResult, FPassed, FTotal);
  if FPassed >= 2 then FExitCode := 0 else FExitCode := 1;
  Close;
end;

procedure TZTTSDuelForm.TimerPollTimer(Sender: TObject);
begin
  if not FInitDone then
    begin
      FInitDone := True;
      InitService;
      if FAuto then
        begin
          FAutoPhase := 1;
          FAutoTicks := 0;
        end
      else
        begin
          TimerPoll.Enabled := False;
          Exit;
        end;
    end;
  if FWorker <> nil then
    begin
      PollWorker;
      if FWorker <> nil then Exit;
    end;
  if not FAuto then
    begin
      if not FBusy then TimerPoll.Enabled := False;
      Exit;
    end;
  Inc(FAutoTicks);
  case FAutoPhase of
    1:
      if FAutoTicks >= 8 then
        begin
          FAutoTicks := 0;
          FAutoPhase := 2;
          MemoText.Text := CDuelText;
          if CmbVoiceA.Items.Count > 0 then CmbVoiceA.ItemIndex := 0;
          if CmbVoiceB.Items.Count > 1 then CmbVoiceB.ItemIndex := 1
          else if CmbVoiceB.Items.Count > 0 then CmbVoiceB.ItemIndex := 0;
          if FServiceReady then
            StartDuel
          else
            begin
              FTotal := 2;
              FPassed := 0;
              AddLog('auto: service not ready, skip duel');
              FAutoPhase := 3;
            end;
        end;
    2:
      ;
    3:
      if FAutoTicks >= 12 then FinishAuto;
  end;
end;

procedure TZTTSDuelForm.BtnDuelClick(Sender: TObject);
begin
  StartDuel;
end;

procedure TZTTSDuelForm.BtnPlayAClick(Sender: TObject);
begin
  if FAudioPathA = '' then SetStatus('还没有 A 的可播放 WAV。', False)
  else if PlayWav(FAudioPathA) then AddLog('playing A ' + ExtractFileName(FAudioPathA))
  else SetStatus('播放 A 失败。', False);
end;

procedure TZTTSDuelForm.BtnPlayBClick(Sender: TObject);
begin
  if FAudioPathB = '' then SetStatus('还没有 B 的可播放 WAV。', False)
  else if PlayWav(FAudioPathB) then AddLog('playing B ' + ExtractFileName(FAudioPathB))
  else SetStatus('播放 B 失败。', False);
end;

procedure TZTTSDuelForm.BtnFolderClick(Sender: TObject);
begin
  if FLastPath <> '' then OpenFolder(ExtractFileDir(FLastPath))
  else if FInfo.Ok and (FInfo.OutDir.Text <> '') then OpenFolder(string(FInfo.OutDir.Text))
  else OpenFolder(GuiExeDir);
end;

procedure TZTTSDuelForm.TrkSpeedChange(Sender: TObject);
begin
  LblSpeedVal.Caption := FormatFloat('0.00', TrkSpeed.Position / 100.0) + 'x';
end;

end.