program clipmatrix;
{ Clipboard matrix harness (gtk4 / qt5 / gtk2), see README.md.
  clipmatrix <mode> <c|p|s> [arg] [holdms]
  The harness only talks to TClipboard; the other side is driven by run.sh (xclip, cmgr). }
{$mode objfpc}{$H+}
uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, Classes, SysUtils, Forms, Controls, Graphics, ExtCtrls, StdCtrls, Clipbrd,
  LCLType, LCLIntf;

type
  TMain = class(TForm)
  public
    StepTimer, TickTimer, QuitTimer: TTimer;
    Step, Ticks, ReqSeq: Integer;
    Mode, Arg: string;
    C: TClipboard;
    Hold: Integer;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
    procedure OnStep(Sender: TObject);
    procedure OnTick(Sender: TObject);
    procedure OnQuit(Sender: TObject);
    procedure Req(const RequestedFormatID: TClipboardFormat; Data: TStream);
    procedure Ready;
  end;

procedure Log(const S: string);
begin
  WriteLn(S);
  Flush(Output);
end;

function Hex(const P: PByte; N: Integer): string;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to N - 1 do
  begin
    if i >= 64 then
    begin
      Result := Result + '..';
      break;
    end;
    Result := Result + LowerCase(IntToHex(P[i], 2));
  end;
end;

function HexS(const S: string): string;
begin
  if S = '' then
    Result := ''
  else
    Result := Hex(PByte(@S[1]), Length(S));
end;

function RssKb: Integer;
var
  SL: TStringList;
  i: Integer;
  S: string;
begin
  Result := 0;
  SL := TStringList.Create;
  try
    SL.LoadFromFile('/proc/self/status');
    for i := 0 to SL.Count - 1 do
      if Copy(SL[i], 1, 6) = 'VmRSS:' then
      begin
        S := Trim(Copy(SL[i], 7, 100));
        Result := StrToIntDef(Copy(S, 1, Pos(' ', S) - 1), 0);
      end;
  finally
    SL.Free;
  end;
end;

function Bucket(Ms: QWord): string;
begin
  if Ms < 300 then Result := 'lt300ms'
  else if Ms < 2000 then Result := 'lt2s'
  else if Ms < 8000 then Result := 'lt8s'
  else if Ms < 20000 then Result := 'lt20s'
  else Result := 'ge20s';
end;

constructor TMain.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
  SetBounds(40, 40, 240, 120);
  Caption := 'clipmatrix';
  Mode := ParamStr(1);
  if ParamStr(2) = 'p' then C := Clipboard(ctPrimarySelection)
  else if ParamStr(2) = 's' then C := Clipboard(ctSecondarySelection)
  else C := Clipboard(ctClipboard);
  Arg := ParamStr(3);
  Hold := StrToIntDef(ParamStr(4), 3000);
  TickTimer := TTimer.Create(Self);
  TickTimer.Interval := 20;
  TickTimer.OnTimer := @OnTick;
  TickTimer.Enabled := True;
  QuitTimer := TTimer.Create(Self);
  QuitTimer.Enabled := False;
  QuitTimer.OnTimer := @OnQuit;
  StepTimer := TTimer.Create(Self);
  StepTimer.Interval := 400;
  StepTimer.OnTimer := @OnStep;
  StepTimer.Enabled := True;
end;

procedure TMain.OnTick(Sender: TObject);
begin
  Inc(Ticks);
end;

procedure TMain.OnQuit(Sender: TObject);
begin
  QuitTimer.Enabled := False;
  Log('QUIT');
  Close;
end;

procedure TMain.Ready;
begin
  Log('READY');
  QuitTimer.Interval := Hold;
  QuitTimer.Enabled := True;
end;

procedure TMain.Req(const RequestedFormatID: TClipboardFormat; Data: TStream);
const
  S: string = 'requested-text';
begin
  Inc(ReqSeq);
  if RequestedFormatID = 0 then
    Log('REQ#' + IntToStr(ReqSeq) + ' LOST step=' + IntToStr(Step))
  else
  begin
    Log('REQ#' + IntToStr(ReqSeq) + ' fmt=' + ClipboardFormatToMimeType(RequestedFormatID) + ' step=' + IntToStr(Step));
    if Data <> nil then
      Data.Write(S[1], Length(S));
  end;
end;

procedure TMain.OnStep(Sender: TObject);
var
  Fmt: TClipboardFormat;
  Bmp: TBitmap;
  Pic: TPicture;
  L: TStringList;
  MS: TMemoryStream;
  S: string;
  T0: QWord;
  N0, K: Integer;
  Ed: TEdit;
  Buf: array[0..3] of Byte;
  Ok: Boolean;
begin
  Inc(Step);
  try
    if Mode = 'set-text' then
    begin
      StepTimer.Enabled := False;
      C.AsText := Arg;
      Log('SET text');
      Ready;
    end
    else if Mode = 'set-empty' then
    begin
      if Step = 1 then
      begin
        C.AsText := 'first';
        Log('SET first');
      end
      else
      begin
        StepTimer.Enabled := False;
        C.AsText := '';
        Log('SET empty');
        Ready;
      end;
    end
    else if Mode = 'set-html' then
    begin
      StepTimer.Enabled := False;
      C.SetAsHtml('<b>' + Arg + '</b>', Arg);
      Log('SET html');
      Ready;
    end
    else if Mode = 'set-bitmap' then
    begin
      StepTimer.Enabled := False;
      Bmp := TBitmap.Create;
      try
        Bmp.SetSize(16, 8);
        Bmp.Canvas.Brush.Color := clRed;
        Bmp.Canvas.FillRect(0, 0, 16, 8);
        C.Assign(Bmp);
      finally
        Bmp.Free;
      end;
      Log('SET bitmap');
      Ready;
    end
    else if Mode = 'set-custom' then
    begin
      StepTimer.Enabled := False;
      Fmt := RegisterClipboardFormat('application/x-clipmatrix');
      Buf[0] := Ord('A'); Buf[1] := 0; Buf[2] := Ord('B'); Buf[3] := 0;
      C.Open;
      try
        C.Clear;
        Ok := C.AddFormat(Fmt, Buf[0], 4);
      finally
        C.Close;
      end;
      Log('SET custom ok=' + BoolToStr(Ok, True));
      Ready;
    end
    else if Mode = 'set-request' then
    begin
      StepTimer.Enabled := False;
      Fmt := PredefinedClipboardFormat(pcfText);
      C.OnRequest := @Req;
      Ok := C.SetSupportedFormats(1, @Fmt);
      Log('SET request ok=' + BoolToStr(Ok, True) + ' reqs-during-set=' + IntToStr(ReqSeq));
      Ready;
    end
    else if Mode = 'set-many' then
    begin
      { 200 copies of a 1 MB text: what is kept per copy shows as resident memory }
      StepTimer.Enabled := False;
      SetLength(S, 1024 * 1024);
      FillChar(S[1], Length(S), Ord('x'));
      C.AsText := S;
      Application.ProcessMessages;
      N0 := RssKb;
      for K := 1 to StrToIntDef(Arg, 200) do
      begin
        S[1] := Chr(Ord('a') + K mod 26);
        C.AsText := S;
        Application.ProcessMessages;
      end;
      Log('MANY copies=' + IntToStr(StrToIntDef(Arg, 200)) + ' size=1MB rss-growth-mb=' + IntToStr((RssKb - N0) div 1024));
      Ready;
    end
    else if Mode = 'paste-edit' then
    begin
      { an edit with everything selected pastes from whatever owns the clipboard }
      if (Arg = 'late') and (Step = 1) then
      begin
        { let run.sh stop the owner after GDK has learnt its formats }
        Log('WAITING');
        StepTimer.Interval := 2500;
        Exit;
      end;
      StepTimer.Enabled := False;
      Ed := TEdit.Create(Self);
      Ed.Parent := Self;
      Ed.SetBounds(4, 4, 200, 26);
      Ed.Text := 'keep';
      Ed.SelectAll;
      T0 := GetTickCount64;
      Ed.PasteFromClipboard;
      Log('PASTE text=[' + Ed.Text + '] time=' + Bucket(GetTickCount64 - T0));
      Ready;
    end
    else if Mode = 'set-get-own' then
    begin
      StepTimer.Enabled := False;
      C.AsText := Arg;
      N0 := Ticks;
      S := C.AsText;
      Log('OWNTEXT len=' + IntToStr(Length(S)) + ' hex=' + HexS(S) + ' reentered=' + BoolToStr(Ticks > N0, True));
      Ready;
    end
    else if Mode = 'get-text' then
    begin
      StepTimer.Enabled := False;
      N0 := Ticks;
      T0 := GetTickCount64;
      S := C.AsText;
      Log('TEXT len=' + IntToStr(Length(S)) + ' hex=' + HexS(S) + ' time=' + Bucket(GetTickCount64 - T0) +
        ' reentered=' + BoolToStr(Ticks > N0, True));
      Ready;
    end
    else if Mode = 'get-formats' then
    begin
      StepTimer.Enabled := False;
      L := TStringList.Create;
      try
        C.SupportedFormats(L);
        L.Sort;
        L.Delimiter := ' ';
        L.StrictDelimiter := True;
        Log('FORMATS n=' + IntToStr(L.Count) + ' ' + L.DelimitedText);
        Log('HAS text=' + BoolToStr(C.HasFormat(CF_Text), True) + ' picture=' + BoolToStr(C.HasPictureFormat, True) +
          ' html=' + BoolToStr(C.HasFormat(CF_HTML), True));
      finally
        L.Free;
      end;
      Ready;
    end
    else if Mode = 'get-html' then
    begin
      StepTimer.Enabled := False;
      S := C.GetAsHtml(False);
      Log('HTML len=' + IntToStr(Length(S)) + ' hex=' + HexS(S));
      Ready;
    end
    else if Mode = 'get-picture' then
    begin
      StepTimer.Enabled := False;
      if not C.HasPictureFormat then
        Log('PICTURE none')
      else
      begin
        Pic := TPicture.Create;
        try
          try
            Pic.Assign(C);
            if Pic.Graphic <> nil then
              Log('PICTURE ' + IntToStr(Pic.Width) + 'x' + IntToStr(Pic.Height) + ' ' + Pic.Graphic.ClassName)
            else
              Log('PICTURE empty-graphic');
          except
            on E: Exception do
              Log('PICTURE exception ' + E.ClassName);
          end;
        finally
          Pic.Free;
        end;
      end;
      Ready;
    end
    else if Mode = 'get-custom' then
    begin
      StepTimer.Enabled := False;
      Fmt := RegisterClipboardFormat('application/x-clipmatrix');
      MS := TMemoryStream.Create;
      try
        Ok := C.GetFormat(Fmt, MS);
        Log('CUSTOM ok=' + BoolToStr(Ok, True) + ' len=' + IntToStr(MS.Size) + ' hex=' + Hex(PByte(MS.Memory), MS.Size));
      finally
        MS.Free;
      end;
      Ready;
    end
    else
    begin
      StepTimer.Enabled := False;
      Log('UNKNOWN MODE ' + Mode);
      Ready;
    end;
  except
    on E: Exception do
    begin
      StepTimer.Enabled := False;
      Log('EXCEPTION ' + E.ClassName + ': ' + E.Message);
      Ready;
    end;
  end;
end;

var
  Main: TMain;
begin
  Application.Initialize;
  Application.CreateForm(TMain, Main);
  Application.Run;
  Log('END');
end.
