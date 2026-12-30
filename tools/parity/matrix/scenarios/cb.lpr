program cb;
{ keys while the list of a combo box is open: what the control and the form get }
{$mode objfpc}{$H+}
uses
  {$IFDEF UNIX}cthreads, Unix, xdo,{$ENDIF} Interfaces, Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, LCLType;
type
  TF = class(TForm)
  public
    E: TEdit; CE, CL, C: TComboBox; BOk, BCancel: TButton; T: TTimer; Eat, EatCh: Integer; Pump, Reopen, Reopened: Boolean;
    procedure L(const A: string);
    procedure Settle(ms: Integer);
    procedure Run(Sender: TObject);
    procedure St(const ATag: string);
    procedure KD(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure KU(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure KP(Sender: TObject; var Key: Char);
    procedure UK(Sender: TObject; var UTF8Key: TUTF8Char);
    procedure FKD(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FKU(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure Ev(Sender: TObject);
    procedure CloseUp(Sender: TObject);
    procedure Sel(Sender: TObject);
    procedure Clk(Sender: TObject);
    procedure DrawIt(Control: TWinControl; Index: Integer; ARect: TRect; State: TOwnerDrawState);
    procedure DropDn(Sender: TObject);
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
  end;
function SS(S: TShiftState): string;
begin
  Result := '';
  if ssShift in S then Result := Result + 'S';
  if ssCtrl in S then Result := Result + 'C';
  if ssAlt in S then Result := Result + 'A';
end;
function Mk(O: TComponent; A: TF; const AName: string; AStyle: TComboBoxStyle; Y: Integer): TComboBox;
begin
  Result := TComboBox.Create(O); Result.Parent := A; Result.SetBounds(10, Y, 160, 28); Result.Name := AName;
  Result.Style := AStyle; Result.Items.CommaText := 'one,two,three,four,five,six,seven';
  if AStyle = csDropDown then Result.Text := 'abc' else Result.ItemIndex := 1;
  Result.OnKeyDown := @A.KD; Result.OnKeyUp := @A.KU; Result.OnKeyPress := @A.KP; Result.OnUTF8KeyPress := @A.UK;
  Result.OnChange := @A.Ev; Result.OnSelect := @A.Ev; Result.OnDropDown := @A.Ev; Result.OnCloseUp := @A.Ev; Result.OnEditingDone := @A.Ev;
  Result.Tag := 0;
end;
constructor TF.CreateNew(AOwner: TComponent; Num: Integer);
var NItems, Eat2: Integer;
begin
  inherited CreateNew(AOwner, Num);
  Caption := 'cb'; SetBounds(100, 100, 500, 400);
  E := TEdit.Create(Self); E.Parent := Self; E.SetBounds(10, 10, 120, 28); E.Name := 'edit';
  CE := Mk(Self, Self, 'cbe', csDropDown, 50); CL := Mk(Self, Self, 'cbl', csDropDownList, 90);
  if GetEnvironmentVariable('CB_STYLE') = 'list' then C := CL else C := CE;
  if GetEnvironmentVariable('CB_BTN') <> '' then
  begin
    BOk := TButton.Create(Self); BOk.Parent := Self; BOk.SetBounds(200, 10, 80, 28); BOk.Name := 'ok'; BOk.Default := True; BOk.OnClick := @Clk;
    BCancel := TButton.Create(Self); BCancel.Parent := Self; BCancel.SetBounds(290, 10, 80, 28); BCancel.Name := 'cancel'; BCancel.Cancel := True; BCancel.OnClick := @Clk;
  end;
  Eat := StrToIntDef(GetEnvironmentVariable('CB_EAT'), -1);
  EatCh := StrToIntDef(GetEnvironmentVariable('CB_EATCH'), -1);
  Pump := GetEnvironmentVariable('CB_PUMP') <> '';
  Reopen := GetEnvironmentVariable('CB_REOPEN') <> '';
  if Pump or (GetEnvironmentVariable('CB_CUACT') <> '') then C.OnCloseUp := @CloseUp;
  if Pump or Reopen then C.OnSelect := @Sel;
  if GetEnvironmentVariable('CB_AUTO') <> '' then begin C.AutoDropDown := True; C.ArrowKeysTraverseList := False; end;
  NItems := StrToIntDef(GetEnvironmentVariable('CB_ITEMS'), 0);
  if NItems > 0 then
  begin
    C.Items.Clear;
    for Eat2 := 0 to NItems - 1 do C.Items.Add('i' + IntToStr(Eat2));
  end;
  if GetEnvironmentVariable('CB_EMPTY') <> '' then C.Items.Clear;
  if GetEnvironmentVariable('CB_RO') <> '' then C.ReadOnly := True;
  if GetEnvironmentVariable('CB_ADD') <> '' then C.Items.AddStrings(GetEnvironmentVariable('CB_ADD').Split([',']));
  if GetEnvironmentVariable('CB_IDX') <> '' then C.ItemIndex := StrToIntDef(GetEnvironmentVariable('CB_IDX'), -1);
  if GetEnvironmentVariable('CB_OD') = 'list' then begin C.Style := csOwnerDrawFixed; C.OnDrawItem := @DrawIt; end
  else if GetEnvironmentVariable('CB_OD') = 'edit' then begin C.Style := csOwnerDrawEditableFixed; C.OnDrawItem := @DrawIt; end;
  if GetEnvironmentVariable('CB_SORT') <> '' then C.Sorted := True;
  if (GetEnvironmentVariable('CB_DDIDX') <> '') or (GetEnvironmentVariable('CB_DDACT') <> '') then C.OnDropDown := @DropDn;
  if GetEnvironmentVariable('CB_DDC') <> '' then C.DropDownCount := StrToIntDef(GetEnvironmentVariable('CB_DDC'), 8);
  KeyPreview := True; OnKeyDown := @FKD; OnKeyUp := @FKU;
  T := TTimer.Create(Self); T.Interval := 800; T.OnTimer := @Run;
end;
procedure TF.L(const A: string); begin WriteLn(A); Flush(Output); end;
procedure TF.KD(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  L(Format('  KD %s %d [%s]', [TComponent(Sender).Name, Key, SS(Shift)]));
  if Key = Eat then begin L('  (eaten)'); Key := 0; end;
end;
procedure TF.KU(Sender: TObject; var Key: Word; Shift: TShiftState);
begin L(Format('  KU %s %d [%s]', [TComponent(Sender).Name, Key, SS(Shift)])); end;
procedure TF.KP(Sender: TObject; var Key: Char);
begin
  L(Format('  KP %s #%d', [TComponent(Sender).Name, Ord(Key)]));
  if Ord(Key) = EatCh then begin L('  (char eaten)'); Key := #0; end;
end;
procedure TF.UK(Sender: TObject; var UTF8Key: TUTF8Char);
begin if UTF8Key >= ' ' then L(Format('  U8 %s "%s"', [TComponent(Sender).Name, UTF8Key])) else L(Format('  U8 %s #%d', [TComponent(Sender).Name, Ord(UTF8Key[1])]));
  if (GetEnvironmentVariable('CB_EATU8') <> '') and (UTF8Key = GetEnvironmentVariable('CB_EATU8')) then begin L('  (utf8 eaten)'); UTF8Key := ''; end;
end;
procedure TF.FKD(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  L(Format('  FKD %d [%s]', [Key, SS(Shift)]));
  if (Key = VK_F9) and (C <> nil) then begin C.DroppedDown := not C.DroppedDown; L('  (F9: DroppedDown toggled)'); Key := 0; end;
end;
procedure TF.FKU(Sender: TObject; var Key: Word; Shift: TShiftState);
begin L(Format('  FKU %d', [Key])); end;
procedure TF.Ev(Sender: TObject);
begin
  TComponent(Sender).Tag := TComponent(Sender).Tag + 1;
  L(Format('  EV %s #%d text="%s" idx=%d', [TComponent(Sender).Name, TComponent(Sender).Tag, TComboBox(Sender).Text, TComboBox(Sender).ItemIndex]));
end;
procedure TF.CloseUp(Sender: TObject);
begin
  L(Format('  CLOSEUP %s idx=%d', [TComponent(Sender).Name, TComboBox(Sender).ItemIndex]));
  if GetEnvironmentVariable('CB_CUACT') = 'free' then begin L('  (OnCloseUp frees)'); if Sender = CE then CE := nil else CL := nil; C := nil; Application.ReleaseComponent(TComponent(Sender)); Exit; end;
  if GetEnvironmentVariable('CB_CUACT') = 'style' then begin L('  (OnCloseUp style)'); if TComboBox(Sender).Style = csDropDown then TComboBox(Sender).Style := csDropDownList else TComboBox(Sender).Style := csDropDown; Exit; end;
  if Pump then begin Application.ProcessMessages; L('  (pumped)'); end;
end;
procedure TF.Sel(Sender: TObject);
begin
  L(Format('  SELECT %s idx=%d', [TComponent(Sender).Name, TComboBox(Sender).ItemIndex]));
  if Reopen and not Reopened then begin Reopened := True; TComboBox(Sender).DroppedDown := True; L('  (reopened)'); end;
end;
procedure TF.Clk(Sender: TObject); begin L('  CLICK ' + TComponent(Sender).Name); end;
procedure TF.DrawIt(Control: TWinControl; Index: Integer; ARect: TRect; State: TOwnerDrawState);
begin
  TComboBox(Control).Canvas.FillRect(ARect);
  if Index >= 0 then TComboBox(Control).Canvas.TextOut(ARect.Left + 2, ARect.Top, TComboBox(Control).Items[Index]);
end;
procedure TF.DropDn(Sender: TObject);
begin
  if GetEnvironmentVariable('CB_DDACT') = 'close' then begin TComboBox(Sender).DroppedDown := False; L('  (OnDropDown closed)'); Exit; end;
  if GetEnvironmentVariable('CB_DDACT') = 'free' then begin L('  (OnDropDown frees)'); if Sender = CE then CE := nil else CL := nil; C := nil; Application.ReleaseComponent(TComponent(Sender)); Exit; end;
  if GetEnvironmentVariable('CB_DDACT') = 'style' then begin L('  (OnDropDown style)'); if TComboBox(Sender).Style = csDropDown then TComboBox(Sender).Style := csDropDownList else TComboBox(Sender).Style := csDropDown; Exit; end;
  TComboBox(Sender).ItemIndex := StrToIntDef(GetEnvironmentVariable('CB_DDIDX'), 0); L('  (OnDropDown set idx)');
end;
procedure TF.Settle(ms: Integer);
var X: QWord;
begin
  X := GetTickCount64 + ms;
  repeat Application.ProcessMessages; Sleep(5); until GetTickCount64 >= X;
end;
procedure TF.St(const ATag: string);
var N: string;
begin
  if Screen.ActiveControl <> nil then N := Screen.ActiveControl.Name else N := '(none)';
  if C = nil then begin L(Format('%-14s (combo freed) active=%s', [ATag, N])); Exit; end;
  L(Format('%-14s text="%s" idx=%d dropped=%s active=%s', [ATag, C.Text, C.ItemIndex, BoolToStr(C.DroppedDown, True), N]));
end;
function CpuMs: Int64;
var S: string; F: TextFile; P: TStringList;
begin
  AssignFile(F, '/proc/self/stat'); Reset(F); ReadLn(F, S); CloseFile(F);
  S := Copy(S, Pos(') ', S) + 2, MaxInt);
  P := TStringList.Create; P.Delimiter := ' '; P.DelimitedText := S;
  Result := (StrToInt64(P[11]) + StrToInt64(P[12])) * 10; P.Free;
end;
procedure TF.Run(Sender: TObject);
var Keys: TStringList; i: Integer; T0: Int64; Pt: TPoint;
begin
  T.Enabled := False;
  C.SetFocus; Settle(300); St('focused');
  if GetEnvironmentVariable('CB_FLASH') <> '' then
  begin
    if GetEnvironmentVariable('CB_FLASH') <> 'base' then begin C.DroppedDown := True; C.DroppedDown := False; end; Settle(500);
    T0 := CpuMs; Settle(2000); L(Format('flash: cpu ms in 2 s after open+close = %d', [(CpuMs - T0) div 20 * 20]));
    St('flashed');
  end;
  if GetEnvironmentVariable('CB_CLICKOPEN') <> '' then
  begin
    Pt := C.ClientToScreen(Point(C.Width - 10, C.Height div 2));
    XDoRun(Format('xdotool mousemove %d %d click 1', [Pt.X, Pt.Y])); Settle(500); St('clickopened');
  end
  else
  if GetEnvironmentVariable('CB_NOOPEN') = '' then begin C.DroppedDown := True; Settle(400); St('opened'); end;
  Keys := TStringList.Create; Keys.Delimiter := ' '; Keys.DelimitedText := GetEnvironmentVariable('CB_KEYS');
  for i := 0 to Keys.Count - 1 do
  begin
    L('> ' + Keys[i]);
    XDoRun('xdotool key ' + Keys[i]); Settle(StrToIntDef(GetEnvironmentVariable('CB_GAP'), 350)); St(Keys[i]);
    if GetEnvironmentVariable('CB_SHOT') <> '' then fpSystem('import -window root ' + GetEnvironmentVariable('CB_SHOT') + '_' + IntToStr(i) + '.png');
  end;
  Keys.Free;
  L('DONE'); Application.Terminate;
end;
var F: TF;
begin
  Application.Initialize;
  F := TF.CreateNew(Application); F.Show;
  Application.Run;
end.
