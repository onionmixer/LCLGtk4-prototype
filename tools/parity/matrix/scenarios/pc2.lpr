program pc2;
{ the keys of a page control: tabs focused, a control in a page }
{$mode objfpc}{$H+}
uses
  {$IFDEF UNIX}cthreads, Unix, xdo,{$ENDIF} Interfaces, Classes, SysUtils, Forms, Controls, StdCtrls, ComCtrls, ExtCtrls, Menus, Dialogs, LCLType;
type
  TF = class(TForm)
  public
    PC: TPageControl; E: array[0..3] of TEdit; B2: array[0..3] of TButton; EO: TEdit; B: TButton; M: TMemo; GB: TGroupBox; GE, SE: TEdit; STX: TStaticText; ActDone: Boolean; CB: TComboBox; CK: TCheckBox; LB: TLabel; RB: TRadioButton; TG: TToggleBox; T: TTimer; Refuse: Boolean;
    procedure L(const A: string);
    procedure Settle(ms: Integer);
    procedure Run(Sender: TObject);
    procedure St(const ATag: string);
    procedure KD(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure KU(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FKD(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FKP(Sender: TObject; var Key: Char);
    procedure FU8(Sender: TObject; var UTF8Key: TUTF8Char);
    procedure BClick(Sender: TObject);
    procedure Act(const AWhere: string);
    procedure CloseDlg(Sender: TObject);
    procedure Exc(Sender: TObject; Ex: Exception);
    procedure PDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure PUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure BDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure CKClick(Sender: TObject);
    procedure Ent(Sender: TObject);
    procedure Exi(Sender: TObject);
    procedure Chg(Sender: TObject);
    procedure Chging(Sender: TObject; var AllowChange: Boolean);
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
  end;
constructor TF.CreateNew(AOwner: TComponent; Num: Integer);
var i: Integer; P: TTabSheet; S: string;
begin
  inherited CreateNew(AOwner, Num);
  Caption := 'pc2'; SetBounds(100, 100, 500, 400);
  EO := TEdit.Create(Self); EO.Parent := Self; EO.SetBounds(10, 10, 120, 28); EO.Name := 'outer';
  B := TButton.Create(Self); B.Parent := Self; B.SetBounds(150, 10, 80, 28); B.Name := 'btn';
  PC := TPageControl.Create(Self); PC.Parent := Self; PC.SetBounds(10, 50, 400, 200); PC.Name := 'pc';
  S := GetEnvironmentVariable('PC_POS');
  if S = 'left' then PC.TabPosition := tpLeft else if S = 'bottom' then PC.TabPosition := tpBottom else if S = 'right' then PC.TabPosition := tpRight;
  for i := 0 to 3 do
  begin
    P := PC.AddTabSheet; P.Caption := 'p' + IntToStr(i);
    if i = 2 then
      if GetEnvironmentVariable('PC_EMPTY') <> '' then Continue;
    E[i] := TEdit.Create(Self); E[i].Parent := P; E[i].SetBounds(10, 10, 120, 28); E[i].Name := 'e' + IntToStr(i);
    B2[i] := TButton.Create(Self); B2[i].Parent := P; B2[i].SetBounds(10, 50, 80, 28); B2[i].Name := 'b' + IntToStr(i);
    if GetEnvironmentVariable('PC_TABORD') <> '' then B2[i].TabOrder := 0;
    if GetEnvironmentVariable('PC_ENTER') <> '' then begin E[i].OnEnter := @Ent; E[i].OnExit := @Exi; B2[i].OnEnter := @Ent; B2[i].OnExit := @Exi; P.Name := 'sheet' + IntToStr(i); P.OnEnter := @Ent; P.OnExit := @Exi; PC.OnEnter := @Ent; PC.OnExit := @Exi; end;
  end;
  if GetEnvironmentVariable('PC_DIS') <> '' then PC.Pages[1].TabVisible := False;
  M := TMemo.Create(Self); M.Parent := Self; M.SetBounds(10, 260, 200, 80); M.Name := 'memo';
  PC.OnKeyDown := @KD; PC.OnKeyUp := @KU; PC.OnChange := @Chg; PC.OnChanging := @Chging;
  Refuse := GetEnvironmentVariable('PC_REFUSE') <> '';
  if GetEnvironmentVariable('PC_NOTABS') <> '' then PC.ShowTabs := False;
  if GetEnvironmentVariable('PC_OFF') = 'pc' then PC.Enabled := False;
  if GetEnvironmentVariable('PC_OFF') = 'page' then PC.Pages[1].Enabled := False;
  if GetEnvironmentVariable('PC_OFF') = 'hide' then PC.Visible := False;
  if GetEnvironmentVariable('PC_ACC') <> '' then
  begin
    B.Caption := '&Go'; B.OnClick := @BClick;
    PC.Pages[1].Caption := '&Xone'; PC.Pages[3].Caption := '&Zthree';
  end;
  S := GetEnvironmentVariable('PC_COMBO');
  if S <> '' then
  begin
    CB := TComboBox.Create(Self); CB.Parent := PC.Pages[0]; CB.SetBounds(150, 10, 120, 28); CB.Name := 'cb0';
    if S = 'list' then CB.Style := csDropDownList;
    for i := 0 to 9 do CB.Items.Add('c' + IntToStr(i));
    CB.ItemIndex := 3;
  end;
  if GetEnvironmentVariable('PC_CHK') <> '' then
  begin
    CK := TCheckBox.Create(Self); CK.Parent := Self; CK.SetBounds(250, 10, 100, 28); CK.Name := 'chk'; CK.Caption := '&Hcheck'; CK.OnClick := @CKClick;
    LB := TLabel.Create(Self); LB.Parent := Self; LB.SetBounds(360, 10, 80, 28); LB.Name := 'lbl'; LB.Caption := '&Label'; LB.FocusControl := M;
    RB := TRadioButton.Create(Self); RB.Parent := Self; RB.SetBounds(250, 260, 100, 28); RB.Name := 'rad'; RB.Caption := '&Radio'; RB.OnClick := @CKClick;
    TG := TToggleBox.Create(Self); TG.Parent := Self; TG.SetBounds(360, 260, 100, 28); TG.Name := 'tgl'; TG.Caption := '&Toggle'; TG.OnClick := @CKClick;
  end;
  if GetEnvironmentVariable('PC_DUP') <> '' then
    with TButton.Create(Self) do begin Parent := Self; SetBounds(470, 260, 90, 28); Name := 'dup'; Caption := '&Gate'; OnClick := @CKClick; end;
  if GetEnvironmentVariable('PC_MENU') <> '' then
  begin
    PopupMenu := TPopupMenu.Create(Self);
    with TMenuItem.Create(Self) do begin Name := 'mi'; Caption := 'item'; ShortCut := Menus.ShortCut(VK_G, [ssAlt, ssShift]); OnClick := @CKClick; end;
    PopupMenu.Items.Add(TMenuItem(FindComponent('mi')));
  end;
  if GetEnvironmentVariable('PC_GB') <> '' then
  begin
    { the static text and the group box: letters S and K }
    GB := TGroupBox.Create(Self); GB.Parent := Self; GB.SetBounds(220, 290, 130, 70); GB.Name := 'grp'; GB.Caption := '&Kgroup';
    GE := TEdit.Create(Self); GE.Parent := GB; GE.SetBounds(5, 5, 80, 28); GE.Name := 'ge';
    STX := TStaticText.Create(Self); STX.Parent := Self; STX.SetBounds(360, 290, 60, 24); STX.Name := 'sta'; STX.Caption := '&Static';
    SE := TEdit.Create(Self); SE.Parent := Self; SE.SetBounds(360, 320, 80, 28); SE.Name := 'se';
    STX.FocusControl := SE;
  end;
  if GetEnvironmentVariable('PC_NONASC') <> '' then
    with TButton.Create(Self) do begin Parent := Self; SetBounds(400, 340, 90, 28); Name := 'eac'; Caption := '&'#$C3#$89'tude'; OnClick := @CKClick; end;
  if GetEnvironmentVariable('PC_MODAL') <> '' then B.OnMouseDown := @BDown;
  if GetEnvironmentVariable('PC_MOUSE') <> '' then begin PC.OnMouseDown := @PDown; PC.OnMouseUp := @PUp; OnMouseDown := @PDown; OnMouseUp := @PUp; end;
  if GetEnvironmentVariable('PC_UML') <> '' then
    with TButton.Create(Self) do begin Parent := Self; SetBounds(400, 340, 90, 28); Name := 'oef'; Caption := '&'#$C3#$96'ffnen'; OnClick := @CKClick; end;
  if GetEnvironmentVariable('PC_UMLCHK') <> '' then
    with TCheckBox.Create(Self) do begin Parent := Self; SetBounds(300, 340, 90, 28); Name := 'aek'; Caption := '&'#$C3#$84'chk'; OnClick := @CKClick; end;
  if GetEnvironmentVariable('PC_SDUP') <> '' then
    with TButton.Create(Self) do begin Parent := Self; SetBounds(400, 340, 90, 28); Name := 'sdu'; Caption := GetEnvironmentVariable('PC_SDUP'); OnClick := @CKClick; end;
  if GetEnvironmentVariable('PC_SDUP2') <> '' then
    with TButton.Create(Self) do begin Parent := Self; SetBounds(400, 300, 90, 28); Name := 'sdv'; Caption := GetEnvironmentVariable('PC_SDUP2'); OnClick := @CKClick; end;
  KeyPreview := True; OnKeyDown := @FKD;
  if GetEnvironmentVariable('PC_KP') <> '' then begin OnKeyPress := @FKP; OnUTF8KeyPress := @FU8; end;
  T := TTimer.Create(Self); T.Interval := 800; T.OnTimer := @Run;
end;
{ PC_ACT=<where>:<what>, once. where: changing change exit enter; what: free<n> hide<n> recreate release pm }
procedure TF.Exc(Sender: TObject; Ex: Exception);
var i: Integer; Fr: PPointer;
begin
  L('  EXCEPTION ' + Ex.ClassName + ': ' + Ex.Message);
  WriteLn(StdErr, 'EXC ', Ex.Message, ' ', BackTraceStrFunc(ExceptAddr)); Fr := ExceptFrames;
  for i := 0 to ExceptFrameCount - 1 do WriteLn(StdErr, BackTraceStrFunc(Fr[i]));
end;
procedure TF.CloseDlg(Sender: TObject);
var i: Integer;
begin TTimer(Sender).Enabled := False; if Screen.ActiveForm = Self then L('  dlg closes (NOT ACTIVE)') else L('  dlg closes');
  for i := 0 to Screen.CustomFormCount - 1 do if fsModal in Screen.CustomForms[i].FormState then Screen.CustomForms[i].ModalResult := mrOk; end;
procedure TF.PDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin L('  MD ' + TComponent(Sender).Name); end;
procedure TF.PUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin L('  MU ' + TComponent(Sender).Name); end;
procedure TF.Act(const AWhere: string);
var S, A: string; n: Integer;
begin
  S := GetEnvironmentVariable('PC_ACT');
  if ActDone or (S = '') or (Copy(S, 1, Pos(':', S) - 1) <> AWhere) then Exit;
  ActDone := True;
  A := Copy(S, Pos(':', S) + 1, 99);
  if Caption = 'modal' then A := 'pm';
  L('  (' + AWhere + ' does ' + A + ')');
  if A = 'recreate' then RecreateWnd(PC)
  else if A = 'release' then begin Application.ReleaseComponent(PC); PC := nil; end
  else if A = 'pm' then begin Application.ProcessMessages; Sleep(30); Application.ProcessMessages; end
  else begin
    n := StrToInt(A[Length(A)]);
    if Copy(A, 1, 2) = 'go' then PC.ActivePageIndex := n else
    if Copy(A, 1, 3) = 'xgo' then begin PC.ActivePageIndex := n; PC.Pages[0].Free; end else
    if Copy(A, 1, 5) = 'retab' then begin PC.Pages[n].TabVisible := False; PC.Pages[n].TabVisible := True; end else
    if Copy(A, 1, 3) = 'tmf' then BDown(nil, mbLeft, [], 0, 0) else
    if Copy(A, 1, 5) = 'modal' then begin with CreateMessageDialog('sure?', mtConfirmation, [mbOK]) do begin with TTimer.Create(nil) do begin Interval := 400; Tag := PtrInt(0); OnTimer := @CloseDlg; Enabled := True; end; ShowModal; end; end else
    if Copy(A, 1, 4) = 'free' then PC.Pages[n].Free else PC.Pages[n].TabVisible := False;
  end;
  L('  (done)');
end;
type
  { a modal form with a page control, opened from a mouse handler }
  TMF = class(TF)
    procedure MRun(Sender: TObject);
  end;
procedure TMF.MRun(Sender: TObject);
var i: Integer; R: TRect; Pt: TPoint;
begin
  T.Enabled := False;
  E[0].SetFocus; Settle(300); St('m focused');
  for i := 1 to 2 do
  begin
    R := PC.TabRect(i); L('> m tab' + IntToStr(i));
    Pt := PC.ClientToScreen(Point((R.Left + R.Right) div 2, (R.Top + R.Bottom) div 2));
    XDoRun(Format('xdotool mousemove %d %d click 1', [Pt.X, Pt.Y]));
    Settle(350); St('m tab' + IntToStr(i));
  end;
  ModalResult := mrOk;
end;
procedure TF.BDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var MF: TMF; i: Integer;
begin
  L('  MDOWN btn');
  MF := TMF.CreateNew(nil); MF.T.OnTimer := @MF.MRun; MF.Left := 620; MF.Caption := 'modal';
  for i := 0 to 3 do begin MF.E[i].Name := 'me' + IntToStr(i); MF.B2[i].Name := 'mb' + IntToStr(i); end;
  MF.ShowModal; L('  modal closed'); MF.Free;
end;
procedure TF.L(const A: string); begin WriteLn(A); Flush(Output); end;
procedure TF.KD(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  L(Format('  KD %s %d', [TComponent(Sender).Name, Key]));
  if (Key = VK_RIGHT) and (GetEnvironmentVariable('PC_HIDEKD') <> '') then begin PC.ShowTabs := False; L('  (ShowTabs off)'); end;
end;
procedure TF.KU(Sender: TObject; var Key: Word; Shift: TShiftState);
begin L(Format('  KU %s %d', [TComponent(Sender).Name, Key])); end;
procedure TF.FKD(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  L(Format('  FKD %d', [Key]));
  if (GetEnvironmentVariable('PC_EATKD') <> '') and (Key = StrToIntDef(GetEnvironmentVariable('PC_EATKD'), 0)) then begin Key := 0; L('  (eaten)'); end;
end;
procedure TF.FKP(Sender: TObject; var Key: Char);
begin L(Format('  FKP #%d', [Ord(Key)])); end;
procedure TF.FU8(Sender: TObject; var UTF8Key: TUTF8Char);
begin L(Format('  FU8 "%s"', [UTF8Key])); end;
procedure TF.BClick(Sender: TObject); begin L('  CLICK btn'); end;
procedure TF.CKClick(Sender: TObject); begin L('  CLICK ' + TComponent(Sender).Name); end;
procedure TF.Ent(Sender: TObject); begin L('  ENTER ' + TComponent(Sender).Name); Act('enter'); end;
procedure TF.Exi(Sender: TObject); begin L('  EXIT ' + TComponent(Sender).Name);
  if TComponent(Sender).Name = 'e0' then Act('exit');
  if (GetEnvironmentVariable('PC_EXITHIDE') <> '') and (TComponent(Sender).Name = 'e0') then begin L('  (OnExit hides page 1)'); PC.Pages[1].TabVisible := False; end;
  if (GetEnvironmentVariable('PC_EXITDIS') <> '') and (TComponent(Sender).Name = 'e0') and (CK <> nil) then begin L('  (OnExit disables chk)'); CK.Enabled := False; end;
  if (GetEnvironmentVariable('PC_EXITHIDECHK') <> '') and (TComponent(Sender).Name = 'e0') and (CK <> nil) then begin L('  (OnExit hides chk)'); CK.Visible := False; end;
  if (GetEnvironmentVariable('PC_EXITRECCHK') <> '') and (TComponent(Sender).Name = 'e0') and (CK <> nil) then begin L('  (OnExit recreates chk, rad)'); RecreateWnd(CK); RecreateWnd(RB); end;
  if (GetEnvironmentVariable('PC_EXITRECREATE') <> '') and (TComponent(Sender).Name = 'e0') then begin L('  (OnExit recreates pc)'); RecreateWnd(PC); end;
  if (GetEnvironmentVariable('PC_EXITFREE') <> '') and (TComponent(Sender).Name = 'e0') then begin L('  (OnExit frees page 1)'); PC.Pages[1].Free; end;
end;
procedure TF.Chg(Sender: TObject); begin L(Format('  CHANGE page=%d', [PC.ActivePageIndex])); Act('change'); end;
procedure TF.Chging(Sender: TObject; var AllowChange: Boolean);
begin L(Format('  CHANGING page=%d', [PC.ActivePageIndex])); if Refuse then AllowChange := False; Act('changing');
  if GetEnvironmentVariable('PC_CHGINGREC') <> '' then begin L('  (OnChanging recreates pc)'); RecreateWnd(PC); end;
  if GetEnvironmentVariable('PC_EXITDIS') <> '' then ;
  if GetEnvironmentVariable('PC_CHGHIDE') <> '' then begin L('  (OnChanging hides page 1)'); PC.Pages[1].TabVisible := False; end;
end;
procedure TF.Settle(ms: Integer);
var X: QWord;
begin
  X := GetTickCount64 + ms * StrToIntDef(GetEnvironmentVariable('PC_SLOW'), 1);
  repeat Application.ProcessMessages; Sleep(5); until GetTickCount64 >= X;
end;
procedure TF.St(const ATag: string);
var N: string;
begin
  if Screen.ActiveControl <> nil then N := Screen.ActiveControl.Name else N := '(none)';
  if CB <> nil then N := N + ' cb=' + IntToStr(CB.ItemIndex);
  if PC = nil then begin L(Format('%-16s (no pc) active=%s', [ATag, N])); Exit; end;
  L(Format('%-16s page=%d active=%s', [ATag, PC.ActivePageIndex, N]));
end;
procedure TF.Run(Sender: TObject);
var Keys: TStringList; i: Integer; S: string; C: TComponent; R: TRect; Pt: TPoint;
begin
  T.Enabled := False;
  if GetEnvironmentVariable('PC_XKB') <> '' then begin fpSystem('setxkbmap ' + GetEnvironmentVariable('PC_XKB')); Settle(300); end;
  PC.ActivePageIndex := StrToIntDef(GetEnvironmentVariable('PC_PAGE'), 0);
  S := GetEnvironmentVariable('PC_FOCUS'); if S = '' then S := 'pc';
  C := FindComponent(S); TWinControl(C).SetFocus; Settle(300); St('focused');
  Keys := TStringList.Create; Keys.Delimiter := ' '; Keys.DelimitedText := GetEnvironmentVariable('PC_KEYS');
  for i := 0 to Keys.Count - 1 do
  begin
    L('> ' + Keys[i]);
    if Copy(Keys[i], 1, 3) = 'tab' then
    begin
      R := PC.TabRect(StrToInt(Copy(Keys[i], 4, 9)));
      Pt := PC.ClientToScreen(Point((R.Left + R.Right) div 2, (R.Top + R.Bottom) div 2));
      XDoRun(Format('xdotool mousemove %d %d click 1', [Pt.X, Pt.Y]));
    end
    else if Copy(Keys[i], 1, 4) = 'clk:' then
    begin
      with TControl(FindComponent(Copy(Keys[i], 5, 99))) do Pt := ClientToScreen(Point(Width div 2, Height div 2));
      XDoRun(Format('xdotool mousemove %d %d click 1', [Pt.X, Pt.Y]));
    end
    else if Copy(Keys[i], 1, 2) = 'pg' then
      PC.ActivePageIndex := StrToInt(Copy(Keys[i], 3, 9))
    else
      XDoRun('xdotool key ' + Keys[i]);
    Settle(350); St(Keys[i]);
  end;
  Keys.Free;
  L('DONE'); Application.Terminate;
end;
var F: TF;
begin
  Application.Initialize;
  F := TF.CreateNew(Application); Application.OnException := @F.Exc; F.Show;
  Application.Run;
end.
