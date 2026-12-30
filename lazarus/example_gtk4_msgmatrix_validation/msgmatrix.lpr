program msgmatrix;
{ Message / notification / API probe harness (gtk4 / qt5 / gtk2), see README.md.
  msgmatrix probe      programmatic probes (no input)
  msgmatrix c-<name>   one canvas/GDI probe per process: rgn base rop penpos pattern fillrgn ellipse clip clipx org bkcolor font
  msgmatrix input      drives xdotool itself and logs what the LCL receives
  msgmatrix eto        ExtTextOut(ETO_OPAQUE, nil rect) on its own (may crash) }
{$mode objfpc}{$H+}
uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, Classes, SysUtils, TypInfo, Forms, Controls, StdCtrls, ExtCtrls, ComCtrls, Graphics,
  LCLType, LCLIntf, LMessages, Process, InterfaceBase, Menus, Calendar, CheckLst, Clipbrd,
  IntfGraphics, FPImage, GraphType, Types, Buttons, FPReadPNG, Dialogs, StrUtils, Themes, Grids, Spin;

type
  TLogPanel = class(TPanel)
  protected
    procedure WndProc(var M: TLMessage); override;
  end;

  TLogScrollBox = class(TScrollBox)
  protected
    procedure WMVScroll(var Message: TLMVScroll); message LM_VSCROLL;
  end;

  TP12jForm = class(TForm)
  public
    Moves, Sizes: Integer;
    procedure WMMove(var M: TLMMove); message LM_MOVE;
    procedure WMSize(var M: TLMSize); message LM_SIZE;
  end;

  TP12jCaret = class(TCustomControl)
  end;

  TMain = class(TForm)
  public
    P12jAct, P12jDeact: Integer;
    P12jMouse: string;
    P12jGoneForm: TForm;
    Mode: string;
    StartTimer: TTimer;
    pn, pparent, pchild: TLogPanel;
    cb, cb3: TCheckBox;
    cmb, cmbs: TComboBox;
    lv: TListView;
    lb, lbs: TListBox;
    ed: TEdit;
    sb: TScrollBar;
    sbox: TLogScrollBox;
    pc: TPageControl;
    memo: TMemo;
    bt: TButton;
    NChange, NSelect: Integer;
    MSlowDown: Integer;
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
    procedure OnStart(Sender: TObject);
    procedure Probe;
    procedure Probe2;
    procedure Probe3;
    procedure Drive2;
    procedure Drive3;
    procedure Drive4;
    procedure KLogDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure KLogUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure KLogPress(Sender: TObject; var Key: char);
    procedure KLogUtf8(Sender: TObject; var UTF8Key: TUTF8Char);
    procedure KLogMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure KLogMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure KLogWheel(Sender: TObject; Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint; var Handled: Boolean);
    procedure KLogMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure Drive5;
    procedure Drive6;
    procedure MLogDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure MLogUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure MLogClick(Sender: TObject);
    procedure MLogDbl(Sender: TObject);
    procedure MLogCtx(Sender: TObject; MousePos: TPoint; var Handled: Boolean);
    procedure MLogCtxHandled(Sender: TObject; MousePos: TPoint; var Handled: Boolean);
    procedure MLogWheel(Sender: TObject; Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint; var Handled: Boolean);
    procedure MLogPopup(Sender: TObject);
    procedure K_DropDownAdd(Sender: TObject);
    procedure K_Measure(Control: TWinControl; Index: Integer; var AHeight: Integer);
    procedure J_EcEvent(Sender: TObject);
    procedure J_ClbClickCheck(Sender: TObject);
    procedure J_ClbItemClick(Sender: TObject; Index: Integer);
    procedure J_LvChkVeto(Sender: TObject; Item: TListItem);
    procedure J_LvSelMutate(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure J_CmbSelectMutate(Sender: TObject);
    procedure J_CmbSelectRecreate(Sender: TObject);
    procedure J_CmbCloseUpRecreate(Sender: TObject);
    procedure J_LvDrawSetsChecked(Sender: TCustomListView; Item: TListItem; State: TCustomDrawState; var DefaultDraw: Boolean);
    procedure J_LvSelLog(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure GenChange(Sender: TObject);
    procedure GenSelect(Sender: TObject);
    procedure GenLbSel(Sender: TObject; User: Boolean);
    procedure ProbeCanvas(const What: string);
    procedure ProbeP7;
    procedure ProbeP12a;
    procedure ProbeP12b;
    procedure ProbeP12c;
    procedure P12cDraw(Control: TWinControl; Index: Integer; ARect: TRect; State: TOwnerDrawState);
    procedure P12cMeasure(Control: TWinControl; Index: Integer; var AHeight: Integer);
    procedure P12cMeasureObj(Control: TWinControl; Index: Integer; var AHeight: Integer);
    procedure ProbeP12d;
    procedure P12dChange(Sender: TObject);
    procedure P12dPopup(Sender: TObject);
    procedure P12dCtx(Sender: TObject; MousePos: TPoint; var Handled: Boolean);
    procedure P12dCtxSee(Sender: TObject; MousePos: TPoint; var Handled: Boolean);
    procedure P12dMouse(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure P12dMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure P12dItem(Sender: TObject);
    procedure ProbeP12e;
    procedure ProbeP12f;
    procedure ProbeP12h;
    procedure ProbeP12hc;
    procedure ProbeP12i;
    procedure ProbeP12it;
    procedure ProbeP12iw;
    procedure P12jActivate(Sender: TObject);
    procedure P12jMenuGone(Sender: TObject);
    procedure P12jDeactivate(Sender: TObject);
    procedure P12jMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure ProbeP12j;
    procedure ProbeP12jc;
    procedure ProbeP12k;
    procedure ProbeG2;
    procedure G2KeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure G2KeyPress(Sender: TObject; var Key: char);
    procedure G2Utf8(Sender: TObject; var UTF8Key: TUTF8Char);
    procedure G2Click(Sender: TObject);
    procedure G2Change(Sender: TObject);
    procedure P12kDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure P12kUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure P12kModalUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure P12kWriteUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure P12kClick(Sender: TObject);
    procedure P12kDbl(Sender: TObject);
    procedure P12kCtx(Sender: TObject; MousePos: TPoint; var Handled: Boolean);
    procedure P12kChange(Sender: TObject);
    procedure P12kEnter(Sender: TObject);
    procedure P12kPopup(Sender: TObject);
    procedure P12kKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure P12kKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure P12jMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure P12jMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure P12iShow(Sender: TObject);
    procedure P12iShowClose(Sender: TObject);
    procedure P12iShowRaise(Sender: TObject);
    procedure P12iShowCloseLater(Sender: TObject);
    procedure P12iCloseTick(Sender: TObject);
    procedure P12iClose(Sender: TObject);
    procedure P12iPopup(Sender: TObject);
    procedure P12iClick(Sender: TObject);
    procedure P12eDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure P12eMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure P12eDrop(Sender: TObject; const FileNames: array of string);
    procedure P12eOpenModal(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure P12eCloseModal(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure P12eTimer(Sender: TObject);
    procedure P12cPanel(StatusBar: TStatusBar; Panel: TStatusPanel; const Rect: TRect);
    procedure P12cEvt(Sender: TObject);
    procedure P12bClick(Sender: TObject);
    procedure P12bPopTick(Sender: TObject);
    procedure P12SbChange(Sender: TObject);
    procedure P12LabDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure ProbeP8(const What: string);
    procedure ProbeP10(const What: string);
    procedure P10State(Sender: TObject);
    procedure P10AppMin(Sender: TObject);
    procedure P10AppRestore(Sender: TObject);
    procedure P10ModalTick(Sender: TObject);
    procedure P10NestTick(Sender: TObject);
    procedure P8Tick(Sender: TObject);
    procedure P8DrawItem(Control: TWinControl; Index: Integer; ARect: TRect; State: TOwnerDrawState);
    procedure P8LVDrawItem(Sender: TCustomListView; AItem: TListItem; ARect: TRect; AState: TOwnerDrawState);
    procedure P12gColClick(Sender: TObject; Column: TListColumn);
    procedure P8TabChange(Sender: TObject);
    procedure P9FormDrop(Sender: TObject; const FileNames: array of string);
    procedure P9AppDrop(Sender: TObject; const FileNames: array of string);
    procedure P8TabChanging(Sender: TObject; var AllowChange: Boolean);
    procedure Drive;
    procedure Settle(Ms: Integer);
    procedure Xdo(const Args: array of string);
    procedure ClickAt(C: TControl; X, Y: Integer; const Btn: string; Rep: Integer);
    procedure PnDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure PnUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure PnClick(Sender: TObject);
    procedure PnDbl(Sender: TObject);
    procedure PnEnter(Sender: TObject);
    procedure PnLeave(Sender: TObject);
    procedure CtxPopup(Sender: TObject; MousePos: TPoint; var Handled: Boolean);
    procedure CbChange(Sender: TObject);
    procedure CmbEvent(Sender: TObject);
    procedure CmbSelect(Sender: TObject);
    procedure CmbDropDown(Sender: TObject);
    procedure CmbCloseUp(Sender: TObject);
    procedure LvSel(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure LvChk(Sender: TObject; Item: TListItem);
    procedure LbSel(Sender: TObject; User: Boolean);
    procedure LbClick(Sender: TObject);
    procedure EdKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure EdKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure EdUtf8(Sender: TObject; var UTF8Key: TUTF8Char);
    procedure Key(const K: string);
    procedure Geom(C: TControl);
    procedure SbScroll(Sender: TObject; ScrollCode: TScrollCode; var ScrollPos: Integer);
  end;

procedure L(const S: string);
begin
  if GetEnvironmentVariable('P12BTRACE') <> '' then WriteLn(StdErr, S);
  WriteLn(S);
  Flush(Output);
end;

function SS(Shift: TShiftState): string;
var
  s: TShiftStateEnum;
begin
  Result := '';
  for s := Low(TShiftStateEnum) to High(TShiftStateEnum) do
    if s in Shift then
      Result := Result + Copy(GetEnumName(TypeInfo(TShiftStateEnum), Ord(s)), 3, 20) + ' ';
  Result := '[' + Trim(Result) + ']';
end;

function RS(const R: TRect): string;
begin
  Result := Format('%d,%d,%d,%d', [R.Left, R.Top, R.Right, R.Bottom]);
end;

function CS(C: TColor): string;
begin
  Result := IntToHex(ColorToRGB(C) and $FFFFFF, 6);
end;

function MsgName(Msg: Cardinal): string;
begin
  case Msg of
    LM_LBUTTONDOWN: Result := 'LM_LBUTTONDOWN';
    LM_LBUTTONUP: Result := 'LM_LBUTTONUP';
    LM_LBUTTONDBLCLK: Result := 'LM_LBUTTONDBLCLK';
    LM_LBUTTONTRIPLECLK: Result := 'LM_LBUTTONTRIPLECLK';
    LM_LBUTTONQUADCLK: Result := 'LM_LBUTTONQUADCLK';
    LM_RBUTTONDOWN: Result := 'LM_RBUTTONDOWN';
    LM_RBUTTONUP: Result := 'LM_RBUTTONUP';
    LM_MBUTTONDOWN: Result := 'LM_MBUTTONDOWN';
    LM_MBUTTONUP: Result := 'LM_MBUTTONUP';
    LM_RBUTTONDBLCLK: Result := 'LM_RBUTTONDBLCLK';
    LM_MBUTTONDBLCLK: Result := 'LM_MBUTTONDBLCLK';
    LM_XBUTTONDBLCLK: Result := 'LM_XBUTTONDBLCLK';
    LM_XBUTTONDOWN: Result := 'LM_XBUTTONDOWN';
    LM_XBUTTONUP: Result := 'LM_XBUTTONUP';
    LM_CONTEXTMENU: Result := 'LM_CONTEXTMENU';
    LM_MOUSEENTER: Result := 'LM_MOUSEENTER';
    LM_MOUSELEAVE: Result := 'LM_MOUSELEAVE';
    LM_MOUSEWHEEL: Result := 'LM_MOUSEWHEEL';
  else
    Result := '';
  end;
end;

procedure TLogPanel.WndProc(var M: TLMessage);
var
  S: string;
begin
  S := MsgName(M.Msg);
  if S <> '' then
  begin
    if ((M.Msg >= LM_LBUTTONDOWN) and (M.Msg <= LM_MBUTTONUP)) or
       (M.Msg = LM_XBUTTONDOWN) or (M.Msg = LM_XBUTTONUP) or (M.Msg = LM_XBUTTONDBLCLK) then
      S := S + ' keys=' + IntToHex(TLMMouse(M).Keys and $FFFF, 4);
    L('MSG ' + Name + ' ' + S);
  end;
  inherited WndProc(M);
end;

procedure TLogScrollBox.WMVScroll(var Message: TLMVScroll);
begin
  L(Format('SCROLLBOX LM_VSCROLL code=%d pos=%d', [Message.ScrollCode, Message.Pos]));
  inherited;
end;

constructor TMain.CreateNew(AOwner: TComponent; Num: Integer);
var
  i: Integer;
  big: TPanel;
  ts: TTabSheet;
  pm: TPopupMenu;
  mi: TMenuItem;
begin
  inherited CreateNew(AOwner, Num);
  Mode := ParamStr(1);
  Caption := 'msgmatrix';
  SetBounds(50, 50, 660, 440);
  if Mode = 'p10-startmin' then WindowState := wsMinimized;
  if Mode = 'p10-startmax' then WindowState := wsMaximized;
  OnContextPopup := @CtxPopup;
  Name := 'form';

  pn := TLogPanel.Create(Self); pn.Parent := Self; pn.Name := 'pn'; pn.SetBounds(20, 20, 120, 60);
  pn.ControlStyle := pn.ControlStyle + [csTripleClicks, csQuadClicks];
  pn.OnMouseDown := @PnDown; pn.OnMouseUp := @PnUp; pn.OnClick := @PnClick; pn.OnDblClick := @PnDbl;
  pn.OnMouseEnter := @PnEnter; pn.OnMouseLeave := @PnLeave;

  pparent := TLogPanel.Create(Self); pparent.Parent := Self; pparent.Name := 'pparent'; pparent.SetBounds(340, 20, 120, 100);
  pparent.OnContextPopup := @CtxPopup;
  pm := TPopupMenu.Create(Self); mi := TMenuItem.Create(Self); mi.Caption := 'x'; pm.Items.Add(mi);
  pchild := TLogPanel.Create(Self); pchild.Parent := pparent; pchild.Name := 'pchild'; pchild.SetBounds(20, 20, 80, 60);

  cb := TCheckBox.Create(Self); cb.Parent := Self; cb.Name := 'cb'; cb.SetBounds(160, 20, 150, 24); cb.OnChange := @CbChange;
  cb3 := TCheckBox.Create(Self); cb3.Parent := Self; cb3.Name := 'cb3'; cb3.SetBounds(160, 50, 150, 24);
  cb3.AllowGrayed := True; cb3.OnChange := @CbChange;

  cmb := TComboBox.Create(Self); cmb.Parent := Self; cmb.Name := 'cmb'; cmb.SetBounds(20, 100, 150, 28);
  cmb.Style := csDropDownList; cmb.Items.CommaText := 'one,two,three,four'; cmb.ItemIndex := 0;
  cmb.OnChange := @CmbEvent; cmb.OnSelect := @CmbSelect; cmb.OnDropDown := @CmbDropDown; cmb.OnCloseUp := @CmbCloseUp;
  cmbs := TComboBox.Create(Self); cmbs.Parent := Self; cmbs.Name := 'cmbs'; cmbs.SetBounds(180, 132, 140, 28); cmbs.Visible := Mode = 'probe';

  ed := TEdit.Create(Self); ed.Parent := Self; ed.Name := 'ed'; ed.SetBounds(180, 100, 140, 28); ed.OnKeyDown := @EdKeyDown; ed.OnKeyUp := @EdKeyUp; ed.OnUTF8KeyPress := @EdUtf8;

  lv := TListView.Create(Self); lv.Parent := Self; lv.Name := 'lv'; lv.SetBounds(20, 170, 300, 110);
  lv.ViewStyle := vsReport; lv.Checkboxes := True; lv.RowSelect := True;
  with lv.Columns.Add do begin Caption := 'c1'; Width := 140; end;
  with lv.Columns.Add do begin Caption := 'c2'; Width := 100; end;
  for i := 0 to 2 do
    with lv.Items.Add do begin Caption := 'item' + IntToStr(i); SubItems.Add('s' + IntToStr(i)); end;
  lv.OnSelectItem := @LvSel; lv.OnItemChecked := @LvChk;

  lb := TListBox.Create(Self); lb.Parent := Self; lb.Name := 'lb'; lb.SetBounds(340, 170, 120, 110);
  lb.Items.CommaText := 'r0,r1,r2'; lb.OnSelectionChange := @LbSel; lb.OnClick := @LbClick;
  lbs := TListBox.Create(Self); lbs.Parent := Self; lbs.Name := 'lbs'; lbs.SetBounds(470, 290, 150, 70);

  sb := TScrollBar.Create(Self); sb.Parent := Self; sb.Name := 'sb'; sb.Kind := sbHorizontal; sb.SetBounds(20, 290, 300, 18);
  sb.Max := 100; sb.PageSize := 10; sb.LargeChange := 10; sb.OnScroll := @SbScroll;

  sbox := TLogScrollBox.Create(Self); sbox.Parent := Self; sbox.Name := 'sbox'; sbox.SetBounds(20, 320, 200, 100);
  big := TPanel.Create(Self); big.Parent := sbox; big.SetBounds(0, 0, 150, 900); big.Caption := 'big';

  pc := TPageControl.Create(Self); pc.Parent := Self; pc.Name := 'pc'; pc.SetBounds(470, 20, 170, 100);
  for i := 0 to 2 do begin ts := pc.AddTabSheet; ts.Caption := 'P' + IntToStr(i); end;
  pc.ActivePageIndex := 0;

  memo := TMemo.Create(Self); memo.Parent := Self; memo.Name := 'memo'; memo.SetBounds(470, 130, 170, 60);
  bt := TButton.Create(Self); bt.Parent := Self; bt.Name := 'bt'; bt.SetBounds(470, 200, 100, 28); bt.Caption := 'bt';

  StartTimer := TTimer.Create(Self); StartTimer.Interval := 900; StartTimer.OnTimer := @OnStart; StartTimer.Enabled := True;
end;

procedure TMain.Settle(Ms: Integer);
var
  T: QWord;
begin
  T := GetTickCount64;
  repeat
    Application.ProcessMessages;
    Sleep(10);
  until GetTickCount64 - T >= QWord(Ms);
end;

procedure TMain.Xdo(const Args: array of string);
var
  Outp: string;
begin
  RunCommand('xdotool', Args, Outp, [poWaitOnExit]);
end;

procedure TMain.ClickAt(C: TControl; X, Y: Integer; const Btn: string; Rep: Integer);
var
  P: TPoint;
begin
  P := C.ClientToScreen(Point(X, Y));
  Xdo(['mousemove', IntToStr(P.X), IntToStr(P.Y)]); Settle(200);
  if Rep > 1 then
    Xdo(['click', '--repeat', IntToStr(Rep), '--delay', '70', Btn])
  else
    Xdo(['click', Btn]);
  Settle(450);
end;

procedure TMain.PnDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  L(Format('EVT pn MouseDown btn=%d shift=%s gks L=%s R=%s M=%s', [Ord(Button), SS(Shift),
    BoolToStr(GetKeyState(VK_LBUTTON) < 0, True), BoolToStr(GetKeyState(VK_RBUTTON) < 0, True),
    BoolToStr(GetKeyState(VK_MBUTTON) < 0, True)]));
end;

procedure TMain.PnUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  L(Format('EVT pn MouseUp btn=%d shift=%s', [Ord(Button), SS(Shift)]));
end;

procedure TMain.PnClick(Sender: TObject); begin L('EVT pn Click'); end;
procedure TMain.PnDbl(Sender: TObject); begin L('EVT pn DblClick'); end;
procedure TMain.PnEnter(Sender: TObject); begin L('EVT pn MouseEnter'); end;
procedure TMain.PnLeave(Sender: TObject); begin L('EVT pn MouseLeave'); end;

procedure TMain.CtxPopup(Sender: TObject; MousePos: TPoint; var Handled: Boolean);
begin
  L('EVT ' + TComponent(Sender).Name + ' ContextPopup');
end;

procedure TMain.CbChange(Sender: TObject);
begin
  Inc(NChange);
  L(Format('EVT %s Change state=%d', [TComponent(Sender).Name, Ord(TCheckBox(Sender).State)]));
end;

procedure TMain.CmbEvent(Sender: TObject);
begin
  Inc(NChange);
  L(Format('EVT cmb Change idx=%d', [cmb.ItemIndex]));
end;

procedure TMain.CmbSelect(Sender: TObject);
begin
  Inc(NSelect);
  L(Format('EVT cmb Select idx=%d', [cmb.ItemIndex]));
end;

procedure TMain.CmbDropDown(Sender: TObject); begin L('EVT cmb DropDown'); end;
procedure TMain.CmbCloseUp(Sender: TObject); begin L('EVT cmb CloseUp'); end;

procedure TMain.LvSel(Sender: TObject; Item: TListItem; Selected: Boolean);
begin
  L(Format('EVT lv SelectItem item=%d selected=%s', [Item.Index, BoolToStr(Selected, True)]));
end;

procedure TMain.LvChk(Sender: TObject; Item: TListItem);
begin
  L(Format('EVT lv ItemChecked item=%d checked=%s', [Item.Index, BoolToStr(Item.Checked, True)]));
end;

procedure TMain.LbSel(Sender: TObject; User: Boolean);
begin
  L(Format('EVT %s SelectionChange user=%s idx=%d', [TComponent(Sender).Name, BoolToStr(User, True), TListBox(Sender).ItemIndex]));
end;

procedure TMain.LbClick(Sender: TObject);
begin
  L(Format('EVT lb Click idx=%d', [lb.ItemIndex]));
end;

procedure TMain.EdKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  L(Format('EVT ed KeyDown key=%d shift=%s', [Key, SS(Shift)]));
end;

procedure TMain.EdKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  L(Format('EVT ed KeyUp key=%d shift=%s', [Key, SS(Shift)]));
end;

procedure TMain.EdUtf8(Sender: TObject; var UTF8Key: TUTF8Char);
begin
  L('EVT ed UTF8KeyPress len=' + IntToStr(Length(UTF8Key)));
end;

procedure TMain.Key(const K: string);
begin
  L('KEY ' + K);
  Xdo(['key', K]); Settle(350);
end;

procedure TMain.Geom(C: TControl);
var
  P: TPoint;
begin
  P := C.ClientToScreen(Point(0, 0));
  L(Format('GEOM %s screen=%d,%d minus-form-client=%d,%d', [C.Name, P.X, P.Y, P.X - ClientToScreen(Point(0, 0)).X, P.Y - ClientToScreen(Point(0, 0)).Y]));
end;

procedure TMain.SbScroll(Sender: TObject; ScrollCode: TScrollCode; var ScrollPos: Integer);
begin
  L(Format('EVT sb Scroll code=%s pos=%d', [GetEnumName(TypeInfo(TScrollCode), Ord(ScrollCode)), ScrollPos]));
end;

procedure TMain.OnStart(Sender: TObject);
begin
  StartTimer.Enabled := False;
  try
    if Mode = 'probe' then Probe
    else if Mode = 'probe2' then Probe2
    else if Mode = 'probe3' then Probe3
    else if Mode = 'input2' then Drive2
    else if Mode = 'input3' then Drive3
    else if Mode = 'keys' then Drive4
    else if Mode = 'keysru' then Drive5
    else if Mode = 'mouse' then Drive6
    else if Copy(Mode, 1, 2) = 'c-' then ProbeCanvas(Copy(Mode, 3, 20))
    else if Mode = 'p7' then ProbeP7
    else if Mode = 'p12a' then ProbeP12a
    else if Mode = 'p12b' then ProbeP12b
    else if Mode = 'p12c' then ProbeP12c
    else if Mode = 'p12d' then ProbeP12d
    else if Mode = 'p12e' then ProbeP12e
    else if Mode = 'p12f' then ProbeP12f
    else if Mode = 'p12h' then ProbeP12h
    else if Mode = 'p12hc' then ProbeP12hc
    else if Mode = 'p12i' then ProbeP12i
    else if Mode = 'p12it' then ProbeP12it
    else if Mode = 'p12iw' then ProbeP12iw
    else if Mode = 'p12j' then ProbeP12j
    else if Mode = 'p12jc' then ProbeP12jc
    else if Mode = 'p12k' then ProbeP12k
    else if Mode = 'g2' then ProbeG2
    else if Copy(Mode, 1, 3) = 'p8-' then ProbeP8(Copy(Mode, 4, 20))
    else if Copy(Mode, 1, 4) = 'p10-' then ProbeP10(Copy(Mode, 5, 20))
    else if Mode = 'eto' then
    begin
      with TBitmap.Create do
      begin
        SetSize(40, 40);
        Canvas.Brush.Color := clWhite; Canvas.FillRect(0, 0, 40, 40);
        L('ETO before');
        ExtTextOut(Canvas.Handle, 2, 2, ETO_OPAQUE, nil, 'abc', 3, nil);
        L('ETO survived nil rect with ETO_OPAQUE');
        Free;
      end;
    end
    else if Mode = 'shot' then
    begin
      lv.Items[1].Checked := True; lb.ItemIndex := 1;
      L('SHOT ready'); Settle(4000);
    end
    else Drive;
  except
    on E: Exception do L('EXCEPTION ' + E.ClassName + ': ' + E.Message);
  end;
  L('DONE');
  Application.Terminate;
end;

function RevFontCB(var ELogFont: TEnumLogFontEx; var Metric: TNewTextMetricEx; FontType: LongInt; Data: LParam): LongInt; stdcall;
begin
  TStrings(PtrUInt(Data)).Add(string(ELogFont.elfLogFont.lfFaceName) + '/' + string(ELogFont.elfStyle));
  Result := 1;
end;

type
  TBorderCC = class(TCustomControl)
  public
    property BorderStyle;
  end;

var
  P8Keys: array of string;
  P8KeyIdx: Integer = 0;
  P8ShotName: string = '';
  P12iLog: string = '';
  P12iHideTray: TTrayIcon = nil;
  P12iCloseDlg: TCommonDialog = nil;
  P12iCloseTimer: TTimer = nil;

var
  P8DrawLog: TStringList = nil;

procedure TMain.P8DrawItem(Control: TWinControl; Index: Integer; ARect: TRect; State: TOwnerDrawState);
var
  S: string;
  St: TOwnerDrawStateType;
begin
  S := '';
  for St := Low(TOwnerDrawStateType) to High(TOwnerDrawStateType) do
    if St in State then S := S + GetEnumName(TypeInfo(TOwnerDrawStateType), Ord(St)) + ' ';
  S := Format('%s[%d]: %s', [Control.Name, Index, Trim(S)]);
  if (P8DrawLog <> nil) and (P8DrawLog.IndexOf(S) < 0) then P8DrawLog.Add(S);
  if Control is TComboBox then
    TComboBox(Control).Canvas.TextOut(ARect.Left + 2, ARect.Top, 'c')
  else
  with TListBox(Control).Canvas do
  begin
    FillRect(ARect);
    TextOut(ARect.Left + 2, ARect.Top, TListBox(Control).Items[Index]);
  end;
end;

var
  P8TabLog: string = '';
  P12gLog: string = '';
  P12gDel: Boolean = False;

procedure TMain.P9FormDrop(Sender: TObject; const FileNames: array of string);
var
  i: Integer;
  S: string;
begin
  S := '';
  for i := 0 to High(FileNames) do S := S + ' [' + FileNames[i] + ']';
  L('P9 form OnDropFiles n=' + IntToStr(Length(FileNames)) + S);
end;

procedure TMain.P9AppDrop(Sender: TObject; const FileNames: array of string);
begin
  L('P9 application OnDropFiles n=' + IntToStr(Length(FileNames)));
end;

procedure TMain.P8TabChange(Sender: TObject);
begin
  P8TabLog := P8TabLog + Format(' chg(%d)', [TPageControl(Sender).PageIndex]);
end;

procedure TMain.P8TabChanging(Sender: TObject; var AllowChange: Boolean);
begin
  P8TabLog := P8TabLog + Format(' chging(%d)', [TPageControl(Sender).PageIndex]);
end;

procedure TMain.P12gColClick(Sender: TObject; Column: TListColumn);
begin
  P12gLog := P12gLog + Format('click(index=%d caption=%s) ', [Column.Index, Column.Caption]);
  if P12gDel then
  begin
    P12gDel := False;
    TListView(Sender).Columns.Delete(Column.Index);
    P12gLog := P12gLog + 'deleted ';
  end;
end;

procedure TMain.P8LVDrawItem(Sender: TCustomListView; AItem: TListItem; ARect: TRect; AState: TOwnerDrawState);
var
  S: string;
  St: TOwnerDrawStateType;
begin
  S := '';
  for St := Low(TOwnerDrawStateType) to High(TOwnerDrawStateType) do
    if St in AState then S := S + GetEnumName(TypeInfo(TOwnerDrawStateType), Ord(St)) + ' ';
  S := Format('lv[%d]: %s', [AItem.Index, Trim(S)]);
  if (P8DrawLog <> nil) and (P8DrawLog.IndexOf(S) < 0) then P8DrawLog.Add(S);
  Sender.Canvas.TextOut(ARect.Left + 2, ARect.Top, 'c');
end;

procedure TMain.P8Tick(Sender: TObject);
var
  O: string;
begin
  if P8KeyIdx > High(P8Keys) then
  begin
    TTimer(Sender).Enabled := False;
    Exit;
  end;
  if P8Keys[P8KeyIdx] = 'shot' then
    RunCommand('import', ['-window', 'root', ExtractFilePath(ParamStr(0)) + 'out/' + P8ShotName], O)
  else if Copy(P8Keys[P8KeyIdx], 1, 6) = 'click:' then
    Xdo(['mousemove', Copy(P8Keys[P8KeyIdx], 7, Pos(',', P8Keys[P8KeyIdx]) - 7), Copy(P8Keys[P8KeyIdx], Pos(',', P8Keys[P8KeyIdx]) + 1, 9), 'click', '1'])
  else
    Xdo(['key', P8Keys[P8KeyIdx]]);
  Inc(P8KeyIdx);
end;

procedure TMain.ProbeP8(const What: string);
var
  QBt: array[0..3] of TButton;
  QCk: array[0..3] of TCheckBox;
  QEd: array[0..3] of TEdit;
  QLb: array[0..3] of TListBox;
  QTm: TTimer;
  QCD: TColorDialog;
  QOD: TOpenDialog;
  QSD: TSaveDialog;
  Fs: TFontStyles;
  Ok: Boolean;
  QTray: TTrayIcon;
  QF2: TForm;
  QPC2: TPageControl;
  QHost: TPanel;
  QSh: array[0..5] of TTabSheet;
  QPn: TPanel;
  QT: string;
  QCb: TComboBox;
  QPM: TPopupMenu;
  QMI: TMenuItem;
  QPr: TProcess;
  QSL: TStringList;
  QLV: TListView;
  QIL: TImageList;
  P8ShotNo: Integer = 0;
  P8IL2: TImageList;
  P8Intf: TLazIntfImage; P8i, P8j: Integer; P8Btn: TBitBtn; P8Img: TImage; P8Mn: TMainMenu; P8Mi: TMenuItem;
  QBm: TBitmap;
  QIt: TListItem;
  QOL: TListBox;
  R1: TRect;
  Img: TFPMemoryImage;
  Bg: TColor;
  QSB1, QSB2: TScrollBox;
  QCC1, QCC2: TBorderCC;
  QST: array[0..7] of TStaticText;
  QGB: array[0..8] of TGroupBox;
  QPC: TPageControl;
  QP2: TPageControl;
  QT2: TTabSheet;
  QA2: TPanel;
  QR2: TPanel;
  QS2: string;
  QTS: TTabSheet;
  QMmA, QMmB: TMemo;
  i: Integer;
  S: string;

  procedure Shot;
  var
    O, F: string;
  begin
    Settle(350);
    Inc(P8ShotNo);
    FreeAndNil(Img);
    F := ExtractFilePath(ParamStr(0)) + 'out/p8shot_' + IntToStr(GetProcessID) + '.png';
    RunCommand('import', ['-window', 'root', F], O);
    Img := TFPMemoryImage.Create(0, 0);
    Img.LoadFromFile(F);
    if GetEnvironmentVariable('P8KEEP') <> '' then
      RenameFile(F, ExtractFilePath(ParamStr(0)) + 'out/' + GetEnvironmentVariable('P8KEEP') + '_' + IntToStr(P8ShotNo) + '.png')
    else
      DeleteFile(F);
    with ClientToScreen(Point(3, ClientHeight - 4)) do
      Bg := FPColorToTColor(Img.Colors[X, Y]);
  end;

  function Org(C: TControl): TPoint;
  begin
    Result := C.Parent.ClientToScreen(Point(C.Left, C.Top));
  end;

  function NonBg(C: TControl; X1, Y1, X2, Y2: Integer): Integer;
  var
    P: TPoint;
    x, y: Integer;
  begin
    Result := 0;
    P := Org(C);
    for y := Y1 to Y2 - 1 do
      for x := X1 to X2 - 1 do
        if (P.X + x >= 0) and (P.Y + y >= 0) and (P.X + x < Img.Width) and (P.Y + y < Img.Height) then
          if FPColorToTColor(Img.Colors[P.X + x, P.Y + y]) <> Bg then Inc(Result);
  end;

  function InkBox(C: TControl; X1, Y1, X2, Y2: Integer): string;
  var
    P: TPoint;
    x, y, n, ax, bx: Integer;
    Ref: TColor;
  begin
    P := Org(C);
    n := 0; ax := MaxInt; bx := -1;
    Ref := FPColorToTColor(Img.Colors[P.X + X1, P.Y + Y1]);
    for y := Y1 to Y2 - 1 do
      for x := X1 to X2 - 1 do
        if FPColorToTColor(Img.Colors[P.X + x, P.Y + y]) <> Ref then
        begin
          Inc(n);
          if x < ax then ax := x;
          if x > bx then bx := x;
        end;
    if n = 0 then Result := 'ink=0'
    else Result := Format('ink=%d w=%d', [n, bx - ax + 1]);
  end;

  function Dark(C: TControl): Integer;
  var
    P: TPoint;
    x, y: Integer;
    FC: TFPColor;
  begin
    Result := 0;
    P := Org(C);
    for y := 4 to C.Height - 5 do
      for x := 4 to C.Width - 5 do
      begin
        FC := Img.Colors[P.X + x, P.Y + y];
        if (FC.red shr 8) + (FC.green shr 8) + (FC.blue shr 8) < 555 then Inc(Result);
      end;
  end;

  function Lines(C: TControl): string;
  var
    P: TPoint;
    x, y, n, ax, bx, la, lb: Integer;
    FC: TFPColor;
    InLine: Boolean;
  begin
    Result := '';
    P := Org(C);
    InLine := False; la := MaxInt; lb := -1;
    for y := 1 to C.Height - 2 do
    begin
      n := 0; ax := MaxInt; bx := -1;
      for x := 1 to C.Width - 2 do
      begin
        FC := Img.Colors[P.X + x, P.Y + y];
        if (FC.red shr 8) + (FC.green shr 8) + (FC.blue shr 8) < 300 then
        begin
          Inc(n);
          if x < ax then ax := x;
          if x > bx then bx := x;
        end;
      end;
      if n > 0 then
      begin
        InLine := True;
        if ax < la then la := ax;
        if bx > lb then lb := bx;
      end
      else if InLine then
      begin
        Result := Result + Format(' y%d:%d..%d', [y, la, lb]);
        InLine := False; la := MaxInt; lb := -1;
      end;
    end;
  end;

  { a click on the header row of QLV: screen coordinates from the bounds of
    the control (its client origin is below the header on some widgetsets) }
  procedure HdrClick(X: Integer);
  var
    P: TPoint;
  begin
    P := Org(QLV);
    Xdo(['mousemove', IntToStr(P.X + X), IntToStr(P.Y + 12)]);
    Settle(150);
    Xdo(['click', '1']);
    Settle(150);
  end;

  function ColBox(C: TControl; Col: TColor): string;
  var
    P: TPoint;
    x, y, n, ax, bx, ay, by: Integer;
  begin
    P := Org(C); n := 0; ax := MaxInt; bx := -1; ay := MaxInt; by := -1;
    for y := 0 to C.Height - 1 do
      for x := 0 to C.Width - 1 do
        if FPColorToTColor(Img.Colors[P.X + x, P.Y + y]) = Col then
        begin
          Inc(n);
          if x < ax then ax := x; if x > bx then bx := x;
          if y < ay then ay := y; if y > by then by := y;
        end;
    if n = 0 then Result := 'n=0'
    else Result := Format('n=%d x=%d..%d y=%d..%d', [n, ax, bx, ay, by]);
  end;

  function CountCol(C: TControl; Col: TColor): Integer;
  var
    P: TPoint;
    x, y: Integer;
  begin
    Result := 0;
    P := Org(C);
    for y := 0 to C.Height - 1 do
      for x := 0 to C.Width - 1 do
        if FPColorToTColor(Img.Colors[P.X + x, P.Y + y]) = Col then Inc(Result);
  end;

  function RS(const R: TRect): string;
  begin
    Result := Format('(%d,%d,%d,%d)', [R.Left, R.Top, R.Right, R.Bottom]);
  end;

  procedure TabDump(const Tag: string);
  var
    P: TPoint;
    k: Integer;
    W, A: string;
    FC: TFPColor;
  begin
    Settle(300);
    Shot;
    P := Org(QPC);
    FC := Img.Colors[P.X + QPC.Width div 2, P.Y + QPC.Height div 2 + 15];
    W := '';
    for k := 0 to 4 do
      with QPC.TabRect(k) do W := W + IntToStr(Right - Left) + ' ';
    if QPC.ActivePage <> nil then A := QPC.ActivePage.Caption else A := 'nil';
    L(Format('P8 tabs %s: pi=%d active=%s shown-colour=%.2x%.2x%.2x tabwidths=[%s] events=[%s]',
      [Tag, QPC.PageIndex, A, FC.red shr 8, FC.green shr 8, FC.blue shr 8, Trim(W), Trim(P8TabLog)]));
    P8TabLog := '';
  end;

  function Edge(C: TControl): string;
  var
    SaveBg: TColor;
  begin
    Result := Format('top=%d/%d left=%d/%d inner=%d', [NonBg(C, 3, 0, C.Width - 3, 1), C.Width - 6, NonBg(C, 0, 3, 1, C.Height - 3), C.Height - 6,
      NonBg(C, 4, 4, C.Width - 4, C.Height - 4)]);
    SaveBg := Bg;
    with Org(C) do Bg := FPColorToTColor(Img.Colors[X + C.Width div 2, Y + C.Height div 2]);
    Result := Result + Format(' top-vs-centre=%d/%d', [NonBg(C, 3, 0, C.Width - 3, 1), C.Width - 6]);
    Bg := SaveBg;
  end;

begin
  Img := nil;
  Color := clBtnFace;
  for i := ControlCount - 1 downto 0 do Controls[i].Visible := False;
  Settle(200);
  if What = 'border' then
  begin
    QSB1 := TScrollBox.Create(Self); QSB1.SetBounds(10, 10, 100, 60); QSB1.Parent := Self;
    QSB2 := TScrollBox.Create(Self); QSB2.BorderStyle := bsNone; QSB2.SetBounds(120, 10, 100, 60); QSB2.Parent := Self;
    QCC1 := TBorderCC.Create(Self); QCC1.BorderStyle := bsSingle; QCC1.SetBounds(230, 10, 100, 60); QCC1.Parent := Self;
    QCC2 := TBorderCC.Create(Self); QCC2.SetBounds(340, 10, 100, 60); QCC2.Parent := Self;
    for i := 0 to 2 do
    begin
      QST[i] := TStaticText.Create(Self); QST[i].AutoSize := False; QST[i].BorderStyle := TStaticBorderStyle(i); QST[i].Caption := '';
      QST[i].SetBounds(10 + i * 110, 90, 100, 40); QST[i].Parent := Self;
    end;
    QMmA := TMemo.Create(Self); QMmA.SetBounds(10, 150, 100, 60); QMmA.Parent := Self;
    QMmB := TMemo.Create(Self); QMmB.BorderStyle := bsNone; QMmB.SetBounds(120, 150, 100, 60); QMmB.Parent := Self;
    Shot;
    L('P8 scrollbox bsSingle at create: ' + Edge(QSB1));
    L('P8 scrollbox bsNone at create: ' + Edge(QSB2));
    L('P8 customcontrol bsSingle at create: ' + Edge(QCC1));
    L('P8 customcontrol bsNone(default) at create: ' + Edge(QCC2));
    L('P8 statictext sbsNone at create: ' + Edge(QST[0]));
    L('P8 statictext sbsSingle at create: ' + Edge(QST[1]));
    L('P8 statictext sbsSunken at create: ' + Edge(QST[2]));
    L('P8 memo bsSingle at create: ' + Edge(QMmA));
    L('P8 memo bsNone at create: ' + Edge(QMmB));
    QSB1.BorderStyle := bsNone; QSB2.BorderStyle := bsSingle; QCC1.BorderStyle := bsNone; QCC2.BorderStyle := bsSingle;
    QST[0].BorderStyle := sbsSingle; QST[1].BorderStyle := sbsNone; QMmA.BorderStyle := bsNone; QMmB.BorderStyle := bsSingle;
    Shot;
    L('P8 scrollbox runtime single-to-none: ' + Edge(QSB1));
    L('P8 scrollbox runtime none-to-single: ' + Edge(QSB2));
    L('P8 customcontrol runtime single-to-none: ' + Edge(QCC1));
    L('P8 customcontrol runtime none-to-single: ' + Edge(QCC2));
    L('P8 statictext runtime none-to-single: ' + Edge(QST[0]));
    L('P8 statictext runtime single-to-none: ' + Edge(QST[1]));
    L('P8 memo runtime single-to-none: ' + Edge(QMmA));
    L('P8 memo runtime none-to-single: ' + Edge(QMmB));
    L(Format('P8 clientsize scrollbox single=%dx%d none=%dx%d', [QSB2.ClientWidth, QSB2.ClientHeight, QSB1.ClientWidth, QSB1.ClientHeight]));
  end
  else if What = 'font' then
  begin
    for i := 0 to 3 do
    begin
      Fs := [];
      if i in [1, 3] then Include(Fs, fsUnderline);
      if i in [2, 3] then Include(Fs, fsStrikeOut);
      QBt[i] := TButton.Create(Self); QBt[i].SetBounds(10 + i * 130, 10, 120, 30); QBt[i].Caption := 'mxmxm'; QBt[i].Font.Style := Fs; QBt[i].Parent := Self;
      QCk[i] := TCheckBox.Create(Self); QCk[i].SetBounds(10 + i * 130, 50, 120, 24); QCk[i].Caption := 'mxmxm'; QCk[i].Font.Style := Fs; QCk[i].Parent := Self;
      QST[i] := TStaticText.Create(Self); QST[i].AutoSize := False; QST[i].SetBounds(10 + i * 130, 84, 120, 22); QST[i].Caption := 'mxmxm'; QST[i].Font.Style := Fs; QST[i].Parent := Self;
      QEd[i] := TEdit.Create(Self); QEd[i].SetBounds(10 + i * 130, 116, 120, 28); QEd[i].Text := 'mxmxm'; QEd[i].Font.Style := Fs; QEd[i].Parent := Self;
      QLb[i] := TListBox.Create(Self); QLb[i].SetBounds(10 + i * 130, 154, 120, 40); QLb[i].Items.Add('mxmxm'); QLb[i].Font.Style := Fs; QLb[i].Parent := Self;
      QGB[i] := TGroupBox.Create(Self); QGB[i].SetBounds(10 + i * 130, 204, 120, 40); QGB[i].Caption := 'mxmxm'; QGB[i].Font.Style := Fs; QGB[i].Parent := Self;
    end;
    QMmA := TMemo.Create(Self); QMmA.SetBounds(10, 254, 120, 40); QMmA.Lines.Text := 'mxmxm'; QMmA.Parent := Self;
    QMmB := TMemo.Create(Self); QMmB.SetBounds(140, 254, 120, 40); QMmB.Lines.Text := 'mxmxm'; QMmB.Font.Style := [fsUnderline]; QMmB.Parent := Self;
    ActiveControl := QMmA;
    Shot;
    L(Format('P8 font dark pixels [plain underline strikeout both]: button %d %d %d %d', [Dark(QBt[0]), Dark(QBt[1]), Dark(QBt[2]), Dark(QBt[3])]));
    L(Format('P8 font: checkbox %d %d %d %d', [Dark(QCk[0]), Dark(QCk[1]), Dark(QCk[2]), Dark(QCk[3])]));
    L(Format('P8 font: statictext %d %d %d %d', [Dark(QST[0]), Dark(QST[1]), Dark(QST[2]), Dark(QST[3])]));
    L(Format('P8 font: edit %d %d %d %d', [Dark(QEd[0]), Dark(QEd[1]), Dark(QEd[2]), Dark(QEd[3])]));
    L(Format('P8 font: listbox %d %d %d %d', [Dark(QLb[0]), Dark(QLb[1]), Dark(QLb[2]), Dark(QLb[3])]));
    L(Format('P8 font: groupbox %d %d %d %d', [Dark(QGB[0]), Dark(QGB[1]), Dark(QGB[2]), Dark(QGB[3])]));
    L(Format('P8 font: memo plain %d underline %d', [Dark(QMmA), Dark(QMmB)]));
    QBt[1].Font.Style := []; QBt[0].Font.Style := [fsUnderline]; QST[1].Font.Style := []; QST[0].Font.Style := [fsStrikeOut];
    QBt[2].Font.Color := clRed; QBt[3].Font.Style := [fsBold, fsUnderline];
    Shot;
    L(Format('P8 font runtime: button underline-to-plain %d plain-to-underline %d; statictext underline-to-plain %d plain-to-strikeout %d; strikeout+colour %d; bold+underline %d',
      [Dark(QBt[1]), Dark(QBt[0]), Dark(QST[1]), Dark(QST[0]), Dark(QBt[2]), Dark(QBt[3])]));
  end
  else if What = 'lv' then
  begin
    QIL := TImageList.Create(Self); QIL.Width := 16; QIL.Height := 16;
    QBm := TBitmap.Create; QBm.SetSize(16, 16);
    QBm.Canvas.Brush.Color := clYellow; QBm.Canvas.FillRect(0, 0, 16, 16); QIL.Add(QBm, nil);
    QBm.Canvas.Brush.Color := clAqua; QBm.Canvas.FillRect(0, 0, 16, 16); QIL.Add(QBm, nil);
    QBm.Free;
    QLV := TListView.Create(Self); QLV.SetBounds(10, 10, 300, 160); QLV.ViewStyle := vsReport; QLV.SmallImages := QIL;
    QLV.Columns.Add.Caption := ''; QLV.Columns[0].Width := 150; QLV.Columns.Add.Caption := ''; QLV.Columns[1].Width := 100;
    QLV.Parent := Self;
    QIt := QLV.Items.Add; QIt.Caption := 'mmmmmm'; QIt.ImageIndex := 0;
    QIt := QLV.Items.Add; QIt.Caption := 'm'; QIt.ImageIndex := 0;
    QIt := QLV.Items.Add; QIt.Caption := 'mmm'; QIt.ImageIndex := 0;
    ActiveControl := nil;
    Shot;
    L('P8 lv initial (6,1,3):' + Lines(QLV) + Format(' yellow=%d aqua=%d', [CountCol(QLV, clYellow), CountCol(QLV, clAqua)]));
    R1 := QLV.Items[0].DisplayRect(drBounds); S := 'bounds=' + RS(R1);
    R1 := QLV.Items[0].DisplayRect(drIcon); S := S + ' icon=' + RS(R1);
    R1 := QLV.Items[0].DisplayRect(drLabel); S := S + ' label=' + RS(R1);
    R1 := QLV.Items[0].DisplayRect(drSelectBounds); S := S + ' select=' + RS(R1);
    L('P8 lv DisplayRect item0: ' + S);
    R1 := QLV.Items[1].DisplayRect(drBounds); S := 'bounds=' + RS(R1);
    R1 := QLV.Items[1].DisplayRect(drIcon); S := S + ' icon=' + RS(R1);
    R1 := QLV.Items[1].DisplayRect(drLabel); S := S + ' label=' + RS(R1);
    L('P8 lv DisplayRect item1: ' + S);
    QLV.Items[1].ImageIndex := 1;
    Shot;
    L(Format('P8 lv after Items[1].ImageIndex:=1: yellow=%d aqua=%d', [CountCol(QLV, clYellow), CountCol(QLV, clAqua)]));
    QLV.Items[2].Caption := 'mmmmmmmmm';
    Shot;
    L('P8 lv after Items[2].Caption 9 chars:' + Lines(QLV));
    QLV.SortColumn := 0; QLV.SortType := stText;
    Shot;
    L('P8 lv after SortType:=stText (expect 1,6,9):' + Lines(QLV) + ' items=' + QLV.Items[0].Caption + ',' + QLV.Items[1].Caption + ',' + QLV.Items[2].Caption + Format(' yellow=%d aqua=%d', [CountCol(QLV, clYellow), CountCol(QLV, clAqua)]));
    QLV.SortDirection := sdDescending;
    Shot;
    L('P8 lv after SortDirection:=sdDescending (expect 9,6,1):' + Lines(QLV) + ' items=' + QLV.Items[0].Caption + ',' + QLV.Items[1].Caption + ',' + QLV.Items[2].Caption);
    QLV.Checkboxes := True;
    Shot;
    L('P8 lv after Checkboxes:=True:' + Lines(QLV));
    QLV.Items[0].Checked := True;
    Shot;
    L('P8 lv after Items[0].Checked:' + Lines(QLV) + ' checked=' + BoolToStr(QLV.Items[0].Checked, True));
    QLV.Checkboxes := False;
    Shot;
    L('P8 lv after Checkboxes:=False:' + Lines(QLV));
  end
  else if What = 'g' then
  begin
    { P12-g: sub item images, vsList, icon text wrapping, tab images and tab size }
    QIL := TImageList.Create(Self); QIL.Width := 16; QIL.Height := 16;
    QBm := TBitmap.Create; QBm.SetSize(16, 16);
    QBm.Canvas.Brush.Color := clRed; QBm.Canvas.FillRect(0, 0, 16, 16); QIL.Add(QBm, nil);
    QBm.Canvas.Brush.Color := clLime; QBm.Canvas.FillRect(0, 0, 16, 16); QIL.Add(QBm, nil);
    QBm.Free;
    QLV := TListView.Create(Self); QLV.SetBounds(10, 10, 400, 100); QLV.ViewStyle := vsReport; QLV.SmallImages := QIL;
    for i := 0 to 2 do begin QLV.Columns.Add.Caption := ''; QLV.Columns[i].Width := 100; end;
    QLV.Parent := Self;
    QIt := QLV.Items.Add; QIt.Caption := 'm'; QIt.ImageIndex := 0; QIt.SubItems.Add('m'); QIt.SubItems.Add('m');
    ActiveControl := nil;
    Shot;
    L('P12G 34 report, item image red, no sub item image: red ' + ColBox(QLV, clRed) + ' ; lime ' + ColBox(QLV, clLime));
    QIt.SubItemImages[1] := 1;
    Shot;
    L('P12G 34 SubItemImages[1]:=lime (third column, x 200..): red ' + ColBox(QLV, clRed) + ' ; lime ' + ColBox(QLV, clLime));
    QIt.SubItemImages[0] := 0;
    Shot;
    L('P12G 34 SubItemImages[0]:=red (second column, x 100..): red ' + ColBox(QLV, clRed) + ' ; lime ' + ColBox(QLV, clLime));
    QIt.SubItemImages[1] := -1;
    Shot;
    L('P12G 34 SubItemImages[1]:=-1: red ' + ColBox(QLV, clRed) + ' ; lime ' + ColBox(QLV, clLime));
    QIt := QLV.Items.Add; QIt.Caption := 'm'; QIt.ImageIndex := -1; QIt.SubItems.Add('m'); QIt.SubItems.Add('m'); QIt.SubItemImages[1] := 1;
    Shot;
    L('P12G 34 second row, only sub item 1 has an image: red ' + ColBox(QLV, clRed) + ' ; lime ' + ColBox(QLV, clLime));
    QLV.Free;

    QLV := TListView.Create(Self); QLV.SetBounds(10, 10, 400, 120); QLV.ViewStyle := vsList;
    QLV.Parent := Self;
    for i := 0 to 2 do begin QIt := QLV.Items.Add; QIt.Caption := 'mmm'; QIt.SubItems.Add('wwwww'); end;
    ActiveControl := nil;
    Shot;
    L('P12G 38 vsList, no columns, 3 items with a sub item:' + Lines(QLV));
    QLV.Columns.Add.Caption := 'HHH'; QLV.Columns[0].Width := 150;
    QLV.Columns.Add.Caption := 'HHHHH'; QLV.Columns[1].Width := 150;
    Shot;
    L('P12G 38 vsList, 2 columns added (ShowColumnHeaders=' + BoolToStr(QLV.ShowColumnHeaders, True) + '):' + Lines(QLV));
    QLV.ViewStyle := vsReport;
    Shot;
    L('P12G 38 the same as vsReport:' + Lines(QLV));
    QLV.ViewStyle := vsList;
    Shot;
    L('P12G 38 back to vsList:' + Lines(QLV));
    for i := 3 to 11 do begin QIt := QLV.Items.Add; QIt.Caption := 'mmm'; end;
    Shot;
    L('P12G 38 vsList, 12 items in a 120 high view:' + Lines(QLV));
    QLV.Free;

    { columns deleted and inserted in front: which text does a column show.
      Caption 'mmm' is wide, sub items 'iii' and 'lll' are narrow. }
    QLV := TListView.Create(Self); QLV.SetBounds(10, 10, 400, 120); QLV.ViewStyle := vsReport; QLV.SmallImages := QIL;
    for i := 0 to 2 do begin QLV.Columns.Add.Caption := ''; QLV.Columns[i].Width := 100; end;
    QLV.Parent := Self;
    QIt := QLV.Items.Add; QIt.Caption := 'mmm'; QIt.ImageIndex := 0; QIt.SubItems.Add('iii'); QIt.SubItems.Add('lll'); QIt.SubItemImages[1] := 1;
    ActiveControl := nil;
    Shot;
    L('P12G col report, 3 columns:' + Lines(QLV) + ' red ' + ColBox(QLV, clRed) + ' lime ' + ColBox(QLV, clLime));
    QLV.Columns.Delete(0);
    Shot;
    L('P12G col Columns.Delete(0):' + Lines(QLV) + ' red ' + ColBox(QLV, clRed) + ' lime ' + ColBox(QLV, clLime));
    with TListColumn(QLV.Columns.Insert(0)) do begin Caption := ''; Width := 60; end;
    Shot;
    L('P12G col Columns.Insert(0), width 60:' + Lines(QLV) + ' red ' + ColBox(QLV, clRed) + ' lime ' + ColBox(QLV, clLime));
    QLV.Free;
    QLV := TListView.Create(Self); QLV.SetBounds(10, 10, 400, 120); QLV.ViewStyle := vsList;
    for i := 0 to 1 do begin QLV.Columns.Add.Caption := 'HHH'; QLV.Columns[i].Width := 150; end;
    QLV.Columns[0].Visible := False;
    QLV.Parent := Self;
    QIt := QLV.Items.Add; QIt.Caption := 'mmm'; QIt.SubItems.Add('iii');
    ActiveControl := nil;
    Shot;
    L('P12G col vsList, first column not Visible:' + Lines(QLV) + ' item0 ' + RS(QIt.DisplayRect(drBounds)));
    QLV.Columns.Delete(0);
    Shot;
    L('P12G col vsList, Columns.Delete(0):' + Lines(QLV) + ' item0 ' + RS(QIt.DisplayRect(drBounds)));
    QLV.Columns.Delete(0);
    Shot;
    L('P12G col vsList, no column left:' + Lines(QLV) + ' item0 ' + RS(QIt.DisplayRect(drBounds)));
    QLV.Free;
    QLV := TListView.Create(Self); QLV.SetBounds(10, 10, 400, 120); QLV.ViewStyle := vsReport;
    for i := 0 to 1 do begin QLV.Columns.Add.Caption := 'HHH'; QLV.Columns[i].Width := 150; end;
    QLV.Parent := Self;
    QIt := QLV.Items.Add; QIt.Caption := 'mmm'; QIt.SubItems.Add('iii');
    for i := 1 to 9 do QLV.Items.Add.Caption := 'mmm';
    ActiveControl := nil;
    Shot;
    L('P12G hdr report, 10 items, header shown:' + Lines(QLV));
    QLV.ShowColumnHeaders := False;
    Shot;
    L('P12G hdr ShowColumnHeaders:=False:' + Lines(QLV));
    QLV.ShowColumnHeaders := True;
    Shot;
    L('P12G hdr ShowColumnHeaders:=True:' + Lines(QLV));
    QLV.Free;
    { the column a header click reports, after columns in front were deleted }
    QLV := TListView.Create(Self); QLV.SetBounds(10, 10, 400, 120); QLV.ViewStyle := vsReport; QLV.OnColumnClick := @P12gColClick;
    for i := 0 to 2 do begin QLV.Columns.Add.Caption := Chr(Ord('A') + i); QLV.Columns[i].Width := 100; end;
    QLV.Parent := Self;
    QIt := QLV.Items.Add; QIt.Caption := 'mmm'; QIt.SubItems.Add('iii'); QIt.SubItems.Add('lll');
    for i := 1 to 3 do begin QIt := QLV.Items.Add; QIt.Caption := 'm' + IntToStr(i); QIt.SubItems.Add('i'); QIt.SubItems.Add('l'); end;
    ActiveControl := nil;
    Settle(300);
    P12gLog := ''; HdrClick(50); Settle(300);
    S := 'x=50: ' + P12gLog;
    P12gLog := ''; HdrClick(250); Settle(300);
    S := S + '; x=250: ' + P12gLog;
    P12gLog := ''; HdrClick(350); Settle(300);
    S := S + '; x=350: ' + P12gLog;
    L('P12G click 3 columns A B C: ' + S);
    P12gLog := '';
    try
      QLV.Columns.Delete(2);
      Settle(300);
      L('P12G click deleted the last column (the one clicked last): events during the deletion=[' + Trim(P12gLog) + '] columns=' + IntToStr(QLV.Columns.Count));
    except
      on E: Exception do L('P12G click deleting the last column raised ' + E.ClassName + ': ' + E.Message);
    end;
    P12gLog := ''; HdrClick(50); Settle(300);
    P12gLog := '';
    try
      QLV.Columns.Delete(0);
      Settle(300);
      L('P12G click deleted column A after a click on it: events during the deletion=[' + Trim(P12gLog) + '] columns=' + IntToStr(QLV.Columns.Count));
    except
      on E: Exception do L('P12G click deleting column A raised ' + E.ClassName + ': ' + E.Message);
    end;
    P12gLog := ''; HdrClick(50); Settle(300);
    L('P12G click the column left (B) at x=50: ' + P12gLog);
    P12gLog := ''; HdrClick(50); Settle(300); HdrClick(50); Settle(300); HdrClick(50); Settle(300); HdrClick(50); Settle(300);
    L('P12G click four more clicks on the same header: ' + P12gLog);
    P12gLog := '';
    QLV.Columns[0].SortIndicator := siDescending; Settle(300);
    QLV.Columns[0].SortIndicator := siNone; Settle(300);
    QLV.Columns[0].SortIndicator := siAscending; Settle(300);
    L('P12G click SortIndicator set by code three times: events=[' + Trim(P12gLog) + ']');
    QLV.AutoSortIndicator := True; QLV.SortType := stText; QLV.AutoSort := True;
    P12gLog := ''; HdrClick(50); Settle(300); HdrClick(50); Settle(300); HdrClick(50); Settle(300);
    L('P12G click AutoSort and AutoSortIndicator, three clicks: ' + P12gLog + ' first item=' + QLV.Items[0].Caption + ' indicator=' + IntToStr(Ord(QLV.Columns[0].SortIndicator)));
    { the handler deletes the column that was clicked }
    QLV.AutoSort := False; QLV.AutoSortIndicator := False;
    QLV.Columns.Add.Caption := 'X'; QLV.Columns[1].Width := 100;
    Settle(300);
    P12gLog := ''; P12gDel := True;
    try
      HdrClick(150); Settle(400);
      L('P12G click the handler deletes the clicked column: ' + P12gLog + ' columns=' + IntToStr(QLV.Columns.Count));
    except
      on E: Exception do L('P12G click deleting in the handler raised ' + E.ClassName + ': ' + E.Message);
    end;
    P12gDel := False;
    P12gLog := ''; HdrClick(50); Settle(300);
    L('P12G click afterwards at x=50: ' + P12gLog);
    QLV.Free;

    QLV := TListView.Create(Self); QLV.SetBounds(10, 10, 400, 160); QLV.ViewStyle := vsIcon;
    QLV.Parent := Self;
    QIt := QLV.Items.Add; QIt.Caption := 'mmmm mmmm mmmm mmmm mmmm mmmm';
    ActiveControl := nil;
    Shot;
    L('P12G 36 vsIcon, long caption, WrapText=' + BoolToStr(QLV.IconOptions.WrapText, True) + ':' + Lines(QLV));
    QLV.IconOptions.WrapText := not QLV.IconOptions.WrapText;
    Shot;
    L('P12G 36 vsIcon, long caption, WrapText=' + BoolToStr(QLV.IconOptions.WrapText, True) + ':' + Lines(QLV));
    QLV.IconOptions.WrapText := True;
    QIt.Caption := 'mm';
    for i := 1 to 3 do QLV.Items.Add.Caption := 'mm';
    Shot;
    L('P12G 36 vsIcon, 4 short captions:' + Lines(QLV) + ' item0 ' + RS(QLV.Items[0].DisplayRect(drBounds)));
    QLV.Items[1].Caption := 'Item 000';
    Shot;
    L('P12G 36 vsIcon, caption "Item 000" in item 1, WrapText=True:' + Lines(QLV) + ' item0 ' + RS(QLV.Items[0].DisplayRect(drBounds)) + ' item1 ' + RS(QLV.Items[1].DisplayRect(drBounds)));
    QLV.IconOptions.WrapText := False;
    Shot;
    L('P12G 36 the same, WrapText=False:' + Lines(QLV) + ' item0 ' + RS(QLV.Items[0].DisplayRect(drBounds)) + ' item1 ' + RS(QLV.Items[1].DisplayRect(drBounds)));
    QLV.IconOptions.WrapText := True;
    QLV.Free;

    P8IL2 := TImageList.Create(Self); P8IL2.Width := 32; P8IL2.Height := 32;
    QBm := TBitmap.Create; QBm.SetSize(32, 32);
    QBm.Canvas.Brush.Color := clRed; QBm.Canvas.FillRect(0, 0, 32, 32); P8IL2.Add(QBm, nil);
    QBm.Free;
    QLV := TListView.Create(Self); QLV.SetBounds(10, 10, 400, 160); QLV.ViewStyle := vsIcon; QLV.LargeImages := P8IL2;
    QLV.Parent := Self;
    QIt := QLV.Items.Add; QIt.Caption := 'mm'; QIt.ImageIndex := 0;
    ActiveControl := nil;
    Shot;
    L('P12G size vsIcon, 32 px LargeImages: red ' + ColBox(QLV, clRed));
    QLV.Free;
    QLV := TListView.Create(Self); QLV.SetBounds(10, 10, 400, 160); QLV.ViewStyle := vsReport; QLV.SmallImages := P8IL2;
    QLV.Columns.Add.Width := 200;
    QLV.Parent := Self;
    QIt := QLV.Items.Add; QIt.Caption := 'mm'; QIt.ImageIndex := 0;
    ActiveControl := nil;
    Shot;
    L('P12G size vsReport, 32 px SmallImages: red ' + ColBox(QLV, clRed));
    QLV.Free;
    QLV := TListView.Create(Self); QLV.SetBounds(10, 10, 400, 160); QLV.ViewStyle := vsSmallIcon; QLV.SmallImages := QIL;
    QLV.Parent := Self;
    QIt := QLV.Items.Add; QIt.Caption := 'mmmm mmmm mmmm'; QIt.ImageIndex := 0;
    ActiveControl := nil;
    Shot;
    L('P12G size vsSmallIcon, 16 px image, caption of 14:' + Lines(QLV) + ' red ' + ColBox(QLV, clRed));
    QIt.ImageIndex := 1;
    Shot;
    L('P12G size vsSmallIcon, ImageIndex:=1 (lime): red ' + ColBox(QLV, clRed) + ' ; lime ' + ColBox(QLV, clLime));
    QIt.ImageIndex := -1;
    Shot;
    L('P12G size vsSmallIcon, ImageIndex:=-1: red ' + ColBox(QLV, clRed) + ' ; lime ' + ColBox(QLV, clLime));
    for i := 1 to 5 do begin QIt := QLV.Items.Add; QIt.Caption := 'mm'; QIt.ImageIndex := 0; end;
    Shot;
    L('P12G size vsSmallIcon, 5 more items with a short caption:' + Lines(QLV) + ' red ' + ColBox(QLV, clRed));
    QLV.Free;

    QPC := TPageControl.Create(Self); QPC.SetBounds(10, 10, 500, 150); QPC.Parent := Self;
    for i := 0 to 2 do begin QTS := TTabSheet.Create(Self); QTS.PageControl := QPC; QTS.Caption := 'mm'; end;
    L('P12G 29 capabilities: TabsSizeable=' + BoolToStr(nbcTabsSizeable in QPC.GetCapabilities, True));
    Shot;
    S := 'none ' + RS(QPC.TabRect(0)) + RS(QPC.TabRect(1));
    QPC.TabWidth := 120;
    Shot;
    S := S + ' ; TabWidth:=120 (reads ' + IntToStr(QPC.TabWidth) + ') ' + RS(QPC.TabRect(0)) + RS(QPC.TabRect(1));
    QPC.TabHeight := 50;
    Shot;
    S := S + ' ; TabHeight:=50 (reads ' + IntToStr(QPC.TabHeight) + ') ' + RS(QPC.TabRect(0)) + RS(QPC.TabRect(1)) + ' page client ' + IntToStr(QPC.Pages[0].ClientWidth) + 'x' + IntToStr(QPC.Pages[0].ClientHeight);
    QTS := TTabSheet.Create(Self); QTS.PageControl := QPC; QTS.Caption := 'mm';
    Shot;
    S := S + ' ; a page added ' + RS(QPC.TabRect(3));
    QPC.TabWidth := 0; QPC.TabHeight := 0;
    Shot;
    S := S + ' ; both 0 ' + RS(QPC.TabRect(0)) + RS(QPC.TabRect(1));
    L('P12G 29 tab rects: ' + S);
    with QPC.Pages[0] do L('P12G 29 page client after: ' + IntToStr(ClientWidth) + 'x' + IntToStr(ClientHeight));
    { does the client area of the page follow the height of the tabs? a panel aligned to the bottom of the page }
    with TPanel.Create(Self) do
    begin
      Parent := QPC.Pages[0]; Align := alBottom; Height := 20; BevelOuter := bvNone; Color := clFuchsia; ParentBackground := False; Caption := '';
    end;
    QPC.ActivePageIndex := 0;
    Settle(600); Shot;
    S := 'TabHeight 0: client h=' + IntToStr(QPC.Pages[0].ClientHeight) + ' panel ' + ColBox(QPC, clFuchsia);
    QPC.TabHeight := 50;
    Settle(800); Shot;
    S := S + ' ; TabHeight 50: client h=' + IntToStr(QPC.Pages[0].ClientHeight) + ' panel ' + ColBox(QPC, clFuchsia) + ' tab ' + RS(QPC.TabRect(0));
    QPC.TabHeight := 0;
    Settle(800);
    S := S + ' ; TabHeight 0 again: client h=' + IntToStr(QPC.Pages[0].ClientHeight) + ' panel ' + ColBox(QPC, clFuchsia);
    L('P12G 29 page client follows: ' + S + ' (control height ' + IntToStr(QPC.Height) + ')');
    { the client size the LCL knows against the page that is visible: a panel that fills the page }
    with TPanel.Create(Self) do
    begin
      Parent := QPC.Pages[0]; Align := alClient; BevelOuter := bvNone; Color := clAqua; ParentBackground := False; Caption := '';
    end;
    S := '';
    for i := 0 to 5 do
    begin
      case i of
        0: QPC.TabPosition := tpTop;
        1: QPC.TabPosition := tpBottom;
        2: QPC.TabPosition := tpLeft;
        3: QPC.TabPosition := tpRight;
        4: begin QPC.TabPosition := tpTop; QPC.ShowTabs := False; end;
        5: QPC.ShowTabs := True;
      end;
      Settle(600); Shot;
      S := S + ' [' + IntToStr(i) + '] client ' + IntToStr(QPC.Pages[0].ClientWidth) + 'x' + IntToStr(QPC.Pages[0].ClientHeight) + ' aqua ' + ColBox(QPC, clAqua) + ' fuchsia ' + ColBox(QPC, clFuchsia);
    end;
    L('P12G pos top, bottom, left, right, no tabs, tabs again:' + S);
    QPC.Width := 400; QPC.Height := 200;
    Settle(600); Shot;
    L('P12G pos resized to 400x200 (after the positions): client ' + IntToStr(QPC.Pages[0].ClientWidth) + 'x' + IntToStr(QPC.Pages[0].ClientHeight) + ' page ' + IntToStr(QPC.Pages[0].Width) + 'x' + IntToStr(QPC.Pages[0].Height) + ' aqua ' + ColBox(QPC, clAqua));
    QPC.Width := 300; Settle(600); Shot;
    S := 'Width:=300 page ' + IntToStr(QPC.Pages[0].Width) + ' aqua ' + ColBox(QPC, clAqua);
    QPC.Width := 450; Settle(600); Shot;
    S := S + ' ; Width:=450 page ' + IntToStr(QPC.Pages[0].Width) + ' aqua ' + ColBox(QPC, clAqua);
    QPC.Height := 120; Settle(600); Shot;
    S := S + ' ; Height:=120 page ' + IntToStr(QPC.Pages[0].Width) + 'x' + IntToStr(QPC.Pages[0].Height) + ' aqua ' + ColBox(QPC, clAqua);
    QPC.SetBounds(10, 10, 400, 200); Settle(600); Shot;
    L('P12G pos more resizes: ' + S);
    L('P12G pos the form: ' + IntToStr(Width) + 'x' + IntToStr(Height) + ' client ' + IntToStr(ClientWidth) + 'x' + IntToStr(ClientHeight));
    { N-167 alone: a new page control with one page and a panel that fills it, made smaller and larger }
    QPC.Visible := False;
    QP2 := TPageControl.Create(Self); QP2.SetBounds(10, 220, 500, 150); QP2.Parent := Self;
    QT2 := TTabSheet.Create(Self); QT2.PageControl := QP2; QT2.Caption := 'one';
    QA2 := TPanel.Create(Self); QA2.Parent := QT2; QA2.Align := alClient; QA2.BevelOuter := bvNone; QA2.Color := clAqua; QA2.ParentBackground := False; QA2.Caption := '';
    Settle(600); Shot;
    QS2 := '500: ' + ColBox(QP2, clAqua);
    QP2.Width := 400; Settle(600); Shot; QS2 := QS2 + ' ; 400: ' + ColBox(QP2, clAqua);
    QP2.Width := 300; Settle(600); Shot; QS2 := QS2 + ' ; 300: ' + ColBox(QP2, clAqua);
    QP2.Width := 450; Settle(600); Shot; QS2 := QS2 + ' ; 450: ' + ColBox(QP2, clAqua);
    QP2.Height := 100; Settle(600); Shot; QS2 := QS2 + ' ; height 100: ' + ColBox(QP2, clAqua);
    QP2.Height := 180; Settle(600); Shot; QS2 := QS2 + ' ; height 180: ' + ColBox(QP2, clAqua);
    L('P12K n167 new page control, panel alClient: ' + QS2);
    QA2.Align := alNone; QA2.SetBounds(0, 0, 200, 60); QP2.SetBounds(10, 220, 500, 150); Settle(600);
    QP2.Width := 400; Settle(600); Shot;
    L('P12K n167 the panel 200 wide, not aligned, 500 -> 400: ' + ColBox(QP2, clAqua));
    { a child that reaches past the right edge of the page: the page must not move }
    { the right edge: a fuchsia strip 4 wide at the right of an alClient panel }
    QP2.SetBounds(10, 220, 500, 150); QA2.Align := alClient; Settle(400);
    QR2 := TPanel.Create(Self); QR2.Parent := QA2; QR2.Align := alRight; QR2.Width := 4; QR2.BevelOuter := bvNone; QR2.Color := clFuchsia; QR2.ParentBackground := False; QR2.Caption := '';
    Settle(600); Shot;
    QS2 := '500: page client ' + IntToStr(QT2.ClientWidth) + 'x' + IntToStr(QT2.ClientHeight) + ' panel ' + IntToStr(QA2.Width) + 'x' + IntToStr(QA2.Height) + ' aqua ' + ColBox(QP2, clAqua) + ' fuchsia ' + ColBox(QP2, clFuchsia);
    QP2.Width := 400; Settle(600); Shot;
    QS2 := QS2 + ' ; 400: page client ' + IntToStr(QT2.ClientWidth) + 'x' + IntToStr(QT2.ClientHeight) + ' panel ' + IntToStr(QA2.Width) + ' aqua ' + ColBox(QP2, clAqua) + ' fuchsia ' + ColBox(QP2, clFuchsia);
    QP2.Width := 560; Settle(600); Shot;
    QS2 := QS2 + ' ; 560: page client ' + IntToStr(QT2.ClientWidth) + 'x' + IntToStr(QT2.ClientHeight) + ' panel ' + IntToStr(QA2.Width) + ' aqua ' + ColBox(QP2, clAqua) + ' fuchsia ' + ColBox(QP2, clFuchsia);
    L('P12K n167 right edge: ' + QS2);
    QR2.Free; QA2.Align := alNone;
    QP2.SetBounds(10, 220, 500, 150); QA2.SetBounds(100, 10, 350, 60); Settle(600); Shot;
    QS2 := '500: ' + ColBox(QP2, clAqua);
    QP2.Width := 400; Settle(600); Shot; QS2 := QS2 + ' ; 400: ' + ColBox(QP2, clAqua);
    QP2.Width := 300; Settle(600); Shot; QS2 := QS2 + ' ; 300: ' + ColBox(QP2, clAqua);
    QP2.Height := 80; Settle(600); Shot; QS2 := QS2 + ' ; height 80: ' + ColBox(QP2, clAqua);
    L('P12K n167 the panel at 100, 350 wide, 10..70 down: ' + QS2);
    QP2.Free; QPC.Visible := True; Settle(400); Shot;
    L('P12G pos back at 400x200: client ' + IntToStr(QPC.Pages[0].ClientWidth) + 'x' + IntToStr(QPC.Pages[0].ClientHeight) + ' aqua ' + ColBox(QPC, clAqua) + ' fuchsia ' + ColBox(QPC, clFuchsia));

    QPC.Images := QIL; QPC.Pages[0].ImageIndex := 0; QPC.Pages[1].ImageIndex := 1;
    Shot;
    L('P12G 31 tab images 16 px list, ImagesWidth=0: red ' + ColBox(QPC, clRed) + ' ; lime ' + ColBox(QPC, clLime));
    QPC.ImagesWidth := 32;
    Shot;
    L('P12G 31 ImagesWidth:=32: red ' + ColBox(QPC, clRed) + ' ; lime ' + ColBox(QPC, clLime));
    QPC.ImagesWidth := 8;
    Shot;
    L('P12G 31 ImagesWidth:=8: red ' + ColBox(QPC, clRed) + ' ; lime ' + ColBox(QPC, clLime));
    QPC.ImagesWidth := 0;
    Shot;
    L('P12G 31 ImagesWidth:=0 again: red ' + ColBox(QPC, clRed) + ' ; lime ' + ColBox(QPC, clLime));
  end
  else if What = 'lv2' then
  begin
    { where the pixels of an icon come from: drawn on a canvas, or loaded
      (an image built in memory, as a file or resource reader does) }
    QIL := TImageList.Create(Self); QIL.Width := 16; QIL.Height := 16;
    QBm := TBitmap.Create; QBm.SetSize(16, 16);
    QBm.Canvas.Brush.Color := clYellow; QBm.Canvas.FillRect(0, 0, 16, 16); QIL.Add(QBm, nil);
    QBm.Free;
    P8Intf := TLazIntfImage.Create(16, 16, [riqfRGB, riqfAlpha]);
    P8Intf.CreateData;
    for P8i := 0 to 15 do for P8j := 0 to 15 do P8Intf.Colors[P8i, P8j] := FPColor($FFFF, $FFFF, 0, $FFFF);
    QBm := TBitmap.Create; QBm.LoadFromIntfImage(P8Intf); P8Intf.Free;
    QIL.Add(QBm, nil);
    QLV := TListView.Create(Self); QLV.SetBounds(10, 10, 300, 100); QLV.ViewStyle := vsReport; QLV.SmallImages := QIL;
    QLV.Columns.Add.Caption := ''; QLV.Columns[0].Width := 150;
    QLV.Parent := Self;
    QIt := QLV.Items.Add; QIt.Caption := 'm'; QIt.ImageIndex := 0;
    ActiveControl := nil;
    Shot;
    L(Format('P8 lv2 icon drawn on a canvas (yellow): yellow=%d aqua=%d', [CountCol(QLV, clYellow), CountCol(QLV, clAqua)]));
    QIt.ImageIndex := 1;
    Shot;
    L(Format('P8 lv2 icon from an image built in memory (yellow): yellow=%d aqua=%d', [CountCol(QLV, clYellow), CountCol(QLV, clAqua)]));
    P8Btn := TBitBtn.Create(Self); P8Btn.SetBounds(10, 120, 120, 40); P8Btn.Caption := ''; P8Btn.Parent := Self;
    P8Btn.Glyph.Assign(QBm);
    Shot;
    L(Format('P8 lv2 TBitBtn.Glyph from the image built in memory: yellow=%d aqua=%d', [CountCol(P8Btn, clYellow), CountCol(P8Btn, clAqua)]));
    QBm.Free;
    QBm := TBitmap.Create; QBm.SetSize(16, 16);
    QBm.Canvas.Brush.Color := clYellow; QBm.Canvas.FillRect(0, 0, 16, 16);
    P8Btn.Glyph.Assign(QBm);
    Shot;
    L(Format('P8 lv2 TBitBtn.Glyph drawn on a canvas: yellow=%d aqua=%d', [CountCol(P8Btn, clYellow), CountCol(P8Btn, clAqua)]));
    P8Img := TImage.Create(Self); P8Img.SetBounds(140, 120, 16, 16); P8Img.Parent := Self;
    P8Img.Picture.Bitmap.Assign(QBm);
    P8Mn := TMainMenu.Create(Self); P8Mi := TMenuItem.Create(Self); P8Mi.Caption := 'm'; P8Mn.Items.Add(P8Mi);
    Shot;
    L(Format('P8 lv2 TImage with the canvas bitmap: yellow=%d aqua=%d', [CountCol(P8Img, clYellow), CountCol(P8Img, clAqua)]));
    QBm.Free;
  end
  else if What = 'od' then
  begin
    P8DrawLog := TStringList.Create;
    QOL := TListBox.Create(Self); QOL.Name := 'ol'; QOL.SetBounds(10, 10, 200, 100); QOL.Style := lbOwnerDrawFixed; QOL.ItemHeight := 20; QOL.OnDrawItem := @P8DrawItem;
    QOL.Items.Add('a'); QOL.Items.Add('b'); QOL.Items.Add('c'); QOL.Parent := Self;
    QEd[0] := TEdit.Create(Self); QEd[0].SetBounds(10, 120, 100, 28); QEd[0].Parent := Self;
    ActiveControl := QEd[0];
    Settle(400);
    P8DrawLog.Sort; L('P8 od unfocused, nothing selected: ' + StringReplace(Trim(P8DrawLog.Text), LineEnding, ' | ', [rfReplaceAll])); P8DrawLog.Clear;
    QOL.ItemIndex := 1; QOL.Invalidate; Settle(400);
    P8DrawLog.Sort; L('P8 od unfocused, item 1 selected: ' + StringReplace(Trim(P8DrawLog.Text), LineEnding, ' | ', [rfReplaceAll])); P8DrawLog.Clear;
    ActiveControl := QOL; QOL.Invalidate; Settle(400);
    P8DrawLog.Sort; L('P8 od focused, item 1 selected: ' + StringReplace(Trim(P8DrawLog.Text), LineEnding, ' | ', [rfReplaceAll])); P8DrawLog.Clear;
    with QOL.ClientToScreen(Point(20, 50)) do Xdo(['mousemove', IntToStr(X), IntToStr(Y)]);
    Settle(400); QOL.Invalidate; Settle(300);
    P8DrawLog.Sort; L('P8 od focused, pointer over item 2: ' + StringReplace(Trim(P8DrawLog.Text), LineEnding, ' | ', [rfReplaceAll])); P8DrawLog.Clear;
    Xdo(['mousemove', '900', '700']); ActiveControl := QEd[0]; Settle(200);
    QOL.Enabled := False; QOL.Invalidate; Settle(400);
    P8DrawLog.Sort; L('P8 od disabled, item 1 selected: ' + StringReplace(Trim(P8DrawLog.Text), LineEnding, ' | ', [rfReplaceAll])); P8DrawLog.Clear;
  end
  else if What = 'tray' then
  begin
    QPM := TPopupMenu.Create(Self);
    QMI := TMenuItem.Create(Self); QMI.Caption := '&Open'; QPM.Items.Add(QMI);
    QMI := TMenuItem.Create(Self); QMI.Caption := 'A && B'; QPM.Items.Add(QMI);
    QMI := TMenuItem.Create(Self); QMI.Caption := 'x_y'; QPM.Items.Add(QMI);
    QMI := TMenuItem.Create(Self); QMI.Caption := 'plain'; QPM.Items.Add(QMI);
    QTray := TTrayIcon.Create(Self); QTray.PopUpMenu := QPM; QTray.Hint := 'h';
    QBm := TBitmap.Create; QBm.SetSize(16, 16); QBm.Canvas.Brush.Color := clRed; QBm.Canvas.FillRect(0, 0, 16, 16); QTray.Icon.Assign(QBm); QBm.Free;
    QTray.Visible := True;
    Settle(800);
    S := ExtractFilePath(ParamStr(0)) + 'out/p8tray_' + IntToStr(GetProcessID) + '.txt';
    QPr := TProcess.Create(nil);
    QPr.Executable := '/bin/sh';
    QPr.Parameters.Add('-c');
    QPr.Parameters.Add('N=$(gdbus call --session --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus --method org.freedesktop.DBus.ListNames | tr "," "\n" | grep -o "org.kde.StatusNotifierItem-' + IntToStr(GetProcessID) + '-[0-9]*" | head -1); echo "name=$N" > ' + S + '; gdbus call --session --timeout 5 --dest "$N" --object-path /MenuBar --method com.canonical.dbusmenu.GetLayout 0 10 "[]" >> ' + S + ' 2>&1');
    QPr.Execute;
    Settle(3000);
    QPr.Free;
    QSL := TStringList.Create;
    if FileExists(S) then QSL.LoadFromFile(S);
    DeleteFile(S);
    L('P8 tray shown=' + BoolToStr(QTray.Visible, True) + ' layout: ' + StringReplace(StringReplace(Trim(QSL.Text), LineEnding, ' ', [rfReplaceAll]), IntToStr(GetProcessID), 'PID', [rfReplaceAll]));
    QSL.Free;
    QTray.Visible := False;
  end
  else if What = 'caps' then
  begin
    QPC := TPageControl.Create(Self); QPC.SetBounds(10, 10, 300, 100); QPC.Parent := Self;
    L('P8 tabcontrol capabilities: ShowCloseButtons=' + BoolToStr(nbcShowCloseButtons in QPC.GetCapabilities, True) + ' MultiLine=' + BoolToStr(nbcMultiLine in QPC.GetCapabilities, True)
      + ' PageListPopup=' + BoolToStr(nbcPageListPopup in QPC.GetCapabilities, True) + ' ShowAddTabButton=' + BoolToStr(nbcShowAddTabButton in QPC.GetCapabilities, True));
    for i := 0 to 2 do begin QTS := TTabSheet.Create(Self); QTS.PageControl := QPC; QTS.Caption := 'mmmm'; end;
    Shot;
    with QPC.TabRect(0) do S := Format('tab0 width without=%d', [Right - Left]);
    QPC.Options := QPC.Options + [nboShowCloseButtons];
    Shot;
    with QPC.TabRect(0) do S := S + Format(' with nboShowCloseButtons=%d', [Right - Left]);
    L('P8 ' + S);
  end
  else if What = 'odc' then
  begin
    P8DrawLog := TStringList.Create;
    QCb := TComboBox.Create(Self); QCb.Name := 'oc'; QCb.SetBounds(10, 10, 200, 28); QCb.Style := csOwnerDrawFixed; QCb.OnDrawItem := @P8DrawItem;
    QCb.Items.Add('a'); QCb.Items.Add('b'); QCb.Items.Add('c'); QCb.Parent := Self; QCb.ItemIndex := 1;
    QEd[0] := TEdit.Create(Self); QEd[0].SetBounds(10, 120, 100, 28); QEd[0].Parent := Self;
    ActiveControl := QEd[0];
    Settle(400); P8DrawLog.Clear; QCb.Invalidate; Settle(400);
    P8DrawLog.Sort; L('P8 odc closed, unfocused, item 1: ' + StringReplace(Trim(P8DrawLog.Text), LineEnding, ' | ', [rfReplaceAll])); P8DrawLog.Clear;
    ActiveControl := QCb; QCb.Invalidate; Settle(400);
    P8DrawLog.Sort; L('P8 odc closed, focused, item 1: ' + StringReplace(Trim(P8DrawLog.Text), LineEnding, ' | ', [rfReplaceAll])); P8DrawLog.Clear;
    QCb.DroppedDown := True; Settle(600);
    P8DrawLog.Sort; L('P8 odc dropped down, item 1: ' + StringReplace(Trim(P8DrawLog.Text), LineEnding, ' | ', [rfReplaceAll])); P8DrawLog.Clear;
    QCb.DroppedDown := False; Settle(400);
    ActiveControl := QEd[0]; Settle(200); P8DrawLog.Clear;
    QCb.Enabled := False; QCb.Invalidate; Settle(400);
    P8DrawLog.Sort; L('P8 odc closed, disabled, item 1: ' + StringReplace(Trim(P8DrawLog.Text), LineEnding, ' | ', [rfReplaceAll])); P8DrawLog.Clear;
  end
  else if What = 'tabs' then
  begin
    QPC := TPageControl.Create(Self); QPC.SetBounds(10, 10, 500, 200); QPC.Parent := Self;
    QPC.OnChange := @P8TabChange; QPC.OnChanging := @P8TabChanging;
    for i := 0 to 3 do
    begin
      QSh[i] := TTabSheet.Create(Self); QSh[i].PageControl := QPC;
      QSh[i].Caption := StringOfChar('m', 1 + 2 * i);
      QPn := TPanel.Create(Self); QPn.Parent := QSh[i]; QPn.Align := alClient; QPn.BevelOuter := bvNone; QPn.Caption := '';
      case i of 0: QPn.Color := clRed; 1: QPn.Color := clLime; 2: QPn.Color := clBlue; else QPn.Color := clYellow; end;
    end;
    TabDump('created 4 pages A=m(red) B=mmm(lime) C=5m(blue) D=7m(yellow)');
    QPC.PageIndex := 0; TabDump('PageIndex:=0');
    QSh[1].TabVisible := False; TabDump('B.TabVisible:=False');
    QPC.PageIndex := 3; TabDump('PageIndex:=3 (D)');
    QPC.PageIndex := 2; TabDump('PageIndex:=2 (C)');
    QSh[3].TabVisible := False; TabDump('D.TabVisible:=False (expect A,C left)');
    QSh[1].TabVisible := True; TabDump('B.TabVisible:=True');
    QSh[3].TabVisible := True; TabDump('D.TabVisible:=True');
    QPC.PageIndex := 3; TabDump('PageIndex:=3 (D)');
    QSh[0].PageIndex := 2; TabDump('A.PageIndex:=2 (order B C A D)');
    QPC.ActivePage := QSh[2]; TabDump('ActivePage:=C');
    QSh[2].Free; QSh[2] := nil; TabDump('free C (the active page)');
    QSh[4] := TTabSheet.Create(Self); QSh[4].PageControl := QPC; QSh[4].Caption := 'mmmmmmmmm'; TabDump('add E=9m');
    QSh[4].PageIndex := 0; TabDump('E.PageIndex:=0');
    QSh[1].TabVisible := False; QPC.ActivePage := QSh[3]; TabDump('B hidden, ActivePage:=D');
    with QPC.ClientToScreen(Point(0, 0)) do
      Xdo(['mousemove', IntToStr(X + QPC.TabRect(1).Left + 5), IntToStr(Y + QPC.TabRect(1).Top + 5), 'click', '1']);
    TabDump('click the second visible tab');
    Xdo(['mousemove', '900', '700']);
  end
  else if What = 'tabs2' then
  begin
    QPC := TPageControl.Create(Self); QPC.SetBounds(10, 10, 500, 200); QPC.Parent := Self;
    QPC.OnChange := @P8TabChange; QPC.OnChanging := @P8TabChanging;
    for i := 0 to 3 do
    begin
      QSh[i] := TTabSheet.Create(Self); QSh[i].PageControl := QPC;
      QSh[i].Caption := StringOfChar('m', 1 + 2 * i);
      QPn := TPanel.Create(Self); QPn.Parent := QSh[i]; QPn.Align := alClient; QPn.BevelOuter := bvNone; QPn.Caption := '';
      case i of 0: QPn.Color := clRed; 1: QPn.Color := clLime; 2: QPn.Color := clBlue; else QPn.Color := clYellow; end;
    end;
    QPC.PageIndex := 2; TabDump('4 pages, PageIndex:=2 (C)');
    RecreateWnd(QPC); TabDump('RecreateWnd(page control)');
    RecreateWnd(QSh[2]); TabDump('RecreateWnd(active page C)');
    RecreateWnd(QSh[0]); TabDump('RecreateWnd(inactive page A)');
    QSh[0].TabVisible := False; TabDump('A.TabVisible:=False');
    RecreateWnd(QPC); TabDump('RecreateWnd(page control) with A hidden');
    QPC.TabPosition := tpBottom; QPC.TabPosition := tpTop; TabDump('TabPosition bottom and back');
    QHost := TPanel.Create(Self); QHost.SetBounds(0, 0, 600, 260); QHost.BevelOuter := bvNone; QHost.Caption := ''; QHost.Parent := Self;
    QPC.Parent := QHost; TabDump('page control moved into a panel');
    QSh[2].TabVisible := False; TabDump('active C.TabVisible:=False');
    QSh[0].TabVisible := True; QSh[2].TabVisible := True; TabDump('A and C shown again');
    QPC.ActivePage := QSh[3]; QSh[3].Free; QSh[3] := nil; QSh[1].Free; QSh[1] := nil; TabDump('free D (active) and B');
    QF2 := TForm.CreateNew(Application); QF2.SetBounds(650, 300, 300, 200);
    QPC2 := TPageControl.Create(QF2); QPC2.Align := alClient; QPC2.Parent := QF2;
    for i := 0 to 2 do begin QTS := TTabSheet.Create(QF2); QTS.PageControl := QPC2; QTS.Caption := 'p' + IntToStr(i); end;
    QPC2.Pages[1].TabVisible := False;
    QF2.Show; Settle(400);
    S := Format('second form: pages=%d pi=%d', [QPC2.PageCount, QPC2.PageIndex]);
    QPC2.Pages[2].Free; Settle(200);
    S := S + Format(' after-free pages=%d pi=%d', [QPC2.PageCount, QPC2.PageIndex]);
    QF2.Free; Settle(400);
    L('P8 tabs ' + S + ' form-freed');
    QPC.Free; QPC := nil; Settle(400);
    L('P8 tabs page control freed');
    QF2 := TForm.CreateNew(Application); QF2.SetBounds(650, 300, 300, 200);
    QPC2 := TPageControl.Create(QF2); QPC2.Align := alClient; QPC2.Parent := QF2;
    for i := 0 to 2 do begin QTS := TTabSheet.Create(QF2); QTS.PageControl := QPC2; QTS.Caption := 'p' + IntToStr(i); end;
    QF2.Show; Settle(300); QF2.Hide; Settle(200); QF2.Show; Settle(300);
    L(Format('P8 tabs form hidden and shown again: pages=%d pi=%d', [QPC2.PageCount, QPC2.PageIndex]));
    QF2.Close; Settle(300);
    QF2.Free; Settle(300);
    L('P8 tabs closed and freed');
  end
  else if What = 'tabs3' then
  begin
    QPC := TPageControl.Create(Self); QPC.SetBounds(10, 10, 500, 200); QPC.Parent := Self;
    QPC.OnChange := @P8TabChange; QPC.OnChanging := @P8TabChanging;
    HandleNeeded; QPC.HandleNeeded; Settle(200);
    for i := 0 to 2 do
    begin
      QSh[i] := TTabSheet.Create(Self);
      QSh[i].Caption := StringOfChar('m', 1 + 2 * i);
      QPn := TPanel.Create(Self); QPn.Parent := QSh[i]; QPn.Align := alClient; QPn.BevelOuter := bvNone; QPn.Caption := '';
      case i of 0: QPn.Color := clRed; 1: QPn.Color := clLime; else QPn.Color := clBlue; end;
    end;
    QSh[0].TabVisible := False;
    QSh[0].PageControl := QPC; TabDump('live empty control, add hidden A');
    QSh[1].PageControl := QPC; TabDump('add visible B');
    QSh[2].PageControl := QPC; TabDump('add visible C');
    QPC.ActivePage := QSh[2]; TabDump('ActivePage:=C');
    QSh[1].TabVisible := False; QSh[2].TabVisible := False; TabDump('B and C hidden (no tab left)');
    QSh[1].TabVisible := True; TabDump('B shown (first native page again)');
    QSh[0].TabVisible := True; TabDump('A shown');
    QSh[2].TabVisible := True; TabDump('C shown');
  end
  else if (What = 'tabs4') or (What = 'tabs5') then
  begin
    QPC := TPageControl.Create(Self); QPC.SetBounds(10, 10, 500, 200);
    QPC.OnChange := @P8TabChange; QPC.OnChanging := @P8TabChanging;
    if What = 'tabs5' then begin QPC.Parent := Self; HandleNeeded; QPC.HandleNeeded; Settle(200); end;
    for i := 0 to 1 do
    begin
      QSh[i] := TTabSheet.Create(Self);
      QSh[i].Caption := StringOfChar('m', 1 + 2 * i);
      QPn := TPanel.Create(Self); QPn.Parent := QSh[i]; QPn.Align := alClient; QPn.BevelOuter := bvNone; QPn.Caption := '';
      if i = 0 then QPn.Color := clRed else QPn.Color := clLime;
    end;
    if What = 'tabs4' then
    begin
      QSh[0].TabVisible := False;
      QSh[0].PageControl := QPC; QSh[1].PageControl := QPC;
      WriteLn('P8 tabs before handle: pi=', QPC.PageIndex, ' handle=', QPC.HandleAllocated);
      QPC.Parent := Self; HandleNeeded; QPC.HandleNeeded;
      TabDump('handle created with hidden A, visible B');
      QSh[0].TabVisible := True; TabDump('A shown');
    end
    else
    begin
      QSh[0].PageControl := QPC; TabDump('A only');
      QSh[0].Hide; TabDump('A.Hide (TabVisible stays True)');
      QSh[1].PageControl := QPC; TabDump('B appended');
      QSh[0].Show; TabDump('A.Show');
    end;
  end
  else if What = 'drop' then
  begin
    { ParamStr(2) = <actions>:<kind>:<form|memo|off>, e.g. copy+move+link:files:form }
    QSL := TStringList.Create; QSL.Delimiter := ':'; QSL.StrictDelimiter := True; QSL.DelimitedText := ParamStr(2);
    while QSL.Count < 3 do QSL.Add('form');
    QMmA := TMemo.Create(Self); QMmA.SetBounds(320, 10, 250, 200); QMmA.Parent := Self; QMmA.Lines.Text := 'memo';
    AllowDropFiles := QSL[2] <> 'off';
    OnDropFiles := @P9FormDrop; Application.OnDropFiles := @P9AppDrop;
    Settle(400);
    S := ExtractFilePath(ParamStr(0)) + 'out/p9src_' + IntToStr(GetProcessID) + '.txt';
    QPr := TProcess.Create(nil);
    QPr.Executable := 'python3';
    QPr.Parameters.Add(ExtractFilePath(ParamStr(0)) + 'dragsrc.py'); QPr.Parameters.Add(QSL[0]); QPr.Parameters.Add(QSL[1]); QPr.Parameters.Add(S);
    QPr.Execute;
    Settle(2500);
    RunCommand('/bin/sh', ['-c', 'xdotool windowmove $(xdotool search --name "^p9src$" | tail -1) 800 500'], QT, [poWaitOnExit]);
    Settle(600);
    Xdo(['mousemove', '900', '600']); Settle(300);
    Xdo(['mousedown', '1']); Settle(300);
    for i := 1 to 6 do begin Xdo(['mousemove', IntToStr(900 + i * 4), IntToStr(600 - i * 4)]); Settle(120); end;
    if QSL[2] = 'memo' then R1.TopLeft := QMmA.ClientToScreen(Point(100, 100)) else R1.TopLeft := ClientToScreen(Point(150, 150));
    for i := 1 to 8 do
    begin
      Xdo(['mousemove', IntToStr(924 + (R1.Left - 924) * i div 8), IntToStr(576 + (R1.Top - 576) * i div 8)]); Settle(150);
    end;
    Xdo(['mousemove', IntToStr(R1.Left + 2), IntToStr(R1.Top + 2)]); Settle(500);
    Xdo(['mouseup', '1']); Settle(1500);
    L('P9 target=' + QSL[2] + ' memo=[' + StringReplace(Trim(QMmA.Lines.Text), LineEnding, '|', [rfReplaceAll]) + ']');
    QPr.Terminate(0); QPr.Free;
    QSL.Clear;
    if FileExists(S) then QSL.LoadFromFile(S);
    DeleteFile(S);
    L('P9 source: ' + StringReplace(Trim(QSL.Text), LineEnding, ' | ', [rfReplaceAll]));
    QSL.Free;
  end
  else if What = 'amp' then
  begin
    QST[0] := TStaticText.Create(Self); QST[0].SetBounds(10, 10, 200, 24); QST[0].Parent := Self;
    QGB[0] := TGroupBox.Create(Self); QGB[0].SetBounds(10, 50, 200, 60); QGB[0].Parent := Self;
    S := '';
    for i := 0 to 5 do
    begin
      case i of 0: QT := '&'; 1: QT := 'a&'; 2: QT := '&&'; 3: QT := '&_N'; 4: QT := '_&N'; else QT := 'a_b'; end;
      QST[0].Caption := QT; QGB[0].Caption := QT;
      S := S + Format(' [%s -> st "%s" gb "%s"]', [QT, QST[0].Caption, QGB[0].Caption]);
    end;
    L('P8 amp read-back:' + S);
    QST[0].Caption := 'a&'; QST[0].ShowAccelChar := False;
    L('P8 amp "a&" after ShowAccelChar:=False: "' + QST[0].Caption + '"');
  end
  else if What = 'odl' then
  begin
    P8DrawLog := TStringList.Create;
    QLV := TListView.Create(Self); QLV.SetBounds(10, 10, 300, 100); QLV.ViewStyle := vsReport; QLV.OwnerDraw := True; QLV.OnDrawItem := @P8LVDrawItem;
    QLV.Columns.Add.Width := 200; QLV.Parent := Self;
    QLV.Items.Add.Caption := 'a'; QLV.Items.Add.Caption := 'b';
    QEd[0] := TEdit.Create(Self); QEd[0].SetBounds(10, 120, 100, 28); QEd[0].Parent := Self;
    ActiveControl := QEd[0];
    Settle(400); P8DrawLog.Clear;
    QLV.Items[1].Selected := True; QLV.Invalidate; Settle(400);
    P8DrawLog.Sort; L('P8 odl unfocused, item 1 selected: ' + StringReplace(Trim(P8DrawLog.Text), LineEnding, ' | ', [rfReplaceAll])); P8DrawLog.Clear;
    ActiveControl := QLV; QLV.Items[1].Selected := False; QLV.Items[1].Selected := True; QLV.Invalidate; Settle(400);
    P8DrawLog.Sort; L('P8 odl focused, item 1 selected: ' + StringReplace(Trim(P8DrawLog.Text), LineEnding, ' | ', [rfReplaceAll])); P8DrawLog.Clear;
    with QLV.ClientToScreen(Point(30, QLV.Items[0].DisplayRect(drBounds).Top + 5)) do Xdo(['mousemove', IntToStr(X), IntToStr(Y), 'click', '1']);
    Settle(400); Xdo(['mousemove', '900', '700']); Settle(300); QLV.Invalidate; Settle(400);
    P8DrawLog.Sort; L('P8 odl after click on item 0 (all draws since the click): ' + StringReplace(Trim(P8DrawLog.Text), LineEnding, ' | ', [rfReplaceAll])); P8DrawLog.Clear;
    Xdo(['key', 'ctrl+Down']); Settle(400); QLV.Invalidate; Settle(400);
    P8DrawLog.Sort; L('P8 odl after ctrl+Down (focus item 1, selection stays): ' + StringReplace(Trim(P8DrawLog.Text), LineEnding, ' | ', [rfReplaceAll])); P8DrawLog.Clear;
    ActiveControl := QEd[0]; Settle(200); P8DrawLog.Clear;
    QLV.Enabled := False; QLV.Invalidate; Settle(400);
    P8DrawLog.Sort; L('P8 odl disabled, item 1 selected: ' + StringReplace(Trim(P8DrawLog.Text), LineEnding, ' | ', [rfReplaceAll])); P8DrawLog.Clear;
  end
  else if What = 'colordlg' then
  begin
    QTm := TTimer.Create(Self); QTm.Interval := 900; QTm.OnTimer := @P8Tick;
    SetLength(P8Keys, 4); P8Keys[0] := 'shot'; P8Keys[1] := GetEnvironmentVariable('P8ACCEPT'); P8Keys[2] := 'Return'; P8Keys[3] := 'Escape'; P8KeyIdx := 0;
    if P8Keys[1] = '' then P8Keys[1] := 'Return';
    P8ShotName := 'colordlg_' + GetEnvironmentVariable('P8TAG') + '.png'; QTm.Enabled := True;
    QCD := TColorDialog.Create(Self); QCD.Color := TColor($00112233);
    Ok := QCD.Execute;
    L(Format('P8 colordialog accept: execute=%s color=%s', [BoolToStr(Ok, True), IntToHex(QCD.Color, 8)]));
    QCD.Color := clBtnFace;
    P8KeyIdx := 1; QTm.Enabled := True;
    Ok := QCD.Execute;
    L(Format('P8 colordialog system colour in: execute=%s top-byte=%s', [BoolToStr(Ok, True), IntToHex((QCD.Color shr 24) and $FF, 2)]));
    QTm.Enabled := False;
  end
  else if What = 'filedlg' then
  begin
    QTm := TTimer.Create(Self); QTm.Interval := 1500; QTm.OnTimer := @P8Tick;
    SetLength(P8Keys, 2); P8Keys[0] := 'shot'; P8Keys[1] := 'Escape'; P8KeyIdx := 0; P8ShotName := 'filedlg_open_' + GetEnvironmentVariable('P8TAG') + '.png'; QTm.Enabled := True;
    QOD := TOpenDialog.Create(Self); QOD.InitialDir := '/usr/share/doc';
    Ok := QOD.Execute;
    L('P8 opendialog execute=' + BoolToStr(Ok, True));
    Settle(500);
    P8KeyIdx := 0; P8ShotName := 'filedlg_save_' + GetEnvironmentVariable('P8TAG') + '.png'; QTm.Enabled := True;
    QSD := TSaveDialog.Create(Self); QSD.InitialDir := '/usr/share/doc';
    Ok := QSD.Execute;
    L('P8 savedialog execute=' + BoolToStr(Ok, True));
    QTm.Enabled := False;
  end
  else if What = 'caption' then
  begin
    for i := 0 to 7 do
    begin
      QST[i] := TStaticText.Create(Self); QST[i].AutoSize := False; QST[i].SetBounds(10 + (i mod 4) * 110, 10 + (i div 4) * 30, 100, 22);
      QST[i].ShowAccelChar := i < 4;
      case i mod 4 of
        0: QST[i].Caption := 'mxm';
        1: QST[i].Caption := 'm&xm';
        2: QST[i].Caption := 'm&&xm';
        3: QST[i].Caption := 'm_xm';
      end;
      QST[i].Parent := Self;
    end;
    for i := 0 to 8 do
    begin
      QGB[i] := TGroupBox.Create(Self); QGB[i].SetBounds(10 + (i mod 3) * 130, 80 + (i div 3) * 70, 120, 60);
      case i of
        0: QGB[i].Caption := 'mxm';
        1: QGB[i].Caption := 'm_xm';
        2: QGB[i].Caption := 'm__xm';
        3: QGB[i].Caption := 'm&xm';
        4: QGB[i].Caption := 'm&&xm';
        5: QGB[i].Caption := 'm<x>m';
        6: QGB[i].Caption := 'mWm';
        7: QGB[i].Caption := 'm&Wm';
        8: QGB[i].Caption := 'm_Wm';
      end;
      QGB[i].Parent := Self;
    end;
    QPC := TPageControl.Create(Self); QPC.SetBounds(10, 300, 1000, 80); QPC.Parent := Self;
    for i := 0 to 6 do
    begin
      QTS := TTabSheet.Create(Self); QTS.PageControl := QPC;
      case i of
        0: QTS.Caption := 'mxm';
        1: QTS.Caption := 'm<m';
        2: QTS.Caption := 'm&xm';
        3: QTS.Caption := 'm&&xm';
        4: QTS.Caption := '<b>mxm</b>';
        5: QTS.Caption := 'm&amp;m';
        6: QTS.Caption := 'm_xm';
      end;
    end;
    QMmA := TMemo.Create(Self); QMmA.SetBounds(10, 400, 200, 50); QMmA.TextHint := 'hint text here'; QMmA.Parent := Self;
    QMmB := TMemo.Create(Self); QMmB.SetBounds(220, 400, 200, 50); QMmB.Parent := Self;
    ActiveControl := QMmB;
    Shot;
    for i := 0 to 7 do
      L(Format('P8 statictext ShowAccelChar=%s caption=%s: nonbg=%d', [BoolToStr(QST[i].ShowAccelChar, True), QST[i].Caption, NonBg(QST[i], 5, 4, 95, 19)]));
    for i := 0 to 8 do
      L(Format('P8 groupbox caption=%s: strip-nonbg=%d', [QGB[i].Caption, NonBg(QGB[i], 0, 0, 120, 20)]));
    QST[1].ShowAccelChar := False; QST[5].ShowAccelChar := True; QGB[0].Caption := 'm&Wm'; QGB[7].Caption := 'mWm';
    Shot;
    L(Format('P8 runtime: statictext m&xm accel True-to-False nonbg=%d caption=%s; False-to-True nonbg=%d caption=%s', [NonBg(QST[1], 5, 4, 95, 19), QST[1].Caption, NonBg(QST[5], 5, 4, 95, 19), QST[5].Caption]));
    L(Format('P8 runtime: groupbox mWm-to-m&Wm strip-nonbg=%d caption=%s; m&Wm-to-mWm strip-nonbg=%d caption=%s', [NonBg(QGB[0], 0, 0, 120, 20), QGB[0].Caption, NonBg(QGB[7], 0, 0, 120, 20), QGB[7].Caption]));
    S := '';
    for i := 0 to QPC.PageCount - 1 do
      with QPC.TabRect(i) do S := S + Format(' [%s]=%d', [QPC.Pages[i].Caption, Right - Left]);
    L('P8 tab widths:' + S);
    L('P8 memo with TextHint (empty, unfocused): ' + InkBox(QMmA, 4, 4, 196, 46));
    L('P8 memo without TextHint: ' + InkBox(QMmB, 4, 4, 196, 46));
    QMmA.TextHint := 'x'; QMmB.TextHint := 'runtime hint text';
    ActiveControl := QMmA;
    Shot;
    L('P8 memo TextHint set at runtime (unfocused): ' + InkBox(QMmB, 4, 4, 196, 46));
  end;
  FreeAndNil(Img);
end;

var
  P10Log: string = '';

function P10WS(S: TWindowState): string;
begin
  case S of
    wsNormal: Result := 'normal';
    wsMinimized: Result := 'minimized';
    wsMaximized: Result := 'maximized';
    wsFullScreen: Result := 'fullscreen';
  else
    Result := '?';
  end;
end;

procedure TMain.P10State(Sender: TObject);
begin
  P10Log := P10Log + ' ' + TCustomForm(Sender).Name + ':wsc(' + P10WS(TCustomForm(Sender).WindowState) + ')';
end;

procedure TMain.P10AppMin(Sender: TObject); begin P10Log := P10Log + ' appMinimize'; end;
procedure TMain.P10AppRestore(Sender: TObject); begin P10Log := P10Log + ' appRestore'; end;

var
  P10F: TForm = nil;

function P10TopState: string;
var
  O: string;
begin
  O := '';
  RunCommand('/bin/sh', ['-c', 'xprop -id $(xdotool search --name "^p10top$" | tail -1) _NET_WM_STATE | grep -q ABOVE && echo above || echo not-above'], O, [poWaitOnExit]);
  Result := Trim(O);
end;

{ stay-on-top form + modal form + nested modal form: Tag 1 = tick of the outer one, 2 = of the nested one }
procedure TMain.P10NestTick(Sender: TObject);
var
  B: TForm;
begin
  TTimer(Sender).Enabled := False;
  if TTimer(Sender).Tag = 1 then
  begin
    P10Log := P10Log + ' outer-open=' + P10TopState;
    B := TForm.CreateNew(Application); B.Caption := 'p10nest'; B.SetBounds(700, 300, 200, 120);
    with TTimer.Create(B) do begin Tag := 2; Interval := 1500; OnTimer := @P10NestTick; Enabled := True; end;
    B.ShowModal;
    B.Free;
    Application.ProcessMessages; Sleep(700); Application.ProcessMessages;
    P10Log := P10Log + ' nested-closed-outer-still-open=' + P10TopState;
    P10F.ModalResult := mrOk;
  end
  else
  begin
    P10Log := P10Log + ' nested-open=' + P10TopState;
    TForm(TTimer(Sender).Owner).ModalResult := mrOk;
  end;
end;

{ runs while the form is modal: where the window is, what it is transient for, then closes it }
procedure TMain.P10ModalTick(Sender: TObject);
var
  O: string;
begin
  TTimer(Sender).Enabled := False;
  O := '';
  RunCommand('/bin/sh', ['-c', 'W=$(xdotool search --name "^p10f$" | tail -1); M=$(xdotool search --name "^msgmatrix" | tail -1); ' +
    'xwininfo -id $W | grep -o "Absolute upper-left [XY]: *[0-9-]*" | sed "s/Absolute upper-left //" | tr "\n" " "; ' +
    'xprop -id $W WM_TRANSIENT_FOR _NET_WM_STATE _NET_WM_WINDOW_TYPE | sed -e "s/_NET_WM_STATE_//g" -e "s/_NET_WM_WINDOW_TYPE_//g" -e "s/(ATOM)//" -e "s/window id # //" | tr "\n" " "; printf "main=0x%x " $M; ' +
    'xdotool windowactivate $M 2>/dev/null; sleep 1; L=$(xprop -root _NET_CLIENT_LIST_STACKING | sed "s/.*# //" | tr -d ","); a=0; b=0; n=0; ' +
    'for w in $L; do n=$((n+1)); [ $((w)) = $W ] && a=$n; [ $((w)) = $M ] && b=$n; done; [ $a -gt $b ] && echo "after-activating-main=dialog-above" || echo "after-activating-main=dialog-BELOW"'], O, [poWaitOnExit]);
  P10Log := Trim(O) + Format(' lcl=(%d,%d)', [P10F.Left, P10F.Top]);
  P10F.ModalResult := mrOk;
end;

{ window management under a window manager (run_wm.sh): X properties, geometry, state events }
procedure TMain.ProbeP10(const What: string);
const
  BSN: array[TFormBorderStyle] of string = ('bsNone', 'bsSingle', 'bsSizeable', 'bsDialog', 'bsToolWindow', 'bsSizeToolWin');
var
  F: TForm;
  Bm: TBitmap; IcoS: TMemoryStream; IcoI: Integer; Ic2: TIcon;
  bs: TFormBorderStyle;
  i: Integer;
  MainW: string;

  function Sh(const Cmd: string): string;
  var
    O: string;
  begin
    O := '';
    RunCommand('/bin/sh', ['-c', Cmd], O, [poWaitOnExit]);
    Result := Trim(StringReplace(StringReplace(Trim(O), LineEnding, ' | ', [rfReplaceAll]), #9, ' ', [rfReplaceAll]));
  end;

  function Wid(const Title: string): string;
  begin
    Result := Sh('xdotool search --name "^' + Title + '$" | tail -1');
  end;

  function Geo(const Title: string): string;
  var
    W: string;
  begin
    W := Wid(Title);
    if W = '' then Exit('no-window');
    Result := Sh('xdotool getwindowgeometry ' + W + ' | grep -o "Position: [0-9,-]*\|Geometry: [0-9x]*" | tr "\n" " "; xprop -id ' + W + ' _NET_FRAME_EXTENTS _GTK_FRAME_EXTENTS 2>&1 | sed -e "s/(CARDINAL)//" -e "s/:  not found.//" | tr "\n" " "');
  end;

  function XP(const Title, Props: string): string;
  var
    W: string;
  begin
    W := Wid(Title);
    if W = '' then Exit('no-window');
    Result := Sh('xprop -id ' + W + ' ' + Props + ' 2>&1 | sed -e "s/_NET_WM_ACTION_//g" -e "s/_NET_WM_STATE_//g" -e "s/_NET_WM_WINDOW_TYPE_//g" -e "s/(ATOM)//" -e "s/:  not found./=none/" -e "s/window id # ' + MainW + '/MAIN/"');
  end;

  function Hints(const Title: string): string;
  var
    W: string;
  begin
    W := Wid(Title);
    if W = '' then Exit('no-window');
    Result := Sh('xprop -id ' + W + ' WM_NORMAL_HINTS | grep -i "minimum size\|maximum size" | sed "s/program specified //"');
  end;

  function Stack(const Title: string): string;
  begin
    { 1 = the window is above the main window in the stacking order }
    Result := Sh('L=$(xprop -root _NET_CLIENT_LIST_STACKING | sed "s/.*# //" | tr -d ","); a=0; b=0; n=0; for w in $L; do n=$((n+1)); [ $((w)) = ' + Wid(Title) + ' ] && a=$n; [ $((w)) = $((' + MainW + ')) ] && b=$n; done; [ $a -gt $b ] && echo above || echo below');
  end;

  function NewF(ABs: TFormBorderStyle): TForm;
  begin
    Result := TForm.CreateNew(Application);
    Result.Name := 'f2'; Result.Caption := 'p10f';
    Result.BorderStyle := ABs;
    Result.Position := poDesigned;
    Result.SetBounds(300, 200, 320, 180);
    Result.OnWindowStateChange := @P10State;
  end;

  procedure Done;
  begin
    F.Free; F := nil; Settle(600);
  end;

  function Ev: string;
  begin
    Result := ' events=[' + Trim(P10Log) + ']'; P10Log := '';
  end;

  function LBnd(AF: TCustomForm): string;
  begin
    Result := Format('lcl=(%d,%d %dx%d) state=%s', [AF.Left, AF.Top, AF.Width, AF.Height, P10WS(AF.WindowState)]);
  end;

begin
  Settle(1200);
  MainW := Sh('printf "0x%x" $(xdotool search --name "^msgmatrix$" | tail -1)');
  L('P10 wm=' + Sh('wmctrl -m | head -1') + ' main ' + Geo('msgmatrix') + ' ' + LBnd(Self));
  OnWindowStateChange := @P10State;
  Application.OnMinimize := @P10AppMin; Application.OnRestore := @P10AppRestore;
  if What = 'border' then
  begin
    for bs := Low(TFormBorderStyle) to High(TFormBorderStyle) do
    begin
      F := NewF(bs); F.Show; Settle(1500);
      L('P10 border ' + BSN[bs] + ' at creation: ' + XP('p10f', '_MOTIF_WM_HINTS _NET_WM_ALLOWED_ACTIONS _NET_WM_WINDOW_TYPE') + ' | ' + Hints('p10f') + ' | ' + Geo('p10f'));
      Done;
    end;
    for bs := Low(TFormBorderStyle) to High(TFormBorderStyle) do
    begin
      F := NewF(bsSizeable); F.Show; Settle(1200);
      F.BorderStyle := bs; Settle(1500);
      L('P10 border ' + BSN[bs] + ' set after show: ' + XP('p10f', '_MOTIF_WM_HINTS _NET_WM_ALLOWED_ACTIONS _NET_WM_WINDOW_TYPE') + ' | ' + Hints('p10f') + ' | ' + Geo('p10f'));
      Done;
    end;
  end
  else if What = 'icons' then
  begin
    for i := 0 to 4 do
    begin
      F := NewF(bsSizeable);
      case i of
        0: F.BorderIcons := [];
        1: F.BorderIcons := [biSystemMenu];
        2: F.BorderIcons := [biSystemMenu, biMinimize];
        3: F.BorderIcons := [biSystemMenu, biMaximize];
        4: F.BorderIcons := [biSystemMenu, biMinimize, biMaximize];
      end;
      F.Show; Settle(1500);
      L('P10 icons case ' + IntToStr(i) + ' at creation: ' + XP('p10f', '_MOTIF_WM_HINTS _NET_WM_ALLOWED_ACTIONS'));
      F.BorderIcons := [biSystemMenu, biMinimize, biMaximize]; Settle(1200);
      L('P10 icons case ' + IntToStr(i) + ' then all icons: ' + XP('p10f', '_MOTIF_WM_HINTS _NET_WM_ALLOWED_ACTIONS'));
      F.BorderIcons := []; Settle(1200);
      L('P10 icons case ' + IntToStr(i) + ' then none: ' + XP('p10f', '_MOTIF_WM_HINTS _NET_WM_ALLOWED_ACTIONS'));
      Done;
    end;
  end
  else if What = 'popup' then
  begin
    F := NewF(bsSizeable); F.PopupMode := pmExplicit; F.PopupParent := Self; F.Show; Settle(1500);
    L('P10 popup pmExplicit+PopupParent before show: ' + XP('p10f', 'WM_TRANSIENT_FOR _NET_WM_WINDOW_TYPE') + ' stack=' + Stack('p10f'));
    Done;
    F := NewF(bsSizeable); F.PopupMode := pmAuto; F.Show; Settle(1500);
    L('P10 popup pmAuto before show: ' + XP('p10f', 'WM_TRANSIENT_FOR _NET_WM_WINDOW_TYPE'));
    Done;
    F := NewF(bsSizeable); F.Show; Settle(1500);
    L('P10 popup pmNone: ' + XP('p10f', 'WM_TRANSIENT_FOR _NET_WM_WINDOW_TYPE'));
    F.PopupMode := pmExplicit; F.PopupParent := Self; Settle(1500);
    L('P10 popup pmExplicit+PopupParent after show: ' + XP('p10f', 'WM_TRANSIENT_FOR _NET_WM_WINDOW_TYPE'));
    F.PopupParent := nil; F.PopupMode := pmNone; Settle(1500);
    L('P10 popup back to pmNone: ' + XP('p10f', 'WM_TRANSIENT_FOR _NET_WM_WINDOW_TYPE'));
    Done;
  end
  else if What = 'taskbar' then
  begin
    F := NewF(bsSizeable); F.ShowInTaskBar := stNever; F.Show; Settle(1500);
    L('P10 taskbar stNever before show: ' + XP('p10f', '_NET_WM_STATE'));
    F.ShowInTaskBar := stAlways; Settle(1500);
    L('P10 taskbar stAlways after show: ' + XP('p10f', '_NET_WM_STATE'));
    F.ShowInTaskBar := stNever; Settle(1500);
    L('P10 taskbar stNever after show: ' + XP('p10f', '_NET_WM_STATE'));
    Done;
    F := NewF(bsSizeable); F.Show; Settle(1500);
    L('P10 taskbar stDefault: ' + XP('p10f', '_NET_WM_STATE'));
    Done;
  end
  else if What = 'ontop' then
  begin
    F := NewF(bsSizeable); F.FormStyle := fsStayOnTop; F.Show; Settle(1500);
    Sh('xdotool windowactivate ' + Wid('msgmatrix')); Settle(1200);
    L('P10 ontop fsStayOnTop before show: ' + XP('p10f', '_NET_WM_STATE') + ' stack-after-activating-main=' + Stack('p10f'));
    F.FormStyle := fsNormal; Settle(1500);
    Sh('xdotool windowactivate ' + Wid('msgmatrix')); Settle(1200);
    L('P10 ontop fsNormal after show: ' + XP('p10f', '_NET_WM_STATE') + ' stack=' + Stack('p10f'));
    F.FormStyle := fsStayOnTop; Settle(1500);
    Sh('xdotool windowactivate ' + Wid('msgmatrix')); Settle(1200);
    L('P10 ontop fsStayOnTop after show: ' + XP('p10f', '_NET_WM_STATE') + ' stack=' + Stack('p10f'));
    Done;
    F := NewF(bsSizeable); F.FormStyle := fsSystemStayOnTop; F.Show; Settle(1500);
    Sh('xdotool windowactivate ' + Wid('msgmatrix')); Settle(1200);
    L('P10 ontop fsSystemStayOnTop before show: ' + XP('p10f', '_NET_WM_STATE') + ' stack=' + Stack('p10f'));
    Done;
    F := NewF(bsSizeable); F.Show; Settle(1500);
    Sh('xdotool windowactivate ' + Wid('msgmatrix')); Settle(1200);
    L('P10 ontop fsNormal: ' + XP('p10f', '_NET_WM_STATE') + ' stack=' + Stack('p10f'));
    Done;
  end
  else if What = 'icon' then
  begin
    Bm := TBitmap.Create; Bm.SetSize(16, 16); Bm.Canvas.Brush.Color := clRed; Bm.Canvas.FillRect(0, 0, 16, 16);
    F := NewF(bsSizeable); F.Icon.Assign(Bm); F.Show; Settle(1500);
    L('P10 icon set before show: ' + Sh('xprop -id ' + Wid('p10f') + ' -len 16 _NET_WM_ICON 2>&1 | cut -c1-90'));
    Done;
    F := NewF(bsSizeable); F.Show; Settle(1500);
    L('P10 icon none: ' + Sh('xprop -id ' + Wid('p10f') + ' -len 16 _NET_WM_ICON 2>&1 | cut -c1-90'));
    F.Icon.Assign(Bm); Settle(1500);
    L('P10 icon set after show: ' + Sh('xprop -id ' + Wid('p10f') + ' -len 16 _NET_WM_ICON 2>&1 | cut -c1-90'));
    Done;
    L('P10 icon main form: ' + Sh('xprop -id ' + Wid('msgmatrix') + ' -len 16 _NET_WM_ICON 2>&1 | cut -c1-90'));
    Application.Icon.Assign(Bm); Settle(1500);
    L('P10 icon main form after Application.Icon: ' + Sh('xprop -id ' + Wid('msgmatrix') + ' -len 16 _NET_WM_ICON 2>&1 | cut -c1-90'));
    Bm.Free;
  end
  else if What = 'icon2' then
  begin
    { the colour of the window icon by where its pixels come from (yellow:
      ARGB ffffff00; red and blue swapped: ff00ffff) }
    Bm := TBitmap.Create; Bm.SetSize(16, 16); Bm.Canvas.Brush.Color := clYellow; Bm.Canvas.FillRect(0, 0, 16, 16);
    F := NewF(bsSizeable); F.Icon.Assign(Bm); F.Show; Settle(1500);
    L('P10 icon2 from a canvas bitmap: ' + Sh('xprop -id ' + Wid('p10f') + ' -f _NET_WM_ICON 32x -len 64 _NET_WM_ICON 2>&1 | cut -c1-110'));
    Done;
    Bm.Free;
    IcoS := TMemoryStream.Create;
    IcoS.WriteWord(0); IcoS.WriteWord(1); IcoS.WriteWord(1);
    IcoS.WriteByte(16); IcoS.WriteByte(16); IcoS.WriteByte(0); IcoS.WriteByte(0); IcoS.WriteWord(1); IcoS.WriteWord(32);
    IcoS.WriteDWord(40 + 16 * 16 * 4 + 16 * 4); IcoS.WriteDWord(22);
    IcoS.WriteDWord(40); IcoS.WriteDWord(16); IcoS.WriteDWord(32); IcoS.WriteWord(1); IcoS.WriteWord(32);
    IcoS.WriteDWord(0); IcoS.WriteDWord(0); IcoS.WriteDWord(0); IcoS.WriteDWord(0); IcoS.WriteDWord(0); IcoS.WriteDWord(0);
    for IcoI := 1 to 16 * 16 do IcoS.WriteDWord($FFFFFF00);
    for IcoI := 1 to 16 do IcoS.WriteDWord(0);
    IcoS.Position := 0;
    F := NewF(bsSizeable); F.Icon.LoadFromStream(IcoS); F.Show; Settle(1500);
    L('P10 icon2 from an .ico stream: ' + Sh('xprop -id ' + Wid('p10f') + ' -f _NET_WM_ICON 32x -len 64 _NET_WM_ICON 2>&1 | cut -c1-110'));
    IcoS.Position := 0;
    Ic2 := TIcon.Create; Ic2.LoadFromStream(IcoS);
    Bm := TBitmap.Create; Bm.SetSize(20, 20); Bm.Canvas.Brush.Color := clWhite; Bm.Canvas.FillRect(0, 0, 20, 20);
    Bm.Canvas.Draw(2, 2, Ic2);
    L('P10 icon2 the .ico drawn on a bitmap: (5,5)=' + IntToHex(Bm.Canvas.Pixels[5, 5], 6) + ' (yellow=00FFFF)');
    Bm.Free; Ic2.Free; IcoS.Free;
    Done;
  end
  else if What = 'min' then
  begin
    F := NewF(bsSizeable); F.Show; Settle(1500); P10Log := '';
    F.WindowState := wsMinimized; Settle(1800);
    L('P10 min F.WindowState:=wsMinimized: ' + LBnd(F) + ' ' + XP('p10f', '_NET_WM_STATE WM_STATE') + Ev);
    F.WindowState := wsNormal; Settle(1800);
    L('P10 min F.WindowState:=wsNormal: ' + LBnd(F) + ' ' + XP('p10f', '_NET_WM_STATE WM_STATE') + Ev);
    Sh('xdotool windowminimize ' + Wid('p10f')); Settle(1800);
    L('P10 min F minimized by the window manager: ' + LBnd(F) + ' ' + XP('p10f', '_NET_WM_STATE WM_STATE') + Ev);
    Sh('xdotool windowactivate ' + Wid('p10f')); Settle(1800);
    L('P10 min F restored by the window manager: ' + LBnd(F) + ' ' + XP('p10f', '_NET_WM_STATE WM_STATE') + Ev);
    Done; P10Log := '';
    Application.Minimize; Settle(1800);
    L('P10 min Application.Minimize: ' + LBnd(Self) + ' ' + XP('msgmatrix', '_NET_WM_STATE WM_STATE') + Ev);
    Application.Restore; Settle(1800);
    L('P10 min Application.Restore: ' + LBnd(Self) + ' ' + XP('msgmatrix', '_NET_WM_STATE WM_STATE') + Ev);
    Sh('xdotool windowminimize ' + Wid('msgmatrix')); Settle(1800);
    L('P10 min main minimized by the window manager: ' + LBnd(Self) + ' ' + XP('msgmatrix', '_NET_WM_STATE WM_STATE') + Ev);
    Sh('xdotool windowactivate ' + Wid('msgmatrix')); Settle(1800);
    L('P10 min main restored by the window manager: ' + LBnd(Self) + ' ' + XP('msgmatrix', '_NET_WM_STATE WM_STATE') + Ev);
    WindowState := wsMinimized; Settle(1800);
    L('P10 min main WindowState:=wsMinimized: ' + LBnd(Self) + ' ' + XP('msgmatrix', '_NET_WM_STATE WM_STATE') + Ev);
    WindowState := wsNormal; Settle(1800);
    L('P10 min main WindowState:=wsNormal: ' + LBnd(Self) + ' ' + XP('msgmatrix', '_NET_WM_STATE WM_STATE') + Ev);
  end
  else if (What = 'startmin') or (What = 'startmax') then
  begin
    { the main form starts minimized / maximized (set before the handle exists) }
    Settle(2500);
    L('P10 ' + What + ' after start: ' + LBnd(Self) + ' ' + XP('msgmatrix', '_NET_WM_STATE WM_STATE') + Ev);
    Sh('xdotool windowactivate ' + Wid('msgmatrix')); Settle(1800);
    L('P10 ' + What + ' activated by the window manager: ' + LBnd(Self) + ' ' + XP('msgmatrix', '_NET_WM_STATE WM_STATE') + Ev);
    WindowState := wsNormal; Settle(1800);
    L('P10 ' + What + ' WindowState:=wsNormal: ' + LBnd(Self) + ' ' + XP('msgmatrix', '_NET_WM_STATE WM_STATE') + ' ' + Geo('msgmatrix') + Ev);
  end
  else if What = 'nest' then
  begin
    F := NewF(bsSizeable); F.Caption := 'p10top'; F.FormStyle := fsStayOnTop; F.Show; Settle(1500);
    P10Log := 'before=' + P10TopState;
    P10F := TForm.CreateNew(Application); P10F.Caption := 'p10outer'; P10F.SetBounds(650, 250, 260, 160);
    with TTimer.Create(P10F) do begin Tag := 1; Interval := 1500; OnTimer := @P10NestTick; Enabled := True; end;
    P10F.ShowModal;
    P10F.Free; P10F := nil; Settle(1200);
    L('P10 nest stay-on-top form: ' + P10Log + ' all-closed=' + P10TopState);
    P10Log := '';
    Done;
  end
  else if What = 'minsize' then
  begin
    { a size change while the window is minimized must not restore it (codex P10 finding 1) }
    P10Log := '';
    Sh('xdotool windowminimize ' + Wid('msgmatrix')); Settle(1800);
    L('P10 minsize main minimized by the window manager: ' + LBnd(Self) + ' ' + XP('msgmatrix', 'WM_STATE') + Ev);
    SetBounds(Left, Top, 700, 470); Settle(1800);
    L('P10 minsize main SetBounds 700x470 while minimized: ' + LBnd(Self) + ' ' + XP('msgmatrix', 'WM_STATE') + Ev);
    Sh('xdotool windowactivate ' + Wid('msgmatrix')); Settle(1800);
    L('P10 minsize main restored by the window manager: ' + LBnd(Self) + ' ' + XP('msgmatrix', 'WM_STATE') + ' ' + Geo('msgmatrix') + Ev);
    F := NewF(bsSizeable); F.Show; Settle(1500); P10Log := '';
    Sh('xdotool windowminimize ' + Wid('p10f')); Settle(1800);
    F.SetBounds(F.Left, F.Top, 400, 220); Settle(1800);
    L('P10 minsize F SetBounds 400x220 while minimized: ' + LBnd(F) + ' ' + XP('p10f', 'WM_STATE') + Ev);
    Sh('xdotool windowactivate ' + Wid('p10f')); Settle(1800);
    L('P10 minsize F restored by the window manager: ' + LBnd(F) + ' ' + XP('p10f', 'WM_STATE') + ' ' + Geo('p10f') + Ev);
    Done; P10Log := '';
    { maximized, then minimized and restored by the window manager: one restore, back to maximized (finding 2) }
    WindowState := wsMaximized; Settle(1800); P10Log := '';
    Sh('xdotool windowminimize ' + Wid('msgmatrix')); Settle(1800);
    L('P10 minsize maximized main minimized by the window manager: ' + LBnd(Self) + ' ' + XP('msgmatrix', 'WM_STATE') + Ev);
    Sh('xdotool windowactivate ' + Wid('msgmatrix')); Settle(1800);
    L('P10 minsize maximized main restored by the window manager: ' + LBnd(Self) + ' ' + XP('msgmatrix', 'WM_STATE') + Ev);
    WindowState := wsNormal; Settle(1800);
    L('P10 minsize main back to wsNormal: ' + LBnd(Self) + ' ' + XP('msgmatrix', 'WM_STATE') + Ev);
  end
  else if What = 'modal' then
  begin
    for i := 0 to 2 do
    begin
      F := NewF(bsDialog);
      case i of
        1: F.Position := poScreenCenter;
        2: F.Position := poMainFormCenter;
      end;
      P10F := F; P10Log := '';
      with TTimer.Create(F) do begin Interval := 1800; OnTimer := @P10ModalTick; Enabled := True; end;
      F.ShowModal;
      case i of
        0: L('P10 modal poDesigned (300,200): ' + P10Log);
        1: L('P10 modal poScreenCenter: ' + P10Log);
        2: L('P10 modal poMainFormCenter: ' + P10Log);
      end;
      P10Log := '';
      Done;
    end;
  end
  else if What = 'pos' then
  begin
    F := NewF(bsSizeable); F.Show; Settle(1500);
    L('P10 pos poDesigned (300,200) before show: ' + Geo('p10f') + ' ' + LBnd(F));
    F.SetBounds(520, 330, 320, 180); Settle(1500);
    L('P10 pos SetBounds(520,330) after show: ' + Geo('p10f') + ' ' + LBnd(F));
    F.Left := 100; Settle(1500);
    L('P10 pos Left:=100: ' + Geo('p10f') + ' ' + LBnd(F));
    Sh('xdotool windowmove ' + Wid('p10f') + ' 640 420'); Settle(1800);
    L('P10 pos moved by the window manager to 640,420: ' + Geo('p10f') + ' ' + LBnd(F));
    F.Hide; Settle(800); F.Show; Settle(1500);
    L('P10 pos hidden and shown again: ' + Geo('p10f') + ' ' + LBnd(F));
    F.SetBounds(F.Left, F.Top, 400, 220); Settle(1500);
    L('P10 pos resized only: ' + Geo('p10f') + ' ' + LBnd(F));
    Done;
    F := NewF(bsSizeable); F.Position := poScreenCenter; F.Show; Settle(1500);
    L('P10 pos poScreenCenter: ' + Geo('p10f') + ' ' + LBnd(F));
    Done;
    F := NewF(bsSizeable); F.Position := poMainFormCenter; F.Show; Settle(1500);
    L('P10 pos poMainFormCenter: ' + Geo('p10f') + ' ' + LBnd(F));
    Done;
    F := NewF(bsSizeable); F.Position := poDefault; F.Show; Settle(1500);
    L('P10 pos poDefault: ' + Geo('p10f') + ' ' + LBnd(F));
    Done;
    F := NewF(bsDialog); F.Show; Settle(1500);
    L('P10 pos bsDialog poDesigned (300,200): ' + Geo('p10f') + ' ' + LBnd(F));
    Done;
    F := NewF(bsNone); F.Show; Settle(1500);
    L('P10 pos bsNone poDesigned (300,200): ' + Geo('p10f') + ' ' + LBnd(F));
    F.SetBounds(520, 330, 320, 180); Settle(1500);
    L('P10 pos bsNone SetBounds(520,330): ' + Geo('p10f') + ' ' + LBnd(F));
    Done;
    SetBounds(200, 120, Width, Height); Settle(1500);
    L('P10 pos main SetBounds(200,120): ' + Geo('msgmatrix') + ' ' + LBnd(Self));
  end
  else if What = 'resize' then
  begin
    for i := 0 to 5 do
    begin
      case i of 0, 3: bs := bsSizeable; 1, 4: bs := bsDialog; else bs := bsSingle; end;
      F := NewF(bs);
      if i >= 3 then
      begin
        { size changed between handle creation and show (dialogs that lay themselves out) }
        F.HandleNeeded; F.SetBounds(300, 200, 400, 220);
        F.Show; Settle(1500);
        L('P10 resize ' + BSN[bs] + ' 320x180, handle, then 400x220, show: ' + Geo('p10f') + ' ' + LBnd(F) + Format(' client=%dx%d', [F.ClientWidth, F.ClientHeight]) + ' | ' + Hints('p10f'));
      end
      else
      begin
        F.Show; Settle(1500);
        L('P10 resize ' + BSN[bs] + ' shown at 320x180: ' + Geo('p10f') + ' ' + LBnd(F) + Format(' client=%dx%d', [F.ClientWidth, F.ClientHeight]) + ' | ' + Hints('p10f'));
      end;
      F.SetBounds(F.Left, F.Top, 500, 260); Settle(1500);
      L('P10 resize ' + BSN[bs] + ' grown to 500x260: ' + Geo('p10f') + ' ' + LBnd(F) + Format(' client=%dx%d', [F.ClientWidth, F.ClientHeight]) + ' | ' + Hints('p10f'));
      F.SetBounds(F.Left, F.Top, 250, 150); Settle(1500);
      L('P10 resize ' + BSN[bs] + ' shrunk to 250x150: ' + Geo('p10f') + ' ' + LBnd(F) + Format(' client=%dx%d', [F.ClientWidth, F.ClientHeight]) + ' | ' + Hints('p10f'));
      F.Hide; Settle(600); F.SetBounds(F.Left, F.Top, 360, 200); F.Show; Settle(1500);
      L('P10 resize ' + BSN[bs] + ' hidden, 360x200, shown: ' + Geo('p10f') + ' ' + LBnd(F) + Format(' client=%dx%d', [F.ClientWidth, F.ClientHeight]) + ' | ' + Hints('p10f'));
      Done;
    end;
  end
  else if What = 'full' then
  begin
    F := NewF(bsSizeable); F.Show; Settle(1500); P10Log := '';
    F.WindowState := wsFullScreen; Settle(2000);
    L('P10 full wsFullScreen: ' + Geo('p10f') + ' ' + LBnd(F) + ' ' + XP('p10f', '_NET_WM_STATE') + Ev);
    F.WindowState := wsNormal; Settle(2000);
    L('P10 full back to wsNormal: ' + Geo('p10f') + ' ' + LBnd(F) + ' ' + XP('p10f', '_NET_WM_STATE') + Ev);
    F.WindowState := wsMaximized; Settle(2000);
    L('P10 full wsMaximized: ' + Geo('p10f') + ' ' + LBnd(F) + ' ' + XP('p10f', '_NET_WM_STATE') + Ev);
    F.WindowState := wsFullScreen; Settle(2000);
    L('P10 full maximized to wsFullScreen: ' + Geo('p10f') + ' ' + LBnd(F) + ' ' + XP('p10f', '_NET_WM_STATE') + Ev);
    F.WindowState := wsMaximized; Settle(2000);
    L('P10 full fullscreen to wsMaximized: ' + Geo('p10f') + ' ' + LBnd(F) + ' ' + XP('p10f', '_NET_WM_STATE') + Ev);
    F.WindowState := wsNormal; Settle(2000);
    L('P10 full back to wsNormal: ' + Geo('p10f') + ' ' + LBnd(F) + ' ' + XP('p10f', '_NET_WM_STATE') + Ev);
    Done;
  end;
end;

type
  TP12CC = class(TCustomControl)
  public
    NPaint: Integer;
  protected
    procedure Paint; override;
  end;

procedure TP12CC.Paint;
begin
  Inc(NPaint);
  Canvas.Brush.Color := clWhite; Canvas.FillRect(ClientRect);
end;

var
  P12Chg: Integer;
  P12LabLog: string;

procedure TMain.P12LabDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  P12LabLog := Format('MouseDown x=%d y=%d', [X, Y]);
end;

procedure TMain.P12SbChange(Sender: TObject);
begin
  Inc(P12Chg);
end;

{ p12a: scroll notifications and scroll API (E-NT-01, E-NT-02, A-WIN-09, A-WIN-10) }
procedure TMain.ProbeP12a;
var
  Big: TWinControl;
  CC: TP12CC;
  Kid: TButton;
  UR: TRect;
  XI: TScrollInfo;
  Ok: Boolean;
  Mk: TPanel;
  k: Integer;
  Lab: TLabel;

  procedure ClickLabel(const What: string; RealScrollPos: Integer);
  var
    P: TPoint;
  begin
    P := ClientToScreen(Point(sbox.Left + 2 + Lab.Left + 6, sbox.Top + 2 + 60 - RealScrollPos + 5));
    P12LabLog := 'none';
    Xdo(['mousemove', IntToStr(P.X), IntToStr(P.Y)]); Settle(200);
    Xdo(['click', '1']); Settle(400);
    L(Format('P12A   click on the label (%s): %s', [What, P12LabLog]));
    P := ClientToScreen(Point(sbox.Left + 2 + 20, sbox.Top + 2 + 50));
    P12LabLog := 'none';
    Xdo(['mousemove', IntToStr(P.X), IntToStr(P.Y)]); Settle(200);
    Xdo(['click', '1']); Settle(400);
    L(Format('P12A   click on the panel at box+20,+50 (%s): %s', [What, P12LabLog]));
  end;

  { what is really on screen: the markers are 40 px apart in the scrolled panel, each with its own colour }
  function RealScroll: string;
  var
    O, F: string;
    Img: TFPMemoryImage;
    P: TPoint;
    y, i: Integer;
    Cl: TFPColor;
  begin
    Result := 'none-seen';
    Settle(300);
    F := ExtractFilePath(ParamStr(0)) + 'out/p12shot_' + IntToStr(GetProcessID) + '.png';
    RunCommand('import', ['-window', 'root', F], O);
    Img := TFPMemoryImage.Create(0, 0);
    try
      Img.LoadFromFile(F);
      P := ClientToScreen(Point(sbox.Left + 100, sbox.Top + 3));
      for y := 0 to sbox.Height - 8 do
      begin
        Cl := Img.Colors[P.X, P.Y + y];
        if ((Cl.Red shr 8) = 255) and ((Cl.Blue shr 8) = 0) and ((Cl.Green shr 8) mod 10 = 0) and ((Cl.Green shr 8) >= 10) then
        begin
          i := (Cl.Green shr 8) div 10;
          Result := IntToStr(i * 40 - (y + 3 - 2));
          Break;
        end;
      end;
    finally
      Img.Free; DeleteFile(F);
    end;
  end;

  procedure BoxState(const What: string);
  var
    PB, PS, PF: TPoint;
  begin
    PB := Point(0, 0); PS := Point(0, 0); PF := Point(0, 0);
    LCLIntf.ClientToScreen(Big.Handle, PB); LCLIntf.ClientToScreen(sbox.Handle, PS); LCLIntf.ClientToScreen(Handle, PF);
    PB := sbox.ScreenToClient(ClientToScreen(Point(sbox.Left + 12, sbox.Top + 12)));
    L(Format('P12A   coords %s: ws-origin(sbox)=%d sbox.ClientToScreen(0,0)=%d label.ClientToScreen(0,0)=%d (label.Top=%d) sbox.ScreenToClient(box+12,+12)=%d,%d', [What, PS.Y - PF.Y,
      sbox.ClientToScreen(Point(0, 0)).Y - PF.Y, Lab.ClientToScreen(Point(0, 0)).Y - PF.Y, Lab.Top, PB.X, PB.Y]));
    L(Format('P12A box %s: vpos=%d getscrollpos=%d child.top=%d child-screen-dy=%d real-scroll=%s', [What, sbox.VertScrollBar.Position,
      GetScrollPos(sbox.Handle, SB_VERT), Big.Top, Big.ClientToScreen(Point(0, 0)).Y - sbox.ClientToScreen(Point(0, 0)).Y, RealScroll]));
  end;

  procedure BarState(const What: string);
  begin
    L(Format('P12A bar %s: position=%d changes=%d', [What, sb.Position, P12Chg]));
    P12Chg := 0;
  end;

  procedure Drag(C: TControl; X1, Y1, X2, Y2: Integer);
  var
    A, B: TPoint;
  begin
    A := C.ClientToScreen(Point(X1, Y1)); B := C.ClientToScreen(Point(X2, Y2));
    Xdo(['mousemove', IntToStr(A.X), IntToStr(A.Y)]); Settle(200);
    Xdo(['mousedown', '1']); Settle(200);
    Xdo(['mousemove', IntToStr((A.X + B.X) div 2), IntToStr((A.Y + B.Y) div 2)]); Settle(150);
    Xdo(['mousemove', IntToStr(B.X), IntToStr(B.Y)]); Settle(200);
    Xdo(['mouseup', '1']); Settle(400);
  end;

  procedure RoundTrip(H: HWND; Bar: Integer; const What: string; Mask: Cardinal; AMin, AMax, APage, APos: Integer);
  var
    SI: TScrollInfo;
    R: Integer;
  begin
    FillChar(SI, SizeOf(SI), 0); SI.cbSize := SizeOf(SI); SI.fMask := Mask;
    SI.nMin := AMin; SI.nMax := AMax; SI.nPage := APage; SI.nPos := APos;
    R := SetScrollInfo(H, Bar, SI, True); Settle(250);
    FillChar(SI, SizeOf(SI), 0); SI.cbSize := SizeOf(SI); SI.fMask := SIF_ALL;
    Ok := GetScrollInfo(H, Bar, SI);
    L(Format('P12A info %s set(min=%d max=%d page=%d pos=%d mask=%d) ret=%d -> get ok=%s min=%d max=%d page=%d pos=%d track=%d getscrollpos=%d',
      [What, AMin, AMax, APage, APos, Mask, R, BoolToStr(Ok, True), SI.nMin, SI.nMax, SI.nPage, SI.nPos, SI.nTrackPos, GetScrollPos(H, Bar)]));
  end;

begin
  Big := TWinControl(sbox.Controls[0]);
  sb.OnChange := @P12SbChange;
  for k := 1 to 21 do
  begin
    Mk := TPanel.Create(Self); Mk.Parent := Big; Mk.BevelOuter := bvNone; Mk.Caption := '';
    Mk.SetBounds(80, k * 40, 50, 6); Mk.Color := RGBToColor(255, k * 10, 0);
  end;
  Lab := TLabel.Create(Self); Lab.Parent := sbox; Lab.AutoSize := False; Lab.SetBounds(152, 60, 30, 16); Lab.Caption := 'LL';
  Lab.OnMouseDown := @P12LabDown;
  TPanel(Big).OnMouseDown := @P12LabDown;
  Settle(500);

  L('--- A scrollbox, Tracking=False (default)');
  BoxState('start');
  ClickAt(sbox, 60, 50, '5', 2); BoxState('after wheel down x2');
  ClickAt(sbox, sbox.Width - 6, sbox.Height - 20, '1', 1); BoxState('after click low in the bar');
  sbox.VertScrollBar.Position := 0; Settle(300); BoxState('after Position:=0');
  sbox.VertScrollBar.Position := 100; Settle(300); BoxState('after Position:=100');
  ClickAt(sbox, 60, 50, '4', 1); BoxState('after wheel up x1');
  sbox.VertScrollBar.Position := 0; Settle(300); BoxState('after Position:=0');
  Drag(sbox, sbox.Width - 6, 8, sbox.Width - 6, 40); BoxState('after dragging the thumb down 32px');
  sbox.VertScrollBar.Position := 0; Settle(300); BoxState('after Position:=0');
  L('--- A2 scrollbox, Tracking=True');
  sbox.VertScrollBar.Tracking := True;
  ClickAt(sbox, 60, 50, '5', 2); BoxState('after wheel down x2');
  Drag(sbox, sbox.Width - 6, 12, sbox.Width - 6, 40); BoxState('after dragging the thumb');
  sbox.VertScrollBar.Position := 0; Settle(300); BoxState('after Position:=0');
  sbox.VertScrollBar.Tracking := False;

  L('--- A3 label (not a window) in the scrolled box: where the LCL thinks it is and what a click gives');
  ClickLabel('not scrolled', 0);
  sbox.VertScrollBar.Position := 30; Settle(300); BoxState('after Position:=30');
  ClickLabel('Position=30', 30);
  sbox.VertScrollBar.Position := 0; Settle(300);
  ClickAt(sbox, 60, 50, '5', 1); BoxState('after wheel down x1');
  ClickLabel('wheel, real scroll taken from GetScrollPos', GetScrollPos(sbox.Handle, SB_VERT));
  sbox.VertScrollBar.Position := 0; Settle(300); BoxState('after Position:=0');

  L('--- A4 both bars: can the end of the content be reached');
  k := Big.Width; Big.Width := sbox.Width + 300; Settle(500); 
  L(Format('P12A   both: client=%dx%d box=%dx%d content=%dx%d vrange=%d vpage=%d', [sbox.ClientWidth, sbox.ClientHeight, sbox.Width, sbox.Height, Big.Width, Big.Height,
    sbox.VertScrollBar.Range, sbox.VertScrollBar.Page]));
  LCLIntf.GetClientRect(sbox.Handle, UR);
  L(Format('P12A   both: ws GetClientRect=%s hbar-visible=%s vbar-visible=%s', [RS(UR), BoolToStr(sbox.HorzScrollBar.IsScrollBarVisible, True), BoolToStr(sbox.VertScrollBar.IsScrollBarVisible, True)]));
  sbox.VertScrollBar.Position := 100000; Settle(400); BoxState('both, Position:=100000');
  sbox.VertScrollBar.Position := 0; Settle(300);
  Drag(sbox, sbox.Width - 6, 8, sbox.Width - 6, sbox.Height + 200); BoxState('both, thumb dragged past the end');
  sbox.VertScrollBar.Position := 0; Settle(400); BoxState('V1 both, Position:=0 right after the drag');
  Drag(sbox, sbox.Width - 6, 8, sbox.Width - 6, sbox.Height - 30); BoxState('V2 both, thumb dragged, released inside');
  sbox.VertScrollBar.Position := 0; Settle(400); BoxState('V2 both, Position:=0');
  ClickAt(sbox, 60, 50, '5', 3); BoxState('V3 both, wheel down x3');
  sbox.VertScrollBar.Position := 0; Settle(400); BoxState('V3 both, Position:=0');
  sbox.VertScrollBar.Position := 100000; Settle(400); BoxState('V4 both, Position:=100000');
  sbox.VertScrollBar.Position := 0; Settle(400); BoxState('V4 both, Position:=0');
  Drag(sbox, sbox.Width - 6, 8, sbox.Width - 6, sbox.Height + 200);
  ClickAt(sbox, 60, 50, '5', 3); BoxState('both, then wheel down x3');
  Settle(3000);
  L(Format('P12A   both later: client=%dx%d vpage=%d', [sbox.ClientWidth, sbox.ClientHeight, sbox.VertScrollBar.Page]));
  sbox.VertScrollBar.Position := 0; Settle(300); BoxState('both, Position:=0'); 
  Big.Width := k; Settle(500); BoxState('one bar again');
  L(Format('P12A   one bar: client=%dx%d vpage=%d content=%dx%d', [sbox.ClientWidth, sbox.ClientHeight, sbox.VertScrollBar.Page, Big.Width, Big.Height]));
  sbox.VertScrollBar.Position := 0; Settle(300); BoxState('one bar, Position:=0');

  L('--- A5 the box is resized: is the end of the content (900 high) still the end of the range');
  sbox.Height := sbox.Height + 60; Settle(600);
  sbox.VertScrollBar.Position := 100000; Settle(400);
  L(Format('P12A   taller: box=%dx%d client=%dx%d vpage=%d expected-end=%d', [sbox.Width, sbox.Height, sbox.ClientWidth, sbox.ClientHeight, sbox.VertScrollBar.Page, Big.Height - sbox.ClientHeight]));
  BoxState('taller by 60, Position:=100000');
  sbox.VertScrollBar.Position := 0; Settle(300);
  sbox.Height := sbox.Height - 60; Settle(600);
  sbox.VertScrollBar.Position := 100000; Settle(400);
  L(Format('P12A   back: box=%dx%d client=%dx%d vpage=%d expected-end=%d', [sbox.Width, sbox.Height, sbox.ClientWidth, sbox.ClientHeight, sbox.VertScrollBar.Page, Big.Height - sbox.ClientHeight]));
  BoxState('height back, Position:=100000');
  sbox.VertScrollBar.Position := 0; Settle(300);

  L('--- A6 border: the other BorderStyle');
  L(Format('P12A   border before: style=%d client=%dx%d', [Ord(sbox.BorderStyle), sbox.ClientWidth, sbox.ClientHeight]));
  if sbox.BorderStyle = bsNone then sbox.BorderStyle := bsSingle else sbox.BorderStyle := bsNone;
  Settle(700);
  LCLIntf.GetClientRect(sbox.Handle, UR);
  L(Format('P12A   border after: style=%d client=%dx%d ws=%s vpage=%d', [Ord(sbox.BorderStyle), sbox.ClientWidth, sbox.ClientHeight, RS(UR), sbox.VertScrollBar.Page]));
  sbox.VertScrollBar.Position := 100000; Settle(400); BoxState('border, Position:=100000');
  sbox.VertScrollBar.Position := 0; Settle(300);
  Drag(sbox, sbox.Width - 8, 10, sbox.Width - 8, sbox.Height - 30); BoxState('border, thumb dragged to the end');
  sbox.VertScrollBar.Position := 0; Settle(300); BoxState('border, Position:=0');
  if sbox.BorderStyle = bsNone then sbox.BorderStyle := bsSingle else sbox.BorderStyle := bsNone;
  Settle(700);

  L('--- A7 the native range is made longer than the LCL range (SetScrollInfo called directly)');
  sbox.VertScrollBar.Position := 100000; Settle(400); BoxState('longer, start at the LCL end');
  FillChar(XI, SizeOf(XI), 0); XI.cbSize := SizeOf(XI); XI.fMask := SIF_RANGE or SIF_PAGE;
  XI.nMin := 0; XI.nMax := sbox.VertScrollBar.Range + 100; XI.nPage := sbox.VertScrollBar.Page;
  LCLIntf.SetScrollInfo(sbox.Handle, SB_VERT, XI, True); Settle(500);
  L(Format('P12A   longer: lcl range=%d page=%d, native max given=%d', [sbox.VertScrollBar.Range, sbox.VertScrollBar.Page, XI.nMax]));
  ClickAt(sbox, 60, 50, '5', 3); Settle(3000); BoxState('longer, wheel down x3 from the LCL end');
  Drag(sbox, sbox.Width - 8, sbox.Height - 30, sbox.Width - 8, sbox.Height + 200); Settle(400); BoxState('longer, thumb dragged past the end');
  sbox.VertScrollBar.Position := 0; Settle(400); BoxState('longer, Position:=0');
  ClickAt(sbox, 60, 50, '5', 1); Settle(400); BoxState('longer, wheel down x1');
  XI.nMax := sbox.VertScrollBar.Range;
  LCLIntf.SetScrollInfo(sbox.Handle, SB_VERT, XI, True); Settle(500);
  sbox.VertScrollBar.Position := 100000; Settle(400); BoxState('range back, Position:=100000');
  sbox.VertScrollBar.Position := 0; Settle(400); BoxState('range back, Position:=0');

  L('--- B TScrollBar (max 100, page 10, large 10)');
  P12Chg := 0;
  ClickAt(sb, 250, 9, '1', 1); BarState('click right part of the trough');
  ClickAt(sb, 60, 9, '1', 1); BarState('click left part of the trough');
  ClickAt(sb, 150, 9, '5', 1); BarState('wheel down x1');
  sb.Position := 0; Settle(300); BarState('Position:=0');
  Drag(sb, 12, 9, 112, 9); BarState('drag the thumb right 100px');
  sb.Position := 50; Settle(300); BarState('Position:=50');

  L('--- C SetScrollInfo -> GetScrollInfo');
  CC := TP12CC.Create(Self); CC.Parent := Self; CC.SetBounds(230, 320, 200, 100); CC.HandleNeeded; Settle(400);
  ShowScrollBar(CC.Handle, SB_VERT, True); ShowScrollBar(CC.Handle, SB_HORZ, True); Settle(300);
  RoundTrip(CC.Handle, SB_VERT, 'cc vert all', SIF_ALL, 0, 100, 10, 20);
  RoundTrip(CC.Handle, SB_VERT, 'cc vert pos past end', SIF_ALL, 0, 1000, 50, 990);
  RoundTrip(CC.Handle, SB_VERT, 'cc vert min 5', SIF_ALL, 5, 50, 0, 7);
  RoundTrip(CC.Handle, SB_VERT, 'cc vert page over range', SIF_ALL, 0, 10, 50, 3);
  RoundTrip(CC.Handle, SB_VERT, 'cc vert range again', SIF_RANGE or SIF_PAGE, 0, 300, 30, 0);
  RoundTrip(CC.Handle, SB_VERT, 'cc vert pos only', SIF_POS, 0, 0, 0, 120);
  RoundTrip(CC.Handle, SB_HORZ, 'cc horz all', SIF_ALL, 0, 400, 40, 60);
  RoundTrip(CC.Handle, SB_VERT, 'cc partial: all, big page', SIF_ALL, 0, 1000, 800, 0);
  RoundTrip(CC.Handle, SB_VERT, 'cc partial: page only 500', SIF_PAGE, 0, 0, 500, 0);
  RoundTrip(CC.Handle, SB_VERT, 'cc partial: pos only past end', SIF_POS, 0, 0, 0, 10000);
  Settle(400); L(Format('P12A info cc partial: later getscrollpos=%d', [GetScrollPos(CC.Handle, SB_VERT)]));
  RoundTrip(CC.Handle, SB_VERT, 'cc partial: range only 0..900', SIF_RANGE, 0, 900, 0, 0);
  RoundTrip(CC.Handle, SB_VERT, 'cc partial: range only 0..60, below the page', SIF_RANGE, 0, 60, 0, 0);
  RoundTrip(CC.Handle, SB_VERT, 'cc partial: range only 0..900 again', SIF_RANGE, 0, 900, 0, 0);
  RoundTrip(CC.Handle, SB_VERT, 'cc partial: pos only past end', SIF_POS, 0, 0, 0, 10000);
  Settle(400); L(Format('P12A info cc partial: later getscrollpos=%d', [GetScrollPos(CC.Handle, SB_VERT)]));
  RoundTrip(sb.Handle, SB_CTL, 'scrollbar ctl all', SIF_ALL, 0, 200, 20, 40);
  L(Format('P12A info scrollbar after: Min=%d Max=%d PageSize=%d Position=%d', [sb.Min, sb.Max, sb.PageSize, sb.Position]));

  L('--- D ScrollWindowEx');
  Kid := TButton.Create(Self); Kid.Parent := CC; Kid.SetBounds(10, 10, 60, 24); Kid.Caption := 'kid'; Settle(500);
  CC.NPaint := 0; UR := Rect(-1, -1, -1, -1);
  Ok := ScrollWindowEx(CC.Handle, 0, 5, nil, nil, 0, @UR, SW_INVALIDATE); Settle(400);
  L(Format('P12A swx dy=5 SW_INVALIDATE: ret=%s update=%s paints=%d kid=%d,%d kid-screen=%d,%d', [BoolToStr(Ok, True), RS(UR), CC.NPaint, Kid.Left, Kid.Top,
    Kid.ClientToScreen(Point(0, 0)).X - CC.ClientToScreen(Point(0, 0)).X, Kid.ClientToScreen(Point(0, 0)).Y - CC.ClientToScreen(Point(0, 0)).Y]));
  CC.NPaint := 0; UR := Rect(-1, -1, -1, -1);
  Ok := ScrollWindowEx(CC.Handle, 0, 5, nil, nil, 0, @UR, SW_INVALIDATE or SW_SCROLLCHILDREN); Settle(400);
  L(Format('P12A swx dy=5 SW_INVALIDATE+SW_SCROLLCHILDREN: ret=%s update=%s paints=%d kid=%d,%d kid-screen=%d,%d', [BoolToStr(Ok, True), RS(UR), CC.NPaint, Kid.Left, Kid.Top,
    Kid.ClientToScreen(Point(0, 0)).X - CC.ClientToScreen(Point(0, 0)).X, Kid.ClientToScreen(Point(0, 0)).Y - CC.ClientToScreen(Point(0, 0)).Y]));
  CC.NPaint := 0; UR := Rect(-1, -1, -1, -1);
  Ok := ScrollWindowEx(CC.Handle, -7, 0, nil, nil, 0, @UR, SW_SCROLLCHILDREN); Settle(400);
  L(Format('P12A swx dx=-7 SW_SCROLLCHILDREN: ret=%s update=%s paints=%d kid=%d,%d kid-screen=%d,%d', [BoolToStr(Ok, True), RS(UR), CC.NPaint, Kid.Left, Kid.Top,
    Kid.ClientToScreen(Point(0, 0)).X - CC.ClientToScreen(Point(0, 0)).X, Kid.ClientToScreen(Point(0, 0)).Y - CC.ClientToScreen(Point(0, 0)).Y]));
  CC.NPaint := 0;
  Ok := ScrollWindowEx(CC.Handle, 0, 0, nil, nil, 0, nil, SW_INVALIDATE); Settle(300);
  L(Format('P12A swx 0,0: ret=%s paints=%d', [BoolToStr(Ok, True), CC.NPaint]));
end;

{ ---- P12-b: menus ---- }
var
  P12bLog: string = '';
  P12bMenu: TMainMenu = nil;
  P12bAdded: Boolean = False;

var
  P12bRename: Boolean = False;
  P12bSwap: Integer = 0;
  P12bMenu2: TMainMenu = nil;

var
  P12cLog: TStringList = nil;
  P12cEv: string = '';

const
  P12cCol: array[0..5] of TColor = (clRed, clLime, clBlue, clYellow, clFuchsia, clAqua);

procedure TMain.P12cDraw(Control: TWinControl; Index: Integer; ARect: TRect; State: TOwnerDrawState);
var
  S: string;
  St: TOwnerDrawStateType;
  Cv: TCanvas;
begin
  S := '';
  for St := Low(TOwnerDrawStateType) to High(TOwnerDrawStateType) do
    if St in State then S := S + Copy(GetEnumName(TypeInfo(TOwnerDrawStateType), Ord(St)), 3, 99) + ' ';
  S := Format('%s[%d] %dx%d@%d,%d %s', [Control.Name, Index, ARect.Right - ARect.Left, ARect.Bottom - ARect.Top, ARect.Left, ARect.Top, Trim(S)]);
  if (P12cLog <> nil) and (P12cLog.IndexOf(S) < 0) then P12cLog.Add(S);
  if Control is TCustomComboBox then Cv := TComboBox(Control).Canvas
  else Cv := TListBox(Control).Canvas;
  if Index < 0 then Exit;
  if odSelected in State then Cv.Brush.Color := clBlack
  else Cv.Brush.Color := P12cCol[Index mod 6];
  Cv.FillRect(ARect);
end;

procedure TMain.P12cMeasure(Control: TWinControl; Index: Integer; var AHeight: Integer);
var
  S: string;
begin
  S := Format('%s measure[%d] in=%d', [Control.Name, Index, AHeight]);
  if (P12cLog <> nil) and (P12cLog.IndexOf(S) < 0) then P12cLog.Add(S);
  AHeight := 16 + 8 * Index;
end;

var
  P12cBad: string = '';

procedure TMain.P12cMeasureObj(Control: TWinControl; Index: Integer; var AHeight: Integer);
var
  QL: TListBox;
begin
  QL := TListBox(Control);
  if (Index < 0) or (Index >= QL.Items.Count) then
    P12cBad := P12cBad + Format('idx%d/count%d ', [Index, QL.Items.Count])
  else if QL.Items.Objects[Index] = nil then
    P12cBad := P12cBad + Format('nil@%d(%s) ', [Index, QL.Items[Index]])
  else if PtrUInt(QL.Items.Objects[Index]) <> PtrUInt(1000 + StrToIntDef(Copy(QL.Items[Index], 2, 9), -1)) then
    P12cBad := P12cBad + Format('obj%d@%d(%s) ', [PtrUInt(QL.Items.Objects[Index]), Index, QL.Items[Index]]);
  AHeight := 18;
end;

procedure TMain.P12cPanel(StatusBar: TStatusBar; Panel: TStatusPanel; const Rect: TRect);
var
  S: string;
begin
  S := Format('panel[%d] %dx%d@%d,%d', [Panel.Index, Rect.Right - Rect.Left, Rect.Bottom - Rect.Top, Rect.Left, Rect.Top]);
  if (P12cLog <> nil) and (P12cLog.IndexOf(S) < 0) then P12cLog.Add(S);
  StatusBar.Canvas.Brush.Color := clRed;
  StatusBar.Canvas.FillRect(Rect);
end;

procedure TMain.P12cEvt(Sender: TObject);
begin
  P12cEv := P12cEv + TComponent(Sender).Name + ' ';
end;

procedure TMain.ProbeP12c;
var
  qf, qv, qd, qs: TListBox;
  qc, qc2: TCheckListBox;
  qe: TComboBox;
  qsb: TStatusBar;
  qed: TEdit;
  Img: TFPMemoryImage;
  i: Integer;
  S: string;
  ShotNo: Integer = 0;
  F2: TForm;

  procedure Shot;
  var
    O, F: string;
  begin
    Settle(400);
    FreeAndNil(Img);
    F := ExtractFilePath(ParamStr(0)) + 'out/p12cshot_' + IntToStr(GetProcessID) + '.png';
    RunCommand('import', ['-window', 'root', F], O);
    Img := TFPMemoryImage.Create(0, 0);
    Img.LoadFromFile(F);
    Inc(ShotNo);
    if GetEnvironmentVariable('P12CKEEP') <> '' then
      RenameFile(F, ExtractFilePath(ParamStr(0)) + 'out/' + GetEnvironmentVariable('P12CKEEP') + '_' + IntToStr(ShotNo) + '.png')
    else
      DeleteFile(F);
  end;

  { the colour of the screen pixel at client (X,Y) of C, as a name }
  function Px(C: TWinControl; X, Y: Integer): string;
  var
    P: TPoint;
    Cl: TFPColor;
    r, g, b: Integer;
  begin
    P := C.ClientToScreen(Point(X, Y));
    if (P.X < 0) or (P.Y < 0) or (P.X >= Img.Width) or (P.Y >= Img.Height) then Exit('out');
    Cl := Img.Colors[P.X, P.Y];
    r := Cl.Red shr 8; g := Cl.Green shr 8; b := Cl.Blue shr 8;
    if (r > 200) and (g < 60) and (b < 60) then Result := 'red'
    else if (r < 60) and (g > 200) and (b < 60) then Result := 'lime'
    else if (r < 60) and (g < 60) and (b > 200) then Result := 'blue'
    else if (r > 200) and (g > 200) and (b < 60) then Result := 'yellow'
    else if (r > 200) and (g < 60) and (b > 200) then Result := 'fuchsia'
    else if (r < 60) and (g > 200) and (b > 200) then Result := 'aqua'
    else if (r < 30) and (g < 30) and (b < 30) then Result := 'black'
    else Result := Format('#%.2x%.2x%.2x', [r, g, b]);
  end;

  function Col(C: TWinControl; X: Integer; const Ys: array of Integer): string;
  var
    k: Integer;
  begin
    Result := '';
    for k := 0 to High(Ys) do Result := Result + Format('y%d=%s ', [Ys[k], Px(C, X, Ys[k])]);
    Result := Trim(Result);
  end;

  procedure Dump(const What: string);
  begin
    Settle(300);
    P12cLog.Sort;
    L('P12C ' + What + ': ' + StringReplace(Trim(P12cLog.Text), LineEnding, ' | ', [rfReplaceAll]));
    P12cLog.Clear;
  end;

  function Rects(B: TCustomListBox): string;
  var
    k: Integer;
    R: TRect;
  begin
    Result := '';
    for k := 0 to B.Items.Count - 1 do
    begin
      R := B.ItemRect(k);
      Result := Result + Format('%d:%d..%d ', [k, R.Top, R.Bottom]);
      if k >= 5 then Break;
    end;
    Result := Trim(Result);
  end;

  function MkList(const AName: string; AStyle: TListBoxStyle; X, N: Integer): TListBox;
  var
    k: Integer;
  begin
    Result := TListBox.Create(Self); Result.Name := AName; Result.SetBounds(X, 10, 150, 130);
    Result.Style := AStyle; Result.ItemHeight := 24;
    for k := 0 to N - 1 do Result.Items.Add(Chr(Ord('a') + k) + Chr(Ord('a') + k));
    Result.OnClick := @P12cEvt;
  end;

begin
  Img := nil;
  P12cLog := TStringList.Create;
  SetBounds(40, 40, 700, 400);
  qed := TEdit.Create(Self); qed.SetBounds(10, 200, 100, 28); qed.Parent := Self;
  qf := MkList('qf', lbOwnerDrawFixed, 10, 5); qf.OnDrawItem := @P12cDraw; qf.Parent := Self;
  qv := MkList('qv', lbOwnerDrawVariable, 170, 4); qv.OnDrawItem := @P12cDraw; qv.OnMeasureItem := @P12cMeasure; qv.Parent := Self;
  qd := MkList('qd', lbOwnerDrawFixed, 490, 3); qd.Parent := Self;
  qc := TCheckListBox.Create(Self); qc.Name := 'qc'; qc.SetBounds(330, 10, 150, 130); qc.Style := lbOwnerDrawFixed; qc.ItemHeight := 24;
  qc.Items.Add('aa'); qc.Items.Add('bb'); qc.Items.Add('cc'); qc.OnDrawItem := @P12cDraw; qc.OnClick := @P12cEvt; qc.OnClickCheck := @P12cEvt; qc.Parent := Self;
  qe := TComboBox.Create(Self); qe.Name := 'qe'; qe.SetBounds(10, 150, 150, 28); qe.Style := csOwnerDrawEditableFixed; qe.ItemHeight := 22;
  qe.Items.Add('aa'); qe.Items.Add('bb'); qe.Items.Add('cc'); qe.OnDrawItem := @P12cDraw; qe.Parent := Self;
  qsb := TStatusBar.Create(Self); qsb.Name := 'qsb'; qsb.SimplePanel := False; qsb.Parent := Self;
  with qsb.Panels.Add do begin Width := 80; Text := 'p0'; end;
  with qsb.Panels.Add do begin Width := 80; Style := psOwnerDraw; Text := 'p1'; end;
  with qsb.Panels.Add do begin Width := 80; Text := 'p2'; end;
  qsb.OnDrawPanel := @P12cPanel;
  ActiveControl := qed;
  Settle(800);

  L('--- A the first paint (nothing selected, the edit has the focus)');
  Dump('A draws');
  Shot;
  L('P12C A qf pixels at x=40: ' + Col(qf, 40, [12, 36, 60, 84, 108]) + '; rects ' + Rects(qf) + '; ItemHeight=' + IntToStr(qf.ItemHeight));
  L('P12C A qv pixels at x=40: ' + Col(qv, 40, [8, 28, 56, 90]) + '; rects ' + Rects(qv));
  L('P12C A qc pixels at x=100: ' + Col(qc, 100, [12, 36, 60]) + ' at x=8: ' + Col(qc, 8, [12]) + '; rects ' + Rects(qc));
  L('P12C A qd (no OnDrawItem) row 0 ' + Format('non-white pixels=%d', [0]) + ' pixel at x=100,y=12: ' + Px(qd, 100, 12) + '; rects ' + Rects(qd));
  S := '';
  for i := 2 to 40 do if Px(qd, i, 12) <> Px(qd, 100, 12) then S := S + 'x';
  L('P12C A qd text pixels on row 0 (x 2..40 differing from the background): ' + IntToStr(Length(S)));
  L('P12C A qsb height=' + IntToStr(qsb.Height) + ' panel pixels at y=' + IntToStr(qsb.ClientHeight div 2) + ': x40=' + Px(qsb, 40, qsb.ClientHeight div 2) + ' x120=' + Px(qsb, 120, qsb.ClientHeight div 2) + ' x200=' + Px(qsb, 200, qsb.ClientHeight div 2));
  L('P12C A qe closed: pixel x=30,y=14: ' + Px(qe, 30, 14));

  L('--- B click on qf at y=60 (item 2), then Down');
  P12cEv := '';
  ClickAt(qf, 40, 60, '1', 1); Settle(300);
  L('P12C B after the click: ItemIndex=' + IntToStr(qf.ItemIndex) + ' events=[' + Trim(P12cEv) + '] ItemAtPos(40,60)=' + IntToStr(qf.ItemAtPos(Point(40, 60), True)));
  Dump('B draws');
  Shot;
  L('P12C B qf pixels: ' + Col(qf, 40, [12, 36, 60, 84, 108]));
  qf.OnKeyDown := @KLogDown;
  Xdo(['key', 'Down']); Settle(300);
  L('P12C B after Down: ItemIndex=' + IntToStr(qf.ItemIndex) + ' Focused=' + BoolToStr(qf.Focused, True));
  Dump('B draws after Down');
  Shot;
  L('P12C B qf pixels: ' + Col(qf, 40, [12, 36, 60, 84, 108]));

  L('--- C qv (variable height 16,24,32,40): click at y=50 (item 2 when the heights are used)');
  P12cEv := '';
  ClickAt(qv, 40, 50, '1', 1); Settle(300);
  L('P12C C ItemIndex=' + IntToStr(qv.ItemIndex) + ' events=[' + Trim(P12cEv) + '] ItemAtPos(40,50)=' + IntToStr(qv.ItemAtPos(Point(40, 50), True)));
  Dump('C draws');
  Shot;
  L('P12C C qv pixels: ' + Col(qv, 40, [8, 28, 56, 90]));

  L('--- D qc (check list): click the box of row 0, then the text of row 1');
  P12cEv := '';
  ClickAt(qc, 10, 12, '1', 1); Settle(300);
  L('P12C D after the box: Checked[0]=' + BoolToStr(qc.Checked[0], True) + ' ItemIndex=' + IntToStr(qc.ItemIndex) + ' events=[' + Trim(P12cEv) + ']');
  P12cEv := '';
  ClickAt(qc, 100, 36, '1', 1); Settle(300);
  L('P12C D after the text: Checked[1]=' + BoolToStr(qc.Checked[1], True) + ' ItemIndex=' + IntToStr(qc.ItemIndex) + ' events=[' + Trim(P12cEv) + ']');
  Dump('D draws');
  Shot;
  L('P12C D qc pixels at x=100: ' + Col(qc, 100, [12, 36, 60]) + ' at x=8: ' + Col(qc, 8, [12, 36]));

  L('--- E qe (editable owner-drawn combo): dropped down');
  ActiveControl := qe; Settle(200); P12cLog.Clear;
  qe.DroppedDown := True; Settle(600);
  Dump('E draws while dropped');
  Shot;
  L('P12C E pixels below the combo at x=60: ' + Col(qe, 60, [50, 72, 94]));
  qe.DroppedDown := False; Settle(300);
  Xdo(['key', 'Escape']); Settle(300);
  qe.ItemIndex := 1; Settle(300);
  L('P12C E ItemIndex := 1: Text=' + qe.Text);
  Dump('E draws after ItemIndex');

  L('--- F changes at run time');
  ActiveControl := qed; Settle(200); P12cLog.Clear;
  qf.Items.Add('ff'); Settle(300);
  Dump('F qf item added');
  qf.ItemHeight := 16; Settle(400);
  Dump('F qf ItemHeight := 16');
  Shot;
  L('P12C F qf pixels at x=40: ' + Col(qf, 40, [8, 24, 40, 56]) + '; rects ' + Rects(qf));
  for i := 0 to 19 do qf.Items.Add('n' + IntToStr(i));
  Settle(300); P12cLog.Clear;
  qf.TopIndex := 10; Settle(400);
  L('P12C F TopIndex := 10 with 26 items: TopIndex=' + IntToStr(qf.TopIndex) + ' ItemRect(10).Top=' + IntToStr(qf.ItemRect(10).Top));
  Dump('F draws after TopIndex');
  Shot;
  L('P12C F qf pixels at x=40: ' + Col(qf, 40, [8, 24, 40]));
  qf.Enabled := False; Settle(400); P12cLog.Clear; qf.Invalidate; Settle(300);
  Dump('F qf disabled');
  qf.Enabled := True;
  qv.Style := lbStandard; Settle(500); P12cLog.Clear; qv.Invalidate; Settle(300);
  Dump('F qv Style := lbStandard (no draws expected)');
  Shot;
  L('P12C F qv pixels: ' + Col(qv, 40, [8, 28, 56]) + '; rects ' + Rects(qv));
  qd.Style := lbStandard; Settle(300);
  qd.OnDrawItem := @P12cDraw; qd.Style := lbOwnerDrawFixed; Settle(500);
  Dump('F qd Style := lbOwnerDrawFixed at run time');
  Shot;
  L('P12C F qd pixels: ' + Col(qd, 40, [12, 36, 60]));
  qsb.Panels[1].Width := 120; Settle(400);
  Dump('F qsb panel 1 width := 120');
  qsb.Invalidate; Settle(300);
  Dump('F qsb Invalidate');

  L('--- G keyboard in a standard list and in the owner-drawn one (click row 0, Down, Down)');
  qs := MkList('qs', lbStandard, 10, 4); qs.ItemHeight := 0; qs.SetBounds(520, 150, 150, 90); qs.Parent := Self; Settle(400);
  ClickAt(qs, 40, 8, '1', 1); Settle(300);
  S := 'click=' + IntToStr(qs.ItemIndex);
  Xdo(['key', 'Down']); Settle(300); S := S + ' Down=' + IntToStr(qs.ItemIndex);
  Xdo(['key', 'Down']); Settle(300); S := S + ' Down=' + IntToStr(qs.ItemIndex);
  L('P12C G standard: ' + S);
  qd.OnKeyDown := nil;
  ClickAt(qd, 40, 8, '1', 1); Settle(300);
  S := 'click=' + IntToStr(qd.ItemIndex);
  Xdo(['key', 'Down']); Settle(300); S := S + ' Down=' + IntToStr(qd.ItemIndex);
  Xdo(['key', 'Down']); Settle(300); S := S + ' Down=' + IntToStr(qd.ItemIndex);
  L('P12C G owner-drawn: ' + S);
  P12cLog.Clear; Shot;
  L('P12C G qd pixels: ' + Col(qd, 40, [12, 36, 60]));

  L('--- H the default drawing (no OnDrawItem) of a selected row; 1000 items; two columns; multi-select');
  qd.OnDrawItem := nil; qd.ItemIndex := 1; qd.Invalidate; ActiveControl := qed; Settle(400);
  Shot;
  S := '';
  for i := 2 to 40 do if Px(qd, i, 36) <> Px(qd, 100, 36) then S := S + 'x';
  L('P12C H qd default drawing: row 1 background at x=100: ' + Px(qd, 100, 36) + ', text pixels on it: ' + IntToStr(Length(S)) + '; row 0 background: ' + Px(qd, 100, 12));
  qv.Free; qv := nil;
  qs.Free; qs := nil;
  P12cLog.Clear;
  qs := MkList('qf2', lbOwnerDrawFixed, 170, 0); qs.OnDrawItem := @P12cDraw;
  qs.Items.BeginUpdate;
  for i := 0 to 999 do qs.Items.Add('i' + IntToStr(i));
  qs.Items.EndUpdate;
  qs.Parent := Self; Settle(800);
  L('P12C H 1000 items in a 130 high list (ItemHeight 24): distinct items drawn at first=' + IntToStr(P12cLog.Count));
  P12cLog.Clear; qs.TopIndex := 500; Settle(600);
  i := P12cLog.Count;
  Shot;
  L('P12C H TopIndex := 500: TopIndex=' + IntToStr(qs.TopIndex) + ' items drawn=' + IntToStr(i) + ' pixels ' + Col(qs, 40, [12, 36]) + ' ItemRect(500).Top=' + IntToStr(qs.ItemRect(500).Top));
  qs.Free; qs := nil;
  P12cLog.Clear;
  qs := MkList('qg', lbOwnerDrawFixed, 170, 0); qs.OnDrawItem := @P12cDraw; qs.Columns := 2;
  for i := 0 to 5 do qs.Items.Add('g' + IntToStr(i));
  qs.Parent := Self; Settle(600);
  Dump('H two columns');
  Shot;
  L('P12C H two columns: pixels at y=12: x20=' + Px(qs, 20, 12) + ' x100=' + Px(qs, 100, 12) + '; at y=36: x20=' + Px(qs, 20, 36) + ' x100=' + Px(qs, 100, 36) + '; ItemRect(1)=' + RS(qs.ItemRect(1)));
  qs.Free; qs := nil;
  P12cLog.Clear;
  qs := MkList('qm', lbOwnerDrawFixed, 170, 4); qs.OnDrawItem := @P12cDraw; qs.MultiSelect := True;
  qs.Parent := Self; Settle(400);
  qs.Selected[0] := True; qs.Selected[2] := True; Settle(400);
  Shot;
  L('P12C H multi-select 0 and 2: pixels ' + Col(qs, 40, [12, 36, 60, 84]) + ' SelCount=' + IntToStr(qs.SelCount));

  L('--- M OnMeasureItem that reads Items.Objects while items are inserted, deleted, moved (each item i carries object 1000+i)');
  qs.Free; qs := nil;
  qs := MkList('qo', lbOwnerDrawVariable, 170, 0); qs.OnDrawItem := @P12cDraw; qs.OnMeasureItem := @P12cMeasureObj;
  for i := 0 to 5 do qs.Items.AddObject('o' + IntToStr(i), TObject(PtrUInt(1000 + i)));
  qs.Parent := Self; Settle(500);
  L('P12C M after show: bad=[' + Trim(P12cBad) + ']'); P12cBad := '';
  qs.Items.InsertObject(0, 'o50', TObject(PtrUInt(1050))); Settle(300);
  L('P12C M InsertObject(0): bad=[' + Trim(P12cBad) + ']'); P12cBad := '';
  qs.Items.Delete(1); Settle(300);
  L('P12C M Delete(1): bad=[' + Trim(P12cBad) + ']'); P12cBad := '';
  qs.Items.Move(0, 3); Settle(300);
  L('P12C M Move(0,3): bad=[' + Trim(P12cBad) + ']'); P12cBad := '';
  qs.Items.Exchange(0, 2); Settle(300);
  L('P12C M Exchange(0,2): bad=[' + Trim(P12cBad) + ']'); P12cBad := '';
  qs.Items[1] := 'o' + Copy(qs.Items[1], 2, 9); Settle(300);
  L('P12C M Items[1] := same text: bad=[' + Trim(P12cBad) + ']'); P12cBad := '';
  qs.Sorted := True; Settle(300);
  L('P12C M Sorted := True: bad=[' + Trim(P12cBad) + ']'); P12cBad := '';
  qs.Items.AddObject('o07', TObject(PtrUInt(1007))); Settle(300);
  L('P12C M AddObject into the sorted list: bad=[' + Trim(P12cBad) + ']'); P12cBad := '';
  qs.Free; qs := nil;
  P12cLog.Clear;
  qc2 := TCheckListBox.Create(Self); qc2.Name := 'qk'; qc2.SetBounds(170, 10, 150, 130); qc2.Style := lbOwnerDrawFixed; qc2.ItemHeight := 24; qc2.Columns := 2;
  for i := 0 to 3 do qc2.Items.Add('k' + IntToStr(i));
  qc2.OnDrawItem := @P12cDraw; qc2.Parent := Self; Settle(500);
  Dump('M check list with two columns');
  qc2.Columns := 0; Settle(400); P12cLog.Clear;
  qc2.ItemEnabled[1] := False; Settle(400);
  Dump('M check list ItemEnabled[1] := False');
  qc2.Free;

  L('--- J the combo list again after ItemIndex := 1; ItemHeight := 30');
  ActiveControl := qe; Settle(200); P12cLog.Clear;
  qe.DroppedDown := True; Settle(600);
  Dump('J draws while dropped');
  Shot;
  L('P12C J pixels below the combo at x=60: ' + Col(qe, 60, [50, 72, 94]));
  qe.DroppedDown := False; Settle(300);
  qe.Style := csDropDown; Settle(400); P12cLog.Clear;
  qe.DroppedDown := True; Settle(600);
  Dump('J Style := csDropDown (no draws expected)');
  qe.DroppedDown := False; Settle(300);
  qe.OnMeasureItem := @P12cMeasure; P12cLog.Clear; qe.Style := csOwnerDrawEditableVariable; Settle(400);
  qe.DroppedDown := True; Settle(600);
  Dump('J Style := csOwnerDrawEditableVariable');
  qe.DroppedDown := False; Settle(300);
  qe.Style := csOwnerDrawEditableFixed; Settle(400);
  qe.ItemHeight := 30; Settle(400); P12cLog.Clear;
  qe.DroppedDown := True; Settle(600);
  Dump('J fixed again, ItemHeight := 30');
  qe.DroppedDown := False; Settle(300);
  qe.DroppedDown := True; Settle(500); P12cLog.Clear;
  qe.ItemHeight := 0; Settle(500);
  Dump('J ItemHeight := 0 while the list is open');
  qe.DroppedDown := False; Settle(300);

  L('--- K a status bar whose only panel is owner-drawn, on a second form');
  F2 := TForm.CreateNew(Application); F2.SetBounds(760, 40, 300, 150);
  qsb := TStatusBar.Create(F2); qsb.Name := 'sb2'; qsb.SimplePanel := False; qsb.Parent := F2;
  with qsb.Panels.Add do begin Width := 100; Style := psOwnerDraw; end;
  qsb.OnDrawPanel := @P12cPanel;
  P12cLog.Clear;
  F2.Show; Settle(600);
  Dump('K draws');
  L('P12C K status bar height=' + IntToStr(qsb.Height) + ' form client height=' + IntToStr(F2.ClientHeight));
  qsb.Panels[0].Style := psText; qsb.Panels[0].Text := 'tt'; Settle(400); P12cLog.Clear; qsb.Invalidate; Settle(300);
  Dump('K panel back to psText (no draws expected)');
  qsb.Panels[0].Style := psOwnerDraw; Settle(400);
  Dump('K panel psOwnerDraw again');
  qsb.SimplePanel := True; qsb.SimpleText := 'simple'; Settle(400); P12cLog.Clear; qsb.Invalidate; Settle(300);
  Dump('K SimplePanel (no draws expected)');
  F2.Free;

  L('--- K2 text panels given before the form is shown (nothing touches them afterwards)');
  F2 := TForm.CreateNew(Application); F2.SetBounds(760, 40, 300, 150);
  qsb := TStatusBar.Create(F2); qsb.Name := 'sb3'; qsb.SimplePanel := False; qsb.Parent := F2;
  with qsb.Panels.Add do begin Width := 100; Text := 'WWWW'; end;
  with qsb.Panels.Add do begin Width := 100; Text := 'MMMM'; end;
  F2.Show; Settle(600);
  Shot;
  S := '';
  for i := 2 to 90 do if Px(qsb, i, qsb.ClientHeight div 2) <> Px(qsb, 96, qsb.ClientHeight div 2) then S := S + 'x';
  L('P12C K2 text pixels of panel 0 on its middle line: ' + IntToStr(Length(S)));
  F2.Free;
  FreeAndNil(Img);
end;

type
  TP12dEdit = class(TEdit)
    procedure LMCut(var M: TLMessage); message LM_CUT;
    procedure LMCopy(var M: TLMessage); message LM_COPY;
    procedure LMPaste(var M: TLMessage); message LM_PASTE;
  end;
  TP12dMemo = class(TMemo)
    procedure LMCut(var M: TLMessage); message LM_CUT;
    procedure LMCopy(var M: TLMessage); message LM_COPY;
    procedure LMPaste(var M: TLMessage); message LM_PASTE;
  end;
  TP12dCombo = class(TComboBox)
    procedure LMCut(var M: TLMessage); message LM_CUT;
    procedure LMCopy(var M: TLMessage); message LM_COPY;
    procedure LMPaste(var M: TLMessage); message LM_PASTE;
  end;

var
  P12dEv: string = '';
  P12dChg: Integer = 0;

procedure TP12dEdit.LMCut(var M: TLMessage); begin P12dEv := P12dEv + Name + ':CUT '; inherited; end;
procedure TP12dEdit.LMCopy(var M: TLMessage); begin P12dEv := P12dEv + Name + ':COPY '; inherited; end;
procedure TP12dEdit.LMPaste(var M: TLMessage); begin P12dEv := P12dEv + Name + ':PASTE '; inherited; end;
procedure TP12dMemo.LMCut(var M: TLMessage); begin P12dEv := P12dEv + Name + ':CUT '; inherited; end;
procedure TP12dMemo.LMCopy(var M: TLMessage); begin P12dEv := P12dEv + Name + ':COPY '; inherited; end;
procedure TP12dMemo.LMPaste(var M: TLMessage); begin P12dEv := P12dEv + Name + ':PASTE '; inherited; end;
procedure TP12dCombo.LMCut(var M: TLMessage); begin P12dEv := P12dEv + Name + ':CUT '; inherited; end;
procedure TP12dCombo.LMCopy(var M: TLMessage); begin P12dEv := P12dEv + Name + ':COPY '; inherited; end;
procedure TP12dCombo.LMPaste(var M: TLMessage); begin P12dEv := P12dEv + Name + ':PASTE '; inherited; end;

var
  P12dChgText: string = '';

procedure TMain.P12dChange(Sender: TObject);
begin
  Inc(P12dChg);
  if Sender is TCustomEdit then
    P12dChgText := P12dChgText + '[' + StringReplace(TCustomEdit(Sender).Text, LineEnding, '|', [rfReplaceAll]) + ']'
  else if Sender is TComboBox then
    P12dChgText := P12dChgText + '[' + TComboBox(Sender).Text + ']';
end;

procedure TMain.P12eDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  P12dEv := P12dEv + 'Down:' + TComponent(Sender).Name + ' ';
end;

procedure TMain.P12eMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
var
  T: string;
begin
  if ssLeft in Shift then T := 'MoveL:' else T := 'Move:';
  T := T + TComponent(Sender).Name + ' ';
  if (Length(P12dEv) < Length(T)) or (Copy(P12dEv, Length(P12dEv) - Length(T) + 1, Length(T)) <> T) then
    P12dEv := P12dEv + T;
end;

procedure TMain.P12eDrop(Sender: TObject; const FileNames: array of string);
begin
  if Length(FileNames) > 0 then
    P12dEv := P12dEv + Format('Drop(%d:%s) ', [Length(FileNames), FileNames[0]])
  else
    P12dEv := P12dEv + 'Drop(0) ';
end;

var
  P12eModal: TForm = nil;

procedure TMain.P12eCloseModal(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  P12dEv := P12dEv + 'Down:' + TComponent(Sender).Name + ' ';
  if P12eModal <> nil then P12eModal.ModalResult := mrOk;
end;

procedure TMain.P12eTimer(Sender: TObject);
begin
  TTimer(Sender).Enabled := False;
  P12dEv := P12dEv + 'TIMEOUT ';
  if P12eModal <> nil then P12eModal.ModalResult := mrCancel;
end;

{ a modal form opened from a mouse handler: do its controls get mouse events? }
procedure TMain.P12eOpenModal(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  qm, qc: TPanel;
  qt: TTimer;
begin
  P12dEv := P12dEv + 'Up:' + TComponent(Sender).Name + ' ';
  P12eModal := TForm.CreateNew(Application);
  try
    P12eModal.Name := 'FM'; P12eModal.SetBounds(700, 450, 300, 200);
    qm := TPanel.Create(P12eModal); qm.Name := 'pm'; qm.Parent := P12eModal; qm.SetBounds(10, 10, 120, 50);
    qm.OnMouseDown := @P12eDown; qm.OnMouseMove := @P12eMove;
    qc := TPanel.Create(P12eModal); qc.Name := 'pc'; qc.Parent := P12eModal; qc.SetBounds(150, 10, 120, 50);
    qc.OnMouseDown := @P12eCloseModal;
    qt := TTimer.Create(P12eModal); qt.Interval := 6000; qt.OnTimer := @P12eTimer; qt.Enabled := True;
    P12eModal.ShowModal;
    P12dEv := P12dEv + 'ModalClosed ';
  finally
    FreeAndNil(P12eModal);
  end;
end;

{ P12-e: stacking order in WindowFromPoint, the global cursor over children with
  their own cursor, the docking preview, mouse capture, press/move order, and a
  file drop onto an edit }
{ P12-h: what ThemeServices draws, measures and hands out. Every element is
  drawn into a 64x40 bitmap of one colour; the pixels that changed are counted. }
{ real controls that draw with ThemeServices: splitter grip, cool bar grip,
  grid check box and sort arrow }
procedure TMain.P12iShow(Sender: TObject);
begin
  P12iLog := P12iLog + 'show ';
end;

procedure TMain.P12iShowClose(Sender: TObject);
begin
  P12iLog := P12iLog + 'show-and-close ';
  TCommonDialog(Sender).Close;
end;

procedure TMain.P12iShowRaise(Sender: TObject);
begin
  P12iLog := P12iLog + 'show-and-raise ';
  raise Exception.Create('p12i');
end;

procedure TMain.P12iShowCloseLater(Sender: TObject);
begin
  P12iLog := P12iLog + 'show ';
  P12iCloseDlg := TCommonDialog(Sender);
  if P12iCloseTimer = nil then
  begin
    P12iCloseTimer := TTimer.Create(Self); P12iCloseTimer.Interval := 400; P12iCloseTimer.OnTimer := @P12iCloseTick;
  end;
  P12iCloseTimer.Enabled := True;
end;

procedure TMain.P12iCloseTick(Sender: TObject);
begin
  P12iCloseTimer.Enabled := False;
  P12iLog := P12iLog + 'closed-by-timer ';
  P12iCloseDlg.Close;
end;

procedure TMain.P12iClose(Sender: TObject);
begin
  P12iLog := P12iLog + 'close ';
end;

procedure TMain.P12iPopup(Sender: TObject);
begin
  P12iLog := P12iLog + 'popup ';
  if P12iHideTray <> nil then
  begin
    P12iHideTray.Visible := False;
    P12iHideTray := nil;
    P12iLog := P12iLog + 'hidden-in-handler ';
  end;
end;

procedure TMain.P12iClick(Sender: TObject);
begin
  P12iLog := P12iLog + 'click:' + TMenuItem(Sender).Caption + ' ';
end;

procedure TMain.ProbeP12i;
var
  Tm: TTimer;
  OD: TOpenDialog;
  SD: TSaveDialog;
  DD: TSelectDirectoryDialog;
  FD: TFontDialog;
  Ok: Boolean;
  F2: TForm;
  HBt, HBt0: TButton;
  HW: THintWindow;
  i: Integer;
  O: string;

  procedure Keys(const K: array of string);
  var
    n: Integer;
  begin
    Tm.Enabled := False;
    SetLength(P8Keys, Length(K));
    for n := 0 to High(K) do P8Keys[n] := K[n];
    P8KeyIdx := 0;
    Tm.Enabled := True;
  end;

  procedure SaveCase(const ATag, ADir, AName: string);
  begin
    SD := TSaveDialog.Create(Self); SD.InitialDir := ADir; SD.FileName := AName;
    Keys(['Return', 'Escape', 'Escape']);
    Ok := SD.Execute;
    L('P12I save ' + ATag + ' InitialDir="' + ADir + '" FileName="' + AName + '" execute=' + BoolToStr(Ok, True) + ' result=' + SD.FileName);
    SD.Free; Settle(400);
  end;

  procedure FontCase(const AName: string; AStyle: TFontStyles = []);
  begin
    FD := TFontDialog.Create(Self); FD.Font.Name := AName; FD.Font.Size := 10; FD.Font.Style := AStyle;
    P8ShotName := 'p12i_font_' + IntToStr(Length(AName)) + '.png';
    if GetEnvironmentVariable('P12IFONTCLICK') <> '' then
      Keys(['shot', 'shot', 'shot', 'shot', 'shot', 'shot', 'click:' + GetEnvironmentVariable('P12IFONTCLICK'), 'Escape', 'Escape'])
    else
      Keys(['shot', 'Return', 'Escape', 'Escape']);
    Ok := FD.Execute;
    L('P12I font preset="' + AName + '" execute=' + BoolToStr(Ok, True) + ' name=' + FD.Font.Name + ' bold=' + BoolToStr(fsBold in FD.Font.Style, True) + ' italic=' + BoolToStr(fsItalic in FD.Font.Style, True) + ' pitch=' + GetEnumName(TypeInfo(TFontPitch), Ord(FD.Font.Pitch)));
    FD.Free; Settle(400);
  end;

  procedure HintCase(const ATag: string; C: TControl);
  begin
    HW := THintWindow.Create(Self);
    HW.HintControl := C;
    HW.ActivateHint(Rect(760, 160, 860, 190), 'p12ihint');
    Settle(700);
    O := '';
    RunCommand('/bin/sh', ['-c', 'for w in $(xwininfo -root -children | grep -o "^ *0x[0-9a-f]*"); do t=$(xprop -id $w WM_TRANSIENT_FOR 2>/dev/null | grep -o "0x[0-9a-f]*"); ' +
      'if [ -n "$t" ]; then echo "[$(xwininfo -id $w | grep -o "Width: [0-9]*\|Height: [0-9]*" | tr "\n" " ")] transient for $(xprop -id $t WM_NAME | cut -d= -f2)"; fi; done'], O, [poWaitOnExit]);
    L('P12I hint ' + ATag + ': ' + StringReplace(Trim(O), LineEnding, ' | ', [rfReplaceAll]));
    HW.Free; Settle(400);
  end;

begin
  Tm := TTimer.Create(Self); Tm.Interval := 1500; Tm.OnTimer := @P8Tick; Tm.Enabled := False;
  OD := TOpenDialog.Create(Self); OD.OnShow := @P12iShow; OD.OnClose := @P12iClose; OD.InitialDir := '/usr/share/doc';
  P12iLog := ''; Keys(['Escape', 'Escape']); Ok := OD.Execute;
  L('P12I open execute=' + BoolToStr(Ok, True) + ' events: ' + P12iLog); Settle(400);
  SD := TSaveDialog.Create(Self); SD.OnShow := @P12iShow; SD.OnClose := @P12iClose; SD.InitialDir := '/usr/share/doc';
  P12iLog := ''; Keys(['Escape', 'Escape']); Ok := SD.Execute;
  L('P12I save execute=' + BoolToStr(Ok, True) + ' events: ' + P12iLog); SD.Free; Settle(400);
  DD := TSelectDirectoryDialog.Create(Self); DD.OnShow := @P12iShow; DD.OnClose := @P12iClose; DD.InitialDir := '/usr/share/doc';
  P12iLog := ''; Keys(['Escape', 'Escape']); Ok := DD.Execute;
  L('P12I selectdir execute=' + BoolToStr(Ok, True) + ' events: ' + P12iLog); Settle(400);
  P12iLog := ''; Keys(['Escape', 'Escape']); Ok := OD.Execute;
  L('P12I open again execute=' + BoolToStr(Ok, True) + ' events: ' + P12iLog); Settle(400);
  SaveCase('name-with-path', '', '/usr/share/doc/p12i_none.txt');
  SaveCase('dir-and-path', '/usr/share', '/usr/share/doc/p12i_none.txt');
  SaveCase('dir-and-name', '/usr/share', 'p12i_none.txt');
  SaveCase('name-only', '', 'p12i_none.txt');
  SaveCase('no-such-dir', '', '/nosuchdir_p12i/p12i_none.txt');
  FontCase('DejaVu Sans Mono');
  FontCase('DejaVu Sans');
  FontCase('NoSuchFontXyz');
  FontCase('DejaVu Math TeX Gyre', [fsBold, fsItalic]);
  FontCase('DejaVu Sans', [fsBold]);
  FontCase('Cantarell', [fsBold, fsItalic]);
  FontCase('Sans');
  FontCase('Monospace', [fsBold]);
  FontCase('default');
  Tm.Enabled := False;
  HBt0 := TButton.Create(Self); HBt0.SetBounds(10, 10, 80, 28); HBt0.Parent := Self;
  F2 := TForm.CreateNew(Self); F2.Caption := 'p12isecond'; F2.SetBounds(700, 100, 300, 200);
  HBt := TButton.Create(F2); HBt.SetBounds(10, 10, 80, 28); HBt.Parent := F2;
  F2.Show; Settle(600);
  HintCase('control on second form', HBt);
  HintCase('control on main form', HBt0);
  HintCase('no control', nil);
  for i := 0 to 0 do ;
  F2.Free;
  L('P12I next: OnShow closes the dialog');
  OD.OnShow := @P12iShowClose;
  P12iLog := ''; Keys(['Escape', 'Escape']); Ok := OD.Execute;
  L('P12I open, OnShow closes it: execute=' + BoolToStr(Ok, True) + ' events: ' + P12iLog);
  L('P12I next: a timer closes the dialog');
  OD.OnShow := @P12iShowCloseLater;
  P12iLog := ''; Tm.Enabled := False; Ok := OD.Execute;
  L('P12I open, closed by a timer: execute=' + BoolToStr(Ok, True) + ' events: ' + P12iLog);
  L('P12I next: OnShow raises');
  OD.OnShow := @P12iShowRaise;
  P12iLog := ''; Keys(['Escape', 'Escape']);
  try
    Ok := OD.Execute;
    L('P12I open, OnShow raises: no exception, execute=' + BoolToStr(Ok, True) + ' events: ' + P12iLog);
  except
    on E: Exception do
      L('P12I open, OnShow raises: ' + E.ClassName + ' handle left=' + BoolToStr(OD.HandleAllocated, True) + ' events: ' + P12iLog);
  end;
  Settle(600);
  OD.OnShow := @P12iShow;
  P12iLog := ''; Keys(['Escape', 'Escape']); Ok := OD.Execute;
  L('P12I open after that: execute=' + BoolToStr(Ok, True) + ' events: ' + P12iLog);
end;

procedure TP12jForm.WMMove(var M: TLMMove);
begin
  Inc(Moves);
  inherited;
end;

procedure TP12jForm.WMSize(var M: TLMSize);
begin
  Inc(Sizes);
  inherited;
end;

procedure TMain.P12jMenuGone(Sender: TObject);
begin
  if P12jGoneForm <> nil then
    P12jGoneForm.Menu := nil;
end;

procedure TMain.P12jActivate(Sender: TObject);
begin
  Inc(P12jAct);
end;

procedure TMain.P12jMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  P12jMouse := P12jMouse + Format('%s(%d,%d) ', [Sender.ClassName, X, Y]);
end;

procedure TMain.P12jDeactivate(Sender: TObject);
begin
  Inc(P12jDeact);
end;

type
  TP12jCtl = class(TControl)
  public
    property OnMouseDown;
    property OnMouseUp;
    property OnMouseMove;
  end;

procedure TMain.P12jMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  P12jMouse := P12jMouse + Format('up(%d,%d) ', [X, Y]);
end;

procedure TMain.P12jMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
begin
  if Pos('move', P12jMouse) = 0 then
    P12jMouse := P12jMouse + Format('move(%d,%d) ', [X, Y]);
end;

procedure TMain.ProbeP12jc;
var
  F: TForm;
  n: Integer;

  function Sh(const Cmd: string): string;
  begin
    Result := '';
    RunCommand('/bin/sh', ['-c', Cmd], Result, [poWaitOnExit]);
    Result := Trim(Result);
  end;

  procedure One(C: TControl);
  var
    Want, Got, P: TPoint;
    R: TRect;
    T: string;
  begin
    C.Parent := F;
    C.SetBounds(40 + (n mod 3) * 200, 10 + (n div 3) * 66, 150, 60);
    Inc(n);
    TP12jCtl(C).OnMouseDown := @P12jMouseDown;
    TP12jCtl(C).OnMouseUp := @P12jMouseUp;
    TP12jCtl(C).OnMouseMove := @P12jMouseMove;
    Settle(500);
    Want := F.ClientToScreen(Point(C.Left, C.Top));
    Got := C.ClientToScreen(Point(0, 0));
    T := Format('P12JC %-14s origin diff=(%d,%d) client=%dx%d', [C.ClassName, Got.X - Want.X, Got.Y - Want.Y, C.ClientWidth, C.ClientHeight]);
    if C is TWinControl then
    begin
      R := Rect(0, 0, 0, 0);
      GetWindowRect(TWinControl(C).Handle, R);
      T := T + Format(' GetWindowRect-want=(%d,%d) %dx%d', [R.Left - Want.X, R.Top - Want.Y, R.Right - R.Left, R.Bottom - R.Top]);
    end;
    P12jMouse := '';
    P := Point(Want.X + 75, Want.Y + 30);
    Sh(Format('xdotool mousemove %d %d; sleep 0.25; xdotool mousedown 1; sleep 0.1; xdotool mouseup 1', [P.X, P.Y])); Settle(500);
    T := T + ' | press at 75,30: ' + P12jMouse;
    P12jMouse := '';
    P := Point(Want.X + 146, Want.Y + 56);
    Sh(Format('xdotool mousemove %d %d; sleep 0.25; xdotool mousedown 1; sleep 0.1; xdotool mouseup 1', [P.X, P.Y])); Settle(500);
    T := T + ' | at 146,56: ' + P12jMouse;
    L(T);
    Sh('xdotool key Escape'); Settle(200);
  end;

var
  JLB: TListBox;
  CBx: TComboBox;
  GB: TGroupBox;
  JPC: TPageControl;
  JCB2: TComboBox;
begin
  F := TForm.CreateNew(Self);
  F.Caption := 'p12jc';
  F.SetBounds(20, 0, 700, 890);
  F.Show; Settle(800);
  n := 0;
  One(TButton.Create(F));
  One(TBitBtn.Create(F));
  One(TSpeedButton.Create(F));
  One(TToggleBox.Create(F));
  One(TCheckBox.Create(F));
  One(TRadioButton.Create(F));
  One(TEdit.Create(F));
  One(TMemo.Create(F));
  JLB := TListBox.Create(F); JLB.Items.Add('a'); One(JLB);
  CBx := TComboBox.Create(F); CBx.Style := csDropDownList; CBx.Items.Add('a'); One(CBx);
  GB := TGroupBox.Create(F); GB.Caption := 'g'; One(GB);
  One(TPanel.Create(F));
  One(TStaticText.Create(F));
  One(TLabel.Create(F));
  One(TTrackBar.Create(F));
  One(TProgressBar.Create(F));
  One(TTreeView.Create(F));
  One(TListView.Create(F));
  JPC := TPageControl.Create(F); JPC.AddTabSheet.Caption := 't'; One(JPC);
  One(TScrollBox.Create(F));
  One(TStatusBar.Create(F));
  One(TSpinEdit.Create(F));
  One(TFloatSpinEdit.Create(F));
  JCB2 := TComboBox.Create(F); JCB2.Style := csDropDown; One(JCB2);
  One(TCalendar.Create(F));
  One(TCheckListBox.Create(F));
  One(TScrollBar.Create(F));
  One(TUpDown.Create(F));
  One(TShape.Create(F));
  One(TToolBar.Create(F));
  One(THeaderControl.Create(F));
  One(TSplitter.Create(F));
  One(TRadioGroup.Create(F));
  One(TCheckGroup.Create(F));
  One(TStringGrid.Create(F));
  One(TNotebook.Create(F));
  One(TP12jCaret.Create(F));
end;

type
  TP12kCtl = class(TControl)
  public
    property OnMouseDown;
    property OnMouseUp;
    property OnClick;
    property OnDblClick;
    property OnContextPopup;
    property PopupMenu;
  end;
  TP12kWin = class(TWinControl)
  public
    property OnEnter;
  end;

procedure TMain.P12kDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  P12jMouse := P12jMouse + Format('D%d%s(%d,%d) ', [Ord(Button), SS(Shift), X, Y]);
  { what a handler reads at this moment }
  if Sender is TCustomCheckBox then
    P12jMouse := P12jMouse + '{checked=' + IntToStr(Ord(TCustomCheckBox(Sender).State)) + '} ';
end;

procedure TMain.P12kUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  P12jMouse := P12jMouse + Format('U%d%s(%d,%d) ', [Ord(Button), SS(Shift), X, Y]);
  if Sender is TCustomCheckBox then
    P12jMouse := P12jMouse + '{checked=' + IntToStr(Ord(TCustomCheckBox(Sender).State)) + '} ';
end;

{ a handler that writes the state itself }
procedure TMain.P12kWriteUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  P12jMouse := P12jMouse + 'U{checked=' + IntToStr(Ord(TCustomCheckBox(Sender).State)) + ', writes unchecked} ';
  TCustomCheckBox(Sender).State := cbUnchecked;
end;

{ a modal form opened from a mouse handler: the order of the events of a button in it }
procedure TMain.P12kModalUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  MF: TForm;
  B1, B2: TButton;
  O: string;
begin
  P12jMouse := P12jMouse + 'OPEN ';
  MF := TForm.CreateNew(Self);
  MF.Position := poDesigned; MF.SetBounds(300, 420, 300, 120); MF.Caption := 'p12k-modal';
  B1 := TButton.Create(MF); B1.Parent := MF; B1.SetBounds(20, 20, 100, 36); B1.Caption := 'in';
  B1.OnMouseDown := @P12kDown; B1.OnMouseUp := @P12kUp; B1.OnClick := @P12kClick;
  B2 := TButton.Create(MF); B2.Parent := MF; B2.SetBounds(150, 20, 100, 36); B2.Caption := 'ok'; B2.ModalResult := mrOK;
  B2.OnMouseDown := @P12kDown; B2.OnMouseUp := @P12kUp; B2.OnClick := @P12kClick;
  RunCommand('/bin/sh', ['-c', '(sleep 1.5; xdotool mousemove 350 455 click 1; sleep 1; xdotool mousemove 480 455 click 1) >/dev/null 2>&1 &'], O);
  MF.ShowModal;
  MF.Free;
  P12jMouse := P12jMouse + 'CLOSED ';
end;

procedure TMain.P12kClick(Sender: TObject);
begin
  P12jMouse := P12jMouse + 'CLICK ';
end;

procedure TMain.P12kDbl(Sender: TObject);
begin
  P12jMouse := P12jMouse + 'DBL ';
end;

procedure TMain.P12kCtx(Sender: TObject; MousePos: TPoint; var Handled: Boolean);
begin
  P12jMouse := P12jMouse + Format('CTX:%s(%d,%d) ', [TComponent(Sender).Name, MousePos.X, MousePos.Y]);
end;

procedure TMain.P12kChange(Sender: TObject);
begin
  if (TComponent(Sender).Name <> '') and (TComponent(Sender).Name <> 'kb') then
    P12jMouse := P12jMouse + 'CHANGE:' + TComponent(Sender).Name + '=' + IntToStr(Ord(TCustomCheckBox(Sender).State)) + ' '
  else
    P12jMouse := P12jMouse + 'CHANGE ';
end;

procedure TMain.P12kEnter(Sender: TObject);
begin
  P12jMouse := P12jMouse + 'ENTER ';
end;

procedure TMain.P12kKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  P12jMouse := P12jMouse + 'KD' + IntToStr(Key) + ' ';
end;

procedure TMain.P12kKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  P12jMouse := P12jMouse + 'KU' + IntToStr(Key) + ' ';
end;

procedure TMain.P12kPopup(Sender: TObject);
begin
  P12jMouse := P12jMouse + 'POPUP ';
end;

type
  TG2Win = class(TWinControl)
  public
    property OnKeyDown;
    property OnKeyPress;
    property OnUTF8KeyPress;
  end;

procedure TMain.G2KeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  P12jMouse := P12jMouse + Format('KD:%s=%d ', [TComponent(Sender).Name, Key]);
end;

procedure TMain.G2KeyPress(Sender: TObject; var Key: char);
begin
  P12jMouse := P12jMouse + Format('KP:%s=#%d ', [TComponent(Sender).Name, Ord(Key)]);
end;

procedure TMain.G2Utf8(Sender: TObject; var UTF8Key: TUTF8Char);
begin
  P12jMouse := P12jMouse + Format('U8:%s=[%s] ', [TComponent(Sender).Name, UTF8Key]);
end;

procedure TMain.G2Click(Sender: TObject);
begin
  P12jMouse := P12jMouse + 'CLICK:' + TComponent(Sender).Name + ' ';
end;

procedure TMain.G2Change(Sender: TObject);
begin
  P12jMouse := P12jMouse + 'CHANGE:' + TComponent(Sender).Name + ' ';
end;

{ g2: character keys and Space on button-type controls - what the control, its
  parent panel and the form (with and without KeyPreview) receive, and whether
  a plain letter runs the accelerator of another control }
procedure TMain.ProbeG2;
var
  F: TForm;
  GPn: TPanel;
  Plain, Save: TButton;
  Chk, InPanel: TCheckBox;
  Tg: TToggleBox;
  Rd: TRadioButton;

  procedure Hook(C: TWinControl; const AName: string);
  begin
    C.Name := AName;
    TG2Win(C).OnKeyDown := @G2KeyDown; TG2Win(C).OnKeyPress := @G2KeyPress; TG2Win(C).OnUTF8KeyPress := @G2Utf8;
  end;

  procedure Keys(C: TWinControl; const Tag: string);
  const
    K: array[0..7] of string = ('x', 's', 'c', 'space', 'shift+s', 'alt+s', '1', 'Return');
  var
    i: Integer;
  begin
    for i := 0 to High(K) do
    begin
      C.SetFocus; Settle(300); P12jMouse := '';
      Xdo(['key', K[i]]); Settle(600);
      L(Format('G2 %s focus=%s key %s: %s| focus now=%s chk=%d inpanel=%d', [Tag, C.Name, K[i], P12jMouse,
        Screen.ActiveControl.Name, Ord(Chk.State), Ord(InPanel.State)]));
    end;
  end;

  { one focus, then the keys one after the other: composing keys, and what
    the keys after them do }
  procedure Seq(C: TWinControl);
  const
    K: array[0..9] of string = ('shift+space', 'dead_acute', 'e', 'x', 'Down', 'Multi_key', 'apostrophe', 'e', 'x', 'F5');
  var
    i: Integer;
  begin
    C.SetFocus; Settle(300);
    for i := 0 to High(K) do
    begin
      P12jMouse := '';
      Xdo(['key', K[i]]); Settle(600);
      L(Format('G2 seq focus=%s key %s: %s| focus now=%s', [C.Name, K[i], P12jMouse, Screen.ActiveControl.Name]));
    end;
  end;

begin
  F := TForm.CreateNew(Self);
  F.Position := poDesigned; F.SetBounds(80, 80, 560, 300); F.Caption := 'g2';
  Hook(F, 'gform');
  GPn := TPanel.Create(F); GPn.Parent := F; GPn.SetBounds(10, 10, 300, 120); GPn.Caption := ''; Hook(GPn, 'gpanel');
  Plain := TButton.Create(F); Plain.Parent := GPn; Plain.SetBounds(10, 10, 120, 32); Plain.Caption := 'Plain'; Hook(Plain, 'gplain');
  Plain.OnClick := @G2Click;
  InPanel := TCheckBox.Create(F); InPanel.Parent := GPn; InPanel.SetBounds(10, 60, 160, 28); InPanel.Caption := 'in panel'; Hook(InPanel, 'ginpanel');
  InPanel.OnChange := @G2Change;
  Save := TButton.Create(F); Save.Parent := F; Save.SetBounds(330, 10, 120, 32); Save.Caption := '&Save'; Hook(Save, 'gsave');
  Save.OnClick := @G2Click;
  Chk := TCheckBox.Create(F); Chk.Parent := F; Chk.SetBounds(330, 60, 160, 28); Chk.Caption := '&Check'; Hook(Chk, 'gcheck');
  Chk.OnChange := @G2Change;
  Tg := TToggleBox.Create(F); Tg.Parent := F; Tg.SetBounds(330, 100, 120, 32); Tg.Caption := 'toggle'; Hook(Tg, 'gtoggle');
  Tg.OnChange := @G2Change;
  Rd := TRadioButton.Create(F); Rd.Parent := F; Rd.SetBounds(330, 150, 160, 28); Rd.Caption := 'radio'; Hook(Rd, 'gradio');
  Rd.OnChange := @G2Change;
  F.Show; Settle(1200);
  F.KeyPreview := False;
  Keys(Plain, 'preview=0');
  Keys(InPanel, 'preview=0');
  Keys(Chk, 'preview=0');
  Keys(Tg, 'preview=0');
  Keys(Rd, 'preview=0');
  Seq(Plain); Seq(Chk);
  F.KeyPreview := True;
  Keys(Plain, 'preview=1');
  Keys(InPanel, 'preview=1');
  Keys(Chk, 'preview=1');
  F.Free;
end;

procedure TMain.ProbeP12k;
var
  F: TForm;
  KB, KB2, KB3: TButton;
  KE: TEdit;
  KC: TCheckBox;
  KL: TLabel;
  KS: TStaticText;
  KCb: TComboBox;
  LB1: TListBox;
  KP: TPanel;
  Dir, S: string;
  i: Integer;
  F2: TForm;
  PM: TPopupMenu;
  Other: TEdit;
  Opener: TPanel;
  KW: TCheckBox;
  RP: TPanel;
  RR: array[0..2] of TRadioButton;

  function Sh(const Cmd: string): string;
  begin
    Result := '';
    RunCommand('/bin/sh', ['-c', Cmd], Result, [poWaitOnExit]);
    Result := Trim(StringReplace(Result, LineEnding, ' ', [rfReplaceAll]));
  end;

  { dark pixels inside the control, on the screen }
  function Ink(C: TControl): Integer;
  var
    P: TPoint;
  begin
    Settle(450);
    P := C.ClientToScreen(Point(0, 0));
    Result := StrToIntDef(Sh(Format('import -window root %sp12k.png; convert %sp12k.png -crop %dx%d+%d+%d +repage -colorspace Gray -threshold 50%% -format "%%[fx:int((1-mean)*w*h+0.5)]" info:',
      [Dir, Dir, C.Width, C.Height, P.X, P.Y])), -1);
  end;

  procedure Bold(C: TControl; const AName: string);
  var
    n0, n1, n2: Integer;
  begin
    if AName <> '' then TP12jCtl(C).Font.Name := AName;
    n0 := Ink(C);
    TP12jCtl(C).Font.Style := [fsBold];
    n1 := Ink(C);
    TP12jCtl(C).Font.Style := [];
    n2 := Ink(C);
    L(Format('P12K bold %s font=%s: normal=%d bold=%d back=%d', [C.ClassName, TP12jCtl(C).Font.Name, n0, n1, n2]));
  end;

  function Sel: string;
  var
    k: Integer;
  begin
    Result := IntToStr(LB1.SelCount) + ':';
    for k := 0 to LB1.Items.Count - 1 do
      if LB1.Selected[k] then Result := Result + ' ' + IntToStr(k);
  end;

  procedure ClickItem(k: Integer; const Modifier: string);
  var
    R: TRect;
  begin
    R := LB1.ItemRect(k);
    if Modifier <> '' then Xdo(['keydown', Modifier]);
    ClickAt(LB1, 20, (R.Top + R.Bottom) div 2, '1', 1);
    if Modifier <> '' then Xdo(['keyup', Modifier]);
    Settle(200);
  end;

  procedure BtnCase(C: TWinControl);
  var
    P: TPoint;

    procedure Rep(const What: string);
    begin
      Settle(450);
      L(Format('P12K btn %-13s %s: %s', [C.ClassName, What, P12jMouse]));
      P12jMouse := '';
    end;

  begin
    C.Parent := F2; C.Name := 'kb'; C.SetBounds(40, 40, 160, 40);
    if C is TButtonControl then TButtonControl(C).Caption := 'target';
    TP12kCtl(C).OnMouseDown := @P12kDown; TP12kCtl(C).OnMouseUp := @P12kUp;
    TP12kCtl(C).OnClick := @P12kClick; TP12kCtl(C).OnDblClick := @P12kDbl;
    TP12kCtl(C).OnContextPopup := @P12kCtx; TP12kWin(C).OnEnter := @P12kEnter;
    TP12kWin(C).OnKeyDown := @P12kKeyDown; TP12kWin(C).OnKeyUp := @P12kKeyUp;
    if C is TCustomCheckBox then TCustomCheckBox(C).OnChange := @P12kChange;
    Settle(500);
    Other.SetFocus; Settle(300);
    P12jMouse := '';
    ClickAt(C, 30, 20, '1', 1); Rep('left click');
    ClickAt(C, 30, 20, '3', 1); Xdo(['key', 'Escape']); Rep('right click');
    ClickAt(C, 30, 20, '2', 1); Rep('middle click');
    Other.SetFocus; Settle(300); P12jMouse := '';
    ClickAt(C, 30, 20, '3', 1); Xdo(['key', 'Escape']);
    P12jMouse := P12jMouse + 'focused=' + BoolToStr(C is TWinControl and TWinControl(C).Focused, True) + ' ';
    Rep('right click, focus was elsewhere');
    Other.SetFocus; Settle(300); P12jMouse := '';
    ClickAt(C, 30, 20, '2', 1);
    P12jMouse := P12jMouse + 'focused=' + BoolToStr(C is TWinControl and TWinControl(C).Focused, True) + ' ';
    Rep('middle click, focus was elsewhere');
    ClickAt(C, 30, 20, '1', 2); Rep('double click');
    Xdo(['keydown', 'ctrl']); ClickAt(C, 30, 20, '1', 1); Xdo(['keyup', 'ctrl']); Rep('ctrl+left click');
    P := C.ClientToScreen(Point(30, 20));
    Xdo(['mousemove', IntToStr(P.X), IntToStr(P.Y)]); Settle(200);
    Xdo(['mousedown', '1']); Settle(250);
    Xdo(['mousemove', IntToStr(P.X + 300), IntToStr(P.Y + 150)]); Settle(250);
    Xdo(['mouseup', '1']); Rep('press, leave, release outside');
    Xdo(['mousemove', IntToStr(P.X), IntToStr(P.Y)]); Settle(200);
    Xdo(['mousedown', '1']); Settle(250);
    Xdo(['mousemove', IntToStr(P.X + 300), IntToStr(P.Y + 150)]); Settle(200);
    Xdo(['mousemove', IntToStr(P.X + 2), IntToStr(P.Y + 2)]); Settle(250);
    Xdo(['mouseup', '1']); Rep('press, leave, come back, release');
    C.SetFocus; Settle(300); P12jMouse := '';
    Xdo(['key', 'space']); Settle(400); Rep('space key');
    Xdo(['key', 'Return']); Settle(400); Rep('Return key');
    P12jMouse := 'focused=' + BoolToStr(C.Focused, True) + ' ';
    Xdo(['keydown', 'space']); Settle(500); P12jMouse := P12jMouse + '| '; Xdo(['keyup', 'space']); Settle(400); Rep('space held 500 ms');
    TP12kCtl(C).PopupMenu := PM;
    { the popup may block in a loop of its own: the Escape is sent from outside }
    Sh('(sleep 1.6; xdotool key Escape) >/dev/null 2>&1 &');
    ClickAt(C, 30, 20, '3', 1); Settle(1700); Rep('right click with a PopupMenu');
    Sh('(sleep 1.2; xdotool key Escape) >/dev/null 2>&1 &');
    Xdo(['key', 'Menu']); Settle(1700); Rep('Menu key with a PopupMenu');
    TP12kCtl(C).PopupMenu := nil;
    C.Enabled := False; Settle(300);
    ClickAt(C, 30, 20, '1', 1); Rep('disabled, left click');
    ClickAt(C, 30, 20, '3', 1); Xdo(['key', 'Escape']); Rep('disabled, right click');
    C.Free; Settle(300);
  end;

begin
  Dir := ExtractFilePath(ParamStr(0)) + 'out/';
  F := TForm.CreateNew(Self);
  F.Name := 'kform';
  F.Caption := 'p12k';
  F.SetBounds(80, 80, 620, 440);
  KB := TButton.Create(F); KB.Parent := F; KB.Name := 'kbt'; KB.Caption := 'Button WWW'; KB.SetBounds(10, 10, 140, 32);
  KE := TEdit.Create(F); KE.Parent := F; KE.Name := 'ked'; KE.Text := 'Edit WWW'; KE.SetBounds(160, 10, 140, 32);
  KC := TCheckBox.Create(F); KC.Parent := F; KC.Name := 'kck'; KC.Caption := 'Check WWW'; KC.SetBounds(310, 10, 140, 32);
  KL := TLabel.Create(F); KL.Parent := F; KL.Name := 'klb'; KL.AutoSize := False; KL.Caption := 'Label WWW'; KL.SetBounds(460, 10, 140, 32);
  KS := TStaticText.Create(F); KS.Parent := F; KS.Name := 'kst'; KS.AutoSize := False; KS.Caption := 'Static WWW'; KS.SetBounds(10, 50, 140, 32);
  KCb := TComboBox.Create(F); KCb.Parent := F; KCb.Name := 'kcb'; KCb.SetBounds(160, 50, 140, 32);
  KCb.Items.Add('alpha'); KCb.Items.Add('beta'); KCb.Items.Add('gamma');
  LB1 := TListBox.Create(F); LB1.Parent := F; LB1.Name := 'klist'; LB1.SetBounds(10, 100, 200, 200);
  for i := 0 to 5 do LB1.Items.Add('item ' + IntToStr(i));
  LB1.MultiSelect := True; LB1.ExtendedSelect := False;
  KP := TPanel.Create(F); KP.Parent := F; KP.Name := 'kpn'; KP.SetBounds(230, 100, 360, 120); KP.OnContextPopup := @CtxPopup;
  KB2 := TButton.Create(F); KB2.Parent := KP; KB2.Name := 'kbt2'; KB2.Caption := 'with handler'; KB2.SetBounds(10, 10, 150, 32); KB2.OnContextPopup := @CtxPopup;
  KB3 := TButton.Create(F); KB3.Parent := KP; KB3.Name := 'kbt3'; KB3.Caption := 'no handler'; KB3.SetBounds(180, 10, 150, 32);
  F.OnContextPopup := @CtxPopup;
  F.Show; Settle(1200);

  { W-18: bold on and off again, with the default font name and with a named font }
  Bold(KB, ''); Bold(KE, ''); Bold(KC, ''); Bold(KL, ''); Bold(KS, '');
  KS.Invalidate; i := Ink(KS); KS.Width := KS.Width + 8; S := IntToStr(Ink(KS)); KS.Caption := KS.Caption + '.';
  L(Format('P12K bold TStaticText after Invalidate=%d, after a resize=%s, after a caption change=%d', [i, S, Ink(KS)]));
  Bold(KB, 'DejaVu Sans'); Bold(KE, 'DejaVu Sans'); Bold(KL, 'DejaVu Sans');
  i := Ink(KC);
  F.Font.Style := [fsBold];
  S := IntToStr(Ink(KC));
  F.Font.Style := [];
  L(Format('P12K bold through the form font (ParentFont), TCheckBox: normal=%d bold=%s back=%d', [i, S, Ink(KC)]));

  { W-21: combo style changed at run time }
  KCb.Text := 'zzz';
  L(Format('P12K combo csDropDown: Text:=zzz -> "%s" index=%d', [KCb.Text, KCb.ItemIndex]));
  KCb.Style := csDropDownList; Settle(500);
  L(Format('P12K combo -> csDropDownList: text="%s" index=%d', [KCb.Text, KCb.ItemIndex]));
  KCb.Text := 'qqq';
  L(Format('P12K   Text:=qqq -> "%s" index=%d', [KCb.Text, KCb.ItemIndex]));
  KCb.ItemIndex := 1;
  L(Format('P12K   ItemIndex:=1 -> "%s"', [KCb.Text]));
  ClickAt(KCb, 30, 12, '1', 1); Xdo(['key', 'Escape']); Settle(300);
  Xdo(['type', 'x']); Settle(400);
  L(Format('P12K   typed x -> "%s" index=%d', [KCb.Text, KCb.ItemIndex]));
  KCb.Style := csDropDown; Settle(500);
  L(Format('P12K combo -> csDropDown again: text="%s" index=%d', [KCb.Text, KCb.ItemIndex]));
  KCb.Text := 'yyy';
  L(Format('P12K   Text:=yyy -> "%s"', [KCb.Text]));
  ClickAt(KCb, 30, 12, '1', 1); Xdo(['key', 'End']); Xdo(['type', 'x']); Settle(400);
  L(Format('P12K   typed x -> "%s"', [KCb.Text]));
  KCb.Style := csOwnerDrawFixed; Settle(500);
  L(Format('P12K combo -> csOwnerDrawFixed: text="%s" index=%d', [KCb.Text, KCb.ItemIndex]));
  KCb.Style := csSimple; Settle(500);
  KCb.Text := 'sss';
  L(Format('P12K combo -> csSimple: Text:=sss -> "%s"', [KCb.Text]));
  KCb.Style := csDropDown; Settle(300);

  { W-24: MultiSelect with and without ExtendedSelect }
  ClickItem(0, ''); ClickItem(2, '');
  L('P12K list MultiSelect, ExtendedSelect=False, click 0 then 2: ' + Sel);
  ClickItem(2, '');
  L('P12K   click 2 again: ' + Sel);
  LB1.ClearSelection; LB1.ExtendedSelect := True; Settle(500);
  ClickItem(0, ''); ClickItem(2, '');
  L('P12K list ExtendedSelect=True, click 0 then 2: ' + Sel);
  ClickItem(4, 'ctrl');
  L('P12K   ctrl+click 4: ' + Sel);
  ClickItem(0, ''); ClickItem(3, 'shift');
  L('P12K   click 0, shift+click 3: ' + Sel);
  LB1.ClearSelection; LB1.ExtendedSelect := False; Settle(500);
  ClickItem(1, ''); ClickItem(3, '');
  L('P12K list ExtendedSelect=False again, click 1 then 3: ' + Sel);

  { N-28: context menu from the keyboard and from the mouse }
  L('P12K ctx: focus on the button with a handler, key Menu');
  KB2.SetFocus; Settle(300); Xdo(['key', 'Menu']); Settle(500);
  L('P12K ctx: same, shift+F10');
  Xdo(['key', 'shift+F10']); Settle(500);
  L('P12K ctx: focus on the button without a handler, key Menu');
  KB3.SetFocus; Settle(300); Xdo(['key', 'Menu']); Settle(500);
  L('P12K ctx: same, shift+F10');
  Xdo(['key', 'shift+F10']); Settle(500);
  L('P12K ctx: right click on the button without a handler');
  ClickAt(KB3, 20, 10, '3', 1); Xdo(['key', 'Escape']); Settle(300);
  L('P12K ctx: right click on the button with a handler');
  ClickAt(KB2, 20, 10, '3', 1); Xdo(['key', 'Escape']); Settle(300);
  L('P12K ctx: focus on the edit, key Menu');
  KE.SetFocus; Settle(300);
  Sh('(sleep 1.2; xdotool key Escape) >/dev/null 2>&1 &');
  Xdo(['key', 'Menu']); Settle(1700);
  L('P12K ctx: focus on the list, key Menu');
  LB1.SetFocus; Settle(300); Xdo(['key', 'Menu']); Settle(500); Xdo(['key', 'Escape']); Settle(200);
  { TButtonControl and the mouse: what reaches the LCL }
  F.Hide;
  F2 := TForm.CreateNew(Self);
  F2.Name := 'kform2'; F2.Caption := 'p12k-btn';
  F2.SetBounds(80, 80, 620, 300);
  F2.OnContextPopup := @P12kCtx;
  F2.OnMouseDown := @P12kDown; F2.OnMouseUp := @P12kUp;
  Other := TEdit.Create(F2); Other.Parent := F2; Other.SetBounds(40, 200, 120, 28);
  Opener := TPanel.Create(F2); Opener.Parent := F2; Opener.SetBounds(400, 200, 120, 40); Opener.Caption := 'opener';
  Opener.OnMouseUp := @P12kModalUp;
  PM := TPopupMenu.Create(F2); PM.OnPopup := @P12kPopup;
  with TMenuItem.Create(PM) do begin Caption := 'one'; PM.Items.Add(TMenuItem(PM.Components[PM.ComponentCount - 1])); end;
  F2.Show; Settle(1000);
  BtnCase(TPanel.Create(F2));
  BtnCase(TButton.Create(F2));
  BtnCase(TBitBtn.Create(F2));
  BtnCase(TToggleBox.Create(F2));
  BtnCase(TCheckBox.Create(F2));
  BtnCase(TRadioButton.Create(F2));
  KW := TCheckBox.Create(F2); KW.Parent := F2; KW.SetBounds(220, 200, 150, 28); KW.Caption := 'writes';
  KW.OnMouseUp := @P12kWriteUp; KW.OnChange := @P12kChange; KW.OnClick := @P12kClick;
  Settle(400); P12jMouse := '';
  ClickAt(KW, 30, 14, '1', 1); Settle(500);
  L('P12K btn check box, OnMouseUp writes unchecked, first click: ' + P12jMouse + '-> ' + IntToStr(Ord(KW.State)));
  P12jMouse := '';
  ClickAt(KW, 30, 14, '1', 1); Settle(500);
  L('P12K btn   second click: ' + P12jMouse + '-> ' + IntToStr(Ord(KW.State)));
  KW.OnMouseUp := nil; KW.State := cbChecked; Settle(300); KW.OnMouseUp := @P12kWriteUp; P12jMouse := '';
  ClickAt(KW, 30, 14, '1', 1); Settle(500);
  L('P12K btn   was checked, click: ' + P12jMouse + '-> ' + IntToStr(Ord(KW.State)));
  { a radio group: GTK unchecks the old one before it checks the clicked one }
  RP := TPanel.Create(F2); RP.Parent := F2; RP.SetBounds(180, 248, 420, 44); RP.Caption := '';
  for i := 0 to 2 do
  begin
    RR[i] := TRadioButton.Create(F2); RR[i].Parent := RP; RR[i].Name := 'kr' + IntToStr(i);
    RR[i].SetBounds(5 + i * 135, 8, 125, 28);
    RR[i].OnMouseDown := @P12kDown; RR[i].OnMouseUp := @P12kUp; RR[i].OnChange := @P12kChange; RR[i].OnClick := @P12kClick;
  end;
  RR[0].Checked := True;
  Settle(500); P12jMouse := '';
  ClickAt(RR[1], 30, 14, '1', 1); Settle(500);
  L(Format('P12K btn radio group, kr0 checked, click kr1: %s-> %d%d%d', [P12jMouse, Ord(RR[0].Checked), Ord(RR[1].Checked), Ord(RR[2].Checked)]));
  P12jMouse := '';
  ClickAt(RR[1], 30, 14, '1', 1); Settle(500);
  L(Format('P12K btn   click kr1 again: %s-> %d%d%d', [P12jMouse, Ord(RR[0].Checked), Ord(RR[1].Checked), Ord(RR[2].Checked)]));
  P12jMouse := '';
  ClickAt(RR[2], 30, 14, '1', 1); Settle(500);
  L(Format('P12K btn   click kr2: %s-> %d%d%d', [P12jMouse, Ord(RR[0].Checked), Ord(RR[1].Checked), Ord(RR[2].Checked)]));
  P12jMouse := '';
  ClickAt(Opener, 20, 20, '1', 1); Settle(800);
  L('P12K btn buttons of a modal form opened from OnMouseUp: ' + P12jMouse);
  L('DONE');
end;

procedure TMain.ProbeP12j;
const
  SMN: array[0..21] of string = ('CXSCREEN','CYSCREEN','XVIRTUALSCREEN','YVIRTUALSCREEN','CXVIRTUALSCREEN','CYVIRTUALSCREEN',
    'CMONITORS','CYMENU','CYCAPTION','CXVSCROLL','CYHSCROLL','CXBORDER','CYBORDER','CXFRAME','CYFRAME','CXDRAG','CXDOUBLECLK',
    'CXMAXIMIZED','CYMAXIMIZED','CXFULLSCREEN','CYFULLSCREEN','CXICON');
  SMV: array[0..21] of Integer = (SM_CXSCREEN,SM_CYSCREEN,SM_XVIRTUALSCREEN,SM_YVIRTUALSCREEN,SM_CXVIRTUALSCREEN,SM_CYVIRTUALSCREEN,
    SM_CMONITORS,SM_CYMENU,SM_CYCAPTION,SM_CXVSCROLL,SM_CYHSCROLL,SM_CXBORDER,SM_CYBORDER,SM_CXFRAME,SM_CYFRAME,SM_CXDRAG,SM_CXDOUBLECLK,
    SM_CXMAXIMIZED,SM_CYMAXIMIZED,SM_CXFULLSCREEN,SM_CYFULLSCREEN,SM_CXICON);
var
  F, F2, F3, F4: TP12jForm;
  MMn2: TMainMenu;
  B: TButton;
  JPn: TPanel;
  R: TRect;
  P: TPoint;
  i, n: Integer;
  S, Dir: string;
  Cap: TLCLCapability;
  Cr: TP12jCaret;
  MMn: TMainMenu;
  MI: TMenuItem;
  DC: HDC;

  function Sh(const Cmd: string): string;
  begin
    Result := '';
    RunCommand('/bin/sh', ['-c', Cmd], Result, [poWaitOnExit]);
    Result := Trim(StringReplace(Result, LineEnding, ' ', [rfReplaceAll]));
  end;

  function RS(const A: TRect): string;
  begin
    Result := Format('(%d,%d %dx%d)', [A.Left, A.Top, A.Right - A.Left, A.Bottom - A.Top]);
  end;

  function PS(const A: TPoint): string;
  begin
    Result := Format('(%d,%d)', [A.X, A.Y]);
  end;

  function XGeom(const T: string): string;
  begin
    Result := Sh('xwininfo -name ' + T + ' | awk ''/Absolute upper-left X/{x=$4}/Absolute upper-left Y/{y=$4}/Width:/{w=$2}/Height:/{h=$2}END{print "("x","y" "w"x"h")"}''') +
      ' frame=' + Sh('xprop -name ' + T + ' _NET_FRAME_EXTENTS _GTK_FRAME_EXTENTS | sed "s/(CARDINAL)//;s/:  not found./=none/" | tr -s " "');
  end;

  function Order: string;
  begin
    Result := Sh('xwininfo -root -tree | grep -o "p12j-[ab]" | uniq | tr "\n" " "');
    if Screen.ActiveForm <> nil then
      Result := Result + ' active=' + Screen.ActiveForm.Caption
    else
      Result := Result + ' active=nil';
  end;

  procedure CaretCase(const ATag: string; AColor: TColor);
  var
    k: Integer;
    Q: TPoint;
    T: string;
  begin
    Cr.Color := AColor;
    Cr.Invalidate;
    Settle(300);
    CreateCaret(Cr.Handle, 0, 4, 20);
    SetCaretPos(10, 10);
    ShowCaret(Cr.Handle);
    Q := Cr.ClientToScreen(Point(10, 10));
    T := '';
    for k := 1 to 5 do
    begin
      Settle(230);
      T := T + ' [' + Sh(Format('import -window root %sp12j_c.png; convert %sp12j_c.png -crop 4x20+%d+%d +repage txt:- | tail -n +2 | awk ''{print $3}'' | sort | uniq -c | tr -s " " | tr "\n" " "', [Dir, Dir, Q.X, Q.Y])) + ']';
    end;
    L('P12J caret on ' + ATag + ':' + T);
    HideCaret(Cr.Handle);
    DestroyCaret(Cr.Handle);
  end;

begin
  Dir := ExtractFilePath(ParamStr(0)) + 'out/';
  L('P12J wm=' + Sh('xprop -root _NET_SUPPORTING_WM_CHECK | grep -c "window id"') + ' xft=' + Sh('xrdb -query | grep -i dpi'));
  F := TP12jForm.CreateNew(Self);
  F.Caption := 'p12j-a';
  F.SetBounds(200, 150, 400, 300);
  JPn := TPanel.Create(F); JPn.Parent := F; JPn.SetBounds(20, 20, 300, 200);
  B := TButton.Create(F); B.Parent := JPn; B.SetBounds(50, 40, 100, 30); B.Caption := 'b';
  Cr := TP12jCaret.Create(F); Cr.Parent := F; Cr.SetBounds(20, 230, 120, 50); Cr.TabStop := True;
  F.Show;
  Settle(1200);
  R := Rect(0, 0, 0, 0);
  i := GetWindowRect(F.Handle, R);
  L(Format('P12J form: GetWindowRect=%s ret=%d bounds=%s client=%dx%d ClientToScreen(0,0)=%s x11=%s',
    [RS(R), i, RS(F.BoundsRect), F.ClientWidth, F.ClientHeight, PS(F.ClientToScreen(Point(0, 0))), XGeom('p12j-a')]));
  R := Rect(0, 0, 0, 0);
  i := GetWindowRect(JPn.Handle, R);
  L(Format('P12J panel(20,20 300x200): GetWindowRect=%s ret=%d ClientToScreen(0,0)=%s', [RS(R), i, PS(JPn.ClientToScreen(Point(0, 0)))]));
  R := Rect(0, 0, 0, 0);
  i := GetWindowRect(B.Handle, R);
  L(Format('P12J button(50,40 in panel): GetWindowRect=%s ret=%d ClientToScreen(0,0)=%s ControlOrigin=%s', [RS(R), i, PS(B.ClientToScreen(Point(0, 0))), PS(B.ControlOrigin)]));

  B.OnMouseDown := @P12jMouseDown; JPn.OnMouseDown := @P12jMouseDown;
  P := F.ClientToScreen(Point(20 + 50 + 3, 20 + 40 + 3));
  P12jMouse := '';
  Sh(Format('xdotool mousemove %d %d click 1', [P.X, P.Y])); Settle(500);
  L(Format('P12J click 3,3 inside the button: %s; button ClientRect=%s ScreenToClient(that point)=%s', [P12jMouse, RS(B.ClientRect), PS(B.ScreenToClient(P))]));
  P := F.ClientToScreen(Point(20 + 50 + 50, 20 + 40 + 15));
  P12jMouse := '';
  Sh(Format('xdotool mousemove %d %d click 1', [P.X, P.Y])); Settle(500);
  L(Format('P12J click 50,15 inside the button: %s; ScreenToClient(that point)=%s', [P12jMouse, PS(B.ScreenToClient(P))]));
  P := F.ClientToScreen(Point(20 + 50 + 98, 20 + 40 + 28));
  P12jMouse := '';
  Sh(Format('xdotool mousemove %d %d click 1', [P.X, P.Y])); Settle(500);
  L(Format('P12J click 98,28 inside the button: %s', [P12jMouse]));
  Sh(Format('import -window root %sp12j_b.png; convert %sp12j_b.png -crop 110x40+%d+%d +repage %sp12j_btn.png', [Dir, Dir, F.ClientToScreen(Point(65, 55)).X, F.ClientToScreen(Point(65, 55)).Y, Dir]));
  P := F.ClientToScreen(Point(20 + 5, 20 + 5));
  P12jMouse := '';
  Sh(Format('xdotool mousemove %d %d click 1', [P.X, P.Y])); Settle(500);
  L(Format('P12J click 5,5 inside the panel: %s; panel ClientRect=%s ScreenToClient(that point)=%s', [P12jMouse, RS(JPn.ClientRect), PS(JPn.ScreenToClient(P))]));
  Sh('xdotool mousemove 300 250'); Settle(400);
  P := Point(-1, -1); GetCursorPos(P);
  L('P12J cursor at 300,250 (inside the form): GetCursorPos=' + PS(P) + ' Mouse.CursorPos=' + PS(Mouse.CursorPos));
  Sh('xdotool mousemove 1100 850'); Settle(400);
  P := Point(-1, -1); GetCursorPos(P);
  L('P12J cursor at 1100,850 (outside): GetCursorPos=' + PS(P) + ' Mouse.CursorPos=' + PS(Mouse.CursorPos));
  Sh('xdotool mousemove 5 5'); Settle(400);
  P := Point(-1, -1); GetCursorPos(P);
  L('P12J cursor at 5,5 (outside): GetCursorPos=' + PS(P));
  Mouse.CursorPos := Point(123, 77); Settle(300);
  P := Point(-1, -1); GetCursorPos(P);
  L('P12J SetCursorPos(123,77): GetCursorPos=' + PS(P) + ' x11=' + Sh('xdotool getmouselocation | cut -d" " -f1,2'));
  L(Format('P12J monitor of the point 5,5: %d; of 700,5: %d; of -50,5 (nearest): %d; of -50,5 (primary): %d', [
    Screen.MonitorFromPoint(Point(5, 5)).MonitorNum, Screen.MonitorFromPoint(Point(700, 5)).MonitorNum,
    Screen.MonitorFromPoint(Point(-50, 5), mdNearest).MonitorNum, Screen.MonitorFromPoint(Point(-50, 5), mdPrimary).MonitorNum]));

  L(Format('P12J screen: %dx%d desktop=%s workarea=%s monitors=%d ppi=%d', [Screen.Width, Screen.Height, RS(Screen.DesktopRect), RS(Screen.WorkAreaRect), Screen.MonitorCount, Screen.PixelsPerInch]));
  for i := 0 to Screen.MonitorCount - 1 do
    L(Format('P12J monitor %d: bounds=%s workarea=%s primary=%s ppi=%d', [i, RS(Screen.Monitors[i].BoundsRect), RS(Screen.Monitors[i].WorkareaRect), BoolToStr(Screen.Monitors[i].Primary, True), Screen.Monitors[i].PixelsPerInch]));
  R := Rect(-1, -1, -1, -1);
  SystemParametersInfo(SPI_GETWORKAREA, 0, @R, 0);
  L('P12J SPI_GETWORKAREA=' + RS(R) + ' x11 workarea=' + Sh('xprop -root _NET_WORKAREA | cut -d= -f2'));
  S := '';
  for i := 0 to High(SMN) do
    S := S + ' ' + SMN[i] + '=' + IntToStr(GetSystemMetrics(SMV[i]));
  L('P12J metrics:' + S);
  DC := GetDC(0);
  L(Format('P12J devcaps: LOGPIXELSX=%d LOGPIXELSY=%d HORZRES=%d VERTRES=%d HORZSIZE=%d BITSPIXEL=%d font.ppi=%d',
    [GetDeviceCaps(DC, LOGPIXELSX), GetDeviceCaps(DC, LOGPIXELSY), GetDeviceCaps(DC, HORZRES), GetDeviceCaps(DC, VERTRES), GetDeviceCaps(DC, HORZSIZE), GetDeviceCaps(DC, BITSPIXEL), F.Font.PixelsPerInch]));
  ReleaseDC(0, DC);
  L(Format('P12J text: Canvas.TextHeight(Hg)=%d TextWidth(0123456789)=%d font.size=%d font.height=%d', [F.Canvas.TextHeight('Hg'), F.Canvas.TextWidth('0123456789'), F.Font.Size, GetFontData(F.Font.Reference.Handle).Height]));
  F.Canvas.Font.Size := 10;
  S := Format('size10: h=%d w=%d height=%d', [F.Canvas.TextHeight('Hg'), F.Canvas.TextWidth('0123456789'), F.Canvas.Font.Height]);
  F.Canvas.Font.Height := -20;
  S := S + Format(' height-20: h=%d w=%d size=%d', [F.Canvas.TextHeight('Hg'), F.Canvas.TextWidth('0123456789'), F.Canvas.Font.Size]);
  F.Canvas.Font.Size := 0;
  L('P12J text2: ' + S + Format(' button natural=%dx%d edit height=%d', [B.Width, B.Height, 0]));
  with TButton.Create(F) do
  begin
    Parent := F; AutoSize := True; Caption := 'Autosize button'; Left := 150; Top := 240;
    Settle(400);
    L(Format('P12J autosize button: %dx%d', [Width, Height]));
    Free;
  end;
  with TEdit.Create(F) do
  begin
    Parent := F; Left := 150; Top := 240; Text := 'x';
    Settle(400);
    L(Format('P12J edit default: %dx%d', [Width, Height]));
    Free;
  end;
  S := '';
  for Cap in TLCLCapability do
    S := S + ' ' + GetEnumName(TypeInfo(TLCLCapability), Ord(Cap)) + '=' + IntToStr(WidgetSet.GetLCLCapability(Cap));
  L('P12J caps:' + S);
  S := '';
  for i := 0 to MAX_SYS_COLORS do
    S := S + ' ' + IntToStr(i) + '=' + IntToHex(GetSysColor(i), 6);
  L('P12J syscolors:' + S);

  F.Moves := 0; F.Sizes := 0;
  F.Width := 450; Settle(700);
  L(Format('P12J Width:=450: LM_MOVE=%d LM_SIZE=%d', [F.Moves, F.Sizes]));
  F.Moves := 0; F.Sizes := 0;
  F.Left := 260; Settle(700);
  L(Format('P12J Left:=260: LM_MOVE=%d LM_SIZE=%d left,top=%d,%d x11=%s', [F.Moves, F.Sizes, F.Left, F.Top, XGeom('p12j-a')]));
  F.Moves := 0; F.Sizes := 0;
  Sh('xdotool search --name "^p12j-a$" windowmove 320 220'); Settle(900);
  L(Format('P12J moved from outside to 320,220: LM_MOVE=%d LM_SIZE=%d left,top=%d,%d x11=%s', [F.Moves, F.Sizes, F.Left, F.Top, XGeom('p12j-a')]));
  R := Rect(0, 0, 0, 0); GetWindowRect(F.Handle, R);
  L('P12J after the move: GetWindowRect=' + RS(R) + ' button ClientToScreen(0,0)=' + PS(B.ClientToScreen(Point(0, 0))));
  F.Moves := 0; F.Sizes := 0;
  Settle(1500);
  L(Format('P12J idle 1.5 s: LM_MOVE=%d LM_SIZE=%d', [F.Moves, F.Sizes]));
  F.Constraints.MaxWidth := 700; F.Constraints.MaxHeight := 600; Settle(500);
  F.Moves := 0; F.Sizes := 0;
  Settle(1500);
  L(Format('P12J idle 1.5 s with max constraints: LM_MOVE=%d LM_SIZE=%d', [F.Moves, F.Sizes]));
  F.Moves := 0; F.Sizes := 0;
  B.Caption := 'bb'; Cr.Invalidate; Settle(1000);
  L(Format('P12J repaint with max constraints: LM_MOVE=%d LM_SIZE=%d', [F.Moves, F.Sizes]));
  F.Constraints.MaxWidth := 0; F.Constraints.MaxHeight := 0;

  Cr.SetFocus; Settle(300);
  CaretCase('black', clBlack);
  CaretCase('white', clWhite);
  CaretCase('navy', clNavy);

  F2 := TP12jForm.CreateNew(Self);
  F2.Caption := 'p12j-b';
  F2.SetBounds(420, 300, 400, 300);
  P12jAct := 0; P12jDeact := 0;
  Application.AddOnActivateHandler(@P12jActivate);
  Application.AddOnDeactivateHandler(@P12jDeactivate);
  F2.Show; Settle(1000);
  L('P12J z-order (top first is x11 bottom-to-top list reversed; raw list): b shown: ' + Order);
  L(Format('P12J app events after showing b: activate=%d deactivate=%d', [P12jAct, P12jDeact]));
  SetWindowPos(F.Handle, HWND_TOP, 0, 0, 0, 0, SWP_NOMOVE or SWP_NOSIZE or SWP_NOACTIVATE); Settle(800);
  L('P12J SetWindowPos(a, HWND_TOP, NOACTIVATE): ' + Order);
  SetWindowPos(F.Handle, HWND_BOTTOM, 0, 0, 0, 0, SWP_NOMOVE or SWP_NOSIZE or SWP_NOACTIVATE); Settle(800);
  L('P12J SetWindowPos(a, HWND_BOTTOM, NOACTIVATE): ' + Order);
  SetWindowPos(F.Handle, HWND_TOP, 0, 0, 0, 0, SWP_NOMOVE or SWP_NOSIZE); Settle(800);
  L('P12J SetWindowPos(a, HWND_TOP): ' + Order);
  F2.BringToFront; Settle(800);
  L('P12J b.BringToFront: ' + Order);
  F2.SendToBack; Settle(800);
  L('P12J b.SendToBack: ' + Order);
  P12jAct := 0; P12jDeact := 0;
  F.SetFocus; Settle(500); F2.SetFocus; Settle(500); F.SetFocus; Settle(500);
  L(Format('P12J app events, focus a-b-a inside the app: activate=%d deactivate=%d', [P12jAct, P12jDeact]));
  Sh('xclock -name p12jclock -geometry 100x100+900+50 >/dev/null 2>&1 & sleep 1.2');
  P12jAct := 0; P12jDeact := 0;
  Sh('xdotool search --classname p12jclock windowactivate windowfocus 2>/dev/null; true'); Settle(900);
  L(Format('P12J app events, other program focused: activate=%d deactivate=%d Application.Active=%s', [P12jAct, P12jDeact, BoolToStr(Application.Active, True)]));
  P12jAct := 0; P12jDeact := 0;
  Sh('xdotool search --name "^p12j-a$" windowactivate windowfocus 2>/dev/null; true'); Settle(900);
  L(Format('P12J app events, back to a: activate=%d deactivate=%d Application.Active=%s', [P12jAct, P12jDeact, BoolToStr(Application.Active, True)]));
  B.SetFocus; Settle(500);
  P12jAct := 0; P12jDeact := 0;
  Sh('xdotool search --classname p12jclock windowactivate windowfocus 2>/dev/null; true'); Settle(900);
  L(Format('P12J app events, a button focused, other program focused: activate=%d deactivate=%d Application.Active=%s', [P12jAct, P12jDeact, BoolToStr(Application.Active, True)]));
  P12jAct := 0; P12jDeact := 0;
  Sh('xdotool search --name "^p12j-a$" windowactivate windowfocus 2>/dev/null; true'); Settle(900);
  L(Format('P12J app events, back to a: activate=%d deactivate=%d Application.Active=%s focused=%s', [P12jAct, P12jDeact, BoolToStr(Application.Active, True), BoolToStr(B.Focused, True)]));
  Sh('pkill -x xclock; true');
  Application.RemoveOnActivateHandler(@P12jActivate);
  Application.RemoveOnDeactivateHandler(@P12jDeactivate);

  F3 := TP12jForm.CreateNew(Self);
  F3.Caption := 'p12j-c';
  F3.SetBounds(100, 100, 640, 440);
  MMn := TMainMenu.Create(F3);
  MI := TMenuItem.Create(MMn); MI.Caption := 'File'; MMn.Items.Add(MI);
  with TMenuItem.Create(MMn) do begin Caption := 'Open'; MI.Add(TMenuItem(MMn.Components[MMn.ComponentCount - 1])); end;
  F3.Menu := MMn;
  JPn := TPanel.Create(F3); JPn.Parent := F3; JPn.Align := alBottom; JPn.Height := 20; JPn.Color := clRed; JPn.BevelOuter := bvNone;
  F3.Show; Settle(1000);
  L(Format('P12J form 640x440 with a menu: client=%dx%d height=%d x11=%s', [F3.ClientWidth, F3.ClientHeight, F3.Height, XGeom('p12j-c')]));
  P := F3.ClientToScreen(Point(0, 0));
  L(Format('P12J   client origin on screen=%s bottom panel top=%d (screen %d) red rows on screen=%s', [PS(P), JPn.Top, JPn.ClientToScreen(Point(0, 0)).Y,
    Sh(Format('import -window root %sp12j_m.png; convert %sp12j_m.png -crop 1x700+%d+0 +repage txt:- | grep -i "#FF0000" | sed -n "1p;\$p" | cut -d: -f1 | tr "\n" " "', [Dir, Dir, P.X + 300]))]));
  F3.Menu := nil; Settle(800);
  L(Format('P12J menu removed: client=%dx%d height=%d x11=%s panel top=%d', [F3.ClientWidth, F3.ClientHeight, F3.Height, XGeom('p12j-c'), JPn.Top]));
  F3.Menu := MMn; Settle(800);
  L(Format('P12J menu attached again: client=%dx%d height=%d x11=%s panel top=%d', [F3.ClientWidth, F3.ClientHeight, F3.Height, XGeom('p12j-c'), JPn.Top]));
  L(Format('P12J   red rows on screen=%s', [Sh(Format('import -window root %sp12j_m.png; convert %sp12j_m.png -crop 1x700+%d+0 +repage txt:- | grep -i "#FF0000" | sed -n "1p;\$p" | cut -d: -f1 | tr "\n" " "', [Dir, Dir, P.X + 300]))]));
  { the application stays active while a menu of its own is open }
  Application.AddOnActivateHandler(@P12jActivate);
  Application.AddOnDeactivateHandler(@P12jDeactivate);
  F3.SetFocus; Settle(600);
  P := F3.ClientToScreen(Point(0, 0));
  P12jAct := 0; P12jDeact := 0;
  Sh(Format('xdotool mousemove %d %d click 1', [P.X + 18, P.Y - 12])); Settle(900);
  L(Format('P12J app events, main menu held open 0.9 s: activate=%d deactivate=%d Application.Active=%s', [P12jAct, P12jDeact, BoolToStr(Application.Active, True)]));
  Sh('xdotool key Escape'); Settle(700);
  L(Format('P12J app events, menu closed: activate=%d deactivate=%d Application.Active=%s', [P12jAct, P12jDeact, BoolToStr(Application.Active, True)]));
  Application.RemoveOnActivateHandler(@P12jActivate);
  Application.RemoveOnDeactivateHandler(@P12jDeactivate);
  { an item of the menu takes the menu away }
  P12jGoneForm := F3;
  MI.Items[0].OnClick := @P12jMenuGone;
  Sh(Format('xdotool mousemove %d %d click 1', [P.X + 18, P.Y - 12])); Settle(600);
  Sh(Format('xdotool mousemove %d %d click 1', [P.X + 24, P.Y + 16])); Settle(1200);
  L(Format('P12J menu removed by its own item: menu=%s client=%dx%d height=%d x11=%s', [BoolToStr(F3.Menu <> nil, True), F3.ClientWidth, F3.ClientHeight, F3.Height, XGeom('p12j-c')]));
  MI.Items[0].OnClick := nil;
  P12jGoneForm := nil;
  Sh('xdotool key Escape'); Settle(300);
  { the menu changes while the window is maximized }
  F3.Menu := MMn; Settle(800);
  L(Format('P12J menu back: client=%dx%d height=%d x11=%s', [F3.ClientWidth, F3.ClientHeight, F3.Height, XGeom('p12j-c')]));
  F3.WindowState := wsMaximized; Settle(1500);
  L(Format('P12J maximized with the menu: client=%dx%d x11=%s', [F3.ClientWidth, F3.ClientHeight, XGeom('p12j-c')]));
  F3.Menu := nil; Settle(800);
  L(Format('P12J maximized, menu removed: client=%dx%d x11=%s', [F3.ClientWidth, F3.ClientHeight, XGeom('p12j-c')]));
  F3.WindowState := wsNormal; Settle(1500);
  L(Format('P12J restored without the menu: state=%d client=%dx%d height=%d x11=%s', [Ord(F3.WindowState), F3.ClientWidth, F3.ClientHeight, F3.Height, XGeom('p12j-c')]));
  F3.WindowState := wsMaximized; Settle(1500);
  F3.Menu := MMn; Settle(800);
  F3.WindowState := wsNormal; Settle(1500);
  L(Format('P12J maximized, menu attached, restored: state=%d client=%dx%d height=%d x11=%s', [Ord(F3.WindowState), F3.ClientWidth, F3.ClientHeight, F3.Height, XGeom('p12j-c')]));
  F3.Hide;
  { a fixed client height, the menu comes later }
  F4 := TP12jForm.CreateNew(Self);
  F4.Caption := 'p12j-d';
  F4.SetBounds(120, 120, 300, 200);
  F4.Constraints.MinHeight := 200;
  F4.Constraints.MaxHeight := 200;
  F4.Show; Settle(900);
  L(Format('P12J form 300x200, Min=Max height 200, no menu: client=%dx%d height=%d x11=%s', [F4.ClientWidth, F4.ClientHeight, F4.Height, XGeom('p12j-d')]));
  MMn2 := TMainMenu.Create(F4);
  MI := TMenuItem.Create(MMn2); MI.Caption := 'File'; MMn2.Items.Add(MI);
  MI.Add(TMenuItem.Create(MMn2)); MI.Items[0].Caption := 'Open';
  F4.Menu := MMn2; Settle(900);
  L(Format('P12J   menu attached: client=%dx%d height=%d x11=%s', [F4.ClientWidth, F4.ClientHeight, F4.Height, XGeom('p12j-d')]));
  F4.Menu := nil; Settle(900);
  L(Format('P12J   menu removed: client=%dx%d height=%d x11=%s', [F4.ClientWidth, F4.ClientHeight, F4.Height, XGeom('p12j-d')]));
  F4.Hide;
  { reference: maximize and restore a form without a menu }
  F2.Show; Settle(900);
  L(Format('P12J plain form: state=%d client=%dx%d x11=%s', [Ord(F2.WindowState), F2.ClientWidth, F2.ClientHeight, XGeom('p12j-b')]));
  F2.WindowState := wsMaximized; Settle(1500);
  L(Format('P12J plain form maximized: state=%d client=%dx%d x11=%s', [Ord(F2.WindowState), F2.ClientWidth, F2.ClientHeight, XGeom('p12j-b')]));
  F2.WindowState := wsNormal; Settle(1500);
  L(Format('P12J plain form restored: state=%d client=%dx%d x11=%s', [Ord(F2.WindowState), F2.ClientWidth, F2.ClientHeight, XGeom('p12j-b')]));
  F2.Hide;
  n := 0;
end;

procedure TMain.ProbeP12iw;
var
  F2: TForm;
  HBt: TButton;
  HW: THintWindow;
  O: string;

  procedure HintCase(const ATag: string; C: TControl);
  begin
    HW := THintWindow.Create(Self);
    HW.Color := clRed;
    HW.HintControl := C;
    HW.ActivateHint(Rect(760, 200, 860, 230), 'p12ihint');
    Settle(1500);
    O := '';
    RunCommand('/bin/sh', ['-c', 'import -window root ' + ExtractFilePath(ParamStr(0)) + 'out/p12iw_' + ATag + '.png; convert ' + ExtractFilePath(ParamStr(0)) + 'out/p12iw_' + ATag + '.png -crop 100x30+760+200 +repage txt:- | grep -c "#FF0000"'], O, [poWaitOnExit]);
    L('P12IW hint over the second form, ' + ATag + ': red pixels=' + Trim(O));
    HW.Free; Settle(600);
  end;

begin
  F2 := TForm.CreateNew(Self); F2.Caption := 'p12isecond'; F2.SetBounds(700, 100, 300, 200);
  HBt := TButton.Create(F2); HBt.SetBounds(10, 10, 80, 28); HBt.Parent := F2;
  F2.Show; Settle(1500);
  O := '';
  RunCommand('/bin/sh', ['-c', 'xdotool windowactivate $(xdotool search --name "^p12isecond$" | tail -1); sleep 1; xdotool getactivewindow getwindowname; xdotool getwindowgeometry $(xdotool search --name "^p12isecond$" | tail -1) | grep -o "Position: [0-9,]*"'], O, [poWaitOnExit]);
  L('P12IW active window: ' + StringReplace(Trim(O), LineEnding, ' ', [rfReplaceAll]));
  Settle(800);
  HintCase('control', HBt);
  HintCase('nocontrol', nil);
  F2.Free;
end;

procedure TMain.ProbeP12it;
var
  PM: TPopupMenu;
  MA, MB, MC, MD, MS, MS1: TMenuItem;
  Tr: TTrayIcon;
  Bm: TBitmap;
  IL: TImageList;
  Nm, Lay, Id: string;

  function ShA(const Cmd: string): string;
  var
    P: TProcess;
    Fn: string;
    SL: TStringList;
    T0: QWord;
  begin
    Fn := ExtractFilePath(ParamStr(0)) + 'out/p12i_' + IntToStr(GetProcessID) + '.txt';
    P := TProcess.Create(nil); P.Executable := '/bin/sh'; P.Parameters.Add('-c'); P.Parameters.Add('( ' + Cmd + ' ) > ' + Fn + ' 2>&1');
    P.Execute; T0 := GetTickCount64;
    while P.Running and (GetTickCount64 - T0 < 15000) do begin Application.ProcessMessages; Sleep(10); end;
    P.Free;
    SL := TStringList.Create;
    if FileExists(Fn) then SL.LoadFromFile(Fn);
    DeleteFile(Fn);
    Result := Trim(StringReplace(Trim(SL.Text), LineEnding, ' | ', [rfReplaceAll]));
    SL.Free;
  end;

  function Bus(const Method, Args: string): string;
  begin
    Result := ShA('gdbus call --session --timeout 5 --dest ' + Nm + ' --object-path /MenuBar --method com.canonical.dbusmenu.' + Method + ' ' + Args);
  end;

  function Labels(const S: string): string;
  var
    p, q: Integer;
  begin
    Result := ''; p := 1;
    repeat
      p := PosEx('''label'': <''', S, p);
      if p = 0 then Break;
      Inc(p, 11);
      q := PosEx('''>', S, p);
      Result := Result + '[' + Copy(S, p, q - p) + '] ';
      p := q;
    until False;
    Result := Trim(Result);
  end;

  function IdOf(const S, ALabel: string): string;
  var
    p, q: Integer;
  begin
    Result := '';
    p := Pos('''label'': <''' + ALabel + '''>', S);
    if p = 0 then Exit;
    q := RPosEx('(', S, p);
    Inc(q);
    while (q <= Length(S)) and (S[q] in ['0'..'9']) do begin Result := Result + S[q]; Inc(q); end;
  end;

  function NewItem(AParent: TMenuItem; const ACaption: string): TMenuItem;
  begin
    Result := TMenuItem.Create(Self); Result.Caption := ACaption; Result.OnClick := @P12iClick; AParent.Add(Result);
  end;

begin
  PM := TPopupMenu.Create(Self); PM.OnPopup := @P12iPopup;
  MA := NewItem(PM.Items, 'first'); MB := NewItem(PM.Items, 'second'); MC := NewItem(PM.Items, 'third');
  MS := NewItem(PM.Items, 'sub'); MS1 := NewItem(MS, 'inner');
  Tr := TTrayIcon.Create(Self); Tr.PopUpMenu := PM; Tr.Hint := 'h';
  Bm := TBitmap.Create; Bm.SetSize(16, 16); Bm.Canvas.Brush.Color := clRed; Bm.Canvas.FillRect(0, 0, 16, 16); Tr.Icon.Assign(Bm);
  Tr.Visible := True;
  Settle(800);
  L('P12IT shown=' + BoolToStr(Tr.Visible, True));
  Nm := ShA('gdbus call --session --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus --method org.freedesktop.DBus.ListNames | tr "," "\n" | grep -o "org.kde.StatusNotifierItem-' + IntToStr(GetProcessID) + '-[0-9]*" | head -1');
  if Nm = '' then begin L('P12IT no bus name'); Exit; end;
  P12iLog := '';
  Lay := Bus('GetLayout', '0 10 "[]"');
  if GetEnvironmentVariable('P12IRAW') <> '' then L('RAW ' + Lay);
  L('P12IT layout at start: ' + Labels(Lay) + ' ; events: ' + P12iLog);
  MA.Caption := 'changed'; MD := NewItem(PM.Items, 'added'); MB.Enabled := False;
  Settle(300);
  Lay := Bus('GetLayout', '0 10 "[]"');
  L('P12IT layout after the menu changed, not opened: ' + Labels(Lay) + ' ; second enabled=' + BoolToStr(Pos('''enabled'': <false>', Lay) = 0, True));
  P12iLog := '';
  L('P12IT AboutToShow(0) reply: ' + Bus('AboutToShow', '0') + ' ; events: ' + P12iLog);
  Settle(300);
  Lay := Bus('GetLayout', '0 10 "[]"');
  L('P12IT layout after AboutToShow: ' + Labels(Lay) + ' ; second enabled=' + BoolToStr(Pos('''enabled'': <false>', Lay) = 0, True));
  P12iLog := '';
  Bus('AboutToShow', '0'); Settle(300);
  L('P12IT opened again, menu unchanged: same ids=' + BoolToStr(Bus('GetLayout', '0 10 "[]"') = Lay, True) + ' ; events: ' + P12iLog);
  P12iLog := '';
  Id := IdOf(Lay, 'third');
  L('P12IT click third (found=' + BoolToStr(Id <> '', True) + '): ' + Bus('Event', Id + ' clicked "<0>" 0') + ' ; events: ' + P12iLog);
  P12iLog := '';
  Id := IdOf(Lay, 'inner');
  L('P12IT click inner (found=' + BoolToStr(Id <> '', True) + '): ' + Bus('Event', Id + ' clicked "<0>" 0') + ' ; events: ' + P12iLog);
  L('P12IT icon variants, static: ' + ShA('for i in 1 2 3 4 5 6; do gdbus call --session --dest ' + Nm + ' --object-path /StatusNotifierItem --method org.freedesktop.DBus.Properties.Get org.kde.StatusNotifierItem IconPixmap | md5sum | cut -c1-8; sleep 0.13; done | sort -u | wc -l'));
  IL := TImageList.Create(Self); IL.Width := 16; IL.Height := 16;
  IL.Add(Bm, nil);
  Bm.Canvas.Brush.Color := clBlue; Bm.Canvas.FillRect(0, 0, 16, 16); IL.Add(Bm, nil);
  Bm.Free;
  Tr.Icons := IL; Tr.AnimateInterval := 200; Tr.Animate := True;
  L('P12IT icon variants, animated: ' + ShA('for i in 1 2 3 4 5 6 7 8; do gdbus call --session --dest ' + Nm + ' --object-path /StatusNotifierItem --method org.freedesktop.DBus.Properties.Get org.kde.StatusNotifierItem IconPixmap | md5sum | cut -c1-8; sleep 0.13; done | sort -u | wc -l'));
  Tr.Animate := False;
  Lay := Bus('GetLayout', '0 10 "[]"');
  Id := IdOf(Lay, 'second');
  if Id = '' then Id := IdOf(Lay, 'third');
  L('P12IT about to click an item freed after the layout was read (id found=' + BoolToStr(Id <> '', True) + ')');
  Id := IdOf(Lay, 'third');
  MC.Free;
  P12iLog := '';
  L('P12IT click freed third: ' + Bus('Event', Id + ' clicked "<0>" 0') + ' ; events: ' + P12iLog);
  P12iLog := '';
  P12iHideTray := Tr;
  L('P12IT OnPopup hides the icon: ' + Copy(Bus('AboutToShow', '0'), 1, 60) + ' ; events: ' + P12iLog + '; visible=' + BoolToStr(Tr.Visible, True));
  Settle(500);
  Tr.Visible := True; Settle(800);
  Nm := ShA('gdbus call --session --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus --method org.freedesktop.DBus.ListNames | tr "," "\n" | grep -o "org.kde.StatusNotifierItem-' + IntToStr(GetProcessID) + '-[0-9]*" | tail -1');
  L('P12IT shown again: ' + Labels(ShA('gdbus call --session --timeout 5 --dest ' + Nm + ' --object-path /MenuBar/Item2 --method com.canonical.dbusmenu.GetLayout 0 10 "[]"')));
  Tr.Visible := False;
  Settle(300);
  L('P12IT hidden');
end;

procedure TMain.ProbeP12hc;
var
  Host, PL, PT: TPanel;
  SV, SH: TSplitter;
  HCool: TCoolBar;
  HBtn: TButton;
  Gr: TStringGrid;
  O: string;

  procedure Where(const AName: string; C: TControl);
  var
    P: TPoint;
  begin
    P := C.Parent.ClientToScreen(Point(C.Left, C.Top));
    L(Format('P12HC %s %d %d %d %d', [AName, P.X, P.Y, C.Width, C.Height]));
  end;

begin
  Host := TPanel.Create(Self);
  Host.Parent := Self; Host.SetBounds(10, 10, 620, 380); Host.BevelOuter := bvNone; Host.Caption := '';
  Host.BringToFront;
  HCool := TCoolBar.Create(Self);
  HCool.Parent := Host; HCool.Align := alTop; HCool.Height := 34;
  HBtn := TButton.Create(Self); HBtn.Caption := 'Band'; HBtn.Parent := HCool;
  PT := TPanel.Create(Self); PT.Parent := Host; PT.Align := alTop; PT.Height := 60; PT.Caption := 'top';
  SH := TSplitter.Create(Self); SH.Parent := Host; SH.Align := alTop; SH.Top := PT.Top + PT.Height + 1; SH.Height := 8;
  PL := TPanel.Create(Self); PL.Parent := Host; PL.Align := alLeft; PL.Width := 120; PL.Caption := 'left';
  SV := TSplitter.Create(Self); SV.Parent := Host; SV.Align := alLeft; SV.Left := PL.Left + PL.Width + 1; SV.Width := 8;
  Gr := TStringGrid.Create(Self);
  Gr.Parent := Host; Gr.Align := alClient;
  Gr.FixedCols := 0; Gr.RowCount := 5;
  with Gr.Columns.Add do begin Title.Caption := 'Chk'; ButtonStyle := cbsCheckboxColumn; Width := 50; end;
  with Gr.Columns.Add do begin Title.Caption := 'Name'; Width := 120; end;
  with Gr.Columns.Add do begin Title.Caption := 'Pick'; ButtonStyle := cbsPickList; PickList.Add('a'); Width := 80; end;
  Gr.Cells[0, 1] := '1'; Gr.Cells[0, 2] := '0'; Gr.Cells[0, 3] := '';
  Gr.Cells[1, 1] := 'beta'; Gr.Cells[1, 2] := 'alpha'; Gr.Cells[1, 3] := 'gamma';
  Gr.ColumnClickSorts := True;
  Gr.SortColRow(True, 1);
  Settle(600);
  Where('host', Host); Where('splitV', SV); Where('splitH', SH); Where('coolbar', HCool); Where('grid', Gr);
  if GetEnvironmentVariable('P12HPNG') <> '' then
    RunCommand('import', ['-window', 'root', GetEnvironmentVariable('P12HPNG')], O);
  L('DONE');
  Application.Terminate;
end;

procedure TMain.ProbeP12h;
const
  CD = TColor($00C08040);
var
  B: TBitmap;
  H: HDC;
  S: string;
  SImg, SMsk: HBITMAP;
  i: Integer;
  Sz: TSize;
  StBmp: TBitmap;
  RawR: TRect;

  procedure Wipe;
  begin
    B.Free; B := TBitmap.Create; B.SetSize(64, 40);
    B.Canvas.Brush.Style := bsSolid; B.Canvas.Brush.Color := CD; B.Canvas.FillRect(0, 0, 64, 40);
    B.Canvas.Font.Color := clBlack;
    H := B.Canvas.Handle;
  end;

  function Changed: string;
  var
    x, y, n, ax, bx, ay, by: Integer;
  begin
    n := 0; ax := MaxInt; bx := -1; ay := MaxInt; by := -1;
    for y := 0 to 39 do
      for x := 0 to 63 do
        if B.Canvas.Pixels[x, y] <> CD then
        begin
          Inc(n);
          if x < ax then ax := x; if x > bx then bx := x;
          if y < ay then ay := y; if y > by then by := y;
        end;
    if n = 0 then Result := 'n=0'
    else Result := Format('n=%d x=%d..%d y=%d..%d mid=%s', [n, ax, bx, ay, by, CS(B.Canvas.Pixels[32, 20])]);
  end;

  procedure E(const AName: string; const D: TThemedElementDetails);
  var
    R: TRect;
    Z: TSize;
    T: string;
  begin
    Wipe;
    T := '';
    try
      ThemeServices.DrawElement(H, D, Rect(4, 4, 60, 36), nil);
      T := Changed;
    except
      on Ex: Exception do T := 'EXC ' + Ex.ClassName;
    end;
    Z := ThemeServices.GetDetailSizeForPPI(D, 96);
    R := ThemeServices.ContentRect(H, D, Rect(4, 4, 60, 36));
    L(Format('P12H el %-28s draw %s ; size %dx%d ; content (%d,%d,%d,%d) ; transparent=%s',
      [AName, T, Z.cx, Z.cy, R.Left, R.Top, R.Right, R.Bottom, BoolToStr(ThemeServices.HasTransparentParts(D), True)]));
  end;

  function Ink: string;
  var
    x, y, v, best: Integer;
    cc, bc: TColor;
  begin
    best := -1; bc := 0;
    for y := 0 to 39 do
      for x := 0 to 63 do
      begin
        cc := B.Canvas.Pixels[x, y];
        if cc = CD then continue;
        v := Abs(Integer(cc and $FF) - $40) + Abs(Integer((cc shr 8) and $FF) - $80) + Abs(Integer((cc shr 16) and $FF) - $C0);
        if v > best then begin best := v; bc := cc; end;
      end;
    if best < 0 then Result := 'none' else Result := CS(bc);
  end;

  procedure F(const AName: string; AType, AState: Cardinal);
  var
    Ok: Boolean;
    T: string;
  begin
    Wipe;
    Ok := False;
    try
      Ok := DrawFrameControl(H, Rect(4, 4, 60, 36), AType, AState);
      T := Changed;
    except
      on Ex: Exception do T := 'EXC ' + Ex.ClassName;
    end;
    L(Format('P12H2 dfc %-24s %s result=%s', [AName, T, BoolToStr(Ok, True)]));
  end;

  procedure Sheet(ACol, ARow, AW, AH: Integer; const AEl: TThemedElementDetails); overload;
  begin
    ThemeServices.DrawElement(H, AEl, Bounds(ACol * 80 + 4, ARow * 42 + 4, AW, AH), nil);
  end;
  procedure Sheet(ACol, ARow, AW, AH: Integer; AEl: TThemedButton); overload; begin Sheet(ACol, ARow, AW, AH, ThemeServices.GetElementDetails(AEl)); end;
  procedure Sheet(ACol, ARow, AW, AH: Integer; AEl: TThemedComboBox); overload; begin Sheet(ACol, ARow, AW, AH, ThemeServices.GetElementDetails(AEl)); end;
  procedure Sheet(ACol, ARow, AW, AH: Integer; AEl: TThemedEdit); overload; begin Sheet(ACol, ARow, AW, AH, ThemeServices.GetElementDetails(AEl)); end;
  procedure Sheet(ACol, ARow, AW, AH: Integer; AEl: TThemedSpin); overload; begin Sheet(ACol, ARow, AW, AH, ThemeServices.GetElementDetails(AEl)); end;
  procedure Sheet(ACol, ARow, AW, AH: Integer; AEl: TThemedProgress); overload; begin Sheet(ACol, ARow, AW, AH, ThemeServices.GetElementDetails(AEl)); end;
  procedure Sheet(ACol, ARow, AW, AH: Integer; AEl: TThemedScrollBar); overload; begin Sheet(ACol, ARow, AW, AH, ThemeServices.GetElementDetails(AEl)); end;
  procedure Sheet(ACol, ARow, AW, AH: Integer; AEl: TThemedTrackBar); overload; begin Sheet(ACol, ARow, AW, AH, ThemeServices.GetElementDetails(AEl)); end;
  procedure Sheet(ACol, ARow, AW, AH: Integer; AEl: TThemedRebar); overload; begin Sheet(ACol, ARow, AW, AH, ThemeServices.GetElementDetails(AEl)); end;
  procedure Sheet(ACol, ARow, AW, AH: Integer; AEl: TThemedListView); overload; begin Sheet(ACol, ARow, AW, AH, ThemeServices.GetElementDetails(AEl)); end;
  procedure Sheet(ACol, ARow, AW, AH: Integer; AEl: TThemedTab); overload; begin Sheet(ACol, ARow, AW, AH, ThemeServices.GetElementDetails(AEl)); end;
  procedure Sheet(ACol, ARow, AW, AH: Integer; AEl: TThemedWindow); overload; begin Sheet(ACol, ARow, AW, AH, ThemeServices.GetElementDetails(AEl)); end;
  procedure Sheet(ACol, ARow, AW, AH: Integer; AEl: TThemedHeader); overload; begin Sheet(ACol, ARow, AW, AH, ThemeServices.GetElementDetails(AEl)); end;
  procedure Sheet(ACol, ARow, AW, AH: Integer; AEl: TThemedToolBar); overload; begin Sheet(ACol, ARow, AW, AH, ThemeServices.GetElementDetails(AEl)); end;
  procedure Sheet(ACol, ARow, AW, AH: Integer; AEl: TThemedTreeview); overload; begin Sheet(ACol, ARow, AW, AH, ThemeServices.GetElementDetails(AEl)); end;

  procedure Stock(const AName: string; AId: LongInt);
  var
    Ok: Boolean;
    T: string;
  begin
    SImg := 0; SMsk := 0;
    Ok := ThemeServices.GetStockImage(AId, SImg, SMsk);
    T := BoolToStr(Ok, True);
    if Ok and (SImg <> 0) then
    begin
      StBmp := TBitmap.Create;
      try
        StBmp.Handle := SImg;
        T := T + Format(' %dx%d mask=%s', [StBmp.Width, StBmp.Height, BoolToStr(SMsk <> 0, True)]);
      finally
        StBmp.Free;
      end;
      if SMsk <> 0 then DeleteObject(SMsk);
    end;
    L('P12H stock ' + AName + ': ' + T);
  end;

begin
  B := nil;
  L(Format('P12H themes enabled=%s available=%s', [BoolToStr(ThemeServices.ThemesEnabled, True), BoolToStr(ThemeServices.ThemesAvailable, True)]));
  E('button push normal', ThemeServices.GetElementDetails(tbPushButtonNormal));
  E('button push pressed', ThemeServices.GetElementDetails(tbPushButtonPressed));
  E('button checkbox checked', ThemeServices.GetElementDetails(tbCheckBoxCheckedNormal));
  E('button radio checked', ThemeServices.GetElementDetails(tbRadioButtonCheckedNormal));
  E('button groupbox', ThemeServices.GetElementDetails(tbGroupBoxNormal));
  E('combo dropdown button', ThemeServices.GetElementDetails(tcDropDownButtonNormal));
  E('edit text normal', ThemeServices.GetElementDetails(teEditTextNormal));
  E('spin up', ThemeServices.GetElementDetails(tsUpNormal));
  E('spin down', ThemeServices.GetElementDetails(tsDownNormal));
  E('progress bar', ThemeServices.GetElementDetails(tpBar));
  E('progress chunk', ThemeServices.GetElementDetails(tpChunk));
  E('scrollbar arrow up', ThemeServices.GetElementDetails(tsArrowBtnUpNormal));
  E('scrollbar thumb vert', ThemeServices.GetElementDetails(tsThumbBtnVertNormal));
  E('scrollbar track vert', ThemeServices.GetElementDetails(tsLowerTrackVertNormal));
  E('scrollbar gripper horz', ThemeServices.GetElementDetails(tsGripperHorzNormal));
  E('trackbar track', ThemeServices.GetElementDetails(ttbTrack));
  E('trackbar thumb', ThemeServices.GetElementDetails(ttbThumbNormal));
  E('status pane', ThemeServices.GetElementDetails(tsPane));
  E('status gripper', ThemeServices.GetElementDetails(tsGripper));
  E('rebar gripper', ThemeServices.GetElementDetails(trGripper));
  E('rebar gripper vert', ThemeServices.GetElementDetails(trGripperVert));
  E('rebar band', ThemeServices.GetElementDetails(trBandNormal));
  E('listview item selected', ThemeServices.GetElementDetails(tlListItemSelected));
  E('tab item selected', ThemeServices.GetElementDetails(ttTabItemSelected));
  E('tab item normal', ThemeServices.GetElementDetails(ttTabItemNormal));
  E('tab pane', ThemeServices.GetElementDetails(ttPane));
  E('window caption', ThemeServices.GetElementDetails(twCaptionActive));
  E('window close button', ThemeServices.GetElementDetails(twCloseButtonNormal));
  E('window small close button', ThemeServices.GetElementDetails(twSmallCloseButtonNormal));
  E('window frame left', ThemeServices.GetElementDetails(twFrameLeftActive));
  E('header item', ThemeServices.GetElementDetails(thHeaderItemNormal));
  E('toolbar button hot', ThemeServices.GetElementDetails(ttbButtonHot));
  E('toolbar separator', ThemeServices.GetElementDetails(ttbSeparatorNormal));
  E('toolbar split dropdown', ThemeServices.GetElementDetails(ttbSplitButtonDropDownNormal));
  E('treeview glyph opened', ThemeServices.GetElementDetails(ttGlyphOpened));
  E('treeview item selected', ThemeServices.GetElementDetails(ttItemSelected));
  E('tooltip', ThemeServices.GetElementDetails(tttStandardNormal));
  E('menu popup item hot', ThemeServices.GetElementDetails(tmPopupItemHot));

  { text }
  Wipe;
  ThemeServices.DrawText(H, ThemeServices.GetElementDetails(tbPushButtonNormal), 'Wg', Rect(4, 4, 60, 36), DT_LEFT or DT_SINGLELINE, 0);
  S := 'DC, push button normal: ' + Changed;
  Wipe;
  ThemeServices.DrawText(H, ThemeServices.GetElementDetails(tbPushButtonDisabled), 'Wg', Rect(4, 4, 60, 36), DT_LEFT or DT_SINGLELINE, 0);
  S := S + ' ; DC, disabled: ' + Changed;
  Wipe;
  ThemeServices.DrawText(B.Canvas, ThemeServices.GetElementDetails(tbPushButtonNormal), 'Wg', Rect(4, 4, 60, 36), DT_LEFT or DT_SINGLELINE, 0);
  S := S + ' ; canvas, normal: ' + Changed;
  Wipe;
  ThemeServices.DrawText(B.Canvas, ThemeServices.GetElementDetails(tbPushButtonDisabled), 'Wg', Rect(4, 4, 60, 36), DT_LEFT or DT_SINGLELINE, 0);
  S := S + ' ; canvas, disabled: ' + Changed;
  L('P12H text ' + S);
  Wipe;
  with ThemeServices.GetTextExtent(H, ThemeServices.GetElementDetails(tbPushButtonNormal), 'Wg', DT_LEFT or DT_SINGLELINE, nil) do
    L(Format('P12H text extent (%d,%d,%d,%d) ; canvas TextWidth=%d TextHeight=%d', [Left, Top, Right, Bottom, B.Canvas.TextWidth('Wg'), B.Canvas.TextHeight('Wg')]));

  { stock images }
  Stock('idButtonOk', idButtonOk);
  Stock('idButtonCancel', idButtonCancel);
  Stock('idButtonHelp', idButtonHelp);
  Stock('idButtonYes', idButtonYes);
  Stock('idButtonClose', idButtonClose);
  Stock('idDialogWarning', idDialogWarning);
  Stock('idDialogError', idDialogError);
  Stock('idDialogInfo', idDialogInfo);
  Stock('idDialogConfirm', idDialogConfirm);
  Stock('idDialogShield', idDialogShield);
  for i := 0 to 0 do
  begin
    SImg := 0; SMsk := 0;
    if ThemeServices.GetStockImage(idDialogWarning, 48, 48, SImg, SMsk) then
    begin
      StBmp := TBitmap.Create; StBmp.Handle := SImg; Sz.cx := StBmp.Width; Sz.cy := StBmp.Height; StBmp.Free;
      if SMsk <> 0 then DeleteObject(SMsk);
      L(Format('P12H stock idDialogWarning asked 48x48: %dx%d', [Sz.cx, Sz.cy]));
    end
    else
      L('P12H stock idDialogWarning asked 48x48: False');
  end;
  L(Format('P12H options: toShowButtonImages=%d toShowMenuImages=%d', [ThemeServices.GetOption(toShowButtonImages), ThemeServices.GetOption(toShowMenuImages)]));

  { second part: more elements, text colour, DrawFrameControl }
  E('checkbox unchecked', ThemeServices.GetElementDetails(tbCheckBoxUncheckedNormal));
  E('checkbox mixed', ThemeServices.GetElementDetails(tbCheckBoxMixedNormal));
  E('checkbox checked disabled', ThemeServices.GetElementDetails(tbCheckBoxCheckedDisabled));
  E('radio unchecked', ThemeServices.GetElementDetails(tbRadioButtonUncheckedNormal));
  E('header sort arrow up', ThemeServices.GetElementDetails(thHeaderSortArrowSortedUp));
  E('header sort arrow down', ThemeServices.GetElementDetails(thHeaderSortArrowSortedDown));
  E('toolbar dropdown button', ThemeServices.GetElementDetails(ttbDropDownButtonNormal));
  E('toolbar split dropdown hot', ThemeServices.GetElementDetails(ttbSplitButtonDropDownHot));
  E('window min button', ThemeServices.GetElementDetails(twMinButtonNormal));
  E('window max button', ThemeServices.GetElementDetails(twMaxButtonNormal));
  E('window restore button', ThemeServices.GetElementDetails(twRestoreButtonNormal));
  E('window help button', ThemeServices.GetElementDetails(twHelpButtonNormal));
  E('window small close hot', ThemeServices.GetElementDetails(twSmallCloseButtonHot));
  E('window small close pushed', ThemeServices.GetElementDetails(twSmallCloseButtonPushed));
  E('window small close disabled', ThemeServices.GetElementDetails(twSmallCloseButtonDisabled));
  E('window mdi restore button', ThemeServices.GetElementDetails(twMDIRestoreButtonNormal));
  E('window small caption active', ThemeServices.GetElementDetails(twSmallCaptionActive));
  E('window small caption inactive', ThemeServices.GetElementDetails(twSmallCaptionInactive));
  E('window small frame bottom', ThemeServices.GetElementDetails(twSmallFrameBottomActive));
  E('scrollbar upper track vert', ThemeServices.GetElementDetails(tsUpperTrackVertNormal));
  E('scrollbar upper track horz', ThemeServices.GetElementDetails(tsUpperTrackHorzNormal));
  E('scrollbar arrow down', ThemeServices.GetElementDetails(tsArrowBtnDownNormal));
  E('scrollbar arrow left', ThemeServices.GetElementDetails(tsArrowBtnLeftNormal));
  E('scrollbar arrow right dis', ThemeServices.GetElementDetails(tsArrowBtnRightDisabled));
  E('scrollbar thumb horz', ThemeServices.GetElementDetails(tsThumbBtnHorzNormal));
  E('rebar root', ThemeServices.GetElementDetails(trRebarRoot));
  E('rebar band hot', ThemeServices.GetElementDetails(trBandHot));
  E('tab top item selected', ThemeServices.GetElementDetails(ttTopTabItemSelected));
  E('trackbar track vert', ThemeServices.GetElementDetails(ttbTrackVert));
  E('trackbar thumb vert', ThemeServices.GetElementDetails(ttbThumbVertNormal));
  E('progress bar vert', ThemeServices.GetElementDetails(tpBarVert));
  E('progress chunk vert', ThemeServices.GetElementDetails(tpChunkVert));
  E('edit text disabled', ThemeServices.GetElementDetails(teEditTextDisabled));
  E('combo dropdown pressed', ThemeServices.GetElementDetails(tcDropDownButtonPressed));
  E('listview item hot', ThemeServices.GetElementDetails(tlListItemHot));
  E('treeview glyph closed', ThemeServices.GetElementDetails(ttGlyphClosed));

  Wipe;
  ThemeServices.DrawText(H, ThemeServices.GetElementDetails(tbPushButtonNormal), 'Wg', Rect(4, 4, 60, 36), DT_LEFT or DT_SINGLELINE, 0);
  S := 'DC normal ink=' + Ink;
  Wipe;
  ThemeServices.DrawText(H, ThemeServices.GetElementDetails(tbPushButtonDisabled), 'Wg', Rect(4, 4, 60, 36), DT_LEFT or DT_SINGLELINE, 0);
  S := S + ' ; DC disabled ink=' + Ink;
  Wipe;
  ThemeServices.DrawText(B.Canvas, ThemeServices.GetElementDetails(tbPushButtonDisabled), 'Wg', Rect(4, 4, 60, 36), DT_LEFT or DT_SINGLELINE, 0);
  S := S + ' ; canvas disabled ink=' + Ink;
  Wipe;
  ThemeServices.DrawText(H, ThemeServices.GetElementDetails(tttStandardNormal), 'Wg', Rect(4, 4, 60, 36), DT_CENTER or DT_VCENTER or DT_SINGLELINE, 0);
  S := S + ' ; DC tooltip centred: ' + Changed + ' ink=' + Ink;
  Wipe;
  SetTextColor(H, clRed);
  ThemeServices.DrawText(H, ThemeServices.GetElementDetails(ttItemNormal), 'Wg', Rect(4, 4, 60, 36), DT_LEFT or DT_SINGLELINE, 0);
  S := S + Format(' ; DC red text ink=%s colour after=%s', [Ink, CS(GetTextColor(H))]);
  L('P12H2 text ' + S);

  for i := 0 to 2 do
  begin
    Wipe;
    RawR := Rect(4, 4, 60, 36);
    case i of
      0: DrawText(H, 'Wg', 2, RawR, DT_SINGLELINE or DT_NOPREFIX or DT_NOCLIP or DT_VCENTER or DT_CENTER);
      1: DrawText(H, 'Wg', 2, RawR, DT_SINGLELINE or DT_NOPREFIX or DT_VCENTER or DT_CENTER);
      2: DrawText(H, 'Wg', 2, RawR, DT_SINGLELINE or DT_NOPREFIX or DT_NOCLIP or DT_BOTTOM or DT_RIGHT);
    end;
    L(Format('P12H2 rawtext %d: %s', [i, Changed]));
  end;
  E('listview item hot selected raw', ThemeServices.GetElementDetails(tlListItemSelected));
  E('window close inactive', ThemeServices.GetElementDetails(twCloseButtonInactive));
  E('groupbox disabled', ThemeServices.GetElementDetails(tbGroupBoxDisabled));
  E('scrollbar thumb pressed', ThemeServices.GetElementDetails(tsThumbBtnVertPressed));
  F('button push', DFC_BUTTON, DFCS_BUTTONPUSH);
  F('button push pushed', DFC_BUTTON, DFCS_BUTTONPUSH or DFCS_PUSHED);
  F('button check', DFC_BUTTON, DFCS_BUTTONCHECK);
  F('button check checked', DFC_BUTTON, DFCS_BUTTONCHECK or DFCS_CHECKED);
  F('button 3state checked', DFC_BUTTON, DFCS_BUTTON3STATE or DFCS_CHECKED);
  F('button radio checked', DFC_BUTTON, DFCS_BUTTONRADIO or DFCS_CHECKED);
  F('scroll up', DFC_SCROLL, DFCS_SCROLLUP);
  F('scroll down', DFC_SCROLL, DFCS_SCROLLDOWN);
  F('scroll left', DFC_SCROLL, DFCS_SCROLLLEFT);
  F('scroll right', DFC_SCROLL, DFCS_SCROLLRIGHT);
  F('scroll combobox', DFC_SCROLL, DFCS_SCROLLCOMBOBOX);
  F('scroll combobox pushed', DFC_SCROLL, DFCS_SCROLLCOMBOBOX or DFCS_PUSHED);
  F('scroll down inactive', DFC_SCROLL, DFCS_SCROLLDOWN or DFCS_INACTIVE);
  F('menu arrow', DFC_MENU, DFCS_MENUARROW);
  F('menu check', DFC_MENU, DFCS_MENUCHECK);
  F('menu bullet', DFC_MENU, DFCS_MENUBULLET);
  F('caption close', DFC_CAPTION, DFCS_CAPTIONCLOSE);
  F('caption min', DFC_CAPTION, DFCS_CAPTIONMIN);
  F('caption max', DFC_CAPTION, DFCS_CAPTIONMAX);
  F('caption restore', DFC_CAPTION, DFCS_CAPTIONRESTORE);
  F('caption help', DFC_CAPTION, DFCS_CAPTIONHELP);
  F('caption close pushed', DFC_CAPTION, DFCS_CAPTIONCLOSE or DFCS_PUSHED);
  F('caption close flat', DFC_CAPTION, DFCS_CAPTIONCLOSE or DFCS_FLAT);
  B.Free;

  { a sheet to look at }
  if GetEnvironmentVariable('P12HPNG') <> '' then
  begin
    B := TBitmap.Create;
    B.SetSize(560, 300);
    B.Canvas.Brush.Style := bsSolid; B.Canvas.Brush.Color := clBtnFace; B.Canvas.FillRect(0, 0, 560, 300);
    H := B.Canvas.Handle;
    Sheet(0, 0, 80, 26, tbPushButtonNormal); Sheet(1, 0, 80, 26, tbPushButtonHot); Sheet(2, 0, 80, 26, tbPushButtonPressed);
    Sheet(3, 0, 16, 16, tbCheckBoxUncheckedNormal); Sheet(4, 0, 16, 16, tbCheckBoxCheckedNormal); Sheet(5, 0, 16, 16, tbCheckBoxMixedNormal);
    Sheet(6, 0, 16, 16, tbCheckBoxCheckedDisabled);
    Sheet(0, 1, 16, 16, tbRadioButtonUncheckedNormal); Sheet(1, 1, 16, 16, tbRadioButtonCheckedNormal);
    Sheet(2, 1, 80, 40, tbGroupBoxNormal);
    Sheet(3, 1, 20, 24, tcDropDownButtonNormal); Sheet(4, 1, 20, 24, tcDropDownButtonPressed);
    Sheet(5, 1, 80, 24, teEditTextNormal); Sheet(6, 1, 80, 24, teEditTextDisabled);
    Sheet(0, 2, 18, 12, tsUpNormal); Sheet(1, 2, 18, 12, tsDownNormal);
    Sheet(2, 2, 80, 16, tpBar); Sheet(3, 2, 50, 16, tpChunk);
    Sheet(4, 2, 16, 16, tsArrowBtnUpNormal); Sheet(5, 2, 16, 16, tsArrowBtnRightDisabled);
    Sheet(6, 2, 16, 40, tsThumbBtnVertNormal);
    Sheet(0, 3, 16, 40, tsUpperTrackVertNormal); Sheet(1, 3, 60, 16, tsThumbBtnHorzNormal);
    Sheet(2, 3, 80, 6, ttbTrack); Sheet(3, 3, 18, 18, ttbThumbNormal);
    Sheet(4, 3, 6, 40, trGripper); Sheet(5, 3, 40, 6, trGripperVert);
    Sheet(6, 3, 80, 20, tlListItemSelected);
    Sheet(0, 4, 70, 28, ttTabItemSelected); Sheet(1, 4, 70, 28, ttTabItemNormal); Sheet(2, 4, 70, 28, ttTabItemHot);
    Sheet(3, 4, 80, 40, ttPane);
    Sheet(4, 4, 80, 22, twSmallCaptionActive); Sheet(5, 4, 80, 22, twSmallCaptionInactive);
    Sheet(6, 4, 80, 3, twSmallFrameBottomActive);
    Sheet(0, 5, 9, 9, twSmallCloseButtonNormal); Sheet(1, 5, 14, 14, twSmallCloseButtonHot); Sheet(2, 5, 14, 14, twSmallCloseButtonPushed);
    Sheet(3, 5, 14, 14, twMinButtonNormal); Sheet(4, 5, 14, 14, twMaxButtonNormal); Sheet(5, 5, 14, 14, twRestoreButtonNormal);
    Sheet(6, 5, 22, 22, twCloseButtonNormal);
    Sheet(0, 6, 8, 5, thHeaderSortArrowSortedUp); Sheet(1, 6, 8, 5, thHeaderSortArrowSortedDown);
    Sheet(2, 6, 12, 22, ttbSplitButtonDropDownNormal); Sheet(3, 6, 12, 22, ttbSplitButtonDropDownHot);
    Sheet(4, 6, 80, 22, thHeaderItemNormal); Sheet(5, 6, 16, 16, ttGlyphOpened); Sheet(6, 6, 16, 16, ttGlyphClosed);
    B.SaveToFile(GetEnvironmentVariable('P12HPNG'));
    B.Free;
  end;
  L('DONE');
  Application.Terminate;
end;

procedure TMain.ProbeP12f;
const
  PM: array[0..15] of TPenMode = (pmBlack, pmWhite, pmNop, pmNot, pmCopy, pmNotCopy, pmMergePenNot, pmMaskPenNot,
    pmMergeNotPen, pmMaskNotPen, pmMerge, pmNotMerge, pmMask, pmNotMask, pmXor, pmNotXor);
  ROPS: array[0..14] of Cardinal = (SRCCOPY, SRCPAINT, SRCAND, SRCINVERT, SRCERASE, NOTSRCCOPY, NOTSRCERASE,
    MERGECOPY, MERGEPAINT, PATCOPY, PATPAINT, PATINVERT, DSTINVERT, BLACKNESS, WHITENESS);
  ROPN: array[0..14] of string = ('SRCCOPY', 'SRCPAINT', 'SRCAND', 'SRCINVERT', 'SRCERASE', 'NOTSRCCOPY', 'NOTSRCERASE',
    'MERGECOPY', 'MERGEPAINT', 'PATCOPY', 'PATPAINT', 'PATINVERT', 'DSTINVERT', 'BLACKNESS', 'WHITENESS');
  PFS: array[0..4] of TPixelFormat = (pf1bit, pf8bit, pf16bit, pf24bit, pf32bit);
  CD = TColor($00C08040); { destination }
  CP = TColor($003060F0); { pen / source }
  CPat = TColor($0010E020); { brush / pattern }
var
  GV: array[0..3] of TTriVertex; GRc: TGradientRect; GT: array[0..1] of TGradientTriangle;
  RBits: array[0..15] of DWord; RHb, RHb2, ROld: HBITMAP; RDC: HDC; RIntf: TLazIntfImage; RSz: TSize;
  B, S2, S3: TBitmap;
  H, SH, WDC: HDC;
  pn1, pn2, op: HGDIOBJ;
  br1, br2, ob: HGDIOBJ;
  sv, i, k, n1, n2: Integer;
  ok: Boolean;
  rc: TRect;
  s: string;
  LBr: TLogBrush;
  pts: array[0..1] of TPoint;
  vt: array[0..3] of TTriVertex;
  tri: TGradientTriangle;
  gr: TGradientRect;
  IInf: TIconInfo;
  ic: HICON;
  Ico: TIcon;
  mbits: array[0..31] of Byte;
  Raw: TRawImage;
  buf: array[0..63] of Char;
  qp: TPanel;
  cv: TCanvas;
  LI: TLazIntfImage;
  FC: TFPColor;
  SP0: TPoint;
  flags: Cardinal;

  procedure Wipe(C: TColor);
  begin
    B.Free; B := TBitmap.Create; B.SetSize(40, 40);
    B.Canvas.Pen.Mode := pmCopy; B.Canvas.Pen.Style := psSolid; B.Canvas.Pen.Width := 1; B.Canvas.Pen.Color := clBlack;
    B.Canvas.Brush.Style := bsSolid; B.Canvas.Brush.Color := C; B.Canvas.FillRect(0, 0, 40, 40);
    H := B.Canvas.Handle;
  end;

  { the most frequent colours of an area: 'RRGGBB-as-TColor:count ...' }
  function Hist(x1, y1, x2, y2: Integer): string;
  var
    SL: TStringList;
    x, y, j, m, bi: Integer;
    key: string;
  begin
    SL := TStringList.Create;
    try
      for y := y1 to y2 do for x := x1 to x2 do
      begin
        key := CS(B.Canvas.Pixels[x, y]);
        j := SL.IndexOf(key);
        if j < 0 then SL.AddObject(key, TObject(PtrInt(1)))
        else SL.Objects[j] := TObject(PtrInt(SL.Objects[j]) + 1);
      end;
      Result := '';
      for m := 1 to 5 do
      begin
        bi := -1;
        for j := 0 to SL.Count - 1 do
          if (bi < 0) or (PtrInt(SL.Objects[j]) > PtrInt(SL.Objects[bi])) then bi := j;
        if bi < 0 then break;
        Result := Result + SL[bi] + ':' + IntToStr(PtrInt(SL.Objects[bi])) + ' ';
        SL.Delete(bi);
      end;
      if SL.Count > 0 then Result := Result + '+' + IntToStr(SL.Count) + ' more';
      Result := Trim(Result);
    finally
      SL.Free;
    end;
  end;

  function Box(C: TColor): string;
  var
    x, y, n, mnx, mny, mxx, mxy: Integer;
  begin
    n := 0; mnx := 999; mny := 999; mxx := -1; mxy := -1;
    for y := 0 to 39 do for x := 0 to 39 do
      if B.Canvas.Pixels[x, y] <> C then
      begin
        Inc(n);
        if x < mnx then mnx := x; if x > mxx then mxx := x;
        if y < mny then mny := y; if y > mxy then mxy := y;
      end;
    if n = 0 then Result := 'n=0' else Result := Format('n=%d box=%d,%d..%d,%d', [n, mnx, mny, mxx, mxy]);
  end;

  function Px(x, y: Integer): string;
  begin
    Result := CS(B.Canvas.Pixels[x, y]);
  end;

  function Hex(P: PByte; N: Integer): string;
  var
    j: Integer;
  begin
    Result := '';
    if P = nil then begin Result := 'nil'; exit; end;
    for j := 0 to N - 1 do Result := Result + IntToHex(P[j], 2);
  end;

  function Desc(const D: TRawImageDescription): string;
  begin
    Result := Format('fmt=%d depth=%d bpp=%d %dx%d R%d<<%d G%d<<%d B%d<<%d A%d<<%d byteorder=%d lineorder=%d lineend=%d maskbpp=%d',
      [Ord(D.Format), D.Depth, D.BitsPerPixel, D.Width, D.Height, D.RedPrec, D.RedShift, D.GreenPrec, D.GreenShift,
       D.BluePrec, D.BlueShift, D.AlphaPrec, D.AlphaShift, Ord(D.ByteOrder), Ord(D.LineOrder), Ord(D.LineEnd), D.MaskBitsPerPixel]);
  end;

begin
  B := nil;
  try
    { ---- A-GDI-17 ---- }
    L('--- 17 SaveDC / RestoreDC');
    try
      Wipe(clWhite);
      pn1 := CreatePen(PS_SOLID, 1, clRed); pn2 := CreatePen(PS_SOLID, 1, clBlue);
      br1 := CreateSolidBrush(clLime); br2 := CreateSolidBrush(clYellow);
      op := SelectObject(H, pn1); ob := SelectObject(H, br1);
      SetBkMode(H, TRANSPARENT); SetTextColor(H, clRed); SetBkColor(H, clAqua);
      sv := SaveDC(H);
      SelectObject(H, pn2); SelectObject(H, br2); SetBkMode(H, OPAQUE); SetTextColor(H, clBlue); SetBkColor(H, clFuchsia);
      SetWindowOrgEx(H, -10, -10, nil);
      IntersectClipRect(H, 0, 0, 2, 2);
      ok := RestoreDC(H, sv);
      Rectangle(H, 5, 5, 20, 20);
      i := SetBkMode(H, TRANSPARENT);
      s := Format('bkmode=%d(1=transparent,2=opaque) textcolor=%s bkcolor=%s', [i, CS(GetTextColor(H)), CS(GetBkColor(H))]);
      SelectObject(H, op); SelectObject(H, ob);
      L(Format('P12F 17 SaveDC=%d RestoreDC=%s; rectangle drawn after the restore: border=%s fill=%s %s; %s',
        [sv, BoolToStr(ok, True), Px(5, 10), Px(10, 10), Box(clWhite), s]));
      Wipe(clWhite);
      op := SelectObject(H, pn1); ob := SelectObject(H, br1);
      SaveDC(H); SelectObject(H, pn2);
      SaveDC(H); SelectObject(H, br2);
      ok := RestoreDC(H, -1);
      Rectangle(H, 2, 2, 12, 12);
      s := 'after first RestoreDC(-1): border=' + Px(2, 6) + ' fill=' + Px(6, 6);
      ok := RestoreDC(H, -1);
      Rectangle(H, 20, 2, 30, 12);
      SelectObject(H, op); SelectObject(H, ob);
      L('P12F 17 nested (red pen+lime brush, save, blue pen, save, yellow brush): ' + s + ' ; after the second: border=' + Px(20, 6) + ' fill=' + Px(24, 6) + ' ok=' + BoolToStr(ok, True));
      DeleteObject(pn1); DeleteObject(pn2); DeleteObject(br1); DeleteObject(br2);
      { the canvas way: TCanvas keeps its own state, the DC is only told }
      Wipe(clWhite);
      B.Canvas.Pen.Color := clRed; B.Canvas.Brush.Color := clLime; B.Canvas.Rectangle(30, 30, 33, 33);
      sv := SaveDC(B.Canvas.Handle);
      B.Canvas.Pen.Color := clBlue; B.Canvas.Brush.Color := clYellow; B.Canvas.Rectangle(34, 34, 37, 37);
      RestoreDC(B.Canvas.Handle, sv);
      B.Canvas.Rectangle(5, 5, 20, 20);
      L('P12F 17 TCanvas pen red->blue, brush lime->yellow inside SaveDC/RestoreDC, then Canvas.Rectangle: border=' + Px(5, 10) + ' fill=' + Px(10, 10));
      { a pen that is deleted while a saved level names it }
      Wipe(clWhite);
      pn1 := CreatePen(PS_SOLID, 1, clRed); pn2 := CreatePen(PS_SOLID, 1, clBlue);
      op := SelectObject(H, pn1);
      sv := SaveDC(H);
      SelectObject(H, pn2);
      DeleteObject(pn1);
      ok := RestoreDC(H, sv);
      MoveToEx(H, 2, 20, nil); LineTo(H, 30, 20);
      SelectObject(H, op); DeleteObject(pn2);
      L('P12F 17 the saved pen deleted before RestoreDC: ok=' + BoolToStr(ok, True) + ' line drawn afterwards=' + Px(10, 20));
      { a second DC with levels of its own, and a DC destroyed with open levels }
      S2 := TBitmap.Create; S2.SetSize(8, 8); S2.Canvas.Brush.Color := clWhite; S2.Canvas.FillRect(0, 0, 8, 8);
      pn1 := CreatePen(PS_SOLID, 1, clGreen);
      op := SelectObject(S2.Canvas.Handle, pn1);
      SaveDC(S2.Canvas.Handle); SaveDC(S2.Canvas.Handle);
      SelectObject(S2.Canvas.Handle, op);
      S2.Free;
      DeleteObject(pn1);
      L('P12F 17 a bitmap freed with two open levels, then the pen deleted: alive');
    except
      on E: Exception do L('P12F 17 EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;

    { ---- A-GDI-01 ---- }
    L('--- 01 pen modes (destination ' + CS(CD) + ', pen/brush ' + CS(CP) + ')');
    for k := 0 to 15 do
    try
      Wipe(CD);
      B.Canvas.Pen.Color := CP; B.Canvas.Pen.Mode := PM[k];
      B.Canvas.Line(0, 5, 30, 5);
      B.Canvas.Brush.Color := CP;
      B.Canvas.Rectangle(5, 10, 20, 25);
      B.Canvas.Pen.Mode := pmCopy;
      L(Format('P12F 01 %-14s line=%s rectangle interior=%s', [GetEnumName(TypeInfo(TPenMode), Ord(PM[k])), Px(10, 5), Px(10, 15)]));
    except
      on E: Exception do L('P12F 01 EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;

    try
      Wipe(clWhite);
      B.Canvas.Pen.Color := clRed; B.Canvas.Pen.Mode := pmXor;
      B.Canvas.Line(0, 2, 30, 2); s := 'once=' + Px(10, 2);
      B.Canvas.Line(0, 2, 30, 2); s := s + ' twice=' + Px(10, 2);
      L('P12F 01 pmXor red on white: ' + s);
      Wipe(clBlack);
      B.Canvas.Pen.Color := clWhite; B.Canvas.Pen.Mode := pmXor;
      B.Canvas.Line(0, 2, 30, 2); s := 'once=' + Px(10, 2);
      B.Canvas.Line(0, 2, 30, 2); s := s + ' twice=' + Px(10, 2);
      L('P12F 01 pmXor white on black: ' + s);
      Wipe(CD);
      B.Canvas.Pen.Color := clWhite; B.Canvas.Pen.Mode := pmXor;
      B.Canvas.Line(0, 2, 30, 2); s := 'once=' + Px(10, 2);
      B.Canvas.Line(0, 2, 30, 2); s := s + ' twice=' + Px(10, 2);
      B.Canvas.Pen.Mode := pmNot;
      B.Canvas.Line(0, 6, 30, 6); s := s + ' ; pmNot once=' + Px(10, 6);
      B.Canvas.Line(0, 6, 30, 6); s := s + ' twice=' + Px(10, 6);
      L('P12F 01 pmXor white on ' + CS(CD) + ': ' + s);
      { what must not follow the mode: FillRect, text, a bitmap }
      Wipe(CD);
      B.Canvas.Pen.Color := CP; B.Canvas.Pen.Mode := pmXor;
      B.Canvas.Line(0, 2, 30, 2);
      B.Canvas.Brush.Color := clRed; B.Canvas.Brush.Style := bsSolid; B.Canvas.FillRect(2, 10, 8, 16);
      s := 'FillRect red=' + Px(4, 12);
      S2 := TBitmap.Create; S2.SetSize(4, 4); S2.Canvas.Brush.Color := clLime; S2.Canvas.FillRect(0, 0, 4, 4);
      B.Canvas.Draw(12, 10, S2); S2.Free;
      s := s + ' Draw(lime bitmap)=' + Px(13, 11);
      B.Canvas.Brush.Color := clYellow; B.Canvas.Font.Color := clBlack; B.Canvas.TextOut(20, 20, 'W');
      s := s + ' TextOut background=' + Px(21, 21);
      B.Canvas.Pen.Mode := pmCopy;
      B.Canvas.Line(0, 36, 30, 36);
      L('P12F 01 while Pen.Mode is pmXor: ' + s + ' ; back to pmCopy, a line=' + Px(10, 36));
    except
      on E: Exception do L('P12F 01 EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;

    { ---- A-GDI-02 ---- }
    L('--- 02 BitBlt raster operations (destination ' + CS(CD) + ', source ' + CS(CP) + ', brush ' + CS(CPat) + ')');
    S2 := TBitmap.Create; S2.SetSize(10, 10); S2.Canvas.Brush.Color := CP; S2.Canvas.FillRect(0, 0, 10, 10);
    for k := 0 to 14 do
    try
      Wipe(CD);
      B.Canvas.Brush.Color := CPat; B.Canvas.FillRect(38, 38, 39, 39);
      ok := BitBlt(B.Canvas.Handle, 5, 5, 10, 10, S2.Canvas.Handle, 0, 0, ROPS[k]);
      L(Format('P12F 02 %-12s ok=%s pixel=%s', [ROPN[k], BoolToStr(ok, True), Px(8, 8)]));
    except
      on E: Exception do L('P12F 02 EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;
    S2.Free;

    { ---- A-GDI-03 ---- }
    L('--- 03 mirrored StretchBlt, bitmap to bitmap (source: top-left red, top-right blue, bottom lime)');
    try
      S2 := TBitmap.Create; S2.SetSize(10, 10);
      S2.Canvas.Brush.Color := clLime; S2.Canvas.FillRect(0, 0, 10, 10);
      S2.Canvas.Brush.Color := clRed; S2.Canvas.FillRect(0, 0, 5, 5);
      S2.Canvas.Brush.Color := clBlue; S2.Canvas.FillRect(5, 0, 10, 5);
      Wipe(clWhite); SH := S2.Canvas.Handle;
      ok := StretchBlt(H, 0, 0, 10, 10, SH, 0, 0, 10, 10, SRCCOPY);
      L(Format('P12F 03 plain            ok=%s (1,1)=%s (8,1)=%s (1,8)=%s', [BoolToStr(ok, True), Px(1, 1), Px(8, 1), Px(1, 8)]));
      ok := StretchBlt(H, 30, 0, -10, 10, SH, 0, 0, 10, 10, SRCCOPY);
      L(Format('P12F 03 width -10 at 30  ok=%s (21,1)=%s (28,1)=%s (21,8)=%s', [BoolToStr(ok, True), Px(21, 1), Px(28, 1), Px(21, 8)]));
      ok := StretchBlt(H, 0, 30, 10, -10, SH, 0, 0, 10, 10, SRCCOPY);
      L(Format('P12F 03 height -10 at 30 ok=%s (1,21)=%s (1,28)=%s (8,28)=%s', [BoolToStr(ok, True), Px(1, 21), Px(1, 28), Px(8, 28)]));
      ok := StretchBlt(H, 20, 20, 10, 10, SH, 10, 0, -10, 10, SRCCOPY);
      L(Format('P12F 03 source width -10 ok=%s (21,21)=%s (28,21)=%s (21,28)=%s', [BoolToStr(ok, True), Px(21, 21), Px(28, 21), Px(21, 28)]));
      S2.Free;
    except
      on E: Exception do L('P12F 03 EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;

    { ---- A-GDI-04 ---- }
    L('--- 04 a window DC as the source');
    try
      qp := TPanel.Create(Self); qp.Name := 'qp'; qp.Caption := ''; qp.BevelOuter := bvNone; qp.ParentColor := False; qp.Color := clRed;
      qp.Parent := Self; qp.SetBounds(200, 200, 60, 40); qp.BringToFront;
      Settle(600);
      Wipe(clWhite);
      WDC := GetDC(qp.Handle);
      ok := BitBlt(H, 0, 0, 10, 10, WDC, 5, 5, SRCCOPY);
      cv := TCanvas.Create; cv.Handle := WDC;
      s := CS(cv.Pixels[8, 8]);
      cv.Handle := 0; cv.Free;
      ReleaseDC(qp.Handle, WDC);
      L(Format('P12F 04 red panel: BitBlt from GetDC(panel) ok=%s pixel=%s ; Pixels on that DC=%s', [BoolToStr(ok, True), Px(5, 5), s]));
      SP0 := qp.ClientToScreen(Point(0, 0));
      Wipe(clWhite);
      WDC := GetDC(0);
      ok := BitBlt(H, 0, 0, 10, 10, WDC, SP0.X + 5, SP0.Y + 5, SRCCOPY);
      ReleaseDC(0, WDC);
      L(Format('P12F 04 BitBlt from the screen DC at the panel: ok=%s pixel=%s', [BoolToStr(ok, True), Px(5, 5)]));
      Wipe(clWhite);
      WDC := GetDC(Handle);
      ok := BitBlt(H, 0, 0, 10, 10, WDC, 205, 205, SRCCOPY);
      ReleaseDC(Handle, WDC);
      L(Format('P12F 04 BitBlt from GetDC(form) at the panel: ok=%s pixel=%s', [BoolToStr(ok, True), Px(5, 5)]));
      qp.Free;
    except
      on E: Exception do L('P12F 04 EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;

    { ---- A-GDI-11 ---- }
    L('--- 11 hatch brush (red cross on yellow, background colour aqua)');
    try
      LBr.lbStyle := BS_HATCHED; LBr.lbColor := clRed; LBr.lbHatch := HS_CROSS;
      br1 := CreateBrushIndirect(LBr);
      Wipe(clYellow);
      SetBkColor(H, clAqua); SetBkMode(H, TRANSPARENT);
      rc := Rect(0, 0, 40, 40); FillRect(H, rc, br1);
      L('P12F 11 FillRect, TRANSPARENT: ' + Hist(0, 0, 39, 39));
      Wipe(clYellow);
      SetBkColor(H, clAqua); SetBkMode(H, OPAQUE);
      rc := Rect(0, 0, 40, 40); FillRect(H, rc, br1);
      L('P12F 11 FillRect, OPAQUE:      ' + Hist(0, 0, 39, 39));
      Wipe(clYellow);
      SetBkColor(H, clAqua); SetBkMode(H, TRANSPARENT);
      ob := SelectObject(H, br1); Rectangle(H, 0, 0, 40, 40); SelectObject(H, ob);
      L('P12F 11 Rectangle, TRANSPARENT: ' + Hist(1, 1, 38, 38));
      Wipe(clYellow);
      SetBkColor(H, clAqua); SetBkMode(H, OPAQUE);
      ob := SelectObject(H, br1); Rectangle(H, 0, 0, 40, 40); SelectObject(H, ob);
      L('P12F 11 Rectangle, OPAQUE:      ' + Hist(1, 1, 38, 38));
      DeleteObject(br1);
      Wipe(clYellow);
      B.Canvas.Brush.Color := clRed; B.Canvas.Brush.Style := bsCross; B.Canvas.FillRect(0, 0, 40, 40);
      L('P12F 11 TCanvas bsCross FillRect: ' + Hist(0, 0, 39, 39));
      Wipe(clYellow);
      B.Canvas.Brush.Color := clAqua; B.Canvas.Brush.Style := bsSolid; B.Canvas.FillRect(0, 0, 1, 1);
      B.Canvas.Brush.Color := clRed; B.Canvas.Brush.Style := bsCross; B.Canvas.FillRect(0, 2, 40, 40);
      L('P12F 11 TCanvas: solid aqua brush used first, then bsCross FillRect on yellow: ' + Hist(0, 2, 39, 39));
      Wipe(clYellow);
      B.Canvas.Brush.Color := clRed; B.Canvas.Brush.Style := bsDiagCross; B.Canvas.Pen.Color := clBlue; B.Canvas.Ellipse(0, 0, 40, 40);
      L('P12F 11 TCanvas bsDiagCross Ellipse on yellow: ' + Hist(0, 0, 39, 39));
    except
      on E: Exception do L('P12F 11 EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;

    { ---- A-GDI-16 ---- }
    L('--- 16 map mode');
    try
      Wipe(clWhite);
      br1 := CreateSolidBrush(clRed);
      i := SetMapMode(H, MM_ANISOTROPIC);
      SetWindowExtEx(H, 10, 10, nil); SetViewPortExtEx(H, 20, 20, nil);
      rc := Rect(2, 2, 6, 6); FillRect(H, rc, br1);
      pts[0] := Point(2, 2); pts[1] := Point(6, 6);
      ok := LPtoDP(H, pts, 2);
      s := Format('LPtoDP ok=%s (2,2)->(%d,%d) (6,6)->(%d,%d) GetMapMode=%d previous=%d', [BoolToStr(ok, True), pts[0].X, pts[0].Y, pts[1].X, pts[1].Y, GetMapMode(H), i]);
      SetMapMode(H, MM_TEXT);
      DeleteObject(br1);
      L('P12F 16 MM_ANISOTROPIC window 10x10 viewport 20x20, FillRect(2,2,6,6): ' + Box(clWhite) + ' ; ' + s);
    except
      on E: Exception do L('P12F 16 EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;

    try
      Wipe(clWhite);
      br1 := CreateSolidBrush(clRed);
      SetMapMode(H, MM_ANISOTROPIC);
      SetWindowExtEx(H, 10, 10, nil); SetViewPortExtEx(H, 20, 20, nil);
      SetWindowOrgEx(H, 1, 1, nil);
      rc := Rect(2, 2, 6, 6); FillRect(H, rc, br1);
      pts[0] := Point(0, 0); GetWindowOrgEx(H, @pts[0]);
      s := Format('window origin 1,1 at scale 2: GetWindowOrgEx=%d,%d', [pts[0].X, pts[0].Y]);
      pts[0] := Point(2, 2); LPtoDP(H, pts, 1);
      s := s + Format(' LPtoDP(2,2)=%d,%d', [pts[0].X, pts[0].Y]);
      pts[0] := Point(10, 10); DPtoLP(H, pts, 1);
      s := s + Format(' DPtoLP(10,10)=%d,%d', [pts[0].X, pts[0].Y]);
      SetWindowOrgEx(H, 0, 0, nil);
      SetMapMode(H, MM_TEXT);
      L('P12F 16 ' + s + ' ; FillRect(2,2,6,6): ' + Box(clWhite));
      Wipe(clWhite);
      sv := SaveDC(H);
      SetMapMode(H, MM_ANISOTROPIC);
      SetWindowExtEx(H, 10, 10, nil); SetViewPortExtEx(H, 30, 30, nil);
      RestoreDC(H, sv);
      rc := Rect(2, 2, 6, 6); FillRect(H, rc, br1);
      L(Format('P12F 16 scale set inside SaveDC/RestoreDC, FillRect(2,2,6,6) afterwards: %s GetMapMode=%d', [Box(clWhite), GetMapMode(H)]));
      Wipe(clWhite);
      SetMapMode(H, MM_ISOTROPIC);
      SetWindowExtEx(H, 10, 10, nil); SetViewPortExtEx(H, 20, 30, nil);
      rc := Rect(2, 2, 6, 6); FillRect(H, rc, br1);
      SetMapMode(H, MM_TEXT);
      L('P12F 16 MM_ISOTROPIC window 10x10 viewport 20x30, FillRect(2,2,6,6): ' + Box(clWhite));
      Wipe(clWhite);
      SetMapMode(H, MM_ANISOTROPIC);
      SetWindowExtEx(H, 10, 10, nil); SetViewPortExtEx(H, 20, 20, nil);
      B.Canvas.Pen.Color := clBlue; B.Canvas.Pen.Width := 1; B.Canvas.Line(2, 2, 10, 2);
      B.Canvas.Font.Color := clBlack; B.Canvas.Brush.Style := bsClear; B.Canvas.TextOut(1, 4, 'W');
      s := Format('TextWidth(W)=%d', [B.Canvas.TextWidth('W')]);
      SetMapMode(B.Canvas.Handle, MM_TEXT);
      L('P12F 16 at scale 2: Line(2,2,10,2) and TextOut(1,4,W): ' + Box(clWhite) + ' ' + s + ' line pixels row 4: ' + Hist(0, 4, 39, 5));
      Wipe(clWhite);
      rc := Rect(2, 2, 6, 6); FillRect(H, rc, br1);
      L('P12F 16 back in MM_TEXT, FillRect(2,2,6,6): ' + Box(clWhite));
      DeleteObject(br1);
    except
      on E: Exception do L('P12F 16 EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;

    { ---- A-GDI-22 ---- }
    L('--- 22 DrawText');
    try
      Wipe(clWhite);
      rc := Rect(0, 0, 38, 20); StrPCopy(buf, 'WWWWWWWWWWWW');
      DrawText(H, buf, -1, rc, DT_SINGLELINE);
      s := Box(clWhite);
      Wipe(clWhite);
      rc := Rect(0, 0, 38, 20); StrPCopy(buf, 'WWWWWWWWWWWW');
      DrawText(H, buf, -1, rc, DT_SINGLELINE or DT_END_ELLIPSIS);
      L('P12F 22 12 W in a 38 wide rect: plain ' + s + ' ; DT_END_ELLIPSIS ' + Box(clWhite) + ' last column used=' + BoolToStr(Box(clWhite) <> s, True) + '(differs from plain)');
      Wipe(clWhite);
      rc := Rect(0, 0, 38, 20); StrPCopy(buf, 'WWWWWWWWWWWW');
      DrawText(H, buf, -1, rc, DT_SINGLELINE or DT_END_ELLIPSIS or DT_MODIFYSTRING);
      L('P12F 22 DT_MODIFYSTRING: buffer afterwards=[' + StrPas(buf) + ']');
      Wipe(clWhite);
      rc := Rect(0, 0, 0, 0); DrawText(H, 'a'#9'b', -1, rc, DT_CALCRECT or DT_SINGLELINE or DT_EXPANDTABS); n1 := rc.Right;
      rc := Rect(0, 0, 0, 0); DrawText(H, 'a        b', -1, rc, DT_CALCRECT or DT_SINGLELINE); n2 := rc.Right;
      rc := Rect(0, 0, 0, 0); DrawText(H, 'a'#9'b', -1, rc, DT_CALCRECT or DT_SINGLELINE); i := rc.Right;
      rc := Rect(0, 0, 0, 0); DrawText(H, 'aaaaaaa'#9'b', -1, rc, DT_CALCRECT or DT_SINGLELINE or DT_EXPANDTABS); k := rc.Right;
      L(Format('P12F 22 widths: a<tab>b with DT_EXPANDTABS=%d ; a+8 spaces+b=%d ; a<tab>b without the flag=%d ; 7 a<tab>b with the flag=%d ; a=%d b=%d space=%d x=%d',
        [n1, n2, i, k, B.Canvas.TextWidth('a'), B.Canvas.TextWidth('b'), B.Canvas.TextWidth(' '), B.Canvas.TextWidth('x')]));
    except
      on E: Exception do L('P12F 22 EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;

    { ---- A-GDI-27 ---- }
    L('--- 27 DrawEdge(EDGE_RAISED) on a clBtnFace bitmap, rect 5,5..35,35');
    for k := 0 to 5 do
    try
      case k of
        0: begin flags := BF_RECT; s := 'BF_RECT'; end;
        1: begin flags := BF_RECT or BF_FLAT; s := 'BF_RECT+BF_FLAT'; end;
        2: begin flags := BF_RECT or BF_MONO; s := 'BF_RECT+BF_MONO'; end;
        3: begin flags := BF_DIAGONAL_ENDTOPRIGHT; s := 'BF_DIAGONAL_ENDTOPRIGHT'; end;
        4: begin flags := BF_RECT or BF_MIDDLE; s := 'BF_RECT+BF_MIDDLE'; end;
      else begin flags := BF_RECT or BF_ADJUST; s := 'BF_RECT+BF_ADJUST'; end;
      end;
      Wipe(clFuchsia);
      rc := Rect(5, 5, 35, 35);
      ok := DrawEdge(H, rc, EDGE_RAISED, flags);
      L(Format('P12F 27 %-24s ok=%s rect after=%s (5,5)=%s (6,6)=%s (34,34)=%s (33,33)=%s centre=%s diagonal(10,29)=%s changed %s',
        [s, BoolToStr(ok, True), RS(rc), Px(5, 5), Px(6, 6), Px(34, 34), Px(33, 33), Px(20, 20), Px(10, 29), Box(clFuchsia)]));
    except
      on E: Exception do L('P12F 27 EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;

    { ---- A-GDI-28 ---- }
    L('--- 28 GradientFill');
    try
      Wipe(clWhite);
      FillChar(vt, SizeOf(vt), 0);
      vt[0].x := 5; vt[0].y := 5; vt[0].Red := $FF00;
      vt[1].x := 35; vt[1].y := 5; vt[1].Red := $FF00;
      vt[2].x := 20; vt[2].y := 35; vt[2].Blue := $FF00;
      tri.Vertex1 := 0; tri.Vertex2 := 1; tri.Vertex3 := 2;
      ok := GradientFill(H, @vt[0], 3, @tri, 1, GRADIENT_FILL_TRIANGLE);
      L(Format('P12F 28 triangle (red top edge, blue bottom tip): ok=%s (20,8)=%s (20,30)=%s outside(6,30)=%s %s', [BoolToStr(ok, True), Px(20, 8), Px(20, 30), Px(6, 30), Box(clWhite)]));
      Wipe(clWhite);
      FillChar(vt, SizeOf(vt), 0);
      vt[0].x := 0; vt[0].y := 0; vt[0].Red := $FF00; vt[0].Alpha := $0000;
      vt[1].x := 40; vt[1].y := 40; vt[1].Blue := $FF00; vt[1].Alpha := $FF00;
      gr.UpperLeft := 0; gr.LowerRight := 1;
      ok := GradientFill(H, @vt[0], 2, @gr, 1, GRADIENT_FILL_RECT_H);
      L(Format('P12F 28 rect, horizontal red(alpha 0) to blue(alpha FF): ok=%s (1,20)=%s (20,20)=%s (38,20)=%s', [BoolToStr(ok, True), Px(1, 20), Px(20, 20), Px(38, 20)]));
    except
      on E: Exception do L('P12F 28 EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;

    { ---- A-GDI-29 / I-21 ---- }
    L('--- 29 CreateIconIndirect with a mask (8x8 red, left half masked out)');
    try
      S2 := TBitmap.Create; S2.SetSize(8, 8); S2.Canvas.Brush.Color := clRed; S2.Canvas.FillRect(0, 0, 8, 8);
      for i := 0 to 31 do mbits[i] := 0;
      for i := 0 to 7 do mbits[i * 2] := $F0;
      FillChar(IInf, SizeOf(IInf), 0);
      IInf.fIcon := True;
      IInf.hbmMask := CreateBitmap(8, 8, 1, 1, @mbits[0]);
      IInf.hbmColor := S2.Handle;
      ic := CreateIconIndirect(@IInf);
      s := 'mask bitmap=' + BoolToStr(IInf.hbmMask <> 0, True) + ' icon=' + BoolToStr(ic <> 0, True);
      Wipe(clWhite);
      if ic <> 0 then
      begin
        Ico := TIcon.Create;
        Ico.Handle := ic;
        s := s + Format(' TIcon %dx%d', [Ico.Width, Ico.Height]);
        B.Canvas.Draw(5, 5, Ico);
        Ico.Free;
      end;
      L('P12F 29 ' + s + ' ; drawn at 5,5: masked half (6,8)=' + Px(6, 8) + ' visible half (11,8)=' + Px(11, 8) + ' ' + Box(clWhite));
      if IInf.hbmMask <> 0 then DeleteObject(IInf.hbmMask);
      { the way of the LCL: an icon made from a bitmap with a transparent colour }
      S2.Canvas.Brush.Color := clLime; S2.Canvas.FillRect(0, 0, 4, 8);
      S2.TransparentColor := clLime; S2.Transparent := True;
      Ico := TIcon.Create;
      try
        Ico.Assign(S2);
        Wipe(clWhite);
        B.Canvas.Draw(5, 5, Ico);
        L(Format('P12F 29 TIcon.Assign(bitmap 8x8, left half lime = transparent) %dx%d drawn at 5,5: masked half (6,8)=%s visible half (11,8)=%s %s',
          [Ico.Width, Ico.Height, Px(6, 8), Px(11, 8), Box(clWhite)]));
      finally
        Ico.Free;
      end;
      S2.Free;
    except
      on E: Exception do L('P12F 29 EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;

    { ---- review checks ---- }
    L('--- R review checks');
    try
      Wipe(clWhite);
      SetViewportOrgEx(H, 0, 0, nil);
      sv := SaveDC(H);
      SetViewportOrgEx(H, 20, 10, nil);
      RestoreDC(H, sv);
      pts[0] := Point(-1, -1); GetViewportOrgEx(H, @pts[0]);
      br1 := CreateSolidBrush(clRed);
      rc := Rect(2, 2, 6, 6); FillRect(H, rc, br1);
      L(Format('P12F R3 viewport origin 20,10 set inside SaveDC/RestoreDC: GetViewportOrgEx=%d,%d FillRect(2,2,6,6): %s', [pts[0].X, pts[0].Y, Box(clWhite)]));
      SetViewportOrgEx(H, 0, 0, nil);
    except
      on E: Exception do L('P12F R EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;
    try
      Wipe(clLime);
      S2 := TBitmap.Create; S2.SetSize(5, 2); S2.Canvas.Brush.Color := clFuchsia; S2.Canvas.FillRect(0, 0, 5, 2);
      S2.Canvas.Brush.Color := CP; S2.Canvas.FillRect(2, 0, 5, 2);
      S2.TransparentColor := clFuchsia; S2.Transparent := True;
      B.Canvas.Draw(10, 10, S2); S2.Free;
      L('P12F R5 masked bitmap 5x2 (2 columns transparent) on lime: (10,10)=' + Px(10, 10) + ' (11,11)=' + Px(11, 11) + ' (12,10)=' + Px(12, 10) + ' (14,11)=' + Px(14, 11));
    except
      on E: Exception do L('P12F R EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;
    try
      Wipe(clWhite);
      for i := 0 to 15 do RBits[i] := $FFFF0000;
      RHb := CreateBitmap(4, 4, 1, 32, @RBits[0]);
      RDC := CreateCompatibleDC(0);
      ROld := SelectObject(RDC, RHb);
      BitBlt(H, 10, 10, 4, 4, RDC, 0, 0, SRCCOPY);
      s := 'drawn=' + Px(11, 11) + ' GetPixel on its DC=' + IntToHex(WidgetSet.DCGetPixel(RDC, 1, 1), 6);
      SelectObject(RDC, ROld);
      S2 := TBitmap.Create; S2.Handle := RHb;
      RIntf := S2.CreateIntfImage;
      s := s + Format(' IntfImage r=%.2x g=%.2x b=%.2x', [RIntf.Colors[1, 1].Red shr 8, RIntf.Colors[1, 1].Green shr 8, RIntf.Colors[1, 1].Blue shr 8]);
      RIntf.Free; S2.Free;
      L('P12F R6 CreateBitmap(4,4,1,32, FFFF0000 = red in a DIB): ' + s + ' (red=0000FF)');
    except
      on E: Exception do L('P12F R EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;
    try
      Wipe(clBlack);
      S2 := TBitmap.Create; S2.SetSize(10, 10); S2.Canvas.Brush.Color := clWhite; S2.Canvas.FillRect(0, 0, 10, 10);
      BitBlt(H, 10, 10, 10, 10, S2.Canvas.Handle, 0, 0, NOTSRCCOPY);
      s := 'NOTSRCCOPY white on black: (9,15)=' + Px(9, 15) + ' (10,15)=' + Px(10, 15) + ' (19,15)=' + Px(19, 15) + ' (20,15)=' + Px(20, 15) + ' (15,9)=' + Px(15, 9) + ' (15,10)=' + Px(15, 10) + ' (15,20)=' + Px(15, 20);
      Wipe(clWhite);
      BitBlt(H, 10, 10, 10, 10, S2.Canvas.Handle, 0, 0, SRCINVERT);
      s := s + ' ; SRCINVERT white on white: (9,15)=' + Px(9, 15) + ' (10,15)=' + Px(10, 15) + ' (19,15)=' + Px(19, 15) + ' (20,15)=' + Px(20, 15);
      Wipe(clWhite);
      BitBlt(H, 10, 10, 10, 10, S2.Canvas.Handle, 0, 0, DSTINVERT);
      s := s + ' ; DSTINVERT: (9,15)=' + Px(9, 15) + ' (10,15)=' + Px(10, 15) + ' (19,15)=' + Px(19, 15) + ' (20,15)=' + Px(20, 15);
      S2.Free;
      L('P12F R9 ' + s);
    except
      on E: Exception do L('P12F R EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;
    try
      S2 := TBitmap.Create; S2.SetSize(20, 20); S2.Canvas.Brush.Color := clWhite; S2.Canvas.FillRect(0, 0, 20, 20);
      S3 := TBitmap.Create; S3.SetSize(20, 20); S3.Canvas.Brush.Color := clWhite; S3.Canvas.FillRect(0, 0, 20, 20);
      RHb := S2.Handle; RHb2 := S3.Handle;
      ROld := SelectObject(RDC, RHb);
      SetMapMode(RDC, MM_ANISOTROPIC); SetWindowExtEx(RDC, 10, 10, nil); SetViewportExtEx(RDC, 20, 20, nil);
      SelectObject(RDC, RHb2);
      rc := Rect(2, 2, 6, 6); FillRect(RDC, rc, br1);
      s := Format('GetMapMode=%d red pixels at (3,3)=%s (5,5)=%s (10,10)=%s (12,12)=%s', [GetMapMode(RDC), IntToHex(WidgetSet.DCGetPixel(RDC, 3, 3), 6), IntToHex(WidgetSet.DCGetPixel(RDC, 5, 5), 6), IntToHex(WidgetSet.DCGetPixel(RDC, 10, 10), 6), IntToHex(WidgetSet.DCGetPixel(RDC, 12, 12), 6)]);
      SetMapMode(RDC, MM_TEXT);
      s := s + Format(' ; in MM_TEXT (3,3)=%s (5,5)=%s (10,10)=%s (12,12)=%s', [IntToHex(WidgetSet.DCGetPixel(RDC, 3, 3), 6), IntToHex(WidgetSet.DCGetPixel(RDC, 5, 5), 6), IntToHex(WidgetSet.DCGetPixel(RDC, 10, 10), 6), IntToHex(WidgetSet.DCGetPixel(RDC, 12, 12), 6)]);
      SelectObject(RDC, ROld);
      L('P12F R12/13 2x scale set, then another bitmap selected, FillRect(2,2,6,6): ' + s);
      S2.Free; S3.Free;
    except
      on E: Exception do L('P12F R EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;
    try
      SetMapMode(H, MM_ISOTROPIC); SetWindowExtEx(H, 10, 10, nil); SetViewportExtEx(H, 20, 30, nil);
      RSz.cx := -1; RSz.cy := -1; GetViewportExtEx(H, @RSz);
      SetMapMode(H, MM_TEXT);
      L(Format('P12F R14 MM_ISOTROPIC window 10x10 viewport 20x30: GetViewportExtEx=%d,%d', [RSz.cx, RSz.cy]));
    except
      on E: Exception do L('P12F R EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;
    try
      Wipe(clFuchsia);
      rc := Rect(1, 1, 4, 2); DrawEdge(H, rc, BDR_RAISEDOUTER, BF_TOP or BF_RIGHT);
      s := Box(clFuchsia);
      Wipe(clFuchsia);
      rc := Rect(1, 1, 2, 6); DrawEdge(H, rc, BDR_RAISEDOUTER, BF_LEFT or BF_BOTTOM);
      L('P12F R16 DrawEdge BF_TOP|BF_RIGHT on (1,1,4,2): ' + s + ' ; BF_LEFT|BF_BOTTOM on (1,1,2,6): ' + Box(clFuchsia));
      DeleteDC(RDC);
      DeleteObject(br1);
    except
      on E: Exception do L('P12F R EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;

    try
      Wipe(clWhite);
      FillChar(GV, SizeOf(GV), 0);
      GV[0].x := 30; GV[0].y := 5; GV[0].Red := $FF00; GV[0].Alpha := $FF00;
      GV[1].x := 5; GV[1].y := 30; GV[1].Blue := $FF00; GV[1].Alpha := $FF00;
      GRc.UpperLeft := 0; GRc.LowerRight := 1;
      s := 'ok=' + BoolToStr(GradientFill(H, @GV[0], 2, @GRc, 1, GRADIENT_FILL_RECT_H), True) + ' (6,15)=' + Px(6, 15) + ' (28,15)=' + Px(28, 15);
      Wipe(clWhite);
      GV[0].x := 5; GV[0].y := 30; GV[1].x := 30; GV[1].y := 5;
      s := s + ' ; first vertex bottom left, vertical: ok=' + BoolToStr(GradientFill(H, @GV[0], 2, @GRc, 1, GRADIENT_FILL_RECT_V), True) + ' (15,6)=' + Px(15, 6) + ' (15,28)=' + Px(15, 28);
      L('P12F R7 rect gradient, first vertex (red) top right, second (blue) bottom left, horizontal: ' + s);
    except
      on E: Exception do L('P12F R EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;
    try
      Wipe(clBlack);
      FillChar(GV, SizeOf(GV), 0);
      GV[0].x := 5; GV[0].y := 5; GV[1].x := 30; GV[1].y := 5; GV[2].x := 30; GV[2].y := 30; GV[3].x := 5; GV[3].y := 30;
      for i := 0 to 3 do begin GV[i].Red := $FF00; GV[i].Green := $FF00; GV[i].Blue := $FF00; GV[i].Alpha := $FF00; end;
      GT[0].Vertex1 := 0; GT[0].Vertex2 := 1; GT[0].Vertex3 := 2;
      GT[1].Vertex1 := 0; GT[1].Vertex2 := 2; GT[1].Vertex3 := 3;
      s := 'ok=' + BoolToStr(GradientFill(H, @GV[0], 4, @GT[0], 2, GRADIENT_FILL_TRIANGLE), True);
      L('P12F R8 two white triangles sharing a diagonal on black: ' + s + ' colours inside (8,8)-(27,27): ' + Hist(8, 8, 27, 27));
    except
      on E: Exception do L('P12F R EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;
    try
      Wipe(clFuchsia);
      rc := Rect(3, 3, 4, 4); DrawEdge(H, rc, BDR_RAISEDOUTER, BF_TOP);
      s := '1x1 BF_TOP: ' + Box(clFuchsia);
      Wipe(clFuchsia);
      rc := Rect(3, 3, 4, 4); DrawEdge(H, rc, EDGE_RAISED, BF_RECT or BF_MIDDLE);
      s := s + ' ; 1x1 EDGE_RAISED BF_RECT|BF_MIDDLE: ' + Box(clFuchsia);
      Wipe(clFuchsia);
      rc := Rect(3, 3, 6, 6); DrawEdge(H, rc, EDGE_RAISED, BF_RECT or BF_MIDDLE);
      s := s + ' ; 3x3: ' + Box(clFuchsia);
      Wipe(clFuchsia);
      rc := Rect(3, 3, 9, 4); DrawEdge(H, rc, BDR_RAISEDOUTER, BF_BOTTOM);
      L('P12F R9b DrawEdge ' + s + ' ; 6x1 BF_BOTTOM: ' + Box(clFuchsia));
    except
      on E: Exception do L('P12F R EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;
    try
      Wipe(clBlack);
      B.Canvas.CopyMode := cmMergePaint;
      B.Canvas.CopyRect(Rect(10, 10, 20, 20), B.Canvas, Rect(10, 10, 20, 20));
      s := 'cmMergePaint on itself (black): (15,15)=' + Px(15, 15) + ' (5,5)=' + Px(5, 5);
      Wipe(clWhite);
      B.Canvas.CopyMode := cmSrcErase;
      B.Canvas.CopyRect(Rect(10, 10, 20, 20), B.Canvas, Rect(10, 10, 20, 20));
      s := s + ' ; cmSrcErase on itself (white): (15,15)=' + Px(15, 15);
      B.Canvas.CopyMode := cmSrcCopy;
      L('P12F R10 CopyRect ' + s);
    except
      on E: Exception do L('P12F R EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;
    try
      S2 := TBitmap.Create; S2.SetSize(40, 40); S2.Canvas.Brush.Color := clWhite; S2.Canvas.FillRect(0, 0, 40, 40);
      S3 := TBitmap.Create; S3.SetSize(40, 40); S3.Canvas.Brush.Color := clWhite; S3.Canvas.FillRect(0, 0, 40, 40);
      RHb := S2.Handle; RHb2 := S3.Handle;
      RDC := CreateCompatibleDC(0);
      ROld := SelectObject(RDC, RHb);
      br1 := CreateSolidBrush(clRed);
      SetMapMode(RDC, MM_ISOTROPIC); SetWindowExtEx(RDC, 3, 2, nil); SetViewportExtEx(RDC, 2, 10, nil);
      rc := Rect(3, 3, 30, 30); FillRect(RDC, rc, br1);
      s := Format('first bitmap red at (2,2)=%s (19,19)=%s (20,20)=%s (14,14)=%s (15,15)=%s', [IntToHex(WidgetSet.DCGetPixel(RDC, 2, 2), 6), IntToHex(WidgetSet.DCGetPixel(RDC, 19, 19), 6), IntToHex(WidgetSet.DCGetPixel(RDC, 20, 20), 6), IntToHex(WidgetSet.DCGetPixel(RDC, 14, 14), 6), IntToHex(WidgetSet.DCGetPixel(RDC, 15, 15), 6)]);
      SelectObject(RDC, RHb2);
      FillRect(RDC, rc, br1);
      s := s + Format(' ; second bitmap (2,2)=%s (19,19)=%s (20,20)=%s (14,14)=%s (15,15)=%s', [IntToHex(WidgetSet.DCGetPixel(RDC, 2, 2), 6), IntToHex(WidgetSet.DCGetPixel(RDC, 19, 19), 6), IntToHex(WidgetSet.DCGetPixel(RDC, 20, 20), 6), IntToHex(WidgetSet.DCGetPixel(RDC, 14, 14), 6), IntToHex(WidgetSet.DCGetPixel(RDC, 15, 15), 6)]);
      RSz.cx := -1; RSz.cy := -1; GetViewportExtEx(RDC, @RSz);
      SetMapMode(RDC, MM_TEXT);
      SelectObject(RDC, ROld); DeleteDC(RDC); DeleteObject(br1);
      S2.Free; S3.Free;
      L(Format('P12F R5b MM_ISOTROPIC window 3x2 viewport 2x10, FillRect(3,3,30,30): %s GetViewportExtEx=%d,%d', [s, RSz.cx, RSz.cy]));
    except
      on E: Exception do L('P12F R EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;

    { ---- A-GDI-31 ---- }
    L('--- 31 GetDeviceCaps');
    try
      WDC := GetDC(0);
      L(Format('P12F 31 screen DC: LOGPIXELSX=%d LOGPIXELSY=%d HORZRES=%d VERTRES=%d HORZSIZE=%d VERTSIZE=%d BITSPIXEL=%d PLANES=%d ; Screen %dx%d ppi=%d',
        [GetDeviceCaps(WDC, LOGPIXELSX), GetDeviceCaps(WDC, LOGPIXELSY), GetDeviceCaps(WDC, HORZRES), GetDeviceCaps(WDC, VERTRES),
         GetDeviceCaps(WDC, HORZSIZE), GetDeviceCaps(WDC, VERTSIZE), GetDeviceCaps(WDC, BITSPIXEL), GetDeviceCaps(WDC, PLANES),
         Screen.Width, Screen.Height, Screen.PixelsPerInch]));
      ReleaseDC(0, WDC);
      Wipe(clWhite);
      L(Format('P12F 31 bitmap DC (40x40): LOGPIXELSX=%d LOGPIXELSY=%d HORZRES=%d VERTRES=%d HORZSIZE=%d VERTSIZE=%d BITSPIXEL=%d PLANES=%d',
        [GetDeviceCaps(H, LOGPIXELSX), GetDeviceCaps(H, LOGPIXELSY), GetDeviceCaps(H, HORZRES), GetDeviceCaps(H, VERTRES),
         GetDeviceCaps(H, HORZSIZE), GetDeviceCaps(H, VERTSIZE), GetDeviceCaps(H, BITSPIXEL), GetDeviceCaps(H, PLANES)]));
      WDC := GetDC(Handle);
      L(Format('P12F 31 form DC: LOGPIXELSX=%d HORZRES=%d VERTRES=%d HORZSIZE=%d VERTSIZE=%d BITSPIXEL=%d ; client %dx%d',
        [GetDeviceCaps(WDC, LOGPIXELSX), GetDeviceCaps(WDC, HORZRES), GetDeviceCaps(WDC, VERTRES),
         GetDeviceCaps(WDC, HORZSIZE), GetDeviceCaps(WDC, VERTSIZE), GetDeviceCaps(WDC, BITSPIXEL), ClientWidth, ClientHeight]));
      ReleaseDC(Handle, WDC);
    except
      on E: Exception do L('P12F 31 EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;

    { ---- A-GDI-33 / I-19 ---- }
    L('--- 33 bitmaps that are not 32 bit: description, bytes, round trip (colour ' + CS(CP) + ')');
    for k := 0 to 4 do
    try
      S2 := TBitmap.Create; S2.PixelFormat := PFS[k]; S2.SetSize(4, 4);
      S2.Canvas.Brush.Color := CP; S2.Canvas.FillRect(0, 0, 4, 4);
      s := GetEnumName(TypeInfo(TPixelFormat), Ord(PFS[k]));
      L(Format('P12F 33 %-7s canvas pixel=%s format after=%s', [s, CS(S2.Canvas.Pixels[1, 1]), GetEnumName(TypeInfo(TPixelFormat), Ord(S2.PixelFormat))]));
      Raw := S2.RawImage;
      L(Format('P12F 33 %-7s TBitmap.RawImage: %s datasize=%d first=%s', [s, Desc(Raw.Description), Raw.DataSize, Hex(Raw.Data, 8)]));
      if RawImage_FromBitmap(Raw, S2.Handle, 0) then
      begin
        L(Format('P12F 33 %-7s RawImage_FromBitmap: %s datasize=%d first=%s', [s, Desc(Raw.Description), Raw.DataSize, Hex(Raw.Data, 8)]));
        Raw.FreeData;
      end
      else
        L(Format('P12F 33 %-7s RawImage_FromBitmap failed', [s]));
      LI := S2.CreateIntfImage;
      FC := LI.Colors[1, 1];
      S3 := TBitmap.Create; S3.LoadFromIntfImage(LI);
      L(Format('P12F 33 %-7s IntfImage colour r=%.2x g=%.2x b=%.2x a=%.2x ; loaded back: pixel=%s format=%s', [s, FC.Red shr 8, FC.Green shr 8, FC.Blue shr 8, FC.Alpha shr 8,
        CS(S3.Canvas.Pixels[1, 1]), GetEnumName(TypeInfo(TPixelFormat), Ord(S3.PixelFormat))]));
      Wipe(clWhite);
      B.Canvas.Draw(5, 5, S2);
      L(Format('P12F 33 %-7s drawn on a 32 bit bitmap: pixel=%s', [s, Px(6, 6)]));
      S3.Free; LI.Free; S2.Free;
    except
      on E: Exception do L('P12F 33 EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;
    try
      S2 := TBitmap.Create; S2.PixelFormat := pf24bit; S2.SetSize(8, 4);
      S2.Canvas.Brush.Color := clWhite; S2.Canvas.FillRect(0, 0, 8, 4);
      S2.Canvas.Brush.Color := CP; S2.Canvas.FillRect(4, 0, 8, 4);
      S2.TransparentColor := clWhite; S2.Transparent := True; S2.Masked := True;
      L('P12F 33 masked 8x4 (left half transparent): MaskHandleAllocated=' + BoolToStr(S2.MaskHandleAllocated, True) + ' MaskHandle<>0=' + BoolToStr(S2.MaskHandle <> 0, True));
      if RawImage_FromBitmap(Raw, S2.Handle, S2.MaskHandle) then
      begin
        L(Format('P12F 33 masked RawImage_FromBitmap: %s datasize=%d first=%s masksize=%d mask=%s', [Desc(Raw.Description), Raw.DataSize, Hex(Raw.Data, 8), Raw.MaskSize, Hex(Raw.Mask, 8)]));
        Raw.FreeData;
      end
      else
        L('P12F 33 masked RawImage_FromBitmap failed');
      Wipe(clLime);
      B.Canvas.Draw(5, 5, S2);
      L('P12F 33 masked drawn on lime: transparent half (6,6)=' + Px(6, 6) + ' opaque half (11,6)=' + Px(11, 6));
      S2.Free;
    except
      on E: Exception do L('P12F 33 EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;

    L('--- 33b where the swapped colours go (canvas-drawn bitmap, colour ' + CS(CP) + ' = r F0 g 60 b 30)');
    try
      S2 := TBitmap.Create; S2.PixelFormat := pf32bit; S2.SetSize(4, 4);
      S2.Canvas.Brush.Color := CP; S2.Canvas.FillRect(0, 0, 4, 4);
      S2.SaveToFile(GetEnvironmentVariable('TMPDIR') + '/p12f_a.bmp');
      LI := TLazIntfImage.Create(0, 0, [riqfRGB, riqfAlpha]);
      LI.LoadFromFile(GetEnvironmentVariable('TMPDIR') + '/p12f_a.bmp');
      FC := LI.Colors[1, 1];
      L(Format('P12F 33b SaveToFile(bmp), read back without the widgetset: r=%.2x g=%.2x b=%.2x', [FC.Red shr 8, FC.Green shr 8, FC.Blue shr 8]));
      LI.Free;
      S3 := TBitmap.Create; S3.Assign(S2);
      Wipe(clWhite); B.Canvas.Draw(5, 5, S3);
      L('P12F 33b Assign to another bitmap, drawn: pixel=' + Px(6, 6));
      S3.Free;
      with TImageList.Create(nil) do
      try
        Width := 4; Height := 4;
        Add(S2, nil);
        Wipe(clWhite);
        Draw(B.Canvas, 5, 5, 0);
        L('P12F 33b ImageList.Add(bitmap), ImageList.Draw: pixel=' + Px(6, 6));
      finally
        Free;
      end;
      with TPortableNetworkGraphic.Create do
      try
        Assign(S2);
        SaveToFile(GetEnvironmentVariable('TMPDIR') + '/p12f_a.png');
      finally
        Free;
      end;
      LI := TLazIntfImage.Create(0, 0, [riqfRGB, riqfAlpha]);
      LI.LoadFromFile(GetEnvironmentVariable('TMPDIR') + '/p12f_a.png');
      FC := LI.Colors[1, 1];
      L(Format('P12F 33b Assign to a PNG and SaveToFile, read back: r=%.2x g=%.2x b=%.2x a=%.2x', [FC.Red shr 8, FC.Green shr 8, FC.Blue shr 8, FC.Alpha shr 8]));
      { a file image that was never drawn on, then drawn on }
      FC.Red := $F0F0; FC.Green := $6060; FC.Blue := $3030; FC.Alpha := $FFFF;
      for i := 0 to 3 do for k := 0 to 3 do LI.Colors[i, k] := FC;
      FC.Alpha := $8080; LI.Colors[2, 2] := FC;
      LI.SaveToFile(GetEnvironmentVariable('TMPDIR') + '/p12f_b.png');
      LI.Free;
      S3 := TBitmap.Create;
      with TPicture.Create do
      try
        LoadFromFile(GetEnvironmentVariable('TMPDIR') + '/p12f_b.png');
        Wipe(clWhite); B.Canvas.Draw(5, 5, Graphic);
        s := 'drawn: opaque=' + Px(6, 6) + ' half transparent on white=' + Px(7, 7);
        LI := Bitmap.CreateIntfImage; FC := LI.Colors[1, 1];
        s := s + Format(' ; IntfImage before any drawing r=%.2x g=%.2x b=%.2x', [FC.Red shr 8, FC.Green shr 8, FC.Blue shr 8]);
        LI.Free;
        S3.Assign(Graphic);
      finally
        Free;
      end;
      S3.Canvas.Pixels[0, 0] := clBlack;
      LI := S3.CreateIntfImage; FC := LI.Colors[1, 1];
      s := s + Format(' ; after Canvas.Pixels[0,0]:=black: IntfImage (1,1) r=%.2x g=%.2x b=%.2x a=%.2x', [FC.Red shr 8, FC.Green shr 8, FC.Blue shr 8, FC.Alpha shr 8]);
      FC := LI.Colors[2, 2];
      s := s + Format(' (2,2) r=%.2x g=%.2x b=%.2x a=%.2x', [FC.Red shr 8, FC.Green shr 8, FC.Blue shr 8, FC.Alpha shr 8]);
      LI.Free;
      L('P12F 33b PNG file (2,2 has alpha 80): ' + s);
      S3.Free; S2.Free;
    except
      on E: Exception do L('P12F 33b EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;

    { ---- A-GDI-34 ---- }
    L('--- 34 Frame3d and DrawFocusRect on a bitmap DC');
    try
      Wipe(clFuchsia);
      rc := Rect(5, 5, 35, 35); ok := Frame3d(H, rc, 2, bvNone);
      L(Format('P12F 34 Frame3d width 2 bvNone: ok=%s rect after=%s changed %s', [BoolToStr(ok, True), RS(rc), Box(clFuchsia)]));
      Wipe(clFuchsia);
      rc := Rect(5, 5, 35, 35); ok := Frame3d(H, rc, 2, bvLowered);
      L(Format('P12F 34 Frame3d width 2 bvLowered: ok=%s rect after=%s changed %s (5,5)=%s (34,34)=%s', [BoolToStr(ok, True), RS(rc), Box(clFuchsia), Px(5, 5), Px(34, 34)]));
      Wipe(clFuchsia);
      rc := Rect(5, 5, 35, 35); ok := Frame3d(H, rc, 2, bvSpace);
      L(Format('P12F 34 Frame3d width 2 bvSpace: ok=%s rect after=%s changed %s', [BoolToStr(ok, True), RS(rc), Box(clFuchsia)]));
      Wipe(clWhite);
      ok := DrawFocusRect(H, Rect(5, 5, 35, 35));
      L(Format('P12F 34 DrawFocusRect 5,5..35,35 on white: ok=%s changed %s colours on the top edge: %s', [BoolToStr(ok, True), Box(clWhite), Hist(5, 5, 34, 5)]));
    except
      on E: Exception do L('P12F 34 EXCEPTION ' + E.ClassName + ' ' + E.Message);
    end;
  finally
    B.Free;
  end;
end;

procedure TMain.ProbeP12e;
var
  bg, cp, pa, pb, pe, ds, dp, px: TPanel;
  xe: TEdit;
  f2, f3: TForm;
  P, P1, P2, P3: TPoint;
  i, bad, k: Integer;
  hDef, hHand, hText, hWait, hPlain, s, Dir, wid, first: string;
  pg: TPanel;

  function Sh(const Cmd: string): string;
  begin
    Result := '';
    RunCommand('bash', ['-c', Cmd], Result);
    Result := Trim(Result);
  end;

  function Cur: string;
  begin
    Result := Sh(Dir + 'curs');
  end;

  { WxH+X+Y of every viewable child of the root window }
  function WinsG: string;
  begin
    Result := Sh('for w in $(xwininfo -root -children | grep -o "^ *0x[0-9a-f]*"); do xwininfo -id $w | ' +
      'awk ''/Absolute upper-left X/{x=$4}/Absolute upper-left Y/{y=$4}/Width:/{w=$2}/Height:/{h=$2}/IsViewable/{v=1}END{if(v)printf "%sx%s+%s+%s ",w,h,x,y}''; done');
  end;

  procedure MoveTo(C: TControl; X, Y: Integer);
  var
    Q: TPoint;
  begin
    Q := C.ClientToScreen(Point(X, Y));
    Xdo(['mousemove', IntToStr(Q.X), IntToStr(Q.Y)]); Settle(250);
  end;

  procedure DragTo(A, B: TPoint; Hold: Boolean);
  var
    n: Integer;
  begin
    Xdo(['mousemove', IntToStr(A.X), IntToStr(A.Y)]); Settle(200);
    Xdo(['mousedown', '1']); Settle(200);
    for n := 1 to 10 do
    begin
      Xdo(['mousemove', IntToStr(A.X + (B.X - A.X) * n div 10), IntToStr(A.Y + (B.Y - A.Y) * n div 10)]);
      Settle(80);
    end;
    Xdo(['mousemove', IntToStr(B.X + 1), IntToStr(B.Y + 1)]); Settle(400);
    if not Hold then
    begin
      Xdo(['mouseup', '1']); Settle(700);
    end;
  end;

  function Who(Pt: TPoint): string;
  var
    H: HWND;
    C: TWinControl;
  begin
    H := WindowFromPoint(Pt);
    if H = 0 then Exit('0');
    C := FindControl(H);
    if C = nil then Exit('handle-without-control');
    Result := C.Name;
    if (GetParentForm(C) <> nil) and (GetParentForm(C) <> C) then
      Result := Result + '@' + GetParentForm(C).Name;
  end;

  function CapName: string;
  begin
    if GetCaptureControl = nil then Result := 'nil' else Result := GetCaptureControl.Name;
    Result := Result + ' GetCapture<>0=' + BoolToStr(GetCapture <> 0, True);
  end;

  function MkPanel(const Nm: string; X, Y, W, H: Integer): TPanel;
  begin
    Result := TPanel.Create(Self);
    Result.Name := Nm; Result.Caption := Nm; Result.Parent := bg;
    Result.SetBounds(X, Y, W, H);
  end;

  procedure Stack(F: TForm);
  begin
    F.BringToFront; Settle(600);
    P12dEv := '';
    Xdo(['mousemove', '1100', '850']); Settle(250);
    first := Who(P);
    Xdo(['mousemove', IntToStr(P.X), IntToStr(P.Y)]); Settle(250);
    s := Who(P);
    Xdo(['click', '1']); Settle(400);
    L('P12E A ' + F.Name + ' brought to front: WindowFromPoint with the pointer there=' + s + ' with the pointer elsewhere=' + first + ' the click went to [' + Trim(P12dEv) + ']');
  end;

begin
  Dir := ExtractFilePath(ParamStr(0));
  SetBounds(20, 20, 620, 480);
  bg := TPanel.Create(Self);
  bg.Name := 'bg'; bg.Caption := ''; bg.BevelOuter := bvNone; bg.Parent := Self;
  bg.SetBounds(0, 0, ClientWidth, 400); bg.BringToFront;
  bg.OnMouseDown := @P12eDown;
  Settle(600);

  L('--- A WindowFromPoint and stacking order (C-DD-05, A-WIN-06)');
  f2 := TForm.CreateNew(Application); f2.Name := 'F2'; f2.Caption := 'F2'; f2.SetBounds(650, 450, 300, 200);
  f2.OnMouseDown := @P12eDown; f2.Show;
  f3 := TForm.CreateNew(Application); f3.Name := 'F3'; f3.Caption := 'F3'; f3.SetBounds(750, 500, 300, 200);
  f3.OnMouseDown := @P12eDown; f3.Show;
  Settle(800);
  P := Point(800, 560);
  P1 := f2.ClientToScreen(Point(0, 0)); P2 := f3.ClientToScreen(Point(0, 0));
  L(Format('P12E A F2 client origin=%d,%d F3 client origin=%d,%d point=%d,%d', [P1.X, P1.Y, P2.X, P2.Y, P.X, P.Y]));
  Stack(f2); Stack(f3); Stack(f2); Stack(f3);
  L('P12E A point on the main form: WindowFromPoint=' + Who(bg.ClientToScreen(Point(400, 300))));
  f3.Hide; Settle(500);
  L('P12E A F3 hidden: WindowFromPoint=' + Who(P));
  f2.Free; f3.Free; Settle(500);

  L('--- B the global cursor over children with their own cursor (C-DD-04, A-WIN-15)');
  cp := MkPanel('cp', 10, 10, 150, 60); cp.Cursor := crHandPoint;
  xe := TEdit.Create(Self); xe.Name := 'xe'; xe.Parent := bg; xe.SetBounds(10, 80, 150, 28); xe.Text := '';
  Settle(500);
  MoveTo(bg, 400, 300); hDef := Cur;
  MoveTo(cp, 20, 20); hHand := Cur;
  MoveTo(xe, 20, 10); hText := Cur;
  MoveTo(Self, 300, 440); hPlain := Cur;
  L(Format('P12E B fingerprints: panel bg=%s hand panel=%s edit=%s plain form=%s', [hDef, hHand, hText, hPlain]));
  L('P12E B WindowFromPoint: over bg=' + Who(bg.ClientToScreen(Point(400, 300))) + ' over cp=' + Who(cp.ClientToScreen(Point(20, 20))) +
    ' over xe=' + Who(xe.ClientToScreen(Point(20, 10))) + ' over the plain form=' + Who(ClientToScreen(Point(300, 440))));
  MoveTo(cp, 20, 20);
  Screen.Cursor := crCross; Settle(400);
  s := Cur;
  MoveTo(Self, 300, 440); hWait := Cur;
  L('P12E B Screen.Cursor := crCross: over the plain form the cursor changed=' + BoolToStr(hWait <> hPlain, True) +
    ' ; over the hand panel without moving = cross: ' + BoolToStr(s = hWait, True) + ' (still hand: ' + BoolToStr(s = hHand, True) + ')');
  MoveTo(bg, 400, 300); s := Cur;
  L('P12E B   over the panel bg = cross: ' + BoolToStr(s = hWait, True) + ' (default: ' + BoolToStr(s = hDef, True) + ')');
  MoveTo(cp, 25, 25); s := Cur;
  L('P12E B   after moving onto the hand panel = cross: ' + BoolToStr(s = hWait, True) + ' (hand: ' + BoolToStr(s = hHand, True) + ')');
  MoveTo(xe, 25, 10); s := Cur;
  L('P12E B   over the edit = cross: ' + BoolToStr(s = hWait, True) + ' (text cursor: ' + BoolToStr(s = hText, True) + ')');
  Screen.Cursor := crDefault; Settle(400);
  s := Cur;
  L('P12E B Screen.Cursor := crDefault: over the edit = text cursor: ' + BoolToStr(s = hText, True));
  MoveTo(cp, 20, 20); s := Cur;
  L('P12E B   over the hand panel = hand: ' + BoolToStr(s = hHand, True));
  MoveTo(bg, 400, 300); s := Cur;
  L('P12E B   over the panel bg = default: ' + BoolToStr(s = hDef, True));

  L('--- C docking preview (C-DD-06)');
  ds := MkPanel('ds', 300, 10, 250, 150); ds.DockSite := True;
  dp := MkPanel('dp', 10, 160, 120, 50); dp.DragKind := dkDock; dp.DragMode := dmAutomatic;
  Settle(500);
  P1 := dp.ClientToScreen(Point(20, 20)); P2 := ds.ClientToScreen(Point(100, 70)); P3 := bg.ClientToScreen(Point(400, 330));
  P := ds.ClientToScreen(Point(0, 0));
  L(Format('P12E C before: windows=[%s] site on screen=%dx%d+%d+%d', [WinsG, ds.Width, ds.Height, P.X, P.Y]));
  DragTo(P1, P2, True);
  L('P12E C holding over the dock site: windows=[' + WinsG + '] cursor differs from default=' + BoolToStr(Cur <> hDef, True));
  Xdo(['mousemove', IntToStr(P3.X), IntToStr(P3.Y)]); Settle(500);
  L(Format('P12E C holding over the plain form at %d,%d: windows=[%s]', [P3.X, P3.Y, WinsG]));
  P := xe.ClientToScreen(Point(30, 10));
  Xdo(['mousemove', IntToStr(P.X), IntToStr(P.Y)]); Settle(500);
  s := Cur;
  L('P12E C holding over the edit: cursor = text cursor: ' + BoolToStr(s = hText, True) + ' = default: ' + BoolToStr(s = hDef, True));
  Xdo(['mousemove', IntToStr(P2.X), IntToStr(P2.Y)]); Settle(500);
  Xdo(['mouseup', '1']); Settle(800);
  if dp.Parent <> nil then s := dp.Parent.Name else s := 'nil';
  L('P12E C after the drop on the site: dp.Parent=' + s + ' windows=[' + WinsG + ']');

  L('--- D mouse capture (E-IN-11)');
  pa := MkPanel('pa', 10, 230, 120, 50); pb := MkPanel('pb', 150, 230, 120, 50);
  pa.OnMouseDown := @P12eDown; pa.OnMouseMove := @P12eMove;
  pb.OnMouseDown := @P12eDown; pb.OnMouseMove := @P12eMove;
  Settle(400);
  MoveTo(bg, 400, 300);
  SetCaptureControl(pa); Settle(200); P12dEv := '';
  MoveTo(pb, 20, 20);
  L('P12E D pa captured, pointer moved onto pb: events=[' + Trim(P12dEv) + '] capture=' + CapName);
  P12dEv := '';
  Xdo(['click', '1']); Settle(400);
  L('P12E D   click on pb: events=[' + Trim(P12dEv) + '] capture=' + CapName);
  SetCaptureControl(nil); Settle(200);
  MoveTo(bg, 400, 300);
  SetCaptureControl(pa); Settle(200);
  pa.Visible := False; Settle(400);
  L('P12E D captured pa hidden: capture=' + CapName);
  P12dEv := '';
  MoveTo(pb, 22, 22); Xdo(['click', '1']); Settle(400);
  L('P12E D   then click on pb: events=[' + Trim(P12dEv) + '] capture=' + CapName);
  SetCaptureControl(nil); pa.Visible := True; Settle(300);
  px := MkPanel('px', 290, 300, 60, 30); Settle(300);
  MoveTo(bg, 400, 300);
  SetCaptureControl(px); Settle(200);
  px.Free; Settle(400);
  L('P12E D captured px freed: capture=' + CapName);
  P12dEv := '';
  MoveTo(pb, 24, 24); Xdo(['click', '1']); Settle(400);
  L('P12E D   then click on pb: events=[' + Trim(P12dEv) + '] capture=' + CapName);
  SetCaptureControl(nil);

  L('--- E order of press and move (E-IN-16)');
  pe := MkPanel('pe', 300, 230, 200, 60);
  pe.OnMouseDown := @P12eDown; pe.OnMouseMove := @P12eMove;
  Settle(400);
  bad := 0; k := 0; first := '';
  for i := 1 to 20 do
  begin
    MoveTo(pe, 20 + i, 20);
    P12dEv := '';
    Xdo(['mousedown', '1', 'mousemove_relative', '--', '5', '0', 'mouseup', '1']); Settle(250);
    if i = 1 then first := Trim(P12dEv);
    if Pos('Down:', P12dEv) > 0 then Inc(k);
    if (Pos('MoveL:', P12dEv) > 0) and (Pos('MoveL:', P12dEv) < Pos('Down:', P12dEv)) then
    begin
      Inc(bad);
      first := first + ' | wrong: ' + Trim(P12dEv);
    end;
  end;
  L(Format('P12E E 20 press+move+release in one go: with a press=%d, move-with-button before the press=%d, first=[%s]', [k, bad, first]));

  L('--- F file drop onto the form and onto an edit (C-DD-02)');
  AllowDropFiles := True; OnDropFiles := @P12eDrop;
  Settle(300);
  for i := 0 to 1 do
  begin
    if i = 0 then s := '' else s := 'both';
    wid := Sh('(' + Dir + 'dndsrc ' + s + ' >/dev/null 2>&1 &) ; sleep 1.5; xdotool search --name "^dndsrc$" | tail -1');
    if wid <> '' then Sh('xdotool windowmove ' + wid + ' 800 100');
    Settle(600);
    if s = '' then s := 'files only' else s := 'files and text';
    P1 := Point(900, 150);
    xe.Text := ''; P12dEv := '';
    DragTo(P1, bg.ClientToScreen(Point(400, 330)), False);
    L('P12E F source offers ' + s + ' (window ' + wid + '), dropped on the plain form: events=[' + Trim(P12dEv) + ']');
    P12dEv := '';
    DragTo(P1, xe.ClientToScreen(Point(40, 12)), False);
    L('P12E F   dropped on the edit: events=[' + Trim(P12dEv) + '] edit text=[' + xe.Text + ']');
    Sh('pkill -x dndsrc'); Settle(400);
  end;

  L('--- G a modal form opened from a mouse handler');
  pg := MkPanel('pg', 300, 300, 120, 40); pg.OnMouseUp := @P12eOpenModal;
  Settle(400);
  P12dEv := '';
  Sh('(sleep 1.5; xdotool mousemove 740 490; sleep 0.3; xdotool click 1; sleep 0.6; xdotool mousemove 880 490; sleep 0.3; xdotool click 1) >/dev/null 2>&1 &');
  ClickAt(pg, 20, 20, '1', 1);
  Settle(600);
  L('P12E G click on pg opens a modal form, then clicks on its panels pm and pc: events=[' + Trim(P12dEv) + ']');

  L('--- H a second click that is already waiting when the first one opens a modal form');
  P12dEv := '';
  P := pg.ClientToScreen(Point(20, 20)); P1 := pb.ClientToScreen(Point(30, 20));
  Sh('(sleep 2.5; xdotool mousemove 880 490; sleep 0.3; xdotool click 1) >/dev/null 2>&1 &');
  Xdo(['mousemove', IntToStr(P.X), IntToStr(P.Y)]); Settle(300);
  Xdo(['click', '1', 'mousemove', IntToStr(P1.X), IntToStr(P1.Y), 'click', '1']);
  Settle(600);
  L('P12E H click on pg (opens the modal form) and at once a click on pb of the form behind: events=[' + Trim(P12dEv) + ']');
end;

procedure TMain.P12dPopup(Sender: TObject);
begin
  P12dEv := P12dEv + 'OnPopup ';
end;

procedure TMain.P12dCtx(Sender: TObject; MousePos: TPoint; var Handled: Boolean);
begin
  P12dEv := P12dEv + 'OnContextPopup ';
  Handled := True;
end;

procedure TMain.P12dCtxSee(Sender: TObject; MousePos: TPoint; var Handled: Boolean);
begin
  P12dEv := P12dEv + Format('OnContextPopup(%d,%d) ', [MousePos.X, MousePos.Y]);
end;

procedure TMain.P12dMouse(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  P12dEv := P12dEv + Format('Down%d ', [Ord(Button)]);
end;

procedure TMain.P12dMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  P12dEv := P12dEv + Format('Up%d ', [Ord(Button)]);
end;

procedure TMain.P12dItem(Sender: TObject);
begin
  P12dEv := P12dEv + 'ItemClick ';
end;

procedure TMain.ProbeP12d;
var
  de, de2, de3, de4: TP12dEdit;
  dm: TP12dMemo;
  dc: TP12dCombo;
  pm: TPopupMenu;
  mi: TMenuItem;
  ShotNo: Integer = 0;

  function Sh(const Cmd: string): string;
  begin
    Result := '';
    RunCommand('bash', ['-c', Cmd], Result);
    Result := Trim(Result);
  end;

  { the viewable top-level X windows other than the main form }
  function Wins: string;
  begin
    Result := Sh('n=0; g=""; for w in $(xwininfo -root -children | grep -o "^ *0x[0-9a-f]*"); do i=$(xwininfo -id $w); ' +
      'if echo "$i" | grep -q IsViewable; then n=$((n+1)); g="$g $(echo "$i" | grep -o "Width: [0-9]*" | cut -c8-)x$(echo "$i" | grep -o "Height: [0-9]*" | cut -c9-)"; fi; done; echo "$n:$g"');
  end;

  procedure Keep(const Tag: string);
  var
    O: string;
  begin
    if GetEnvironmentVariable('P12DKEEP') = '' then Exit;
    Inc(ShotNo);
    RunCommand('import', ['-window', 'root', ExtractFilePath(ParamStr(0)) + 'out/' + GetEnvironmentVariable('P12DKEEP') + '_' + IntToStr(ShotNo) + '_' + Tag + '.png'], O);
  end;

  procedure Rst;
  begin
    P12dEv := ''; P12dChg := 0; P12dChgText := '';
  end;

  function St(E: TCustomEdit): string;
  begin
    Result := Format('Text=[%s] SelStart=%d SelLength=%d changes=%d seen=%s msgs=[%s] clip=[%s]',
      [StringReplace(E.Text, LineEnding, '|', [rfReplaceAll]), E.SelStart, E.SelLength, P12dChg, P12dChgText, Trim(P12dEv), Clipboard.AsText]);
  end;

  procedure CodeSteps(E: TCustomEdit; const Nm: string);
  begin
    E.Text := 'abcdef'; Settle(200);
    Clipboard.AsText := 'XY'; Settle(200);
    E.SelStart := 2; E.SelLength := 2; Rst;
    E.PasteFromClipboard; Settle(300);
    L('P12D A ' + Nm + ' PasteFromClipboard over "cd": ' + St(E) + ' CanUndo=' + BoolToStr(E.CanUndo, True));
    Rst; E.Undo; Settle(300);
    L('P12D A ' + Nm + ' Undo: ' + St(E));
    E.Text := 'abcdef'; Settle(200);
    E.SelStart := 1; E.SelLength := 3; Rst;
    E.CutToClipboard; Settle(300);
    L('P12D A ' + Nm + ' CutToClipboard "bcd": ' + St(E));
    Rst; E.Undo; Settle(300);
    L('P12D A ' + Nm + ' Undo: ' + St(E));
    E.Text := 'abcdef'; Settle(200);
    E.SelStart := 4; E.SelLength := 2; Rst;
    E.CopyToClipboard; Settle(300);
    L('P12D A ' + Nm + ' CopyToClipboard "ef": ' + St(E));
    E.SelLength := 0; E.SelStart := 3; Clipboard.AsText := 'Q'; Settle(200); Rst;
    E.PasteFromClipboard; Settle(300);
    L('P12D A ' + Nm + ' PasteFromClipboard at 3, nothing selected: ' + St(E));
  end;

  procedure KeySteps(E: TCustomEdit; const Nm: string);
  begin
    E.Text := 'abcdef'; Settle(200);
    ClickAt(E, 60, 12, '1', 1);
    { a selection made backwards: the caret is at its start }
    Xdo(['key', 'End']); Settle(100); Xdo(['key', 'shift+Left', 'shift+Left']); Settle(300);
    Clipboard.AsText := 'XY'; Settle(200); Rst;
    L('P12D B ' + Nm + ' End, Shift+Left x2: ' + St(E));
    E.PasteFromClipboard; Settle(300);
    L('P12D B ' + Nm + ' PasteFromClipboard over the backward selection: ' + St(E));
    E.Text := 'abcdef'; Settle(200);
    Xdo(['key', 'Home']); Settle(100); Xdo(['key', 'shift+Right', 'shift+Right']); Settle(300);
    Clipboard.AsText := 'XY'; Settle(200); Rst;
    L('P12D B ' + Nm + ' Home, Shift+Right x2: ' + St(E));
    E.PasteFromClipboard; Settle(300);
    L('P12D B ' + Nm + ' PasteFromClipboard over the forward selection: ' + St(E));
    E.Text := 'abcdef'; Settle(200);
    Xdo(['key', 'Home']); Settle(100); Xdo(['key', 'shift+Right', 'shift+Right']); Settle(300);
    Clipboard.AsText := 'XY'; Settle(200); Rst;
    Xdo(['key', 'ctrl+v']); Settle(400);
    L('P12D B ' + Nm + ' Ctrl+V over "ab": ' + St(E));
    Rst; Xdo(['key', 'ctrl+z']); Settle(400);
    L('P12D B ' + Nm + ' Ctrl+Z: ' + St(E));
    E.Text := 'abcdef'; Settle(200);
    Xdo(['key', 'Home']); Settle(100); Xdo(['key', 'shift+Right', 'shift+Right']); Settle(300); Rst;
    Xdo(['key', 'ctrl+c']); Settle(400);
    L('P12D B ' + Nm + ' Ctrl+C "ab": ' + St(E));
    Rst; Xdo(['key', 'ctrl+x']); Settle(400);
    L('P12D B ' + Nm + ' Ctrl+X "ab": ' + St(E));
  end;

  { The menus of qt5 and gtk2 run their own loop: everything that has to
    happen while one is open is done by a shell in the background. Btn '' =
    a key instead of the button. }
  procedure Menu(E: TWinControl; const What, Key: string);
  var
    W0, F, Res: string;
    P: TPoint;
    SL: TStringList;
  begin
    W0 := Wins; Rst;
    F := ExtractFilePath(ParamStr(0)) + 'out/p12dwins_' + IntToStr(GetProcessID) + '.txt';
    DeleteFile(F);
    P := E.ClientToScreen(Point(30, 12));
    Inc(ShotNo);
    Sh('( sleep 0.3; ' + IfThen(Key = '', 'xdotool mousemove ' + IntToStr(P.X) + ' ' + IntToStr(P.Y) + '; sleep 0.2; xdotool click 3', 'xdotool key ' + Key) + '; sleep 0.9; ' +
      'n=0; g=""; for w in $(xwininfo -root -children | grep -o "^ *0x[0-9a-f]*"); do i=$(xwininfo -id $w); ' +
      'if echo "$i" | grep -q IsViewable; then n=$((n+1)); g="$g $(echo "$i" | grep -o "Width: [0-9]*" | cut -c8-)x$(echo "$i" | grep -o "Height: [0-9]*" | cut -c9-)"; fi; done; echo "$n:$g" > ' + F + '; ' +
      IfThen(GetEnvironmentVariable('P12DKEEP') <> '', 'import -window root ' + ExtractFilePath(ParamStr(0)) + 'out/' + GetEnvironmentVariable('P12DKEEP') + '_' + IntToStr(ShotNo) + '.png; ', '') +
      'xdotool key Escape; sleep 0.4; xdotool key Escape ) >/dev/null 2>&1 &');
    Settle(3200);
    Res := '?';
    if FileExists(F) then
    begin
      SL := TStringList.Create;
      SL.LoadFromFile(F);
      Res := Trim(SL.Text);
      SL.Free;
      DeleteFile(F);
    end;
    L(Format('P12D D %d %s: events=[%s] windows before=%s open=%s after=%s', [ShotNo, What, Trim(P12dEv), W0, Res, Wins]));
  end;

var
  P1, P2: TPoint;
begin
  SetBounds(40, 40, 700, 400);
  de := TP12dEdit.Create(Self); de.Name := 'de'; de.SetBounds(10, 10, 200, 28); de.OnChange := @P12dChange; de.Parent := Self;
  dm := TP12dMemo.Create(Self); dm.Name := 'dm'; dm.SetBounds(10, 50, 200, 80); dm.OnChange := @P12dChange; dm.Parent := Self;
  dc := TP12dCombo.Create(Self); dc.Name := 'dc'; dc.SetBounds(10, 140, 200, 28); dc.Items.Add('one'); dc.Items.Add('two'); dc.OnChange := @P12dChange; dc.Parent := Self;
  de2 := TP12dEdit.Create(Self); de2.Name := 'de2'; de2.SetBounds(230, 10, 200, 28); de2.Parent := Self;
  de3 := TP12dEdit.Create(Self); de3.Name := 'de3'; de3.SetBounds(230, 50, 200, 28); de3.Parent := Self;
  de4 := TP12dEdit.Create(Self); de4.Name := 'de4'; de4.SetBounds(230, 90, 200, 28); de4.Parent := Self;
  pm := TPopupMenu.Create(Self); pm.OnPopup := @P12dPopup;
  mi := TMenuItem.Create(pm); mi.Caption := 'LCL item one'; mi.OnClick := @P12dItem; pm.Items.Add(mi);
  mi := TMenuItem.Create(pm); mi.Caption := 'LCL item two'; pm.Items.Add(mi);
  ActiveControl := de;
  Settle(800);

  L('--- A0 text written by code: how often OnChange fires and what Text it sees');
  de.Text := 'abcdef'; Settle(200); Rst;
  de.Text := 'xyz'; Settle(200);
  L('P12D A0 edit Text := xyz (was abcdef): changes=' + IntToStr(P12dChg) + ' seen=' + P12dChgText + ' CanUndo=' + BoolToStr(de.CanUndo, True));
  Rst; de.Text := 'xyz'; Settle(200);
  L('P12D A0 edit Text := the same: changes=' + IntToStr(P12dChg) + ' seen=' + P12dChgText);
  Rst; de.SelStart := 1; de.SelLength := 1; de.SelText := 'QQ'; Settle(200);
  L('P12D A0 edit SelText := QQ over y: changes=' + IntToStr(P12dChg) + ' seen=' + P12dChgText + ' ' + St(de));
  Rst; de.Clear; Settle(200);
  L('P12D A0 edit Clear: changes=' + IntToStr(P12dChg) + ' seen=' + P12dChgText);
  Rst; de.Text := 'abc'; Settle(200);
  L('P12D A0 edit Text := abc (was empty): changes=' + IntToStr(P12dChg) + ' seen=' + P12dChgText);
  ClickAt(de, 100, 12, '1', 1); Xdo(['key', 'End']); Settle(100); Rst;
  Xdo(['key', 'x']); Settle(300);
  L('P12D A0 edit typed x: changes=' + IntToStr(P12dChg) + ' seen=' + P12dChgText + ' CanUndo=' + BoolToStr(de.CanUndo, True));
  Rst; Xdo(['key', 'ctrl+z']); Settle(300);
  L('P12D A0 edit Ctrl+Z: ' + St(de));
  Rst; Xdo(['key', 'ctrl+z']); Settle(300);
  L('P12D A0 edit Ctrl+Z again: ' + St(de));
  Rst; Xdo(['key', 'ctrl+z']); Settle(300);
  L('P12D A0 edit Ctrl+Z a third time: ' + St(de));
  dc.Text := 'abcdef'; Settle(200); Rst;
  dc.Text := 'xyz'; Settle(200);
  L('P12D A0 combo Text := xyz (was abcdef): changes=' + IntToStr(P12dChg) + ' seen=' + P12dChgText);
  dm.Text := 'abcdef'; Settle(200); Rst;
  dm.Text := 'xyz'; Settle(200);
  L('P12D A0 memo Text := xyz (was abcdef): changes=' + IntToStr(P12dChg) + ' seen=' + P12dChgText);
  ClickAt(dm, 100, 12, '1', 1); Rst;
  Xdo(['key', 'x']); Settle(300);
  L('P12D A0 memo typed x: changes=' + IntToStr(P12dChg) + ' seen=' + P12dChgText + ' Text=[' + StringReplace(dm.Text, LineEnding, '|', [rfReplaceAll]) + ']');
  Rst; Xdo(['key', 'ctrl+z']); Settle(300); Xdo(['key', 'ctrl+z']); Settle(300);
  L('P12D A0 memo Ctrl+Z twice: Text=[' + StringReplace(dm.Text, LineEnding, '|', [rfReplaceAll]) + ']');

  L('--- A1 edge cases of text written by code');
  de3.OnChange := @P12dChange;
  de3.NumbersOnly := True; de3.Text := '123'; Settle(200);
  de3.SelStart := 1; de3.SelLength := 1; Rst;
  de3.SelText := 'x'; Settle(200);
  L('P12D A1 NumbersOnly 123, SelText := x over 2: ' + St(de3));
  de3.Text := '123'; Settle(200); Rst;
  de3.Text := '4x6'; Settle(200);
  L('P12D A1 NumbersOnly 123, Text := 4x6: ' + St(de3));
  de3.NumbersOnly := False; de3.MaxLength := 3; de3.Text := 'ab'; Settle(200); Rst;
  de3.Text := 'abcd'; Settle(200);
  L('P12D A1 MaxLength 3, Text := abcd: ' + St(de3) + ' CanUndo=' + BoolToStr(de3.CanUndo, True));
  de3.MaxLength := 0; de3.Text := 'abc'; Settle(200);
  de3.SelStart := 1; de3.SelLength := 1; Rst;
  de3.SelText := 'b'; Settle(200);
  L('P12D A1 abc, SelText := b over b: ' + St(de3) + ' CanUndo=' + BoolToStr(de3.CanUndo, True) + ' Modified=' + BoolToStr(de3.Modified, True));
  de3.SelLength := 0; de3.SelStart := 3; Rst;
  de3.SelText := ''; Settle(200);
  L('P12D A1 abc, SelText := empty with nothing selected: ' + St(de3));
  de3.SelStart := 0; de3.SelLength := 3; Rst;
  de3.SelText := ''; Settle(200);
  L('P12D A1 abc, SelText := empty over all: ' + St(de3));
  de3.CharCase := ecUpperCase; de3.Text := 'ab'; Settle(200); de3.SelStart := 1; de3.SelLength := 1; Rst;
  de3.SelText := 'xy'; Settle(200);
  L('P12D A1 ecUpperCase AB, SelText := xy over B: ' + St(de3));
  de3.CharCase := ecNormal; de3.MaxLength := 5; de3.Text := 'abc'; Settle(200); de3.SelStart := 1; Rst;
  de3.SelText := 'WXYZ'; Settle(200);
  L('P12D A1 MaxLength 5 abc, SelText := WXYZ after a: ' + St(de3));
  de3.Undo; Settle(200);
  L('P12D A1 ... then Undo: Text=[' + de3.Text + ']');
  de3.Text := 'abc'; Settle(200); Clipboard.AsText := 'WXYZ'; Settle(200);
  ClickAt(de3, 100, 12, '1', 1); Xdo(['key', 'Home']); Xdo(['key', 'Right']); Xdo(['key', 'ctrl+v']); Settle(300);
  L('P12D A1 MaxLength 5 abc, Ctrl+V of WXYZ after a: Text=[' + de3.Text + ']');
  Xdo(['key', 'ctrl+z']); Settle(300);
  L('P12D A1 ... then Ctrl+Z: Text=[' + de3.Text + ']');
  de3.MaxLength := 0;
  de3.EchoMode := emPassword; de3.Text := 'secret'; Settle(200); Rst;
  de3.Text := 'pw'; Settle(200);
  L('P12D A1 password, Text := pw: changes=' + IntToStr(P12dChg) + ' CanUndo=' + BoolToStr(de3.CanUndo, True));
  ClickAt(de3, 100, 12, '1', 1); Xdo(['key', 'End']); Xdo(['key', 'x']); Settle(200); Xdo(['key', 'ctrl+z']); Settle(300);
  L('P12D A1 password, typed x then Ctrl+Z: Text=[' + de3.Text + ']');
  de3.EchoMode := emNormal; de3.Text := ''; de3.OnChange := nil; Settle(200);

  L('--- A cut / copy / paste / undo from code (C-DD-10)');
  CodeSteps(de, 'edit');
  CodeSteps(dm, 'memo');

  L('--- B selections made with the keyboard, then paste from code and the key bindings (C-DD-10, W-22)');
  KeySteps(de, 'edit');
  KeySteps(dm, 'memo');

  L('--- C an editable combo: Ctrl+A, Ctrl+C, Ctrl+X, Ctrl+V (C-DD-12)');
  dc.Text := 'combo'; Settle(200);
  ClickAt(dc, 40, 12, '1', 1);
  Xdo(['key', 'ctrl+a']); Settle(300); Rst;
  Xdo(['key', 'ctrl+c']); Settle(400);
  L('P12D C Ctrl+C: Text=[' + dc.Text + '] msgs=[' + Trim(P12dEv) + '] clip=[' + Clipboard.AsText + '] changes=' + IntToStr(P12dChg));
  Rst; Xdo(['key', 'ctrl+x']); Settle(400);
  L('P12D C Ctrl+X: Text=[' + dc.Text + '] msgs=[' + Trim(P12dEv) + '] clip=[' + Clipboard.AsText + '] changes=' + IntToStr(P12dChg));
  Rst; Xdo(['key', 'ctrl+v', 'ctrl+v']); Settle(400);
  L('P12D C Ctrl+V x2: Text=[' + dc.Text + '] msgs=[' + Trim(P12dEv) + '] changes=' + IntToStr(P12dChg));

  L('--- D the right button on edit controls (C-DD-11)');
  de.Text := 'abcdef'; dm.Text := 'abcdef'; Settle(200);
  de.OnMouseDown := @P12dMouse; de.OnMouseUp := @P12dMouseUp; dm.OnMouseDown := @P12dMouse; dm.OnMouseUp := @P12dMouseUp;
  ClickAt(de, 30, 12, '1', 1);
  Menu(de, 'edit without PopupMenu', '');
  de.OnContextPopup := @P12dCtxSee;
  Menu(de, 'edit with OnContextPopup that leaves Handled False', '');
  de.OnContextPopup := nil; de.PopupMenu := pm;
  Menu(de, 'edit with PopupMenu', '');
  de.PopupMenu := nil; de.OnContextPopup := @P12dCtx;
  Menu(de, 'edit with OnContextPopup Handled', '');
  de.OnContextPopup := nil;
  Menu(dm, 'memo without PopupMenu', '');
  dm.PopupMenu := pm;
  Menu(dm, 'memo with PopupMenu', '');
  dm.PopupMenu := nil; dm.OnContextPopup := @P12dCtx;
  Menu(dm, 'memo with OnContextPopup Handled', '');
  dm.OnContextPopup := nil;
  Menu(dc, 'combo without PopupMenu', '');
  dc.PopupMenu := pm;
  Menu(dc, 'combo with PopupMenu', '');
  dc.PopupMenu := nil;
  PopupMenu := pm;
  Menu(de, 'edit without PopupMenu on a form that has one', '');
  PopupMenu := nil;
  ClickAt(de, 30, 12, '1', 1);
  Menu(de, 'Shift+F10 in the edit without PopupMenu', 'shift+F10');
  de.PopupMenu := pm;
  Menu(de, 'Shift+F10 in the edit with PopupMenu', 'shift+F10');
  Menu(de, 'Menu key in the edit with PopupMenu', 'Menu');
  de.PopupMenu := nil;
  de.OnMouseDown := nil; de.OnMouseUp := nil; dm.OnMouseDown := nil; dm.OnMouseUp := nil;

  L('--- E dragging selected text from one edit to another (C-DD-13)');
  de2.Text := 'dragme'; de3.Text := ''; de4.Text := 'tail'; Settle(200);
  ClickAt(de2, 100, 12, '1', 1);
  Xdo(['key', 'ctrl+a']); Settle(300);
  L('P12D E before: de2=[' + de2.Text + '] sel=' + IntToStr(de2.SelLength) + ' de3=[' + de3.Text + ']');
  P1 := de2.ClientToScreen(Point(20, 12)); P2 := de3.ClientToScreen(Point(60, 12));
  Xdo(['mousemove', IntToStr(P1.X), IntToStr(P1.Y)]); Settle(200);
  Xdo(['mousedown', '1']); Settle(300);
  Xdo(['mousemove', IntToStr(P1.X + 12), IntToStr(P1.Y + 3)]); Settle(200);
  Xdo(['mousemove', IntToStr(P1.X + 30), IntToStr(P1.Y + 14)]); Settle(200);
  Xdo(['mousemove', IntToStr((P1.X + P2.X) div 2), IntToStr(P2.Y - 6)]); Settle(200);
  Xdo(['mousemove', IntToStr(P2.X - 4), IntToStr(P2.Y)]); Settle(200);
  Xdo(['mousemove', IntToStr(P2.X), IntToStr(P2.Y)]); Settle(400);
  Keep('drag');
  Xdo(['mouseup', '1']); Settle(700);
  L('P12D E after the drag to de3: de2=[' + de2.Text + '] sel=' + IntToStr(de2.SelLength) + ' de3=[' + de3.Text + '] windows=' + Wins);
  Xdo(['key', 'Escape']); Settle(300);
  { the same inside one edit: move "tail" to the front of "tail head" }
  de4.Text := 'tail head'; Settle(200);
  ClickAt(de4, 100, 12, '1', 1);
  Xdo(['key', 'Home']); Settle(100); Xdo(['key', 'shift+Right', 'shift+Right', 'shift+Right', 'shift+Right']); Settle(300);
  P1 := de4.ClientToScreen(Point(14, 12)); P2 := de4.ClientToScreen(Point(150, 12));
  Xdo(['mousemove', IntToStr(P1.X), IntToStr(P1.Y)]); Settle(200);
  Xdo(['mousedown', '1']); Settle(300);
  Xdo(['mousemove', IntToStr(P1.X + 14), IntToStr(P1.Y + 2)]); Settle(200);
  Xdo(['mousemove', IntToStr(P1.X + 60), IntToStr(P1.Y)]); Settle(200);
  Xdo(['mousemove', IntToStr(P2.X), IntToStr(P2.Y)]); Settle(400);
  Xdo(['mouseup', '1']); Settle(700);
  L('P12D E after the drag inside de4: de4=[' + de4.Text + '] sel=' + IntToStr(de4.SelLength) + ' SelStart=' + IntToStr(de4.SelStart));
  L('DONE');
  Application.Terminate;
end;

procedure TMain.P12bClick(Sender: TObject);
var
  It, N: TMenuItem;
begin
  It := TMenuItem(Sender);
  P12bLog := P12bLog + ' ' + It.Name;
  if GetEnvironmentVariable('P12BTRACE') <> '' then L('   click ' + It.Name);
  if (It.Name = 'miFile') and not P12bAdded then
  begin
    P12bAdded := True;
    N := TMenuItem.Create(P12bMenu); N.Name := 'miAdded'; N.Caption := 'Added'; N.OnClick := @P12bClick;
    It.Insert(0, N);
  end;
  if It.Name = 'miEdit' then
    TMenuItem(P12bMenu.FindComponent('miCopy')).Enabled := True;
  if It.Name = 'miTog' then It.Checked := not It.Checked;
  if (It.Name = 'miOpen') and (P12bSwap = 1) then begin P12bSwap := 0; Menu := nil; end;
  if (It.Name = 'miOpen') and (P12bSwap = 2) then begin P12bSwap := 0; Menu := P12bMenu2; end;
  if (It.Name = 'miRec') and (GetEnvironmentVariable('P12BCLEAR') <> '') then It.Clear;
  if (It.Name = 'miFile') and P12bRename then
    TMenuItem(P12bMenu.FindComponent('miCopy')).Caption := 'Copy2';
  if (It.Name = 'pmSub') and (It.Count <= 2) and (It.Find('PNew') = nil) and (GetEnvironmentVariable('P12BNOPNEW') = '') then
  begin
    N := TMenuItem.Create(It.Owner); N.Name := 'pmNew'; N.Caption := 'PNew'; N.OnClick := @P12bClick;
    It.Insert(0, N);
  end;
end;

procedure TMain.P12bPopTick(Sender: TObject);
var
  X, Y: Integer;
begin
  TTimer(Sender).Enabled := False;
  X := StrToIntDef(GetEnvironmentVariable('P12BPX'), 330);
  Y := StrToIntDef(GetEnvironmentVariable('P12BPY'), 300);
  L('P12B P1 popup shown: clicks=[' + Trim(P12bLog) + ']'); P12bLog := '';
  ClickAt(Self, X, Y, '1', 1); Settle(400);
  L('P12B P1 click pmSub: clicks=[' + Trim(P12bLog) + ']'); P12bLog := '';
  if GetEnvironmentVariable('P12BKEEP') <> '' then
    Xdo(['exec', '--sync', 'import', '-window', 'root', ExtractFilePath(ParamStr(0)) + 'out/' + GetEnvironmentVariable('P12BKEEP') + '_popup.png']);
  if TTimer(Sender).Tag = 1 then
  begin
    { rows of the PSub page: header, PNew, PLeaf, PDeep }
    ClickAt(Self, X, 361, '1', 1); Settle(400);
    L('P12B P2 click PDeep: clicks=[' + Trim(P12bLog) + ']'); P12bLog := '';
    if GetEnvironmentVariable('P12BKEEP') <> '' then
      Xdo(['exec', '--sync', 'import', '-window', 'root', ExtractFilePath(ParamStr(0)) + 'out/' + GetEnvironmentVariable('P12BKEEP') + '_deep.png']);
    ClickAt(Self, X, 301, '1', 1); Settle(400);
    L('P12B P2 click the first row of PDeep: clicks=[' + Trim(P12bLog) + ']'); P12bLog := '';
  end
  else
  begin
    ClickAt(Self, StrToIntDef(GetEnvironmentVariable('P12BQX'), X), StrToIntDef(GetEnvironmentVariable('P12BQY'), Y), '1', 1); Settle(400);
    L('P12B P1 click in the submenu: clicks=[' + Trim(P12bLog) + ']'); P12bLog := '';
  end;
  Xdo(['key', 'Escape']); Settle(200); Xdo(['key', 'Escape']); Settle(200); Xdo(['key', 'Escape']);
end;

procedure TMain.ProbeP12b;
var
  miFile, miEdit, miSub, miDSub, miChk, miOpen, M: TMenuItem;
  P12bPop: TPopupMenu;
  Tm: TTimer;
  M2: TMainMenu;
  MRec: TMenuItem;
  M3: TMainMenu;
  F2, F3: TForm;
  I1, I2, I3, H0: Integer;

  function Mk(AOwner: TComponent; AParent: TMenuItem; const AName, ACap: string): TMenuItem;
  begin
    Result := TMenuItem.Create(AOwner);
    Result.Name := AName; Result.Caption := ACap; Result.OnClick := @P12bClick;
    AParent.Add(Result);
  end;

  procedure Ev(const What: string);
  begin
    Settle(250);
    L('P12B ' + What + ': clicks=[' + Trim(P12bLog) + ']');
    P12bLog := '';
  end;

  procedure Keys(const Ks: array of string);
  var
    k: Integer;
  begin
    for k := 0 to High(Ks) do
    begin
      Xdo(['key', Ks[k]]); Settle(300);
    end;
  end;

  procedure CloseMenu;
  begin
    Keys(['Escape', 'Escape', 'Escape']); Settle(400);
    P12bLog := '';
  end;

  { dark pixels in a WxH block of the screen starting at the form's menu bar }
  function Ink(F: TCustomForm; W, H: Integer): Integer;
  var
    O, Fn: string;
    Img: TFPMemoryImage;
    P: TPoint;
    x, y: Integer;
    Cl: TFPColor;
  begin
    Result := 0;
    Settle(400);
    Fn := ExtractFilePath(ParamStr(0)) + 'out/p12bshot_' + IntToStr(GetProcessID) + '.png';
    RunCommand('import', ['-window', 'root', Fn], O);
    Img := TFPMemoryImage.Create(0, 0);
    try
      Img.LoadFromFile(Fn);
      P := F.ClientToScreen(Point(0, -30));
      for y := P.Y to P.Y + H - 1 do
        for x := P.X to P.X + W - 1 do
          if (x >= 0) and (y >= 0) and (x < Img.Width) and (y < Img.Height) then
          begin
            Cl := Img.Colors[x, y];
            if (Cl.Red shr 8) + (Cl.Green shr 8) + (Cl.Blue shr 8) < 300 then Inc(Result);
          end;
    finally
      Img.Free;
    end;
    if GetEnvironmentVariable('P12BKEEP') <> '' then
      RenameFile(Fn, ExtractFilePath(ParamStr(0)) + 'out/' + GetEnvironmentVariable('P12BKEEP') + '_' + IntToStr(Result) + '.png')
    else
      DeleteFile(Fn);
  end;

begin
  H0 := ClientHeight;
  P12bMenu := TMainMenu.Create(Self);
  miFile := Mk(P12bMenu, P12bMenu.Items, 'miFile', '&File');
  miOpen := Mk(P12bMenu, miFile, 'miOpen', 'Open');
  miOpen.ShortCut := ShortCut(VK_O, [ssCtrl]);
  miOpen.ShortCutKey2 := ShortCut(VK_P, [ssCtrl, ssShift]);
  miSub := Mk(P12bMenu, miFile, 'miSub', 'Sub');
  Mk(P12bMenu, miSub, 'miLeaf', 'Leaf');
  miDSub := Mk(P12bMenu, miFile, 'miDSub', 'DSub');
  Mk(P12bMenu, miDSub, 'miDLeaf', 'DLeaf');
  miDSub.Enabled := False;
  miChk := Mk(P12bMenu, miFile, 'miChk', 'Chk');
  miEdit := Mk(P12bMenu, P12bMenu.Items, 'miEdit', '&Edit');
  M := Mk(P12bMenu, miEdit, 'miCopy', 'Copy');
  M.Enabled := False;
  Mk(P12bMenu, miFile, 'miTog', 'Tog');
  MRec := Mk(P12bMenu, P12bMenu.Items, 'miRec', '&Rec');
  Mk(P12bMenu, MRec, 'miR1', 'R1');
  Mk(P12bMenu, MRec, 'miRA', 'RA').GroupIndex := 1;
  Mk(P12bMenu, MRec, 'miRB', 'RB').GroupIndex := 1;
  if GetEnvironmentVariable('P12BPREADD') <> '' then
  begin
    P12bAdded := True;
    M := TMenuItem.Create(P12bMenu); M.Name := 'miAdded'; M.Caption := 'Added'; M.OnClick := @P12bClick;
    miFile.Insert(0, M);
    TMenuItem(P12bMenu.FindComponent('miCopy')).Enabled := True;
  end;
  Menu := P12bMenu;
  Settle(1000);
  L(Format('P12B menu attached at run time: client height %d -> %d (form height %d)', [H0, ClientHeight, Height]));

  L('--- S1 first open of File: its OnClick inserts "Added" as the first item');
  ClickAt(Self, 20, -12, '1', 1); Ev('S1 click File');
  Keys(['Down', 'Return']); Ev('S1 Down,Return (Added if the new item is shown at once, else Open)');
  CloseMenu;
  L('--- S2 second open');
  ClickAt(Self, 20, -12, '1', 1); Ev('S2 click File');
  Keys(['Down', 'Return']); Ev('S2 Down,Return');
  CloseMenu;
  L('--- S3 Edit: its OnClick enables the only item, Copy');
  ClickAt(Self, 55, -12, '1', 1); Ev('S3 click Edit');
  Keys(['Down', 'Return']); Ev('S3 Down,Return (Copy if enabled at once)');
  CloseMenu;
  ClickAt(Self, 55, -12, '1', 1); Ev('S3b click Edit again');
  Keys(['Down', 'Return']); Ev('S3b Down,Return');
  CloseMenu;
  L('--- S4 nested submenu: File, Down x3 (Added, Open, Sub), Right, Return');
  ClickAt(Self, 20, -12, '1', 1); P12bLog := '';
  Keys(['Down', 'Down', 'Down', 'Right']); Ev('S4 Right on Sub');
  Keys(['Return']); Ev('S4 Return');
  CloseMenu;
  L('--- S5 disabled submenu DSub: File, Down x4, Return, Return (Chk if DSub is skipped)');
  ClickAt(Self, 20, -12, '1', 1); P12bLog := '';
  Keys(['Down', 'Down', 'Down', 'Down', 'Return']); Ev('S5 Down x4, Return');
  Keys(['Return']); Ev('S5 second Return');
  CloseMenu;
  if GetEnvironmentVariable('P12BMOUSE') <> '' then
  begin
    { gtk4 geometry: rows of the File menu at client y = 20 + 30*row }
    L('--- M1 mouse: File, row 0 (Added)');
    ClickAt(Self, 20, -12, '1', 1); Settle(300);
    ClickAt(Self, 40, 20, '1', 1); Ev('M1 File, click Added');
    CloseMenu;
    L('--- M2 mouse: File, Sub (row 2), then its item Leaf');
    ClickAt(Self, 20, -12, '1', 1); Settle(300);
    ClickAt(Self, 40, 80, '1', 1); Settle(400); Ev('M2 File, click Sub');
    I1 := Ink(Self, 400, 260);
    ClickAt(Self, StrToIntDef(GetEnvironmentVariable('P12BLEAFX'), 180), 80, '1', 1); Ev('M2 click Leaf');
    CloseMenu;
    L('--- M3 mouse: File, disabled DSub (row 3), then Chk (row 4)');
    ClickAt(Self, 20, -12, '1', 1); Settle(300);
    ClickAt(Self, 40, 110, '1', 1); Settle(400); Ev('M3 File, click DSub');
    ClickAt(Self, 40, 140, '1', 1); Ev('M3 click Chk');
    CloseMenu;
    L('--- M4 mouse: Edit, Copy (enabled in the OnClick of Edit)');
    M.Enabled := False; Settle(300);
    ClickAt(Self, 55, -12, '1', 1); Settle(300);
    ClickAt(Self, 75, 20, '1', 1); Ev('M4 Edit, click Copy');
    CloseMenu;
  end;
  if GetEnvironmentVariable('P12BMOUSE') <> '' then
  begin
    L('--- H1 the menu changes (a caption) while the pointer rests on a menu bar item');
    with ClientToScreen(Point(20, -12)) do Xdo(['mousemove', IntToStr(X), IntToStr(Y)]);
    Settle(400);
    miChk.Caption := 'Chk2'; Settle(700);
    ClickAt(Self, 20, -12, '1', 1); Ev('H1 click File after the change');
    miChk.Caption := 'Chk';
    CloseMenu;
    L('--- P1 popup menu: pmA, pmSub (its OnClick inserts pmNew first) with pmLeaf');
    P12bPop := TPopupMenu.Create(Self);
    Mk(P12bPop, P12bPop.Items, 'pmA', 'A');
    M := Mk(P12bPop, P12bPop.Items, 'pmSub', 'PSub');
    Mk(P12bPop, M, 'pmLeaf', 'PLeaf');
    Mk(P12bPop, Mk(P12bPop, M, 'pmDeep', 'PDeep'), 'pmDeepLeaf', 'PDeepLeaf');
    Tm := TTimer.Create(Self); Tm.Interval := 900; Tm.OnTimer := @P12bPopTick; Tm.Enabled := True;
    P12bLog := '';
    with ClientToScreen(Point(300, 250)) do P12bPop.PopUp(X, Y);
    Settle(400);
    L('P12B P1 after the popup closed: clicks=[' + Trim(P12bLog) + ']'); P12bLog := '';
    L('--- P2 the same popup again: PSub, then its submenu PDeep, then the first row there');
    Tm.Tag := 1; Tm.Enabled := True;
    with ClientToScreen(Point(300, 250)) do P12bPop.PopUp(X, Y);
    Settle(400);
    L('P12B P2 after the popup closed: clicks=[' + Trim(P12bLog) + ']'); P12bLog := '';
    Tm.Free;
    L('--- X3 a plain item whose OnClick toggles its own Checked (File, row 5), twice');
    ClickAt(Self, 20, -12, '1', 1); Settle(300); I1 := Ink(Self, 260, 260);
    ClickAt(Self, 40, 170, '1', 1); Ev('X3 click Tog');
    ClickAt(Self, 20, -12, '1', 1); Settle(300); I2 := Ink(Self, 260, 260);
    ClickAt(Self, 40, 170, '1', 1); Ev('X3 click Tog again');
    L(Format('P12B X3 ink of the open File menu: before=%d after the first click=%d Tog.Checked=%s', [I1, I2, BoolToStr(TMenuItem(P12bMenu.FindComponent('miTog')).Checked, True)]));
    L('--- X4 Checked set from code while the menu is open (Open, row 1), then that row is clicked');
    ClickAt(Self, 20, -12, '1', 1); Settle(300); I1 := Ink(Self, 260, 260);
    miOpen.Checked := True; Settle(400); I2 := Ink(Self, 260, 260);
    P12bLog := '';
    ClickAt(Self, 40, 50, '1', 1); Ev('X4 click Open');
    L(Format('P12B X4 ink of the open File menu: before=%d with the mark=%d', [I1, I2]));
    miOpen.Checked := False;
    CloseMenu;
    L('--- X8 the OnClick of File renames Copy (in Edit); Edit is opened straight from the open File menu');
    P12bRename := True;
    ClickAt(Self, 20, -12, '1', 1); Settle(300);
    with ClientToScreen(Point(55, -12)) do Xdo(['mousemove', IntToStr(X), IntToStr(Y)]);
    Settle(500);
    if GetEnvironmentVariable('P12BKEEP') <> '' then
      Xdo(['exec', '--sync', 'import', '-window', 'root', ExtractFilePath(ParamStr(0)) + 'out/' + GetEnvironmentVariable('P12BKEEP') + '_x8.png']);
    Ev('X8 File, then the pointer moves to Edit');
    ClickAt(Self, 75, 20, '1', 1); Ev('X8 click the row of Edit');
    P12bRename := False;
    CloseMenu;
    L('--- X5 a disabled heading (Rec.Enabled := False): click it, then where its first row would be');
    MRec.Enabled := False; Settle(400);
    ClickAt(Self, 95, -12, '1', 1); Ev('X5 click the disabled Rec');
    ClickAt(Self, 115, 20, '1', 1); Ev('X5 click its first row');
    CloseMenu;
    MRec.Enabled := True; Settle(400);
    L('--- X6 Rec (third heading): with P12BCLEAR its OnClick removes all its items');
    ClickAt(Self, 95, -12, '1', 1); Settle(400);
    if GetEnvironmentVariable('P12BKEEP') <> '' then
      Xdo(['exec', '--sync', 'import', '-window', 'root', ExtractFilePath(ParamStr(0)) + 'out/' + GetEnvironmentVariable('P12BKEEP') + '_x6.png']);
    Ev('X6 click Rec');
    ClickAt(Self, 115, 20, '1', 1); Ev('X6 click its first row');
    CloseMenu;
  end;
  L('--- X1 Menu := nil, then the same menu again');
  I1 := Ink(Self, 260, 24);
  Menu := nil; Settle(600);
  I2 := Ink(Self, 260, 24);
  L(Format('P12B X1 without the menu: client height=%d, ink of the bar strip %d -> %d', [ClientHeight, I1, I2]));
  Menu := P12bMenu; Settle(800);
  L(Format('P12B X1 menu given again: client height=%d, ink of the bar strip=%d', [ClientHeight, Ink(Self, 260, 24)]));
  ClickAt(Self, 20, -12, '1', 1); Ev('X1 click File');
  CloseMenu;
  L('--- X2 a second main menu of the same form (heading Zed with item Z) becomes Form.Menu, then the first again');
  M2 := TMainMenu.Create(Self);
  Mk(M2, Mk(M2, M2.Items, 'miZed', '&Zed'), 'miZ', 'Z');
  Settle(400);
  L(Format('P12B X2 second menu created, not yet the Menu: ink of the bar strip=%d', [Ink(Self, 260, 24)]));
  ClickAt(Self, 20, -12, '1', 1); Ev('X2 click the first heading (still File)');
  CloseMenu;
  Menu := M2; Settle(800);
  ClickAt(Self, 20, -12, '1', 1); Ev('X2 Menu := second: click the first heading');
  if GetEnvironmentVariable('P12BMOUSE') <> '' then begin ClickAt(Self, 40, 20, '1', 1); Ev('X2 click its first row'); end
  else begin Keys(['Down', 'Return']); Ev('X2 Down,Return'); end;
  CloseMenu;
  Menu := P12bMenu; Settle(800);
  ClickAt(Self, 20, -12, '1', 1); Ev('X2 Menu := first again: click the first heading');
  CloseMenu;
  if GetEnvironmentVariable('P12BMOUSE') <> '' then
  begin
    L('--- X9 the OnClick of Open (File, row 1) takes the menu away: Menu := nil');
    P12bSwap := 1;
    ClickAt(Self, 20, -12, '1', 1); Settle(300);
    ClickAt(Self, 40, 50, '1', 1); Settle(900);
    L(Format('P12B X9 after the click: clicks=[%s] Menu=nil:%s ink of the bar strip=%d', [Trim(P12bLog), BoolToStr(Menu = nil, True), Ink(Self, 260, 24)]));
    P12bLog := '';
    Menu := P12bMenu; Settle(800);
    L('--- X9b the OnClick of Open makes the second menu the Menu');
    P12bMenu2 := M2; P12bSwap := 2;
    ClickAt(Self, 20, -12, '1', 1); Settle(300);
    ClickAt(Self, 40, 50, '1', 1); Settle(900);
    L(Format('P12B X9b after the click: clicks=[%s] Menu is the second:%s', [Trim(P12bLog), BoolToStr(Menu = M2, True)]));
    P12bLog := '';
    ClickAt(Self, 20, -12, '1', 1); Ev('X9b click the first heading');
    ClickAt(Self, 40, 20, '1', 1); Ev('X9b click its first row');
    CloseMenu;
    Menu := P12bMenu; Settle(800);
    ClickAt(Self, 20, -12, '1', 1); Ev('X9b first menu again: click the first heading');
    CloseMenu;
    L('--- X7 radio group in Rec (RA, RB: rows 1, 2): RA.RadioItem := True, then RB.Checked := True');
    ClickAt(Self, 95, -12, '1', 1); Settle(300); I1 := Ink(Self, 260, 160); CloseMenu;
    TMenuItem(P12bMenu.FindComponent('miRA')).RadioItem := True;
    TMenuItem(P12bMenu.FindComponent('miRB')).Checked := True; Settle(500);
    ClickAt(Self, 95, -12, '1', 1); Settle(300); I2 := Ink(Self, 260, 160);
    if GetEnvironmentVariable('P12BKEEP') <> '' then
      Xdo(['exec', '--sync', 'import', '-window', 'root', ExtractFilePath(ParamStr(0)) + 'out/' + GetEnvironmentVariable('P12BKEEP') + '_x7.png']);
    P12bLog := '';
    ClickAt(Self, 115, 50, '1', 1); Ev('X7 click RA');
    L(Format('P12B X7 ink of the open Rec menu: before=%d with RB checked=%d; RA.Checked=%s RB.Checked=%s RB.RadioItem=%s', [I1, I2,
      BoolToStr(TMenuItem(P12bMenu.FindComponent('miRA')).Checked, True), BoolToStr(TMenuItem(P12bMenu.FindComponent('miRB')).Checked, True),
      BoolToStr(TMenuItem(P12bMenu.FindComponent('miRB')).RadioItem, True)]));
    CloseMenu;
    TMenuItem(P12bMenu.FindComponent('miRA')).Checked := True; Settle(500);
    ClickAt(Self, 95, -12, '1', 1); Settle(300); I3 := Ink(Self, 260, 160);
    if GetEnvironmentVariable('P12BKEEP') <> '' then
      Xdo(['exec', '--sync', 'import', '-window', 'root', ExtractFilePath(ParamStr(0)) + 'out/' + GetEnvironmentVariable('P12BKEEP') + '_x7b.png']);
    L(Format('P12B X7 RA.Checked := True: ink=%d; RA.Checked=%s RB.Checked=%s', [I3,
      BoolToStr(TMenuItem(P12bMenu.FindComponent('miRA')).Checked, True), BoolToStr(TMenuItem(P12bMenu.FindComponent('miRB')).Checked, True)]));
    CloseMenu;
  end;
  L('--- S6 Checked given later to an item created unchecked (dark pixels of the open menu)');
  ClickAt(Self, 20, -12, '1', 1); I1 := Ink(Self, 260, 260); CloseMenu;
  miChk.Checked := True; Settle(400);
  ClickAt(Self, 20, -12, '1', 1); I2 := Ink(Self, 260, 260); CloseMenu;
  miChk.Checked := False; Settle(400);
  ClickAt(Self, 20, -12, '1', 1); I3 := Ink(Self, 260, 260); CloseMenu;
  L(Format('P12B S6 ink unchecked=%d checked=%d unchecked again=%d', [I1, I2, I3]));
  L('--- S7 shortcuts of Open: Ctrl+O, and ShortCutKey2 Ctrl+Shift+P');
  ClickAt(Self, 3, ClientHeight - 4, '1', 1); P12bLog := '';
  Keys(['ctrl+o']); Ev('S7 Ctrl+O');
  Keys(['ctrl+shift+p']); Ev('S7 Ctrl+Shift+P');
  L('--- S8 a main menu whose Owner is not the form');
  F3 := TForm.CreateNew(Application); F3.Name := 'F3'; F3.Caption := 'F3'; F3.SetBounds(760, 80, 300, 200);
  M3 := TMainMenu.Create(Application);
  M := Mk(M3, M3.Items, 'miGo', '&Go');
  Mk(M3, M, 'miGLeaf', 'GLeaf');
  F3.Menu := M3;
  F3.Show; Settle(1200);
  L(Format('P12B S8 form 300x200: client height=%d', [F3.ClientHeight]));
  ClickAt(F3, 20, -12, '1', 1); Ev('S8 click Go');
  Keys(['Down', 'Return']); Ev('S8 Down,Return');
  CloseMenu;
  L('--- S9 Alt+E: in the form that has the menu, then in another form');
  ClickAt(Self, 3, ClientHeight - 4, '1', 1); P12bLog := '';
  Keys(['alt+e']); Ev('S9 Alt+E in the menu form');
  Keys(['Down', 'Return']); Ev('S9 Down,Return');
  CloseMenu;
  F2 := TForm.CreateNew(Application); F2.Name := 'F2'; F2.Caption := 'F2'; F2.SetBounds(760, 380, 300, 200);
  F2.Show; Settle(1200);
  ClickAt(F2, 100, 100, '1', 1); P12bLog := '';
  Keys(['alt+e']); Ev('S9 Alt+E in another form');
  Keys(['Down', 'Return']); Ev('S9 Down,Return');
  CloseMenu;
  Keys(['ctrl+o']); Ev('S9 Ctrl+O in another form');
end;

procedure TMain.ProbeP7;
var
  XBt: TButton;
  Sx: TScrollBox;
  Inner: TPanel;
  Mm: TMemo;
  XSb: TScrollBar;
  CF: TCustomForm;
  S: string;
  Sx2: TScrollBox;
  In2: TPanel;
  HW: THintWindow;
  k: Integer;

  function RealClient(C: TWinControl): string;
  var
    R: TRect;
  begin
    LCLIntf.GetClientRect(C.Handle, R);
    Result := Format('%dx%d', [R.Right, R.Bottom]);
  end;

  procedure AutoCase(W, H: Integer);
  begin
    Inner.SetBounds(0, 0, W, H); Settle(500);
    L(Format('P7 autoscroll inner=%dx%d: real-client=%s lcl-client=%dx%d hrange=%d hpage=%d vrange=%d vpage=%d withoutbar=%d,%d withbar=%d,%d', [W, H, RealClient(Sx), Sx.ClientWidth, Sx.ClientHeight,
      Sx.HorzScrollBar.Range, Sx.HorzScrollBar.Page, Sx.VertScrollBar.Range, Sx.VertScrollBar.Page,
      Sx.VertScrollBar.ClientSizeWithoutBar, Sx.HorzScrollBar.ClientSizeWithoutBar, Sx.VertScrollBar.ClientSizeWithBar, Sx.HorzScrollBar.ClientSizeWithBar]));
  end;

  function Sizes(C: TWinControl): string;
  begin
    Result := Format('CXV=%d CYH=%d CYV=%d SB_VERT=%d SB_HORZ=%d', [GetScrollBarSize(C.Handle, SM_CXVSCROLL), GetScrollBarSize(C.Handle, SM_CYHSCROLL),
      GetScrollBarSize(C.Handle, SM_CYVSCROLL), GetScrollBarSize(C.Handle, SB_VERT), GetScrollBarSize(C.Handle, SB_HORZ)]);
  end;

begin
  XBt := TButton.Create(Self); XBt.Parent := Self; XBt.SetBounds(10, 10, 80, 26); XBt.Caption := 'b';
  Settle(200);
  L('P7 EnableWindow enabled-to-disabled result=' + BoolToStr(EnableWindow(XBt.Handle, False), True));
  L('P7 EnableWindow disabled-to-disabled result=' + BoolToStr(EnableWindow(XBt.Handle, False), True));
  L('P7 EnableWindow disabled-to-enabled result=' + BoolToStr(EnableWindow(XBt.Handle, True), True));
  L('P7 EnableWindow enabled-to-enabled result=' + BoolToStr(EnableWindow(XBt.Handle, True), True));
  L(Format('P7 GetSystemMetrics CXVSCROLL=%d CYHSCROLL=%d', [GetSystemMetrics(SM_CXVSCROLL), GetSystemMetrics(SM_CYHSCROLL)]));
  Sx := TScrollBox.Create(Self); Sx.Parent := Self; Sx.SetBounds(10, 50, 200, 150);
  Inner := TPanel.Create(Self); Inner.Parent := Sx; Inner.SetBounds(0, 0, 50, 50);
  Settle(300);
  L(Format('P7 scrollbox no bars: %s client=%dx%d vbar.Size=%d hbar.Size=%d visible v=%s h=%s', [Sizes(Sx), Sx.ClientWidth, Sx.ClientHeight, Sx.VertScrollBar.Size, Sx.HorzScrollBar.Size, BoolToStr(Sx.VertScrollBar.IsScrollBarVisible, True), BoolToStr(Sx.HorzScrollBar.IsScrollBarVisible, True)]));
  Inner.SetBounds(0, 0, 50, 400); Settle(400);
  L(Format('P7 scrollbox vertical only: %s client=%dx%d vbar.Size=%d hbar.Size=%d visible v=%s h=%s', [Sizes(Sx), Sx.ClientWidth, Sx.ClientHeight, Sx.VertScrollBar.Size, Sx.HorzScrollBar.Size, BoolToStr(Sx.VertScrollBar.IsScrollBarVisible, True), BoolToStr(Sx.HorzScrollBar.IsScrollBarVisible, True)]));
  Inner.SetBounds(0, 0, 400, 50); Settle(400);
  L(Format('P7 scrollbox horizontal only: %s client=%dx%d vbar.Size=%d hbar.Size=%d visible v=%s h=%s', [Sizes(Sx), Sx.ClientWidth, Sx.ClientHeight, Sx.VertScrollBar.Size, Sx.HorzScrollBar.Size, BoolToStr(Sx.VertScrollBar.IsScrollBarVisible, True), BoolToStr(Sx.HorzScrollBar.IsScrollBarVisible, True)]));
  Inner.SetBounds(0, 0, 400, 400); Settle(400);
  L(Format('P7 scrollbox both: %s client=%dx%d vbar.Size=%d hbar.Size=%d', [Sizes(Sx), Sx.ClientWidth, Sx.ClientHeight, Sx.VertScrollBar.Size, Sx.HorzScrollBar.Size]));
  AutoCase(195, 100); AutoCase(190, 400); AutoCase(400, 140); AutoCase(190, 140); AutoCase(50, 50); AutoCase(199, 149);
  Sx2 := TScrollBox.Create(Self); Sx2.Parent := Self; Sx2.SetBounds(10, 210, 100, 100); Sx2.AutoScroll := True;
  In2 := TPanel.Create(Self); In2.Parent := Sx2; In2.SetBounds(0, 0, 99, 20);
  Settle(300);
  for k := 0 to 2 do
  begin
    case k of
      1: begin Sx2.SetBounds(10, 210, 101, 100); Settle(300); Sx2.SetBounds(10, 210, 100, 100); Settle(300); end;
      2: begin In2.SetBounds(0, 0, 99, 300); Settle(300); end;
    end;
    L(Format('P7 fresh scrollbox 100x100 step %d inner=%dx%d: real-client=%s lcl-client=%dx%d size v=%d h=%d withoutbar=%d,%d withbar=%d,%d hrange=%d hpage=%d vrange=%d vpage=%d', [k, In2.Width, In2.Height, RealClient(Sx2), Sx2.ClientWidth, Sx2.ClientHeight,
      Sx2.VertScrollBar.Size, Sx2.HorzScrollBar.Size, Sx2.VertScrollBar.ClientSizeWithoutBar, Sx2.HorzScrollBar.ClientSizeWithoutBar, Sx2.VertScrollBar.ClientSizeWithBar, Sx2.HorzScrollBar.ClientSizeWithBar,
      Sx2.HorzScrollBar.Range, Sx2.HorzScrollBar.Page, Sx2.VertScrollBar.Range, Sx2.VertScrollBar.Page]));
  end;
  XSb := TScrollBar.Create(Self); XSb.Parent := Self; XSb.Kind := sbVertical; XSb.SetBounds(420, 50, 20, 100); XSb.Visible := False; Settle(200);
  L('P7 scrollbar control hidden: ' + Sizes(XSb));
  XSb.Free;
  HW := THintWindow.Create(Self); HW.ActivateHint(Rect(700, 300, 800, 330), 'hint'); Settle(400);
  L(Format('P7 hint shown: GetActiveWindow=hint:%s =form:%s =0:%s', [BoolToStr(GetActiveWindow = HW.Handle, True), BoolToStr(GetActiveWindow = Handle, True), BoolToStr(GetActiveWindow = 0, True)]));
  HW.Free; Settle(200);
  Mm := TMemo.Create(Self); Mm.Parent := Self; Mm.SetBounds(220, 50, 150, 100); Mm.ScrollBars := ssNone; Settle(300);
  L('P7 memo ssNone: ' + Sizes(Mm));
  Mm.ScrollBars := ssBoth; Settle(300);
  L('P7 memo ssBoth: ' + Sizes(Mm));
  XSb := TScrollBar.Create(Self); XSb.Parent := Self; XSb.Kind := sbVertical; XSb.SetBounds(380, 50, 20, 100); Settle(300);
  L('P7 scrollbar control vertical 20x100: ' + Sizes(XSb));
  XSb.Kind := sbHorizontal; XSb.SetBounds(380, 160, 100, 20); Settle(300);
  L('P7 scrollbar control horizontal 100x20: ' + Sizes(XSb));
  Xdo(['mousemove', IntToStr(ClientToScreen(Point(5, 5)).X), IntToStr(ClientToScreen(Point(5, 5)).Y)]); Xdo(['click', '1']); Settle(300);
  L(Format('P7 GetActiveWindow=form:%s  Screen.ActiveForm=%s  form.Active=%s', [BoolToStr(GetActiveWindow = Handle, True), BoolToStr(Screen.ActiveForm = Self, True), BoolToStr(Active, True)]));
  CF := TCustomForm.CreateNew(nil); CF.SetBounds(600, 100, 200, 100); CF.Show; Settle(400);
  L(Format('P7 custom form shown: GetActiveWindow=customform:%s =form:%s =0:%s', [BoolToStr(GetActiveWindow = CF.Handle, True), BoolToStr(GetActiveWindow = Handle, True), BoolToStr(GetActiveWindow = 0, True)]));
  Xdo(['mousemove', '650', '150']); Xdo(['click', '1']); Settle(400);
  L(Format('P7 custom form shown+clicked: GetActiveWindow=customform:%s =form:%s =0:%s  Screen.CustomFormCount=%d FormCount=%d', [BoolToStr(GetActiveWindow = CF.Handle, True), BoolToStr(GetActiveWindow = Handle, True), BoolToStr(GetActiveWindow = 0, True), Screen.CustomFormCount, Screen.FormCount]));
  CF.Free; Settle(200);
  Caption := 'main-caption'; Settle(200);
  Application.Title := 'app-title'; Settle(300);
  RunCommand('xdotool', ['search', '--name', 'main-caption'], S);
  L('P7 after Application.Title: Caption=' + Caption + ' windows named main-caption=' + IntToStr(Length(Trim(S).Split([#10], TStringSplitOptions.ExcludeEmpty))));
  RunCommand('xdotool', ['search', '--name', 'app-title'], S);
  L('P7 windows named app-title=' + IntToStr(Length(Trim(S).Split([#10], TStringSplitOptions.ExcludeEmpty))));
end;

procedure TMain.ProbeCanvas(const What: string);
var
  B, Pat: TBitmap;
  H: HDC;
  a, bb, d, e: HRGN;
  rc: TRect;
  r: Integer;
  br: HBRUSH;
  P: TPoint;
  TM: TTextMetric;
  LF: TLogFont;
  S: string;
  k: Integer;
  Pat2, Pat3: TBitmap;
  II: TLazIntfImage;
  RR: TRect;
  H2: HDC;
  SL: TStringList;

  function NW(x1, y1, x2, y2: Integer): string;
  var
    x, y, n, mnx, mny, mxx, mxy: Integer;
  begin
    n := 0; mnx := 999; mny := 999; mxx := -1; mxy := -1;
    for y := y1 to y2 do for x := x1 to x2 do
      if B.Canvas.Pixels[x, y] <> clWhite then
      begin
        Inc(n);
        if x < mnx then mnx := x; if x > mxx then mxx := x;
        if y < mny then mny := y; if y > mxy then mxy := y;
      end;
    if n = 0 then Result := 'n=0' else Result := Format('n=%d box=%d,%d..%d,%d', [n, mnx, mny, mxx, mxy]);
  end;

  procedure Wipe;
  begin
    { a new bitmap: a step that breaks the DC must not hide the next ones }
    B.Free; B := TBitmap.Create; B.SetSize(40, 40);
    B.Canvas.Pen.Mode := pmCopy; B.Canvas.Pen.Style := psSolid; B.Canvas.Pen.Width := 1; B.Canvas.Pen.Color := clBlack;
    B.Canvas.Brush.Style := bsSolid; B.Canvas.Brush.Color := clWhite; B.Canvas.FillRect(0, 0, 40, 40);
  end;

begin
  if What = 'rgn' then
  begin
    a := CreateRectRgn(0, 0, 10, 10); bb := CreateRectRgn(20, 20, 30, 30); d := CreateRectRgn(1, 1, 5, 5);
    r := CombineRgn(d, a, bb, RGN_AND); rc := Rect(-1, -1, -1, -1); GetRgnBox(d, @rc);
    L(Format('RGN and-disjoint result=%d box=%s', [r, RS(rc)]));
    r := CombineRgn(d, a, bb, RGN_COPY); rc := Rect(-1, -1, -1, -1); GetRgnBox(d, @rc);
    L(Format('RGN copy result=%d box=%s', [r, RS(rc)]));
    r := CombineRgn(d, a, bb, RGN_OR); rc := Rect(-1, -1, -1, -1); GetRgnBox(d, @rc);
    L(Format('RGN or result=%d box=%s', [r, RS(rc)]));
    e := CreateEllipticRgn(10, 10, 50, 40); rc := Rect(-1, -1, -1, -1); r := GetRgnBox(e, @rc);
    L(Format('RGN elliptic box=%s type=%d in(30,25)=%s in(5,5)=%s in(11,11)=%s', [RS(rc), r,
      BoolToStr(PtInRegion(e, 30, 25), True), BoolToStr(PtInRegion(e, 5, 5), True), BoolToStr(PtInRegion(e, 11, 11), True)]));
    DeleteObject(e);
    e := CreateRoundRectRgn(10, 10, 50, 40, 8, 8); rc := Rect(-1, -1, -1, -1); r := GetRgnBox(e, @rc);
    L(Format('RGN roundrect box=%s type=%d in(30,25)=%s in(5,5)=%s', [RS(rc), r,
      BoolToStr(PtInRegion(e, 30, 25), True), BoolToStr(PtInRegion(e, 5, 5), True)]));
    DeleteObject(e);
    r := CombineRgn(d, bb, 0, RGN_COPY); rc := Rect(-1, -1, -1, -1); GetRgnBox(d, @rc);
    L(Format('RGN copy-src2-nil result=%d box=%s', [r, RS(rc)]));
    r := CombineRgn(d, d, a, RGN_DIFF); rc := Rect(-1, -1, -1, -1); GetRgnBox(d, @rc);
    L(Format('RGN diff-into-src1 result=%d box=%s', [r, RS(rc)]));
    r := CombineRgn(d, a, a, RGN_XOR); rc := Rect(-1, -1, -1, -1); GetRgnBox(d, @rc);
    L(Format('RGN xor-same result=%d box=%s', [r, RS(rc)]));
    e := CreateEllipticRgn(50, 40, 10, 10); rc := Rect(-1, -1, -1, -1); r := GetRgnBox(e, @rc);
    L(Format('RGN elliptic-reversed box=%s in(30,25)=%s', [RS(rc), BoolToStr(PtInRegion(e, 30, 25), True)]));
    DeleteObject(e);
    e := CreateRoundRectRgn(10, 10, 50, 40, 8, 20); rc := Rect(-1, -1, -1, -1); r := GetRgnBox(e, @rc);
    L(Format('RGN roundrect-8x20 box=%s in(11,11)=%s in(13,11)=%s in(10,25)=%s in(49,39)=%s', [RS(rc),
      BoolToStr(PtInRegion(e, 11, 11), True), BoolToStr(PtInRegion(e, 13, 11), True),
      BoolToStr(PtInRegion(e, 10, 25), True), BoolToStr(PtInRegion(e, 49, 39), True)]));
    DeleteObject(e);
    e := CreateRoundRectRgn(10, 10, 50, 40, 0, 0); rc := Rect(-1, -1, -1, -1); r := GetRgnBox(e, @rc);
    L(Format('RGN roundrect-0x0 box=%s in(10,10)=%s', [RS(rc), BoolToStr(PtInRegion(e, 10, 10), True)]));
    DeleteObject(e); DeleteObject(a); DeleteObject(bb); DeleteObject(d);
    exit;
  end;
  B := TBitmap.Create;
  try
    B.SetSize(40, 40);
    B.Canvas.Brush.Color := clWhite; B.Canvas.FillRect(0, 0, 40, 40);
    H := B.Canvas.Handle;
    if What = 'base' then
    begin
      B.Canvas.Brush.Color := clRed; B.Canvas.FillRect(36, 36, 40, 40);
      L(Format('CANVAS baseline white=%s red=%s', [CS(B.Canvas.Pixels[1, 1]), CS(B.Canvas.Pixels[38, 38])]));
      L(Format('CANVAS bitmapdc HORZRES=%d VERTRES=%d BITSPIXEL=%d', [GetDeviceCaps(H, HORZRES), GetDeviceCaps(H, VERTRES), GetDeviceCaps(H, BITSPIXEL)]));
      B.Canvas.Pixels[20, 2] := clRed;
      L(Format('CANVAS setpixel at=%s nw=%s se=%s', [CS(B.Canvas.Pixels[20, 2]), CS(B.Canvas.Pixels[19, 1]), CS(B.Canvas.Pixels[21, 3])]));
    end
    else if What = 'rop' then
    begin
      B.Canvas.Pen.Color := clRed; B.Canvas.Pen.Width := 1; B.Canvas.Pen.Mode := pmXor;
      B.Canvas.Line(0, 5, 30, 5);
      L('CANVAS pmXor once=' + CS(B.Canvas.Pixels[10, 5]));
      B.Canvas.Line(0, 5, 30, 5);
      L('CANVAS pmXor twice=' + CS(B.Canvas.Pixels[10, 5]));
      B.Canvas.Pen.Mode := pmNot; B.Canvas.Line(0, 8, 30, 8);
      L('CANVAS pmNot on white=' + CS(B.Canvas.Pixels[10, 8]));
    end
    else if What = 'penpos' then
    begin
      B.Canvas.Pen.Color := clRed;
      B.Canvas.MoveTo(2, 12); B.Canvas.LineTo(14, 12);
      B.Canvas.MoveTo(2, 20); B.Canvas.Rectangle(25, 25, 33, 33); B.Canvas.LineTo(14, 20);
      P := B.Canvas.PenPos;
      L(Format('CANVAS plain line(6,12)=%s line-after-shape(6,20)=%s stray(20,22)=%s penpos=%d,%d', [CS(B.Canvas.Pixels[6, 12]), CS(B.Canvas.Pixels[6, 20]), CS(B.Canvas.Pixels[20, 22]), P.X, P.Y]));
      B.Canvas.MoveTo(3, 31); B.Canvas.LineTo(9, 31); B.Canvas.LineTo(9, 37); B.Canvas.LineTo(15, 37);
      L(Format('CANVAS polyline h1(5,31)=%s corner(9,31)=%s v(9,34)=%s corner2(9,37)=%s h2(12,37)=%s end(15,37)=%s off(10,32)=%s off(8,36)=%s', [CS(B.Canvas.Pixels[5, 31]), CS(B.Canvas.Pixels[9, 31]), CS(B.Canvas.Pixels[9, 34]), CS(B.Canvas.Pixels[9, 37]), CS(B.Canvas.Pixels[12, 37]), CS(B.Canvas.Pixels[15, 37]), CS(B.Canvas.Pixels[10, 32]), CS(B.Canvas.Pixels[8, 36])]));
      MoveToEx(B.Canvas.Handle, 21, 3, nil); MoveToEx(B.Canvas.Handle, 23, 5, @P);
      L(Format('CANVAS MoveToEx old=%d,%d', [P.X, P.Y]));
      B.Canvas.Brush.Color := clLime; B.Canvas.FillRect(30, 0, 34, 4);
      L(Format('CANVAS fill after lines(31,1)=%s first line still red(6,12)=%s', [CS(B.Canvas.Pixels[31, 1]), CS(B.Canvas.Pixels[6, 12])]));
    end
    else if What = 'pattern' then
    begin
      Pat := TBitmap.Create;
      Pat.SetSize(8, 8); Pat.Canvas.Brush.Color := clBlue; Pat.Canvas.FillRect(0, 0, 8, 8);
      B.Canvas.Brush.Bitmap := Pat;
      B.Canvas.FillRect(0, 30, 8, 38);
      L('CANVAS pattern-brush=' + CS(B.Canvas.Pixels[3, 33]) + ' (blue=FF0000)' + ' edge(0,30)=' + CS(B.Canvas.Pixels[0, 30]) + ' edge(7,37)=' + CS(B.Canvas.Pixels[7, 37]) + ' outside(8,38)=' + CS(B.Canvas.Pixels[8, 38]));
      Pat.Canvas.Brush.Color := clRed; Pat.Canvas.FillRect(0, 0, 4, 8);
      B.Canvas.Brush.Bitmap := nil; B.Canvas.Brush.Bitmap := Pat; B.Canvas.FillRect(16, 0, 32, 8);
      L('CANVAS pattern-2colour (17,3)=' + CS(B.Canvas.Pixels[17, 3]) + ' (21,3)=' + CS(B.Canvas.Pixels[21, 3]) + ' (25,3)=' + CS(B.Canvas.Pixels[25, 3]) + ' (29,3)=' + CS(B.Canvas.Pixels[29, 3]));
      B.Canvas.Brush.Bitmap := nil; B.Canvas.Brush.Style := bsFDiagonal; B.Canvas.Brush.Color := clGreen; B.Canvas.FillRect(0, 10, 16, 26);
      r := 0; for k := 0 to 15 do if B.Canvas.Pixels[k, 12] = clGreen then Inc(r);
      L(Format('CANVAS hatch-fdiag green-in-row12=%d edge(0,10)=%s edge(15,25)=%s', [r, CS(B.Canvas.Pixels[0, 10]), CS(B.Canvas.Pixels[15, 25])]));
      B.Canvas.Brush.Style := bsSolid;
      B.Canvas.Brush.Bitmap := nil;
      { the same canvas-drawn bitmap, drawn instead of used as a brush }
      Pat.Canvas.Brush.Color := clBlue; Pat.Canvas.FillRect(0, 0, 8, 8);
      B.Canvas.Draw(32, 30, Pat);
      L('CANVAS draw canvas-drawn bitmap (35,33)=' + CS(B.Canvas.Pixels[35, 33]) + ' (blue=FF0000)');
      { a bitmap that was loaded from pixel data, not drawn on }
      II := TLazIntfImage.Create(0, 0, [riqfRGB]);
      II.SetSize(8, 8);
      for k := 0 to 7 do for r := 0 to 7 do
        if k < 4 then II.Colors[k, r] := colBlue else II.Colors[k, r] := colRed;
      Pat2 := TBitmap.Create; Pat2.LoadFromIntfImage(II);
      L('CANVAS loaded bitmap own pixels (1,1)=' + CS(Pat2.Canvas.Pixels[1, 1]) + ' (6,1)=' + CS(Pat2.Canvas.Pixels[6, 1]));
      B.Canvas.Draw(20, 30, Pat2);
      L('CANVAS draw loaded bitmap (21,33)=' + CS(B.Canvas.Pixels[21, 33]) + ' (26,33)=' + CS(B.Canvas.Pixels[26, 33]) + ' (blue=FF0000 red=0000FF)');
      II.Free;
      II := TLazIntfImage.Create(0, 0, [riqfRGB, riqfAlpha]);
      II.SetSize(8, 8);
      for k := 0 to 7 do for r := 0 to 7 do
        if k < 4 then II.Colors[k, r] := FPColor($FFFF, 0, 0, $8000) else II.Colors[k, r] := FPColor(0, 0, $FFFF, 0);
      Pat3 := TBitmap.Create; Pat3.LoadFromIntfImage(II);
      B.Canvas.Brush.Color := clWhite; B.Canvas.FillRect(0, 20, 8, 28);
      B.Canvas.Draw(0, 20, Pat3);
      L('CANVAS draw alpha bitmap half-red(1,23)=' + CS(B.Canvas.Pixels[1, 23]) + ' transparent-blue(6,23)=' + CS(B.Canvas.Pixels[6, 23]));
      Pat3.Free;
      B.Canvas.Brush.Bitmap := Pat2; B.Canvas.FillRect(0, 0, 16, 8);
      L('CANVAS pattern loaded bitmap (1,3)=' + CS(B.Canvas.Pixels[1, 3]) + ' (5,3)=' + CS(B.Canvas.Pixels[5, 3]) + ' (9,3)=' + CS(B.Canvas.Pixels[9, 3]) + ' (13,3)=' + CS(B.Canvas.Pixels[13, 3]));
      B.Canvas.Brush.Bitmap := nil;
      { a fresh two-colour canvas-drawn bitmap (no cached brush) }
      Pat3 := TBitmap.Create; Pat3.SetSize(8, 8);
      Pat3.Canvas.Brush.Color := clBlue; Pat3.Canvas.FillRect(0, 0, 8, 8);
      Pat3.Canvas.Brush.Color := clRed; Pat3.Canvas.FillRect(0, 0, 4, 8);
      B.Canvas.Brush.Bitmap := Pat3; B.Canvas.FillRect(16, 10, 32, 18);
      L('CANVAS pattern fresh 2colour (17,13)=' + CS(B.Canvas.Pixels[17, 13]) + ' (21,13)=' + CS(B.Canvas.Pixels[21, 13]) + ' (25,13)=' + CS(B.Canvas.Pixels[25, 13]) + ' (29,13)=' + CS(B.Canvas.Pixels[29, 13]));
      B.Canvas.FillRect(3, 21, 13, 27);
      L('CANVAS pattern origin (3,22)=' + CS(B.Canvas.Pixels[3, 22]) + ' (4,22)=' + CS(B.Canvas.Pixels[4, 22]) + ' (7,22)=' + CS(B.Canvas.Pixels[7, 22]) + ' (8,22)=' + CS(B.Canvas.Pixels[8, 22]) + ' (12,22)=' + CS(B.Canvas.Pixels[12, 22]));
      B.Canvas.Brush.Bitmap := nil;
      Pat3.Free; Pat2.Free; II.Free; Pat.Free;
    end
    else if What = 'fillrgn' then
    begin
      B.Canvas.Brush.Color := clRed; B.Canvas.FillRect(0, 0, 2, 2);
      a := CreateEllipticRgn(10, 10, 30, 30); br := CreateSolidBrush(clLime);
      FillRgn(B.Canvas.Handle, a, br);
      L(Format('CANVAS fillrgn centre(20,20)=%s corner(11,11)=%s (lime=00FF00, corner white expected)', [CS(B.Canvas.Pixels[20, 20]), CS(B.Canvas.Pixels[11, 11])]));
      DeleteObject(a); DeleteObject(br);
      a := CreateRectRgn(0, 32, 4, 36); bb := CreateRectRgn(30, 32, 34, 36); CombineRgn(a, a, bb, RGN_OR);
      br := CreateSolidBrush(clBlue);
      FillRgn(B.Canvas.Handle, a, br);
      B.Canvas.FillRect(36, 0, 40, 4);
      L(Format('CANVAS fillrgn two-rects left(1,33)=%s gap(15,33)=%s right(31,33)=%s brush-after(37,1)=%s (red expected)', [CS(B.Canvas.Pixels[1, 33]), CS(B.Canvas.Pixels[15, 33]), CS(B.Canvas.Pixels[31, 33]), CS(B.Canvas.Pixels[37, 1])]));
      DeleteObject(a); DeleteObject(bb); DeleteObject(br);
    end
    else if What = 'ellipse' then
    begin
      B.Canvas.Brush.Color := clRed;
      B.Canvas.FillRect(20, 0, 24, 4);
      B.Canvas.Ellipse(5, 10, 6, 18);
      B.Canvas.FillRect(30, 0, 34, 4);
      L(Format('CANVAS fill-before-1px-ellipse=%s fill-after=%s', [CS(B.Canvas.Pixels[21, 1]), CS(B.Canvas.Pixels[31, 1])]));
      B.Canvas.Pen.Color := clBlue;
      B.Canvas.Ellipse(12, 10, 13, 18);
      B.Canvas.Ellipse(30, 30, 20, 20);
      B.Canvas.Ellipse(2, 30, 10, 31);
      B.Canvas.FillRect(36, 0, 40, 4);
      L(Format('CANVAS 1px-ellipse on(12,13)=%s reversed centre(25,25)=%s reversed outside(20,20)=%s flat(5,30)=%s fill-after-all=%s', [CS(B.Canvas.Pixels[12, 13]), CS(B.Canvas.Pixels[25, 25]), CS(B.Canvas.Pixels[20, 20]), CS(B.Canvas.Pixels[5, 30]), CS(B.Canvas.Pixels[37, 1])]));
    end
    else if What = 'rrect' then
    begin
      B.Canvas.Brush.Color := clRed; B.Canvas.Pen.Color := clBlue;
      B.Canvas.RoundRect(2, 2, 18, 18, 8, 8);
      L(Format('RRECT plain centre(10,10)=%s corner(2,2)=%s edge(2,10)=%s outside(18,18)=%s', [CS(B.Canvas.Pixels[10, 10]), CS(B.Canvas.Pixels[2, 2]), CS(B.Canvas.Pixels[2, 10]), CS(B.Canvas.Pixels[18, 18])]));
      B.Canvas.RoundRect(38, 18, 22, 2, 8, 8);
      L(Format('RRECT reversed centre(30,10)=%s corner(22,2)=%s edge(22,10)=%s', [CS(B.Canvas.Pixels[30, 10]), CS(B.Canvas.Pixels[22, 2]), CS(B.Canvas.Pixels[22, 10])]));
      B.Canvas.RoundRect(2, 22, 38, 38, 100, 100);
      L(Format('RRECT huge-radius centre(20,30)=%s near-corner(4,24)=%s left-mid(2,30)=%s top-mid(20,22)=%s outside(38,38)=%s', [CS(B.Canvas.Pixels[20, 30]), CS(B.Canvas.Pixels[4, 24]), CS(B.Canvas.Pixels[2, 30]), CS(B.Canvas.Pixels[20, 22]), CS(B.Canvas.Pixels[38, 38])]));
      B.Canvas.FillRect(0, 0, 2, 2);
      L('RRECT fill-after=' + CS(B.Canvas.Pixels[0, 0]));
    end
    else if What = 'rev' then
    begin
      for k := 0 to 5 do begin B.Canvas.Brush.Color := RGBToColor(k * 40, 0, 0); B.Canvas.FillRect(k, 0, k + 1, 2); end;
      B.Canvas.CopyRect(Rect(1, 0, 6, 2), B.Canvas, Rect(0, 0, 5, 2));
      S := ''; for k := 0 to 5 do S := S + IntToStr(Red(B.Canvas.Pixels[k, 0])) + ' ';
      L('REV selfcopy shift-right row=' + S + '(0 0 40 80 120 160 expected)');
      B.Canvas.Brush.Color := clRed; B.Canvas.FillRect(20, 20, 24, 24);
      L('REV selfcopy: fill after (21,21)=' + CS(B.Canvas.Pixels[21, 21]));
      Wipe;
      for k := 0 to 5 do begin B.Canvas.Brush.Color := RGBToColor(k * 40, 0, 0); B.Canvas.FillRect(k, 0, k + 1, 2); end;
      S := ''; for k := 0 to 5 do S := S + IntToStr(Red(B.Canvas.Pixels[k, 0])) + ' ';
      L('REV 1px column fills row=' + S + '(0 40 80 120 160 200 expected)');
      B.Canvas.CopyRect(Rect(10, 10, 15, 12), B.Canvas, Rect(0, 0, 5, 2));
      S := ''; for k := 10 to 14 do S := S + IntToStr(Red(B.Canvas.Pixels[k, 10])) + ' ';
      L('REV selfcopy non-overlapping row=' + S + '(0 40 80 120 160 expected)');
      Wipe;
      Pat := TBitmap.Create; Pat.SetSize(8, 8); Pat.Canvas.Brush.Color := clBlue; Pat.Canvas.FillRect(0, 0, 8, 8);
      StretchBlt(B.Canvas.Handle, 10, 10, 4, 4, Pat.Canvas.Handle, 0, 0, 0, 4, SRCCOPY);
      B.Canvas.Brush.Color := clRed; B.Canvas.FillRect(20, 20, 24, 24);
      L('REV zero-src-extent: fill after (21,21)=' + CS(B.Canvas.Pixels[21, 21]) + ' blit area ' + NW(8, 8, 16, 16));
      StretchBlt(B.Canvas.Handle, 10, 10, 0, 4, Pat.Canvas.Handle, 0, 0, 4, 4, SRCCOPY);
      B.Canvas.FillRect(26, 20, 30, 24);
      L('REV zero-dst-extent: fill after (27,21)=' + CS(B.Canvas.Pixels[27, 21]));
      Wipe;
      B.Canvas.Pen.Mode := pmNop; B.Canvas.Line(0, 39, 5, 39);
      B.Canvas.Draw(30, 30, Pat);
      L('REV draw bitmap after pmNop line (33,33)=' + CS(B.Canvas.Pixels[33, 33]) + ' nop line (2,39)=' + CS(B.Canvas.Pixels[2, 39]));
      a := CreateRectRgn(0, 30, 4, 34); br := CreateSolidBrush(clLime);
      B.Canvas.Line(0, 39, 5, 39);
      FillRgn(B.Canvas.Handle, a, br);
      L('REV fillrgn after pmNop line (1,31)=' + CS(B.Canvas.Pixels[1, 31]));
      DeleteObject(a); DeleteObject(br);
      Wipe;
      a := CreateRectRgn(5, 30, 9, 34);
      L('REV fillrgn null brush result=' + BoolToStr(FillRgn(B.Canvas.Handle, a, GetStockObject(NULL_BRUSH)), True) + ' (6,31)=' + CS(B.Canvas.Pixels[6, 31]));
      DeleteObject(a);
      Wipe;
      H := B.Canvas.Handle;
      SetBkColor(H, clWhite); MoveToEx(H, 4, 4, nil); k := SaveDC(H);
      SetBkColor(H, clRed); MoveToEx(H, 20, 20, nil); RestoreDC(H, k);
      P := Point(-1, -1); MoveToEx(H, 0, 0, @P);
      L(Format('REV restoredc bk=%s penpos=%d,%d', [CS(GetBkColor(H)), P.X, P.Y]));
      Wipe; H := B.Canvas.Handle;
      SetBkColor(H, clRed); RR := Rect(10, 10, 10, 20); ExtTextOut(H, 10, 10, ETO_OPAQUE, @RR, nil, 0, nil);
      L('REV eto empty rect (10,10,10,20): ' + NW(6, 6, 14, 24));
      Wipe; H := B.Canvas.Handle;
      SetBkColor(H, clRed); RR := Rect(10, 10, 11, 20); ExtTextOut(H, 10, 10, ETO_OPAQUE, @RR, nil, 0, nil);
      L('REV eto 1px rect (10,10,11,20): ' + NW(6, 6, 14, 24));
      Wipe; H := B.Canvas.Handle;
      B.Canvas.Pen.Style := psDot; B.Canvas.Line(30, 0, 39, 0); 
      SetBkColor(H, clRed); RR := Rect(10, 10, 11, 20); ExtTextOut(H, 10, 10, ETO_OPAQUE, @RR, nil, 0, nil);
      L('REV eto 1px rect with dotted pen selected: ' + NW(6, 6, 14, 24));
      Wipe; H := B.Canvas.Handle;
      SetBkColor(H, clRed); SetBkMode(H, TRANSPARENT); SetTextColor(H, clRed);
      ExtTextOut(H, 2, 2, ETO_OPAQUE, nil, 'M', 1, nil);
      r := 0; for k := 0 to 39 do if B.Canvas.Pixels[k, 3] = clRed then Inc(r);
      L(Format('REV eto opaque nil rect with text: full-red pixels in row 3 = %d', [r]));
      Wipe; H := B.Canvas.Handle;
      SelectObject(H, GetStockObject(NULL_BRUSH)); SetBkMode(H, OPAQUE); SetBkColor(H, clLime); SetTextColor(H, clBlack);
      TextOut(H, 10, 10, 'M', 1);
      r := 0; for k := 0 to 39 do if B.Canvas.Pixels[k, 11] = clLime then Inc(r);
      L(Format('REV opaque text with null brush: lime pixels in row 11 = %d', [r]));
      Wipe;
      Pat3 := TBitmap.Create; Pat3.SetSize(8, 8); Pat3.Canvas.Brush.Color := clBlue; Pat3.Canvas.FillRect(0, 0, 8, 8);
      B.Canvas.Draw(20, 20, Pat3);
      L('REV blit edges: ' + NW(0, 0, 39, 39) + ' (20,20)=' + CS(B.Canvas.Pixels[20, 20]) + ' (27,27)=' + CS(B.Canvas.Pixels[27, 27]) + ' (20,24)=' + CS(B.Canvas.Pixels[20, 24]) + ' (28,24)=' + CS(B.Canvas.Pixels[28, 24]));
      Wipe;
      B.Canvas.StretchDraw(Rect(10, 10, 26, 26), Pat3);
      L('REV stretch blit 8 to 16: ' + NW(0, 0, 39, 39) + ' (10,10)=' + CS(B.Canvas.Pixels[10, 10]) + ' (25,25)=' + CS(B.Canvas.Pixels[25, 25]));
      Pat3.Free;
      Wipe; B.Canvas.Brush.Color := clRed; B.Canvas.FillRect(10, 10, 10, 20);
      L('REV fillrect empty (10,10,10,20): ' + NW(0, 0, 39, 39));
      Wipe; B.Canvas.Brush.Color := clRed; B.Canvas.FillRect(10, 10, 11, 20);
      L('REV fillrect 1px wide (10,10,11,20): ' + NW(0, 0, 39, 39));
      Wipe; B.Canvas.Brush.Color := clRed; B.Canvas.FillRect(10, 10, 20, 11);
      L('REV fillrect 1px high (10,10,20,11): ' + NW(0, 0, 39, 39));
      Wipe; B.Canvas.Brush.Color := clRed; B.Canvas.FillRect(20, 20, 10, 10);
      L('REV fillrect reversed (20,20,10,10): ' + NW(0, 0, 39, 39));
      Wipe; B.Canvas.Pen.Style := psDot; B.Canvas.Line(30, 0, 39, 0); B.Canvas.Brush.Color := clRed; B.Canvas.FillRect(10, 10, 11, 20);
      L('REV fillrect 1px wide, dotted pen selected: ' + NW(0, 5, 39, 39));
      Wipe; B.Canvas.Brush.Color := clRed; B.Canvas.FillRect(10, 10, 20, 20);
      r := 0; for k := 8 to 22 do if B.Canvas.Pixels[k, 15] = clRed then Inc(r);
      L(Format('REV fillrect 10x10: %s full-red in row 15 = %d', [NW(0, 0, 39, 39), r]));
      Wipe; B.Canvas.Brush.Color := clRed; B.Canvas.Pen.Color := clBlue; B.Canvas.Rectangle(10, 10, 10, 20);
      L('REV rectangle empty (10,10,10,20): ' + NW(0, 0, 39, 39));
      Wipe; B.Canvas.Brush.Color := clRed; B.Canvas.Pen.Color := clBlue; B.Canvas.Rectangle(10, 10, 11, 20);
      L('REV rectangle 1px wide: ' + NW(0, 0, 39, 39));
      Wipe; H := B.Canvas.Handle;
      SetBkMode(H, OPAQUE); SetBkColor(H, clLime); SetTextColor(H, clBlack);
      RR := Rect(4, 4, 36, 30); DrawText(H, 'M', 1, RR, DT_LEFT or DT_SINGLELINE or DT_NOPREFIX);
      r := 0; for k := 0 to 39 do if B.Canvas.Pixels[k, 6] = clLime then Inc(r);
      L(Format('REV DrawText opaque, bk colour set lime: lime pixels in row 6 = %d', [r]));
      Wipe;
      Pat3 := TBitmap.Create; Pat3.SetSize(40, 40);
      H2 := CreateCompatibleDC(0); SelectObject(H2, Pat3.Handle);
      br := CreateSolidBrush(clYellow); a := SelectObject(H2, br);
      RR := Rect(0, 0, 40, 40); FillRect(H2, RR, GetStockObject(WHITE_BRUSH));
      SetBkMode(H2, OPAQUE); SetTextColor(H2, clRed);
      RR := Rect(4, 4, 36, 30); DrawText(H2, 'M', 1, RR, DT_LEFT or DT_SINGLELINE or DT_NOPREFIX);
      TextOut(H2, 4, 22, 'M', 1);
      SelectObject(H2, a); DeleteObject(br); DeleteDC(H2);
      B.Canvas.Draw(0, 0, Pat3); Pat3.Free;
      S := ''; for k := 4 to 9 do S := S + CS(B.Canvas.Pixels[k, 5]) + ' ';
      L('REV raw DC, opaque, bk colour never set, yellow brush: DrawText row 5 x4..9 = ' + S);
      S := ''; for k := 4 to 9 do S := S + CS(B.Canvas.Pixels[k, 23]) + ' ';
      L('REV raw DC, same: TextOut row 23 x4..9 = ' + S);
      Wipe; H := B.Canvas.Handle;
      k := SaveDC(H);
      L(Format('REV restoredc invalid: saved=%d  (0)=%s (-2)=%s (saved+1)=%s then (-1)=%s again (-1)=%s', [k, BoolToStr(RestoreDC(H, 0), True), BoolToStr(RestoreDC(H, -2), True), BoolToStr(RestoreDC(H, k + 1), True), BoolToStr(RestoreDC(H, -1), True), BoolToStr(RestoreDC(H, -1), True)]));
      Wipe;
      B.Canvas.Brush.Color := clRed; B.Canvas.FillRect(0, 0, 12, 4);
      B.Canvas.Brush.Color := clBlue; B.Canvas.FillRect(2, 0, 4, 4);
      B.Canvas.CopyRect(Rect(20, 0, 22, 4), B.Canvas, Rect(2, 0, 4, 4));
      S := ''; for k := 18 to 23 do S := S + CS(B.Canvas.Pixels[k, 1]) + ' ';
      L('REV selfcopy 1:1 two blue columns from red surround, x18..23 = ' + S);
      B.Canvas.CopyRect(Rect(20, 10, 24, 14), B.Canvas, Rect(2, 0, 4, 4));
      S := ''; for k := 18 to 25 do S := S + CS(B.Canvas.Pixels[k, 11]) + ' ';
      L('REV selfcopy stretch 2 to 4 columns, x18..25 = ' + S);
      Pat3 := TBitmap.Create; Pat3.SetSize(12, 4);
      Pat3.Canvas.Brush.Color := clRed; Pat3.Canvas.FillRect(0, 0, 12, 4);
      Pat3.Canvas.Brush.Color := clBlue; Pat3.Canvas.FillRect(2, 0, 4, 4);
      B.Canvas.CopyRect(Rect(20, 20, 24, 24), Pat3.Canvas, Rect(2, 0, 4, 4));
      S := ''; for k := 18 to 25 do S := S + CS(B.Canvas.Pixels[k, 21]) + ' ';
      L('REV other-bitmap stretch 2 to 4 columns, x18..25 = ' + S);
      Pat3.Free;
      Wipe;
      B.Canvas.Brush.Color := clYellow; B.Canvas.Ellipse(20, 10, 10, 30);
      L('REV ellipse reversed x (20,10,10,30): ' + NW(0, 0, 39, 39));
      Wipe; B.Canvas.Brush.Color := clYellow; B.Canvas.Ellipse(10, 10, 20, 30);
      L('REV ellipse ordered (10,10,20,30): ' + NW(0, 0, 39, 39));
      Wipe; B.Canvas.Brush.Color := clYellow; B.Canvas.Ellipse(10, 10, 10, 30);
      L('REV ellipse equal x (10,10,10,30): ' + NW(0, 0, 39, 39));
      Wipe; B.Canvas.Brush.Color := clYellow; B.Canvas.Pen.Style := psClear; B.Canvas.Ellipse(10, 10, 11, 30);
      L('REV ellipse 1px wide, clear pen, solid brush: ' + NW(0, 0, 39, 39));
      Wipe; B.Canvas.Brush.Color := clYellow; B.Canvas.Ellipse(10, 10, 11, 30);
      L('REV ellipse 1px wide, pen: ' + NW(0, 0, 39, 39));
      Wipe; B.Canvas.Brush.Color := clYellow; B.Canvas.RoundRect(2, 2, 18, 18, 0, 8);
      L('REV roundrect rx=0 ry=8: ' + NW(0, 0, 39, 39) + ' corners ' + CS(B.Canvas.Pixels[2, 2]) + ' ' + CS(B.Canvas.Pixels[17, 2]) + ' ' + CS(B.Canvas.Pixels[2, 17]) + ' ' + CS(B.Canvas.Pixels[17, 17]) + ' inner(15,15)=' + CS(B.Canvas.Pixels[15, 15]));
      Wipe;
      Pat3 := TBitmap.Create; Pat3.SetSize(8, 8);
      Pat3.Canvas.Brush.Color := clBlue; Pat3.Canvas.FillRect(0, 0, 8, 8);
      Pat3.Canvas.Brush.Color := clFuchsia; Pat3.Canvas.FillRect(0, 0, 4, 8);
      Pat3.TransparentColor := clFuchsia; Pat3.Transparent := True;
      B.Canvas.Draw(0, 0, Pat3);
      L('REV masked bitmap on bitmap: transparent(1,1)=' + CS(B.Canvas.Pixels[1, 1]) + ' blue(6,1)=' + CS(B.Canvas.Pixels[6, 1]));
      II := Pat3.CreateIntfImage;
      L(Format('REV masked diag: maskhandle=%s masked=%s intf(1,1)=%.4x,%.4x,%.4x masked(1,1)=%s masked(6,1)=%s hasmask=%s', [BoolToStr(Pat3.MaskHandleAllocated, True), BoolToStr(Pat3.Masked, True),
        II.Colors[1, 1].Red, II.Colors[1, 1].Green, II.Colors[1, 1].Blue, BoolToStr(II.Masked[1, 1], True), BoolToStr(II.Masked[6, 1], True), BoolToStr(II.HasMask, True)]));
      II.Free;
      Pat3.Free; Pat.Free;
      H2 := GetDC(0);
      L(Format('REV GetDC(0) HORZRES=%d VERTRES=%d  DC=0 HORZRES=%d', [GetDeviceCaps(H2, HORZRES), GetDeviceCaps(H2, VERTRES), GetDeviceCaps(0, HORZRES)]));
      ReleaseDC(0, H2);
      SL := TStringList.Create;
      FillChar(LF, SizeOf(LF), 0); LF.lfCharSet := DEFAULT_CHARSET; LF.lfFaceName := 'DejaVu Sans Mono';
      EnumFontFamiliesEx(B.Canvas.Handle, @LF, @RevFontCB, PtrInt(SL), 0);
      SL.Sort; L('REV enum DejaVu Sans Mono: ' + SL.CommaText);
      SL.Clear; LF.lfFaceName := 'DejaVu Serif';
      EnumFontFamiliesEx(B.Canvas.Handle, @LF, @RevFontCB, PtrInt(SL), 0);
      SL.Sort; L('REV enum DejaVu Serif: ' + SL.CommaText);
      SL.Free;
      Wipe;
      a := CreateRectRgn(5, 30, 9, 34);
      B.Canvas.Brush.Color := clAqua; B.Canvas.FillRect(0, 0, 1, 1);
      L('REV fillrgn brush 0 (last: qt5 crashes) result=' + BoolToStr(FillRgn(B.Canvas.Handle, a, 0), True) + ' (6,31)=' + CS(B.Canvas.Pixels[6, 31]));
      DeleteObject(a);
    end
    else if What = 'dash' then
    begin
      B.Canvas.Pen.Color := clRed; B.Canvas.Pen.Style := psDash; B.Canvas.Pen.Width := 3;
      B.Canvas.Line(0, 10, 40, 10);
      S := '';
      for r := 0 to 39 do if B.Canvas.Pixels[r, 10] = clRed then S := S + '#' else S := S + '.';
      L('DASH width3 psDash row=' + S);
      B.Canvas.Pen.Width := 1;
      B.Canvas.Line(0, 20, 40, 20);
      S := '';
      for r := 0 to 39 do if B.Canvas.Pixels[r, 20] = clRed then S := S + '#' else S := S + '.';
      L('DASH width1 psDash row=' + S);
      br := ExtCreatePen(PS_GEOMETRIC or PS_SOLID, 3, Default(TLogBrush), 0, nil);
      FillChar(LF, SizeOf(LF), 0);
      L('DASH ExtCreatePen ok=' + BoolToStr(br <> 0, True));
      DeleteObject(br);
      B.Canvas.Pen.Style := psSolid; B.Canvas.Pen.Color := clBtnFace; B.Canvas.Line(0, 30, 10, 30);
      L('DASH system colour pen(5,30)=' + CS(B.Canvas.Pixels[5, 30]) + ' clBtnFace=' + CS(ColorToRGB(clBtnFace)));
    end
    else if What = 'clip' then
    begin
      SaveDC(H);
      IntersectClipRect(H, 0, 0, 10, 10);
      L(Format('CLIP RectVisible inside(2..8)=%s partial(8..20)=%s empty-rect=%s touching(10..20)=%s', [
        BoolToStr(RectVisible(H, Rect(2, 2, 8, 8)), True), BoolToStr(RectVisible(H, Rect(8, 8, 20, 20)), True),
        BoolToStr(RectVisible(H, Rect(5, 5, 5, 9)), True), BoolToStr(RectVisible(H, Rect(10, 10, 20, 20)), True)]));
      ExcludeClipRect(H, 0, 0, 5, 10);
      L(Format('CLIP RectVisible in-excluded(1..4)=%s across(3..7)=%s', [
        BoolToStr(RectVisible(H, Rect(1, 1, 4, 4)), True), BoolToStr(RectVisible(H, Rect(3, 3, 7, 7)), True)]));
      RestoreDC(H, -1);
      SaveDC(H);
      IntersectClipRect(H, 0, 0, 10, 10);
      L('CLIP RectVisible(20..30) with clip 0..10 = ' + BoolToStr(RectVisible(H, Rect(20, 20, 30, 30)), True));
      r := IntersectClipRect(H, 20, 20, 30, 30);
      B.Canvas.Brush.Color := clGreen; B.Canvas.FillRect(0, 0, 40, 40);
      RestoreDC(H, -1);
      L(Format('CLIP disjoint-intersect result=%d pixel(5,5)=%s pixel(25,25)=%s (white expected)', [r, CS(B.Canvas.Pixels[5, 5]), CS(B.Canvas.Pixels[25, 25])]));
    end
    else if What = 'clipx' then
    begin
      SaveDC(H);
      r := ExcludeClipRect(H, 0, 0, 40, 40);
      B.Canvas.Brush.Color := clBlue; B.Canvas.FillRect(0, 0, 40, 40);
      RestoreDC(H, -1);
      L(Format('CLIP exclude-all result=%d pixel(5,5)=%s (white expected)', [r, CS(B.Canvas.Pixels[5, 5])]));
      B.Canvas.Brush.Color := clRed; B.Canvas.FillRect(36, 36, 40, 40);
      IntersectClipRect(H, 0, 0, 10, 10); IntersectClipRect(H, 20, 20, 30, 30);
      B.Canvas.FillRect(0, 0, 40, 40);
      SelectClipRgn(H, 0);
      B.Canvas.Brush.Color := clLime; B.Canvas.FillRect(30, 0, 34, 4);
      L(Format('CLIP after-restore(37,37)=%s empty-clip-fill(5,5)=%s after-SelectClipRgn(0)(31,1)=%s', [CS(B.Canvas.Pixels[37, 37]), CS(B.Canvas.Pixels[5, 5]), CS(B.Canvas.Pixels[31, 1])]));
    end
    else if What = 'org' then
    begin
      SetWindowOrgEx(H, -5, -5, nil);
      SetWindowOrgEx(H, -10, -10, nil);
      GetWindowOrgEx(H, @P);
      B.Canvas.Brush.Color := clRed; B.Canvas.FillRect(0, 0, 2, 2);
      SetWindowOrgEx(H, 0, 0, nil);
      L(Format('ORG twice get=%d,%d at(10,10)=%s at(15,15)=%s at(5,5)=%s', [P.X, P.Y, CS(B.Canvas.Pixels[10, 10]), CS(B.Canvas.Pixels[15, 15]), CS(B.Canvas.Pixels[5, 5])]));
      SetWindowOrgEx(H, -5, -5, nil); MoveWindowOrgEx(H, 5, 5); GetWindowOrgEx(H, @P);
      r := P.X; MoveWindowOrgEx(H, -5, -5); GetWindowOrgEx(H, @P);
      SetWindowOrgEx(H, 3, 4, @rc.TopLeft); GetWindowOrgEx(H, @rc.BottomRight);
      SetWindowOrgEx(H, 0, 0, nil);
      B.Canvas.Brush.Color := clBlue; B.Canvas.FillRect(30, 30, 32, 32);
      L(Format('ORG set(-5) move(5)=%d move(-5)=%d old-of-set=%d,%d get-after-set(3,4)=%d,%d back-to-0 fill(30,30)=%s', [r, P.X, rc.Left, rc.Top, rc.Right, rc.Bottom, CS(B.Canvas.Pixels[30, 30])]));
    end
    else if What = 'bkcolor' then
    begin
      B.Canvas.Brush.Color := clRed;
      SetBkColor(B.Canvas.Handle, clBlue);
      B.Canvas.FillRect(0, 0, 4, 4);
      L('CANVAS fill with red brush after SetBkColor(blue)=' + CS(B.Canvas.Pixels[1, 1]) + ' (red=0000FF)');
      rc := Rect(0, 10, 6, 16);
      ExtTextOut(B.Canvas.Handle, 0, 10, ETO_OPAQUE, @rc, nil, 0, nil);
      L(Format('CANVAS GetBkColor=%s eto-opaque(2,12)=%s edge(5,15)=%s outside(6,16)=%s (blue=FF0000)', [CS(GetBkColor(B.Canvas.Handle)), CS(B.Canvas.Pixels[2, 12]), CS(B.Canvas.Pixels[5, 15]), CS(B.Canvas.Pixels[6, 16])]));
      B.Canvas.FillRect(8, 0, 12, 4);
      L('CANVAS brush fill after eto=' + CS(B.Canvas.Pixels[9, 1]) + ' brush.color=' + CS(B.Canvas.Brush.Color));
      br := GetStockObject(WHITE_BRUSH);
      SelectObject(B.Canvas.Handle, br);
      SetBkColor(B.Canvas.Handle, clLime);
      rc := Rect(20, 0, 24, 4);
      LCLIntf.FillRect(B.Canvas.Handle, rc, br);
      L('CANVAS stock white brush fill after SetBkColor(lime)=' + CS(B.Canvas.Pixels[21, 1]));
      B.Canvas.Brush.Color := clYellow; B.Canvas.Font.Color := clBlack;
      B.Canvas.TextOut(14, 20, 'M');
      L('CANVAS TextOut with yellow brush bg(14,20)=' + CS(B.Canvas.Pixels[14, 20]) + ' (yellow=00FFFF)');
      B.Canvas.Brush.Style := bsClear;
      B.Canvas.TextOut(0, 26, 'M');
      L('CANVAS TextOut with clear brush bg(0,26)=' + CS(B.Canvas.Pixels[0, 26]) + ' (white)');
    end
    else if What = 'font' then
    begin
      L('FONT Screen.Fonts.Count>0 = ' + BoolToStr(Screen.Fonts.Count > 0, True));
      B.Canvas.Font.Style := [fsUnderline, fsStrikeOut];
      B.Canvas.TextWidth('x');
      FillChar(LF, SizeOf(LF), 0);
      r := GetObject(B.Canvas.Font.Reference.Handle, SizeOf(LF), @LF);
      L(Format('FONT GetObject size=%d underline=%d strikeout=%d', [r, LF.lfUnderline, LF.lfStrikeOut]));
      FillChar(TM, SizeOf(TM), 0);
      GetTextMetrics(B.Canvas.Handle, TM);
      L(Format('FONT TextMetric underlined=%d struckout=%d height>0=%s pitchfamily>0=%s', [TM.tmUnderlined, TM.tmStruckOut,
        BoolToStr(TM.tmHeight > 0, True), BoolToStr(TM.tmPitchAndFamily > 0, True)]));
      L(Format('FONT pitchfamily proportional=%d weight=%d', [TM.tmPitchAndFamily, TM.tmWeight]));
      B.Canvas.Font.Name := 'Monospace'; B.Canvas.Font.Style := []; B.Canvas.TextWidth('x');
      FillChar(TM, SizeOf(TM), 0); GetTextMetrics(B.Canvas.Handle, TM);
      FillChar(LF, SizeOf(LF), 0); GetObject(B.Canvas.Font.Reference.Handle, SizeOf(LF), @LF);
      L(Format('FONT monospace pitchfamily=%d underlined=%d weight=%d lfWeight=%d lfUnderline=%d wi=%d wM=%d', [TM.tmPitchAndFamily, TM.tmUnderlined, TM.tmWeight, LF.lfWeight, LF.lfUnderline, B.Canvas.TextWidth('i'), B.Canvas.TextWidth('M')]));
      L('FONT Screen.Fonts has a Sans/DejaVu family = ' + BoolToStr((Screen.Fonts.IndexOf('DejaVu Sans') >= 0) or (Screen.Fonts.IndexOf('Sans') >= 0) or (Screen.Fonts.IndexOf('Liberation Sans') >= 0), True));
    end
    else
      L('unknown canvas probe ' + What);
  finally
    B.Free;
  end;
end;

procedure TMain.Probe;
var
  cap: TLCLCapability;
  S: string;
  R: TRect;
  P: TPoint;
  i: Integer;
  b1, b2: Boolean;
begin
  Settle(300);
  L('--- P-CAPS');
  S := '';
  for cap := Low(TLCLCapability) to High(TLCLCapability) do
    S := S + GetEnumName(TypeInfo(TLCLCapability), Ord(cap)) + '=' + IntToStr(WidgetSet.GetLCLCapability(cap)) + ' ';
  L('CAPS ' + S);

  L('--- P-ENABLEWINDOW');
  b1 := EnableWindow(bt.Handle, False); b2 := EnableWindow(bt.Handle, True);
  L(Format('ENABLEWINDOW disable-an-enabled=%s enable-a-disabled=%s', [BoolToStr(b1, True), BoolToStr(b2, True)]));

  L('--- P-SCREEN');
  L(Format('SCREEN monitors=%d primary=%s size=%dx%d desktop=%s workarea=%s', [Screen.MonitorCount,
    BoolToStr(Screen.PrimaryMonitor <> nil, True), Screen.Width, Screen.Height, RS(Screen.DesktopRect), RS(Screen.WorkAreaRect)]));
  L(Format('SCREEN virtual=%dx%d cymenu=%d cxvscroll=%d cyhscroll=%d', [GetSystemMetrics(SM_CXVIRTUALSCREEN),
    GetSystemMetrics(SM_CYVIRTUALSCREEN), GetSystemMetrics(SM_CYMENU), GetSystemMetrics(SM_CXVSCROLL), GetSystemMetrics(SM_CYHSCROLL)]));

  L('--- P-WINDOWRECT (no window manager)');
  GetWindowRect(bt.Handle, R); P := bt.ClientToScreen(Point(0, 0));
  L(Format('WINDOWRECT button rect-minus-clienttoscreen=%d,%d size=%dx%d', [R.Left - P.X, R.Top - P.Y, R.Right - R.Left, R.Bottom - R.Top]));

  L('--- P-SORTED');
  lbs.Sorted := True; lbs.Items.Add('b'); lbs.Items.Add('c'); lbs.Items.Add('a');
  L('SORTED listbox=' + lbs.Items.CommaText);
  cmbs.Sorted := True; cmbs.Items.Add('b'); cmbs.Items.Add('c'); cmbs.Items.Add('a');
  L('SORTED combo=' + cmbs.Items.CommaText);

  L('--- P-LISTBOX');
  Settle(200);
  L(Format('LISTBOX initial ItemIndex=%d', [lb.ItemIndex]));
  lb.ItemIndex := 1; Settle(100); lb.ItemIndex := -1; Settle(100);
  L(Format('LISTBOX after set 1 then -1 ItemIndex=%d', [lb.ItemIndex]));

  L('--- P-MEMO');
  memo.Text := '0123456789'; memo.SelStart := 2; memo.SelLength := 3; Settle(100);
  L(Format('MEMO SelStart=%d SelLength=%d SelText=%s', [memo.SelStart, memo.SelLength, memo.SelText]));

  L('--- P-CHECKBOX (programmatic)');
  NChange := 0; cb.Checked := True; Settle(150);
  L(Format('CHECKBOX Checked:=True changes=%d', [NChange]));
  NChange := 0; cb3.State := cbGrayed; Settle(150);
  L(Format('CHECKBOX State:=cbGrayed changes=%d state=%d', [NChange, Ord(cb3.State)]));

  L('--- P-COMBO (programmatic)');
  NChange := 0; NSelect := 0; cmb.ItemIndex := 2; Settle(150);
  L(Format('COMBO ItemIndex:=2 changes=%d selects=%d idx=%d', [NChange, NSelect, cmb.ItemIndex]));

  L('--- P-LISTVIEW (programmatic)');
  lv.Items[0].Selected := True; Settle(150);
  lv.Items[1].Selected := True; Settle(150);
  L(Format('LISTVIEW after select 0 then 1: sel0=%s sel1=%s selcount=%d', [BoolToStr(lv.Items[0].Selected, True), BoolToStr(lv.Items[1].Selected, True), lv.SelCount]));
  lv.Items[2].Checked := True; Settle(150);
  for i := 0 to 2 do
  begin
    R := lv.Items[i].DisplayRect(drBounds);
    L(Format('LISTVIEW item%d bounds=%s icon=%s label=%s', [i, RS(R), RS(lv.Items[i].DisplayRect(drIcon)), RS(lv.Items[i].DisplayRect(drLabel))]));
  end;

  L('--- P-TABS');
  pc.Pages[1].TabVisible := False; Settle(200);
  pc.ActivePageIndex := 2; Settle(300);
  S := '';
  for i := 0 to 2 do
    S := S + Format(' P%d=%s', [i, BoolToStr(pc.Pages[i].HandleAllocated and IsWindowVisible(pc.Pages[i].Handle), True)]);
  L(Format('TABS hidden P1, ActivePageIndex:=2 -> index=%d native-visible:%s', [pc.ActivePageIndex, S]));

end;

procedure TMain.GenChange(Sender: TObject);
begin
  Inc(NChange); L('EVT ' + TComponent(Sender).Name + ' Change');
end;

procedure TMain.GenSelect(Sender: TObject);
begin
  Inc(NSelect); L('EVT ' + TComponent(Sender).Name + ' Select');
end;

procedure TMain.GenLbSel(Sender: TObject; User: Boolean);
begin
  Inc(NSelect); L(Format('EVT %s SelectionChange user=%s idx=%d', [TComponent(Sender).Name, BoolToStr(User, True), TListBox(Sender).ItemIndex]));
end;

{ probe2: programmatic probes added for the fix phases (kept apart from 'probe' so its baseline stays comparable) }
procedure TMain.Probe2;
var
  rb1, rb2: TRadioButton;
  tb: TToggleBox;
  c2, c3: TComboBox;
  l2, l3: TListBox;
  cal: TCalendar;
  i: Integer;
  S: string;
begin
  Settle(300);
  L('--- Q-RADIO/TOGGLE (programmatic)');
  rb1 := TRadioButton.Create(Self); rb1.Parent := pparent; rb1.Name := 'rb1'; rb1.SetBounds(0, 0, 60, 20); rb1.OnChange := @GenChange;
  rb2 := TRadioButton.Create(Self); rb2.Parent := pparent; rb2.Name := 'rb2'; rb2.SetBounds(60, 0, 60, 20); rb2.OnChange := @GenChange;
  tb := TToggleBox.Create(Self); tb.Parent := Self; tb.Name := 'tb'; tb.SetBounds(580, 200, 60, 28); tb.OnChange := @GenChange;
  Settle(200);
  NChange := 0; rb1.Checked := True; Settle(150); L(Format('RADIO rb1.Checked:=True changes=%d', [NChange]));
  NChange := 0; rb2.Checked := True; Settle(150); L(Format('RADIO rb2.Checked:=True changes=%d rb1=%s rb2=%s', [NChange, BoolToStr(rb1.Checked, True), BoolToStr(rb2.Checked, True)]));
  NChange := 0; tb.Checked := True; Settle(150); L(Format('TOGGLE Checked:=True changes=%d', [NChange]));
  NChange := 0; tb.Checked := False; Settle(150); L(Format('TOGGLE Checked:=False changes=%d', [NChange]));
  NChange := 0; cb.Checked := True; Settle(100); cb.Checked := False; Settle(150); L(Format('CHECKBOX True then False changes=%d state=%d', [NChange, Ord(cb.State)]));
  NChange := 0; cb3.State := cbGrayed; Settle(100); cb3.State := cbChecked; Settle(100); cb3.State := cbUnchecked; Settle(150);
  L(Format('CHECKBOX3 grayed,checked,unchecked changes=%d state=%d', [NChange, Ord(cb3.State)]));

  L('--- Q-COMBO items (drop-down list)');
  c2 := TComboBox.Create(Self); c2.Parent := Self; c2.Name := 'c2'; c2.SetBounds(230, 320, 110, 28); c2.Style := csDropDownList;
  c2.OnChange := @GenChange; c2.OnSelect := @GenSelect;
  Settle(200);
  NChange := 0; NSelect := 0;
  L(Format('COMBO2 empty idx=%d', [c2.ItemIndex]));
  c2.Items.Add('x'); Settle(100); L(Format('COMBO2 after Add idx=%d changes=%d selects=%d', [c2.ItemIndex, NChange, NSelect]));
  c2.Items.Add('y'); c2.Items.Add('z'); Settle(100);
  c2.ItemIndex := 1; Settle(100); L(Format('COMBO2 ItemIndex:=1 idx=%d changes=%d selects=%d', [c2.ItemIndex, NChange, NSelect]));
  c2.Items[1] := 'yy'; Settle(100); L(Format('COMBO2 Items[1]:=yy idx=%d text=%s changes=%d selects=%d', [c2.ItemIndex, c2.Text, NChange, NSelect]));
  c2.Items.Delete(1); Settle(100); L(Format('COMBO2 Delete(1) idx=%d changes=%d selects=%d', [c2.ItemIndex, NChange, NSelect]));
  c2.ItemIndex := -1; Settle(100); L(Format('COMBO2 ItemIndex:=-1 idx=%d changes=%d selects=%d', [c2.ItemIndex, NChange, NSelect]));
  c2.Items.Clear; Settle(100); L(Format('COMBO2 Clear idx=%d count=%d changes=%d selects=%d', [c2.ItemIndex, c2.Items.Count, NChange, NSelect]));

  L('--- Q-COMBO items (editable)');
  c3 := TComboBox.Create(Self); c3.Parent := Self; c3.Name := 'c3'; c3.SetBounds(350, 320, 110, 28); c3.Style := csDropDown;
  c3.OnChange := @GenChange; c3.OnSelect := @GenSelect;
  Settle(200);
  NChange := 0; NSelect := 0;
  c3.Items.Add('x'); c3.Items.Add('y'); Settle(100); L(Format('COMBO3 after Add idx=%d text=[%s] changes=%d selects=%d', [c3.ItemIndex, c3.Text, NChange, NSelect]));
  c3.ItemIndex := 1; Settle(100); L(Format('COMBO3 ItemIndex:=1 idx=%d text=[%s] changes=%d selects=%d', [c3.ItemIndex, c3.Text, NChange, NSelect]));
  c3.Sorted := True; c3.Items.Add('a'); c3.Items.Add('Z'); c3.Items.Add('m'); Settle(100);
  L(Format('COMBO3 sorted add a,Z,m -> %s idx=%d text=[%s]', [c3.Items.CommaText, c3.ItemIndex, c3.Text]));

  L('--- Q-LISTBOX items');
  l2 := TListBox.Create(Self); l2.Parent := Self; l2.Name := 'l2'; l2.SetBounds(470, 240, 80, 45); l2.OnSelectionChange := @GenLbSel;
  Settle(200);
  NSelect := 0;
  L(Format('LISTBOX2 empty idx=%d', [l2.ItemIndex]));
  l2.Items.Add('p'); Settle(100); L(Format('LISTBOX2 after Add idx=%d selchanges=%d', [l2.ItemIndex, NSelect]));
  l2.Items.Add('q'); l2.Items.Add('r'); Settle(100);
  l2.ItemIndex := 2; Settle(100); L(Format('LISTBOX2 ItemIndex:=2 idx=%d selchanges=%d', [l2.ItemIndex, NSelect]));
  l2.ItemIndex := -1; Settle(100); L(Format('LISTBOX2 ItemIndex:=-1 idx=%d selchanges=%d', [l2.ItemIndex, NSelect]));
  l2.ItemIndex := 1; Settle(100); l2.Items.Delete(1); Settle(100); L(Format('LISTBOX2 select 1, Delete(1) idx=%d selchanges=%d', [l2.ItemIndex, NSelect]));
  l2.Items.Clear; Settle(100); L(Format('LISTBOX2 Clear idx=%d selchanges=%d', [l2.ItemIndex, NSelect]));
  l3 := TListBox.Create(Self); l3.Parent := Self; l3.Name := 'l3'; l3.SetBounds(560, 240, 80, 45); l3.MultiSelect := True; l3.OnSelectionChange := @GenLbSel;
  Settle(200);
  NSelect := 0;
  l3.Items.CommaText := 'm0,m1,m2'; Settle(100);
  S := ''; for i := 0 to 2 do S := S + BoolToStr(l3.Selected[i], True) + ' ';
  L(Format('LISTBOX3 multi after fill idx=%d selected=%s selchanges=%d', [l3.ItemIndex, S, NSelect]));
  l3.Sorted := True; l3.Items.Add('M1a'); l3.Items.Add('a'); l3.Items.Add('m00'); Settle(100);
  L('LISTBOX3 sorted add M1a,a,m00 -> ' + l3.Items.CommaText);
  L(Format('LISTBOX3 Items.Add returns %d for zz, %d for b', [l3.Items.Add('zz'), l3.Items.Add('b')]));
  L('LISTBOX3 now ' + l3.Items.CommaText);

  L('--- Q-LISTVIEW (programmatic)');
  lv.Items[0].Selected := True; Settle(150);
  lv.Items[0].Selected := False; Settle(150);
  L(Format('LISTVIEW2 after select 0, deselect 0: sel0=%s selcount=%d selected-nil=%s', [BoolToStr(lv.Items[0].Selected, True), lv.SelCount, BoolToStr(lv.Selected = nil, True)]));
  lv.Items[1].Selected := True; Settle(150);
  lv.Items[2].Selected := True; Settle(150);
  L(Format('LISTVIEW2 after select 1, select 2: sel1=%s sel2=%s selcount=%d', [BoolToStr(lv.Items[1].Selected, True), BoolToStr(lv.Items[2].Selected, True), lv.SelCount]));
  lv.Items[1].Checked := True; Settle(150);
  L(Format('LISTVIEW2 Checked:=True on item1 reads %s', [BoolToStr(lv.Items[1].Checked, True)]));
  lv.Items.Delete(2); Settle(150);
  L(Format('LISTVIEW2 after deleting selected item2: count=%d selcount=%d', [lv.Items.Count, lv.SelCount]));
  lv.MultiSelect := True; Settle(300);
  lv.Items[0].Selected := True; Settle(100); lv.Items[1].Selected := True; Settle(150);
  L(Format('LISTVIEW2 multi select 0,1: sel0=%s sel1=%s selcount=%d', [BoolToStr(lv.Items[0].Selected, True), BoolToStr(lv.Items[1].Selected, True), lv.SelCount]));
  lv.Items[0].Selected := False; Settle(150);
  L(Format('LISTVIEW2 multi deselect 0: sel0=%s sel1=%s selcount=%d', [BoolToStr(lv.Items[0].Selected, True), BoolToStr(lv.Items[1].Selected, True), lv.SelCount]));

  L('--- Q-CALENDAR');
  cal := TCalendar.Create(Self); cal.Parent := Self; cal.Name := 'cal'; cal.SetBounds(230, 290, 10, 10); cal.OnChange := @GenChange;
  Settle(300);
  NChange := 0; cal.DateTime := EncodeDate(2020, 5, 17); Settle(200);
  L(Format('CALENDAR DateTime:=2020-05-17 changes=%d reads=%s', [NChange, FormatDateTime('yyyy-mm-dd', cal.DateTime)]));
end;

procedure TMain.Drive;
var
  R: TRect;
  i, x, y: Integer;
begin
  Xdo(['search', '--name', '^msgmatrix$', 'windowfocus']);
  Settle(400);
  L(Format('STATE form.Active=%s app.Active=%s', [BoolToStr(Active, True), BoolToStr(Application.Active, True)]));

  Geom(pn); Geom(pparent); Geom(pchild); Geom(cb); Geom(lv); Geom(lb); Geom(ed); Geom(sbox);
  L('--- I1 single left click on panel');
  ClickAt(pn, 60, 30, '1', 1);
  Settle(600);
  L('--- I2 double click');
  ClickAt(pn, 60, 30, '1', 2);
  Settle(600);
  L('--- I3 triple click');
  ClickAt(pn, 60, 30, '1', 3);
  Settle(600);
  L('--- I4 quadruple click');
  ClickAt(pn, 60, 30, '1', 4);
  Settle(600);
  L('--- I5 right click, middle click');
  ClickAt(pn, 60, 30, '3', 1);
  ClickAt(pn, 60, 30, '2', 1);
  L('--- I6 extra buttons 8 and 9');
  if ParamStr(2) <> 'nox' then
  begin
    ClickAt(pn, 60, 30, '8', 1);
    ClickAt(pn, 60, 30, '9', 1);
  end
  else
    L('skipped (nox)');
  L('--- I7 leave panel');
  Xdo(['mousemove', IntToStr(ClientToScreen(Point(250, 80)).X), IntToStr(ClientToScreen(Point(250, 80)).Y)]); Settle(400);

  L('--- I8 right click on child panel (parent and form have OnContextPopup)');
  ClickAt(pchild, 40, 30, '1', 1);
  ClickAt(pchild, 40, 30, '3', 1);
  Xdo(['key', 'Escape']); Settle(200);

  L('--- I9 checkbox clicks');
  ClickAt(cb, 8, 12, '1', 1);
  ClickAt(cb, 8, 12, '1', 1);
  L('--- I10 AllowGrayed checkbox, three clicks');
  ClickAt(cb3, 8, 12, '1', 1);
  ClickAt(cb3, 8, 12, '1', 1);
  ClickAt(cb3, 8, 12, '1', 1);

  L('--- I11 listview: click row 0, row 1, then the check box of row 2');
  for i := 0 to 2 do
  begin
    R := lv.Items[i].DisplayRect(drBounds);
    L(Format('GEOM lv item%d bounds=%s', [i, RS(R)]));
  end;
  for i := 0 to 1 do
  begin
    R := lv.Items[i].DisplayRect(drBounds);
    ClickAt(lv, R.Left + 70, (R.Top + R.Bottom) div 2, '1', 1);
  end;
  L(Format('STATE lv sel0=%s sel1=%s', [BoolToStr(lv.Items[0].Selected, True), BoolToStr(lv.Items[1].Selected, True)]));
  R := lv.Items[0].DisplayRect(drBounds);
  y := (R.Top + R.Bottom) div 2;
  x := R.Left + 4;
  while (x <= R.Left + 46) and not lv.Items[0].Checked do
  begin
    ClickAt(lv, x, y, '1', 1);
    Inc(x, 4);
  end;
  L(Format('STATE lv checked0=%s (clicked up to x=%d)', [BoolToStr(lv.Items[0].Checked, True), x - 4 - R.Left]));

  lv.Items[1].Checked := True; Settle(200);
  L(Format('STATE lv programmatic Checked:=True on item1 reads back %s', [BoolToStr(lv.Items[1].Checked, True)]));
  L('--- I12 listbox: click row 0, row 1');
  for i := 0 to 1 do
  begin
    R := lb.ItemRect(i);
    L(Format('GEOM lb item%d rect=%s', [i, RS(R)]));
    ClickAt(lb, R.Left + 20, (R.Top + R.Bottom) div 2, '1', 1);
    L(Format('STATE lb clicked y=%d ItemIndex=%d ItemAtPos=%d', [(R.Top + R.Bottom) div 2, lb.ItemIndex, lb.ItemAtPos(Point(R.Left + 20, (R.Top + R.Bottom) div 2), True)]));
  end;

  L('--- I13 scrollbar: click right part of the trough twice, then left part');
  ClickAt(sb, 250, 9, '1', 1);
  ClickAt(sb, 250, 9, '1', 1);
  ClickAt(sb, 60, 9, '1', 1);
  L(Format('STATE sb position=%d', [sb.Position]));

  L('--- I14 scrollbox: wheel down x2, click low in the vertical bar');
  ClickAt(sbox, 60, 50, '5', 2);
  L(Format('STATE sbox vpos=%d getscrollpos=%d child.top=%d', [sbox.VertScrollBar.Position, GetScrollPos(sbox.Handle, SB_VERT), sbox.Controls[0].Top]));
  ClickAt(sbox, sbox.Width - 6, sbox.Height - 20, '1', 1);
  L(Format('STATE sbox vpos=%d getscrollpos=%d child.top=%d', [sbox.VertScrollBar.Position, GetScrollPos(sbox.Handle, SB_VERT), sbox.Controls[0].Top]));

  L('--- I15 keys in edit');
  ClickAt(ed, 30, 12, '1', 1);
  L(Format('STATE ed.Focused=%s', [BoolToStr(ed.Focused, True)]));
  Key('a'); Key('shift+b'); Key('F5'); Key('ctrl+minus'); Key('ctrl+apostrophe'); Key('ctrl+bracketright');
  Key('ctrl+shift+1'); Key('Alt_L'); Key('Pause'); Key('Caps_Lock'); Key('Caps_Lock'); Key('Super_L'); Key('Left'); Key('Delete');
  L('STATE ed.Text=' + ed.Text);
  Key('ctrl+period');
  L(Format('STATE ed.Focused=%s', [BoolToStr(ed.Focused, True)]));
  Key('Escape');

  L('--- I16 drop-down list combo: click to open, click an item of the list');
  NChange := 0; NSelect := 0;
  ClickAt(cmb, 60, 14, '1', 1);
  L(Format('STATE cmb dropped=%s', [BoolToStr(cmb.DroppedDown, True)]));
  if cmb.DroppedDown then ClickAt(cmb, 60, cmb.Height + 52, '1', 1);
  L(Format('STATE cmb idx=%d dropped=%s changes=%d selects=%d', [cmb.ItemIndex, BoolToStr(cmb.DroppedDown, True), NChange, NSelect]));
  if cmb.DroppedDown then begin Xdo(['key', 'Escape']); Settle(300); end;
  L('--- I17 drop-down list combo: keyboard Down while closed');
  NChange := 0; NSelect := 0;
  L(Format('STATE cmb.Focused=%s', [BoolToStr(cmb.Focused, True)]));
  Xdo(['key', 'Down']); Settle(400);
  L(Format('STATE cmb idx=%d changes=%d selects=%d', [cmb.ItemIndex, NChange, NSelect]));
  if cmb.DroppedDown then begin Xdo(['key', 'Escape']); Settle(300); end;
end;

{ probe3: item list maintenance (P2) - what happens to selection and per-item state when items are replaced or reordered }
procedure TMain.Probe3;
var
  clb: TCheckListBox;
  l4: TListBox;
  c4, c5: TComboBox;
  i: Integer;

  function ClbState: string;
  var k: Integer;
  begin
    Result := '';
    for k := 0 to clb.Items.Count - 1 do
      Result := Result + Format('%s:%d%s ', [clb.Items[k], Ord(clb.State[k]), BoolToStr(clb.ItemEnabled[k], '', '!')]);
    Result := Trim(Result) + Format(' idx=%d', [clb.ItemIndex]);
  end;

  function LbState(lb: TListBox): string;
  var k: Integer;
  begin
    Result := '';
    for k := 0 to lb.Items.Count - 1 do
      Result := Result + lb.Items[k] + BoolToStr(lb.Selected[k], '*', '') + ' ';
    Result := Trim(Result) + Format(' idx=%d', [lb.ItemIndex]);
  end;

begin
  for i := 0 to ControlCount - 1 do Controls[i].Visible := False;
  NChange := 0; NSelect := 0;
  L('--- R-CHECKLIST state through item maintenance');
  clb := TCheckListBox.Create(Self); clb.Name := 'clb'; clb.Parent := Self; clb.SetBounds(10, 10, 160, 200);
  clb.AllowGrayed := True;
  clb.Items.CommaText := 'd,b,e,a,c';
  Settle(200);
  clb.Checked[1] := True; clb.State[2] := cbGrayed; clb.ItemEnabled[3] := False; clb.ItemIndex := 1;
  L('CHECKLIST start         ' + ClbState);
  clb.Items[1] := 'bb';
  L('CHECKLIST Items[1]:=bb  ' + ClbState);
  clb.Items.Move(1, 3);
  L('CHECKLIST Move(1,3)     ' + ClbState);
  clb.Items.Exchange(0, 4);
  L('CHECKLIST Exchange(0,4) ' + ClbState);
  clb.Sorted := True;
  L('CHECKLIST Sorted:=True  ' + ClbState);
  i := clb.Items.Add('ba');
  L(Format('CHECKLIST Add(ba)=%d    %s', [i, ClbState]));
  clb.MultiSelect := True; Settle(200);
  L('CHECKLIST recreated     ' + ClbState);
  clb.Items.Delete(0);
  L('CHECKLIST Delete(0)     ' + ClbState);

  L('--- R-LISTBOX selection through item maintenance');
  l4 := TListBox.Create(Self); l4.Name := 'l4'; l4.Parent := Self; l4.SetBounds(190, 10, 120, 200);
  l4.OnSelectionChange := @GenLbSel;
  l4.Items.CommaText := 'd,b,e,a,c';
  Settle(200);
  L('LISTBOX start         ' + LbState(l4));
  l4.ItemIndex := 1; NSelect := 0;
  l4.Items[1] := 'bb';
  L('LISTBOX Items[1]:=bb  ' + LbState(l4) + Format(' selchanges=%d', [NSelect]));
  l4.Items.Move(1, 3);
  L('LISTBOX Move(1,3)     ' + LbState(l4) + Format(' selchanges=%d', [NSelect]));
  l4.Items.Exchange(0, 3);
  L('LISTBOX Exchange(0,3) ' + LbState(l4) + Format(' selchanges=%d', [NSelect]));
  l4.Sorted := True;
  L('LISTBOX Sorted:=True  ' + LbState(l4) + Format(' selchanges=%d', [NSelect]));
  l4.Sorted := False;
  l4.Items.Insert(0, 'zz');
  L('LISTBOX Insert(0,zz)  ' + LbState(l4) + Format(' selchanges=%d', [NSelect]));
  l4.Sorted := False; l4.MultiSelect := True; Settle(200);
  l4.Selected[0] := True; l4.Selected[2] := True; NSelect := 0;
  L('LISTBOX multi start   ' + LbState(l4));
  l4.Items[2] := 'q';
  L('LISTBOX multi Items[2]:=q ' + LbState(l4) + Format(' selchanges=%d', [NSelect]));
  l4.Items.Move(0, 4);
  L('LISTBOX multi Move(0,4)   ' + LbState(l4) + Format(' selchanges=%d', [NSelect]));
  l4.ItemIndex := -1;
  L('LISTBOX multi ItemIndex:=-1 ' + LbState(l4));

  L('--- R-COMBO drop-down list');
  c4 := TComboBox.Create(Self); c4.Name := 'c4'; c4.Style := csDropDownList; c4.Parent := Self; c4.SetBounds(330, 10, 140, 28);
  c4.OnChange := @GenChange; c4.OnSelect := @GenSelect;
  Settle(200);
  NChange := 0; NSelect := 0;
  c4.Items.CommaText := 'd,b,e,a,c';
  L(Format('COMBO4 filled idx=%d text=[%s]', [c4.ItemIndex, c4.Text]));
  c4.ItemIndex := 1;
  c4.Items[1] := 'bb';
  L(Format('COMBO4 Items[1]:=bb idx=%d text=[%s]', [c4.ItemIndex, c4.Text]));
  c4.Items.Move(1, 3);
  L(Format('COMBO4 Move(1,3) idx=%d text=[%s] items=%s', [c4.ItemIndex, c4.Text, c4.Items.CommaText]));
  c4.Items.Exchange(0, 3);
  L(Format('COMBO4 Exchange(0,3) idx=%d text=[%s] items=%s', [c4.ItemIndex, c4.Text, c4.Items.CommaText]));
  c4.Sorted := True;
  L(Format('COMBO4 Sorted idx=%d text=[%s] items=%s', [c4.ItemIndex, c4.Text, c4.Items.CommaText]));
  i := c4.Items.Add('ba');
  L(Format('COMBO4 Add(ba)=%d idx=%d text=[%s] items=%s changes=%d selects=%d', [i, c4.ItemIndex, c4.Text, c4.Items.CommaText, NChange, NSelect]));
  c4.Sorted := False; c4.ItemIndex := -1;
  c4.Items.Insert(0, 'first');
  L(Format('COMBO4 no selection, Insert(0) idx=%d text=[%s]', [c4.ItemIndex, c4.Text]));
  c4.Style := csDropDown; Settle(200);
  L(Format('COMBO4 Style:=csDropDown idx=%d text=[%s] count=%d', [c4.ItemIndex, c4.Text, c4.Items.Count]));
  c4.Style := csDropDownList; Settle(200);
  L(Format('COMBO4 Style:=csDropDownList idx=%d text=[%s] count=%d', [c4.ItemIndex, c4.Text, c4.Items.Count]));

  L('--- R-COMBO editable');
  c5 := TComboBox.Create(Self); c5.Name := 'c5'; c5.Parent := Self; c5.SetBounds(330, 50, 140, 28);
  c5.OnChange := @GenChange; c5.OnSelect := @GenSelect;
  Settle(200);
  NChange := 0; NSelect := 0;
  c5.Items.CommaText := 'd,b,e,a,c';
  c5.ItemIndex := 1;
  c5.Items[1] := 'bb';
  L(Format('COMBO5 Items[1]:=bb idx=%d text=[%s]', [c5.ItemIndex, c5.Text]));
  c5.Items.Move(1, 3);
  L(Format('COMBO5 Move(1,3) idx=%d text=[%s] items=%s', [c5.ItemIndex, c5.Text, c5.Items.CommaText]));
  c5.Sorted := True;
  L(Format('COMBO5 Sorted idx=%d text=[%s] items=%s changes=%d selects=%d', [c5.ItemIndex, c5.Text, c5.Items.CommaText, NChange, NSelect]));
  c5.Text := 'typed';
  L(Format('COMBO5 Text:=typed idx=%d text=[%s]', [c5.ItemIndex, c5.Text]));
  c5.Text := 'e';
  L(Format('COMBO5 Text:=e idx=%d text=[%s] changes=%d selects=%d', [c5.ItemIndex, c5.Text, NChange, NSelect]));
end;

{ ---- keys: virtual key codes of punctuation, modifier and special keys (P4) ---- }
procedure TMain.KLogDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  L(Format('  KD %s key=%d shift=%s', [TComponent(Sender).Name, Key, SS(Shift)]));
end;

procedure TMain.KLogUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  L(Format('  KU %s key=%d shift=%s', [TComponent(Sender).Name, Key, SS(Shift)]));
end;

procedure TMain.KLogPress(Sender: TObject; var Key: char);
begin
  L(Format('  KP %s char=#%d', [TComponent(Sender).Name, Ord(Key)]));
end;

procedure TMain.KLogUtf8(Sender: TObject; var UTF8Key: TUTF8Char);
begin
  L(Format('  U8 %s [%s]', [TComponent(Sender).Name, UTF8Key]));
end;

function GKS: string;
begin
  Result := Format('gks L=%s R=%s M=%s alt=%s win=%s shift=%s ctrl=%s', [
    BoolToStr(GetKeyState(VK_LBUTTON) < 0, True), BoolToStr(GetKeyState(VK_RBUTTON) < 0, True),
    BoolToStr(GetKeyState(VK_MBUTTON) < 0, True), BoolToStr(GetKeyState(VK_MENU) < 0, True),
    BoolToStr((GetKeyState(VK_LWIN) < 0) or (GetKeyState(VK_RWIN) < 0), True),
    BoolToStr(GetKeyState(VK_SHIFT) < 0, True), BoolToStr(GetKeyState(VK_CONTROL) < 0, True)]);
end;

procedure TMain.KLogMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  L(Format('  MD %s btn=%d shift=%s %s', [TComponent(Sender).Name, Ord(Button), SS(Shift), GKS]));
end;

procedure TMain.KLogMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  L(Format('  MU %s btn=%d shift=%s %s', [TComponent(Sender).Name, Ord(Button), SS(Shift), GKS]));
end;

var
  KMoveLogged: Integer = 0;

procedure TMain.KLogMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
begin
  if KMoveLogged > 0 then
  begin
    Dec(KMoveLogged);
    L(Format('  MM %s shift=%s %s', [TComponent(Sender).Name, SS(Shift), GKS]));
  end;
end;

procedure TMain.KLogWheel(Sender: TObject; Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint; var Handled: Boolean);
begin
  L(Format('  MW %s delta=%d shift=%s', [TComponent(Sender).Name, WheelDelta, SS(Shift)]));
end;

{ ---- keysru: the same keys on a non-Latin layout (group 1 = ru, group 2 = us) ---- }
procedure TMain.Drive5;
const
  { keycodes: 54 = c, 39 = s, 41 = f, 47 = semicolon, 59 = comma, 10 = 1, 20 = minus }
  CodesRu: array[0..9] of string = ('54', '39', '47', '59', '10', '20', 'ctrl+54', 'ctrl+39', 'alt+41', 'ctrl+shift+54');
  { fr: 10 = & 1, 11 = eacute 2, 16 = egrave 7, 19 = agrave 0, 20 = parenright degree, 24 = a (the q key), 61 = exclam section }
  CodesFr: array[0..9] of string = ('10', 'shift+10', 'ctrl+10', 'ctrl+shift+10', 'ctrl+11', 'ctrl+16', 'ctrl+19', 'ctrl+20', 'ctrl+24', 'ctrl+61');
  { de: 16 = 7 slash, 34 = udiaeresis, 20 = ssharp question, 35 = plus asterisk, 61 = minus underscore }
  CodesDe: array[0..9] of string = ('16', 'shift+16', 'ctrl+16', 'ctrl+shift+16', 'ctrl+34', 'ctrl+20', 'ctrl+shift+20', 'ctrl+35', 'ctrl+61', '34');
var
  Codes: array[0..9] of string;
  Layout: string;
  i: Integer;
  kb: TButton;
  km: TMemo;
  ke: TEdit;
  Outp: string;

  procedure K(const S: string);
  begin
    L('KEY ' + S);
    Xdo(['key', S]); Settle(170);
  end;

begin
  for i := 0 to ControlCount - 1 do Controls[i].Visible := False;
  kb := TButton.Create(Self); kb.Name := 'kb'; kb.Parent := Self; kb.SetBounds(10, 10, 120, 30);
  kb.OnKeyDown := @KLogDown; kb.OnKeyUp := @KLogUp; kb.OnKeyPress := @KLogPress; kb.OnUTF8KeyPress := @KLogUtf8;
  km := TMemo.Create(Self); km.Name := 'km'; km.Parent := Self; km.SetBounds(10, 50, 300, 100);
  km.OnKeyDown := @KLogDown; km.OnKeyUp := @KLogUp; km.OnKeyPress := @KLogPress; km.OnUTF8KeyPress := @KLogUtf8;
  ke := TEdit.Create(Self); ke.Name := 'ke'; ke.Parent := Self; ke.SetBounds(10, 160, 300, 28);
  ke.OnKeyDown := @KLogDown; ke.OnKeyUp := @KLogUp; ke.OnKeyPress := @KLogPress; ke.OnUTF8KeyPress := @KLogUtf8;
  Settle(500);
  Layout := ParamStr(2);
  if Layout = 'fr' then Codes := CodesFr
  else if Layout = 'de' then Codes := CodesDe
  else if Layout = 'intl' then
  begin
    Layout := 'us(intl)';
    { 48 = dead_acute (apostrophe key), 26 = e, 49 = dead_grave }
    Codes := CodesRu;
    Codes[0] := '48'; Codes[1] := '26'; Codes[2] := 'ctrl+48'; Codes[3] := '49'; Codes[4] := '26';
    Codes[5] := 'ctrl+49'; Codes[6] := 'shift+48'; Codes[7] := '26'; Codes[8] := 'ctrl+26'; Codes[9] := '48';
  end
  else begin Layout := 'ru,us'; Codes := CodesRu; end;
  RunCommand('setxkbmap', ['-layout', Layout], Outp, [poWaitOnExit]);
  Settle(800);
  L('--- button (layout ' + Layout + ')');
  ClickAt(kb, 110, 26, '1', 1);
  kb.SetFocus; Settle(200);
  for i := Low(Codes) to High(Codes) do K(Codes[i]);
  L('--- memo');
  ClickAt(km, 100, 50, '1', 1); Settle(200);
  for i := Low(Codes) to High(Codes) do K(Codes[i]);
  L('STATE memo text=[' + Trim(km.Lines.Text) + ']');
  L('--- edit');
  ClickAt(ke, 100, 14, '1', 1); Settle(200);
  for i := Low(Codes) to High(Codes) do K(Codes[i]);
  L('STATE edit text=[' + ke.Text + ']');
  RunCommand('setxkbmap', ['-layout', 'us'], Outp, [poWaitOnExit]);
  Settle(300);
end;

procedure TMain.MLogDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  L(Format('EVT %s MouseDown btn=%d shift=%s', [TControl(Sender).Name, Ord(Button), SS(Shift)]));
  if MSlowDown > 0 then
  begin
    Sleep(MSlowDown);
    MSlowDown := 0;
  end;
end;

procedure TMain.MLogUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  L(Format('EVT %s MouseUp btn=%d shift=%s', [TControl(Sender).Name, Ord(Button), SS(Shift)]));
end;

procedure TMain.MLogClick(Sender: TObject);
begin
  L('EVT ' + TControl(Sender).Name + ' Click');
end;

procedure TMain.MLogDbl(Sender: TObject);
begin
  L('EVT ' + TControl(Sender).Name + ' DblClick');
end;

procedure TMain.MLogCtx(Sender: TObject; MousePos: TPoint; var Handled: Boolean);
begin
  L(Format('EVT %s ContextPopup pos=%d,%d', [TControl(Sender).Name, MousePos.X, MousePos.Y]));
end;

procedure TMain.MLogCtxHandled(Sender: TObject; MousePos: TPoint; var Handled: Boolean);
begin
  L(Format('EVT %s ContextPopup pos=%d,%d (sets Handled)', [TControl(Sender).Name, MousePos.X, MousePos.Y]));
  Handled := True;
end;

procedure TMain.MLogWheel(Sender: TObject; Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint; var Handled: Boolean);
begin
  L(Format('EVT %s Wheel delta=%d shift=%s', [TControl(Sender).Name, WheelDelta, SS(Shift)]));
  Handled := True;
end;

procedure TMain.MLogPopup(Sender: TObject);
begin
  L('EVT popup menu OnPopup component=' + TControl(TPopupMenu(Sender).PopupComponent).Name);
end;

procedure TMain.Drive6;
var
  i: Integer;
  ma, mb, mn, mgp, mpar, mch, mpmp, mpm: TLogPanel;
  me: TEdit;
  mg, mh: TPaintBox;
  mbt: TButton;
  pm: TPopupMenu;
  mi: TMenuItem;
  P, Q: TPoint;

  function Mk(const AName: string; AParent: TWinControl; X, Y, W, H: Integer): TLogPanel;
  begin
    Result := TLogPanel.Create(Self); Result.Name := AName; Result.Parent := AParent; Result.SetBounds(X, Y, W, H);
    Result.OnMouseDown := @MLogDown; Result.OnMouseUp := @MLogUp; Result.OnClick := @MLogClick; Result.OnDblClick := @MLogDbl;
  end;

  procedure S(const T: string);
  begin
    Settle(600);
    L('--- ' + T);
  end;

begin
  for i := 0 to ControlCount - 1 do Controls[i].Visible := False;
  OnContextPopup := @MLogCtx;
  ma := Mk('ma', Self, 10, 10, 120, 60);
  ma.ControlStyle := ma.ControlStyle + [csTripleClicks, csQuadClicks];
  ma.OnMouseWheel := @MLogWheel;
  mb := Mk('mb', Self, 130, 10, 120, 60);
  mn := Mk('mn', Self, 260, 10, 120, 60);
  mn.ControlStyle := mn.ControlStyle - [csDoubleClicks];
  mgp := Mk('mgp', Self, 10, 80, 200, 120); mgp.OnContextPopup := @MLogCtx;
  mpar := Mk('mpar', mgp, 10, 10, 180, 100); mpar.OnContextPopup := @MLogCtxHandled;
  mch := Mk('mch', mpar, 10, 10, 100, 60);
  mpmp := Mk('mpmp', Self, 220, 80, 160, 120); mpmp.OnContextPopup := @MLogCtx;
  mpm := Mk('mpm', mpmp, 10, 10, 100, 60);
  pm := TPopupMenu.Create(Self); mi := TMenuItem.Create(Self); mi.Caption := 'item'; pm.Items.Add(mi); pm.OnPopup := @MLogPopup;
  mpm.PopupMenu := pm;
  me := TEdit.Create(Self); me.Name := 'me'; me.Parent := Self; me.SetBounds(10, 210, 200, 28); me.Text := 'edit';
  { graphic controls: mg (no csDoubleClicks) on the form, mh (csDoubleClicks) on mn (which has none) }
  mg := TPaintBox.Create(Self); mg.Name := 'mg'; mg.Parent := Self; mg.SetBounds(390, 10, 100, 60);
  mg.ControlStyle := mg.ControlStyle - [csDoubleClicks];
  mg.OnMouseDown := @MLogDown; mg.OnMouseUp := @MLogUp; mg.OnClick := @MLogClick; mg.OnDblClick := @MLogDbl;
  mh := TPaintBox.Create(Self); mh.Name := 'mh'; mh.Parent := mn; mh.SetBounds(70, 5, 45, 50);
  mh.ControlStyle := mh.ControlStyle + [csDoubleClicks];
  mh.OnMouseDown := @MLogDown; mh.OnMouseUp := @MLogUp; mh.OnClick := @MLogClick; mh.OnDblClick := @MLogDbl;
  Settle(600);

  L('--- U1 five clicks (panel with triple and quad clicks)');
  ClickAt(ma, 60, 30, '1', 5);
  S('U2 double click on a panel without csDoubleClicks');
  ClickAt(mn, 60, 30, '1', 2);
  S('U2b double click on a graphic control without csDoubleClicks (parent form has it)');
  ClickAt(mg, 50, 30, '1', 2);
  S('U2c double click on a graphic control with csDoubleClicks (parent panel has none)');
  ClickAt(mh, 20, 25, '1', 2);
  S('U3 double click with the right button, then with the middle button');
  ClickAt(ma, 60, 30, '3', 2);
  Xdo(['key', 'Escape']); Settle(300);
  ClickAt(ma, 60, 30, '2', 2);
  S('U4 two fast clicks 3 pixels apart on two adjacent panels');
  P := ma.ClientToScreen(Point(118, 30)); Q := mb.ClientToScreen(Point(1, 30));
  Xdo(['mousemove', IntToStr(P.X), IntToStr(P.Y)]); Settle(250);
  Xdo(['click', '1', 'mousemove', IntToStr(Q.X), IntToStr(Q.Y), 'click', '1']); Settle(450);
  S('U5 left held, right pressed and released, left released');
  P := ma.ClientToScreen(Point(60, 30));
  Xdo(['mousemove', IntToStr(P.X), IntToStr(P.Y)]); Settle(250);
  Xdo(['mousedown', '1']); Settle(250);
  Xdo(['mousedown', '3']); Settle(250);
  Xdo(['mouseup', '3']); Settle(250);
  Xdo(['mouseup', '1']); Settle(250);
  Xdo(['key', 'Escape']); Settle(300);
  S('U6 wheel: one step up, one down, three fast steps down, shift + one step');
  Xdo(['click', '4']); Settle(250);
  Xdo(['click', '5']); Settle(250);
  Xdo(['click', '--repeat', '3', '--delay', '5', '5']); Settle(350);
  Xdo(['keydown', 'Shift_L']); Settle(150);
  Xdo(['click', '5']); Settle(250);
  Xdo(['keyup', 'Shift_L']); Settle(150);
  S('U7 right click on a child; its parent sets Handled; the grandparent and the form must not be asked');
  ClickAt(mch, 50, 30, '3', 1);
  Xdo(['key', 'Escape']); Settle(300);
  S('U8 right click on the parent itself and on the grandparent');
  ClickAt(mpar, 150, 85, '3', 1);
  Xdo(['key', 'Escape']); Settle(300);
  ClickAt(mgp, 195, 115, '3', 1);
  Xdo(['key', 'Escape']); Settle(300);
  S('U9 right click on an edit (native context menu), then Escape');
  ClickAt(me, 100, 14, '3', 1);
  Xdo(['key', 'Escape']); Settle(400);
  L('STATE focus=' + Screen.ActiveControl.Name);
  S('U10 right click on a child with a PopupMenu (parent has OnContextPopup), then Escape');
  { the menu may run a nested loop inside the click: send the Escape from outside }
  with TProcess.Create(Self) do
  begin
    Executable := '/bin/sh';
    Parameters.Add('-c');
    Parameters.Add('sleep 1.5; xdotool key Escape; sleep 0.7; xdotool key Escape');
    Options := [];
    Execute;
  end;
  ClickAt(mpm, 50, 30, '3', 1);
  Settle(2500);
  S('U11 left click after the popup');
  ClickAt(ma, 60, 30, '1', 1);
  S('U14 two clicks 700 ms apart that arrive together (the program was busy for 1.6 s)');
  P := mb.ClientToScreen(Point(60, 30));
  Xdo(['mousemove', IntToStr(P.X), IntToStr(P.Y)]); Settle(250);
  with TProcess.Create(Self) do
  begin
    Executable := '/bin/sh'; Parameters.Add('-c');
    Parameters.Add('sleep 0.3; xdotool click 1; sleep 0.7; xdotool click 1');
    Options := []; Execute;
  end;
  Sleep(1600);
  Settle(500);
  S('U15 double click (70 ms) whose first OnMouseDown takes 700 ms');
  MSlowDown := 700;
  ClickAt(mb, 60, 30, '1', 2);
  Settle(400);
  if ParamStr(2) <> 'nox' then
  begin
    S('U12 extra buttons 8 and 9, double click with 8');
    ClickAt(ma, 60, 30, '8', 1);
    ClickAt(ma, 60, 30, '9', 1);
    ClickAt(ma, 60, 30, '8', 2);
    S('U13 left click on another panel after the extra buttons');
    ClickAt(mb, 60, 30, '1', 1);
    ClickAt(mb, 60, 30, '1', 1);
    S('U13b extra button on ma, then two left clicks on a TButton');
    mbt := TButton.Create(Self); mbt.Name := 'mbt'; mbt.Parent := Self; mbt.SetBounds(390, 80, 100, 30);
    mbt.OnClick := @MLogClick;
    Settle(400);
    ClickAt(ma, 60, 30, '8', 1);
    ClickAt(mbt, 50, 15, '1', 1);
    Settle(200);
    ClickAt(mbt, 50, 15, '1', 1);
    S('U13c extra button on ma, then a left click on ma, then on mb');
    ClickAt(ma, 60, 30, '8', 1);
    ClickAt(ma, 60, 30, '1', 1);
    ClickAt(mb, 60, 30, '1', 1);
    S('U13e extra button on ma, then a double click on the bare form');
    OnMouseDown := @MLogDown; OnMouseUp := @MLogUp; OnDblClick := @MLogDbl;
    ClickAt(ma, 60, 30, '8', 1);
    P := ClientToScreen(Point(ClientWidth - 15, 20));
    Xdo(['mousemove', IntToStr(P.X), IntToStr(P.Y)]); Settle(200);
    Xdo(['click', '--repeat', '2', '--delay', '70', '1']); Settle(400);
    S('U13f stale grab on ma; over mb: left down, 9 down, left up, 9 up; then click mb');
    ClickAt(ma, 60, 30, '8', 1);
    P := mb.ClientToScreen(Point(60, 30));
    Xdo(['mousemove', IntToStr(P.X), IntToStr(P.Y)]); Settle(200);
    Xdo(['mousedown', '1']); Settle(120);
    Xdo(['mousedown', '9']); Settle(120);
    Xdo(['mouseup', '1']); Settle(120);
    Xdo(['mouseup', '9']); Settle(200);
    ClickAt(mb, 60, 30, '1', 1);
    S('U13d left held on ma, extra button clicked, pointer to mb, left released, click on mb');
    P := ma.ClientToScreen(Point(60, 30));
    Xdo(['mousemove', IntToStr(P.X), IntToStr(P.Y)]); Settle(200);
    Xdo(['mousedown', '1']); Settle(150);
    Xdo(['click', '8']); Settle(150);
    P := mb.ClientToScreen(Point(60, 30));
    Xdo(['mousemove', IntToStr(P.X), IntToStr(P.Y)]); Settle(200);
    Xdo(['mouseup', '1']); Settle(200);
    ClickAt(mb, 60, 30, '1', 1);
  end;
  Settle(400);
  L('DONE');
  Close;
end;

procedure TMain.Drive4;
const
  Punct: array[0..31] of string = ('period', 'comma', 'minus', 'equal', 'semicolon', 'slash', 'grave',
    'bracketleft', 'backslash', 'bracketright', 'apostrophe',
    'exclam', 'at', 'numbersign', 'dollar', 'percent', 'asciicircum', 'ampersand', 'asterisk', 'parenleft',
    'parenright', 'underscore', 'plus', 'colon', 'question', 'asciitilde', 'braceleft', 'bar', 'braceright',
    'quotedbl', 'less', 'greater');
  Other: array[0..9] of string = ('a', 'A', '5', 'space', 'eacute', 'udiaeresis', 'ssharp', 'Cyrillic_es', 'Greek_alpha', 'hangul_Kiyeog');
  Combo: array[0..7] of string = ('ctrl+period', 'ctrl+minus', 'ctrl+apostrophe', 'ctrl+bracketright', 'ctrl+shift+1',
    'ctrl+slash', 'ctrl+Cyrillic_es', 'alt+a');
  Special: array[0..27] of string = ('Alt_L', 'Alt_R', 'Super_L', 'Super_R', 'Meta_L', 'Caps_Lock', 'Caps_Lock',
    'Scroll_Lock', 'Scroll_Lock', 'Pause', 'Print', 'Sys_Req', 'Help', 'ISO_Level3_Shift', 'Hangul', 'Hangul_Hanja',
    'Menu', 'Select', 'Execute', 'Clear', 'Cancel', 'Break', 'KP_Enter', 'KP_Add', 'KP_5', 'F13', 'Shift_L', 'Control_R');
var
  i: Integer;
  kb: TButton;
  km: TMemo;
  ke: TEdit;
  kp: TPanel;
  P: TPoint;

  procedure K(const S: string);
  begin
    L('KEY ' + S);
    Xdo(['key', S]); Settle(170);
  end;

  procedure X(const What: string; const Args: array of string);
  begin
    L('KEY ' + What);
    Xdo(Args); Settle(250);
  end;

begin
  for i := 0 to ControlCount - 1 do Controls[i].Visible := False;
  kb := TButton.Create(Self); kb.Name := 'kb'; kb.Parent := Self; kb.SetBounds(10, 10, 120, 30);
  kb.OnKeyDown := @KLogDown; kb.OnKeyUp := @KLogUp; kb.OnKeyPress := @KLogPress; kb.OnUTF8KeyPress := @KLogUtf8;
  km := TMemo.Create(Self); km.Name := 'km'; km.Parent := Self; km.SetBounds(10, 50, 300, 100);
  km.OnKeyDown := @KLogDown; km.OnKeyUp := @KLogUp; km.OnKeyPress := @KLogPress; km.OnUTF8KeyPress := @KLogUtf8;
  ke := TEdit.Create(Self); ke.Name := 'ke'; ke.Parent := Self; ke.SetBounds(10, 160, 300, 28);
  ke.OnKeyDown := @KLogDown; ke.OnKeyUp := @KLogUp; ke.OnKeyPress := @KLogPress; ke.OnUTF8KeyPress := @KLogUtf8;
  kp := TPanel.Create(Self); kp.Name := 'kp'; kp.Parent := Self; kp.SetBounds(10, 200, 300, 80);
  kp.OnMouseDown := @KLogMouseDown; kp.OnMouseUp := @KLogMouseUp; kp.OnMouseWheel := @KLogWheel; kp.OnMouseMove := @KLogMove;
  Settle(500);
  L('--- panel: mouse buttons, modifiers, GetKeyState');
  P := kp.ClientToScreen(Point(60, 40));
  Xdo(['mousemove', IntToStr(P.X), IntToStr(P.Y)]); Settle(250);
  X('click1', ['click', '1']);
  X('click3', ['click', '3']);
  X('click2', ['click', '2']);
  X('down1', ['mousedown', '1']);
  L('STATE held1 ' + GKS);
  KMoveLogged := 1;
  X('drag1', ['mousemove', IntToStr(P.X + 8), IntToStr(P.Y + 4)]);
  KMoveLogged := 0;
  X('up1', ['mouseup', '1']);
  L('STATE released ' + GKS);
  X('down3', ['mousedown', '3']);
  L('STATE held3 ' + GKS);
  X('up3', ['mouseup', '3']);
  X('altdown', ['keydown', 'Alt_L']);
  L('STATE altheld ' + GKS);
  X('alt+click1', ['click', '1']);
  X('alt+wheel', ['click', '4']);
  KMoveLogged := 1;
  X('alt+move', ['mousemove', IntToStr(P.X + 2), IntToStr(P.Y + 2)]);
  KMoveLogged := 0;
  X('altup', ['keyup', 'Alt_L']);
  X('superdown', ['keydown', 'Super_L']);
  L('STATE superheld ' + GKS);
  X('super+click1', ['click', '1']);
  X('superup', ['keyup', 'Super_L']);
  X('shiftdown', ['keydown', 'Shift_L']);
  X('shift+wheel', ['click', '5']);
  X('shiftup', ['keyup', 'Shift_L']);
  L('STATE end ' + GKS);
  L('--- edit: punctuation and special keys');
  ClickAt(ke, 100, 14, '1', 1); Settle(200);
  for i := 0 to 10 do K(Punct[i]);
  K('ctrl+apostrophe'); K('ctrl+shift+1'); K('ctrl+minus'); K('Pause'); K('Caps_Lock'); K('Caps_Lock'); K('Alt_L'); K('Print'); K('Scroll_Lock'); K('Scroll_Lock');
  L('STATE edit text=[' + ke.Text + ']');
  { GTK: Ctrl+period opens the emoji chooser of a text widget, which then owns the keyboard }
  K('ctrl+period'); K('Escape');
  L('--- button: punctuation');
  ClickAt(kb, 110, 26, '1', 1);
  kb.SetFocus; Settle(200);
  for i := Low(Punct) to High(Punct) do K(Punct[i]);
  L('--- button: letters, digits, other alphabets');
  for i := Low(Other) to High(Other) do K(Other[i]);
  L('--- button: combinations');
  for i := Low(Combo) to High(Combo) do K(Combo[i]);
  L('--- button: modifier and special keys');
  for i := Low(Special) to High(Special) do K(Special[i]);
  L(Format('STATE focus=%s', [BoolToStr(kb.Focused, True)]));
  L('--- memo: text keys');
  ClickAt(km, 100, 50, '1', 1); Settle(200);
  for i := Low(Punct) to High(Punct) do K(Punct[i]);
  for i := Low(Other) to High(Other) do K(Other[i]);
  L('STATE memo text=[' + Trim(km.Lines.Text) + ']');
  L('--- memo: combinations and special keys');
  for i := Low(Combo) + 1 to High(Combo) do K(Combo[i]);
  K('Alt_L'); K('Pause'); K('Print'); K('Hangul'); K('Menu');
  L('STATE memo text=[' + Trim(km.Lines.Text) + ']');
end;

{ ---- input3: item maintenance against real input (P2 review points) ---- }
var
  KReorder: Boolean = False;
  KNilSeen: Integer = 0;

procedure TMain.K_DropDownAdd(Sender: TObject);
begin
  if TComboBox(Sender).Items.IndexOf('a') < 0 then
    L(Format('EVT %s DropDown -> Add(a)=%d', [TComboBox(Sender).Name, TComboBox(Sender).Items.Add('a')]));
end;

procedure TMain.K_Measure(Control: TWinControl; Index: Integer; var AHeight: Integer);
begin
  AHeight := 22;
  if KReorder and (Index >= 0) and (Index < TComboBox(Control).Items.Count)
     and (TComboBox(Control).Items.Objects[Index] = nil) then
    Inc(KNilSeen);
end;

procedure TMain.Drive3;
var
  i: Integer;
  dd, es, od, pre: TComboBox;
  clb: TCheckListBox;
  big, ml: TListBox;
  R: TRect;
  ShotOut: string;
  mm: TMemo;
  re: TEdit;
begin
  for i := 0 to ControlCount - 1 do Controls[i].Visible := False;
  dd := TComboBox.Create(Self); dd.Name := 'dd'; dd.Style := csDropDownList; dd.Parent := Self; dd.SetBounds(10, 10, 200, 28);
  dd.Items.CommaText := 'one,two,three,four';
  dd.OnSelect := @GenSelect; dd.OnChange := @GenChange;
  clb := TCheckListBox.Create(Self); clb.Name := 'clb'; clb.Parent := Self; clb.SetBounds(10, 50, 200, 120);
  clb.Items.CommaText := 'r0,r1,r2,r3';
  es := TComboBox.Create(Self); es.Name := 'es'; es.Parent := Self; es.SetBounds(230, 10, 200, 28);
  es.Items.CommaText := 'b,d'; es.Sorted := True;
  od := TComboBox.Create(Self); od.Name := 'od'; od.Style := csOwnerDrawVariable; od.Parent := Self; od.SetBounds(230, 50, 200, 28);
  od.OnMeasureItem := @K_Measure;
  for i := 0 to 5 do od.Items.AddObject('o' + IntToStr(i), Self);
  od.ItemIndex := 0;
  pre := TComboBox.Create(Self); pre.Name := 'pre'; pre.Sorted := True; pre.Items.CommaText := 'b,d';
  pre.Parent := Self; pre.SetBounds(230, 90, 200, 28);
  big := TListBox.Create(Self); big.Name := 'big'; big.Parent := Self; big.SetBounds(450, 10, 160, 200);
  for i := 0 to 199 do big.Items.Add('line ' + IntToStr(i));
  ml := TListBox.Create(Self); ml.Name := 'ml'; ml.MultiSelect := True; ml.Parent := Self; ml.SetBounds(230, 130, 200, 180);
  for i := 0 to 9 do ml.Items.Add('m' + IntToStr(i));
  Settle(600);

  L('--- K1 drop-down list without a selection: open, press Return at once');
  NSelect := 0; NChange := 0;
  L(Format('STATE dd start idx=%d', [dd.ItemIndex]));
  ClickAt(dd, 60, 14, '1', 1);
  L(Format('STATE dd dropped=%s', [BoolToStr(dd.DroppedDown, True)]));
  Xdo(['key', 'Return']); Settle(450);
  L(Format('STATE dd idx=%d dropped=%s selects=%d changes=%d', [dd.ItemIndex, BoolToStr(dd.DroppedDown, True), NSelect, NChange]));
  if dd.DroppedDown then begin Xdo(['key', 'Escape']); Settle(300); end;

  L('--- K2 check list: checked row renamed, then its box is clicked (a stale box would stay checked)');
  clb.Checked[1] := True; Settle(200);
  clb.Items[1] := 'renamed'; Settle(300);
  if ParamStr(2) <> '' then begin RunCommand('import', ['-window', 'root', ParamStr(2)], ShotOut, [poWaitOnExit]); end;
  R := clb.ItemRect(1);
  ClickAt(clb, 8, (R.Top + R.Bottom) div 2, '1', 1);
  L(Format('STATE clb after rename+click checked1=%s', [BoolToStr(clb.Checked[1], True)]));
  clb.Checked[0] := True; clb.Checked[1] := False; Settle(200);
  clb.Items.Exchange(0, 3); Settle(300);
  R := clb.ItemRect(3);
  ClickAt(clb, 8, (R.Top + R.Bottom) div 2, '1', 1);
  L(Format('STATE clb after exchange+click checked3=%s checked0=%s', [BoolToStr(clb.Checked[3], True), BoolToStr(clb.Checked[0], True)]));

  L('--- K3 Sorted set before the handle / kept through a Style change');
  L(Format('STATE pre Add(a)=%d items=%s', [pre.Items.Add('a'), pre.Items.CommaText]));
  pre.Style := csDropDownList; Settle(300);
  L(Format('STATE pre after Style change Add(c)=%d items=%s sorted=%s', [pre.Items.Add('c'), pre.Items.CommaText, BoolToStr(pre.Sorted, True)]));

  L('--- K4 editable sorted combo: insert before the current item, closed and while dropped down');
  es.ItemIndex := 1;
  L(Format('STATE es start idx=%d text=[%s]', [es.ItemIndex, es.Text]));
  i := es.Items.Add('c');
  L(Format('STATE es closed Add(c)=%d idx=%d text=[%s]', [i, es.ItemIndex, es.Text]));
  es.OnDropDown := @K_DropDownAdd;
  ClickAt(es, es.Width - 12, 14, '1', 1);
  L(Format('STATE es dropped=%s idx=%d text=[%s]', [BoolToStr(es.DroppedDown, True), es.ItemIndex, es.Text]));
  Xdo(['key', 'Escape']); Settle(400);
  L(Format('STATE es after Escape idx=%d text=[%s] items=%s', [es.ItemIndex, es.Text, es.Items.CommaText]));

  L('--- K5 owner-drawn combo: Objects seen by OnMeasureItem during Exchange');
  KReorder := True;
  od.Items.Exchange(3, 4); Settle(300);
  KReorder := False;
  L(Format('STATE od nil objects seen=%d idx=%d items=%s', [KNilSeen, od.ItemIndex, od.Items.CommaText]));

  L('--- K7 long list scrolled to the middle: exchange and rename rows');
  big.TopIndex := 100; Settle(400);
  L(Format('STATE big TopIndex=%d', [big.TopIndex]));
  big.Items.Exchange(150, 151); Settle(400);
  L(Format('STATE big after Exchange(150,151) TopIndex=%d', [big.TopIndex]));
  big.TopIndex := 100; Settle(400);
  big.Items[150] := 'renamed'; Settle(400);
  L(Format('STATE big after Items[150]:= TopIndex=%d', [big.TopIndex]));
  big.TopIndex := 100; Settle(400);
  big.Items.Exchange(101, 102); Settle(400);
  L(Format('STATE big after Exchange(101,102) TopIndex=%d', [big.TopIndex]));
  big.TopIndex := 100; Settle(400);
  big.Items.Move(0, 5); Settle(400);
  L(Format('STATE big after Move(0,5) TopIndex=%d', [big.TopIndex]));

  L('--- M1 memo: SelStart after a forward keyboard selection (caret at the end)');
  mm := TMemo.Create(Self); mm.Name := 'mm'; mm.Parent := Self; mm.SetBounds(450, 220, 200, 80);
  mm.Lines.Text := 'abcdef';
  Settle(300);
  ClickAt(mm, 100, 60, '1', 1);
  Xdo(['key', 'ctrl+Home']); Settle(150);
  Xdo(['key', 'Right']); Settle(100);
  Xdo(['key', 'shift+Right']); Settle(100); Xdo(['key', 'shift+Right']); Settle(100); Xdo(['key', 'shift+Right']); Settle(300);
  L(Format('STATE mm forward SelStart=%d SelLength=%d SelText=[%s]', [mm.SelStart, mm.SelLength, mm.SelText]));
  mm.SelLength := 1; Settle(150);
  L(Format('STATE mm forward then SelLength:=1 SelStart=%d SelLength=%d SelText=[%s]', [mm.SelStart, mm.SelLength, mm.SelText]));
  Xdo(['key', 'End']); Settle(150);
  Xdo(['key', 'shift+Left']); Settle(100); Xdo(['key', 'shift+Left']); Settle(300);
  L(Format('STATE mm backward SelStart=%d SelLength=%d SelText=[%s]', [mm.SelStart, mm.SelLength, mm.SelText]));
  mm.SelStart := 2; mm.SelLength := 0; Settle(100);
  L(Format('STATE mm caret only SelStart=%d SelLength=%d', [mm.SelStart, mm.SelLength]));

  L('--- M2 read-only edit and memo: CutToClipboard / PasteFromClipboard by code');
  re := TEdit.Create(Self); re.Name := 're'; re.Parent := Self; re.SetBounds(450, 310, 200, 26);
  re.Text := 'ro-text'; re.ReadOnly := True; Settle(200);
  Clipboard.AsText := 'before';
  re.SelectAll; re.CutToClipboard; Settle(200);
  L(Format('STATE re after Cut text=[%s] clip=[%s]', [re.Text, Clipboard.AsText]));
  Clipboard.AsText := 'pasted';
  re.SelectAll; re.PasteFromClipboard; Settle(200);
  L(Format('STATE re after Paste text=[%s]', [re.Text]));
  re.ReadOnly := False;
  re.SelectAll; re.PasteFromClipboard; Settle(200);
  L(Format('STATE re writable after Paste text=[%s]', [re.Text]));
  re.SelectAll; re.CutToClipboard; Settle(200);
  L(Format('STATE re writable after Cut text=[%s] clip=[%s]', [re.Text, Clipboard.AsText]));
  mm.Lines.Text := 'ro-memo'; mm.ReadOnly := True; Settle(200);
  Clipboard.AsText := 'before';
  mm.SelectAll; mm.CutToClipboard; Settle(200);
  L(Format('STATE mm after Cut text=[%s] clip=[%s]', [Trim(mm.Lines.Text), Clipboard.AsText]));
  Clipboard.AsText := 'pasted';
  mm.SelectAll; mm.PasteFromClipboard; Settle(200);
  L(Format('STATE mm after Paste text=[%s]', [Trim(mm.Lines.Text)]));
  mm.ReadOnly := False;
  mm.SelectAll; mm.PasteFromClipboard; Settle(200);
  L(Format('STATE mm writable after Paste text=[%s]', [Trim(mm.Lines.Text)]));

  L('--- K9 multi-select list: click row 2, Ctrl+click row 5');
  R := ml.ItemRect(2);
  ClickAt(ml, 30, (R.Top + R.Bottom) div 2, '1', 1);
  R := ml.ItemRect(5);
  Xdo(['keydown', 'ctrl']); Settle(100);
  ClickAt(ml, 30, (R.Top + R.Bottom) div 2, '1', 1);
  Xdo(['keyup', 'ctrl']); Settle(200);
  L(Format('STATE ml ItemIndex=%d selcount=%d', [ml.ItemIndex, ml.SelCount]));
end;

{ ---- input2: notification paths that need real input and hostile handlers ---- }
var
  JN: Integer;
  JMutated: Boolean;

procedure TMain.J_EcEvent(Sender: TObject);
begin
  Inc(JN);
  L(Format('EVT ec %s idx=%d text=%s', [TComponent(Sender).Name, TComboBox(Sender).ItemIndex, TComboBox(Sender).Text]));
end;

procedure TMain.J_ClbClickCheck(Sender: TObject);
begin
  Inc(JN);
  L('EVT clb ClickCheck');
end;

procedure TMain.J_ClbItemClick(Sender: TObject; Index: Integer);
begin
  L(Format('EVT clb ItemClick index=%d checked=%s', [Index, BoolToStr(TCheckListBox(Sender).Checked[Index], True)]));
end;

procedure TMain.J_LvChkVeto(Sender: TObject; Item: TListItem);
begin
  Inc(JN);
  L(Format('EVT lv2 ItemChecked item=%d checked=%s -> handler sets False', [Item.Index, BoolToStr(Item.Checked, True)]));
  if Item.Checked then Item.Checked := False;
end;

procedure TMain.J_LvSelMutate(Sender: TObject; Item: TListItem; Selected: Boolean);
begin
  L(Format('EVT lv3 SelectItem item=%d selected=%s count=%d', [Item.Index, BoolToStr(Selected, True), TListView(Sender).Items.Count]));
  if Selected and not JMutated then
  begin
    JMutated := True;
    { hostile: remove rows (including the one after the clicked one) while the selection is being reported }
    while TListView(Sender).Items.Count > Item.Index + 1 do
      TListView(Sender).Items.Delete(TListView(Sender).Items.Count - 1);
    L(Format('EVT lv3 handler deleted rows, count=%d', [TListView(Sender).Items.Count]));
  end;
end;

procedure TMain.J_CmbSelectMutate(Sender: TObject);
begin
  Inc(JN);
  L(Format('EVT dd Select idx=%d', [TComboBox(Sender).ItemIndex]));
  if JN < 5 then
  begin
    if ParamStr(2) <> 'noidx' then TComboBox(Sender).ItemIndex := 0;       { must not re-enter }
    if ParamStr(2) <> 'noadd' then TComboBox(Sender).Items.Add('added');   { model change inside the notification }
    L(Format('EVT dd handler done idx=%d', [TComboBox(Sender).ItemIndex]));
  end;
end;

procedure TMain.J_CmbSelectRecreate(Sender: TObject);
begin
  Inc(JN);
  L(Format('EVT dd2 Select idx=%d -> handler changes Style (handle recreation)', [TComboBox(Sender).ItemIndex]));
  if JN = 1 then
    TComboBox(Sender).Style := csDropDown;
end;

procedure TMain.J_CmbCloseUpRecreate(Sender: TObject);
begin
  Inc(JN);
  L('EVT dd4 CloseUp -> handler changes Style (handle recreation)');
  if JN = 1 then TComboBox(Sender).Style := csDropDown;
end;

procedure TMain.J_LvDrawSetsChecked(Sender: TCustomListView; Item: TListItem; State: TCustomDrawState; var DefaultDraw: Boolean);
begin
  Inc(JN);
  { hostile: writes Checked from the draw handler, mostly the value it already has }
  Item.Checked := (Item.Index mod 2) = 0;
end;

procedure TMain.J_LvSelLog(Sender: TObject; Item: TListItem; Selected: Boolean);
begin
  L(Format('EVT %s SelectItem item=%d selected=%s', [TComponent(Sender).Name, Item.Index, BoolToStr(Selected, True)]));
end;

procedure TMain.Drive2;
var
  lv4, lv5: TListView;
  dd4: TComboBox;
  i, x, y: Integer;
  ec, dd, dd2: TComboBox;
  clb: TCheckListBox;
  lv2, lv3: TListView;
  R: TRect;
  cb4: TCheckBox;
  rb: TRadioButton;
begin
  for i := 0 to ControlCount - 1 do Controls[i].Visible := False;
  ec := TComboBox.Create(Self); ec.Name := 'ec'; ec.Parent := Self; ec.SetBounds(10, 10, 200, 28);
  ec.Style := csDropDown; ec.Items.CommaText := 'alpha,beta,gamma'; ec.Text := '';
  ec.OnChange := @J_EcEvent;
  clb := TCheckListBox.Create(Self); clb.Name := 'clb'; clb.Parent := Self; clb.SetBounds(10, 50, 200, 120);
  for i := 0 to 59 do clb.Items.Add('row ' + IntToStr(i));
  clb.OnClickCheck := @J_ClbClickCheck; clb.OnItemClick := @J_ClbItemClick;
  lv2 := TListView.Create(Self); lv2.Name := 'lv2'; lv2.Parent := Self; lv2.SetBounds(230, 10, 260, 160);
  lv2.ViewStyle := vsReport; lv2.Checkboxes := True; lv2.Columns.Add.Caption := 'c'; lv2.Columns[0].Width := 200;
  for i := 0 to 3 do lv2.Items.Add.Caption := 'item ' + IntToStr(i);
  lv2.OnItemChecked := @J_LvChkVeto;
  lv3 := TListView.Create(Self); lv3.Name := 'lv3'; lv3.Parent := Self; lv3.SetBounds(500, 10, 260, 160);
  lv3.ViewStyle := vsReport; lv3.Columns.Add.Caption := 'c'; lv3.Columns[0].Width := 200;
  for i := 0 to 3 do lv3.Items.Add.Caption := 'item ' + IntToStr(i);
  lv3.OnSelectItem := @J_LvSelMutate;
  { Style before Parent: the form already has a handle, so Parent creates the widget at once }
  dd := TComboBox.Create(Self); dd.Name := 'dd'; dd.Style := csDropDownList; dd.Parent := Self; dd.SetBounds(10, 190, 200, 28);
  dd.Items.CommaText := 'one,two,three,four'; dd.ItemIndex := 0;
  dd.OnSelect := @J_CmbSelectMutate;
  dd2 := TComboBox.Create(Self); dd2.Name := 'dd2'; dd2.Style := csDropDownList; dd2.Parent := Self; dd2.SetBounds(230, 190, 200, 28);
  dd2.Items.CommaText := 'one,two,three,four'; dd2.ItemIndex := 0;
  dd2.OnSelect := @J_CmbSelectRecreate;
  cb4 := TCheckBox.Create(Self); cb4.Name := 'cb4'; cb4.Parent := Self; cb4.SetBounds(500, 190, 120, 24);
  cb4.Caption := 'plain'; cb4.OnChange := @CbChange;
  rb := TRadioButton.Create(Self); rb.Name := 'rbj'; rb.Parent := Self; rb.SetBounds(630, 190, 120, 24); rb.Caption := 'radio';
  rb.OnChange := @GenChange;
  Settle(600);
  Xdo(['search', '--name', '^msgmatrix$', 'windowfocus']);
  Settle(400);

  L('--- J1 editable combo: open, pick a row, open, pick the same row again');
  for i := 1 to 2 do
  begin
    JN := 0;
    ClickAt(ec, ec.Width - 10, 14, '1', 1);
    L(Format('STATE ec dropped=%s', [BoolToStr(ec.DroppedDown, True)]));
    if ec.DroppedDown then ClickAt(ec, 40, ec.Height + 50, '1', 1);
    L(Format('STATE ec pass=%d idx=%d text=%s dropped=%s changes=%d', [i, ec.ItemIndex, ec.Text, BoolToStr(ec.DroppedDown, True), JN]));
    if ec.DroppedDown then begin Xdo(['key', 'Escape']); Settle(300); end;
  end;

  L('--- J2 check list box: scroll away and back (rows re-bound), then one click on the check box of row 0');
  for i := 1 to 4 do
  begin
    clb.TopIndex := 40; Settle(150);
    clb.TopIndex := 0; Settle(150);
  end;
  JN := 0;
  R := clb.ItemRect(0);
  x := R.Left + 4;
  while (x <= R.Left + 30) and (JN = 0) do
  begin
    ClickAt(clb, x, (R.Top + R.Bottom) div 2, '1', 1);
    Inc(x, 4);
  end;
  L(Format('STATE clb checked0=%s clickchecks=%d', [BoolToStr(clb.Checked[0], True), JN]));
  clb.Checked[3] := True; clb.State[4] := cbGrayed; clb.ItemEnabled[5] := False;
  L(Format('STATE clb programmatic Checked[3]:=True reads %s, State[4]:=grayed reads %d, ItemEnabled[5]:=False reads %s',
    [BoolToStr(clb.Checked[3], True), Ord(clb.State[4]), BoolToStr(clb.ItemEnabled[5], True)]));
  clb.Checked[3] := False;
  L(Format('STATE clb Checked[3]:=False reads %s', [BoolToStr(clb.Checked[3], True)]));
  JN := 0;
  if x > R.Left + 4 then ClickAt(clb, x - 4, (R.Top + R.Bottom) div 2, '1', 1);
  L(Format('STATE clb second click checked0=%s clickchecks=%d', [BoolToStr(clb.Checked[0], True), JN]));

  L('--- J3 list view: OnItemChecked handler sets Checked back to False');
  JN := 0;
  R := lv2.Items[1].DisplayRect(drBounds);
  y := (R.Top + R.Bottom) div 2;
  x := R.Left + 4;
  while (x <= R.Left + 46) and (JN = 0) do
  begin
    ClickAt(lv2, x, y, '1', 1);
    Inc(x, 4);
  end;
  L(Format('STATE lv2 item1.Checked=%s events=%d', [BoolToStr(lv2.Items[1].Checked, True), JN]));
  { the box must show the LCL value: one more click has to report True again, not False }
  JN := 0;
  if x > R.Left + 4 then ClickAt(lv2, x - 4, y, '1', 1);
  L(Format('STATE lv2 second click item1.Checked=%s events=%d', [BoolToStr(lv2.Items[1].Checked, True), JN]));
  lv2.OnItemChecked := @LvChk;
  lv2.Items[2].Checked := True; Settle(200);
  lv2.Items[2].Checked := False; Settle(200);
  L(Format('STATE lv2 programmatic item2 True then False reads %s', [BoolToStr(lv2.Items[2].Checked, True)]));

  L('--- J4 list view: OnSelectItem handler deletes rows');
  R := lv3.Items[1].DisplayRect(drBounds);
  ClickAt(lv3, R.Left + 70, (R.Top + R.Bottom) div 2, '1', 1);
  L(Format('STATE lv3 count=%d selcount=%d', [lv3.Items.Count, lv3.SelCount]));
  R := lv3.Items[0].DisplayRect(drBounds);
  ClickAt(lv3, R.Left + 70, (R.Top + R.Bottom) div 2, '1', 1);
  L(Format('STATE lv3 count=%d selcount=%d sel0=%s', [lv3.Items.Count, lv3.SelCount, BoolToStr(lv3.Items[0].Selected, True)]));

  L('--- J5 drop-down list: OnSelect handler sets ItemIndex and adds an item');
  JN := 0;
  dd.OnDropDown := @CmbDropDown; dd.OnCloseUp := @CmbCloseUp;
  L(Format('GEOM dd bounds=%s screen=%d,%d visible=%s enabled=%s', [RS(dd.BoundsRect), dd.ClientToScreen(Point(0, 0)).X, dd.ClientToScreen(Point(0, 0)).Y, BoolToStr(dd.Visible, True), BoolToStr(dd.Enabled, True)]));
  ClickAt(dd, 60, 14, '1', 1);
  L(Format('STATE dd dropped=%s focused=%s', [BoolToStr(dd.DroppedDown, True), BoolToStr(dd.Focused, True)]));
  if not dd.DroppedDown then
  begin
    ClickAt(dd, dd.Width - 12, 14, '1', 1);
    L(Format('STATE dd after click on the arrow dropped=%s', [BoolToStr(dd.DroppedDown, True)]));
  end;
  Xdo(['key', 'Down']); Settle(250); Xdo(['key', 'Down']); Settle(250); Xdo(['key', 'Return']); Settle(450);
  L(Format('STATE dd idx=%d count=%d dropped=%s selects=%d', [dd.ItemIndex, dd.Items.Count, BoolToStr(dd.DroppedDown, True), JN]));
  if dd.DroppedDown then begin Xdo(['key', 'Escape']); Settle(300); end;

  L('--- J6 plain check box and radio button: one click each');
  ClickAt(cb4, 8, 12, '1', 1);
  NChange := 0;
  ClickAt(rb, 8, 12, '1', 1);
  L(Format('STATE cb4=%s rbj=%s radio changes=%d', [BoolToStr(cb4.Checked, True), BoolToStr(rb.Checked, True), NChange]));

  L('--- J7 drop-down list: OnSelect handler changes Style (handle recreated inside the notification)');
  JN := 0;
  dd2.OnDropDown := @CmbDropDown; dd2.OnCloseUp := @CmbCloseUp;
  ClickAt(dd2, 60, 14, '1', 1);
  L(Format('STATE dd2 dropped=%s', [BoolToStr(dd2.DroppedDown, True)]));
  Xdo(['key', 'Down']); Settle(250); Xdo(['key', 'Down']); Settle(250); Xdo(['key', 'Return']); Settle(450);
  Settle(300);
  L(Format('STATE dd2 idx=%d text=%s style=%d selects=%d', [dd2.ItemIndex, dd2.Text, Ord(dd2.Style), JN]));
  if dd2.DroppedDown then begin Xdo(['key', 'Escape']); Settle(300); end;

  L('--- J9 multi-select list view: click row 0, ctrl+click row 2, ctrl+click row 0, click row 1');
  lv4 := TListView.Create(Self); lv4.Name := 'lv4'; lv4.MultiSelect := True; lv4.Parent := Self; lv4.SetBounds(10, 270, 260, 150);
  lv4.ViewStyle := vsReport; lv4.Columns.Add.Caption := 'c'; lv4.Columns[0].Width := 200;
  for i := 0 to 3 do lv4.Items.Add.Caption := 'item ' + IntToStr(i);
  lv4.OnSelectItem := @J_LvSelLog;
  Settle(400);
  R := lv4.Items[0].DisplayRect(drBounds);
  ClickAt(lv4, R.Left + 70, (R.Top + R.Bottom) div 2, '1', 1);
  L(Format('STATE lv4 selcount=%d', [lv4.SelCount]));
  R := lv4.Items[2].DisplayRect(drBounds);
  Xdo(['keydown', 'ctrl']); ClickAt(lv4, R.Left + 70, (R.Top + R.Bottom) div 2, '1', 1); Xdo(['keyup', 'ctrl']); Settle(200);
  L(Format('STATE lv4 selcount=%d', [lv4.SelCount]));
  R := lv4.Items[0].DisplayRect(drBounds);
  Xdo(['keydown', 'ctrl']); ClickAt(lv4, R.Left + 70, (R.Top + R.Bottom) div 2, '1', 1); Xdo(['keyup', 'ctrl']); Settle(200);
  L(Format('STATE lv4 selcount=%d', [lv4.SelCount]));
  R := lv4.Items[1].DisplayRect(drBounds);
  ClickAt(lv4, R.Left + 70, (R.Top + R.Bottom) div 2, '1', 1);
  L(Format('STATE lv4 selcount=%d sel1=%s', [lv4.SelCount, BoolToStr(lv4.Items[1].Selected, True)]));
  lv4.Items[3].Selected := True; lv4.Items[1].Selected := False; Settle(200);
  L(Format('STATE lv4 after code select 3, deselect 1: selcount=%d', [lv4.SelCount]));

  L('--- J10 list view with a selected row: change ViewStyle (handle recreated), then MultiSelect');
  lv4.ViewStyle := vsList; Settle(400);
  L(Format('STATE lv4 vsList selcount=%d sel3=%s', [lv4.SelCount, BoolToStr(lv4.Items[3].Selected, True)]));
  lv4.ViewStyle := vsReport; Settle(400);
  lv4.MultiSelect := False; Settle(400);
  L(Format('STATE lv4 single selcount=%d sel3=%s', [lv4.SelCount, BoolToStr(lv4.Items[3].Selected, True)]));

  L('--- J11 list view: OnCustomDrawItem writes Item.Checked');
  JN := 0;
  lv5 := TListView.Create(Self); lv5.Name := 'lv5'; lv5.Checkboxes := True; lv5.Parent := Self; lv5.SetBounds(290, 270, 260, 150);
  lv5.ViewStyle := vsReport; lv5.Columns.Add.Caption := 'c'; lv5.Columns[0].Width := 200;
  lv5.OnCustomDrawItem := @J_LvDrawSetsChecked;
  for i := 0 to 5 do lv5.Items.Add.Caption := 'item ' + IntToStr(i);
  Settle(600);
  lv5.Items[1].Caption := 'changed'; Settle(400);
  L(Format('STATE lv5 draw handler ran=%s (bounded=%s) checked0=%s checked1=%s', [BoolToStr(JN > 0, True), BoolToStr(JN < 2000, True),
    BoolToStr(lv5.Items[0].Checked, True), BoolToStr(lv5.Items[1].Checked, True)]));
  lv5.OnCustomDrawItem := nil;

  L('--- J12 drop-down list: OnCloseUp handler changes Style (handle recreated inside the native close)');
  dd4 := TComboBox.Create(Self); dd4.Name := 'dd4'; dd4.Style := csDropDownList; dd4.Parent := Self; dd4.SetBounds(570, 270, 180, 28);
  dd4.Items.CommaText := 'one,two,three,four'; dd4.ItemIndex := 0;
  dd4.OnCloseUp := @J_CmbCloseUpRecreate;
  Settle(400);
  JN := 0;
  ClickAt(dd4, 60, 14, '1', 1);
  Xdo(['key', 'Down']); Settle(250); Xdo(['key', 'Down']); Settle(250); Xdo(['key', 'Return']); Settle(600);
  L(Format('STATE dd4 idx=%d style=%d closeups=%d dropped=%s', [dd4.ItemIndex, Ord(dd4.Style), JN, BoolToStr(dd4.DroppedDown, True)]));
  if dd4.DroppedDown then begin Xdo(['key', 'Escape']); Settle(300); end;

  L('--- J13 editable combo: pick a row, then type a character into the edit');
  if ec.DroppedDown then begin Xdo(['key', 'Escape']); Settle(300); end;
  ClickAt(ec, 40, 14, '1', 1);
  Xdo(['key', 'End']); Settle(150); Xdo(['key', 'q']); Settle(400);
  L(Format('STATE ec after typing idx=%d text=%s', [ec.ItemIndex, ec.Text]));

  L('--- J8 drop-down list whose Style was set after the handle existed: click on the text, then on the arrow');
  dd := TComboBox.Create(Self); dd.Name := 'dd3'; dd.Parent := Self; dd.SetBounds(450, 230, 200, 28);
  dd.Style := csDropDownList; dd.Items.CommaText := 'one,two,three,four'; dd.ItemIndex := 0;
  Settle(400);
  ClickAt(dd, 60, 14, '1', 1);
  L(Format('STATE dd3 click on text dropped=%s', [BoolToStr(dd.DroppedDown, True)]));
  if dd.DroppedDown then begin Xdo(['key', 'Escape']); Settle(300); end;
  ClickAt(dd, dd.Width - 12, 14, '1', 1);
  L(Format('STATE dd3 click on arrow dropped=%s', [BoolToStr(dd.DroppedDown, True)]));
  if dd.DroppedDown then begin Xdo(['key', 'Escape']); Settle(300); end;
end;

var
  Main: TMain;
begin
  Application.Initialize;
  Application.CreateForm(TMain, Main);
  Application.Run;
end.
