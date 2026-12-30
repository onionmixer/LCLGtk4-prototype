program matrix;
{ One cell of the gtk4/qt5 behaviour matrix (see README.md).
  Environment: MX_CTL = control, MX_OPT = comma list, MX_STEPS = blank separated steps.
  A worker thread drives the steps (xdotool) so that the main loop of the widgetset runs as in a real program.
  Output: "S <step> | key=value ..." = what the user sees (compared), "E ..." = events (reported only),
  "I ..." = information (not compared), "EXC ..." = exception. }
{$mode objfpc}{$H+}
uses
  cthreads, Unix, Interfaces, Classes, SysUtils, Types, TypInfo, Forms, Controls, StdCtrls, ExtCtrls, ComCtrls, Spin,
  Grids, CheckLst, EditBtn, Menus, LCLType, LCLIntf;
type
  TPaintCtl = class(TCustomControl)
  public
    NMove: Integer;
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  published
    property OnKeyDown; property OnKeyUp; property OnKeyPress; property OnUTF8KeyPress; property OnClick; property OnDblClick;
    property OnMouseDown; property OnMouseUp; property OnMouseWheel; property OnEnter; property OnExit; property OnContextPopup;
  end;
  TF = class(TForm)
  public
    Before, After, Inner, PageEd: TEdit; BDef, BCan, BGo: TButton; Lab: TLabel; Host: TWinControl; HostPC: TPageControl;
    C: TWinControl; Kind, Opt, Btn: string; Eat, EatCh, MoveOn, PageOn: Integer; Pop: TPopupMenu; NPop: Integer;
    { exchanged with the worker }
    QS: string; QP: TPoint;
    function Has(const A: string): Boolean;
    function OptVal(const A: string): string;
    procedure Ev(const A: string);
    procedure Hook(X: TWinControl);
    procedure KD(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure KU(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure KP(Sender: TObject; var Key: Char);
    procedure U8(Sender: TObject; var UTF8Key: TUTF8Char);
    procedure FKD(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure Ntf(Sender: TObject);
    procedure NtfChange(Sender: TObject);
    procedure NtfClick(Sender: TObject);
    procedure NtfEnter(Sender: TObject);
    procedure NtfExit(Sender: TObject);
    procedure NtfDone(Sender: TObject);
    procedure MD(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure MU(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure MW(Sender: TObject; Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint; var Handled: Boolean);
    procedure Ctx(Sender: TObject; MousePos: TPoint; var Handled: Boolean);
    procedure PopUpd(Sender: TObject);
    procedure MiClick(Sender: TObject);
    procedure Exc(Sender: TObject; Ex: Exception);
    procedure Build;
    procedure StartIt;       { main thread, called by the worker }
    procedure State;         { QS = tag }
    procedure Act;           { QS = step done by code }
    procedure PointOf;       { QS = point name -> QP (screen) }
    procedure Quit;
    procedure Nest(Sender: TObject);
    procedure KeyBlocked;
    function FocusName: string;
  end;
  TDrv = class(TThread)
    F: TF;
    procedure Execute; override;
    procedure Sh(const A: string);
    procedure St(const A: string);
    function Pt(const A: string): TPoint;
    procedure One(const A: string);
  end;
function Env(const S: string): string; begin Result := GetEnvironmentVariable(S); end;
procedure Out(const A: string); begin WriteLn(A); Flush(Output); end;
function Q(const A: string): string;
var i: Integer;
begin
  Result := '"';
  for i := 1 to Length(A) do case A[i] of #10: Result := Result + '\n'; #13: ; #9: Result := Result + '\t'; #0..#8, #11, #12, #14..#31: Result := Result + '\x' + IntToHex(Ord(A[i]), 2); else Result := Result + A[i]; end;
  Result := Result + '"';
end;
procedure TPaintCtl.Paint;
begin Canvas.Brush.Color := $E0F0E0; Canvas.FillRect(ClientRect); Canvas.TextOut(4, 4, 'custom'); end;
procedure TPaintCtl.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin inherited; if CanFocus then SetFocus; end;

function TF.Has(const A: string): Boolean; begin Result := Pos(',' + A + ',', ',' + Opt + ',') > 0; end;
function TF.OptVal(const A: string): string;
var S: string;
begin
  Result := '';
  for S in Opt.Split([',']) do if Copy(S, 1, Length(A) + 1) = A + '=' then Exit(Copy(S, Length(A) + 2, 99));
end;
procedure TF.Ev(const A: string); begin Out('E ' + A); end;
function Nm(Sender: TObject): string; begin if Sender is TComponent then Result := TComponent(Sender).Name else Result := '?'; if Result = '' then Result := '-'; end;
function SS(S: TShiftState): string;
begin Result := ''; if ssShift in S then Result := Result + 'S'; if ssCtrl in S then Result := Result + 'C'; if ssAlt in S then Result := Result + 'A'; end;
procedure TF.KD(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  Ev(Format('KD %s %d %s', [Nm(Sender), Key, SS(Shift)]));
  if (MoveOn >= 0) and (Key = MoveOn) and (Sender = C) then begin Ev('(focus moved)'); After.SetFocus; end;
  if (PageOn >= 0) and (Key = PageOn) and (HostPC <> nil) then begin Ev('(page changed)'); HostPC.ActivePageIndex := 1; end;
  if (Eat >= 0) and (Key = Eat) then begin Ev('(eaten)'); Key := 0; end;
end;
procedure TF.KU(Sender: TObject; var Key: Word; Shift: TShiftState); begin Ev(Format('KU %s %d %s', [Nm(Sender), Key, SS(Shift)])); end;
procedure TF.KP(Sender: TObject; var Key: Char);
begin Ev(Format('KP %s #%d', [Nm(Sender), Ord(Key)])); if (EatCh >= 0) and (Ord(Key) = EatCh) then begin Ev('(char eaten)'); Key := #0; end; end;
procedure TF.U8(Sender: TObject; var UTF8Key: TUTF8Char); begin Ev(Format('U8 %s %s', [Nm(Sender), Q(UTF8Key)])); end;
procedure TF.FKD(Sender: TObject; var Key: Word; Shift: TShiftState); begin Ev(Format('FKD %d %s', [Key, SS(Shift)])); end;
procedure TF.Ntf(Sender: TObject); begin Ev('NTF ' + Nm(Sender)); end;
procedure TF.NtfChange(Sender: TObject); begin Ev('CHANGE ' + Nm(Sender)); end;
procedure TF.NtfClick(Sender: TObject); begin Ev('CLICK ' + Nm(Sender)); if Sender is TButton then Btn := Btn + Nm(Sender) + ';'; end;
procedure TF.NtfEnter(Sender: TObject); begin Ev('ENTER ' + Nm(Sender)); end;
procedure TF.NtfExit(Sender: TObject); begin Ev('EXIT ' + Nm(Sender)); end;
procedure TF.NtfDone(Sender: TObject); begin Ev('DONE ' + Nm(Sender)); end;
procedure TF.MD(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer); begin Ev(Format('MD %s %d%s', [Nm(Sender), Ord(Button), BoolToStr(ssDouble in Shift, ' dbl', '')])); end;
procedure TF.MU(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer); begin Ev(Format('MU %s %d', [Nm(Sender), Ord(Button)])); end;
procedure TF.MW(Sender: TObject; Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint; var Handled: Boolean); begin Ev(Format('MW %s %d', [Nm(Sender), WheelDelta])); end;
procedure TF.Ctx(Sender: TObject; MousePos: TPoint; var Handled: Boolean); begin Ev('CTX ' + Nm(Sender)); end;
procedure TF.PopUpd(Sender: TObject); begin Inc(NPop); Ev('POPUP'); end;
procedure TF.MiClick(Sender: TObject); begin Ev('MENUITEM ' + Nm(Sender)); Btn := Btn + Nm(Sender) + ';'; end;
procedure TF.Exc(Sender: TObject; Ex: Exception);
begin Out('EXC ' + Ex.ClassName + ': ' + Ex.Message); DumpExceptionBackTrace(StdErr); end;

procedure TF.Hook(X: TWinControl);
  procedure P(const AName: string; const M: TMethod);
  var I: PPropInfo;
  begin I := GetPropInfo(X, AName); if (I <> nil) and (I^.PropType^.Kind = tkMethod) then SetMethodProp(X, I, M); end;
begin
  P('OnKeyDown', TMethod(@KD)); P('OnKeyUp', TMethod(@KU)); P('OnKeyPress', TMethod(@KP)); P('OnUTF8KeyPress', TMethod(@U8));
  P('OnEnter', TMethod(@NtfEnter)); P('OnExit', TMethod(@NtfExit)); P('OnChange', TMethod(@NtfChange)); P('OnEditingDone', TMethod(@NtfDone));
  P('OnMouseDown', TMethod(@MD)); P('OnMouseUp', TMethod(@MU)); P('OnMouseWheel', TMethod(@MW)); P('OnContextPopup', TMethod(@Ctx));
  P('OnClick', TMethod(@NtfClick)); P('OnDblClick', TMethod(@Ntf)); P('OnSelect', TMethod(@Ntf)); P('OnDropDown', TMethod(@Ntf)); P('OnCloseUp', TMethod(@Ntf));
  P('OnButtonClick', TMethod(@Ntf));
end;

procedure TF.Build;
var i, j: Integer; Par: TWinControl; TB: TTabSheet; H: Integer;
  function Mk(AClass: TWinControlClass): TWinControl; begin Result := AClass.Create(Self); C := Result; end;
begin
  Kind := Env('MX_CTL'); Opt := Env('MX_OPT');
  Eat := StrToIntDef(OptVal('eat'), -1); EatCh := StrToIntDef(OptVal('eatch'), -1); MoveOn := StrToIntDef(OptVal('move'), -1); PageOn := StrToIntDef(OptVal('goto'), -1);
  Caption := 'matrix'; SetBounds(100, 100, 560, 420); KeyPreview := True; OnKeyDown := @FKD;
  Par := Self;
  if Has('panel') then begin Host := TPanel.Create(Self); Host.Name := 'hostpanel'; TPanel(Host).Caption := ''; end
  else if Has('box') then begin Host := TScrollBox.Create(Self); Host.Name := 'hostbox'; end
  else if Has('page') then
  begin
    HostPC := TPageControl.Create(Self); HostPC.Name := 'hostpc'; Host := HostPC;
  end;
  if Host <> nil then
  begin
    Host.Parent := Self; Host.SetBounds(4, 40, 360, 330); Par := Host;
    if HostPC <> nil then
    begin
      for i := 0 to 1 do HostPC.AddTabSheet.Caption := 'tab' + IntToStr(i);
      Par := HostPC.Pages[0]; PageEd := TEdit.Create(Self); PageEd.Name := 'paged'; PageEd.Parent := HostPC.Pages[1]; PageEd.SetBounds(8, 8, 100, 28);
    end;
  end;
  Before := TEdit.Create(Self); Before.Name := 'before'; Before.Text := 'before'; Before.Parent := Self; Before.SetBounds(8, 4, 120, 28); Before.TabOrder := 0;
  H := 28;
  case Kind of
    'edit': begin Mk(TEdit); TEdit(C).Text := 'abc def'; end;
    'spin': begin Mk(TSpinEdit); TSpinEdit(C).MaxValue := 100; TSpinEdit(C).Value := 15; end;
    'fspin': begin Mk(TFloatSpinEdit); TFloatSpinEdit(C).DecimalPlaces := 2; TFloatSpinEdit(C).Increment := 0.25; TFloatSpinEdit(C).MaxValue := 100; TFloatSpinEdit(C).Value := 5.25; end;
    'comboedit', 'combolist':
      begin
        Mk(TComboBox); if Kind = 'combolist' then TComboBox(C).Style := csDropDownList;
        TComboBox(C).Items.CommaText := 'one,two,three,four,five,six,seven,eight,nine,ten,eleven,twelve';
        if Kind = 'combolist' then TComboBox(C).ItemIndex := 3 else TComboBox(C).Text := 'abc def';
      end;
    'memo': begin Mk(TMemo); TMemo(C).Lines.CommaText := '"abc def","second line",third,fourth,fifth,sixth,seventh,eighth,ninth'; H := 100; end;
    'listbox', 'listext':
      begin Mk(TListBox); H := 110; if Kind = 'listext' then TListBox(C).MultiSelect := True;
        for i := 0 to 29 do TListBox(C).Items.Add(Chr(97 + i mod 26) + 'row' + IntToStr(i)); TListBox(C).ItemIndex := 2; end;
    'checklist': begin Mk(TCheckListBox); H := 110; for i := 0 to 29 do TCheckListBox(C).Items.Add(Chr(97 + i mod 26) + 'row' + IntToStr(i)); TCheckListBox(C).ItemIndex := 2; end;
    'listview', 'iconview':
      begin Mk(TListView); H := 130; H := 240; { four rows must be visible in both widget sets }
        if Kind = 'listview' then begin TListView(C).ViewStyle := vsReport; TListView(C).Columns.Add.Caption := 'c1'; TListView(C).Columns.Add.Caption := 'c2'; TListView(C).Columns[0].Width := 100; TListView(C).Columns[1].Width := 80; TListView(C).RowSelect := True; end
        else TListView(C).ViewStyle := vsIcon;
        for i := 0 to 19 do with TListView(C).Items.Add do begin Caption := Chr(97 + i mod 26) + 'it' + IntToStr(i); if Kind = 'listview' then SubItems.Add('s' + IntToStr(i)); end;
        TListView(C).Selected := TListView(C).Items[2]; TListView(C).ItemFocused := TListView(C).Items[2]; end;
    'treeview': begin Mk(TTreeView); H := 130; TTreeView(C).ToolTips := False;
        for i := 0 to 9 do with TTreeView(C).Items.Add(nil, Chr(97 + i) + 'node' + IntToStr(i)) do for j := 0 to 2 do TTreeView(C).Items.AddChild(TTreeView(C).Items.GetFirstNode, 'sub' + IntToStr(j));
        TTreeView(C).FullCollapse; TTreeView(C).Selected := TTreeView(C).Items.GetFirstNode; end;
    'button': begin Mk(TButton); TButton(C).Caption := 'Target'; end;
    'checkbox': begin Mk(TCheckBox); TCheckBox(C).Caption := 'check'; end;
    'radio': begin Mk(TRadioButton); TRadioButton(C).Caption := 'radio'; end;
    'trackbar': begin Mk(TTrackBar); TTrackBar(C).Max := 20; TTrackBar(C).Position := 10; H := 40; end;
    'grid': begin Mk(TStringGrid); H := 130; with TStringGrid(C) do begin RowCount := 12; ColCount := 4; Row := 2; Col := 1; Cells[1, 2] := 'cell';
        if Has('editing') then Options := Options + [goEditing]; end; end;
    'pagecontrol': begin Mk(TPageControl); H := 130; for i := 0 to 3 do begin TB := TPageControl(C).AddTabSheet; TB.Caption := 'p' + IntToStr(i); end;
        Inner := TEdit.Create(Self); Inner.Name := 'inner'; Inner.Text := 'inner'; Inner.Parent := TPageControl(C).Pages[1]; Inner.SetBounds(8, 8, 90, 28); end;
    'editbutton': begin Mk(TEditButton); TEditButton(C).Text := 'abc def'; end;
    'scrollbox': begin Mk(TScrollBox); H := 130; TScrollBox(C).AutoScroll := True; for i := 0 to 7 do with TEdit.Create(Self) do begin Name := 'in' + IntToStr(i); Text := 'in' + IntToStr(i); SetBounds(8, 6 + i * 40, 100, 28); Parent := Self.C; end;
        Inner := TEdit(FindComponent('in0')); end;
    'custom': begin Mk(TPaintCtl); TPaintCtl(C).TabStop := True; H := 100; end;
  else Out('BAD CONTROL ' + Kind); Halt(3);
  end;
  C.Name := 't'; if C is TPageControl then else if C is TEdit then TEdit(C).Text := 'abc def' else if C is TEditButton then TEditButton(C).Text := 'abc def'; 
  if C is TButton then TButton(C).Caption := 'Target'; if C is TComboBox then if Kind = 'comboedit' then TComboBox(C).Text := 'abc def'; if C is TMemo then TMemo(C).Lines.CommaText := '"abc def","second line",third,fourth,fifth,sixth,seventh,eighth,ninth';
  C.Parent := Par; C.SetBounds(8, 44, 220, H); if Host <> nil then C.SetBounds(8, 8, 220, H);
  if C is TPageControl then C.Width := 340;   { all four tabs must fit }
  C.TabOrder := 0; if Host = nil then C.TabOrder := 1 else Host.TabOrder := 1;
  if Has('ro') then
    if C is TCustomEdit then TCustomEdit(C).ReadOnly := True else if C is TComboBox then TComboBox(C).ReadOnly := True else if C is TEditButton then TEditButton(C).ReadOnly := True;
  if Has('tabs') then begin if C is TMemo then TMemo(C).WantTabs := True; if C is TStringGrid then TStringGrid(C).Options := TStringGrid(C).Options + [goTabs]; end;
  if Has('dis') then C.Enabled := False;
  After := TEdit.Create(Self); After.Name := 'after'; After.Text := 'after'; After.Parent := Self; After.SetBounds(380, 4, 120, 28);
  BGo := TButton.Create(Self); BGo.Name := 'go'; BGo.Caption := '&Go'; BGo.Parent := Self; BGo.SetBounds(380, 40, 90, 28); BGo.OnClick := @NtfClick;
  BDef := TButton.Create(Self); BDef.Name := 'def'; BDef.Caption := 'OK'; BDef.Default := True; BDef.Parent := Self; BDef.SetBounds(380, 76, 90, 28); BDef.OnClick := @NtfClick;
  BCan := TButton.Create(Self); BCan.Name := 'can'; BCan.Caption := 'Cancel'; BCan.Cancel := True; BCan.Parent := Self; BCan.SetBounds(380, 112, 90, 28); BCan.OnClick := @NtfClick;
  Lab := TLabel.Create(Self); Lab.Name := 'lab'; Lab.Caption := '&Label'; Lab.Parent := Self; Lab.SetBounds(380, 150, 90, 24); Lab.FocusControl := After;
  if Has('menu') then
  begin
    Pop := TPopupMenu.Create(Self); Pop.OnPopup := @PopUpd; for i := 0 to 2 do begin Pop.Items.Add(TMenuItem.Create(Self)); Pop.Items[i].Name := 'mi' + IntToStr(i); Pop.Items[i].Caption := 'item' + IntToStr(i); Pop.Items[i].OnClick := @MiClick; end;
    TControl(C).PopupMenu := Pop;
  end;
  Hook(C); if Inner <> nil then Hook(Inner); Hook(Before); Hook(After);
end;
function TF.FocusName: string;
var A: TWinControl;
begin
  A := Screen.ActiveControl; if A = nil then Exit('none');
  Result := A.Name; if (Result = '') and (A.Parent <> nil) then Result := A.Parent.Name + '.sub';
  if (A <> C) and (A.Owner = C) then Result := 't.sub';
  if Screen.ActiveForm <> Self then Result := Result + '(form inactive)';
end;
procedure TF.StartIt;
var S: string; q1: Integer;
begin
  if Has('before') or Has('dis') then Before.SetFocus
  else if Kind = 'scrollbox' then Inner.SetFocus
  else C.SetFocus;
  S := OptVal('sel'); q1 := Pos(':', S);
  if C is TCustomEdit then begin TCustomEdit(C).SelStart := 0; TCustomEdit(C).SelLength := 0; end;
  if (C is TComboBox) and (Kind = 'comboedit') then begin TComboBox(C).SelStart := 0; TComboBox(C).SelLength := 0; end;
  if C is TEditButton then begin TEditButton(C).SelStart := 0; TEditButton(C).SelLength := 0; end;
  if q1 > 0 then begin QS := 'sel:' + S; Act; end;
end;
procedure TF.State;
var S, L: string; i: Integer; TV: TTreeView;
begin
  S := '';
  if C is TCustomEdit then
  begin
    S := Format('text=%s sel=%d+%d', [Q(TCustomEdit(C).Text), TCustomEdit(C).SelStart, TCustomEdit(C).SelLength]);
    if C is TCustomFloatSpinEdit then S := S + ' val=' + FormatFloat('0.00', TCustomFloatSpinEdit(C).Value);
    { with a selection qt5 reports the end where the caret stands, gtk4 the start: information only, it would hide everything else }
    if C is TCustomMemo then
      if TCustomMemo(C).SelLength = 0 then S := S + Format(' caret=%d,%d', [TCustomMemo(C).CaretPos.X, TCustomMemo(C).CaretPos.Y])
      else Out(Format('I caret=%d,%d', [TCustomMemo(C).CaretPos.X, TCustomMemo(C).CaretPos.Y]));
  end
  else if C is TEditButton then S := Format('text=%s sel=%d+%d', [Q(TEditButton(C).Text), TEditButton(C).SelStart, TEditButton(C).SelLength])
  else if C is TComboBox then
  begin
    S := Format('text=%s idx=%d open=%s', [Q(TComboBox(C).Text), TComboBox(C).ItemIndex, BoolToStr(TComboBox(C).DroppedDown, 'y', 'n')]);
    if Kind = 'comboedit' then S := S + Format(' sel=%d+%d', [TComboBox(C).SelStart, TComboBox(C).SelLength]);
  end
  else if C is TCustomListBox then
  begin
    L := ''; for i := 0 to TCustomListBox(C).Items.Count - 1 do if TCustomListBox(C).Selected[i] then L := L + IntToStr(i) + ',';
    S := Format('idx=%d rows=%s', [TCustomListBox(C).ItemIndex, L]);
    if C is TCheckListBox then begin L := ''; for i := 0 to TCheckListBox(C).Items.Count - 1 do if TCheckListBox(C).Checked[i] then L := L + IntToStr(i) + ','; S := S + ' chk=' + L; end;
    Out('I top=' + IntToStr(TCustomListBox(C).TopIndex));
  end
  else if C is TListView then
  begin
    L := ''; for i := 0 to TListView(C).Items.Count - 1 do if TListView(C).Items[i].Selected then L := L + IntToStr(i) + ',';
    S := 'rows=' + L; if TListView(C).ItemFocused <> nil then Out('I focused=' + IntToStr(TListView(C).ItemFocused.Index));
  end
  else if C is TTreeView then
  begin
    TV := TTreeView(C); if TV.Selected <> nil then S := 'node=' + Q(TV.Selected.Text) + ' open=' + BoolToStr(TV.Selected.Expanded, 'y', 'n') else S := 'node=none';
    S := S + ' first=' + BoolToStr(TV.Items.GetFirstNode.Expanded, 'open', 'closed');
  end
  else if C is TCheckBox then S := 'checked=' + BoolToStr(TCheckBox(C).Checked, 'y', 'n')
  else if C is TRadioButton then S := 'checked=' + BoolToStr(TRadioButton(C).Checked, 'y', 'n')
  else if C is TTrackBar then S := 'pos=' + IntToStr(TTrackBar(C).Position)
  else if C is TStringGrid then S := Format('cell=%d,%d text=%s editor=%s', [TStringGrid(C).Col, TStringGrid(C).Row, Q(TStringGrid(C).Cells[TStringGrid(C).Col, TStringGrid(C).Row]), BoolToStr(TStringGrid(C).EditorMode, 'y', 'n')])
  else if C is TPageControl then S := 'page=' + IntToStr(TPageControl(C).ActivePageIndex)
  else if C is TScrollBox then S := 'scroll=' + IntToStr(TScrollBox(C).VertScrollBar.Position);
  if HostPC <> nil then S := S + ' hostpage=' + IntToStr(HostPC.ActivePageIndex);
  S := S + ' focus=' + FocusName + ' btn=' + Btn;
  if Pop <> nil then S := S + ' popups=' + IntToStr(NPop);
  if Before.Text <> 'before' then S := S + ' before=' + Q(Before.Text); if After.Text <> 'after' then S := S + ' after=' + Q(After.Text);
  if Inner <> nil then if (Inner.Text <> 'inner') and (Inner.Text <> 'in0') then S := S + ' inner=' + Q(Inner.Text);
  Out('S ' + QS + ' | ' + S);
end;
procedure TF.Act;
var K, V: string; p1, n, m: Integer; X: TWinControl;
begin
  K := QS; V := ''; p1 := Pos(':', K); if p1 > 0 then begin V := Copy(K, p1 + 1, MaxInt); K := Copy(K, 1, p1 - 1); end;
  n := StrToIntDef(V, 0);
  case K of
    'f': begin X := TWinControl(FindComponent(V)); if X <> nil then X.SetFocus; end;
    'i': if C is TComboBox then TComboBox(C).ItemIndex := n else if C is TCustomListBox then TCustomListBox(C).ItemIndex := n else if C is TListView then TListView(C).Selected := TListView(C).Items[n]
         else if C is TPageControl then TPageControl(C).ActivePageIndex := n else if C is TStringGrid then TStringGrid(C).Row := n else if C is TTrackBar then TTrackBar(C).Position := n;
    'text': if C is TCustomEdit then TCustomEdit(C).Text := V else if C is TComboBox then TComboBox(C).Text := V else if C is TEditButton then TEditButton(C).Text := V;
    'drop': if C is TComboBox then TComboBox(C).DroppedDown := True;
    'sel': begin
        p1 := Pos(':', V); n := StrToIntDef(Copy(V, 1, p1 - 1), 0); m := StrToIntDef(Copy(V, p1 + 1, 9), 0);
        if C is TCustomEdit then begin TCustomEdit(C).SelStart := n; TCustomEdit(C).SelLength := m; end
        else if C is TComboBox then begin TComboBox(C).SelStart := n; TComboBox(C).SelLength := m; end
        else if C is TEditButton then begin TEditButton(C).SelStart := n; TEditButton(C).SelLength := m; end;
      end;
  end;
end;
{ c = centre, rN = row/item/tab N, x%,y% = part of the control, @name = centre of another control }
procedure TF.PointOf;
var R: TRect; X: TWinControl; p1, n: Integer; S: string;
begin
  S := QS; X := C; R := Rect(0, 0, C.Width, C.Height);
  if S[1] = '@' then begin X := TWinControl(FindComponent(Copy(S, 2, 99))); R := Rect(0, 0, X.Width, X.Height); end
  else if S[1] = 'r' then
  begin
    n := StrToIntDef(Copy(S, 2, 9), 0);
    if C is TCustomListBox then R := TCustomListBox(C).ItemRect(n) else if C is TListView then R := TListView(C).Items[n].DisplayRect(drBounds)
    else if C is TTreeView then R := TTreeView(C).Items.TopLvlItems[n].DisplayRect(True) else if C is TStringGrid then R := TStringGrid(C).CellRect(1, n)
    else if C is TPageControl then R := TPageControl(C).TabRect(n)
    else if C is TCustomMemo then begin { start of line n: the column would depend on the font } p1 := Canvas.TextHeight('Ag'); R := Rect(1, 3 + n * p1, 3, 3 + (n + 1) * p1); end;
  end
  else if S <> 'c' then
  begin p1 := Pos(',', S); QP := C.ClientToScreen(Point(C.Width * StrToIntDef(Copy(S, 1, p1 - 1), 50) div 100, C.Height * StrToIntDef(Copy(S, p1 + 1, 9), 50) div 100)); Exit; end;
  QP := X.ClientToScreen(Point((R.Left + R.Right) div 2, (R.Top + R.Bottom) div 2));
end;
procedure TF.Quit; begin Out('END'); Application.Terminate; end;
{ step kb: the main thread runs xdotool itself, so that press and release wait together in the queue (as in the programs of scenarios/) }
procedure TF.KeyBlocked; begin fpSystem('xdotool key ' + QS); end;
{ option nest: everything runs in a ProcessMessages loop inside a timer handler, as in the programs of scenarios/ (for comparisons between the two ways) }
procedure TF.Nest(Sender: TObject);
begin TTimer(Sender).Enabled := False; repeat Application.ProcessMessages; CheckSynchronize; Sleep(5); until Application.Terminated; end;

procedure TDrv.Sh(const A: string); begin fpSystem(A + ' >/dev/null 2>&1'); end;
procedure TDrv.St(const A: string); begin F.QS := A; Synchronize(@F.State); end;
function TDrv.Pt(const A: string): TPoint; begin F.QS := A; Synchronize(@F.PointOf); Result := F.QP; Out(Format('I point %s = %d,%d in the form', [A, F.QP.X - F.Left, F.QP.Y - F.Top])); end;
procedure TDrv.One(const A: string);
var K, V: string; p1: Integer; P, P2: TPoint; L: TStringList; i: Integer;
  procedure Clk(const APre, ABtn, APost: string);
  begin P := Pt(V); Sh(Format('xdotool mousemove %d %d', [P.X, P.Y])); Sleep(80); Sh('xdotool ' + APre + ' click ' + ABtn + ' ' + APost); end;
begin
  K := A; V := ''; p1 := Pos(':', K); if p1 > 0 then begin V := Copy(K, p1 + 1, MaxInt); K := Copy(K, 1, p1 - 1); end;
  case K of
    { held for 60 ms as by a person: with an immediate release qt5 loses the key-up in the closing list of a combo box }
    'k': Sh(Format('xdotool keydown %s sleep 0.06 keyup %s', [V, V]));
    'kb': begin F.QS := V; Synchronize(@F.KeyBlocked); end;
    'kd': Sh('xdotool keydown ' + V);
    'ku': Sh('xdotool keyup ' + V);
    't': Sh('xdotool type --delay 40 ''' + StringReplace(V, '_', ' ', [rfReplaceAll]) + '''');
    'm': Clk('', '1', '');
    'dm': Clk('', '--repeat 2 --delay 60 1', '');
    'rm': Clk('', '3', '');
    'sm': Clk('keydown shift', '1', 'keyup shift');
    'cm': Clk('keydown ctrl', '1', 'keyup ctrl');
    'wd': Clk('', '5', '');
    'wu': Clk('', '4', '');
    'drag':
      begin
        p1 := Pos('/', V); P := Pt(Copy(V, 1, p1 - 1)); P2 := Pt(Copy(V, p1 + 1, 99));
        Sh(Format('xdotool mousemove %d %d', [P.X, P.Y])); Sleep(80); Sh('xdotool mousedown 1'); Sleep(80);
        for i := 1 to 6 do begin Sh(Format('xdotool mousemove %d %d', [P.X + (P2.X - P.X) * i div 6, P.Y + (P2.Y - P.Y) * i div 6])); Sleep(30); end;
        Sleep(60); Sh('xdotool mouseup 1');
      end;
    'pclip': begin Sh('printf %s ''' + StringReplace(StringReplace(V, '_', ' ', [rfReplaceAll]), '\n', #10, [rfReplaceAll]) + ''' | timeout 20 xclip -i -sel clipboard'); Sleep(100); end;
    'clip': begin Sh('timeout 3 xclip -o -sel clipboard > "$MX_TMP" ; true'); fpSystem('timeout 3 xclip -o -sel clipboard > "$MX_TMP" 2>/dev/null'); L := TStringList.Create; try L.LoadFromFile(Env('MX_TMP')); Out('S clip= | ' + Q(L.Text)); except Out('S clip= | none'); end; L.Free; Exit; end;
    'ime': begin
        for i := 1 to 20 do begin Sh('fcitx5-remote -o'); Sleep(150); Sh('fcitx5-remote -s hangul'); Sleep(200); { 2 = active; the only active input method of the private profile is hangul } fpSystem('fcitx5-remote > "$MX_TMP" 2>&1'); L := TStringList.Create; try L.LoadFromFile(Env('MX_TMP')); except end; K := Trim(L.Text); L.Free; if K = '2' then begin Out('I ime ok'); Exit; end; end; Out('I ime state ' + K);
        Out('IMEFAIL'); Exit; end;
    'imeq': begin Sh('fcitx5-remote -o'); Sleep(300); end;   { a control without an input context: only try }
    'w': Sleep(StrToIntDef(V, 300));
    'f', 'i', 'text', 'drop', 'sel': begin F.QS := A; Synchronize(@F.Act); if K = 'drop' then Sleep(250); end;
  else if (Copy(K, 1, 4) = 'hold') and (StrToIntDef(Copy(K, 5, 9), 0) > 0) then { holdN:key = held for N ms }
    Sh(Format('xdotool keydown %s sleep %.3f keyup %s', [V, StrToInt(Copy(K, 5, 9)) / 1000, V]))
  else Out('BAD STEP ' + A);
  end;
  Sleep(StrToIntDef(Env('MX_GAP'), 300)); St(A);
end;
procedure TDrv.Execute;
var S: string;
begin
  Sleep(600); Synchronize(@F.StartIt); Sleep(300); St('start');
  for S in Env('MX_STEPS').Split([' ']) do if S <> '' then begin Out('> ' + S); One(S); end;
  Synchronize(@F.Quit);
end;
var F: TF; D: TDrv;
begin
  Application.Initialize; F := TF.CreateNew(Application); Application.OnException := @F.Exc; F.Build; F.Show;
  if F.Has('nest') then with TTimer.Create(F) do begin Interval := 100; OnTimer := @F.Nest; Enabled := True; end;
  D := TDrv.Create(True); D.F := F; D.FreeOnTerminate := False; D.Start;
  Application.Run;
end.
