program lb;
{ the row the keyboard starts from in a list box, after ItemIndex was set by code.  LB_KIND = list|multi|ext|check|grid|od|view
  steps: k=key  i=ItemIndex:=n  s=Selected[n]:=True  e=focus the edit  l=focus the list  m=click row n (visible)  r=refill the items  d=Items.Delete(n)  a=insert at 0  t=TopIndex:=n }
{$mode objfpc}{$H+}
uses {$IFDEF UNIX}cthreads, Unix, xdo,{$ENDIF} Interfaces, Classes, SysUtils, Forms, Controls, StdCtrls, CheckLst, ComCtrls, ExtCtrls, LCLType, Types;
type
  TF = class(TForm)
  public
    B: TCustomListBox; V: TListView; E: TEdit; T: TTimer; NS, NC, NE: Integer; KDIdx: string; Armed: Boolean;
    procedure Run(Sender: TObject);
    procedure Exc(Sender: TObject; Ex: Exception);
    procedure Act(const A: string);
    procedure Meas(Control: TWinControl; Index: Integer; var AHeight: Integer);
    procedure Sel(Sender: TObject; User: Boolean);
    procedure Clk(Sender: TObject);
    procedure Ent(Sender: TObject);
    procedure LVSel(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure KD(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure Draw(Control: TWinControl; Index: Integer; ARect: TRect; State: TOwnerDrawState);
    procedure Fill;
    procedure Settle(ms: Integer);
    procedure St(const A: string);
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
  end;
function Env(const S: string): string; begin Result := GetEnvironmentVariable(S); end;
procedure TF.Exc(Sender: TObject; Ex: Exception);
begin
  WriteLn('EXC ', Ex.ClassName, ': ', Ex.Message); DumpExceptionBackTrace(Output); Flush(Output); Halt(7);
end;
procedure TF.Fill;
var i: Integer;
begin
  if V <> nil then begin V.Items.Clear; for i := 0 to 29 do V.Items.Add.Caption := 'row' + IntToStr(i); Exit; end;
  B.Items.BeginUpdate; B.Items.Clear; for i := 0 to 29 do B.Items.Add('row' + IntToStr(i)); B.Items.EndUpdate;
end;
constructor TF.CreateNew(AOwner: TComponent; Num: Integer);
var K: string;
begin
  inherited CreateNew(AOwner, Num); SetBounds(100, 100, 400, 300); Caption := 'lb'; K := Env('LB_KIND');
  if K = 'view' then
  begin
    V := TListView.Create(Self); V.Parent := Self; V.SetBounds(10, 10, 200, 150); V.ViewStyle := vsReport; V.Columns.Add.Width := 150; V.RowSelect := True; V.OnSelectItem := @LVSel; V.OnKeyDown := @KD; Fill;
  end else
  begin
    if (K = 'check') or (K = 'checkm') then B := TCheckListBox.Create(Self) else B := TListBox.Create(Self);
    B.Parent := Self; B.SetBounds(10, 10, 200, 150);
    if K = 'checkm' then begin B.MultiSelect := True; B.ExtendedSelect := True; end; if (K = 'multi') or (K = 'ext') then begin B.MultiSelect := True; TListBox(B).ExtendedSelect := K = 'ext'; end;
    if K = 'grid' then TListBox(B).Columns := 2;
    if K = 'od' then begin TListBox(B).Style := lbOwnerDrawFixed; TListBox(B).ItemHeight := 22; TListBox(B).OnDrawItem := @Draw; end;
    if K = 'ov' then begin TListBox(B).Style := lbOwnerDrawVariable; TListBox(B).OnDrawItem := @Draw; TListBox(B).OnMeasureItem := @Meas; end;
    if B is TCheckListBox then begin TCheckListBox(B).OnClick := @Clk; TCheckListBox(B).OnKeyDown := @KD; end
    else begin TListBox(B).OnSelectionChange := @Sel; TListBox(B).OnClick := @Clk; TListBox(B).OnKeyDown := @KD; end;
    B.OnEnter := @Ent;
    Fill;
  end;
  E := TEdit.Create(Self); E.Parent := Self; E.SetBounds(220, 10, 100, 28);
  T := TTimer.Create(Self); T.Interval := 700; Application.OnException := @Exc; T.OnTimer := @Run;
end;
procedure TF.Sel(Sender: TObject; User: Boolean); begin Inc(NS); Act('sel'); end;
procedure TF.Act(const A: string);
begin
  if (B = nil) or (Armed = False) or (Env('LB_ACT') <> A) then Exit;
  Armed := False; Write('(', A, ' ', Env('LB_DO'), ')');
  case Env('LB_DO') of
    'free': FreeAndNil(B);
    'recreate': TListBox(B).MultiSelect := not B.MultiSelect;
    'refill': Fill;
    'hide': B.Visible := False;
    'idx': B.ItemIndex := 15;
    'pump': Application.ProcessMessages;
  end;
end;
procedure TF.Meas(Control: TWinControl; Index: Integer; var AHeight: Integer);
begin AHeight := 20; if (Index = 21) or (Index = 0) then Act('meas'); end;
procedure TF.LVSel(Sender: TObject; Item: TListItem; Selected: Boolean); begin if Selected then Inc(NS); end;
procedure TF.Clk(Sender: TObject); begin Inc(NC); end;
procedure TF.Ent(Sender: TObject); begin Inc(NE); end;
procedure TF.KD(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Env('LB_KD') <> '') and (Key = VK_DOWN) and (B <> nil) then B.ItemIndex := StrToInt(Env('LB_KD'));
  if (Env('LB_EAT') <> '') and (Key = StrToInt(Env('LB_EAT'))) then Key := 0;
end;
procedure TF.Draw(Control: TWinControl; Index: Integer; ARect: TRect; State: TOwnerDrawState);
begin if Index < 0 then Exit; TListBox(Control).Canvas.FillRect(ARect); TListBox(Control).Canvas.TextOut(ARect.Left + 2, ARect.Top, TListBox(Control).Items[Index]); end;
procedure TF.Settle(ms: Integer);
var X: QWord;
begin X := GetTickCount64 + ms; repeat Application.ProcessMessages; Sleep(5); until GetTickCount64 >= X; end;
procedure TF.St(const A: string);
var S: string; i, vis: Integer; R: TRect;
begin
  S := '';
  if (V = nil) and (B = nil) then begin WriteLn(Format('%-14s idx=-9 sel=freed', [A])); Exit; end;
  if V <> nil then
  begin
    for i := 0 to V.Items.Count - 1 do if V.Items[i].Selected then S := S + IntToStr(i) + ',';
    if V.Selected <> nil then i := V.Selected.Index else i := -1;
    WriteLn(Format('%-14s idx=%d sel=%s act=%s ev=%d', [A, i, S, BoolToStr(ActiveControl = V, 'L', 'E'), NS]));
  end else
  begin
    for i := 0 to B.Items.Count - 1 do if B.Selected[i] then S := S + IntToStr(i) + ',';
    if B is TCheckListBox then begin S := S + ' chk='; for i := 0 to B.Items.Count - 1 do if TCheckListBox(B).Checked[i] then S := S + IntToStr(i) + ','; end;
    vis := 0; if B.ItemIndex >= 0 then begin R := B.ItemRect(B.ItemIndex); if (R.Top >= -2) and (R.Bottom <= B.ClientHeight + 2) then vis := 1; end;
    WriteLn(Format('%-14s idx=%d sel=%s top=%d vis=%d act=%s ev=%d/%d/%d', [A, B.ItemIndex, S, B.TopIndex, vis, BoolToStr(ActiveControl = B, 'L', 'E'), NS, NC, NE]));
  end;
  Flush(Output);
end;
procedure TF.Run(Sender: TObject);
var P: TStringList; i, n: Integer; S, K: string; Pt: TPoint; R: TRect; C: TWinControl;
begin
  T.Enabled := False; if V <> nil then C := V else C := B;
  if Env('LB_NOFOCUS') = '' then C.SetFocus else E.SetFocus;
  Settle(300); St('start');
  P := TStringList.Create; P.Delimiter := ' '; P.StrictDelimiter := True; P.DelimitedText := Env('LB_STEPS');
  for i := 0 to P.Count - 1 do
  begin
    S := P[i]; n := StrToIntDef(Copy(S, 3, 9), 0); if (V = nil) and (B = nil) then Break;
    case S[1] of
      'k': XDoRun('xdotool key ' + Copy(S, 3, 99));
      'i': if V <> nil then begin if n < 0 then V.Selected := nil else begin V.Selected := V.Items[n]; V.ItemFocused := V.Items[n]; end; end else B.ItemIndex := n;
      's': if V <> nil then V.Items[n].Selected := True else B.Selected[n] := True;
      'e': E.SetFocus;
      'l': C.SetFocus;
      'm': begin if V <> nil then R := V.Items[n].DisplayRect(drBounds) else R := B.ItemRect(n); Pt := C.ClientToScreen(Point(R.Left + 60, (R.Top + R.Bottom) div 2)); XDoRun(Format('xdotool mousemove %d %d click 1', [Pt.X, Pt.Y])); end;
      'c', 'h': begin R := B.ItemRect(n); Pt := B.ClientToScreen(Point(R.Left + 60, (R.Top + R.Bottom) div 2)); K := 'ctrl'; if S[1] = 'h' then K := 'shift'; XDoRun(Format('xdotool mousemove %d %d keydown %s click 1 keyup %s', [Pt.X, Pt.Y, K, K])); end;
      'A': Armed := True;
      'r': Fill;
      'd': if V <> nil then V.Items.Delete(n) else B.Items.Delete(n);
      'a': if B <> nil then B.Items.Insert(0, 'new');
      't': if B <> nil then B.TopIndex := n;
    end;
    Settle(300); St(S);
  end;
  P.Free; WriteLn('DONE'); Application.Terminate;
end;
var F: TF;
begin Application.Initialize; F := TF.CreateNew(Application); F.Show; Application.Run; end.
