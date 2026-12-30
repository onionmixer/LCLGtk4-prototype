{
 *****************************************************************************
 *                               gtk4widgets.pas                             *
 *                               -------------                               *
 *                                                                           *
 *                                                                           *
 *****************************************************************************

 *****************************************************************************
  This file is part of the Lazarus Component Library (LCL)

  See the file COPYING.modifiedLGPL.txt, included in this distribution,
  for details about the license.
 *****************************************************************************
}

unit Gtk4Widgets;

{$mode objfpc}{$H+}
{$i gtk4defines.inc}

interface

uses
  {$IFDEF UNIX}dynlibs,{$ENDIF}
  Classes, SysUtils, types, math,
  // LCL
  Controls, StdCtrls, ExtCtrls, Buttons, ComCtrls, Graphics, Dialogs, Forms, Menus, ExtDlgs,
  Spin, CheckLst, PairSplitter, LCLType, LMessages, LCLMessageGlue, LCLIntf,
  // LazUtils
  GraphType, LazUtilities, LCLProc, LazLoggerBase, LazUTF8, Maps,
  // GTK4
  LazGtk4, LazGdk4, LazGObject2, LazGLib2, LazGio2, LazCairo1, LazPango1, LazGdkPixbuf2,
  LazGsk4, LazGtk4_Compat, gtk4objects, gtk4procs, gtk4private, Gtk4CellRenderer;

const
  GTK4_COORD_SANITY_LIMIT = 1000000;

type
  TByteSet = set of byte;

  // records
  TPaintData = record
    PaintWidget: PGtkWidget;
    ClipRect: PRect;
    ClipRegion: Pcairo_region_t;
  end;

  TDefaultRGBA = record
    R: Double;
    G: Double;
    B: Double;
    Alpha: Double;
  end;

  TGtk4WidgetType = (wtWidget, wtStaticText, wtProgressBar, wtLayout,
    wtContainer, wtMenuBar, wtMenu, wtMenuItem, wtEntry, wtSpinEdit,
    wtNotebook, wtTabControl, wtComboBox,
    wtGroupBox, wtCalendar, wtTrackBar, wtScrollBar,
    wtScrollingWin, wtListBox, wtListView, wtCheckListBox, wtMemo, wtTreeModel,
    wtCustomControl, wtScrollingWinControl,
    wtWindow, wtDialog, wtHintWindow, wtGLArea);
  TGtk4WidgetTypes = set of TGtk4WidgetType;

  { TGtk4Widget }

  { Parts of TGtk4Widget.GtkEventKey to run: the key-down/up delivery
    (CN_/LM_KEYDOWN, Tab, context menu, FKeysToEat tail) and the character
    block (UTF8KeyPress / CN_CHAR / LM_CHAR). The default runs both, exactly
    as before; a pre-dispatch caller can run one part at a time. }
  TGtk4KeyPart = (kpKeyDown, kpChar);
  TGtk4KeyParts = set of TGtk4KeyPart;


  TGtk4Widget = class(TGtk4Object, IUnknown)
  strict private
    FCairoContext: Pcairo_t;
    FCentralWidgetRGBA: array [0{GTK_STATE_NORMAL}..4{GTK_STATE_INSENSITIVE}] of TDefaultRGBA;
    FContext: HDC;
    FWidgetCssProvider: PGtkCssProvider;
    FWidgetCssFont: String;
    FLclFontDecoration: String;
    FWidgetCssFgColor: String;
    FWidgetCssBgColor: String;
    FWidgetCssBorder: String;
    FEnterLeaveTime: Cardinal;
    FFocusableByMouse: Boolean; {shell we call SetFocus on mouse down. Default = False}
    FVisibleState: Boolean;
    FOwner: PGtkWidget;
    FPaintData: TPaintData;
    FProps: TStringList;
    FWidgetRGBA: array [0{GTK_STATE_NORMAL}..4{GTK_STATE_INSENSITIVE}] of TDefaultRGBA;
    procedure ApplyWidgetCss(const ACss: String);
    function GetCairoContext: Pcairo_t;
    function GetEnabled: Boolean;
    function GetFont: PPangoFontDescription;
    function GetStyleContext: PGtkStyleContext;
    function GetVisible: Boolean;
    procedure SetEnabled(AValue: Boolean);
    procedure SetFont(AValue: PPangoFontDescription);
    procedure SetVisible(AValue: Boolean);
    procedure SetStyleContext(AValue: PGtkStyleContext);
    class procedure destroy_event(widget: PGtkWidget; data: gpointer); cdecl;
  protected
    FCentralWidget: PGtkWidget;
    FDesignerDC: HDC;       { Non-zero during designer paint phase 2 (selection handles) }
    FHasPaint: Boolean;
    FKeysToEat: TByteSet;
    FLastKeyVal: Word;    { For auto-repeat detection: last key pressed }
    FLastKeyPress: Boolean; { True if last key event was a press }
    FLastMotionPos: TPoint;               { Motion dedup: last delivered client pos }
    FLastMotionState: TGdkModifierType;   { Motion dedup: last modifier/button state }
    FLastMotionValid: Boolean;            { False until first motion after enter/leave }
    FChromeSeq: Boolean;                  { current button sequence began on native chrome (scrollbar): not for the LCL }
    FCtxMenuAtPress: Boolean;             { the right press in flight was kept from GTK: LM_CONTEXTMENU goes with it }
    FCtxMenuSent: Boolean;                { ... and was sent: the release does not send another }
    FHeldButtons: set of 0..31;           { buttons this controller has seen pressed and not yet released }
    FSeqOtherOwner: Boolean;              { current button sequence targets a descendant LCL control's widget tree: not for this control }
    FIMContext: PGtkIMContext; { GTK4: Input method context for CJK/Hangul etc. }
    FComposeText: string;               { the composition shown (FIMContext) }
    FCapturedKeyText: string;           { the character of FCapturedKeyEv }
    FIMPreeditActive: Boolean; { True while in preedit composition (CJK/Hangul) }
    FIMSkipDelete: Boolean;    { First preedit-changed after start: no REPLACE flag }
    FKeyCaptureCtl: PGtkEventController; { CAPTURE key controller (HasKeyCapture), owned reference }
    FComposeKeyPast: array[0..7] of PGdkEvent; { H5, H14: the presses held last while composing, owned references }
    FComposeKeyPastNext: Integer;
    FComposeKeyEv: PGdkEvent;            { the one of them held now }
    FComposeKeyUp: PGdkEvent;            { its release, if that came meanwhile, owned reference }
    FComposeKeyWaits: Boolean;           { ... it is held still }
    FComposeKeyCtl: PGtkEventController; { Gtk4ComposeDeclinedCB; owned reference }
    FIMKeyCtl: PGtkEventController;      { the key controller with FIMContext, not owned }
    FComposeKeyPassed: Boolean;          { the CAPTURE controller has it again }
    FComposeKeyTimer: guint;             { ... until this at the latest (0 = none) }
    FCapturedKeyEv: PGdkEvent;           { the press last delivered from it, owned reference }
    FCapturedKeyHandled: Boolean;        { the LCL used that press }
    FCapturedKeyConsumed: Boolean;       { ... and what was answered for it }
    FCapturePressed: array of guint;     { mirror of that controller's pressed_keys }
    FPopKeyIdle: guint;                  { the press held back by Gtk4PopupKeyPressedCB: source id, 0 = none }
    FPopKeyVal, FPopKeyCode: guint;      { ... and that key }
    FPopKeyState: TGdkModifierType;
    FPopKeyHeld: Boolean;                { the press going to GtkEventKey is that one }
    FPopKeyDropUp: guint;                { its release is not delivered (0 = none), see Gtk4PopupKeyDeliverHeld }
    FTypeAhead: string;                  { TypeAheadFind: the characters typed so far }
    FTypeAheadTick: QWord;               { ... and when the last one came }
    FPaintArea: PGtkDrawingArea; { GTK4: overlay drawing area for custom painting }
    FParams: TCreateParams;
    fText: string;
    FOwnWidget: Boolean;
    FWidget: PGtkWidget;
    FWidgetType: TGtk4WidgetTypes;
    // IUnknown implementation
    function QueryInterface(constref iid: TGuid; out obj): LongInt; {$IFDEF WINDOWS}stdcall{$ELSE}cdecl{$ENDIF};
    function _AddRef: LongInt; {$IFDEF WINDOWS}stdcall{$ELSE}cdecl{$ENDIF};
    function _Release: LongInt; {$IFDEF WINDOWS}stdcall{$ELSE}cdecl{$ENDIF};
    function EatArrowKeys(const AKey: Word): Boolean; virtual;
    function ArrowKeysNative: Boolean; virtual;
    function ArrowKeysToLCL: Boolean; virtual;
    { Keys a focus child of the widget takes before the LCL key controller
      sees them (see Gtk4KeyCapturePressedCB). }
    function HasKeyCapture: Boolean; virtual;
    function WantsKeyAtCapture(keyval: guint; state: TGdkModifierType): Boolean; virtual;
    function KeyDownBeforeIM: Boolean; virtual;
    function ComposeKeyHeldBefore(AEv: PGdkEvent): Boolean;
    function ComposeKeyHold(AEv: PGdkEvent; keyval: guint): Boolean;
    function ComposeKeyUpHold(AEv: PGdkEvent): Boolean;
    procedure ComposeWatchText(AText: PGtkWidget);
    procedure ComposeKeyGo;
    procedure ComposeKeyForget;
    { A key press the LCL neither handled nor cleared: what the native widget
      of the other widgetsets does with it and GTK's does not. True = done. }
    function KeyLeftByLCL(AVK: Word; state: TGdkModifierType): Boolean; virtual;
    { The same for a character key: a list that goes to the item beginning
      with what was typed (N-290). True = done. }
    function TypeAheadKey(keyval: guint; state: TGdkModifierType): Boolean; virtual;
    function TypeAheadText(AModel: Pointer; APos: guint): string; virtual;
    procedure RightPressSelect({%H-}X, {%H-}Y: Integer); virtual;
    function TypeAheadFind(AModel: Pointer; ACurrent: guint; keyval: guint;
      state: TGdkModifierType; out AFound: guint): Boolean;
    { Whether the LCL key controller of this widget gets an input method
      context (see InitializeWidget). }
    function KeyControllerUsesIM: Boolean; virtual;
    { Offset of the LCL client area origin within the widget (e.g. a form's
      menu bar, a notebook's tab bar).  Used by ClientToScreen/ScreenToClient
      so that TWinControl.ClientOrigin points at the real client area —
      required for ControlAtPos hit-testing (hints, drag targets). }
    function GetClientAreaOffset: TPoint; virtual;
    function getText: String; virtual;
    procedure setText(const AValue: String); virtual;
    function GetContext: HDC; virtual;
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; virtual;
    procedure DetachEvents; virtual;
    procedure DestroyWidget; virtual;
    procedure DoBeforeLCLPaint; virtual;
    procedure SetupPaintArea(AOverlay: PGtkOverlay);

    function GetColor: TColor; virtual;
    procedure SetColor(AValue: TColor); virtual;
    function GetFontColor: TColor; virtual;
    procedure SetFontColor(AValue: TColor); virtual;
    function GetWidget:PGtkWidget;
  public
    LCLObject: TWinControl;
  public
    function CanSendLCLMessage: Boolean;
    constructor Create(const AWinControl: TWinControl; const AParams: TCreateParams); virtual; overload;
    constructor CreateFrom(const AWinControl: TWinControl; AWidget: PGtkWidget); virtual;

    procedure InitializeWidget; virtual;
    procedure UpdateWidgetConstraints;virtual;
    procedure DeInitializeWidget;
    procedure RecreateWidget;
    procedure DestroyNotify({%H-}AWidget: PGtkWidget); virtual;
    destructor Destroy; override;

    function CanFocus: Boolean; virtual;
    function GetFocusableByMouse: Boolean;
    function getClientOffset: TPoint; virtual;
    function getWidgetPos: TPoint; virtual;

    procedure OffsetMousePos(APoint: PPoint); virtual;

    function ClientToScreen(var P:TPoint):boolean;
    function BoxOriginToScreen(out P: TPoint): Boolean;
    function ScreenToClient(var P: TPoint): Integer;

    function DeliverMessage(var Msg; const AIsInputEvent: Boolean = False): LRESULT; virtual;
    function DeliverKeyContextMenu: Boolean;
    procedure PopupKeyAttach(APopover: PGtkWidget);
    procedure PopupKeyFlush;
    function GtkEventMouseEnterLeave(Sender: PGtkWidget; Event: PGdkEvent): Boolean; virtual; cdecl;
    function GtkEventKey(Sender: PGtkWidget; Event: PGdkEvent; AKeyPress: Boolean;
      AParts: TGtk4KeyParts = [kpKeyDown, kpChar]; AHandled: PBoolean = nil): Boolean; virtual; cdecl;
    function GtkEventMouse(Sender: PGtkWidget; Event: PGdkEvent): Boolean; virtual; cdecl;
    function GtkEventMouseMove(Sender: PGtkWidget; Event: PGdkEvent): Boolean; virtual; cdecl;
    function GtkEventPaint(Sender: PGtkWidget; AContext: Pcairo_t): Boolean; virtual; cdecl;
    procedure GtkEventDesignerPaint(Sender: PGtkWidget; AContext: Pcairo_t);
    procedure GtkEventFocus(Sender: PGtkWidget; Event: PGdkEvent); cdecl;
    procedure GtkEventDestroy; cdecl;
    function IsValidHandle: Boolean;
    function IsWidgetOk: Boolean; virtual;
    function IsIconic: Boolean; virtual;

    function getType: TGType;
    function getTypeName: PgChar;

    procedure lowerWidget; virtual;
    procedure raiseWidget; virtual;
    procedure stackUnder(AWidget: PGtkWidget); virtual;

    function GetCapture: TGtk4Widget; virtual;
    function SetCapture: HWND; virtual;

    function getClientRect: TRect; virtual;
    function getClientBounds: TRect; virtual;

    procedure SetBounds(ALeft,ATop,AWidth,AHeight:integer);virtual;
    procedure SetLclFont(const AFont:TFont);virtual;

    function GetContainerWidget: PGtkWidget; virtual;
    function GetClientOriginWidget: PGtkWidget; virtual;   { widget whose (0,0) is the LCL client origin (mouse, ClientToScreen) }
    function GetPosition(out APoint: TPoint): Boolean; virtual;
    procedure Release; override;
    procedure Hide; virtual;
    function getParent: TGtk4Widget;
    function GetWindow: PGdkWindow; virtual;
    procedure Move(ALeft, ATop: Integer);
    procedure Activate; virtual;
    procedure preferredSize(var PreferredWidth, PreferredHeight: integer; {%H-}WithThemeSpace: Boolean); virtual;
    procedure SetBorderStyle(AValue: TBorderStyle);
    procedure SetCursor(ACursor: HCURSOR);
    procedure SetFocus; virtual;
    procedure SetParent(AParent: TGtk4Widget; const ALeft, ATop: Integer); virtual;
    procedure Show; virtual;
    procedure ShowAll; virtual;
    procedure Update(ARect: PRect); virtual;
    property CairoContext: Pcairo_t read GetCairoContext;
    property Color: TColor read GetColor write SetColor;
    property Context: HDC read GetContext;
    property DesignerDC: HDC read FDesignerDC;
    property Enabled: Boolean read GetEnabled write SetEnabled;
    property Font: PPangoFontDescription read GetFont write SetFont;
    property FontColor: TColor read GetFontColor write SetFontColor;
    property IMContext: PGtkIMContext read FIMContext;
    property KeysToEat: TByteSet read FKeysToEat write FKeysToEat;
    property PaintData: TPaintData read FPaintData write FPaintData;
    property StyleContext: PGtkStyleContext read GetStyleContext write SetStyleContext;
    property Text: String read getText write setText;
    property Visible: Boolean read GetVisible write SetVisible;
    property Widget: PGtkWidget read GetWidget;
    property WidgetType: TGtk4WidgetTypes read FWidgetType;
  end;

  { TGtk4Editable }

  TGtk4Editable = class(TGtk4Widget)
  private
    FSelStartPending: Boolean;    { setSelStart is deferred, see ApplyPendingSelStart }
    FPendingSelStart: Integer;    { valid only while FSelStartPending }
    FPendingSelStartIdle: guint;  { g_idle_add_full id of the deferred apply, 0 = none }
    function GetReadOnly: Boolean;
    procedure SetReadOnly(AValue: Boolean);
  protected
    FSelCodeSeq: Cardinal;     // counts SelSetByCode
    PrivateCursorPos: Integer; // used only for delayed selStart and selLength
    PrivateSelection: Integer;
    function getCaretPos: TPoint; virtual;
    procedure SetCaretPos(AValue: TPoint); virtual;
    procedure ApplyPendingSelStart;
    procedure CancelPendingSelStart;
    procedure SelSetByCode; virtual;   { the LCL sets the caret or the selection }
    procedure SelSetDone(AHadSel: Boolean; AOldStart, AOldEnd: gint); virtual;  { ... has set a selection (the one before) }
  public
    function DeliverMessage(var Msg; const AIsInputEvent: Boolean = False): LRESULT; override;
    procedure DetachEvents; override;
    function getSelStart: Integer; virtual;
    function getSelLength: Integer; virtual;
    procedure setSelStart(AValue: Integer); virtual;
    procedure setSelLength(AValue: Integer); virtual;
    property CaretPos: TPoint read GetCaretPos write SetCaretPos;
    property ReadOnly: Boolean read GetReadOnly write SetReadOnly;
  end;

  { TGtk4Entry }

  { A key event the delegate pre-dispatch delivered to the LCL from the
    CAPTURE phase (owned gdk_event_ref). Used to skip the duplicate in the
    outer BUBBLE controller and to recognize a re-queued (IM replay) event. }
  TGtk4DeliveredKeyEvent = record
    Ev: PGdkEvent;
    Consumed: Boolean;
    InProgress: Boolean;
  end;

  { what a write by code does with the undo history of an entry (Gtk4UndoWriteBegin) }
  TGtk4UndoWrite = (uwNone, uwOff, uwLater);

  { A character typed over a selection: GtkText deletes the selection before
    it emits insert-text, where the LCL may still refuse the character
    (OnKeyPress clears it; measured: the selected text was gone, qt5 and gtk2
    keep it). That delete is held back until the insert-text hook has the
    answer. Used by the edit (and spin edit) and by the editable combo box;
    see the Gtk4SelHold* routines. }
  TGtk4SelHold = record
    Armed: Boolean;        { a text key press is being dispatched and nothing
                             was changed for it yet }
    Held: Boolean;         { a delete of the selection is held back }
    Reselect: Boolean;     { the character was refused: select again once
                             GtkText has dropped the selection }
    HStart, HEnd: gint;    { the selection, characters }
    HCaret: gint;          { where the caret was (one of the two) }
    HHash: Cardinal;       { what it held (a hash; no copy of the text is
                             kept) and how long the whole text was: checked
                             before acting }
    HLen: Integer;
    Changes: Cardinal;     { counts the other changes of the text }
    HChanges: Cardinal;    { Changes when the delete was held back }
    Idle: guint;           { idle that ends the hold, 0 = none }
    ReselUntil: gint64;    { until then a selection that is dropped again is
                             put back, 0 = not }
    ReselTries: Integer;
    Recaret: Boolean;      { the character was refused and a handler had moved
                             the caret or changed the text: put the caret
                             (RBound..RPos) back where the handler left it }
    RBound, RPos: gint;
    RChanges: Cardinal;    { Changes and the length of the text then }
    RLen: Integer;
    CodeAt: gint64;        { when the LCL last set the caret or the selection }
    GUntil: gint64;        { ReselUntil as Gtk4SelHoldGuard set it }
    GSeq: Cardinal;        { Gtk4SelClaimSeq then, 0 = not from there }
    HadSel: Boolean;       { there was a selection at the last notification }
    LostAt: gint64;        { when it went away (Gtk4SelHoldGuard) }
    HOwner: Pointer;       { what this field puts into the PRIMARY clipboard,
                             nil = not known yet; only compared (N-296) }
  end;

  TGtk4Entry = class(TGtk4Editable)
  private
    FUndoBaseline: String;   { text at the last programmatic setText; used to
                               approximate CanUndo (GtkText exposes no can-undo). }
    FDelegateKeyPending: Boolean;     { an unmodified key press is in flight on
                                        the inner GtkText — gates OnKeyPress }
    FSuppressInsertFeedback: Boolean; { guards programmatic + re-entrant inserts }
    FChangesReported: PtrUInt;        { "changed" passed on to the LCL, counted }
    FSuppressChanged: Boolean;        { the next "changed" is the delete half of
                                        a replace by code: not reported }
    FPendingKeyText: String;          { unicode text of the pending unmodified
                                        key — identifies raw-key bypass inserts }
    FPreeditText: String;             { observed IM preedit on the delegate }
    FDeferredText: String;            { raw key text deferred until the pending
                                        IM commit lands (fcitx5-gtk4 ordering) }
    FFlushingDeferred: Boolean;       { re-entrancy: flushing FDeferredText }
    FSel: TGtk4SelHold;               { a character typed over a selection }
    FTypedMark: Boolean;              { a typed character is about to be inserted }
    FTypedPos, FTypedLen: gint;       { ... at this position, the length before }
    { Delegate pre-dispatch (PLAN_GTK4_KEY_PREDISPATCH.md §15): }
    FDelegateKeyCtl: PGtkEventController; { CAPTURE key controller on the GtkText }
    FGtkPressedShadow: array of guint;     { mirror of that controller's pressed_keys:
                                             keyvals whose press we consumed - GTK will
                                             swallow their release at this controller }
    FDelivered: array of TGtk4DeliveredKeyEvent; { capture-delivered events, FIFO }
    function GetAlignment: TAlignment;
    procedure SetAlignment(AValue: TAlignment);
  protected
    function EatArrowKeys(const AKey: Word): Boolean; override;
    procedure SelSetByCode; override;
    procedure SelSetDone(AHadSel: Boolean; AOldStart, AOldEnd: gint); override;
    procedure InsertText(const atext:pchar;len:gint;var pos:gint;edt:TGtk4Entry);cdecl;
    function getText: String; override;
    procedure setText(const AValue: String); override;
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
    procedure DetachEvents; override;
    { pre-dispatch bookkeeping }
    function ShadowHas(AKeyval: guint): Boolean;
    procedure ShadowAdd(AKeyval: guint);
    procedure ShadowRemove(AKeyval: guint);
    function FindDelivered(AEv: PGdkEvent): Integer;
    function AddDelivered(AEv: PGdkEvent): Integer;
    procedure FinalizeConsumedPress(AKeyval: guint);
  public
    procedure SetFocus; override;
    { False = the delegate CAPTURE controller only records (TGtk4SpinEdit until
      its own pre-dispatch policy exists). }
    function KeyPreDispatchEnabled: Boolean; virtual;
    { the pre-dispatch kept Return from the widget (the LCL did not use it up,
      it is kept by the rule of GtkEventKey): what the widget does on Return
      besides inserting nothing }
    procedure KeyReturnKept; virtual;
    { False: text GTK writes into the entry while this key is down is not typed
      text (no OnKeyPress from it), see Gtk4EntryDelegateKeyPressCB }
    function KeyCanTypeText(keyval: guint): Boolean; virtual;
    { True if this GdkEvent was already delivered to the LCL from the delegate
      CAPTURE controller (the outer BUBBLE controller must skip it). }
    function WasDeliveredAtCapture(AEv: PGdkEvent): Boolean;
    procedure SetBounds(Left,Top,Width,Height:integer);override;
    procedure InitializeWidget; override;
    procedure UpdateWidgetConstraints;override;
    procedure SetEchoMode(AVisible: Boolean);
    procedure SetMaxLength(AMaxLength: Integer);
    procedure SetPasswordChar(APasswordChar: Char);
    procedure SetNumbersOnly(ANumbersOnly:boolean);
    procedure SetTextHint(const AHint:string);
    procedure SetFrame(const aborder:boolean);
    function GetTextHint:string;
    function IsWidgetOk: Boolean; override;
    { Approximate CanUndo: GtkText/GtkEntry expose no can-undo query, so we
      report whether the current text differs from the last programmatically-set
      value (undoing user edits back to that baseline clears it). }
    function GetCanUndoState: Boolean;
    procedure SetSelText(const AValue: String);
    property Alignment: TAlignment read GetAlignment write SetAlignment;
    property TextHint:string read GetTextHint write SetTextHint;
  end;

  { TGtk4SpinEdit }

  TGtk4SpinEdit = class(TGtk4Entry)
  private
    function GetMaximum: Double;
    function GetMinimum: Double;
    function GetNumDigits: Integer;
    function GetNumeric: Boolean;
    function GetStep: Double;
    function GetValue: Double;
    procedure SetNumDigits(AValue: Integer);
    procedure SetNumeric(AValue: Boolean);
    procedure SetStep(AValue: Double);
    procedure SetValue(AValue: Double);
  private
    FOutputWriting: Boolean;  { GtkSpinButton is about to write its text anew, see Gtk4SpinOutputCB }
    FRestoring: Boolean;      { ... the text of the value it has, into an emptied field (Gtk4SpinInputCB): no change }
    FCodeWrite: Boolean;      { the value is being set by the LCL }
    FCodeInsert: Boolean;     { ... and GTK is about to write its text }
    FFromText: Boolean;       { "input" ran: the "output" that follows takes the text over }
    FSelectAfter: Boolean;    { the value was stepped: all of the new text is selected }
    FOutputIdle: guint;       { the source that ends FOutputWriting (0 = none) }
  protected
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
    function EatArrowKeys(const {%H-}AKey: Word): Boolean; override;
    function ArrowKeysNative: Boolean; override;
    procedure DetachEvents; override;
  public
    procedure InitializeWidget; override;
    function KeyPreDispatchEnabled: Boolean; override;
    procedure KeyReturnKept; override;
    function KeyCanTypeText(keyval: guint): Boolean; override;
    function IsWidgetOk: Boolean; override;
    procedure SetRange(AMin, AMax: Double);
    property Minimum: Double read GetMinimum;
    property Maximum: Double read GetMaximum;
    property Numeric: Boolean read GetNumeric write SetNumeric;
    property NumDigits: Integer read GetNumDigits write SetNumDigits;
    property Step: Double read GetStep write SetStep;
    property Value: Double read GetValue write SetValue;
  end;

  { TGtk4Range }

  TGtk4Range = class(TGtk4Widget)
  private
    function GetPosition: Integer; reintroduce;
    function GetRange: TPoint;
    procedure SetPosition(AValue: Integer);
    procedure SetRange(AValue: TPoint);
  public
    procedure InitializeWidget; override;
    procedure SetStep(AStep: Integer; APageSize: Integer);
    property Range: TPoint read GetRange write SetRange;
    property Position: Integer read GetPosition write SetPosition;
  end;

  { TGtk4TrackBar }

  TGtk4TrackBar = class(TGtk4Range)
  private
    FOrientation: TTrackBarOrientation;
    function GetReversed: Boolean;
    procedure SetReversed(AValue: Boolean);
  protected
    function KeyLeftByLCL(AVK: Word; state: TGdkModifierType): Boolean; override;
    function ArrowKeysNative: Boolean; override;
    function KeyControllerUsesIM: Boolean; override;
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
  public
    procedure SetBounds(ALeft,ATop,AWidth,AHeight:integer);override;
    function GetTrackBarOrientation: TTrackBarOrientation;
    procedure SetScalePos(AValue: TTrackBarScalePos);
    procedure SetTickMarks(AValue: TTickMark; ATickStyle: TTickStyle);
    property Reversed: Boolean read GetReversed write SetReversed;
  end;

  { TGtk4ScrollBar }

  TGtk4ScrollBar = class(TGtk4Range)
  protected
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
  public
    procedure DetachEvents; override;
    procedure SetParams;
  end;

  { TGtk4ProgressBar }

  TGtk4ProgressBar = class(TGtk4Widget)
  private
    function GetOrientation: TProgressBarOrientation;
    function GetPosition: Integer; reintroduce;
    function GetShowText: Boolean;
    function GetStyle: TProgressBarStyle;
    procedure SetOrientation(AValue: TProgressBarOrientation);
    procedure SetPosition(AValue: Integer);
    procedure SetShowText(AValue: Boolean);
    procedure SetStyle(AValue: TProgressBarStyle);
  protected
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
  public
    procedure InitializeWidget; override;
    property Orientation: TProgressBarOrientation read GetOrientation write SetOrientation;
    property Position: Integer read GetPosition write SetPosition;
    property ShowText: Boolean read GetShowText write SetShowText;
    property Style: TProgressBarStyle read GetStyle write SetStyle;
  end;

  { TGtk4Calendar }

  TGtk4Calendar = class(TGtk4Widget)
  private
    FMinDate: TDateTime;
    FMaxDate: TDateTime;
    FUpdatingDate: Boolean;
  protected
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
  public
    procedure GetDate(out AYear, AMonth, ADay: LongWord);
    procedure SetDate(const AYear, AMonth, ADay: LongWord);
    procedure SetDisplayOptions(const ADisplayOptions: TGtkCalendarDisplayOptions);
    procedure SetMinMaxDate(AMinDate, AMaxDate: TDateTime);
    procedure RemoveMinMaxDates;
    procedure ClampDate;
    property MinDate: TDateTime read FMinDate;
    property MaxDate: TDateTime read FMaxDate;
  end;

  { TGtk4StaticText }

  TGtk4StaticText = class(TGtk4Widget)
  private
    FBorderStyle: TStaticBorderStyle;
    function GetAlignment: TAlignment;
    function GetStaticBorderStyle: TStaticBorderStyle;
    procedure SetAlignment(AValue: TAlignment);
    procedure SetStaticBorderStyle(AValue: TStaticBorderStyle);
  protected
    function getText: String; override;
    procedure setText(const AValue: String); override;
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
  public
    procedure DetachEvents; override;
    procedure preferredSize(var PreferredWidth, PreferredHeight: integer;
      WithThemeSpace: Boolean); override;
    property Alignment: TAlignment read GetAlignment write SetAlignment;
    property StaticBorderStyle: TStaticBorderStyle read GetStaticBorderStyle write SetStaticBorderStyle;
  end;

  { TGtk4Container }

  TGtk4Container = class(TGtk4Widget)
  public
    procedure AddChild(AWidget: PGtkWidget; const ALeft, ATop: Integer); virtual;
  end;

  { TGtk4Page }

  TGtk4Page = class(TGtk4Container)
  private
    FTabBox: PGtkBox;
    FTabImage: PGtkImage;
  protected
  public
    FPageLabel: PGtkLabel;
    procedure setText(const AValue: String); override;
    function CreateWidget(const Params: TCreateParams):PGtkWidget; override;
    procedure DestroyWidget; override;
    procedure RemoveFromNotebook;
  public
    procedure UpdateTabImage;
    procedure ApplyTabSize;
    function getClientRect: TRect; override;
  end;

  { TGtk4NoteBook }

  TGtk4NoteBook = class (TGtk4Container)
  private
    FDestroyingNotebook: Boolean;
    FTabBarIdleId: guint;       { the queued TabBarSizeChanged, 0 = none }
  protected
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
    procedure DetachEvents; override;
    procedure DestroyWidget; override;
    function KeyLeftByLCL(AVK: Word; state: TGdkModifierType): Boolean; override;
    function KeyControllerUsesIM: Boolean; override;
  public
    procedure InitializeWidget;override;
    function GetClientAreaOffset: TPoint; override;
    function getClientRect: TRect; override;
    function getPagesCount: integer;
    procedure InsertPage(ACustomPage: TCustomPage; AIndex: Integer);
    procedure MovePage(ACustomPage: TCustomPage; ANewIndex: Integer);
    procedure RemovePage(AIndex: Integer; AExpectedChild: PGtkWidget = nil);
    procedure SetPageIndex(AIndex: Integer);
    function FocusFirstOfPage: Boolean;
    function FirstOfPageWidget: TGtk4Widget;
    function HasFirstOfPage: Boolean;
    procedure SetShowTabs(const AShowTabs: Boolean);
    procedure TabBarSizeChanged;
    function ClientRectFor(AWidth, AHeight: Integer): TRect;
    procedure SetTabPosition(const ATabPosition: TTabPosition);
    procedure SetTabLabelText(AChild: TCustomPage; const AText: String);
    function  GetTabLabelText(AChild: TCustomPage): String;
    property IsDestroyingNotebook: Boolean read FDestroyingNotebook;
  end;

  { TGtk4Bin }

  TGtk4Bin = class(TGtk4Container)

  end;


  { TGtk4Paned }

  TGtk4Paned = class(TGtk4Container)
  private
    FSyncIdleId: guint;
  protected
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
  public
    procedure InitializeWidget; override;
    procedure DetachEvents; override;
    procedure SetBounds(ALeft, ATop, AWidth, AHeight: integer); override;
    procedure QueueSyncSides;
    procedure SyncSideSizes;
  end;

  { TGtk4SplitterSide }

  TGtk4SplitterSide = class(TGtk4Container)
  private
    FDetachedRef: Boolean; { we hold the widget's only ref after DetachFromPaned }
  protected
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
  public
    procedure DetachFromPaned(APaned: PGtkPaned);
    procedure PanedAdopted;
    procedure DestroyWidget; override;
  end;


  { TGtk4MenuShell - GTK4: now wraps GMenu model + GtkPopoverMenuBar/GtkPopoverMenu }

  TGtk4MenuShell = class(TGtk4Container)
  public
    MenuObject: TMenu;
    FMenuModel: PGMenu;          { GMenu model for this menu }
    FActionGroup: PGSimpleActionGroup; { Action group for menu items }
    constructor Create(const AMenu: TMenu; AExistingWidget: PGtkWidget); virtual; overload;
    procedure InitializeWidget; override;
    destructor Destroy; override;
  end;

  { TGtk4MenuBar - GTK4: wraps GtkPopoverMenuBar }

  TGtk4MenuBar = class(TGtk4MenuShell)
  protected
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
  end;

  { TGtk4Menu - GTK4: wraps GtkPopoverMenu for popup menus }

  TGtk4Menu = class(TGtk4MenuShell)
  protected
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
  public
    PopupPoint: TPoint;
  end;

  { TGtk4MenuItem - GTK4: wraps a GMenuItem + GSimpleAction pair }

  TGtk4MenuItem = class(TGtk4Bin)
  private
    function GetCaption: string;
    procedure SetCaption(const AValue: string);
  protected
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
  public
    Lock: integer;
    MenuItem: TMenuItem;
    FActionName: string;         { Action name like "item-N" }
    FAction: PGSimpleAction;     { GSimpleAction for this item }
    FGMenuItem: PGMenuItem;      { GMenuItem in the model }
    FSubMenu: PGMenu;            { Submenu model if this item has children }
    { Boolean action GTK switches on while this item's submenu is shown (the
      "submenu-action" of its GMenuItem). gtk4wsmenus creates and connects it
      when the item gets children. }
    FSubAction: PGSimpleAction;
    { the submenu model built last has submenus of its own }
    FSubHasNested: Boolean;
    constructor Create(const AMenuItem: TMenuItem); virtual; overload;
    destructor Destroy; override;
    procedure InitializeWidget; override;
    procedure SetCheck(ACheck:boolean);
    procedure SyncGroupToLCL;
    procedure SetEnabled(AEnabled: boolean);
    procedure SetSubMenuModel(AModel: PGMenu);
    function MakeCheckAction(AGroup: PGSimpleActionGroup; AChecked: Boolean): Boolean;
    property Caption: string read GetCaption write SetCaption;
    property ActionName: string read FActionName;
    property Action: PGSimpleAction read FAction;
    property SubMenu: PGMenu read FSubMenu;
  end;

  { TGtk4ScrollableWin }

  TGtk4ScrollableWin = class(TGtk4Container)
  private
    FBorderStyle: TBorderStyle;
    FScrollX: Integer;
    FScrollY: Integer;
    FRedrawIdleId: guint;   { pending Gtk4ScrollFixedRedrawIdleCB source (0 = none), see Gtk4ScrollFixedRedrawCB }
    FClientIdleId: guint;   { pending Gtk4ScrollClientRectIdleCB source (0 = none), see Gtk4ScrollClientRectCB }
    function GetHScrollBarPolicy: TGtkPolicyType;
    function GetVScrollBarPolicy: TGtkPolicyType;
    procedure SetBorderStyle(AValue: TBorderStyle);
    procedure SetHScrollBarPolicy(AValue: TGtkPolicyType); virtual;
    procedure SetVScrollBarPolicy(AValue: TGtkPolicyType); virtual;
  public
    procedure DetachEvents; override;
    procedure SetScrollBarsSignalHandlers;
    function getClientBounds: TRect; override;
    function getHorizontalScrollbar: PGtkScrollbar; virtual; abstract;
    function getVerticalScrollbar: PGtkScrollbar; virtual; abstract;
    function getScrolledWindow: PGtkScrolledWindow; virtual; abstract;
    property BorderStyle: TBorderStyle read FBorderStyle write SetBorderStyle;
    property HScrollBarPolicy: TGtkPolicyType read GetHScrollBarPolicy write SetHScrollBarPolicy;
    property VScrollBarPolicy: TGtkPolicyType read GetVScrollBarPolicy write SetVScrollBarPolicy;
    property ScrollX: Integer read FScrollX write FScrollX;
    property ScrollY: Integer read FScrollY write FScrollY;
  public
    { 1 = horizontal, 2 = vertical: the adjustment of that bar changed by
      itself and the LCL is being told (Gtk4ScrollAdjChangedCB); 0 otherwise }
    NativeScrollAxis: Integer;
    { what the LCL last gave SetScrollInfo, by bar (False = horizontal):
      GtkViewport keeps its own upper/page_size, see GetScrollInfo }
    SIHasRange, SIHasPage: array[Boolean] of Boolean;
    SIMin, SIMax, SIPage: array[Boolean] of Integer;
  end;

  { TGtk4ToolBar }

  TGtk4ToolBar = class(TGtk4Container)
  private
    fBmpList:TList;
    procedure ButtonClicked(data: gPointer); cdecl;
    procedure ClearGlyphs;
  public
    destructor Destroy;override;
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
  end;

  { TGtk4Memo }

  TGtk4Memo = class(TGtk4ScrollableWin)
  private
    FWantReturns: Boolean;
    FKeyPending: Boolean;             { an unmodified key press is in flight on
                                        the GtkTextView — gates OnKeyPress }
    FPendingKeyText: String;          { unicode text of the pending key }
    FPreeditText: String;             { observed IM preedit on the text view }
    FDeferredText: String;            { raw key text deferred until the pending
                                        IM commit lands (fcitx5-gtk4 ordering) }
    FFlushingDeferred: Boolean;       { re-entrancy: flushing FDeferredText }
    FSuppressInsertFeedback: Boolean; { guards programmatic + re-entrant inserts }
    FBubbleReplacePending: Boolean;   { an OnKeyPress handler replaced the char
                                        in the bubble path — apply at insert }
    FBubbleReplaceFrom: String;       { the text the view is about to insert }
    FBubbleReplaceTo: String;         { the replacement the handler produced }
    FChangeLock: Integer;             { > 0: 'changed' of the buffer is held back }
    FChangePending: Boolean;          { ... and one is owed at the unlock }
    FUserActions: Integer;            { user actions of the buffer under way }
    FKeyReplaces: Boolean;            { the key being handled inserts text
                                        (a character, Return, Tab) }
    FReplaceHold: Boolean;            { a typed character is replacing the
                                        selection: its delete reports with
                                        the insert (Gtk4MemoBufferDeleteCB) }
    FReplaceIdle: guint;              { reports what is still owed, 0 = none }
    function GetAlignment: TAlignment;
    function GetReadOnly: Boolean;
    function GetWantTabs: Boolean;
    function GetWordWrap: Boolean;
    procedure SetAlignment(AValue: TAlignment);
    procedure SetReadOnly(AValue: Boolean);
    procedure SetWantTabs(AValue: Boolean);
    procedure SetWordWrap(AValue: Boolean);
  protected
    function getText: String; override;
    procedure setText(const AValue: String); override;
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
    function EatArrowKeys(const {%H-}AKey: Word): Boolean; override;
  public
    procedure DetachEvents; override;
    procedure InitializeWidget; override;
    { one OnChange for a write by code that takes several buffer operations }
    procedure LockChange;
    procedure UnlockChange;
    procedure preferredSize(var PreferredWidth, PreferredHeight: integer; WithThemeSpace: Boolean); override;
    function getClientRect: TRect; override;
    function getHorizontalScrollbar: PGtkScrollbar; override;
    function getVerticalScrollbar: PGtkScrollbar; override;
    function GetScrolledWindow: PGtkScrolledWindow; override;
  public
    property Alignment: TAlignment read GetAlignment write SetAlignment;
    property ReadOnly: Boolean read GetReadOnly write SetReadOnly;
    property WantReturns: Boolean read FWantReturns write FWantReturns;
    property WantTabs: Boolean read GetWantTabs write SetWantTabs;
    property WordWrap: Boolean read GetWordWrap write SetWordWrap;
  end;

  { TGtk4ListBox }

  TGtk4ListBox = class(TGtk4ScrollableWin)
  private
    FListBoxStyle: TListBoxStyle;
    FIsListView: Boolean;         { True when using GtkListView (modern path) }
    FIsGridView: Boolean;         { True when Columns>0 uses GtkGridView (multi-column) }
    FGridColumns: Integer;        { column count applied to the GtkGridView }
    FSelectionModel: Pointer;     { PGtkSingleSelection or PGtkMultiSelection }
    FListModel: Pointer;          { PGtkStringList }
    FOwnerDraw: Boolean;          { rows are drawing areas painted by the LCL }
    FODFactory: Pointer;          { owned ref: the factory of the owner-drawn rows }
    FKeyRowValid: Boolean;        { the keyboard goes on from GTK's focus row; False: from ItemIndex (KeyboardRow) }
    function GetItemIndex: Integer;
    function GetMultiSelect: Boolean;
    procedure SetItemIndex(AValue: Integer);
    procedure SetListBoxStyle(AValue: TListBoxStyle);
    procedure SetMultiSelect(AValue: Boolean);
  protected
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
    function EatArrowKeys(const {%H-}AKey: Word): Boolean; override;
    function ArrowKeysNative: Boolean; override;
    function KeyControllerUsesIM: Boolean; override;
    function HasKeyCapture: Boolean; override;
    function WantsKeyAtCapture(keyval: guint; state: TGdkModifierType): Boolean; override;
    function KeyLeftByLCL(AVK: Word; state: TGdkModifierType): Boolean; override;
    function TypeAheadKey(keyval: guint; state: TGdkModifierType): Boolean; override;
    procedure RightPressSelect(X, Y: Integer); override;
  public
    procedure DetachEvents; override;
    procedure InitializeWidget; override;
    function getHorizontalScrollbar: PGtkScrollbar; override;
    function getVerticalScrollbar: PGtkScrollbar; override;
    function GetScrolledWindow: PGtkScrolledWindow; override;
  public
    function KeyboardRow(AVK: Word; state: TGdkModifierType): Boolean;
    procedure ItemsCleared;
    function GetSelCount: Integer;
    function GetSelection: PGtkTreeSelection;
    function GetItemSelected(const AIndex: Integer): Boolean;
    procedure SelectItem(const AIndex: Integer; ASelected: Boolean);
    function MeasuredRowHeight: Integer;
    function FocusedRowIndex: Integer;
    procedure SetTopIndex(const AIndex: Integer);
    procedure Update(ARect: PRect); override;
    function OwnerDrawRowRect(AIndex: Integer; out ARect: TRect): Boolean;
    function OwnerDrawRowAt(X, Y: Integer): Integer;
    property OwnerDraw: Boolean read FOwnerDraw;
    property IsListView: Boolean read FIsListView;
    property IsGridView: Boolean read FIsGridView;
    property GridColumns: Integer read FGridColumns;
    property SelectionModel: Pointer read FSelectionModel;
    property ListModel: Pointer read FListModel;
    property ItemIndex: Integer read GetItemIndex write SetItemIndex;
    property MultiSelect: Boolean read GetMultiSelect write SetMultiSelect;
    property ListBoxStyle: TListBoxStyle read FListBoxStyle write SetListBoxStyle;
  end;

  { TGtk4CheckListBox }

  TGtk4CheckListBox = class(TGtk4ListBox)
  protected
    function CreateWidget(const {%H-}Params: TCreateParams): PGtkWidget; override;
  public
    { While the handle exists the widgetset owns the per-item state (the LCL
      cache is only valid without a handle). It lives on the model item, so
      it follows the item through inserts and deletes. }
    function GetItemState(AIndex: Integer): TCheckBoxState;
    procedure SetItemState(AIndex: Integer; AState: TCheckBoxState);
    function GetItemEnabled(AIndex: Integer): Boolean;
    procedure SetItemEnabled(AIndex: Integer; AEnabled: Boolean);
    procedure SyncRow(AIndex: Integer);
  end;

  { TGtk4ListView }

  TGtk4ListView = class(TGtk4ScrollableWin)
  private
    FPreselectedIndices: TFPList;
    FImages: TFPList;
    FStateImages: TFPList;      { TBitmap list from StateImages (lvilState) }
    FIsTreeView: Boolean;
    FIsColumnView: Boolean;     { True when using GtkColumnView (vsReport/vsList) }
    FIsGridView: Boolean;       { True when using GtkGridView (vsIcon/vsSmallIcon) }
    FListFallbackColumn: Pointer; { vsList without LCL columns: the column that shows the captions }
    FSettingSortColumn: Boolean;  { ColumnSetSortIndicator or ColumnDelete is changing the sort column }
    FCheckboxes: Boolean;       { GtkColumnView: checkboxes enabled }
    FHideSelection: Boolean;
    FSelectionModel: Pointer;   { PGtkSingleSelection or PGtkMultiSelection }
    FListModel: Pointer;        { PGtkStringList — row count management }
    FColumnFactories: TFPList;  { PGtkSignalListItemFactory per column }
    FColumnObjects: TFPList;    { PGtkColumnViewColumn per column }
    FColumnSorters: TFPList;    { PGtkSorter (GtkCustomSorter) per column }
    FRowsDirty: Boolean;        { ColumnView/GridView: rows need a factory rebind
                                  once the current BeginUpdate/EndUpdate batch ends }
    FWasCleared: Boolean;       { ColumnView/GridView: model was emptied during the
                                  batch — reset scroll to top on EndUpdate (qt5 parity) }
    FSelShadow: Pointer;        { PGtkBitset (owned): the selection the LCL was last
                                  told about (ColumnView/GridView). selection-changed
                                  reports a range, not which rows changed or how. }
    FKeyRowValid: Boolean;      { as in TGtk4ListBox }
    FKeyRow: Integer;           { >= 0: Focused was set by code, the keyboard starts there }
    function RowList: PGtkWidget;
    function ChildPos(ALeft, ATop: Integer; out AFixed: PGtkWidget; out APos: TPoint): Boolean;
  public
    { >= 0 while a user toggle of that row's check box is being reported:
      TGtk4WSCustomListView.ItemGetChecked answers with CheckNotifyValue so the
      LCL can see the transition (TCustomListView.DoItemChecked). }
    CheckNotifyIndex: Integer;
    CheckNotifyValue: Boolean;
  protected
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
    function EatArrowKeys(const {%H-}AKey: Word): Boolean; override;
    function KeyControllerUsesIM: Boolean; override;
    function ArrowKeysNative: Boolean; override;
    function HasKeyCapture: Boolean; override;
    function WantsKeyAtCapture(keyval: guint; state: TGdkModifierType): Boolean; override;
    function KeyLeftByLCL(AVK: Word; state: TGdkModifierType): Boolean; override;
    function TypeAheadKey(keyval: guint; state: TGdkModifierType): Boolean; override;
    function TypeAheadText({%H-}AModel: Pointer; APos: guint): string; override;
    procedure RightPressSelect(X, Y: Integer); override;
  public
    procedure AddChild(AWidget: PGtkWidget; const ALeft, ATop: Integer); override;
    procedure MoveChild(AWidget: PGtkWidget; ALeft, ATop: Integer);
    procedure SetFocus; override;
    procedure preferredSize(var PreferredWidth, PreferredHeight: integer;
      WithThemeSpace: Boolean); override;
    procedure EndUpdate; override;
    procedure DetachEvents; override;
    destructor Destroy; override;
    {interface implementation}
    function getClientRect: TRect; override;
    function getHorizontalScrollbar: PGtkScrollbar; override;
    function getVerticalScrollbar: PGtkScrollbar; override;
    function GetScrolledWindow: PGtkScrolledWindow; override;
    procedure ClearImages;
    procedure ClearStateImages;
    procedure ColumnDelete(AIndex: Integer);
    function ColumnGetWidth(AIndex: Integer): Integer;
    procedure ColumnInsert(AIndex: Integer; AColumn: TListColumn);
    procedure SetAlignment(AIndex: Integer; {%H-}AColumn: TListColumn; AAlignment: TAlignment);
    procedure SetColumnAutoSize(AIndex: Integer; {%H-}AColumn: TListColumn; AAutoSize: Boolean);
    procedure SetColumnCaption(AIndex: Integer; {%H-}AColumn: TListColumn; const ACaption: String);
    procedure SetColumnMaxWidth(AIndex: Integer; {%H-}AColumn: TListColumn; AMaxWidth: Integer);
    procedure SetColumnMinWidth(AIndex: Integer; {%H-}AColumn: TListColumn; AMinWidth: Integer);
    procedure SetColumnWidth(AIndex: Integer; {%H-}AColumn: TListColumn; AWidth: Integer);
    procedure SetColumnVisible(AIndex: Integer; {%H-}AColumn: TListColumn; AVisible: Boolean);
    procedure SetHeaderVisible(AVisible: Boolean);
    procedure UpdateListColumns(AIsList: Boolean);
    procedure RenumberColumnFactories;
    procedure ColumnSetImage(AIndex: Integer; AImageIndex: Integer);
    procedure ColumnSetSortIndicator(const AIndex: Integer; const {%H-}AColumn: TListColumn; const ASortIndicator: TSortIndicator);

    procedure UpdateItem(AIndex:integer;AItem: TListItem);
    procedure ItemDelete(AIndex: Integer);
    procedure ItemInsert(AIndex: Integer; AItem: TListItem);
    procedure ItemSetText(AIndex, ASubIndex: Integer; AItem: TListItem; const AText: String);
    procedure ItemSetImage(AIndex, ASubIndex: Integer; AItem: TListItem);
    function ItemPartWidget(AIndex: Integer; AIcon: Boolean): PGtkWidget;
    procedure ItemSetState(const AIndex: Integer; const {%H-}AItem: TListItem; const AState: TListItemState;
      const AIsSet: Boolean);
    function ItemGetState(const AIndex: Integer; const {%H-}AItem: TListItem; const AState: TListItemState;
      out AIsSet: Boolean): Boolean;

    procedure UpdateImageCellsSize;
    procedure ItemRebindRow(AIndex: Integer);
    procedure RebindAllRows;
    procedure ItemSetChecked(AIndex: Integer);
    procedure SyncSelShadow;
    procedure NotifyItemSelection(AIndex: Integer; ASelected: Boolean);
    procedure AddRemoveCheckboxRenderer(const Add: Boolean);
    procedure SetHideSelection(AValue: Boolean);
    procedure ModelNotifyItemsChanged;

    property Images: TFPList read FImages write FImages;
    property StateImages: TFPList read FStateImages write FStateImages;
    property IsTreeView: Boolean read FIsTreeView;
    property IsColumnView: Boolean read FIsColumnView;
    property IsGridView: Boolean read FIsGridView;
    property SelectionModel: Pointer read FSelectionModel;
    property ListModel: Pointer read FListModel;
    property HideSelection: Boolean read FHideSelection write SetHideSelection;
  end;

  { TGtk4Box }

  TGtk4Box = class(TGtk4Container)

  end;

  { TGtk4StatusBar }

  TGtk4StatusBar = class(TGtk4Box)
  private
    FPanels: array of PGtkLabel;
    { True: FPanels[i] is a GtkDrawingArea painted by the LCL (psOwnerDraw) }
    FPanelOwnerDraw: array of Boolean;
    procedure ClearPanels;
  protected
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
  public
    procedure RecreatePanels;
    procedure UpdatePanel(AIndex: Integer);
    procedure Update(ARect: PRect); override;
  end;

  { TGtk4Panel }

  TGtk4Panel = class(TGtk4Bin)
  private
    FBorderStyle: TBorderStyle;
  protected
    procedure SetColor(AValue: TColor); override;
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
    procedure DoBeforeLCLPaint; override;
    procedure setText(const AValue: String); override;
  public
    procedure UpdateWidgetConstraints;override;
    property BorderStyle: TBorderStyle read FBorderStyle write FBorderStyle;
  end;

  { TGtk4GroupBox }

  TGtk4GroupBox = class(TGtk4Bin)
  protected
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
    function getText: String; override;
    procedure setText(const AValue: String); override;
  public
    procedure DetachEvents; override;
  end;

  { TGtk4ComboBox }

  TGtk4ComboBox = class(TGtk4Bin)
  private
    FEntry: PGtkWidget;            { PGtkEntry — text input }
    FButton: PGtkWidget;           { PGtkButton — dropdown arrow }
    FPopover: PGtkWidget;          { PGtkPopover — popup }
    FListView: PGtkWidget;         { PGtkListView — item list }
    FScrollWin: PGtkWidget;        { PGtkScrolledWindow — dropdown scroll area }
    FSelectionModel: Pointer;      { PGtkSingleSelection }
    FListModel: Pointer;           { PGtkStringList }
    FOwnerDrawn: Boolean;
    FODFactory: Pointer;           { owned ref: the factory of owner-drawn rows }
    FOwnerDrawVariable: Boolean;   { csOwnerDrawEditableVariable at creation }
    FDropDownCount: Integer;       { max visible items in dropdown }
    FSelStartPending: Boolean;     { entry SelStart is deferred, see ApplyPendingSelStart }
    FPendingSelStart: Integer;     { valid only while FSelStartPending }
    FPendingSelStartIdle: guint;   { g_idle_add_full id of the deferred apply, 0 = none }
    { Mirror of the TGtk4Entry IM commit-order deferral (see Gtk4EntryFlushDeferred);
      intentionally no LCL key delivery or filtering here. }
    FImKeyPending: Boolean;        { an unmodified key press is in flight on the delegate }
    FImPendingKeyText: string;     { that key's own character }
    FImPreeditText: string;        { observed IM preedit on the delegate }
    FImDeferredText: string;       { raw key text held until the pending commit lands }
    FImFlushing: Boolean;          { re-entrancy: flushing FImDeferredText / programmatic write }
    FImFlushDeferred: Boolean;     { that write is the flush of FImDeferredText: typed text }
    FImKeyPreedit: Boolean;        { a composition was open when the pending key went down }
    FImReplacing: Boolean;         { the insert that replaces text the LCL changed in OnKeyPress }
    FSel: TGtk4SelHold;            { a character typed over a selection }
    FTypedMark: Boolean;           { a typed character is about to be inserted }
    FTypedPos, FTypedLen: gint;    { ... at this position, the length before }
    FSelSkipChanged: Boolean;      { the next "changed" is the delete half of
                                     that replace: the insert reports }
    FUndoWrite: TGtk4UndoWrite;    { the undo history during a write by code }
    { Dropdown transaction: while the popover is visible the selection model is
      only a preview (hover / arrow keys highlight); FCommittedIndex is the LCL
      ItemIndex, captured when the popover opens, replaced by an activate
      (click / Return) and restored on cancel (Escape / outside click). }
    FCommittedIndex: Integer;
    FActivated: Boolean;           { the popover is closing because of an activate }
    function PopoverVisible: Boolean;
    function GetItemIndex: Integer;
    procedure SetDroppedDown(AValue: boolean);
    procedure SetItemIndex(AValue: Integer);
    function GetDroppedDown: boolean;
    function EntryOk: Boolean;
  protected
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
    function EatArrowKeys(const AKey: Word): Boolean; override;
    function Composing: Boolean;
    function HasKeyCapture: Boolean; override;
    function WantsKeyAtCapture(keyval: guint; state: TGdkModifierType): Boolean; override;
    function KeyLeftByLCL(AVK: Word; state: TGdkModifierType): Boolean; override;
    function TypeAheadKey(keyval: guint; state: TGdkModifierType): Boolean; override;
    function getText: String; override;
    procedure setText(const AValue: String); override;
    procedure DestroyWidget; override;
  public
    procedure DetachEvents; override;
    function DeliverMessage(var Msg; const AIsInputEvent: Boolean = False): LRESULT; override;
  public
    function CanFocus: Boolean; override;
    procedure SetFocus; override;
    procedure InitializeWidget; override;
    procedure SetDropDownCount(AValue: Integer);
    { entry selection with the deferred SelStart transaction (same mechanism as
      TGtk4Editable, see "Deferred SelStart" there) }
    procedure ApplyPendingSelStart;
    procedure CancelPendingSelStart;
    function GetEntrySelStart: Integer;
    function GetEntrySelLength: Integer;
    procedure SetEntrySelStart(AValue: Integer);
    procedure SetEntrySelLength(AValue: Integer);
    { bracket every programmatic replacement/truncation of the entry text:
      drops held IM text and keeps the delegate insert-text hooks out }
    procedure BeginEntryWrite;
    procedure EndEntryWrite;
    procedure CommitSelection(APosition: Integer);
    property DroppedDown: boolean read GetDroppedDown write SetDroppedDown;
    property DropDownCount: Integer read FDropDownCount write SetDropDownCount;
    property ItemIndex: Integer read GetItemIndex write SetItemIndex;
    { the committed row without touching the entry text (item list maintenance) }
    function GetModelIndex: Integer;
    procedure SetModelIndex(AValue: Integer);
    property ModelIndex: Integer read GetModelIndex write SetModelIndex;
    { the row the LCL knows as current while the list is dropped down }
    property CommittedIndex: Integer read FCommittedIndex write FCommittedIndex;
    procedure ItemsShifted(AIndex, ADelta: Integer);
    property Entry: PGtkWidget read FEntry;
    property SelectionModel: Pointer read FSelectionModel;
    property ListModel: Pointer read FListModel;
    property OwnerDrawn: Boolean read FOwnerDrawn;
    property OwnerDrawVariable: Boolean read FOwnerDrawVariable;
    procedure Update(ARect: PRect); override;
    procedure OwnerDrawRemeasure;
    function DropDownHeight: Integer;
  end;

  { TGtk4DropDown — GtkDropDown wrapper for non-editable ComboBox styles.
    Handles csDropDownList, csOwnerDrawFixed, csOwnerDrawVariable.
    Uses GtkStringList model (not GtkListStore/TreeModel).
    OwnerDraw styles use GtkSignalListItemFactory for custom rendering. }

  TGtk4DropDown = class(TGtk4Widget)
  private
    FFactory: PGtkSignalListItemFactory;
    FToggleButton: PGtkWidget;  { owned ref: internal GtkToggleButton, source of drop-down/close-up }
    FPopupList: PGtkWidget;     { owned ref: internal GtkListView of the popup }
    FKnownIndex: Integer;       { the index the LCL knows: last reported or last written by code }
    function GetItemIndex: Integer;
    procedure SetItemIndex(AValue: Integer);
    function GetInternalToggleButton: PGtkWidget;
  protected
    function CreateWidget(const {%H-}Params: TCreateParams): PGtkWidget; override;
    function EatArrowKeys(const AKey: Word): Boolean; override;
    function KeyControllerUsesIM: Boolean; override;
    function HasKeyCapture: Boolean; override;
    function WantsKeyAtCapture(keyval: guint; state: TGdkModifierType): Boolean; override;
    function KeyLeftByLCL(AVK: Word; state: TGdkModifierType): Boolean; override;
    function TypeAheadKey(keyval: guint; state: TGdkModifierType): Boolean; override;
    function getText: String; override;
    procedure setText(const AValue: String); override;
  public
    procedure DetachEvents; override;
    function CanFocus: Boolean; override;
    procedure SetFocus; override;
    procedure InitializeWidget; override;
    procedure EndUpdate; override;
    { True once per real change: the native index differs from the one the LCL knows }
    function TakeIndexChange: Boolean;
    function OwnerDrawn: Boolean;
    procedure SetDroppedDown(AValue: boolean);
    function GetDroppedDown: boolean;
    property ItemIndex: Integer read GetItemIndex write SetItemIndex;
    property DroppedDown: boolean read GetDroppedDown write SetDroppedDown;
  end;

  { TGtk4Button }

  TGtk4Button = class(TGtk4Bin)
  private
    FMargin: Integer;
    FLayout: Integer;
    FSpacing: Integer;
    FImage: TBitmap;
    function getLayout: Integer;
    function getMargin: Integer;
    procedure SetLayout(AValue: Integer);
    procedure SetMargin(AValue: Integer);
    procedure SetSpacing(AValue: Integer);
  protected
    procedure ButtonClicked(pData:pointer);cdecl;
    procedure SetImage(AImage:TBitmap);
    function getText: String; override;
    procedure setText(const AValue: String); override;
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
    function KeyControllerUsesIM: Boolean; override;
    function ArrowKeysToLCL: Boolean; override;
  public
    destructor Destroy;override;
    function IsWidgetOk: Boolean; override;
    procedure SetDefault(const ADefault: Boolean);
    property Layout: Integer read getLayout write SetLayout;
    property Margin: Integer read getMargin write SetMargin;
    property Spacing: Integer read FSpacing write SetSpacing;
    property Image:TBitmap read fImage write SetImage;
  end;

  { TGtk4ToggleButton }

  TGtk4ToggleButton = class(TGtk4Button)
  protected
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
  public
    procedure InitializeWidget; override;
  end;

  { TGtk4CheckBox }

  TGtk4CheckBox = class(TGtk4ToggleButton)
  private
    FLastState: TCheckBoxState; { state before the next native toggle (AllowGrayed cycle) }
    function GetState: TCheckBoxState;
    procedure SetState(AValue: TCheckBoxState);
    procedure UserToggled;
  protected
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
  public
    { GTK4: GtkCheckButton is no longer a GtkButton. Override text methods. }
    function getText: String; override;
    procedure setText(const AValue: String); override;
    function IsWidgetOk: Boolean; override;
    property State: TCheckBoxState read GetState write SetState;
  end;

  { TGtk4RadioButton }

  TGtk4RadioButton = class(TGtk4CheckBox)
  private
  protected
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
  end;

  { TGtk4CustomControl }

  TGtk4CustomControl = class(TGtk4ScrollableWin)
    private
    protected
      function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
      function EatArrowKeys(const {%H-}AKey: Word): Boolean; override;
      function HasKeyCapture: Boolean; override;
      function WantsKeyAtCapture(keyval: guint; state: TGdkModifierType): Boolean; override;
      function KeyDownBeforeIM: Boolean; override;
    public
      procedure InitializeWidget; override;
      procedure UpdateWidgetConstraints; override;
      function getClientRect: TRect; override;
      function getClientBounds: TRect; override;
      function getHorizontalScrollbar: PGtkScrollbar; override;
      function getVerticalScrollbar: PGtkScrollbar; override;
      function GetScrolledWindow: PGtkScrolledWindow; override;
      procedure SetFocus; override;
  end;

  { TGtk4ScrollingWinControl }

  TGtk4ScrollingWinControl = class(TGtk4CustomControl)
    protected
      function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
  end;

  { TGtk4Splitter }

  TGtk4Splitter = class(TGtk4Panel)
  public
  end;


  { TGtk4Window }

  TGtk4Window = class(TGtk4ScrollableWin) {we are TGtk4Bin actually, but it won't hurt since we need scroll}
  private
    FIcon: PGdkPixBuf;
    FScrollWin: PGtkScrolledWindow;
    FMenuBar: PGtkWidget;  { GTK4: GtkPopoverMenuBar (not GtkMenuBar) }
  public
    AppliedOverhead: Integer;    { what was last added to the height of the window for the menu bar }
    ConstraintOverhead: Integer; { what ConstraintsChange added to the height limits }
  private
    FMenuModel: PGMenu;   { GTK4: GMenu model for the menu bar }
    FMenuActionGroup: PGSimpleActionGroup; { GTK4: action group for menu items }
    FBox: PGtkBox;
    FOverlay: PGtkWidget;        { GTK4: GtkOverlay wrapping ScrolledWindow + DrawingArea }
    FMaxWidth: Integer;          { GTK4: max width constraint (<=0 = none) }
    FMaxHeight: Integer;         { GTK4: max height constraint (<=0 = none) }
    FComputeSizeId: gulong;      { Signal handler ID for notify::default-height }
    FEnforcingMax: Boolean;      { Guard against recursive notify during sync snap-back }
    FAfterPaintId: gulong;           { Signal handler ID for frame clock after-paint }
    FLastMoveX: SmallInt;            { Last reported window X position (for LM_MOVE) }
    FLastMoveY: SmallInt;            { Last reported window Y position (for LM_MOVE) }
    FMoveTracked: Boolean;           { True after first position is captured }
    FMovePlaceOnly: Boolean;         { the LM_MOVE being delivered tells the place
                                       of a maximized window: see MovePlaceOnly }
    FSkipTaskbar: Boolean;           { wanted _NET_WM_STATE_SKIP_TASKBAR }
    FStayOnTop: Boolean;             { wanted _NET_WM_STATE_ABOVE }
    FIconApplied: Boolean;           { an icon list was handed to the toplevel }
    FMinimizedSeen: Boolean;         { last minimized state reported by the surface }
    FFocusLostHidden: Boolean;       { lost the keyboard while hidden: see Gtk4HiddenFocusEvent }
    FXWindow: PtrUInt;               { X window id while the form is tracked (X11) }
    FMoveIdle: guint;                { pending idle that reports a move, 0 = none }
    FSizeIdle: guint;                { pending idle that checks the size the LCL has, 0 = none }
    FPlacePending: Boolean;          { shown minimized/maximized/fullscreen: place when normal }
    FStateAskedAt: gint64;           { when maximize/fullscreen/minimize was asked for (monotonic us); 0 = answered or undone }
    FNormalAsked: Boolean;           { the last state the LCL asked for was "normal" }
    function IsNormalState: Boolean;
    function GetSkipTaskBarHint: Boolean;
    function GetTitle: String;
    procedure SetIcon(AValue: PGdkPixBuf);
    procedure SetSkipTaskBarHint(AValue: Boolean);
    procedure SetTitle(const AValue: String);
  protected
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
    function EatArrowKeys(const {%H-}AKey: Word): Boolean; override;
    function getText: String; override;
    procedure setText(const AValue: String); override;
    procedure DoBeforeLCLPaint; override;
  public
    function GetMenuBarHeight: Integer;
    procedure SyncNonClientOverhead;
    function GetNonClientOverhead: Integer;
    function GetClientAreaOffset: TPoint; override;
    function getClientBounds: TRect; override;
    function getClientRect: TRect; override;
    function getHorizontalScrollbar: PGtkScrollbar; override;
    function getVerticalScrollbar: PGtkScrollbar; override;
    function GetScrolledWindow: PGtkScrolledWindow; override;
    function ShowState(nstate:integer):boolean; // winapi ShowWindow
    procedure UpdateWindowState; // LCL WindowState
    class function decoration_flags(Aform: TCustomForm): TGdkWMDecoration;
  public
    procedure DetachEvents; override;
    procedure SetBounds(ALeft,ATop,AWidth,AHeight:integer);override;
    destructor Destroy; override;
    procedure Activate; override;
    function Gtk4CloseQuery: Boolean;
    function GetWindow: PGdkWindow; override;
    procedure EnsureMenuBar;
    function GetMenuBar: PGtkWidget;
    function GetMenuModel: PGMenu;
    function GetMenuActionGroup: PGSimpleActionGroup;
    function GetBox: PGtkBox;
    function GetWindowState: TGdkWindowState;
    procedure SetMaxSize(AMaxWidth, AMaxHeight: Integer);
    procedure ConnectComputeSize;
    procedure ConnectAfterPaint;
    procedure ApplyX11SizeHints;
    procedure PreparePopupShow;
    procedure PrepareTooltipShow;
    procedure RaiseX11Popup;
    procedure CheckSendLMMove;
    function MovePlaceOnly: Boolean;
    procedure SetStayOnTop(AValue: Boolean);
    procedure X11SetAbove(AValue: Boolean);
    procedure ApplyIcon;
    procedure ApplyWindowHints;
    procedure ConnectSurfaceState;
    procedure PlaceFrame(ALeft, ATop: Integer; AForce: Boolean);
    procedure ScheduleMoveCheck;
    function StateSize(out W, H: gint): Boolean;
    procedure ScheduleSizeCheck;
    procedure CheckStateSize;
  public
    PlacedOnce: Boolean;             { the form was shown and placed before }
    property MinimizedSeen: Boolean read FMinimizedSeen write FMinimizedSeen;
    property StayOnTop: Boolean read FStayOnTop write SetStayOnTop;
    property Icon: PGdkPixBuf read FIcon write SetIcon;
    property SkipTaskBarHint: Boolean read GetSkipTaskBarHint write SetSkipTaskBarHint;
    property Title: String read GetTitle write SetTitle;
  end;

  { TGtk4HintWindow }

  TGtk4HintWindow = class(TGtk4Window)
  protected
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
  public
    procedure InitializeWidget; override;
    procedure SetBounds(ALeft, ATop, AWidth, AHeight: integer); override;
  end;

  { TGtk4Dialog }

  TGtk4Dialog = class(TGtk4Widget)
  private
    { NOTE: These are class functions with cdecl. In FPC, class methods have
      a hidden class reference as the first parameter, which occupies the
      GTK widget/instance slot. Do NOT add an explicit widget parameter. }
    class function CloseCB(dlg:TGtk4Dialog): GBoolean; cdecl;
    class function CloseQueryCB(dlg:TGtk4Dialog): GBoolean; cdecl;
    class function DestroyCB(dlg:TGtk4Dialog): GBoolean; cdecl;
    class function ResponseCB(response_id:gint; dlg: TGtk4Dialog): GBoolean; cdecl;
    class function RealizeCB(dlg:TGtk4Dialog): GBoolean; cdecl;
  protected
    function response_handler(response_id:TGtkResponseType):boolean;virtual;
    function close_handler():boolean;virtual;
    procedure SetCallbacks;virtual;
    function CreateWidget(const {%H-}Params: TCreateParams):PGtkWidget; override;
  public
    CommonDialog: TCommonDialog;
    FModalLoop: PGMainLoop;
    procedure InitializeWidget; override;
    procedure CloseDialog;virtual;
    procedure QuitModalLoop;
  end;

  { TGtk4FileDialog }

  TGtk4FileDialog = class(TGtk4Dialog)
  private
  protected
    function CreateWidget(const {%H-}Params: TCreateParams): PGtkWidget; override;
    { GtkFileChooserNative-based: FWidget holds a PGtkFileChooserNative (a
      GObject, NOT a GtkWidget). SetCallbacks connects only 'response'; there is
      no realize/destroy/close-request on a native dialog. DestroyWidget tears
      down the native dialog and clears FWidget so the base gtk_window_destroy
      is skipped. Showing/modality/transient go through gtk_native_dialog_* in
      TGtk4WSCommonDialog.ShowModal (which branches on TGtk4FileDialog). }
    procedure SetCallbacks; override;
    procedure DestroyWidget; override;
  public
    constructor Create(const ACommonDialog: TCommonDialog); virtual; overload;
  end;

  { TGtk4FontSelectionDialog }

  TGtk4FontSelectionDialog = class(TGtk4Dialog)
  private
    { the font the dialog opens with, until the list has a row selected }
    FWantedFont: PPangoFontDescription;
    FWantedFontTimer: guint;
    FWantedFontTries: Integer;
    procedure StopWantedFont;
    function WantedFontTick: Boolean;
  protected
    function response_handler(resp_id:TGtkResponseType):boolean; override;
    procedure DestroyWidget; override;
  public
    procedure InitializeWidget; override;
    constructor Create(const ACommonDialog: TCommonDialog); virtual; overload;
  end;

  { TGtk4newColorSelectionDialog }

  TGtk4newColorSelectionDialog = class(TGtk4Dialog)
  protected
    function response_handler(resp_id:TGtkResponseType):boolean;override;
  public
    constructor Create(const ACommonDialog: TCommonDialog); virtual; overload;
    procedure InitializeWidget;override;
    class procedure color_to_rgba(clr:TColor;out rgba:TgdkRGBA);
    class function rgba_to_color(const rgba:TgdkRGBA):TColor;
  end;

  { TGtk4GLArea }
  TGtk4GLArea = class(TGtk4Widget)
  protected
    function CreateWidget(const {%H-}Params: TCreateParams): PGtkWidget; override;
  public
    procedure Update({%H-}ARect: PRect); override;
  end;

function Gtk4BitmapToPixbuf(const ABmp: TBitmap): PGdkPixbuf;

{ GTK4: Process deferred mouse events queued by event controller callbacks.
  Called from AppProcessMessages AFTER g_main_context_iteration returns,
  so we are completely outside GLib dispatch — no re-entrancy issues. }
procedure ProcessGtk4DeferredMouseEvents;
procedure Gtk4ReleaseCaptureOfHidden(AWidget: TGtk4Widget);

{ Hides the widgets of the controls in AParent that have Visible=False. To be
  called when AParent is about to be shown: a handle made while the control
  was Visible has a visible widget (TGtk4Widget.InitializeWidget), and when
  Visible is turned off before the parent is shown the LCL sends no ShowHide -
  Showing was False and stays False (TWinControl.UpdateShowing). }
procedure Gtk4HideInvisibleChildren(const AParent: TWinControl);

procedure Gtk4SetMemoScrollStyle(AScrollWin: PGtkScrolledWindow; const AStyle: TScrollStyle);

{ The client rectangle of a memo or list of that size when its style fixes a
  bar as shown or hidden (False: both are automatic, only the allocation can
  tell). GtkScrolledWindow makes the room of a bar at its next allocation; the
  LCL asks before that, even before the widget has its size, and keeps the
  answer. }
function Gtk4FixedBarsClientRect(AWin: TGtk4ScrollableWin; AWidth, AHeight: Integer; out R: TRect): Boolean;

{ To be called last after a new scroll style was set: tells the LCL about the
  changed client rectangle, with OnResize as in qt5 - code of the program may
  run, nothing may be touched after it. An automatic bar comes or goes only at
  the next allocation, so for such a style the LCL is told again after that. }
procedure Gtk4ScrollStyleChanged(AWin: TGtk4ScrollableWin);
{ GetKeyState(VK_LBUTTON ...): is the GDK button AButton held? }
function Gtk4PointerButtonHeld(AButton: guint): Boolean;
{ Menu-dismissal focus restore — see TGtk4WSPopupMenu.Popup. }
function Gtk4SaveFocusOwner: TObject;
procedure Gtk4TellUntoldFocus(AWin: TGtk4Widget; ANeverActive: Boolean = False);
procedure Gtk4RestoreFocusOwner(AOwner: TObject);

var
  { GTK4: gtk_grab_add/remove/get_current were removed. We track mouse capture
    at the Pascal level using a simple global variable. When gdk_seat_grab is
    available, native pointer grab is also engaged for robust capture. }
  Gtk4CapturedWidget: PGtkWidget;
  { GDK numbers of the pointer buttons held after the last pointer event seen
    by Gtk4LegacyEventCB (1 left, 2 middle, 3 right, 8 back, 9 forward).
    Read through Gtk4PointerButtonHeld. }
  Gtk4HeldPointerButtons: set of 0..31;
  { gdk_seat_grab/ungrab — dynamically loaded for native pointer capture.
    Declared here so gtk4winapi.inc (ReleaseCapture) can access them. }
  GdkGrabInit: Boolean;
  GdkpSeatUngrab: Pointer;
  { GTK4: Deferred mouse event queue. Button press/release events from event
    controllers are queued here and processed outside g_main_context_iteration
    to avoid re-entrant dispatch that causes modal dialog hangs. }
  Gtk4DeferredMouseEvents: TFPList;
  { Multi-click state of the LCL's common click classification
    (CheckMouseButtonDownUp in GtkEventMouse), as in qt5 and gtk2. GTK4 has no
    double-click events at the raw event level. }
  Gtk4LastMouse: TLastMouseInfo;
  { Event times (ms, gdk_event_get_time) behind that classification: mouse
    buttons are delivered deferred, so "within the double-click time" is
    decided from the times of the presses themselves, and a press that must
    break a click sequence without being delivered (native chrome, a runtime
    button) is remembered by its time and applied in event order. }
  { GTK's implicit pointer grab has outlived its buttons. GTK drops that grab
    only at a release whose modifier state shows exactly one of buttons 1..5
    (gtkmain.c handle_pointing_event), and the X11 backend reports buttons
    1..3 only (gdkdevice-xi2.c): after a click with a back/forward button the
    grab stays, and the next button sequence is sent to the widget of that
    click wherever the pointer is. No public API releases it (insensitive or
    unmapped widgets lose it, and the keyboard focus with it). Set and cleared
    by Gtk4LegacyEventCB by the same rule; while set, a press outside the
    widget it is delivered to is not passed on to the LCL. }
  Gtk4ImplicitGrabStale: Boolean = False;
  Gtk4LastPressTime: guint32 = 0;
  Gtk4LastPressValid: Boolean = False;
  Gtk4ClickBreakTime: guint32 = 0;
  Gtk4ClickBreakValid: Boolean = False;
  { The check box / toggle whose native state GTK has already changed while
    its mouse messages are still being delivered (see Gtk4Toggled), and the
    state it had before: what RetrieveState answers until the change is
    reported. nil - none, or the LCL wrote a state of its own meanwhile. }
  Gtk4ToggleFlushWidget: TGtk4Widget = nil;
  Gtk4ToggleFlushOld: TCheckBoxState = cbUnchecked;

{ Patch GtkFixedLayout's class vtable so children are allocated at their
  set_size_request values instead of intrinsic minimums. Must be called
  once after gtk4_init, before any GtkFixed widgets are created. }
procedure PatchGtkFixedLayoutClass;

{ Patch GtkFixed's snapshot vfunc so LCL custom painting renders BEFORE child
  widgets, matching GTK2/Qt5 z-order. Must be called once after gtk4_init. }
procedure PatchGtkFixedSnapshotClass;

{ Check if AData points to a still-live TGtk4Widget instance (registered in
  the global live widget list). Used by callbacks and caret timer to avoid
  accessing freed Pascal objects during shutdown. }
function Gtk4IsLiveWidgetPointer(AData: gpointer): Boolean;

{ GTK4/X11: Get the absolute screen origin of a GtkWidget's toplevel window.
  Returns True on success (X11 backend), False on Wayland or if not available. }
function Gtk4X11GetWindowOrigin(AWidget: PGtkWidget; out X, Y: LongInt): Boolean;
{ GTK4/X11: the pointer position on the screen, wherever the pointer is. }
function Gtk4X11QueryPointer(out X, Y: LongInt): Boolean;
{ GTK4/X11: the decoration the window manager put around a toplevel. }
function Gtk4X11GetFrameExtents(AWidget: PGtkWidget; out ALeft, ARight, ATop, ABottom: LongInt): Boolean;
{ GTK4/X11: the part of a monitor that panels and docks leave free. }
function Gtk4X11MonitorWorkarea(AMonitor: PGdkMonitor; out ARect: TGdkRectangle): Boolean;
{ Which item of the monitor list is the primary monitor (X11 knows one,
  elsewhere the first). }
function Gtk4PrimaryMonitorIndex: guint;
{ Device pixels per application pixel on the X11 screen (1 elsewhere). }
function Gtk4X11ScreenScale: Integer;
function Gtk4WindowCanPresent(AWidget: TGtk4Widget): Boolean;
{ The image that follows the pointer while a TDragImageList drags (X11 only;
  elsewhere these do nothing and report False). }
function Gtk4DragImageBegin(const ABitmap: TBitmap; const AHotSpot: TPoint): Boolean;
function Gtk4DragImageMove(X, Y: Integer): Boolean;
function Gtk4DragImageSetVisible(AVisible: Boolean): Boolean;
procedure Gtk4DragImageEnd;

implementation

uses gtk4int, imglist, Grids;

type
  { Cracker class to access protected members of TCustomComboBox }
  TCustomComboBoxAccess = class(TCustomComboBox);
  TCustomGridAccess = class(TCustomGrid);
  TWinControlAccess = class(TWinControl);   { FindNextControl }
  { Cracker class to access protected members of TCustomListView }
  TCustomListViewAccess = class(TCustomListView);

  { Factory callback data for GtkColumnView columns }
  PColumnFactoryData = ^TColumnFactoryData;
  TColumnFactoryData = record
    ListView: TGtk4ListView;
    ColumnIndex: Integer;
  end;

function Gtk4WindowCanPresent(AWidget: TGtk4Widget): Boolean;
begin
  Result := AWidget <> nil;
  if Result and (AWidget.LCLObject is TCustomForm) then
    Result := TCustomForm(AWidget.LCLObject).HandleObjectShouldBeVisible;
end;

{ --- gdk_seat_grab/ungrab dynamic loading ---
  GDK4 bindings declare TGdkSeat.grab/ungrab as stubs. We dynamically load the
  real functions from libgtk-4.so.1 for native pointer capture (SetCapture).
  Works on both X11 and Wayland. }
type
  TGdkSeatGrabFunc = function(seat: Pointer; surface: Pointer;
    capabilities: guint; owner_events: gboolean;
    cursor: Pointer; event: Pointer;
    prepare_func: Pointer; prepare_func_data: Pointer): guint; cdecl;

var
  GdkpSeatGrab: TGdkSeatGrabFunc = nil;

procedure InitGdkSeatGrab;
var
  hGdk: TLibHandle;
begin
  GdkGrabInit := True;
  hGdk := LoadLibrary('libgtk-4.so.1');
  if hGdk = NilHandle then
    Exit;
  GdkpSeatGrab := TGdkSeatGrabFunc(GetProcAddress(hGdk, 'gdk_seat_grab'));
  GdkpSeatUngrab := GetProcAddress(hGdk, 'gdk_seat_ungrab');
end;

const
  { GDK_SEAT_CAPABILITY_POINTER = 1 shl 0 }
  GDK_SEAT_CAP_POINTER: guint = 1;

function Gtk4BitmapToPixbuf(const ABmp: TBitmap): PGdkPixbuf;
var
  AHandleObj: TObject;
  ALoader: PGdkPixbufLoader;
  AErr: PGError;
  APng: TPortableNetworkGraphic;
  AStream: TMemoryStream;
begin
  Result := nil;
  if (ABmp = nil) or ABmp.Empty then
    Exit;

  { TBitmap.Handle is lazily created; touching it here guarantees a consistent
    conversion path like Qt5/GTK2-based code paths. }
  AHandleObj := TObject(ABmp.Handle);
  if AHandleObj is TGtk4Image then
  begin
    { for GTK: red first (a copy, the caller releases it as before) }
    Result := Gtk4PixbufToGdkOrder(TGtk4Image(AHandleObj).Handle);
    Exit;
  end;

  { Fallback path: image-list extracted bitmaps can arrive without a TGtk4Image
    handle. Encode to PNG in-memory and let gdk-pixbuf decode it. }
  APng := TPortableNetworkGraphic.Create;
  AStream := TMemoryStream.Create;
  try
    APng.Assign(ABmp);
    APng.SaveToStream(AStream);
    if AStream.Size <= 0 then
      Exit;

    ALoader := gdk_pixbuf_loader_new;
    if ALoader = nil then
      Exit;
    try
      AErr := nil;
      if not gdk_pixbuf_loader_write(ALoader, Pguint8(AStream.Memory), AStream.Size, @AErr) then
      begin
        if AErr <> nil then
          g_error_free(AErr);
        Exit;
      end;

      AErr := nil;
      if not gdk_pixbuf_loader_close(ALoader, @AErr) then
      begin
        if AErr <> nil then
          g_error_free(AErr);
        Exit;
      end;

      Result := gdk_pixbuf_loader_get_pixbuf(ALoader);
      if Result <> nil then
        g_object_ref(Result);
    finally
      g_object_unref(ALoader);
    end;
  finally
    AStream.Free;
    APng.Free;
  end;
end;

{ ====================================================================
  GTK4 Event Controller Callbacks
  These build synthetic TGdkEvent records and delegate to the existing
  GtkEvent* methods which contain all LCL message delivery logic.
  The synthetic events are Pascal records, never passed to GTK4 API.
  ==================================================================== }

{ GTK4: Deferred mouse event dispatch.
  Button press/release events are dispatched via g_idle_add to avoid
  nested event processing inside GTK4 event controller callbacks.
  GTK4 blocks re-entrant event dispatch, which causes hangs when
  a button click triggers a modal dialog (e.g. File Open). }
type
  PDeferredMouseEvent = ^TDeferredMouseEvent;
  TDeferredMouseEvent = record
    Ctl: TGtk4Widget;
    Widget: PGtkWidget;  { N-296: with a reference - a handler that creates the
      handle again frees it, and the new object can have the address of Ctl
      (measured: a freed widget was read) }
    Obj: TObject;        { the control of Ctl; only compared, see
                           Gtk4DeferredCtlOK }
    Event: TGdkEvent;
    DoFocus: Boolean;
    NoClickFocus: Boolean; { H13: a press on it leaves the focus where it is }
    NbPage: gint;        { a press on a notebook: its page then, else -1 (N-293) }
    IsWindow: Boolean;
    CtxAtPress: Boolean; { a right press kept from GTK: LM_CONTEXTMENU goes with it }
  end;

var
  Gtk4ProcessingDeferredEvents: Boolean = False;

  { ---- The state of the keyboard focus, all of it ----

    What the LCL has been told. Written by Gtk4DeliverFocusChange only (and by
    the destructor of the control). }
  { the control that was last told via LM_SETFOCUS that it owns the keyboard
    focus: the single source of truth for LCL focus messages }
  Gtk4CurrentFocusCtl: TGtk4Widget = nil;
  { whether that control got the focus by a change the LCL intended. The
    restore after a menu must not override intended moves. }
  Gtk4FocusOwnerIntended: Boolean = False;
  Gtk4FocusDeliveryDepth: Integer = 0;

  { How the change that GTK is making now is to be read. Each one is set for
    the time of one call and put back after it. }
  { the grab is one of the LCL (Gtk4GrabFocusForLCL): the synchronous
    notify::focus-widget then knows it from a fallback of GTK (the focus
    dropped onto the notebook tab when a popover disappears). Not set while
    the handlers of the program run for that change. }
  Gtk4LCLFocusIntent: Boolean = False;
  { N-296: ProcessGtk4DeferredMouseEvents is giving the focus (not: delivering
    the events) }
  Gtk4DeferredFocusStage: Boolean = False;
  { N-295: the window whose loss of the focus (to nothing) the LCL is not told
    (see TGtk4NoteBook.SetPageIndex) }
  Gtk4FocusNotifyHoldWin: PGtkWidget = nil;

  { What waits. }
  { N-295: the window in which a focus change was kept from the LCL until the
    next pass of ProcessGtk4DeferredMouseEvents (Gtk4TabPressHoldsFocus,
    Gtk4TabFocusResync); owned reference }
  Gtk4TabFocusHeldWin: PGtkWidget = nil;
  { Debounce for grab-flap suppression: popover seat grabs flap is-active at
    the popover open/close rate; a REAL deactivation (user switched to another
    application while a dropdown was open) stays inactive. The pending check
    delivers the KILLFOCUS only if the window is still inactive when it
    fires. }
  Gtk4DeactivateCheckId: guint = 0;
  Gtk4DeactivateCheckWin: TGtk4Widget = nil;

  { Whether the application is the active one. Written by Gtk4SetAppActive. }
  Gtk4AppActive: Boolean = False;
  { the widget whose focus controller said "in" last, an address to compare
    only; nil: it said "out", and Gtk4FocusTimer looks whether another one
    says "in" }
  Gtk4LastFocusIn: PGtkWidget = nil;
  Gtk4FocusTimer: guint = 0;
  { the same question asked of the windows (Gtk4AppWindowActiveChanged) }
  Gtk4AppWindowTimer: guint = 0;

{ Lets AWidget have the focus because the LCL wants it (Gtk4LCLFocusIntent). }
procedure Gtk4GrabFocusForLCL(AWidget: PGtkWidget; ASelectText: Boolean = True);
var
  Outer: Boolean;
begin
  Outer := Gtk4LCLFocusIntent;
  Gtk4LCLFocusIntent := True;
  try
    if ASelectText then
      AWidget^.grab_focus
    else
      gtk_entry_grab_focus_without_selecting(PGtkEntry(AWidget));
  finally
    Gtk4LCLFocusIntent := Outer;
  end;
end;

procedure Gtk4StopTimer(var AId: guint);
begin
  if AId <> 0 then
    g_source_remove(AId);
  AId := 0;
end;

type
  { N-296: a notebook whose page a press on a tab is changing, while the
    handlers of the program run (see Gtk4DeferredEventWaits). Such a handler
    can open a form with another notebook in it, where the same happens again:
    all of them count, the innermost first. The records are on the stack. }
  PGtk4PageSwitch = ^TGtk4PageSwitch;
  TGtk4PageSwitch = record
    Ctl: TGtk4Widget;      { only compared, and so is Obj }
    Obj: TObject;          { the control of Ctl: a handler may free that one,
                             and another gets its address }
    Outer: PGtk4PageSwitch;
  end;

var
  Gtk4PageSwitches: PGtk4PageSwitch = nil;

procedure Gtk4TabFocusResync(AWanted: TGtk4Widget); forward;

{ True when a LATER queue entry describes the same physical button event
  as AInfo (same timestamp, button, event type and root position).
  CAPTURE-phase controllers append one entry per ancestor widget for a
  single click; the last entry is the deepest widget — the win32-style
  message target. }
{ True when the GTK focus widget of ACtl's toplevel lies inside ACtl's own
  widget subtree.  Used by the deferred click focus pass: LCL's Focused
  bookkeeping alone cannot detect GTK focus drifting to a sibling widget
  (e.g. the notebook tab) while LCL still believes the control is focused. }
function Gtk4WidgetSubtreeHasGtkFocus(ACtl: TGtk4Widget): Boolean;
var
  TL, F: PGtkWidget;
begin
  Result := False;
  if (ACtl = nil) or (ACtl.Widget = nil) then exit;
  if not Gtk4IsWidget(PGObject(ACtl.Widget)) then exit;
  TL := ACtl.Widget^.get_ancestor(gtk_window_get_type);
  if TL = nil then exit;
  F := gtk_window_get_focus(PGtkWindow(TL));
  if F = nil then exit;
  Result := (F = ACtl.Widget) or F^.is_ancestor(ACtl.Widget);
end;

function Gtk4SameButtonEvent(A, B: PDeferredMouseEvent): Boolean;
begin
  Result := (A^.Event.type_ = B^.Event.type_) and
     (A^.Event.button.time = B^.Event.button.time) and
     (A^.Event.button.button = B^.Event.button.button) and
     (A^.Event.button.x_root = B^.Event.button.x_root) and
     (A^.Event.button.y_root = B^.Event.button.y_root);
end;

function Gtk4DeferredQueueHasSameButtonEvent(AInfo: PDeferredMouseEvent): Boolean;
var
  j: Integer;
begin
  Result := False;
  for j := 0 to Gtk4DeferredMouseEvents.Count - 1 do
    if Gtk4SameButtonEvent(PDeferredMouseEvent(Gtk4DeferredMouseEvents[j]), AInfo) then
      Exit(True);
end;

{ N-296: GTK is changing the page for a press on a tab that still waits in the
  queue, and a handler of the program (OnChanging, OnChange, OnExit) runs a
  message loop - Application.ProcessMessages, or a dialog that asks whether to
  save. The press is not through then: delivered now, it gave the focus to the
  tabs before the page had changed (measured: OnExit and OnEnter once more,
  the focus on another control than the first one of the page, and a dialog
  lost the focus to the form behind it). It waits until the change is done,
  with the entries of the parents for the same press; what comes for other
  controls meanwhile is delivered. }
function Gtk4DeferredEventWaits(AInfo: PDeferredMouseEvent): Boolean;
var
  j: Integer;
  Other: PDeferredMouseEvent;
  Sw: PGtk4PageSwitch;
begin
  Result := False;
  Sw := Gtk4PageSwitches;
  while Sw <> nil do
  begin
    if (AInfo^.Ctl = Sw^.Ctl) and (AInfo^.Obj = Sw^.Obj) then Exit(True);
    if AInfo^.Event.type_ in [GDK_BUTTON_PRESS, GDK_2BUTTON_PRESS,
         GDK_3BUTTON_PRESS, GDK_BUTTON_RELEASE] then
      for j := 0 to Gtk4DeferredMouseEvents.Count - 1 do
      begin
        Other := PDeferredMouseEvent(Gtk4DeferredMouseEvents[j]);
        if (Other^.Ctl = Sw^.Ctl) and (Other^.Obj = Sw^.Obj)
           and Gtk4SameButtonEvent(Other, AInfo) then
          Exit(True);
      end;
    Sw := Sw^.Outer;
  end;
end;

{ N-296: Ctl is still the object the event was queued for - or a new one of the
  same control, made at the same address - and can be told }
function Gtk4DeferredCtlOK(AInfo: PDeferredMouseEvent): Boolean;
begin
  Result := Gtk4IsLiveWidgetPointer(AInfo^.Ctl)
    and (TObject(AInfo^.Ctl.LCLObject) = AInfo^.Obj) and AInfo^.Ctl.CanSendLCLMessage;
end;

{ the first entry that can be delivered now, or -1 }
function Gtk4NextDeferredEvent: Integer;
var
  j: Integer;
begin
  Result := -1;
  for j := 0 to Gtk4DeferredMouseEvents.Count - 1 do
    if not Gtk4DeferredEventWaits(PDeferredMouseEvent(Gtk4DeferredMouseEvents[j])) then
      Exit(j);
end;

var
  { the queued button event ProcessGtk4DeferredMouseEvents is delivering right
    now (0 = none): its handler sees that button as the event left it, also
    when a later event (the release of a fast click) has already arrived }
  Gtk4DeliveringButton: guint = 0;
  Gtk4DeliveringPressed: Boolean = False;

{ The button state is kept by button NUMBER, not by modifier mask: X11 has
  masks for buttons 1..3 only, and GTK 4.6.9 on Wayland numbers the masks in
  evdev order (right = BUTTON2_MASK, middle = BUTTON3_MASK) while the button
  numbers are the same on both. }
function Gtk4PointerButtonHeld(AButton: guint): Boolean;
begin
  if (Gtk4DeliveringButton <> 0) and (AButton = Gtk4DeliveringButton) then
    exit(Gtk4DeliveringPressed);
  Result := (AButton <= 31) and (AButton in Gtk4HeldPointerButtons);
end;

{ GTK's rule for a modal window (gtk_main_do_event): pointer events go to the
  modal window, its descendants and the windows that are transient for it.
  The queue is delivered by the widgetset itself, so the rule is applied here
  to what was queued before the modal form appeared. }
function Gtk4BlockedByModalForm(AWidget: PGtkWidget): Boolean;
var
  Modal: TCustomForm;
  ModalW, TL: PGtkWidget;
  n: Integer;
begin
  Result := False;
  if Screen = nil then exit;
  Modal := Screen.GetCurrentModalForm;
  if (Modal = nil) or not Modal.HandleAllocated then exit;
  if not Gtk4IsLiveWidgetPointer({%H-}Pointer(Modal.Handle)) then exit;
  ModalW := TGtk4Widget(Modal.Handle).Widget;
  if (ModalW = nil) or not ModalW^.get_mapped then exit;
  TL := gtk4_widget_get_root(AWidget);
  n := 0;
  while (TL <> nil) and (n < 32) do
  begin
    if TL = ModalW then exit;
    if not Gtk4IsGtkWindow(PGObject(TL)) then break;
    TL := PGtkWidget(gtk_window_get_transient_for(PGtkWindow(TL)));
    Inc(n);
  end;
  Result := True;
end;

function gtk4_text_grab_focus_without_selecting(self: PGtkWidget): gboolean; cdecl;
  external LazGtk4_library name 'gtk_text_grab_focus_without_selecting';

{ the text field of a single-line edit, a spin edit or a combo box, or nil }
function Gtk4EditableOf(ACtl: TGtk4Widget): PGtkEditable;
var
  W: PGtkWidget;
begin
  Result := nil;
  if not ACtl.IsWidgetOK then exit;
  if ACtl is TGtk4ComboBox then
    W := TGtk4ComboBox(ACtl).FEntry
  else if ACtl is TGtk4Entry then
    W := ACtl.Widget
  else
    exit;
  if (W <> nil) and Gtk4IsWidget(PGObject(W)) then
    Result := PGtkEditable(W);
end;

function Gtk4LastFocusTold: TObject; forward;

function Gtk4ComboListOpen(ACtl: TGtk4Widget): Boolean;
begin
  if ACtl is TGtk4ComboBox then
    Result := TGtk4ComboBox(ACtl).IsWidgetOK and TGtk4ComboBox(ACtl).PopoverVisible
  else if ACtl is TGtk4DropDown then
    Result := TGtk4DropDown(ACtl).IsWidgetOK and TGtk4DropDown(ACtl).GetDroppedDown
  else
    Result := False;
end;

{ A left press on the text of ACtl, which has not the focus: the focus goes
  there now and nothing is selected after it. False: a handler of the program
  freed the control. }
function Gtk4PressFocusEditable(ACtl: TGtk4Widget; APicked: PGtkWidget): Boolean;
var
  Ed: PGtkEditable;
  Txt: PGtkWidget;
  APos: gint;
  OnText: Boolean;
begin
  Result := True;
  Ed := Gtk4EditableOf(ACtl);
  if Ed = nil then exit;
  Txt := PGtkWidget(gtk_editable_get_delegate(Ed));
  if (Txt = nil) or Txt^.has_focus or not Txt^.can_focus or not Txt^.is_sensitive then exit;
  { on the buttons of a spin edit or a combo box the selection stays (qt5) }
  OnText := (APicked <> nil) and ((APicked = Txt) or APicked^.is_ancestor(Txt) or (APicked = PGtkWidget(Ed)));
  { the arrow of a combo box: the focus comes before the list opens }
  if not OnText and not (ACtl is TGtk4ComboBox) then exit;
  if (ACtl.LCLObject = nil) or (csDesigning in ACtl.LCLObject.ComponentState) then exit;
  g_object_ref(PGObject(Txt));
  gtk4_text_grab_focus_without_selecting(Txt);
  if not Gtk4IsLiveWidgetPointer(ACtl) then
    Result := False
  else if OnText and Txt^.has_focus then
  begin
    { the guard of a selection set by code (Gtk4SelHoldGuard) would bring it
      back }
    if ACtl is TGtk4ComboBox then
    begin
      TGtk4ComboBox(ACtl).FSel.ReselUntil := 0;
      TGtk4ComboBox(ACtl).FSel.CodeAt := 0;
    end
    else
    begin
      TGtk4Entry(ACtl).FSel.ReselUntil := 0;
      TGtk4Entry(ACtl).FSel.CodeAt := 0;
    end;
    APos := gtk_editable_get_position(PGtkEditable(Txt));
    gtk_editable_select_region(PGtkEditable(Txt), APos, APos);
    Result := Gtk4IsLiveWidgetPointer(ACtl);
  end;
  g_object_unref(PGObject(Txt));
end;

procedure ProcessGtk4DeferredMouseEvents;
var
  Info: PDeferredMouseEvent;
  i: Integer;
  FocusTarget: TGtk4Widget;
  FocusIsWindow: Boolean;
  BeforePress: TGtk4Widget;      { FocusTarget before the entries of this press }
  BeforeIsWindow: Boolean;
  PressTime: guint32;
  TabNB: TGtk4NoteBook;
  TabObj: TObject;
  FirstOfPage: TGtk4Widget;
  WasProcessing: Boolean;
  OuterButton: guint;
  OuterPressed: Boolean;
  WasFocusStage: Boolean;
begin
  if Gtk4DeferredMouseEvents = nil then exit;
  if Gtk4DeferredMouseEvents.Count = 0 then exit;
  if Gtk4NextDeferredEvent < 0 then exit;

  { Re-entered from a handler that runs a message loop of its own (ShowModal
    or Application.ProcessMessages in a mouse handler): the events queued
    since then are delivered here. They used to wait for the outer handler to
    return, so a modal form opened from OnMouseUp got no mouse button event at
    all (measured). Every entry leaves the queue before it is delivered, so
    nothing is delivered twice. }
  WasProcessing := Gtk4ProcessingDeferredEvents;
  OuterButton := Gtk4DeliveringButton;
  OuterPressed := Gtk4DeliveringPressed;
  Gtk4ProcessingDeferredEvents := True;
  WasFocusStage := Gtk4DeferredFocusStage;
  Gtk4DeferredFocusStage := True;
  try
    { GTK4: Find the deepest (last) focusable widget in the queue.
      CAPTURE phase fires parent→child, so the last DoFocus entry is the
      most specific (deepest) widget that should receive focus. Focusing
      only this widget avoids parent→child focus bouncing. }
    FocusTarget := nil;
    FocusIsWindow := False;
    BeforePress := nil;
    BeforeIsWindow := False;
    PressTime := 0;
    TabNB := nil;
    FirstOfPage := nil;
    for i := 0 to Gtk4DeferredMouseEvents.Count - 1 do
    begin
      Info := PDeferredMouseEvent(Gtk4DeferredMouseEvents[i]);
      if (Info^.Event.type_ in [GDK_BUTTON_PRESS, GDK_2BUTTON_PRESS, GDK_3BUTTON_PRESS])
         and (Info^.Event.button.time <> PressTime) then
      begin
        PressTime := Info^.Event.button.time;
        BeforePress := FocusTarget;
        BeforeIsWindow := FocusIsWindow;
      end;
      if Info^.DoFocus and Gtk4DeferredCtlOK(Info) and not Gtk4DeferredEventWaits(Info) then
      begin
        FocusTarget := Info^.Ctl;
        FocusIsWindow := Info^.IsWindow;
      end
      { H13: nor do the parents of such a control get it from this press }
      else if Info^.NoClickFocus and not Gtk4DeferredEventWaits(Info) then
      begin
        FocusTarget := BeforePress;
        FocusIsWindow := BeforeIsWindow;
      end;
    end;
    { N-293: a press on a tab that changed the page - the focus goes to the
      first control of the new page (measured on qt5: wherever it was before;
      the tabs keep it only when the page has nothing to focus, or when the
      tab pressed is the current one). GTK takes the focus to the tabs after
      'switch-page' (gtk_notebook_gesture_pressed), and the pass below gave it
      to the notebook once more. }
    for i := Gtk4DeferredMouseEvents.Count - 1 downto 0 do
    begin
      Info := PDeferredMouseEvent(Gtk4DeferredMouseEvents[i]);
      { the last press entry of the queue: the target of the latest press
        (a press somewhere else after the one on the tab decides instead) }
      if not (Info^.Event.type_ in [GDK_BUTTON_PRESS, GDK_2BUTTON_PRESS,
           GDK_3BUTTON_PRESS]) then Continue;
      if Gtk4DeferredEventWaits(Info) then Continue;
      if (Info^.NbPage >= 0)
         and Gtk4DeferredCtlOK(Info)
         and (Info^.Ctl is TGtk4NoteBook) and Info^.Ctl.IsWidgetOK
         and (PGtkNotebook(Info^.Ctl.GetContainerWidget)^.get_current_page <> Info^.NbPage) then
        TabNB := TGtk4NoteBook(Info^.Ctl);
      Break;
    end;
    { Info is not used after this: the handlers of OnEnter and OnExit run in
      FocusFirstOfPage, and a message loop in one of them empties the queue }
    TabObj := nil;
    if TabNB <> nil then TabObj := TabNB.LCLObject;
    if (TabNB <> nil) and TabNB.FocusFirstOfPage then
    begin
      FocusTarget := nil;
      { a handler ran: another object may have the address (N-296) }
      if Gtk4IsLiveWidgetPointer(TabNB) and (TObject(TabNB) is TGtk4NoteBook)
         and (TObject(TabNB.LCLObject) = TabObj) and TabNB.IsWidgetOK then
        FirstOfPage := TabNB.FirstOfPageWidget;
    end;
    { Apply focus once to the deepest widget }
    if (FocusTarget <> nil) and Gtk4IsLiveWidgetPointer(FocusTarget)
       and FocusTarget.CanSendLCLMessage then
    begin
      if FocusIsWindow then
        FocusTarget.Activate
      else
      { H2: the same press, or its release, has opened the list of the combo,
        and the keyboard is on the current row there: the focus stays in the
        list (the first Down only went back to that row). The LCL has been
        told of the focus already. }
      if not (Gtk4ComboListOpen(FocusTarget) and (Gtk4LastFocusTold = TObject(FocusTarget))) then
        LCLIntf.SetFocus(HWND(FocusTarget));
    end;
    { N-295: the focus GTK put on the tabs during the press was not told to
      the LCL - now what is true is }
    if Gtk4TabFocusHeldWin <> nil then
      Gtk4TabFocusResync(FirstOfPage);
    Gtk4DeferredFocusStage := False;

    { looked for anew each time: a handler that runs a message loop delivers
      from the same queue }
    while True do
    begin
      i := Gtk4NextDeferredEvent;
      if i < 0 then Break;
      Info := PDeferredMouseEvent(Gtk4DeferredMouseEvents[i]);
      Gtk4DeferredMouseEvents.Delete(i);
      try
        { Deliver each PHYSICAL button event only once, to the deepest
          widget (win32 semantics: only the target control receives the
          message).  CAPTURE-phase controllers fire parent->child and each
          appends its own entry for the same click, so if a later entry
          matches this one's identity key, skip this shallower entry.
          Key: (time, button, type) + root position as a time=0 safety
          net; applies to button press/release entries only. }
        if (Info^.Event.type_ in [GDK_BUTTON_PRESS, GDK_2BUTTON_PRESS,
             GDK_3BUTTON_PRESS, GDK_BUTTON_RELEASE]) and
           Gtk4DeferredQueueHasSameButtonEvent(Info) then
          Continue;
        { What was queued for a form before a modal form came up is not
          delivered behind it (a second click that was waiting when the first
          one opened the dialog): GTK sends such a form nothing new either.
          A press or a move also needs its control to be on screen still; a
          release is delivered, the control that got the press expects it. }
        if Gtk4DeferredCtlOK(Info)
           and Gtk4IsWidget(PGObject(Info^.Widget))
           and (Gtk4BlockedByModalForm(Info^.Widget)
             or ((Info^.Event.type_ <> GDK_BUTTON_RELEASE) and not Info^.Widget^.get_mapped)) then
          Continue;
        if Gtk4DeferredCtlOK(Info) then
        begin
          { see Gtk4DeliveringButton; nothing outlives the delivery, so the
            state the raw events left (Gtk4HeldPointerButtons) is never
            overwritten by an older queued event }
          if Info^.Event.type_ in [GDK_BUTTON_PRESS, GDK_2BUTTON_PRESS,
               GDK_3BUTTON_PRESS, GDK_BUTTON_RELEASE] then
          begin
            Gtk4DeliveringButton := Info^.Event.button.button;
            Gtk4DeliveringPressed := Info^.Event.type_ <> GDK_BUTTON_RELEASE;
          end;
          try
            if Info^.Event.type_ = GDK_MOTION_NOTIFY then
              Info^.Ctl.GtkEventMouseMove(Info^.Widget, @Info^.Event)
            else
            begin
              Info^.Ctl.FCtxMenuAtPress := Info^.CtxAtPress;
              Info^.Ctl.GtkEventMouse(Info^.Widget, @Info^.Event);
            end;
          finally
            Gtk4DeliveringButton := 0;
          end;
        end;
      finally
        g_object_unref(Info^.Widget);
        Dispose(Info);
      end;
    end;
    { N-296: a change that was kept back while the events were delivered and
      that no pass inside them has told }
    if (Gtk4TabFocusHeldWin <> nil) and (Gtk4DeferredMouseEvents.Count = 0) then
      Gtk4TabFocusResync(nil);
  finally
    Gtk4DeferredFocusStage := WasFocusStage;
    Gtk4ProcessingDeferredEvents := WasProcessing;
    Gtk4DeliveringButton := OuterButton;
    Gtk4DeliveringPressed := OuterPressed;
  end;
end;

procedure Gtk4HideInvisibleChildren(const AParent: TWinControl);
var
  i: Integer;
  AChild: TWinControl;
begin
  for i := 0 to AParent.ControlCount - 1 do
    if AParent.Controls[i] is TWinControl then
    begin
      AChild := TWinControl(AParent.Controls[i]);
      if not AChild.HandleAllocated then Continue;
      if AChild.IsControlVisible then
        { deeper too: a child that has been shown before keeps Showing=True
          while AParent is hidden and gets no ShowHide of its own now }
        Gtk4HideInvisibleChildren(AChild)
      { not a tab: its Visible tells which page is the active one }
      else if not (TObject(AChild.Handle) is TGtk4Page)
      and TGtk4Widget(AChild.Handle).Visible then
      begin
        { the LCL knows: no LM_SHOWWINDOW (Gtk4WidgetHide), no code of the
          program runs inside this loop }
        TGtk4Widget(AChild.Handle).BeginUpdate;
        TGtk4Widget(AChild.Handle).Visible := False;
        TGtk4Widget(AChild.Handle).EndUpdate;
      end;
    end;
end;

{ a control that is hidden cannot keep the mouse capture (qt5 gives it up too;
  measured: GetCaptureControl stayed on the hidden control) }
procedure Gtk4ReleaseCaptureOfHidden(AWidget: TGtk4Widget);
begin
  if (Gtk4CapturedWidget = nil) or (AWidget = nil) or (AWidget.Widget = nil) then exit;
  if not Gtk4IsWidget(PGObject(Gtk4CapturedWidget)) then
  begin
    Gtk4CapturedWidget := nil;
    exit;
  end;
  if (Gtk4CapturedWidget = AWidget.Widget) or (Gtk4CapturedWidget = AWidget.GetContainerWidget)
     or gtk_widget_is_ancestor(Gtk4CapturedWidget, AWidget.Widget) then
    LCLIntf.ReleaseCapture;
end;

function Gtk4HasDeferredMouseEvents: Boolean;
begin
  Result := (Gtk4DeferredMouseEvents <> nil) and
            (Gtk4DeferredMouseEvents.Count > 0);
end;

{ GTK reports the click of a button ('clicked', 'toggled') while the press and
  the release that made it still wait in the queue: OnClick came before
  OnMouseDown/OnMouseUp. They are delivered first (the order of qt5 and gtk2).
  Also when a delivery is under way: that is a handler running a message loop
  of its own (a modal form opened from OnMouseUp - measured: its buttons got
  the click first); ProcessGtk4DeferredMouseEvents is made for that. }
procedure Gtk4FlushMouseBeforeClick;
begin
  if Gtk4HasDeferredMouseEvents then
    ProcessGtk4DeferredMouseEvents;
end;

{ is a press or a release of ACtl itself still waiting in the queue? (a click
  made with the keyboard, or the change of another control, has none) }
function Gtk4DeferredQueueHasButtonEventFor(ACtl: TGtk4Widget): Boolean;
var
  i: Integer;
  Info: PDeferredMouseEvent;
begin
  Result := False;
  if Gtk4DeferredMouseEvents = nil then exit;
  for i := 0 to Gtk4DeferredMouseEvents.Count - 1 do
  begin
    Info := PDeferredMouseEvent(Gtk4DeferredMouseEvents[i]);
    if (Info^.Ctl = ACtl) and (Info^.Event.type_ in [GDK_BUTTON_PRESS, GDK_2BUTTON_PRESS,
         GDK_3BUTTON_PRESS, GDK_BUTTON_RELEASE]) then
      exit(True);
  end;
end;

function Gtk4IsUndoRedoShortcut(keyval: guint; keycode: guint; state: TGdkModifierType): Boolean;
var
  VK: Word;
begin
  Result := (GDK_CONTROL_MASK in state) and not (GDK_MOD1_MASK in state);
  if not Result then exit;
  { the same virtual key GtkEventKey delivers (Ctrl+Z on a non-Latin layout too) }
  VK := GdkKeyEventToLCLKey(keyval, keycode);
  Result := (VK = VK_Z) or (VK = VK_Y);
end;

procedure Gtk4FlushDesignInputBeforeCommandKey(keyval: guint; keycode: guint; state: TGdkModifierType);
begin
  if not Gtk4IsUndoRedoShortcut(keyval, keycode, state) then exit;

  if not Gtk4ProcessingDeferredEvents and Gtk4HasDeferredMouseEvents then
    ProcessGtk4DeferredMouseEvents;

  { IDE command enabled state is updated from Application.Idle.  Run it only
    just before designer undo/redo shortcuts are dispatched.  The deferred
    mouse queue may already be empty by this point, while the command state is
    still stale until the menu or idle machinery refreshes it. }
  if Assigned(Application) and Application.Active and (Application.ModalLevel = 0) then
    Application.Idle(False);
end;

{ GTK4: Legacy event controller callback for mouse events.
  GestureClick in capture phase doesn't fire reliably on GtkWindow,
  so we use EventControllerLegacy with GDK4 opaque event accessors instead.
  IMPORTANT: gdk_event_get_event_type returns GTK4-native values (GDK4_xxx
  constants from lazgtk4_compat), NOT the GTK3 enum values in lazgdk4.pas.
  Synthetic events must use the lazgdk4.pas constants (GDK_BUTTON_PRESS etc.)
  because GtkEventMouse checks Event^.type_ against those. }
const
  GTK4_BUTTON_MASKS: TGdkModifierType = [GDK_BUTTON1_MASK, GDK_BUTTON2_MASK, GDK_BUTTON3_MASK, GDK_BUTTON4_MASK, GDK_BUTTON5_MASK];

{ modifier-state element of a button number (none for buttons GDK does not map: X11 maps 1..5 only) }
function Gtk4ButtonMaskOf(AButton: guint): TGdkModifierType;
begin
  case AButton of
    1: Result := [GDK_BUTTON1_MASK];
    2: Result := [GDK_BUTTON2_MASK];
    3: Result := [GDK_BUTTON3_MASK];
    4: Result := [GDK_BUTTON4_MASK];
    5: Result := [GDK_BUTTON5_MASK];
  else
    Result := [];
  end;
end;

{ number of pointer buttons in a modifier state (buttons 1..5 have a mask) }
function Gtk4ButtonMaskCount(const AState: TGdkModifierType): Integer;
begin
  Result := Ord(GDK_BUTTON1_MASK in AState) + Ord(GDK_BUTTON2_MASK in AState) +
    Ord(GDK_BUTTON3_MASK in AState) + Ord(GDK_BUTTON4_MASK in AState) +
    Ord(GDK_BUTTON5_MASK in AState);
end;

{ True when the GTK event target W (a gtk_widget_pick result) lies inside a GtkScrollbar
  that is a descendant of AStop (the widget carrying our controller) - i.e. native chrome
  the LCL control must not see as client mouse input (qt5/gtk2 never deliver it).
  Walks W -> parents up to AStop; nil (pick found nothing) is not chrome. }
function Gtk4IsChromeTarget(W, AStop: PGtkWidget): Boolean;
var
  P: PGtkWidget;
begin
  Result := False;
  while W <> nil do
  begin
    if Gtk4IsVScrollbar(PGObject(W)) then Exit(True);   { GtkScrollbar, any orientation }
    { GtkColumnView header row (column titles, resize handles, header DnD): the first
      child of the column view, css name "header" (gtkcolumnview.c gtk_column_view_init).
      qt5 does not deliver header presses either; column clicks reach the LCL through
      the sorter signal (LVN_COLUMNCLICK), not through mouse messages. }
    P := gtk_widget_get_parent(W);
    if (P <> nil) and (g_type_name_from_instance(PGTypeInstance(P)) = 'GtkColumnView') and
       (W = gtk4_widget_get_first_child(P)) then Exit(True);
    if W = AStop then Exit;
    W := P;
  end;
end;

{ True when the GTK target W belongs to an LCL control other than ACtl - a descendant
  control's widget tree. Gtk4WidgetFromGtkWidget (gtk4int.pas) = direct 'lclwidget' tag
  or the nearest tagged ancestor (SetProp tags both FWidget and the container widget),
  validated against the live registry. nil target or no owner found -> False (deliver).
  An untagged subtree parented under a form (e.g. a popup menu popover) resolves to
  the form, as before. }
function Gtk4TargetOwnedByOther(ACtl: TGtk4Widget; W: PGtkWidget): Boolean;
var
  Owner: TGtk4Widget;
begin
  Result := False;
  if W = nil then Exit;
  Owner := Gtk4WidgetFromGtkWidget(W);
  Result := (Owner <> nil) and (Owner <> ACtl);
end;

type
  TGtk4CtxControl = class(TControl);

{ An edit control (entry, memo, combo with an entry) whose LCL control has a
  context menu of its own: a PopupMenu or an OnContextPopup handler. GtkText
  and GtkTextView open their menu on the right PRESS and claim the sequence,
  so the LCL never saw a release and never got LM_CONTEXTMENU (measured: the
  PopupMenu of a TEdit/TMemo/TComboBox could only be opened with the
  keyboard). For these the press is kept from GTK and LM_CONTEXTMENU is sent
  with it, like qt5 does; every other edit control is left to GTK. }
function Gtk4EditHasOwnContextMenu(ACtl: TGtk4Widget): Boolean;
var
  C: TControl;
begin
  Result := False;
  C := ACtl.LCLObject;
  if (C = nil) or (csDesigning in C.ComponentState) then Exit;
  if (ACtl.WidgetType * [wtEntry, wtMemo] = []) and not (ACtl is TGtk4ComboBox) then
    Exit;
  Result := Assigned(TGtk4CtxControl(C).OnContextPopup)
    or (TGtk4CtxControl(C).GetPopupMenu <> nil);
end;

{ GTK's own menu of the text widget of an edit control (the "menu.popup"
  action of GtkText/GtkTextView: at the caret) }
procedure Gtk4PopupNativeTextMenu(ACtl: TGtk4Widget);
var
  W: PGtkWidget;
  D: PGtkEditable;
begin
  if not ACtl.IsWidgetOK then Exit;
  if wtMemo in ACtl.WidgetType then
    W := ACtl.GetContainerWidget
  else
  begin
    if ACtl is TGtk4ComboBox then
      W := TGtk4ComboBox(ACtl).FEntry
    else
      W := ACtl.Widget;
    if (W = nil) or not g_type_check_instance_is_a(PGTypeInstance(W), gtk_editable_get_type) then
      Exit;
    D := gtk_editable_get_delegate(PGtkEditable(W));
    if D <> nil then
      W := PGtkWidget(D);
  end;
  if W <> nil then
    gtk4_widget_activate_action(W, 'menu.popup', nil);
end;

function Gtk4HiddenFocusEvent(AWin: TGtk4Window; AIn: Boolean): Boolean; forward;

function Gtk4LegacyEventCB(controller: PGtkEventController;
  event: PGdkEvent; Data: gpointer): gboolean; cdecl;
var
  evTypeNative: Integer;
  SynEvent: TGdkEvent;
  ACtl: TGtk4Widget;
  AWidget: PGtkWidget;
  x, y: double;
  NativeW: PGtkWidget;
  SurfOffX, SurfOffY: double;
  WidgetX, WidgetY: double;
  DeferInfo: PDeferredMouseEvent;
  PX, PY: double;
  HavePos, Latched, Captured, IsDesign: Boolean;
  BtnState: TGdkModifierType;
  Btn: guint;
  PickW: PGtkWidget;
begin
  Result := False;
  if Data = nil then exit;
  if not Gtk4IsLiveWidgetPointer(Data) then exit;

  evTypeNative := Ord(gdk_event_get_event_type(event));

  ACtl := TGtk4Widget(Data);
  if not ACtl.CanSendLCLMessage then exit;

  { only a toplevel gets these }
  if evTypeNative = GDK4_FOCUS_CHANGE then
  begin
    if ACtl is TGtk4Window then
      Result := Gtk4HiddenFocusEvent(TGtk4Window(ACtl), gdk4_focus_event_get_in(event));
    exit;
  end;

  AWidget := gtk_event_controller_get_widget(controller);

  { ---- Native chrome (scrollbars) is not client input -------------------------------
    This CAPTURE controller sits on FWidget and therefore also sees events whose GTK
    target is a descendant scrollbar (GtkScrolledWindow classes, and every ancestor of
    one). qt5/gtk2 never deliver those to the LCL control (dragging the thumb of a KMemo
    selected text). Decide before ANY side effect (TButtonControl exit, grab_focus, click
    counting, deferred queue). GTK keeps the implicit grab - and thus the event target - for
    the whole button sequence, so the classification is made once at the first press and
    kept until the last button is released. See PLAN_GTK4_SCROLLBAR_DRAG_SELECTS.md §6.1/§12. }
  if (evTypeNative = GDK4_BUTTON_PRESS) or (evTypeNative = GDK4_BUTTON_RELEASE) or
     (evTypeNative = GDK4_MOTION_NOTIFY) then
  begin
    { pointer position in AWidget coordinates: translate succeeded, or AWidget is the native }
    HavePos := False;
    PX := 0; PY := 0;
    IsDesign := (ACtl.LCLObject <> nil) and (csDesigning in ACtl.LCLObject.ComponentState);
    gdk4_event_get_position(event, x, y);
    NativeW := gtk4_widget_get_native(AWidget);
    if NativeW <> nil then
    begin
      gtk4_native_get_surface_transform(NativeW, @SurfOffX, @SurfOffY);
      if NativeW = AWidget then
      begin
        PX := x - SurfOffX;
        PY := y - SurfOffY;
        HavePos := True;
      end
      else
        HavePos := gtk4_widget_translate_coordinates(NativeW, AWidget,
          x - SurfOffX, y - SurfOffY, @PX, @PY);
    end;
    { GDK button masks are the state BEFORE the event: a press does not include the pressed
      button, a release still includes the released one (X11 XI2 pre-event state). }
    BtnState := gdk4_event_get_modifier_state(event) * GTK4_BUTTON_MASKS;
    { GetKeyState(VK_LBUTTON/VK_RBUTTON/VK_MBUTTON/VK_XBUTTONn): the keyboard
      device state carries no button bits, so keep the buttons as they are
      AFTER this event (qt5 answers from QGuiApplication::mouseButtons the same
      way). A motion that reports no button at all drops buttons 1..3: a
      release that never arrived here (taken by a native drag or a popup)
      does not stick once the pointer moves over one of our widgets again.
      (Crossing events are no use for this: GTK does not propagate
      GDK_ENTER/LEAVE_NOTIFY to widgets, gtkmain.c.) Buttons above 3 have no
      X11 mask and are left alone. }
    case evTypeNative of
      GDK4_BUTTON_PRESS:
        if gdk4_button_event_get_button(event) <= 31 then
          Include(Gtk4HeldPointerButtons, gdk4_button_event_get_button(event));
      GDK4_BUTTON_RELEASE:
      begin
        if gdk4_button_event_get_button(event) <= 31 then
          Exclude(Gtk4HeldPointerButtons, gdk4_button_event_get_button(event));
        { see Gtk4ImplicitGrabStale: GTK's own release rule }
        if Gtk4ButtonMaskCount(BtnState) = 1 then
          Gtk4ImplicitGrabStale := False
        else if Gtk4HeldPointerButtons = [] then
          Gtk4ImplicitGrabStale := True;
      end;
    else
      if BtnState = [] then
        Gtk4HeldPointerButtons := Gtk4HeldPointerButtons - [1, 2, 3];
    end;
    case evTypeNative of
      GDK4_BUTTON_PRESS:
      begin
        Btn := gdk4_button_event_get_button(event);
        if (BtnState = []) or (ACtl.FHeldButtons = []) then
        begin
          { first press of a button sequence: classify it once; later presses of other
            buttons keep this classification (same implicit grab target).
            - chrome (scrollbar, column header): GTK's, never the LCL's - except in design
              mode, where the designer selects/moves controls by any press on them.
            - a descendant LCL control's widget tree: that control's controller delivers
              it (qt5/gtk2: only the target control receives mouse input); this one
              neither queues the buttons nor delivers the motion. }
          ACtl.FHeldButtons := [];
          PickW := nil;
          if HavePos then
            PickW := gtk4_widget_pick(AWidget, PX, PY, GTK_PICK_DEFAULT);
          ACtl.FChromeSeq := (not IsDesign) and Gtk4IsChromeTarget(PickW, AWidget);
          ACtl.FSeqOtherOwner := Gtk4TargetOwnedByOther(ACtl, PickW);
          { a press outside this widget, sent here by GTK's stale implicit grab
            (Gtk4ImplicitGrabStale): the click was not meant for this control.
            Not delivered. (No click-history break: an ancestor that contains
            the point may deliver this very press, and the extra-button press
            that left the grab behind has already ended any click sequence.) }
          if Gtk4ImplicitGrabStale and HavePos and (PickW = nil) then
            ACtl.FSeqOtherOwner := True;
        end;
        if Btn <= 31 then Include(ACtl.FHeldButtons, Btn);
        if ACtl.FChromeSeq then
        begin
          { GTK handles the scrollbar; nothing queued, no focus. Invalidate the double-click
            history so the next client press starts a fresh count (a rejected press must not
            leave an older client press as the "previous click"). }
          Gtk4ClickBreakTime := gdk_event_get_time(event);
          Gtk4ClickBreakValid := True;
          exit;
        end;
        if ACtl.FSeqOtherOwner then exit;   { the owning control's controller counts and queues it }
      end;
      GDK4_BUTTON_RELEASE:
      begin
        Btn := gdk4_button_event_get_button(event);
        Latched := ACtl.FChromeSeq or ACtl.FSeqOtherOwner;
        if Btn <= 31 then Exclude(ACtl.FHeldButtons, Btn);
        { last button of the sequence released: by the masks, and by the numbers
          seen here (buttons 8/9 have no mask on X11) }
        if (BtnState - Gtk4ButtonMaskOf(Btn) = []) and (ACtl.FHeldButtons = []) then
        begin
          ACtl.FChromeSeq := False;
          ACtl.FSeqOtherOwner := False;
          ACtl.FHeldButtons := [];
        end;
        if Latched then exit;
      end;
      GDK4_MOTION_NOTIFY:
      begin
        { a chrome sequence with buttons held is still the scrollbar's implicit grab. A motion
          without buttons is delivered as hover even while latched (GTK may synthesize such a
          motion before a pending release; clearing the latch here would leak that release).
          Hover over chrome is not delivered either (qt5/gtk2 do not). }
        { LCL mouse capture (SetCaptureControl on an ancestor - the designer captures the
          form, user code may capture a parent from a child's MouseDown): the widgetset
          records it (Gtk4CapturedWidget) but does not route, so the captured control's
          controller delivers motion regardless of ownership. }
        Captured := (Gtk4CapturedWidget <> nil) and (Gtk4CapturedWidget = ACtl.GetContainerWidget);
        if BtnState <> [] then
        begin
          if ACtl.FChromeSeq then exit;
          if ACtl.FSeqOtherOwner and not Captured then exit;
        end
        else if HavePos then
        begin
          PickW := gtk4_widget_pick(AWidget, PX, PY, GTK_PICK_DEFAULT);
          if (not IsDesign) and Gtk4IsChromeTarget(PickW, AWidget) then exit;
          if (not Captured) and Gtk4TargetOwnedByOther(ACtl, PickW) then exit;
        end;
      end;
    end;
  end;

  case evTypeNative of
    GDK4_BUTTON_PRESS, GDK4_BUTTON_RELEASE:
    begin
      { TButtonControl (button, check box, radio button, toggle): the press
        and the release go to the LCL like those of any other control -
        OnMouseDown/OnMouseUp, and the context menu of a right click (they
        were left out here: a PopupMenu on a button could only be opened with
        the keyboard; qt5 and gtk2 deliver them). The click itself stays
        GTK's: its 'clicked'/'toggled' signal calls Click, so GtkEventMouse
        sends no LM_CLICKED of its own for these controls. Nothing is kept
        from GTK - this callback returns False. }

      { GTK4 composite input widgets (GtkEntry→GtkText, GtkTextView):
        CAPTURE-phase controllers fire before GTK4's native focus mechanism.
        GTK4 uses gtk_widget_pick to find the target, but GtkText (internal
        child of GtkEntry) needs focus for text input. Calling grab_focus
        synchronously here ensures focus enters the entry before TARGET phase,
        enabling text editing mode on click. }
      { the same for the text of a combo box, whose selection is guarded
        since N-294 (TGtk4ComboBox.SetEntrySelLength) }
      if (evTypeNative = GDK4_BUTTON_PRESS) and (ACtl is TGtk4ComboBox) then
      begin
        TGtk4ComboBox(ACtl).FSel.ReselUntil := 0;
        TGtk4ComboBox(ACtl).FSel.CodeAt := 0;
      end;
      if (evTypeNative = GDK4_BUTTON_PRESS) and
         (ACtl.WidgetType * [wtEntry, wtMemo] <> []) then
      begin
        if ACtl is TGtk4Entry then
        begin
          TGtk4Entry(ACtl).FSel.ReselUntil := 0;  { the press sets the caret (Gtk4SelHoldGuard) }
          TGtk4Entry(ACtl).FSel.CodeAt := 0;
        end;
        if wtEntry in ACtl.WidgetType then
        begin
          { button 1: Gtk4PressFocusEditable below }
          if (gdk4_button_event_get_button(event) <> 1) or not HavePos then
            gtk_entry_grab_focus_without_selecting(PGtkEntry(AWidget));
        end
        else
          AWidget^.grab_focus;
      end;
      { H6, H15: the focus comes with the press, and with it the selection of
        everything (AutoSelect, or an OnEnter). In qt5 the press comes after
        that and sets the caret. GTK leaves a selection alone when the press
        is on it - a drag then moved the text instead of selecting it. }
      if (evTypeNative = GDK4_BUTTON_PRESS) and (gdk4_button_event_get_button(event) = 1)
         and HavePos
         and not Gtk4PressFocusEditable(ACtl, gtk4_widget_pick(AWidget, PX, PY, GTK_PICK_DEFAULT)) then
        exit;

      FillChar(SynEvent{%H-}, SizeOf(SynEvent), 0);
      { Lazarus/GTK3 event type for GtkEventMouse. Double/triple/quad clicks are
        not classified here: GtkEventMouse asks the LCL (CheckMouseButtonDownUp). }
      if evTypeNative = GDK4_BUTTON_PRESS then
        SynEvent.type_ := GDK_BUTTON_PRESS
      else
        SynEvent.type_ := GDK_BUTTON_RELEASE;
      gdk4_event_get_position(event, x, y);
      { GTK4: gdk_event_get_position returns surface-relative coordinates
        (including CSD title bar). Always subtract CSD offset via
        gtk4_native_get_surface_transform to get content-relative coords.
        For nested child widgets, additionally translate from toplevel
        content coords to widget-local coords. }
      NativeW := gtk4_widget_get_native(AWidget);
      if NativeW <> nil then
      begin
        gtk4_native_get_surface_transform(NativeW, @SurfOffX, @SurfOffY);
        SynEvent.button.x_root := x - SurfOffX;
        SynEvent.button.y_root := y - SurfOffY;
        if (NativeW <> AWidget) and
           gtk4_widget_translate_coordinates(NativeW, AWidget,
             x - SurfOffX, y - SurfOffY, @WidgetX, @WidgetY) then
        begin
          SynEvent.button.x := WidgetX;
          SynEvent.button.y := WidgetY;
        end
        else
        begin
          SynEvent.button.x := x - SurfOffX;
          SynEvent.button.y := y - SurfOffY;
        end;
      end
      else
      begin
        SynEvent.button.x_root := x;
        SynEvent.button.y_root := y;
        SynEvent.button.x := x;
        SynEvent.button.y := y;
      end;
      SynEvent.button.button := gdk4_button_event_get_button(event);
      SynEvent.button.state := gdk4_event_get_modifier_state(event);
      SynEvent.button.send_event := 0;
      { Identify the physical event (deferred-dispatch dedup key — see
        ProcessGtk4DeferredMouseEvents).  Applies to both press and
        release: this block is shared by GDK4_BUTTON_PRESS/RELEASE. }
      SynEvent.button.time := gdk_event_get_time(event);
      { GTK4: Queue mouse button event for deferred dispatch. Events are
        processed in AppProcessMessages AFTER g_main_context_iteration
        returns, ensuring we are completely outside GLib dispatch and
        avoiding re-entrant event processing that causes modal dialog hangs. }
      New(DeferInfo);
      DeferInfo^.Ctl := ACtl;
      DeferInfo^.Widget := AWidget;
      DeferInfo^.Obj := ACtl.LCLObject;
      DeferInfo^.Event := SynEvent;
      { GTK4: Unlike GTK2/Qt5, GTK4's native click-to-focus does not work
        reliably for child widgets inside CAPTURE-phase event controller
        chains. Explicitly set focus on click for any focusable widget. }
      { Focus criterion: LCL bookkeeping (Focused) OR — for child controls —
        the GTK reality check: with single-source focus delivery LCL can
        legitimately consider a control focused while the GTK focus widget
        sits on a sibling (e.g. notebook tab after a page switch), and only
        a grab re-syncs key routing. }
      DeferInfo^.DoFocus := (evTypeNative = GDK4_BUTTON_PRESS) and
         ACtl.LCLObject.CanFocus and
         ((not ACtl.LCLObject.Focused) or
          ((not (wtWindow in ACtl.WidgetType)) and
           not Gtk4WidgetSubtreeHasGtkFocus(ACtl)));
      DeferInfo^.IsWindow := (wtWindow in ACtl.WidgetType);
      { H13: qt5 gives these no focus for a press (TQtWidget.InitializeWidget:
        QtTabFocus for a TQtCustomControl, QtNoFocus with csNoFocus) - a scroll
        box or a panel leaves it in the edit; a grid or an editor calls
        SetFocus in its own MouseDown. One the LCL already takes for focused
        still gets the GTK focus back. }
      DeferInfo^.NoClickFocus := (evTypeNative = GDK4_BUTTON_PRESS)
         and not DeferInfo^.IsWindow and not ACtl.LCLObject.Focused
         and ((csNoFocus in ACtl.LCLObject.ControlStyle) or (ACtl.LCLObject is TCustomControl));
      if DeferInfo^.NoClickFocus then
        DeferInfo^.DoFocus := False;
      DeferInfo^.NbPage := -1;
      if (evTypeNative = GDK4_BUTTON_PRESS) and (SynEvent.button.button = 1)
         and (ACtl is TGtk4NoteBook) and ACtl.IsWidgetOK then
        DeferInfo^.NbPage := PGtkNotebook(ACtl.GetContainerWidget)^.get_current_page;
      { see Gtk4EditHasOwnContextMenu: GTK does not get this right press. Not
        while the left or the middle button is held - GTK opens no context
        menu then either (gdk_event_triggers_context_menu). The mark travels
        with the queued event. }
      DeferInfo^.CtxAtPress := (evTypeNative = GDK4_BUTTON_PRESS)
        and (SynEvent.button.button = 3)
        and (SynEvent.button.state * [GDK_BUTTON1_MASK, GDK_BUTTON2_MASK] = [])
        and Gtk4EditHasOwnContextMenu(ACtl);
      if DeferInfo^.CtxAtPress then
        Result := True;
      g_object_ref(AWidget); { while it waits in the queue, see TDeferredMouseEvent }
      Gtk4DeferredMouseEvents.Add(DeferInfo);
    end;
    GDK4_MOTION_NOTIFY:
    begin
      FillChar(SynEvent{%H-}, SizeOf(SynEvent), 0);
      SynEvent.type_ := GDK_MOTION_NOTIFY;
      gdk4_event_get_position(event, x, y);
      { Convert surface-relative to content-relative (subtract CSD offset).
        For nested widgets, additionally translate to widget-local coords. }
      NativeW := gtk4_widget_get_native(AWidget);
      if NativeW <> nil then
      begin
        gtk4_native_get_surface_transform(NativeW, @SurfOffX, @SurfOffY);
        if (NativeW <> AWidget) and
           gtk4_widget_translate_coordinates(NativeW, AWidget,
             x - SurfOffX, y - SurfOffY, @WidgetX, @WidgetY) then
        begin
          SynEvent.motion.x := WidgetX;
          SynEvent.motion.y := WidgetY;
        end
        else
        begin
          SynEvent.motion.x := x - SurfOffX;
          SynEvent.motion.y := y - SurfOffY;
        end;
      end
      else
      begin
        SynEvent.motion.x := x;
        SynEvent.motion.y := y;
      end;
      SynEvent.motion.state := gdk4_event_get_modifier_state(event);
      { Button events wait in the queue until the main loop iteration is over.
        A move that arrives while one is waiting must not overtake it
        (measured: press+move in one go gave MouseMove with the button down
        before MouseDown, 20 of 20): it waits behind it. }
      if (Gtk4DeferredMouseEvents <> nil) and (Gtk4DeferredMouseEvents.Count > 0) then
      begin
        New(DeferInfo);
        DeferInfo^.Ctl := ACtl;
        DeferInfo^.Widget := AWidget;
        DeferInfo^.Obj := ACtl.LCLObject;
        DeferInfo^.Event := SynEvent;
        DeferInfo^.DoFocus := False;
        DeferInfo^.NoClickFocus := False;
        DeferInfo^.NbPage := -1;
        DeferInfo^.IsWindow := False;
        DeferInfo^.CtxAtPress := False;
        g_object_ref(AWidget);
        Gtk4DeferredMouseEvents.Add(DeferInfo);
      end
      else
        ACtl.GtkEventMouseMove(AWidget, @SynEvent);
    end;
    GDK4_ENTER_NOTIFY:
    begin
      FillChar(SynEvent{%H-}, SizeOf(SynEvent), 0);
      SynEvent.type_ := GDK_ENTER_NOTIFY;
      gdk4_event_get_position(event, x, y);
      { Convert surface-relative to content-relative (subtract CSD offset).
        For nested widgets, additionally translate to widget-local coords. }
      NativeW := gtk4_widget_get_native(AWidget);
      if NativeW <> nil then
      begin
        gtk4_native_get_surface_transform(NativeW, @SurfOffX, @SurfOffY);
        if (NativeW <> AWidget) and
           gtk4_widget_translate_coordinates(NativeW, AWidget,
             x - SurfOffX, y - SurfOffY, @WidgetX, @WidgetY) then
        begin
          SynEvent.crossing.x := WidgetX;
          SynEvent.crossing.y := WidgetY;
        end
        else
        begin
          SynEvent.crossing.x := x - SurfOffX;
          SynEvent.crossing.y := y - SurfOffY;
        end;
      end
      else
      begin
        SynEvent.crossing.x := x;
        SynEvent.crossing.y := y;
      end;
      ACtl.GtkEventMouseEnterLeave(AWidget, @SynEvent);
    end;
    GDK4_LEAVE_NOTIFY:
    begin
      FillChar(SynEvent{%H-}, SizeOf(SynEvent), 0);
      SynEvent.type_ := GDK_LEAVE_NOTIFY;
      ACtl.GtkEventMouseEnterLeave(AWidget, @SynEvent);
    end;
  end;
end;

function gdk4_event_get_display(event: PGdkEvent): Pointer; cdecl;
  external LazGdk4_library name 'gdk_event_get_display';
function gdk4_key_event_get_keycode(event: PGdkEvent): guint; cdecl;
  external LazGdk4_library name 'gdk_key_event_get_keycode';

procedure Gtk4KeyNoteDelivered(AEv: PGdkEvent; ATo: Pointer); forward;

function Gtk4ComposeKeyTimerCB(AData: gpointer): gboolean; cdecl;
begin
  Result := False;
  if not Gtk4IsLiveWidgetPointer(AData) then exit;
  TGtk4Widget(AData).FComposeKeyTimer := 0;
  TGtk4Widget(AData).ComposeKeyGo;
end;

{ H5, H14: a key that ends a composition (Return, Space, an arrow, a digit).
  fcitx hands it back as not its own before its commit arrives, so the key was
  done first: Return in a grid went to the next cell and the syllable into
  that one, in an edit the default button did not get it. qt5 has the commit
  first. The press is kept here and put into the queue again once the commit
  is in - as an event, because the commit can move the focus (a grid opens
  its editor), and the key belongs to who has it then. Held once: without a
  commit it goes on after a moment as it is. True: held. }
function TGtk4Widget.ComposeKeyHold(AEv: PGdkEvent; keyval: guint): Boolean;
begin
  Result := False;
  if (AEv = nil) or ComposeKeyHeldBefore(AEv) then exit;
  { modifier keys, see Gtk4EntryWantsPreDispatch }
  if ((keyval >= $FFE1) and (keyval <= $FFEE)) or (keyval = $FF7F) or
     (keyval = $FF14) or (keyval = $FF7E) or (keyval = $FE03) then exit;
  ComposeKeyGo;                       { an earlier one first }
  if FComposeKeyPast[FComposeKeyPastNext] <> nil then
    gdk4_event_unref(FComposeKeyPast[FComposeKeyPastNext]);
  FComposeKeyEv := gdk4_event_ref(AEv);
  FComposeKeyPast[FComposeKeyPastNext] := FComposeKeyEv;
  FComposeKeyPastNext := (FComposeKeyPastNext + 1) mod Length(FComposeKeyPast);
  FComposeKeyWaits := True;
  FComposeKeyTimer := g_timeout_add(150, @Gtk4ComposeKeyTimerCB, Self);
  Result := True;
end;

{ held once, not again: with two keys in the queue each would hold the other }
function TGtk4Widget.ComposeKeyHeldBefore(AEv: PGdkEvent): Boolean;
var
  i: Integer;
begin
  Result := False;
  if AEv = nil then exit;
  for i := 0 to High(FComposeKeyPast) do
    if FComposeKeyPast[i] = AEv then exit(True);
end;

{ The key held is released before the commit is in (a program busy at the
  time): the release has to come after the press - the LCL clicks the default
  button by it. True: it waits. }
function TGtk4Widget.ComposeKeyUpHold(AEv: PGdkEvent): Boolean;
begin
  Result := False;
  if (AEv = nil) or not FComposeKeyWaits then exit;
  if AEv = FComposeKeyUp then exit(True);
  if (FComposeKeyUp <> nil)
     or (gdk4_key_event_get_keycode(AEv) <> gdk4_key_event_get_keycode(FComposeKeyEv)) then exit;
  FComposeKeyUp := gdk4_event_ref(AEv);
  Gtk4KeyNoteDelivered(AEv, Self);     { not a key of the parents either }
  Result := True;
end;

{ The same for the text widgets, whose input method is GTK's: a controller of
  the text for BUBBLE is asked when the input method has declined the key and
  before the key bindings of the text. Only Return: it does nothing to the
  text, and the LCL has to get it first (the default button). }
function Gtk4ComposeDeclinedCB(controller: PGtkEventController; keyval: guint;
  {%H-}keycode: guint; state: TGdkModifierType; Data: gpointer): gboolean; cdecl;
var
  Composing: Boolean;
begin
  Result := False;
  if not Gtk4IsLiveWidgetPointer(Data) or not TGtk4Widget(Data).CanSendLCLMessage then exit;
  if (keyval <> GDK_KEY_Return) and (keyval <> GDK_KEY_KP_Enter) then exit;
  if state * [GDK_SHIFT_MASK, GDK_CONTROL_MASK, GDK_MOD1_MASK] <> [] then exit;
  if TGtk4Widget(Data) is TGtk4Entry then
    Composing := TGtk4Entry(Data).FPreeditText <> ''
  else
    Composing := (TGtk4Widget(Data) is TGtk4ComboBox) and TGtk4ComboBox(Data).Composing;
  if Composing then
    Result := TGtk4Widget(Data).ComposeKeyHold(
      gtk4_event_controller_get_current_event(controller), keyval);
end;

procedure TGtk4Widget.ComposeWatchText(AText: PGtkWidget);
var
  Ctl: PGtkEventController;
begin
  Ctl := gtk4_event_controller_key_new;
  gtk_event_controller_set_propagation_phase(Ctl, GTK_PHASE_BUBBLE);
  g_signal_connect_data(Ctl, 'key-pressed', TGCallback(@Gtk4ComposeDeclinedCB), Self, nil, G_CONNECT_DEFAULT);
  FComposeKeyCtl := PGtkEventController(g_object_ref(PGObject(Ctl)));
  gtk4_widget_add_controller(AText, Ctl);
end;

{ the commit is in: the held key goes on }
procedure TGtk4Widget.ComposeKeyGo;
begin
  if FComposeKeyTimer <> 0 then
  begin
    g_source_remove(FComposeKeyTimer);
    FComposeKeyTimer := 0;
  end;
  if not FComposeKeyWaits then exit;
  FComposeKeyWaits := False;
  gdk_display_put_event(gdk4_event_get_display(FComposeKeyEv), FComposeKeyEv);
  if FComposeKeyUp <> nil then
  begin
    gdk_display_put_event(gdk4_event_get_display(FComposeKeyUp), FComposeKeyUp);
    gdk4_event_unref(FComposeKeyUp);
    FComposeKeyUp := nil;
  end;
end;

procedure TGtk4Widget.ComposeKeyForget;
var
  i: Integer;
begin
  if FComposeKeyTimer <> 0 then
  begin
    g_source_remove(FComposeKeyTimer);
    FComposeKeyTimer := 0;
  end;
  FComposeKeyWaits := False;
  FComposeKeyEv := nil;
  for i := 0 to High(FComposeKeyPast) do
    if FComposeKeyPast[i] <> nil then
    begin
      gdk4_event_unref(FComposeKeyPast[i]);
      FComposeKeyPast[i] := nil;
    end;
  if FComposeKeyUp <> nil then
    gdk4_event_unref(FComposeKeyUp);
  FComposeKeyUp := nil;
  if FComposeKeyCtl <> nil then
  begin
    g_signal_handlers_disconnect_matched(PGObject(FComposeKeyCtl),
      [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
    g_object_unref(PGObject(FComposeKeyCtl));
    FComposeKeyCtl := nil;
  end;
end;

{ IME preedit-start callback: fired when composition begins (CJK/Hangul) }
procedure Gtk4IMPreeditStartCB({%H-}context: PGtkIMContext; Data: gpointer); cdecl;
var
  ACtl: TGtk4Widget;
  Msg: TLMessage;
begin
  if (Data = nil) or not Gtk4IsLiveWidgetPointer(Data) then Exit;
  ACtl := TGtk4Widget(Data);
  if not ACtl.CanSendLCLMessage then Exit;
  ACtl.FIMPreeditActive := True;
  ACtl.FIMSkipDelete := True;
  FillChar(Msg{%H-}, SizeOf(Msg), #0);
  Msg.Msg := LM_IM_COMPOSITION;
  Msg.WParam := GTK_IM_FLAG_START;
  Msg.LParam := 0;
  ACtl.DeliverMessage(Msg, False);
end;

{ IME preedit-end callback: fired when composition ends }
procedure Gtk4IMPreeditEndCB({%H-}context: PGtkIMContext; Data: gpointer); cdecl;
var
  ACtl: TGtk4Widget;
  Msg: TLMessage;
begin
  if (Data = nil) or not Gtk4IsLiveWidgetPointer(Data) then Exit;
  ACtl := TGtk4Widget(Data);
  if not ACtl.CanSendLCLMessage then Exit;
  ACtl.FIMPreeditActive := False;
  FillChar(Msg{%H-}, SizeOf(Msg), #0);
  Msg.Msg := LM_IM_COMPOSITION;
  Msg.WParam := GTK_IM_FLAG_END;
  Msg.LParam := 0;
  ACtl.DeliverMessage(Msg, False);
end;

{ IME preedit-changed callback: fired when the intermediate preedit text changes.
  Called repeatedly as the user types CJK/Hangul characters to show
  the "in-progress" composition (e.g., ㅎ → 하 → 한). }
procedure Gtk4IMPreeditChangedCB(context: PGtkIMContext; Data: gpointer); cdecl;
var
  ACtl: TGtk4Widget;
  Msg: TLMessage;
  str: Pgchar;
  pangoattr: PPangoAttrList;
  curpos: gint;
  Flag: WPARAM;
  PreeditStr: string;
begin
  if (Data = nil) or not Gtk4IsLiveWidgetPointer(Data) then Exit;
  ACtl := TGtk4Widget(Data);
  if not ACtl.CanSendLCLMessage then Exit;
  ACtl.FIMPreeditActive := True;

  { Retrieve the current preedit string, Pango attributes, and cursor offset }
  str := nil;
  pangoattr := nil;
  curpos := 0;
  gtk_im_context_get_preedit_string(context, @str, @pangoattr, @curpos);
  if str <> nil then
    PreeditStr := str
  else
    PreeditStr := '';
  ACtl.FComposeText := PreeditStr;
  if str <> nil then
    g_free(str);
  if pangoattr <> nil then
    pango_attr_list_unref(pangoattr);

  Flag := GTK_IM_FLAG_PREEDIT;
  if not ACtl.FIMSkipDelete then
    Flag := Flag or GTK_IM_FLAG_REPLACE
  else
    ACtl.FIMSkipDelete := False;

  FillChar(Msg{%H-}, SizeOf(Msg), #0);
  Msg.Msg := LM_IM_COMPOSITION;
  Msg.WParam := Flag;
  Msg.LParam := LPARAM(PChar(PreeditStr));
  ACtl.DeliverMessage(Msg, False);
end;

{ IME commit callback: fired when the input method produces a final string.
  For controls with an IME handler (SynEdit), sends LM_IM_COMPOSITION(COMMIT)
  so the handler can replace preedit selection with final text.
  For other controls, falls back to IntfUTF8KeyPress. }
procedure Gtk4IMCommitCB({%H-}context: PGtkIMContext; str: Pgchar; Data: gpointer); cdecl;
var
  ACtl: TGtk4Widget;
  UTF8Str: TUTF8Char;
  Msg: TLMessage;
  CharMsg: TLMChar;
  FocusObj: TObject;
  Late, Used: Boolean;
begin
  if Data = nil then exit;
  ACtl := TGtk4Widget(Data);
  if not ACtl.CanSendLCLMessage then exit;
  if (str = nil) or (str^ = #0) then exit;
  { H5: the character of the key itself, inserted by the input method because
    it does not want the key while it composes: the commit is still to come,
    the key goes after it }
  if ACtl.FIMPreeditActive and (string(str) <> ACtl.FComposeText)
     and (ACtl.FCapturedKeyEv <> nil) and (ACtl.FIMKeyCtl <> nil)
     and (gtk4_event_controller_get_current_event(ACtl.FIMKeyCtl) = ACtl.FCapturedKeyEv)
     and (string(str) = ACtl.FCapturedKeyText)
     and ACtl.ComposeKeyHold(ACtl.FCapturedKeyEv, 0) then exit;
  FocusObj := nil;
  if Gtk4LastFocusTold <> nil then
    FocusObj := TGtk4Widget(Gtk4LastFocusTold).LCLObject;
  { A commit opened the editor of this control (a grid), the input method had
    begun the next syllable here by then and commits it now: it replaced the
    first one. qt5 has it dropped (H5). }
  Late := (FocusObj is TWinControl) and (FocusObj <> ACtl.LCLObject);
  if Late and ACtl.LCLObject.ContainsControl(TWinControl(FocusObj)) then
  begin
    if ACtl.FIMPreeditActive and (ACtl.LCLObject is TCustomGrid) then exit;
    Late := False;
  end;
  { the key that ended the composition comes next (it is only queued here) }
  ACtl.ComposeKeyGo;

  { Try LM_IM_COMPOSITION(COMMIT) first — SynEdit's IME handler processes this
    and replaces the selected preedit text with the committed text. }
  FillChar(Msg{%H-}, SizeOf(Msg), #0);
  Msg.Msg := LM_IM_COMPOSITION;
  Msg.WParam := GTK_IM_FLAG_COMMIT;
  Msg.LParam := LPARAM(PChar(str));
  ACtl.DeliverMessage(Msg, False);
  { the handler may have freed the control }
  if not Gtk4IsLiveWidgetPointer(Data) or not ACtl.CanSendLCLMessage then exit;

  { If handled by IME handler (Result=1), the text is already inserted.
    Otherwise, fall back to IntfUTF8KeyPress for controls without IME handling. }
  if Msg.Result = 0 then
  begin
    UTF8Str := str;
    Used := ACtl.LCLObject.IntfUTF8KeyPress(UTF8Str, 1, False);
    { the commit of a composition the focus change ended: it came after the
      control was left, and what it opened to edit is not to stay open }
    if Late and Gtk4IsLiveWidgetPointer(Data) and ACtl.CanSendLCLMessage
       and (ACtl.LCLObject is TCustomGrid) then
      TCustomGridAccess(ACtl.LCLObject).EditorMode := False;
    if Used then exit;
    { a single-byte character goes on as CN_CHAR / LM_CHAR (OnKeyPress), the
      way the character of a key press does in GtkEventKey (measured: a grid
      got OnUTF8KeyPress and no OnKeyPress for a typed letter; qt5 and gtk2
      give both) }
    if (Length(UTF8Str) <> 1) or not Gtk4IsLiveWidgetPointer(Data) or
       not ACtl.CanSendLCLMessage then exit;
    FillChar(CharMsg{%H-}, SizeOf(CharMsg), 0);
    CharMsg.Msg := CN_CHAR;
    CharMsg.KeyData := 1;
    CharMsg.CharCode := Ord(UTF8Str[1]);
    NotifyApplicationUserInput(ACtl.LCLObject, CharMsg.Msg);
    if not ACtl.CanSendLCLMessage then exit;
    if (ACtl.DeliverMessage(CharMsg, True) <> 0) or (CharMsg.CharCode = VK_UNKNOWN) then exit;
    if not Gtk4IsLiveWidgetPointer(Data) or not ACtl.CanSendLCLMessage then exit;
    CharMsg.Msg := LM_CHAR;
    NotifyApplicationUserInput(ACtl.LCLObject, CharMsg.Msg);
    if not ACtl.CanSendLCLMessage then exit;
    ACtl.DeliverMessage(CharMsg, True);
  end;
end;

{ im-update: fired AFTER filter_keypress returns TRUE (IM handled the key).
  If this fires, key-pressed signal will NOT fire for the same event. }
procedure Gtk4IMUpdateCB({%H-}controller: PGtkEventController; Data: gpointer); cdecl;
begin
  { IM handled the key — key-pressed/key-released won't fire for this event.
    Currently a no-op; kept for potential future use. }
  if Data = nil then exit;
end;

{ True when AWidget is a form and a child control is focused, so a key that
  bubbled up to the form's key controller was already delivered (KeyPreview
  included) by that child's own controller. Suppresses the double
  Form.OnKeyDown/OnKeyUp this bubbling would otherwise cause. When no child
  control is active the form legitimately owns the key. }
function Gtk4FormKeyBelongsToChild(AWidget: TGtk4Widget): Boolean;
begin
  Result := (wtWindow in AWidget.WidgetType)
    and (AWidget.LCLObject is TCustomForm)
    and (TCustomForm(AWidget.LCLObject).ActiveControl <> nil);
end;

{ A key event is delivered to one LCL control: the one whose key controller is
  the first to see it in BUBBLE (the control that owns the focus widget). An
  event the control did not use up goes on to the controllers of all its
  parents, and each of them delivered it again as its own key (measured: F3 in
  a grid on a tab sheet came as OnKeyDown of the grid, of the tab sheet and of
  the page control, with the KeyPreview of the form three times; every key-up
  came to every parent; gtk2 and qt5: the grid only). The event object tells
  the copies apart - a reference is kept, so the address cannot come back for
  another event. }
var
  Gtk4KeyDelivered: record
    Ev: PGdkEvent;      { owned reference }
    Target: Pointer;    { the TGtk4Widget, an address to compare only }
    { about that event: }
    Handled: Boolean;   { the LCL used it (a handler cleared it, a shortcut took it) }
    Scrolled: Boolean;  { its copy has scrolled a parent (Gtk4KeyCopyScrollsParent) }
  end = (Ev: nil; Target: nil; Handled: False; Scrolled: False);

procedure Gtk4KeyForgetDelivered;
var
  Old: PGdkEvent;
begin
  Old := Gtk4KeyDelivered.Ev;
  FillChar(Gtk4KeyDelivered, SizeOf(Gtk4KeyDelivered), 0);
  if Old <> nil then
    gdk4_event_unref(Old);
end;

procedure Gtk4KeyNoteDelivered(AEv: PGdkEvent; ATo: Pointer);
begin
  if AEv = nil then exit;
  if AEv <> Gtk4KeyDelivered.Ev then
  begin
    Gtk4KeyForgetDelivered;
    Gtk4KeyDelivered.Ev := gdk4_event_ref(AEv);
  end;
  Gtk4KeyDelivered.Target := ATo;
end;

{ the control the event was delivered to says what the LCL did with it; a
  widget that still lets GTK have a handled key (a memo) passes its copy on
  to the parents }
procedure Gtk4KeyNoteHandled(AEv: PGdkEvent; AHandled: Boolean);
begin
  if AHandled and (AEv <> nil) and (AEv = Gtk4KeyDelivered.Ev) then
    Gtk4KeyDelivered.Handled := True;
end;

{ AWidget: the widget of the controller that asks. The control that got the
  event has to be alive and inside that widget: an input method may put the
  same event object into the queue again, and by then the focus can be in
  another part of the window - that control is no parent of the first one and
  takes the key as before. }
function Gtk4KeyDeliveredToOther(AEv: PGdkEvent; ATo: Pointer; AWidget: PGtkWidget): Boolean;
var
  W: PGtkWidget;
begin
  Result := False;
  if (AEv = nil) or (AEv <> Gtk4KeyDelivered.Ev) or (ATo = Gtk4KeyDelivered.Target) then exit;
  if (AWidget = nil) or not Gtk4IsLiveWidgetPointer(Gtk4KeyDelivered.Target) then exit;
  W := TGtk4Widget(Gtk4KeyDelivered.Target).Widget;
  Result := (W <> nil) and Gtk4IsWidget(PGObject(W)) and W^.is_ancestor(AWidget);
end;

{ what GTK was told about the copy of an arrow press at a parent control
  before, by GtkEventKey: kept from GTK (the rule of the arrow keys there).
  That answer stays - it is what keeps an arrow the child left alone from the
  move-focus bindings of GtkWindow (measured: Ctrl+Down in an edit in a panel
  went to the next control without it; an edit placed on the form itself has
  that, the form's controller answers nothing for a child's key). }
function Gtk4KeyParentKeepsArrow(ACtl: TGtk4Widget; keyval: guint; keycode: guint): Boolean;
var
  VK: Word;
begin
  VK := GdkKeyEventToLCLKey(keyval, keycode);
  Result := ((VK = VK_UP) or (VK = VK_DOWN) or (VK = VK_LEFT) or (VK = VK_RIGHT))
    and (gdk_keyval_to_unicode(keyval) = 0)
    and not ACtl.ArrowKeysToLCL and not ACtl.ArrowKeysNative
    and ([wtEntry, wtMemo] * ACtl.WidgetType = []);
end;

{ An arrow or page key the focused control got and left alone - neither the
  LCL (the key came back unchanged) nor the GTK widget took it, so its copy
  arrived at a parent - scrolls the nearest scrolling parent of that control
  (form, scroll box, frame) whose scroll bar is shown: Up/Down and
  Left/Right by one step, Page Up/Down by one page. That is what qt5 does
  (measured: edit on an AutoScroll form, Down +8 = the Increment of the bar,
  Page Down + one page; the same in a panel; in a scroll box the box scrolls,
  not the form; nothing when a handler set Key := 0, nothing on a form
  without bars). The arrows count with any modifier, except Ctrl in a
  single-line edit; the page keys only bare (both measured on qt5).
  The position goes through the LCL (LM_VSCROLL/LM_HSCROLL), as a click on
  the bar does. True: the key is used up. }
function Gtk4KeyScrollsParent(Src: TGtk4Widget; keyval: guint; keycode: guint;
  state: TGdkModifierType): Boolean;
var
  VK: Word;
  C: TWinControl;
  SW: TScrollingWinControl;
  Bar: TControlScrollBar;
  Msg: TLMScroll;
  NW, NB: PGtkWidget;
begin
  Result := False;
  if not Gtk4IsLiveWidgetPointer(Src) then exit;
  if not (Src.LCLObject is TWinControl) then exit;
  { a scroll box that has the focus itself: nothing, not the parent of the
    box either (measured on qt5) }
  if Src.LCLObject is TScrollingWinControl then exit;
  { spin, slider, combo: on qt5 none of these keys left them (measured) }
  if (Src.WidgetType * [wtSpinEdit, wtTrackBar, wtComboBox] <> [])
  or (Src is TGtk4ComboBox) or (Src is TGtk4DropDown) then exit;
  if gdk_keyval_to_unicode(keyval) <> 0 then exit;
  VK := GdkKeyEventToLCLKey(keyval, keycode);
  case VK of
    VK_UP, VK_DOWN, VK_LEFT, VK_RIGHT:
      if (GDK_CONTROL_MASK in state) and (wtEntry in Src.WidgetType) then exit;
    VK_PRIOR, VK_NEXT:
      if state * [GDK_CONTROL_MASK, GDK_SHIFT_MASK, GDK_MOD1_MASK] <> [] then exit;
  else
    exit;
  end;
  if state * [GDK_SUPER_MASK, GDK_HYPER_MASK, GDK_META_MASK] <> [] then exit;
  SW := nil;
  C := Src.LCLObject.Parent;
  while C <> nil do
  begin
    if C is TScrollingWinControl then
    begin
      SW := TScrollingWinControl(C);
      break;
    end;
    { a parent in between that scrolls natively and shows a bar (a custom
      control with scroll bars): the key is its GtkScrolledWindow's, as
      before }
    if C.HandleAllocated and Gtk4IsLiveWidgetPointer(Pointer(C.Handle)) then
    begin
      NW := TGtk4Widget(C.Handle).Widget;
      if (NW <> nil) and Gtk4IsScrolledWindow(PGObject(NW)) then
      begin
        NB := PGtkScrolledWindow(NW)^.get_vscrollbar;
        if (NB <> nil) and NB^.get_visible and NB^.get_child_visible then exit;
        NB := PGtkScrolledWindow(NW)^.get_hscrollbar;
        if (NB <> nil) and NB^.get_visible and NB^.get_child_visible then exit;
      end;
    end;
    C := C.Parent;
  end;
  if (SW = nil) or (csDesigning in SW.ComponentState) or not SW.HandleAllocated then exit;
  if (VK = VK_LEFT) or (VK = VK_RIGHT) then
    Bar := SW.HorzScrollBar
  else
    Bar := SW.VertScrollBar;
  if (Bar = nil) or not Bar.IsScrollBarVisible then exit;
  if not Gtk4IsLiveWidgetPointer(Pointer(SW.Handle))
  or not TGtk4Widget(SW.Handle).CanSendLCLMessage then exit;
  FillChar(Msg{%H-}, SizeOf(Msg), 0);
  if Bar = SW.HorzScrollBar then
    Msg.Msg := LM_HSCROLL
  else
    Msg.Msg := LM_VSCROLL;
  case VK of
    VK_UP, VK_LEFT:    Msg.ScrollCode := SB_LINEUP;
    VK_DOWN, VK_RIGHT: Msg.ScrollCode := SB_LINEDOWN;
    VK_PRIOR:          Msg.ScrollCode := SB_PAGEUP;
    VK_NEXT:           Msg.ScrollCode := SB_PAGEDOWN;
  end;
  Result := True;
  TGtk4Widget(SW.Handle).DeliverMessage(Msg);
end;

{ the same for the copy of a key at a parent's controller: not a key the LCL
  used, and once for an event (an input method may queue the same event
  again) }
function Gtk4KeyCopyScrollsParent(keyval: guint; keycode: guint; state: TGdkModifierType): Boolean;
begin
  Result := False;
  if Gtk4KeyDelivered.Handled then exit;
  if Gtk4KeyDelivered.Scrolled then exit(True);
  Gtk4KeyDelivered.Scrolled := True;   { before the handlers run }
  Result := Gtk4KeyScrollsParent(TGtk4Widget(Gtk4KeyDelivered.Target), keyval, keycode, state);
  if not Result then
    Gtk4KeyDelivered.Scrolled := False;  { nothing was delivered }
end;

{ Build the synthetic TGdkEvent the LCL key path (TGtk4Widget.GtkEventKey)
  consumes, from the GtkEventControllerKey signal arguments. AWithText fills
  key.string_ with the UTF-8 character of the keyval (press path); the release
  and design-mode paths pass False and get an empty string. AUTF8Buf must
  outlive the event (it is referenced by key.string_). }
procedure Gtk4BuildKeyEvent(keyval: guint; keycode: guint; state: TGdkModifierType;
  APress, AWithText: Boolean; out AEvent: TGdkEvent; var AUTF8Buf: array of char);
var
  UChar: guint32;
  Len: Integer;
begin
  FillChar(AEvent{%H-}, SizeOf(AEvent), 0);
  if APress then
    AEvent.type_ := GDK_KEY_PRESS
  else
    AEvent.type_ := GDK_KEY_RELEASE;
  AEvent.key.keyval := keyval;
  AEvent.key.hardware_keycode := keycode;
  AEvent.key.state := state;
  AEvent.key.send_event := 0;
  AEvent.key.string_ := '';
  if not AWithText then
    exit;

  { Convert keyval to string via gdk_keyval_to_unicode }
  UChar := gdk_keyval_to_unicode(keyval);
  { gdk_keyval_to_unicode maps Return to #13 but KP_Enter and ISO_Enter to 0
    (gdk/gdkkeyuni.c has no table entry for them). The LCL treats all three
    as VK_RETURN and qt5/gtk2 deliver OnKeyPress(#13) for the keypad Enter
    too, so give them the same character. }
  if (UChar = 0) and ((keyval = GDK_KEY_KP_Enter) or (keyval = GDK_KEY_ISO_Enter)) then
    UChar := 13;
  { Ctrl: the character of a key message is the control character, as the X
    server (gtk2) and Qt give it - Ctrl+A is #1, not 'a' (measured:
    OnKeyPress got #97 where qt5 and gtk2 give #1). @ and Space give #0, which
    is no character at all. With Alt too (N-293): the letter went to the LCL
    as a system character, and Alt+Ctrl+letter clicked the button or the
    check box with that accelerator (TCustomForm.DialogChar; measured: qt5
    and gtk2 do not, gtk2 gives the control character). }
  if GDK_CONTROL_MASK in state then
  begin
    if (UChar >= $40) and (UChar <= $5F) then
      UChar := UChar - $40
    else if (UChar >= $61) and (UChar <= $7A) then
      UChar := UChar - $60
    else if UChar = $20 then
      UChar := 0;
  end;
  if (UChar > 0) and (UChar < $110000) then
  begin
    FillChar(AUTF8Buf[0], Length(AUTF8Buf), 0);
    if UChar < $80 then
    begin
      AUTF8Buf[0] := Char(UChar);
      Len := 1;
    end else
    if UChar < $800 then
    begin
      AUTF8Buf[0] := Char($C0 or (UChar shr 6));
      AUTF8Buf[1] := Char($80 or (UChar and $3F));
      Len := 2;
    end else
    if UChar < $10000 then
    begin
      AUTF8Buf[0] := Char($E0 or (UChar shr 12));
      AUTF8Buf[1] := Char($80 or ((UChar shr 6) and $3F));
      AUTF8Buf[2] := Char($80 or (UChar and $3F));
      Len := 3;
    end else
    begin
      AUTF8Buf[0] := Char($F0 or (UChar shr 18));
      AUTF8Buf[1] := Char($80 or ((UChar shr 12) and $3F));
      AUTF8Buf[2] := Char($80 or ((UChar shr 6) and $3F));
      AUTF8Buf[3] := Char($80 or (UChar and $3F));
      Len := 4;
    end;
    if Len > 0 then ;
    AEvent.key.string_ := @AUTF8Buf[0];
  end;
end;

{ the keys GtkEventKey turns into LM_CONTEXTMENU: Menu, Shift+F10 without Alt }
function Gtk4IsContextMenuKey(keyval: guint; keycode: guint; state: TGdkModifierType): Boolean;
var
  VK: Word;
begin
  VK := GdkKeyEventToLCLKey(keyval, keycode);
  Result := (VK = VK_APPS)
    or ((VK = VK_F10) and (GDK_SHIFT_MASK in state) and not (GDK_MOD1_MASK in state));
end;

{ Ctrl+Tab and Ctrl+Shift+Tab a control got and left alone: GtkWindow binds
  them to move-focus, like Tab. The LCL moves the focus for Tab itself and
  has no use for Ctrl+Tab but its own (the pages of a tab control, taken
  before this); QWidget does not move either (measured, 15 controls on the
  form and in a panel: qt5 stays everywhere, here and on gtk2 the focus went
  to the next control from 10 of them). }
function Gtk4KeyIsCtrlTab(keyval: guint; state: TGdkModifierType): Boolean;
begin
  Result := ((keyval = GDK_KEY_Tab) or (keyval = GDK_KEY_KP_Tab)
      or (keyval = GDK_KEY_ISO_Left_Tab))
    and (GDK_CONTROL_MASK in state) and not (GDK_MOD1_MASK in state);
end;

function Gtk4KeyPressedCB(controller: PGtkEventController; keyval: guint;
  keycode: guint; state: TGdkModifierType; Data: gpointer): gboolean; cdecl;
var
  Event: TGdkEvent;
  AWidget: PGtkWidget;
  UTF8Buf: array[0..6] of char;
  UChar: guint32;
  NoIM: Boolean;
  Handled: Boolean;
  Ev: PGdkEvent;
begin
  Result := False;
  if Data = nil then exit;
  if not TGtk4Widget(Data).CanSendLCLMessage then exit;
  Ev := gtk4_event_controller_get_current_event(controller);
  { When a CHILD control has focus, its own key controller already delivered the
    key (KeyPreview included) and the event only bubbled up to the form's
    controller because the child did not consume it — delivering again would
    fire Form.OnKeyDown twice. Skip that bubbled-up copy. }
  if Gtk4FormKeyBelongsToChild(TGtk4Widget(Data)) then
  begin
    { The context-menu key (Menu, Shift+F10) that no control between the
      focused one and the form handled: every parent's controller on the way up
      offered it its LM_CONTEXTMENU, the form was left out by the rule above
      (measured: OnContextPopup/PopupMenu of the form never came from the
      keyboard; gtk2 and qt5 offer it to the form). Once - from the controller
      of the form's container, not from the window's one as well. }
    if (gtk_event_controller_get_widget(controller) = TGtk4Widget(Data).GetContainerWidget)
       and not (csDesigning in TGtk4Widget(Data).LCLObject.ComponentState)
       and Gtk4IsContextMenuKey(keyval, keycode, state) then
      Result := TGtk4Widget(Data).DeliverKeyContextMenu
    { Ctrl+Tab: before the scrolled window of the form, which binds it to
      move-focus-out (Gtk4KeyIsCtrlTab) }
    else if (gtk_event_controller_get_widget(controller) = TGtk4Widget(Data).GetContainerWidget)
       and not (csDesigning in TGtk4Widget(Data).LCLObject.ComponentState)
       and Gtk4KeyIsCtrlTab(keyval, state) then
      Result := True
    { An arrow press a child control got and left alone: the form answers GTK
      what a panel between the two answers (Gtk4KeyParentKeepsArrow), so a
      control placed on the form itself behaves like one in a panel (measured:
      Ctrl+Down in an edit on the form moved the focus to the next control by
      the move-focus binding of GtkWindow, in a panel it stayed, as in qt5).
      From the controller on the window - it runs before the bindings of the
      window class (a controller added later comes first) and after everything
      between the control and the window, so the scrolled window of a form
      with scroll bars still gets its Ctrl+arrow. }
    else if (gtk_event_controller_get_widget(controller) <> TGtk4Widget(Data).GetContainerWidget)
       and not (csDesigning in TGtk4Widget(Data).LCLObject.ComponentState)
       and Gtk4KeyDeliveredToOther(Ev, Data, gtk_event_controller_get_widget(controller)) then
    begin
      { no handler has run when this answers False: Data is as it was }
      Result := Gtk4KeyCopyScrollsParent(keyval, keycode, state);
      if not Result then
        Result := Gtk4KeyParentKeepsArrow(TGtk4Widget(Data), keyval, keycode);
      if not Result then
        Result := Gtk4KeyIsCtrlTab(keyval, state);
    end;
    exit;
  end;
  { Entry: the delegate CAPTURE controller may already have delivered this very
    event (same GdkEvent object) - skip the bubbled duplicate. }
  if (TGtk4Widget(Data) is TGtk4Entry) and
     TGtk4Entry(Data).WasDeliveredAtCapture(Ev) then
  begin
    Gtk4KeyNoteDelivered(Ev, Data);
    exit;
  end;
  { composing, and the input method does not want the key: after its commit }
  if (TGtk4Widget(Data).FIMContext <> nil) and TGtk4Widget(Data).FIMPreeditActive
     and TGtk4Widget(Data).ComposeKeyHold(Ev, keyval) then
    exit(True);
  { the same for a press the widget's own CAPTURE controller delivered }
  if (TGtk4Widget(Data).FCapturedKeyEv <> nil) and
     (TGtk4Widget(Data).FCapturedKeyEv = Ev) then
  begin
    Gtk4KeyNoteDelivered(Ev, Data);
    Gtk4KeyNoteHandled(Ev, TGtk4Widget(Data).FCapturedKeyHandled);
    { KeyDownBeforeIM: the key-down part was delivered there; the press is here
      because the input method did not take it, so its character is still to
      be delivered - from the key, as for every press that arrives here }
    if TGtk4Widget(Data).KeyDownBeforeIM then
    begin
      Gtk4BuildKeyEvent(keyval, keycode, state, True, True, Event, UTF8Buf);
      Result := TGtk4Widget(Data).GtkEventKey(gtk_event_controller_get_widget(controller),
        @Event, True, [kpChar]);
    end;
    exit;
  end;
  { the copy of a press a child control got (see Gtk4KeyNoteDelivered): not
    this control's key. The context-menu key is still offered up the parent
    chain, as before and as gtk2 and qt5 do (measured: OnContextPopup of the
    control, its panel, the scroll box around it, the form). The designer
    keeps what it had. }
  if not (csDesigning in TGtk4Widget(Data).LCLObject.ComponentState) then
  begin
    if Gtk4KeyDeliveredToOther(Ev, Data, gtk_event_controller_get_widget(controller)) then
    begin
      if Gtk4IsContextMenuKey(keyval, keycode, state) then
        Result := TGtk4Widget(Data).DeliverKeyContextMenu
      else
      begin
        Result := Gtk4KeyCopyScrollsParent(keyval, keycode, state);
        if not Result then
          Result := Gtk4KeyParentKeepsArrow(TGtk4Widget(Data), keyval, keycode);
        { before a scrolled window or a notebook further up, which bind it
          to move-focus-out }
        if not Result then
          Result := Gtk4KeyIsCtrlTab(keyval, state);
      end;
      exit;
    end;
    Gtk4KeyNoteDelivered(Ev, Data);
  end;
  Gtk4BuildKeyEvent(keyval, keycode, state, True, True, Event, UTF8Buf);

  AWidget := gtk_event_controller_get_widget(controller);
  { read before the handlers run: one of them may free the control }
  NoIM := not TGtk4Widget(Data).KeyControllerUsesIM;
  Handled := False;
  Result := TGtk4Widget(Data).GtkEventKey(AWidget, @Event, True, [kpKeyDown, kpChar], @Handled);
  Gtk4KeyNoteHandled(Ev, Handled);
  { A key the LCL used up or cleared stays from the text view of a memo:
    GtkEventKey answers False for a memo there (measured: Down, Return and
    Delete cleared in OnKeyDown still acted, qt5 and gtk2 do nothing). Not
    while an input method composes: the key ends the composition. }
  if Gtk4IsLiveWidgetPointer(Data) and (TGtk4Widget(Data) is TGtk4Memo)
     and (TGtk4Memo(Data).FPreeditText = '')
     { ... or a handler hid the memo (measured: OnKeyDown of Return turned the
       page, and the line break went into the memo of the page left) }
     and (Handled or not gtk_widget_get_mapped(TGtk4Memo(Data).Widget)) then
    exit(True);
  if (not Handled) and Gtk4IsLiveWidgetPointer(Data) and TGtk4Widget(Data).CanSendLCLMessage
     and (TGtk4Widget(Data).KeyLeftByLCL(GdkKeyEventToLCLKey(keyval, keycode), state)
       { not a character that OnUTF8KeyPress / OnKeyPress took away (Result) }
       or ((not Result) and TGtk4Widget(Data).TypeAheadKey(keyval, state))) then
    exit(True);
  { A control without an input method context (KeyControllerUsesIM: the button
    types): a key the LCL left alone goes on to the parents, and the input
    method context of the first parent takes what such a context takes - the
    panel or the form got an OnUTF8KeyPress of its own for a character typed on
    the button (measured), and a dead key or the compose key would start a
    sequence there. With the context on the button those keys ended here, so
    they end here still: character keys without Ctrl/Alt (the rule of
    GtkIMContextSimple), dead keys, Multi_key. The bare Space is left to GTK -
    it is the button's own activation key; Shift+Space is not bound there and
    would be committed to the parent (measured). }
  if (not Result) and NoIM and (state * [GDK_CONTROL_MASK, GDK_MOD1_MASK] = []) then
  begin
    if (keyval = GDK_KEY_space) or (keyval = GDK_KEY_KP_Space) then
      Result := GDK_SHIFT_MASK in state
    else if ((keyval >= GDK_KEY_dead_grave) and (keyval <= GDK_KEY_dead_currency)) or
            ((keyval >= $FE80) and (keyval <= $FE93)) or { dead_a .. dead_longsolidusoverlay }
            (keyval = GDK_KEY_Multi_key) then
      Result := True
    else
    begin
      UChar := gdk_keyval_to_unicode(keyval);
      Result := (UChar >= 32) and (UChar <> 127);
    end;
  end;
  { Ctrl+Tab the LCL left alone: not for the widget's own binding either - a
    custom control is a scrolled window, which moves the focus out by it,
    and so does GtkTextView (measured: grid, tree view and memo went to the
    next control; qt5 stays) }
  if (not Result) and Gtk4KeyIsCtrlTab(keyval, state)
  and Gtk4IsLiveWidgetPointer(Data)
  and (TGtk4Widget(Data).LCLObject <> nil)
  and not (csDesigning in TGtk4Widget(Data).LCLObject.ComponentState) then
    Result := True;
end;

function Gtk4KeyReleasedCB(controller: PGtkEventController; keyval: guint;
  keycode: guint; state: TGdkModifierType; Data: gpointer): gboolean; cdecl;
var
  Event: TGdkEvent;
  AWidget: PGtkWidget;
  UTF8Buf: array[0..6] of char;
  Ev: PGdkEvent;
begin
  Result := False;
  if Data = nil then exit;
  if not TGtk4Widget(Data).CanSendLCLMessage then exit;
  if TGtk4Widget(Data).ComposeKeyUpHold(gtk4_event_controller_get_current_event(controller)) then exit;
  { See Gtk4KeyPressedCB: skip the bubbled-up copy when a child control owns the
    key, so Form.OnKeyUp does not fire twice. }
  if Gtk4FormKeyBelongsToChild(TGtk4Widget(Data)) then exit;
  Ev := gtk4_event_controller_get_current_event(controller);
  if (TGtk4Widget(Data) is TGtk4Entry) and
     TGtk4Entry(Data).WasDeliveredAtCapture(Ev) then
  begin
    Gtk4KeyNoteDelivered(Ev, Data);
    exit;
  end;
  { the copy of a release a child control got: see Gtk4KeyPressedCB }
  if not (csDesigning in TGtk4Widget(Data).LCLObject.ComponentState) then
  begin
    if Gtk4KeyDeliveredToOther(Ev, Data, gtk_event_controller_get_widget(controller)) then exit;
    Gtk4KeyNoteDelivered(Ev, Data);
  end;

  Gtk4BuildKeyEvent(keyval, keycode, state, False, False, Event, UTF8Buf);

  AWidget := gtk_event_controller_get_widget(controller);
  Result := TGtk4Widget(Data).GtkEventKey(AWidget, @Event, False);
end;

{ CAPTURE-phase delivery of the keys a focus child of the widget would take
  before the LCL key controller (BUBBLE) sees them - the row of a list takes
  Space for its selection (measured: OnKeyDown/OnKeyPress never came). Such a
  key (WantsKeyAtCapture) is given to the LCL here, first; it is kept from the
  child only when the LCL used it up. The bubbled copy of the same event is
  skipped in Gtk4KeyPressedCB.
  GTK keeps the keyval of a press answered with TRUE in the controller's
  pressed_keys and ends the release of that keyval at this controller, after
  'key-released': the KeyUp of such a key is delivered from here, by a mirror
  of that set (the same rule as the entry's delegate controller). }
function Gtk4ResolveFocusOwner(AFocus: PGtkWidget; out ATransient: Boolean): TGtk4Widget; forward;

{ CAPTURE runs from the window down to the focus widget, so the capture
  controller of every parent on that way sees the key of a child control first
  (measured: a scroll box got the OnKeyDown of a letter typed in the grid inside
  it, before the grid). The key is the business of the control that owns the
  focus widget only. Unknown focus: as if it were ours. }
function Gtk4KeyCaptureIsOwner(W: TGtk4Widget; AWidget: PGtkWidget): Boolean;
var
  TL, F: PGtkWidget;
  Transient: Boolean;
begin
  Result := True;
  if (AWidget = nil) or not Gtk4IsWidget(PGObject(AWidget)) then exit;
  TL := AWidget^.get_ancestor(gtk_window_get_type);
  if TL = nil then exit;
  F := gtk_window_get_focus(PGtkWindow(TL));
  if F = nil then exit;
  Result := Gtk4ResolveFocusOwner(F, Transient) = W;
end;

function Gtk4KeyCapturePressedCB(controller: PGtkEventController; keyval: guint;
  keycode: guint; state: TGdkModifierType; Data: gpointer): gboolean; cdecl;
var
  W: TGtk4Widget;
  Ev: PGdkEvent;
  Event: TGdkEvent;
  UTF8Buf: array[0..6] of char;
  Consumed, Handled: Boolean;
  VK: Word;
  i: Integer;
begin
  Result := False;
  if not Gtk4IsLiveWidgetPointer(Data) then exit;
  W := TGtk4Widget(Data);
  if not W.CanSendLCLMessage then exit;
  if csDesigning in W.LCLObject.ComponentState then exit;
  Ev := gtk4_event_controller_get_current_event(controller);
  if Ev = nil then exit;
  { the same event object again (an input method of a parent queued it anew):
    answer as before }
  if Ev = W.FCapturedKeyEv then
  begin
    { H5: a character the input method does not want while it composes; it
      would insert it itself, ahead of its commit }
    if (not W.FCapturedKeyConsumed) and W.KeyDownBeforeIM and W.FIMPreeditActive
       and W.ComposeKeyHold(Ev, keyval) then
      exit(True);
    exit(W.FCapturedKeyConsumed);
  end;
  W.FComposeKeyPassed := W.ComposeKeyHeldBefore(Ev);
  if not W.WantsKeyAtCapture(keyval, state) then exit;
  if not Gtk4KeyCaptureIsOwner(W, gtk_event_controller_get_widget(controller)) then exit;
  if W.FCapturedKeyEv <> nil then
    gdk4_event_unref(W.FCapturedKeyEv);
  W.FCapturedKeyEv := gdk4_event_ref(Ev);
  W.FCapturedKeyConsumed := False;
  W.FCapturedKeyHandled := False;
  UTF8Buf[0] := #0;
  Gtk4BuildKeyEvent(keyval, keycode, state, True, True, Event, UTF8Buf);
  W.FCapturedKeyText := StrPas(@UTF8Buf[0]);
  { its key-down was delivered before it was held; another key came since }
  if W.FComposeKeyPassed and W.KeyDownBeforeIM then exit;
  Handled := False;
  if W.KeyDownBeforeIM then
    Consumed := W.GtkEventKey(gtk_event_controller_get_widget(controller), @Event, True, [kpKeyDown], @Handled)
  else
    Consumed := W.GtkEventKey(gtk_event_controller_get_widget(controller), @Event, True, [kpKeyDown, kpChar], @Handled);
  { An arrow key the LCL left alone is the focus widget's own (the caret in the
    entry of a combo). GtkEventKey keeps such a key from GTK - its rule for the
    BUBBLE controller of a control, where an arrow nobody used would go on to
    the window's move-focus; here the widget has not seen the key yet
    (measured: Left and Right no longer moved the caret). }
  if Consumed and not Handled then
  begin
    VK := GdkKeyEventToLCLKey(keyval, keycode);
    if ((VK = VK_UP) or (VK = VK_DOWN) or (VK = VK_LEFT) or (VK = VK_RIGHT))
       and (gdk_keyval_to_unicode(keyval) = 0) then
      Consumed := False;
  end;
  { N-222: Space of a list whose row was selected by code; H7: the keys of a
    list view }
  if (not Consumed) and (not Handled) and Gtk4IsLiveWidgetPointer(Data)
     and ((TGtk4Widget(Data) is TGtk4ListBox) or (TGtk4Widget(Data) is TGtk4ListView))
     and TGtk4Widget(Data).CanSendLCLMessage
     and TGtk4Widget(Data).KeyLeftByLCL(GdkKeyEventToLCLKey(keyval, keycode), state) then
    Consumed := True;
  Result := Consumed;
  if not Gtk4IsLiveWidgetPointer(Data) then exit;  { a handler freed the control }
  W.FCapturedKeyConsumed := Consumed;
  W.FCapturedKeyHandled := Handled;
  if Consumed then
  begin
    for i := 0 to High(W.FCapturePressed) do
      if W.FCapturePressed[i] = keyval then exit;
    SetLength(W.FCapturePressed, Length(W.FCapturePressed) + 1);
    W.FCapturePressed[High(W.FCapturePressed)] := keyval;
  end;
end;

procedure Gtk4KeyCaptureReleasedCB(controller: PGtkEventController; keyval: guint;
  keycode: guint; state: TGdkModifierType; Data: gpointer); cdecl;
var
  W: TGtk4Widget;
  Event: TGdkEvent;
  UTF8Buf: array[0..6] of char;
  i, j: Integer;
begin
  if not Gtk4IsLiveWidgetPointer(Data) then exit;
  W := TGtk4Widget(Data);
  if W.ComposeKeyUpHold(gtk4_event_controller_get_current_event(controller)) then exit;
  j := -1;
  for i := 0 to High(W.FCapturePressed) do
    if W.FCapturePressed[i] = keyval then
    begin
      j := i;
      break;
    end;
  if j < 0 then exit;                       { the release goes on to BUBBLE }
  for i := j to High(W.FCapturePressed) - 1 do
    W.FCapturePressed[i] := W.FCapturePressed[i + 1];
  SetLength(W.FCapturePressed, Length(W.FCapturePressed) - 1);
  if not W.CanSendLCLMessage then exit;
  UTF8Buf[0] := #0;
  Gtk4BuildKeyEvent(keyval, keycode, state, False, False, Event, UTF8Buf);
  W.GtkEventKey(gtk_event_controller_get_widget(controller), @Event, False);
end;

{ The keys of an open combo list. The list is in a popover, a native of its
  own, and a key controller sees the keys of its own native only: with the
  list open neither the combo nor the form got any key (measured: no
  OnKeyDown/OnKeyUp/OnKeyPress, no KeyPreview, for either kind of combo; qt5
  delivers them all to the combo). A CAPTURE controller on the popover gives
  them to the LCL as the keys of the combo - before the list, which is kept
  from a key the LCL used up or that made it close the list (Tab:
  TCustomComboBox.KeyDown).
  Return and Escape are the list's own first, as in qt5 (measured order: the
  list closes, the pick is reported, then the key-down comes): the LCL closes
  the list on either before anything else, which would cancel the pick of
  Return. Their press is delivered when GTK is done with the event - by a
  source that runs before the next event, so before the release.
  Their release is not delivered once the list is closed (FPopKeyDropUp): it
  is what makes the LCL click the default or the cancel button of the form
  (TApplication.ControlKeyUp), which the key that ended the list must not do.
  qt5 drops it for the same reason (TQtComboBox.EventFilter, issue #31574);
  as there, the next key press ends that.
  The characters come from the key: nothing in the popover takes text. }
procedure Gtk4PopupKeyDeliverHeld(W: TGtk4Widget);
var
  Event: TGdkEvent;
  UTF8Buf: array[0..6] of char;
begin
  if not W.CanSendLCLMessage then exit;
  UTF8Buf[0] := #0;
  Gtk4BuildKeyEvent(W.FPopKeyVal, W.FPopKeyCode, W.FPopKeyState, True, True, Event, UTF8Buf);
  W.FPopKeyHeld := True;
  W.GtkEventKey(W.Widget, @Event, True, [kpKeyDown, kpChar]);
end;

function Gtk4PopupKeyIdleCB(AData: gpointer): gboolean; cdecl;
begin
  Result := False;
  if not Gtk4IsLiveWidgetPointer(AData) then exit;
  TGtk4Widget(AData).FPopKeyIdle := 0;
  Gtk4PopupKeyDeliverHeld(TGtk4Widget(AData));
end;

procedure TGtk4Widget.PopupKeyFlush;
begin
  if FPopKeyIdle = 0 then exit;
  g_source_remove(FPopKeyIdle);
  FPopKeyIdle := 0;
  Gtk4PopupKeyDeliverHeld(Self);
end;

function Gtk4PopupKeyPressedCB(controller: PGtkEventController; keyval: guint;
  keycode: guint; state: TGdkModifierType; Data: gpointer): gboolean; cdecl;
var
  W: TGtk4Widget;
  Event: TGdkEvent;
  UTF8Buf: array[0..6] of char;
  Handled, Eaten: Boolean;
  Pop: PGtkWidget;
begin
  Result := False;
  if not Gtk4IsLiveWidgetPointer(Data) then exit;
  W := TGtk4Widget(Data);
  if not W.CanSendLCLMessage then exit;
  if csDesigning in W.LCLObject.ComponentState then exit;
  W.PopupKeyFlush;                          { one still held: in the order typed }
  if not Gtk4IsLiveWidgetPointer(Data) then exit(True);
  if not W.CanSendLCLMessage then exit;
  if (keyval = GDK_KEY_Return) or (keyval = GDK_KEY_KP_Enter)
  or (keyval = GDK_KEY_ISO_Enter) or (keyval = GDK_KEY_Escape) then
  begin
    W.FPopKeyVal := keyval;
    W.FPopKeyCode := keycode;
    W.FPopKeyState := state;
    W.FPopKeyIdle := g_idle_add_full(G_PRIORITY_HIGH, @Gtk4PopupKeyIdleCB, W, nil);
    exit;
  end;
  Pop := gtk_event_controller_get_widget(controller);
  UTF8Buf[0] := #0;
  Gtk4BuildKeyEvent(keyval, keycode, state, True, True, Event, UTF8Buf);
  Handled := False;
  Eaten := W.GtkEventKey(W.Widget, @Event, True, [kpKeyDown, kpChar], @Handled);
  { what GtkEventKey answers is its rule for the controller of the control
    itself; here: the list gets what the LCL left alone }
  Result := Handled or not Gtk4IsLiveWidgetPointer(Data)
    or (Pop = nil) or not Gtk4IsWidget(Pop) or not Pop^.get_visible;
  { N-290: a character goes to the item that begins with it; the list itself
    has no use for one. Not a character that OnUTF8KeyPress / OnKeyPress took
    away (Eaten; measured on qt5). }
  if (not Result) and (not Eaten) and W.CanSendLCLMessage
     and W.TypeAheadKey(keyval, state) then
    Exit(True);
  { N-287: F4 closes the list }
  if (not Result) and W.CanSendLCLMessage
     and (GdkKeyEventToLCLKey(keyval, keycode) = VK_F4) and W.KeyLeftByLCL(VK_F4, state) then
    Result := True;
end;

procedure Gtk4PopupKeyReleasedCB(controller: PGtkEventController; keyval: guint;
  keycode: guint; state: TGdkModifierType; Data: gpointer); cdecl;
var
  W: TGtk4Widget;
  Pop: PGtkWidget;
  Event: TGdkEvent;
  UTF8Buf: array[0..6] of char;
begin
  if not Gtk4IsLiveWidgetPointer(Data) then exit;
  W := TGtk4Widget(Data);
  if not W.CanSendLCLMessage then exit;
  if csDesigning in W.LCLObject.ComponentState then exit;
  W.PopupKeyFlush;
  if not Gtk4IsLiveWidgetPointer(Data) then exit;
  if not W.CanSendLCLMessage then exit;
  Pop := gtk_event_controller_get_widget(controller);
  if (Pop <> nil) and Pop^.get_visible then
    W.FPopKeyDropUp := 0;                   { the list is still open }
  UTF8Buf[0] := #0;
  Gtk4BuildKeyEvent(keyval, keycode, state, False, False, Event, UTF8Buf);
  W.GtkEventKey(W.Widget, @Event, False);
end;

{ The controller belongs to the popover (GTK frees it with the widget); the
  callbacks check Data. }
procedure TGtk4Widget.PopupKeyAttach(APopover: PGtkWidget);
var
  Ctl: PGtkEventController;
begin
  if (APopover = nil) or not Gtk4IsWidget(APopover) then exit;
  Ctl := gtk4_event_controller_key_new;
  gtk_event_controller_set_propagation_phase(Ctl, GTK_PHASE_CAPTURE);
  g_signal_connect_data(Ctl, 'key-pressed',
    TGCallback(@Gtk4PopupKeyPressedCB), Self, nil, G_CONNECT_DEFAULT);
  g_signal_connect_data(Ctl, 'key-released',
    TGCallback(@Gtk4PopupKeyReleasedCB), Self, nil, G_CONNECT_DEFAULT);
  gtk4_widget_add_controller(APopover, Ctl);
end;

{ GTK4: Design-mode key interception (CAPTURE phase).
  Native input widgets (GtkEntry→GtkText, GtkTextView) consume editing keys
  (Delete, Backspace, arrows, characters) internally during the TARGET phase,
  before the LCL key controller (BUBBLE phase) ever sees them. In the form
  designer this is wrong: pressing Delete on a selected TEdit must delete the
  component, not edit its text. This capture-phase controller fires FIRST; when
  csDesigning is set it routes the key to the designer via GtkEventKey (which
  delivers LM_KEYDOWN → TControl.WndProc → Designer.IsDesignMsg) and consumes
  it so the native widget performs no editing. At runtime it is a no-op
  (returns False), leaving normal key handling untouched. }
function Gtk4DesignKeyPressedCB(controller: PGtkEventController; keyval: guint;
  keycode: guint; state: TGdkModifierType; Data: gpointer): gboolean; cdecl;
var
  Event: TGdkEvent;
  AWidget: PGtkWidget;
  ACtl: TGtk4Widget;
  UTF8Buf: array[0..6] of char;
begin
  Result := False;
  if Data = nil then exit;
  ACtl := TGtk4Widget(Data);
  if not ACtl.CanSendLCLMessage then exit;
  if not Assigned(ACtl.LCLObject)
     or not (csDesigning in ACtl.LCLObject.ComponentState) then
    exit;

  Gtk4BuildKeyEvent(keyval, keycode, state, True, False, Event, UTF8Buf);

  AWidget := gtk_event_controller_get_widget(controller);
  { Deliver to the designer; consume unconditionally so the native widget
    (entry/text) does not edit its content in design mode. }
  Gtk4FlushDesignInputBeforeCommandKey(keyval, keycode, state);
  ACtl.GtkEventKey(AWidget, @Event, True);
  Result := True;
end;

procedure Gtk4MotionCB(controller: PGtkEventController; x: double;
  y: double; Data: gpointer); cdecl;
var
  Event: TGdkEvent;
  AWidget: PGtkWidget;
  AState: TGdkModifierType;
begin
  if Data = nil then exit;
  if not TGtk4Widget(Data).CanSendLCLMessage then exit;

  FillChar(Event{%H-}, SizeOf(Event), 0);
  AState := gtk4_event_controller_get_current_event_state(controller);

  Event.type_ := GDK_MOTION_NOTIFY;
  Event.motion.x := x;
  Event.motion.y := y;
  Event.motion.x_root := x;
  Event.motion.y_root := y;
  Event.motion.state := AState;
  Event.motion.send_event := 0;

  AWidget := gtk_event_controller_get_widget(controller);
  TGtk4Widget(Data).GtkEventMouseMove(AWidget, @Event);
end;

procedure Gtk4EnterCB(controller: PGtkEventController; x: double;
  y: double; Data: gpointer); cdecl;
var
  Event: TGdkEvent;
  AWidget: PGtkWidget;
begin
  if Data = nil then exit;
  if not TGtk4Widget(Data).CanSendLCLMessage then exit;

  { Skip enter for windows unless on container widget }
  if wtWindow in TGtk4Widget(Data).WidgetType then
  begin
    AWidget := gtk_event_controller_get_widget(controller);
    if AWidget <> TGtk4Widget(Data).GetContainerWidget then
      exit;
  end;

  FillChar(Event{%H-}, SizeOf(Event), 0);
  Event.type_ := GDK_ENTER_NOTIFY;
  Event.crossing.x := x;
  Event.crossing.y := y;

  AWidget := gtk_event_controller_get_widget(controller);
  TGtk4Widget(Data).GtkEventMouseEnterLeave(AWidget, @Event);
end;

procedure Gtk4LeaveCB(controller: PGtkEventController; Data: gpointer); cdecl;
var
  Event: TGdkEvent;
  AWidget: PGtkWidget;
begin
  if Data = nil then exit;
  if not TGtk4Widget(Data).CanSendLCLMessage then exit;

  { Skip leave for windows unless on container widget }
  if wtWindow in TGtk4Widget(Data).WidgetType then
  begin
    AWidget := gtk_event_controller_get_widget(controller);
    if AWidget <> TGtk4Widget(Data).GetContainerWidget then
      exit;
  end;

  FillChar(Event{%H-}, SizeOf(Event), 0);
  Event.type_ := GDK_LEAVE_NOTIFY;

  AWidget := gtk_event_controller_get_widget(controller);
  TGtk4Widget(Data).GtkEventMouseEnterLeave(AWidget, @Event);
end;

var
  { Live-widget registry: a pointer-keyed set used to tell a valid TGtk4Widget
    handle from a freed one without dereferencing it (see IsValidHandle). A TMap
    (balanced tree, O(log n)) keeps HasId off the hot paths that a linear list
    scan slowed down — the same structure qt5 uses for SavedHandlesList. }
  Gtk4LiveWidgetObjects: TMap = nil;

procedure Gtk4RegisterLiveWidget(AWidget: TGtk4Widget);
begin
  if AWidget = nil then
    Exit;
  if Gtk4LiveWidgetObjects = nil then
    Gtk4LiveWidgetObjects := TMap.Create(TMapIdType(ituPtrSize), SizeOf(Pointer));
  if not Gtk4LiveWidgetObjects.HasId(AWidget) then
    Gtk4LiveWidgetObjects.Add(AWidget, AWidget);
end;

procedure Gtk4UnregisterLiveWidget(AWidget: TGtk4Widget);
begin
  if (AWidget = nil) or (Gtk4LiveWidgetObjects = nil) then
    Exit;
  if Gtk4LiveWidgetObjects.HasId(AWidget) then
    Gtk4LiveWidgetObjects.Delete(AWidget);
  { a new wrapper may get this address: it must not inherit the click history }
  if Gtk4LastMouse.WinHandle = TLCLHandle(AWidget) then
    Gtk4LastMouse.WinHandle := 0;
end;

function Gtk4IsLiveWidgetPointer(AData: gpointer): Boolean;
begin
  Result := (AData <> nil) and (Gtk4LiveWidgetObjects <> nil) and
    Gtk4LiveWidgetObjects.HasId(AData);
end;

{ the only place that changes Gtk4AppActive and tells the LCL }
procedure Gtk4SetAppActive(AActive: Boolean);
begin
  if (Gtk4AppActive = AActive) or (Application = nil) then exit;
  Gtk4AppActive := AActive;
  if AActive then
    Application.IntfAppActivate()
  else
    Application.IntfAppDeactivate();
end;

{ True while a window of this application is the active one. }
function Gtk4AnyToplevelActive: Boolean;
var
  AList, AItem: PGList;
begin
  Result := False;
  AList := gtk_window_list_toplevels;
  AItem := AList;
  while AItem <> nil do
  begin
    if (AItem^.data <> nil) and Gtk4IsGtkWindow(PGObject(AItem^.data))
    and gtk_window_is_active(PGtkWindow(AItem^.data)) then
    begin
      Result := True;
      Break;
    end;
    AItem := AItem^.next;
  end;
  g_list_free(AList);
end;

function Gtk4AppWindowTimerCB({%H-}Data: gpointer): gboolean; cdecl;
begin
  Result := G_SOURCE_REMOVE_;
  Gtk4AppWindowTimer := 0;
  if Gtk4AppActive and (Application <> nil) and not Gtk4AnyToplevelActive then
  begin
    Gtk4LastFocusIn := nil;
    Gtk4SetAppActive(False);
  end;
end;

{ A toplevel became active or inactive. The focus controllers above see the
  application lose the focus only when a widget had it; a window without a
  focused widget (a form with nothing focusable, a form that was given the
  focus itself) went unnoticed, and the application stayed "active" behind
  another program. The check is delayed like the form's own (the X11 grab
  of a popover makes is-active flap), and asks every toplevel: going from
  one window of the application to another is no deactivation. }
procedure Gtk4AppWindowActiveChanged(AActive: Boolean);
begin
  Gtk4StopTimer(Gtk4AppWindowTimer);
  if AActive then
    Gtk4SetAppActive(True)
  else if Gtk4AppActive then
    Gtk4AppWindowTimer := g_timeout_add(150, @Gtk4AppWindowTimerCB, nil);
end;

function Gtk4AppFocusTimerCB({%H-}Data: gpointer): gboolean; cdecl;
begin
  Result := G_SOURCE_REMOVE_;
  Gtk4FocusTimer := 0;
  if Gtk4LastFocusIn = nil then
    Gtk4SetAppActive(False);
end;

procedure Gtk4EnsureAppActive(AWidget: PGtkWidget);
begin
  if AWidget = nil then exit;
  Gtk4LastFocusIn := AWidget;
  Gtk4StopTimer(Gtk4FocusTimer);
  Gtk4SetAppActive(True);
end;

procedure Gtk4HandleAppFocusIn(AWidget: PGtkWidget);
begin
  { MenuBar/Popover focus churn is internal menu navigation and should not
    toggle global app active state. }
  if Gtk4IsMenuBar(PGObject(AWidget)) or Gtk4IsMenu(PGObject(AWidget)) then
    Exit;
  Gtk4EnsureAppActive(AWidget);
end;

procedure Gtk4HandleAppFocusOut(AWidget: PGtkWidget);
begin
  { Ignore menu widget focus transitions for app activation bookkeeping. }
  if Gtk4IsMenuBar(PGObject(AWidget)) or Gtk4IsMenu(PGObject(AWidget)) then
    Exit;
  if AWidget = Gtk4LastFocusIn then
  begin
    Gtk4LastFocusIn := nil;
    Gtk4StopTimer(Gtk4FocusTimer);
    Gtk4FocusTimer := g_timeout_add(50, @Gtk4AppFocusTimerCB, nil);
  end;
end;

{ LM_SETFOCUS/LM_KILLFOCUS delivery moved to the toplevel's
  notify::focus-widget handler (Gtk4WindowFocusWidgetCB below).
  GtkEventControllerFocus enter/leave use CONTAINMENT semantics: a
  container's controller fires 'enter' when focus lands on a NESTED LCL
  child, so forwarding them as LM_SETFOCUS made LCL believe the container
  itself got focus.  The resulting ActiveControl repair loop was measured
  as an unbounded SetFocus war (SynEdit1<->SrcEditNotebook, ~150 calls/s)
  that froze menus and keyboard.  The controllers stay attached for
  app-level activity tracking and per-widget IM state only. }
procedure Gtk4FocusEnterCB(controller: PGtkEventController; Data: gpointer); cdecl;
var
  AWidget: PGtkWidget;
begin
  if Data = nil then exit;
  if not TGtk4Widget(Data).CanSendLCLMessage then exit;
  AWidget := gtk_event_controller_get_widget(controller);
  Gtk4HandleAppFocusIn(AWidget);
end;

procedure Gtk4FocusLeaveCB(controller: PGtkEventController; Data: gpointer); cdecl;
var
  AWidget: PGtkWidget;
  ACtl: TGtk4Widget;
begin
  if Data = nil then exit;
  ACtl := TGtk4Widget(Data);
  if not ACtl.CanSendLCLMessage then exit;
  AWidget := gtk_event_controller_get_widget(controller);
  Gtk4HandleAppFocusOut(AWidget);
  { A live preedit is not reset here: the key controller tells the input
    method of the focus change next, and that commits what was composed, as
    in GtkText (H5; the reset threw the syllable away, measured: a click
    elsewhere while composing in a grid; qt5 keeps it). }
end;

{ Owner widget can meaningfully take focus right now. }
function Gtk4OwnerFocusable(ACtl: TGtk4Widget): Boolean;
begin
  Result := (ACtl <> nil) and Gtk4IsLiveWidgetPointer(ACtl) and
    ACtl.CanSendLCLMessage and (ACtl.Widget <> nil) and
    Gtk4IsWidget(PGObject(ACtl.Widget)) and
    ACtl.Widget^.get_mapped and ACtl.Widget^.is_sensitive;
end;


{ Resolve which LCL control owns the GTK focus widget AFocus: nearest
  'lclwidget'-tagged ancestor.  Focus inside a GtkPopover (menu dropdown,
  context menu) is TRANSIENT — win32 menus never move WM_SETFOCUS either —
  reported via ATransient so callers leave LCL focus untouched.  This also
  keeps menu interaction from generating any LM focus traffic, which used
  to feed the popover open/close storm. }
function Gtk4ResolveFocusOwner(AFocus: PGtkWidget; out ATransient: Boolean): TGtk4Widget;
var
  W: PGtkWidget;
begin
  Result := nil;
  ATransient := False;
  W := AFocus;
  while (W <> nil) and Gtk4IsWidget(PGObject(W)) do
  begin
    { Menu machinery is transient too: GtkPopoverMenuBar grabs focus onto
      its bar items during hover/keynav (set_active_item -> grab_focus).
      Mapping a bar item to the owning form made LCL restore ActiveControl,
      which fought the bar's focus grab in a ~30ms loop. }
    if g_type_check_instance_is_a(PGTypeInstance(W), gtk_popover_get_type) or
       (g_type_name_from_instance(PGTypeInstance(W)) = 'GtkPopoverMenuBar') then
    begin
      ATransient := True;
      exit;
    end;
    Result := TGtk4Widget(g_object_get_data(PGObject(W), 'lclwidget'));
    if Result <> nil then
      exit;
    W := W^.get_parent;
  end;
end;

procedure Gtk4DeliverFocusChange(ANewOwner: TGtk4Widget);
var
  Old: TGtk4Widget;
  Event: TGdkEvent;
  Intended: Boolean;
begin
  if ANewOwner = Gtk4CurrentFocusCtl then
    exit;
  { it is about this change, not about what the handlers do }
  Intended := Gtk4LCLFocusIntent;
  Gtk4LCLFocusIntent := False;
  try
    if (ANewOwner <> nil) and (ANewOwner.Widget <> nil) then
      Gtk4EnsureAppActive(ANewOwner.Widget);
  finally
    Gtk4LCLFocusIntent := Intended;
  end;
  { Hard stop for pathological LCL SetFocus cycles re-entering via the
    synchronous notify. }
  if Gtk4FocusDeliveryDepth > 3 then
    exit;
  Inc(Gtk4FocusDeliveryDepth);
  Gtk4LCLFocusIntent := False;
  try
    Old := Gtk4CurrentFocusCtl;
    { Update BEFORE delivering: a re-entrant notify for the same owner
      then no-ops instead of recursing. }
    Gtk4CurrentFocusCtl := ANewOwner;
    Gtk4FocusOwnerIntended := Intended;
    if (Old <> nil) and Gtk4IsLiveWidgetPointer(Old) and Old.CanSendLCLMessage then
    begin
      FillChar(Event{%H-}, SizeOf(Event), 0);
      Event.type_ := GDK_FOCUS_CHANGE;
      Event.focus_change.in_ := 0;
      Old.GtkEventFocus(Old.Widget, @Event);
    end;
    { The KILLFOCUS handler (CM_EXIT/OnExit user code) may itself have
      moved focus; a nested notify then already delivered the new state
      and ANewOwner is stale — do not send it a SETFOCUS. }
    if Gtk4CurrentFocusCtl <> ANewOwner then
      exit;
    if (ANewOwner <> nil) and Gtk4IsLiveWidgetPointer(ANewOwner) and
       ANewOwner.CanSendLCLMessage then
    begin
      FillChar(Event{%H-}, SizeOf(Event), 0);
      Event.type_ := GDK_FOCUS_CHANGE;
      Event.focus_change.in_ := 1;
      ANewOwner.GtkEventFocus(ANewOwner.Widget, @Event);
    end;
  finally
    Gtk4LCLFocusIntent := Intended;
    Dec(Gtk4FocusDeliveryDepth);
  end;
end;

{ Deliver toplevel form activation (LM_ACTIVATE) to the LCL. gtk4's
  notify::is-active previously delivered only focus, so the IDE never learned
  a form was activated: DisplayState never became dsForm and Screen's active
  custom form stayed unset, leaving form-designer IDE commands (Ctrl+Z undo,
  redo, ...) disabled. Guards mirror gtk3/qt: forms only, not embedded, and
  skip when already in that active state so we don't fire duplicate
  OnActivate/OnDeactivate. }
procedure Gtk4DeliverFormActivate(AWin: TGtk4Widget; AActive: Boolean);
var
  Form: TCustomForm;
begin
  if (AWin = nil) or not Gtk4IsLiveWidgetPointer(AWin) or not AWin.CanSendLCLMessage then
    exit;
  if not (AWin.LCLObject is TCustomForm) then exit;
  Form := TCustomForm(AWin.LCLObject);
  if Form.Parent <> nil then exit;      { embedded form, not a real toplevel }
  if Form.Active = AActive then exit;   { already in that state }
  if AActive then
    LCLSendActivateMsg(Form, WA_ACTIVE, False)
  else
    LCLSendActivateMsg(Form, WA_INACTIVE, False);
end;

{ True when the current LCL focus owner's toplevel is AWindow. }
function Gtk4CurrentFocusInWindow(AWindow: PGObject): Boolean;
begin
  Result := (Gtk4CurrentFocusCtl <> nil) and
    Gtk4IsLiveWidgetPointer(Gtk4CurrentFocusCtl) and
    (Gtk4CurrentFocusCtl.Widget <> nil) and
    Gtk4IsWidget(PGObject(Gtk4CurrentFocusCtl.Widget)) and
    (Gtk4CurrentFocusCtl.Widget^.get_ancestor(gtk_window_get_type) = PGtkWidget(AWindow));
end;

{ Save/restore the LCL focus owner around a popup menu's nested loop.
  Closing/unparenting the popover lets GTK drop focus onto an arbitrary
  fallback widget (measured: the notebook tab), silently hijacking
  keyboard input.  Win32 returns focus to the pre-menu control after
  dismissal — restore explicitly.  Restore is skipped when the owner's
  toplevel is no longer the active window (a menu action opened a dialog
  that now legitimately holds focus). }
function Gtk4SaveFocusOwner: TObject;
begin
  Result := Gtk4CurrentFocusCtl;
end;

{ the control the LCL was told last that it has the focus }
function Gtk4LastFocusTold: TObject;
begin
  Result := Gtk4CurrentFocusCtl;
end;

procedure Gtk4RestoreFocusOwner(AOwner: TObject);
var
  TL: PGtkWidget;
begin
  if (AOwner = nil) or not Gtk4IsLiveWidgetPointer(AOwner) then exit;
  { A menu action may have intentionally focused ANOTHER control (LCL
    SetFocus during the handler).  Only GTK-internal drift — the fallback
    focus GTK picks when the popover disappears — gets overridden. }
  if (Gtk4CurrentFocusCtl <> nil) and (TObject(Gtk4CurrentFocusCtl) <> AOwner) and
     Gtk4FocusOwnerIntended then
    exit;
  if not Gtk4OwnerFocusable(TGtk4Widget(AOwner)) then exit;
  TL := TGtk4Widget(AOwner).Widget^.get_ancestor(gtk_window_get_type);
  if TL = nil then exit;
  if not gtk_window_is_active(PGtkWindow(TL)) then exit;
  TGtk4Widget(AOwner).SetFocus;
end;

{ notify::focus-widget — fires AFTER GtkWindow updates its focus widget
  (gtkwindow.c gtk_window_root_set_focus ends with g_object_notify), so
  gtk_window_get_focus is reliable here, unlike inside the focus
  controllers' enter/leave (crossing runs while focus_widget is nil). }
{ N-295: a press on a tab that changed the page is waiting for its pass
  (ProcessGtk4DeferredMouseEvents) and GTK takes the focus to the tabs
  (gtk_notebook_gesture_pressed: grab_focus, and then into the page when the
  tabs did not have it before). The LCL has chosen the first control of the
  new page in 'switch-page' already, so telling it took the focus away from
  that control and back (measured: OnExit and OnEnter of it once more on
  every press of a tab; gtk2 and qt5 have neither). The pass tells the LCL
  what is true then. }
function Gtk4TabPressHoldsFocus(AFocus: PGtkWidget): Boolean;
var
  i: Integer;
  Info: PDeferredMouseEvent;
  NBW: PGtkWidget;
begin
  Result := False;
  { N-296: also while the events of an earlier pass are delivered - a modal
    form opened from OnMouseDown has tabs, too; only not while a pass gives
    the focus itself }
  if Gtk4LCLFocusIntent or Gtk4DeferredFocusStage then Exit;
  if Gtk4DeferredMouseEvents = nil then Exit;
  for i := Gtk4DeferredMouseEvents.Count - 1 downto 0 do
  begin
    Info := PDeferredMouseEvent(Gtk4DeferredMouseEvents[i]);
    if not (Info^.Event.type_ in [GDK_BUTTON_PRESS, GDK_2BUTTON_PRESS,
         GDK_3BUTTON_PRESS]) then Continue;
    { the latest press, as in the pass }
    if (Info^.NbPage >= 0) and Gtk4IsLiveWidgetPointer(Info^.Ctl)
       and (Info^.Ctl is TGtk4NoteBook) and Info^.Ctl.CanSendLCLMessage
       and Info^.Ctl.IsWidgetOK
       and not (csDesigning in Info^.Ctl.LCLObject.ComponentState) then
    begin
      NBW := Info^.Ctl.GetContainerWidget;
      { the tabs, or a control of the page GTK goes on to by its own order
        (gtk_widget_child_focus: by position; the LCL chooses by TabOrder) }
      Result := (PGtkNotebook(NBW)^.get_current_page <> Info^.NbPage)
        and ((AFocus = NBW) or AFocus^.is_ancestor(NBW));
    end;
    Break;
  end;
end;

{ AWanted: the first control of the new page, when the pass made it the
  active control of the form (else nil). The LCL may have got its focus
  message for it (chosen in 'switch-page' already) or not (GTK went there
  itself while the change was kept back, so the pass's own SetFocus changed
  nothing in GTK - measured: the focus stayed on a button outside the tab
  control). }
procedure Gtk4TabFocusResync(AWanted: TGtk4Widget);
var
  Win, F: PGtkWidget;
  Owner: TGtk4Widget;
  Transient: Boolean;
begin
  Win := Gtk4TabFocusHeldWin;         { holds a reference }
  Gtk4TabFocusHeldWin := nil;
  if Win = nil then Exit;
  try
    if Win^.in_destruction then Exit;
    { the focus of the LCL is in another window by now: not this one's }
    if (Gtk4CurrentFocusCtl <> nil) and not Gtk4CurrentFocusInWindow(PGObject(Win)) then Exit;
    F := gtk_window_get_focus(PGtkWindow(Win));
    if F = nil then Exit;
    Owner := Gtk4ResolveFocusOwner(F, Transient);
    if Transient then Exit;
    { GTK's focus is somewhere else (the tabs, a control GTK chose by its
      own order): to the control of the LCL }
    if (AWanted <> nil) and (Owner <> AWanted) and Gtk4OwnerFocusable(AWanted)
       and (AWanted.Widget^.get_ancestor(gtk_window_get_type) = Win) then
    begin
      AWanted.SetFocus;
      if Win^.in_destruction then Exit;
      if (Gtk4CurrentFocusCtl <> nil) and not Gtk4CurrentFocusInWindow(PGObject(Win)) then Exit;
      F := gtk_window_get_focus(PGtkWindow(Win));
      if F = nil then Exit;
      Owner := Gtk4ResolveFocusOwner(F, Transient);
      if Transient then Exit;
    end;
    { what is true now, when the LCL has not been told }
    Gtk4DeliverFocusChange(Owner);
  finally
    g_object_unref(PGObject(Win));
  end;
end;

const
  { on a GtkWindow: Gtk4WindowFocusWidgetCB did not tell the LCL its focus,
    1: a change by GTK, 2: one the LCL intended (Gtk4LCLFocusIntent) }
  Gtk4FocusUntoldKey = 'lcl-focus-untold';

{ Tells the LCL the focus widget of the window. While the focus is in a menu
  or an open list the mark stays: there is still something to tell. }
procedure Gtk4TellFocusOfWindow(AObject: PGObject);
var
  Owner: TGtk4Widget;
  Transient, Outer: Boolean;
  Untold: PtrUInt;
begin
  Owner := Gtk4ResolveFocusOwner(gtk_window_get_focus(PGtkWindow(AObject)), Transient);
  if Transient then exit;
  Untold := PtrUInt(g_object_get_data(AObject, Gtk4FocusUntoldKey));
  g_object_set_data(AObject, Gtk4FocusUntoldKey, nil);
  if Owner = nil then exit;
  { kept back from a SetFocus: a menu whose item shows the form must not take
    the focus back when it closes (Gtk4RestoreFocusOwner) }
  Outer := Gtk4LCLFocusIntent;
  if Untold = 2 then
    Gtk4LCLFocusIntent := True;
  try
    Gtk4DeliverFocusChange(Owner);
  finally
    Gtk4LCLFocusIntent := Outer;
  end;
end;

procedure Gtk4WindowFocusWidgetCB(AObject: PGObject; {%H-}pspec: Pointer;
  Data: gpointer); cdecl;
var
  F, OldHeld: PGtkWidget;
  Owner: TGtk4Widget;
  Transient: Boolean;
begin
  if Data = nil then exit;
  if not Gtk4IsLiveWidgetPointer(Data) then exit;
  F := gtk_window_get_focus(PGtkWindow(AObject));
  if F = nil then
  begin
    g_object_set_data(AObject, Gtk4FocusUntoldKey, nil);
    if Gtk4FocusNotifyHoldWin = PGtkWidget(AObject) then exit;
    { Qt model (TQtWidgetSet.FocusChanged): when focus goes to nothing,
      deliver only the KILLFOCUS and let LCL's own activation machinery
      (or the next click's focus pass) re-assert.  Re-grabbing here was
      tried and became a pump for the menubar popover open/close storm. }
    if Gtk4CurrentFocusInWindow(AObject) then
      Gtk4DeliverFocusChange(nil);
    exit;
  end;
  { SetFocus in OnShow: the window is not on the screen yet and cannot have
    the keyboard. For the LCL the focus is the activation of the form, so
    telling it here ran OnActivate inside OnShow (qt5: after it).
    Gtk4WindowIsActiveCB tells it when the window gets the keyboard, or
    Gtk4TellUntoldFocus when it is shown. }
  if not PGtkWidget(AObject)^.get_mapped then
  begin
    g_object_set_data(AObject, Gtk4FocusUntoldKey, Pointer(PtrUInt(1 + Ord(Gtk4LCLFocusIntent))));
    exit;
  end;
  Owner := Gtk4ResolveFocusOwner(F, Transient);
  if Transient then
    exit;
  if (Owner <> Gtk4CurrentFocusCtl) and Gtk4TabPressHoldsFocus(F) then
  begin
    if Gtk4TabFocusHeldWin <> PGtkWidget(AObject) then
    begin
      OldHeld := Gtk4TabFocusHeldWin;
      Gtk4TabFocusHeldWin := PGtkWidget(g_object_ref(AObject));
      if OldHeld <> nil then
        g_object_unref(PGObject(OldHeld));
    end;
    exit;
  end;
  Gtk4TellFocusOfWindow(AObject);
end;

{ At the end of showing the window of AWin. GTK gives no notify::is-active
  for a window it still takes for the active one: one that was hidden while
  it was active (measured on X11: the property stays True, also when another
  window becomes active). A focus given to it before it was shown again
  (Gtk4WindowFocusWidgetCB) is told here then. ANeverActive: a window the
  window manager does not manage never becomes the active one (measured:
  mutter), its focus is told as soon as it is shown. Handlers of the program
  run: AWin can be gone after the call. }
procedure Gtk4TellUntoldFocus(AWin: TGtk4Widget; ANeverActive: Boolean);
var
  Win: PGObject;
begin
  if not Gtk4IsLiveWidgetPointer(AWin) or not AWin.CanSendLCLMessage then exit;
  Win := PGObject(AWin.Widget);
  if not Gtk4IsGtkWindow(Win) then exit;
  if g_object_get_data(Win, Gtk4FocusUntoldKey) = nil then exit;
  if PGtkWidget(Win)^.get_mapped
  and (ANeverActive or gtk_window_is_active(PGtkWindow(Win))) then
    Gtk4TellFocusOfWindow(Win);
end;

{ True when any popover in AWidget's subtree is currently mapped — an
  open menubar dropdown, popup menu or combo dropdown. }
function Gtk4SubtreeHasOpenPopover(AWidget: PGtkWidget): Boolean;
var
  Child: PGtkWidget;
begin
  Result := False;
  if AWidget = nil then exit;
  Child := gtk4_widget_get_first_child(AWidget);
  while Child <> nil do
  begin
    if g_type_check_instance_is_a(PGTypeInstance(Child), gtk_popover_get_type) then
    begin
      if Child^.get_mapped then
        exit(True);
    end;
    if Gtk4SubtreeHasOpenPopover(Child) then
      exit(True);
    Child := gtk4_widget_get_next_sibling(Child);
  end;
end;

function Gtk4DeactivateCheckCB({%H-}data: gpointer): gboolean; cdecl;
var
  AWin: TGtk4Widget;
begin
  Result := False; { G_SOURCE_REMOVE }
  Gtk4DeactivateCheckId := 0;
  AWin := Gtk4DeactivateCheckWin;
  Gtk4DeactivateCheckWin := nil;
  if (AWin = nil) or not Gtk4IsLiveWidgetPointer(AWin) then exit;
  if (AWin.Widget = nil) or not Gtk4IsGtkWindow(AWin.Widget) then exit;
  if gtk_window_is_active(PGtkWindow(AWin.Widget)) then exit; { flap-back }
  Gtk4DeliverFormActivate(AWin, False);
  if Gtk4CurrentFocusInWindow(PGObject(AWin.Widget)) then
    Gtk4DeliverFocusChange(nil);
end;

procedure Gtk4CancelDeactivateCheck;
begin
  Gtk4StopTimer(Gtk4DeactivateCheckId);
  Gtk4DeactivateCheckWin := nil;
end;

var
  { a window that got the keyboard while it was hidden: Gtk4HiddenFocusEvent }
  Gtk4FocusInHiddenWin: TGtk4Window = nil;

procedure Gtk4WindowIsActiveCB(AObject: PGObject; pspec: Pointer;
  Data: gpointer); cdecl; forward;

{ AWin, which lost the keyboard while it was hidden, is on the screen and has
  it again. GTK took it for active all the time. }
procedure Gtk4HiddenWindowIsActive(AWin: TGtk4Window);
var
  Win: PGObject;
begin
  AWin.FFocusLostHidden := False;
  Win := PGObject(AWin.FWidget);
  g_object_ref(Win); { handlers of the program can free the form }
  try
    { also when a list is open in it: there is something to tell }
    if g_object_get_data(Win, Gtk4FocusUntoldKey) = nil then
      g_object_set_data(Win, Gtk4FocusUntoldKey, Pointer(PtrUInt(1)));
    Gtk4WindowIsActiveCB(Win, nil, AWin);
  finally
    g_object_unref(Win);
  end;
end;

{ notify::is-active — window (de)activation moves LCL focus like GTK2's
  toplevel focus-in/out events did: deactivate=KILLFOCUS to the owner in
  this window, activate=SETFOCUS to the owner of its focus widget. }
procedure Gtk4WindowIsActiveCB(AObject: PGObject; {%H-}pspec: Pointer;
  Data: gpointer); cdecl;
var
  AWin: TGtk4Window;
begin
  if Data = nil then exit;
  if not Gtk4IsLiveWidgetPointer(Data) then exit;
  { X11 grab-mode focus flap suppression: every popover seat grab sends
    the toplevel a FocusOut(NotifyGrab) and the ungrab a FocusIn, so
    is-active FLAPS at the popover open/close rate during menubar
    interaction (measured ~30Hz, translated into 56 KILL/SET pairs per
    second before this guard — the classic X11 rule is to ignore
    grab-mode focus events).  While a popover is open, a deactivation is
    therefore DEBOUNCED instead of delivered: if the window is still
    inactive when the check fires, it was a real switch (e.g. to another
    application with a dropdown open) and the KILLFOCUS goes out; a
    flap-back cancels it. }
  Gtk4AppWindowActiveChanged(gtk_window_is_active(PGtkWindow(AObject)));
  if gtk_window_is_active(PGtkWindow(AObject)) then
  begin
    Gtk4CancelDeactivateCheck;
    { a focus from before the window was shown is still to be told, also when
      OnShow opened a list }
    if (g_object_get_data(AObject, Gtk4FocusUntoldKey) = nil)
    and Gtk4SubtreeHasOpenPopover(PGtkWidget(AObject)) then
      exit; { grab flap — no information }
    Gtk4TellFocusOfWindow(AObject);
    Gtk4DeliverFormActivate(TGtk4Widget(Data), True);
  end
  else
  begin
    { Window deactivated. Deliver form deactivation (LM_ACTIVATE/WA_INACTIVE)
      ALWAYS — even when the LCL focus owner is not inside this window.
      Previously this whole branch was gated on Gtk4CurrentFocusInWindow, so a
      tool window (e.g. the Object Inspector) whose focus owner had already
      moved elsewhere never got WA_INACTIVE and stayed stale-active. That kept
      Screen.ActiveCustomForm on the OI instead of returning to the designer
      form, which disabled form-designer IDE commands (Undo/Redo/...). The
      focus-out (Gtk4DeliverFocusChange(nil)) is still gated on the focus
      actually being in this window. }
    if Gtk4SubtreeHasOpenPopover(PGtkWidget(AObject)) then
    begin
      { Real deactivation vs grab flap is undecided yet — defer both the
        focus-out and the form deactivation to the debounce check. }
      Gtk4CancelDeactivateCheck;
      Gtk4DeactivateCheckWin := TGtk4Widget(Data);
      Gtk4DeactivateCheckId := g_timeout_add(120, @Gtk4DeactivateCheckCB, nil);
    end
    else
    begin
      Gtk4DeliverFormActivate(TGtk4Widget(Data), False);
      if Gtk4CurrentFocusInWindow(AObject) then
        Gtk4DeliverFocusChange(nil);
    end;
    { GDK tells nothing about this one (Gtk4HiddenFocusEvent) }
    AWin := Gtk4FocusInHiddenWin;
    if (AWin <> nil) and (Pointer(AWin) <> Data) then
    begin
      if not AWin.FFocusLostHidden then
        Gtk4FocusInHiddenWin := nil
      else if Gtk4IsGtkWindow(PGObject(AWin.FWidget)) and AWin.FWidget^.get_mapped
      and gtk_window_is_active(PGtkWindow(AWin.FWidget)) then
      begin
        Gtk4FocusInHiddenWin := nil;
        Gtk4HiddenWindowIsActive(AWin);
      end;
    end;
  end;
end;

{ GDK tells a toplevel that it got or lost the keyboard. GTK throws that away
  for a window that is not mapped (gtk_widget_event), and one that is hidden
  while it is the active one loses the keyboard after it was unmapped: GTK
  takes it for active for good. It gives no notify::is-active then when the
  window is shown again and gets the keyboard, and the LCL went on with the
  other form (no OnActivate, a wrong Screen.ActiveForm; qt5 has neither).
  Both halves are done here for such a window, at the time GTK would.
  Runs before GTK handles the event. True: GTK must not get it. It has the
  window as active already, and a handler of the program can have run a modal
  form meanwhile, which took the keyboard: GTK would make the window active
  again after that. }
function Gtk4HiddenFocusEvent(AWin: TGtk4Window; AIn: Boolean): Boolean;
var
  Win: PGObject;
begin
  Result := False;
  Win := PGObject(AWin.FWidget);
  if not Gtk4IsGtkWindow(Win) then exit;
  if not gtk_window_is_active(PGtkWindow(Win)) then
  begin
    { GTK knows, and tells the next change itself }
    AWin.FFocusLostHidden := False;
    exit;
  end;
  if not AIn then
  begin
    if Gtk4FocusInHiddenWin = AWin then
      Gtk4FocusInHiddenWin := nil;
    if PGtkWidget(Win)^.get_mapped or AWin.FFocusLostHidden then exit;
    AWin.FFocusLostHidden := True;
    Gtk4DeliverFormActivate(AWin, False);
    if Gtk4IsLiveWidgetPointer(AWin) and (PGObject(AWin.FWidget) = Win)
    and Gtk4CurrentFocusInWindow(Win) then
      Gtk4DeliverFocusChange(nil);
  end
  else if AWin.FFocusLostHidden then
  begin
    if PGtkWidget(Win)^.get_mapped then
    begin
      Result := True;
      Gtk4HiddenWindowIsActive(AWin);
    end
    else
      { only without a window manager that GDK knows (EWMH): it takes the
        window for focused from here on and tells nothing when it is shown.
        See the end of Gtk4WindowIsActiveCB. }
      Gtk4FocusInHiddenWin := AWin;
  end;
end;

function Gtk4ScrollCB(controller: PGtkEventController; dx: double;
  dy: double; Data: gpointer): gboolean; cdecl;
var
  Msg: TLMMouseEvent;
  ACtl: TGtk4Widget;
  AEvent: PGdkEvent;
  ex, ey: double;
  AWidget, NativeW: PGtkWidget;
  SurfOffX, SurfOffY, WidgetX, WidgetY: double;
  MousePos: TPoint;
  Steps: Integer;
begin
  Result := False;
  if Data = nil then exit;
  ACtl := TGtk4Widget(Data);
  if not ACtl.CanSendLCLMessage then exit;
  if (dx = 0) and (dy = 0) then exit;

  FillChar(Msg{%H-}, SizeOf(Msg), 0);

  { Vertical scroll takes priority; if dy=0, handle horizontal }
  if dy <> 0 then
  begin
    Msg.Msg := LM_MOUSEWHEEL;
    Steps := -Round(dy);
  end else
  begin
    Msg.Msg := LM_MOUSEHWHEEL;
    Steps := Round(dx);
  end;
  { The controller is DISCRETE: dx/dy are whole steps, and one signal can carry
    several of them (GTK accumulates smooth deltas, gtkeventcontrollerscroll.c).
    120 per step, so no step is lost. }
  if Steps = 0 then exit;
  if Steps > 273 then Steps := 273 else if Steps < -273 then Steps := -273;   { SmallInt }
  Msg.WheelDelta := Steps * 120;

  { Get mouse position from the current GdkEvent.
    gdk4_event_get_position returns surface-relative coords; convert to
    widget-local by subtracting the CSD offset and translating. }
  AEvent := gtk4_event_controller_get_current_event(controller);
  if AEvent <> nil then
  begin
    Msg.State := GdkModifierStateToShiftState(
      gdk4_event_get_modifier_state(AEvent));
    if gdk4_event_get_position(AEvent, ex, ey) then
    begin
      { Same path as press/motion: FWidget-local, then the client transform
        (OffsetMousePos). The controller is attached to the container widget,
        but the GDK position is surface-relative, so the translate target is
        independent of that. Previously translated to GetContainerWidget, i.e.
        content coordinates for scrolled containers. }
      AWidget := ACtl.Widget;
      NativeW := gtk4_widget_get_native(AWidget);
      if NativeW <> nil then
      begin
        gtk4_native_get_surface_transform(NativeW, @SurfOffX, @SurfOffY);
        if (NativeW <> AWidget) and
           gtk4_widget_translate_coordinates(NativeW, AWidget,
             ex - SurfOffX, ey - SurfOffY, @WidgetX, @WidgetY) then
          MousePos := Point(Round(WidgetX), Round(WidgetY))
        else
          MousePos := Point(Round(ex - SurfOffX), Round(ey - SurfOffY));
      end
      else
        MousePos := Point(Round(ex), Round(ey));
      ACtl.OffsetMousePos(@MousePos);
      Msg.X := SmallInt(MousePos.X);
      Msg.Y := SmallInt(MousePos.Y);
    end;
  end;

  Msg.UserData := ACtl.LCLObject;
  Msg.Button := 0;

  NotifyApplicationUserInput(ACtl.LCLObject, Msg.Msg);
  if ACtl.DeliverMessage(Msg, True) <> 0 then
    Exit(True);
  { The wheel over a closed combo box picks the previous / next item, with or
    without the focus, and a scrolling parent stays (QComboBox::wheelEvent;
    measured on qt5) }
  if (Msg.Msg = LM_MOUSEWHEEL) and Gtk4IsLiveWidgetPointer(Data)
     and ((ACtl is TGtk4ComboBox) or (ACtl is TGtk4DropDown))
     and ACtl.CanSendLCLMessage
     and not (csDesigning in ACtl.LCLObject.ComponentState) then
  begin
    if ((ACtl is TGtk4ComboBox) and TGtk4ComboBox(ACtl).PopoverVisible)
       or ((ACtl is TGtk4DropDown) and TGtk4DropDown(ACtl).GetDroppedDown) then Exit;
    { nothing of ACtl after this: OnChange / OnSelect are user code }
    if Steps > 0 then
      ACtl.KeyLeftByLCL(VK_UP, [])
    else
      ACtl.KeyLeftByLCL(VK_DOWN, []);
    Result := True;
  end;
end;

{ ====================================================================
  End GTK4 Event Controller Callbacks
  ==================================================================== }

function Gtk4DrawWidget(AWidget: PGtkWidget; AContext: Pcairo_t; Data: gpointer): gboolean; cdecl;
begin
  Result := False;
  if Data <> nil then
  begin
    { GTK4: gdk_cairo_get_clip_rectangle removed. Use cairo_clip_extents if needed. }
    Result := TGtk4Widget(Data).GtkEventPaint(AWidget, AContext);
  end;
end;

{ GTK4: draw_func callback for GtkDrawingArea overlays.
  Used by all widgets with FHasPaint=True (Window, Panel, GroupBox, CustomControl, etc.).
  This replaces the old GTK3 'draw' signal approach. }
procedure Gtk4PaintAreaDrawFunc(drawing_area: PGtkDrawingArea; cr: Pcairo_t;
  width: gint; height: gint; user_data: gpointer); cdecl;
begin
  if not Gtk4IsLiveWidgetPointer(user_data) then exit;
  TGtk4Widget(user_data).GtkEventPaint(PGtkWidget(drawing_area), cr);
end;

procedure Gtk4MapWidget(AWidget: PGtkWidget; Data: gPointer); cdecl;
var
  Allocation: TGtkAllocation;
  ARect: TRect;
begin
  if not Gtk4IsLiveWidgetPointer(Data) then exit;
  if TGtk4Widget(Data).LCLObject is TCustomGroupBox then
  begin
    { GTK4 removed the size-allocate signal, so the client rect that was cached
      before the frame reserved its border+label space (pre-realize getClientRect
      -> full BoundsRect) is never refreshed. Now that the groupbox is mapped
      (realized + allocated), invalidate it so LCL re-queries getClientRect,
      which then reads the inset overlay allocation. }
    TGtk4Widget(Data).LCLObject.InvalidateClientRectCache(True);
    TGtk4Widget(Data).LCLObject.DoAdjustClientRectChange;
  end;
  AWidget^.get_allocation(@Allocation);
  {$IFDEF GTK4DEBUGCORE}
  DebugLn('**** Gtk4MapWidget ....',dbgsName(TGtk4Widget(Data).LCLObject));
  with Allocation do
    DebugLn(' Allocation ',Format('x %d y %d w %d h %d',[x,y,width,height]));
  {$ENDIF}
  ARect := TGtk4Widget(Data).LCLObject.BoundsRect;
  {$IFDEF GTK4DEBUGCORE}
  with ARect do
    DebugLn(' Rect ',Format('x %d y %d w %d h %d',[Left,Top,Right - Left, Bottom - Top]));
  {$ENDIF}
  if ARect.Left<ARect.Right then ;
  { GTK4: GdkWindow removed. No gdk_window_set_events, move, resize.
    Widget positioning is handled by layout managers. }

  { GTK4: Set client_widget on the IM context when the widget is mapped
    (i.e., realized and visible). GtkText does this in its realize handler.
    The IM module (ibus/fcitx5) needs a realized widget to get the GDK surface
    and display for proper D-Bus connection. }
  if TGtk4Widget(Data).FIMContext <> nil then
  begin
    gtk4_im_context_set_client_widget(TGtk4Widget(Data).FIMContext,
      TGtk4Widget(Data).GetContainerWidget);
  end;
end;

{ ---- GtkFixedLayout vtable patch ----
  Root cause: GTK4's GtkFixedLayout.allocate() uses gtk_widget_get_preferred_size()
  which returns the INTRINSIC minimum size (incorporating set_size_request only as
  a MAX floor). When intrinsic minimum > set_size_request, children get allocated
  at their intrinsic minimum, ignoring the LCL-requested size.

  Example: GtkNotebook's intrinsic minimum = tab bar height + page content minimum,
  which can exceed the space LCL allocated. This causes the notebook to visually
  overflow and cover sibling widgets (e.g., bottom-aligned button panels).

  Fix: patch the GtkFixedLayout class vtable so that when set_size_request was
  explicitly called (value >= 0), we allocate at that exact size instead of the
  intrinsic minimum. This matches Qt5 behavior where QWidget_resize() sets exact
  sizes without layout manager override. }
type
  TGtkLayoutManagerAllocateFunc = procedure(manager: Pointer; widget: PGtkWidget;
    width, height, baseline: gint); cdecl;

  TGtkLayoutManagerMeasureFunc = procedure(manager: Pointer; widget: PGtkWidget;
    orientation: TGtkOrientation; for_size: gint;
    minimum, natural, minimum_baseline, natural_baseline: Pgint); cdecl;

  { Partial record matching GtkLayoutManagerClass layout (from gtklayoutmanager.h).
    GObjectClass = 17 pointer-sized fields on all platforms. }
  PGtkLayoutManagerClass = ^TGtkLayoutManagerClass;
  TGtkLayoutManagerClass = record
    parent_class: array[0..16] of Pointer; { GObjectClass }
    get_request_mode: Pointer;
    measure: TGtkLayoutManagerMeasureFunc;
    allocate: TGtkLayoutManagerAllocateFunc;
  end;

var
  {%H-}OrigFixedLayoutAllocate: TGtkLayoutManagerAllocateFunc = nil;
  { >0 while LCLGtkFixedSnapshot runs LCL painting (see Gtk4ScrollFixedRedrawCB) }
  Gtk4ScrollFixedSnapshotDepth: Integer = 0;
  {%H-}OrigFixedLayoutMeasure: TGtkLayoutManagerMeasureFunc = nil;

{ Patched measure: use set_size_request values (when set) instead of intrinsic
  minimums. This prevents GtkViewport from over-allocating the GtkFixed —
  viewport allocates child at MAX(viewport_size, child_natural_size), so
  if measure reports inflated sizes, the GtkFixed becomes larger than the
  viewport, which disrupts the layout.
  For GtkFixed inside a GtkScrolledWindow (tagged 'lcl-scroll-fixed'):
  return minimum=0 to match GTK2's GtkLayout behavior. GTK2's GtkLayout
  does NOT inflate its minimum size from children's bounding boxes. The LCL
  manages scrollbar visibility through SetScrollInfo/ShowScrollBar. Without
  this, GtkFixed's bounding-box minimum causes the ScrolledWindow to show
  scrollbars that don't appear in GTK2/Qt5 (see IDE component palette). }
procedure LCLFixedLayoutMeasure(manager: Pointer; widget: PGtkWidget;
  orientation: TGtkOrientation; for_size: gint;
  minimum, natural, minimum_baseline, natural_baseline: Pgint); cdecl;
var
  Child: PGtkWidget;
  ChildInfo: Pointer;
  Transform: PGskTransform;
  ChildMin, ChildNat: gint;
  ReqW, ReqH: gint;
  MinSize, NatSize: gint;
  dx, dy: Single;
  Offset: gint;
  EffSize: gint;
begin
  { GtkFixed inside ScrolledWindow: report 0 minimum so the ScrolledWindow
    doesn't show scrollbars based on children's bounding boxes. The LCL
    handles scrollbar visibility through its own logic (SetScrollInfo). }
  if g_object_get_data(PGObject(widget), 'lcl-scroll-fixed') <> nil then
  begin
    if minimum <> nil then minimum^ := 0;
    if natural <> nil then natural^ := 0;
    if minimum_baseline <> nil then minimum_baseline^ := -1;
    if natural_baseline <> nil then natural_baseline^ := -1;
    Exit;
  end;

  MinSize := 0;
  NatSize := 0;
  Child := gtk4_widget_get_first_child(widget);
  while Child <> nil do
  begin
    if gtk4_widget_should_layout(Child) then
    begin
      ChildInfo := gtk4_layout_manager_get_layout_child(manager, Child);
      Transform := gtk4_fixed_layout_child_get_transform(ChildInfo);

      { Measure the child's intrinsic min/nat in the requested orientation }
      gtk4_widget_measure(Child, orientation, -1, @ChildMin, @ChildNat, nil, nil);

      { Read explicit set_size_request }
      gtk_widget_get_size_request(Child, @ReqW, @ReqH);

      { Use set_size_request when explicitly set (>= 0); this can be SMALLER
        than intrinsic minimum, unlike gtk_widget_measure which caps at intrinsic. }
      if orientation = GTK_ORIENTATION_HORIZONTAL then
      begin
        if ReqW >= 0 then
          EffSize := ReqW
        else
          EffSize := ChildMin;
      end else
      begin
        if ReqH >= 0 then
          EffSize := ReqH
        else
          EffSize := ChildMin;
      end;

      { Extract position offset from the child's transform (always a translation
        for GtkFixed children set via gtk_fixed_put/gtk_fixed_move) }
      Offset := 0;
      if Transform <> nil then
      begin
        dx := 0; dy := 0;
        gsk4_transform_to_translate(Transform, @dx, @dy);
        if orientation = GTK_ORIENTATION_HORIZONTAL then
          Offset := Round(dx)
        else
          Offset := Round(dy);
      end;

      {$IFDEF GTK4DEBUGFIXED}
      WriteLn(Format('  MEASURE child=[%s] ori=%d intrMin=%d intrNat=%d reqW=%d reqH=%d eff=%d off=%d total=%d',
        [g_type_name(PGTypeInstance(Child)^.g_class^.g_type), Ord(orientation),
         ChildMin, ChildNat, ReqW, ReqH, EffSize, Offset, Offset + EffSize]));
      {$ENDIF}

      MinSize := Max(MinSize, Offset + EffSize);
      NatSize := Max(NatSize, Offset + EffSize);
    end;
    Child := gtk4_widget_get_next_sibling(Child);
  end;

  {$IFDEF GTK4DEBUGFIXED}
  WriteLn(Format('LCL-MEASURE Fixed=%p ori=%d result min=%d nat=%d',
    [Pointer(widget), Ord(orientation), MinSize, NatSize]));
  {$ENDIF}

  { The fixed of a notebook page asks for no minimum: GtkStack gives a visible
    child its minimum even when the stack is smaller, and centres it then
    (gtk_stack_size_allocate) - a control that reached past the edge of the
    page moved the whole page content to the left by half the excess
    (measured; qt5 and gtk2 clip it at the edge). The natural size stays. }
  if g_object_get_data(PGObject(widget), 'lcl-page-fixed') <> nil then
    MinSize := 0;

  if minimum <> nil then minimum^ := MinSize;
  if natural <> nil then natural^ := NatSize;
  if minimum_baseline <> nil then minimum_baseline^ := -1;
  if natural_baseline <> nil then natural_baseline^ := -1;
end;

{ Maximum children we track in the two-pass allocate }
const
  LCL_FIXED_MAX_CHILDREN = 64;

type
  TLCLFixedChildEntry = record
    Widget: PGtkWidget;
    Transform: PGskTransform;
    PosX, PosY: gint;
    AllocW, AllocH: gint;
    IntrW, IntrH: gint;
    Constrained: Boolean;
  end;

procedure LCLFixedLayoutAllocate(manager: Pointer; widget: PGtkWidget;
  width, height, baseline: gint); cdecl;
var
  Child: PGtkWidget;
  ChildInfo: Pointer;
  Transform: PGskTransform;
  ReqW, ReqH: gint;
  ChildReq: TGtkRequisition;
  dx, dy: Single;
  Entries: array[0..LCL_FIXED_MAX_CHILDREN-1] of TLCLFixedChildEntry;
  Count, i, j: Integer;
  SibBottom: gint;
begin
  {$IFDEF GTK4DEBUGFIXED}
  WriteLn(Format('LCL-ALLOCATE Fixed=%p container=%dx%d', [Pointer(widget), width, height]));
  {$ENDIF}

  { Pass 1: collect all children with their positions and computed sizes }
  Count := 0;
  Child := gtk4_widget_get_first_child(widget);
  while Child <> nil do
  begin
    if gtk4_widget_should_layout(Child) and (Count < LCL_FIXED_MAX_CHILDREN) then
    begin
      ChildInfo := gtk4_layout_manager_get_layout_child(manager, Child);
      Transform := gtk4_fixed_layout_child_get_transform(ChildInfo);

      gtk_widget_get_size_request(Child, @ReqW, @ReqH);
      gtk_widget_get_preferred_size(Child, @ChildReq, nil);

      Entries[Count].Widget := Child;
      Entries[Count].Transform := Transform;
      Entries[Count].IntrW := ChildReq.width;
      Entries[Count].IntrH := ChildReq.height;

      { Extract position from transform }
      dx := 0; dy := 0;
      if Transform <> nil then
        gsk4_transform_to_translate(Transform, @dx, @dy);
      Entries[Count].PosX := Round(dx);
      Entries[Count].PosY := Round(dy);

      { Use set_size_request if explicitly set, otherwise intrinsic minimum }
      if ReqW >= 0 then
        Entries[Count].AllocW := ReqW
      else
        Entries[Count].AllocW := ChildReq.width;
      if ReqH >= 0 then
        Entries[Count].AllocH := ReqH
      else
        Entries[Count].AllocH := ChildReq.height;

      Entries[Count].Constrained :=
        (Entries[Count].AllocW < ChildReq.width) or
        (Entries[Count].AllocH < ChildReq.height);

      Inc(Count);
    end;
    Child := gtk4_widget_get_next_sibling(Child);
  end;

  { Pass 2: for constrained children, clip their bottom edge so they do not
    visually overlap earlier siblings positioned below them.

    In GtkFixed, later children (higher index) are drawn ON TOP of earlier
    children. When a constrained widget (e.g. GtkNotebook allocated smaller
    than intrinsic) extends past an earlier sibling (e.g. a bottom-aligned
    panel), the constrained widget's CSS background covers the earlier
    sibling, making it invisible.

    Fix: clip the constrained child's height so its bottom does not exceed
    the top of any earlier sibling that is positioned below it and overlaps
    horizontally. This only affects constrained widgets to minimize side
    effects on normal layouts. }
  for i := 0 to Count - 1 do
  begin
    if not Entries[i].Constrained then Continue;

    SibBottom := Entries[i].PosY + Entries[i].AllocH;
    for j := 0 to i - 1 do
    begin
      { Check: is sibling j positioned below child i's top? }
      if Entries[j].PosY <= Entries[i].PosY then Continue;
      { Check: does child i extend past sibling j's top? }
      if SibBottom <= Entries[j].PosY then Continue;
      { Check: do they overlap horizontally? }
      if (Entries[i].PosX >= Entries[j].PosX + Entries[j].AllocW) or
         (Entries[j].PosX >= Entries[i].PosX + Entries[i].AllocW) then Continue;

      { Clip child i's height so it stops at sibling j's top }
      Entries[i].AllocH := Entries[j].PosY - Entries[i].PosY;
      if Entries[i].AllocH < 0 then Entries[i].AllocH := 0;
      SibBottom := Entries[i].PosY + Entries[i].AllocH;
      { Continue checking other siblings — clip to the nearest one }
    end;
  end;

  { Pass 3: allocate all children }
  for i := 0 to Count - 1 do
  begin
    {$IFDEF GTK4DEBUGFIXED}
    WriteLn(Format('  ALLOC child=[%s] intrMin=%dx%d alloc=%dx%d pos=%d,%d constrained=%s overflow=%d',
      [g_type_name(PGTypeInstance(Entries[i].Widget)^.g_class^.g_type),
       Entries[i].IntrW, Entries[i].IntrH,
       Entries[i].AllocW, Entries[i].AllocH,
       Entries[i].PosX, Entries[i].PosY,
       BoolToStr(Entries[i].Constrained, 'YES', 'no'),
       gtk4_widget_get_overflow(Entries[i].Widget)]));
    {$ENDIF}

    gtk4_widget_allocate(Entries[i].Widget, Entries[i].AllocW, Entries[i].AllocH,
      -1, gsk4_transform_ref(Entries[i].Transform));

    { Clip overflow when allocated smaller than intrinsic minimum }
    if Entries[i].Constrained then
      gtk4_widget_set_overflow(Entries[i].Widget, GTK4_OVERFLOW_HIDDEN);
  end;
end;

procedure PatchGtkFixedLayoutClass;
var
  Cls: PGtkLayoutManagerClass;
begin
  Cls := PGtkLayoutManagerClass(g_type_class_ref(gtk4_fixed_layout_get_type()));
  if Cls = nil then exit;
  OrigFixedLayoutMeasure := Cls^.measure;
  Cls^.measure := @LCLFixedLayoutMeasure;
  OrigFixedLayoutAllocate := Cls^.allocate;
  Cls^.allocate := @LCLFixedLayoutAllocate;
  { Note: intentionally do NOT call g_type_class_unref — keep the class pinned }
end;

{ ---- GtkFixed snapshot vfunc patch ----
  Root cause: GTK4 has no expose-event or draw signal. Custom painting uses a
  GtkDrawingArea overlay which renders ON TOP of child widgets in GtkFixed,
  hiding embedded editors (e.g. Object Inspector property TEdit/TComboBox).

  GTK2 solution: expose-event BEFORE signal → LCL paints first, GTK renders
  children on top.
  Qt5 solution: native scene graph composites children on top of viewport paint.

  GTK4 solution: patch GtkFixed's snapshot vfunc to inject LCL custom painting
  (via gtk_snapshot_append_cairo) BEFORE child widget rendering. This achieves
  the same paint-below-children z-order as GTK2 and Qt5. }
type
  TGtkWidgetSnapshotFunc = procedure(widget: PGtkWidget;
    snapshot: PGtkSnapshot); cdecl;

  { Partial record matching the REAL GTK4 4.6 GtkWidgetClass layout.
    GInitiallyUnownedClass = GObjectClass = 17 pointer-sized fields.
    After parent_class: 23 vfunc pointers before snapshot.
    WARNING: Do NOT use TGtkWidgetClass from lazgtk4.pas — that is GTK3. }
  PGtkWidgetClassForSnapshot = ^TGtkWidgetClassForSnapshot;
  TGtkWidgetClassForSnapshot = record
    parent_class: array[0..16] of Pointer; { GInitiallyUnownedClass: 17 fields }
    vfuncs_before_snapshot: array[0..22] of Pointer; { show..system_setting_changed }
    snapshot: TGtkWidgetSnapshotFunc; { slot 23 }
    contains: Pointer;                { slot 24 }
  end;

var
  OrigGtkFixedSnapshot: TGtkWidgetSnapshotFunc = nil;

{ Custom snapshot for GtkFixed: paint LCL content BEFORE child widgets.
  This replaces the GtkDrawingArea overlay approach, achieving GTK2/Qt5-style
  z-order where custom painting is background and child widgets render on top. }
procedure LCLGtkFixedSnapshot(widget: PGtkWidget; snapshot: PGtkSnapshot); cdecl;
var
  LCLWidget: TGtk4Widget;
  cr: Pcairo_t;
  bounds: graphene_rect_t;
  w, h: gint;
  ScrollX, ScrollY: gint;
  VisW, VisH: gint;
  sw: PGtkScrolledWindow;
  adj: PGtkAdjustment;
begin
  { Only intercept GtkFixed instances associated with LCL widgets }
  LCLWidget := TGtk4Widget(g_object_get_data(widget, 'lclwidget'));
  if (LCLWidget <> nil) and LCLWidget.FHasPaint
    and Gtk4IsLiveWidgetPointer(LCLWidget) then
  begin
    { Step 1: LCL custom painting — rendered BEFORE children }
    w := gtk_widget_get_allocated_width(widget);
    h := gtk_widget_get_allocated_height(widget);
    if (w > 0) and (h > 0) then
    begin
      { GTK4 scroll compensation: When GtkFixed is inside a GtkScrolledWindow,
        GtkViewport does physical scrolling (shifts GtkFixed in the viewport).
        The LCL ALSO applies scroll offset in its own painting (software scroll).
        Without compensation, both offsets stack → double-scroll → wrong content.
        Fix: translate cairo origin by the current scroll position, undoing the
        viewport's physical scroll so only LCL's software scroll takes effect. }
      ScrollX := 0;
      ScrollY := 0;
      VisW := w;
      VisH := h;
      if g_object_get_data(PGObject(widget), 'lcl-scroll-fixed') <> nil then
      begin
        if LCLWidget is TGtk4ScrollableWin then
        begin
          sw := TGtk4ScrollableWin(LCLWidget).getScrolledWindow;
          if (sw <> nil) and Gtk4IsScrolledWindow(PGObject(sw)) then
          begin
            adj := sw^.get_hadjustment;
            if adj <> nil then
            begin
              ScrollX := Trunc(adj^.get_value);   { GTK stores -value in an int allocation: truncation toward zero (gtkviewport.c:543) }
              VisW := Round(adj^.get_page_size);
            end;
            adj := sw^.get_vadjustment;
            if adj <> nil then
            begin
              ScrollY := Trunc(adj^.get_value);
              VisH := Round(adj^.get_page_size);
            end;
          end;
        end;
      end;

      { The cairo node covers only the part of the (content-sized) GtkFixed
        that the viewport shows: origin = scroll offset, size = viewport page size.
        The LCL paints its client area at that origin (see the translate below), so
        nothing visible is lost, and the GL renderer no longer rasterizes/uploads
        the whole content per frame. Clamped to the allocation; fall back to the
        full node when the page size is not known yet. }
      if (VisW <= 0) or (VisH <= 0) or (ScrollX < 0) or (ScrollY < 0)
         or (ScrollX >= w) or (ScrollY >= h) then
      begin
        ScrollX := Max(ScrollX, 0); ScrollY := Max(ScrollY, 0);
        bounds.origin.x := 0;
        bounds.origin.y := 0;
        bounds.size.width := w;
        bounds.size.height := h;
      end
      else
      begin
        bounds.origin.x := ScrollX;
        bounds.origin.y := ScrollY;
        bounds.size.width := Min(VisW, w - ScrollX);
        bounds.size.height := Min(VisH, h - ScrollY);
      end;
      cr := gtk4_snapshot_append_cairo(snapshot, @bounds);
      if cr <> nil then
      begin
        try
          { Undo GtkViewport physical scroll before LCL painting }
          if (ScrollX <> 0) or (ScrollY <> 0) then
            cairo_translate(cr, Double(ScrollX), Double(ScrollY));
          Inc(Gtk4ScrollFixedSnapshotDepth);
          { Phase 1: Regular paint — IsDesignerDC=False → grid dots painted }
          LCLWidget.GtkEventPaint(widget, cr);
          { Phase 2: Designer paint — IsDesignerDC=True → selection handles painted }
          if csDesigning in LCLWidget.LCLObject.ComponentState then
            LCLWidget.GtkEventDesignerPaint(widget, cr);
        finally
          Dec(Gtk4ScrollFixedSnapshotDepth);
          cairo_destroy(cr);
        end;
      end;
    end;
  end;

  { Step 2: Render child widgets — ON TOP of LCL painting }
  if Assigned(OrigGtkFixedSnapshot) then
    OrigGtkFixedSnapshot(widget, snapshot);
end;

procedure PatchGtkFixedSnapshotClass;
var
  Cls: PGtkWidgetClassForSnapshot;
begin
  Cls := PGtkWidgetClassForSnapshot(g_type_class_ref(gtk_fixed_get_type()));
  if Cls = nil then exit;
  OrigGtkFixedSnapshot := Cls^.snapshot;
  Cls^.snapshot := @LCLGtkFixedSnapshot;
  { Note: intentionally do NOT call g_type_class_unref — keep the class pinned }
end;

{ GTK4: notify::width / notify::height property signals.
  NOTE: In GTK4 < 4.12, GtkWidget does NOT have these readable properties,
  so this callback never fires. Kept for forward-compatibility. }
procedure Gtk4WidgetSizeChanged(AWidget: PGObject; {%H-}pspec: PGParamSpec; Data: gpointer); cdecl;
var
  Msg: TLMSize;
  NewSize: TSize;
  ACtl: TGtk4Widget;
begin
  { NOTE: In GTK4 < 4.12, GtkWidget does NOT have 'width'/'height' readable
    properties, so notify::width / notify::height never fire. This callback
    is effectively dead on GTK4 4.6.x. The size-allocate signal (connected
    separately as Gtk4WidgetSizeAllocated) handles allocation tracking.
    This callback is kept for forward-compatibility with GTK4 >= 4.12. }
  ACtl := TGtk4Widget(Data);

  if not Assigned(ACtl.LCLObject) then exit;
  if not ACtl.CanSendLCLMessage then exit;

  { Get current widget size from GTK4 }
  NewSize.cx := PGtkWidget(AWidget)^.get_allocated_width;
  NewSize.cy := PGtkWidget(AWidget)^.get_allocated_height;

  // do not loop with LCL
  if not (csDesigning in ACtl.LCLObject.ComponentState) then
  begin
    if ACtl.InUpdate then
      exit;
  end;

  if ((NewSize.cx <> ACtl.LCLObject.Width) or (NewSize.cy <> ACtl.LCLObject.Height) or
     ACtl.LCLObject.ClientRectNeedsInterfaceUpdate) then
  begin
    ACtl.LCLObject.DoAdjustClientRectChange;
  end;

  FillChar(Msg{%H-}, SizeOf(Msg), #0);

  Msg.Msg := LM_SIZE;
  { Determine window state for window-type widgets }
  if (wtWindow in ACtl.WidgetType) and Gtk4IsGtkWindow(ACtl.Widget) then
  begin
    if gtk4_window_is_fullscreen(PGtkWindow(ACtl.Widget)) then
      Msg.SizeType := SIZE_FULLSCREEN
    else if PGtkWindow(ACtl.Widget)^.is_maximized then
      Msg.SizeType := SIZE_MAXIMIZED
    else
      Msg.SizeType := SIZE_RESTORED;
  end else
    Msg.SizeType := SIZE_RESTORED;

  Msg.SizeType := Msg.SizeType or Size_SourceIsInterface;

  if ACtl.WidgetType*[wtEntry,wtComboBox,wtScrollBar,wtSpinEdit,wtHintWindow]<>[] then
  begin
    Msg.Width := ACtl.LCLObject.Width;
    Msg.Height := ACtl.LCLObject.Height;
  end else
  if ACtl.WidgetType*[wtWindow,wtDialog,wtGroupBox,
     wtScrollingWin,wtNotebook,wtContainer]<>[] then
  begin
    Msg.Width := Word(NewSize.cx);
    Msg.Height := Word(NewSize.cy);
  end else
  begin
    Msg.Width := ACtl.LCLObject.Width;
    Msg.Height := ACtl.LCLObject.Height;
  end;

  ACtl.DeliverMessage(Msg);
end;

procedure Gtk4WidgetHide({%H-}AWidget: PGtkWidget; AData: gpointer); cdecl;
var
  Msg: TLMShowWindow;
  Gtk4Widget: TGtk4Widget;
begin
  if not Gtk4IsLiveWidgetPointer(AData) then exit;
  Gtk4Widget := TGtk4Widget(AData);
  Gtk4Widget.Visible := False;
  {do not pass message to LCL if LCL setted up control visibility}
  if Gtk4Widget.inUpdate then
    exit;
  FillChar(Msg{%H-}, SizeOf(Msg), #0);

  Msg.Msg := LM_SHOWWINDOW;
  Msg.Show := False;

  Gtk4Widget.DeliverMessage(Msg);
end;

procedure Gtk4WidgetShow({%H-}AWidget: PGtkWidget; AData: gpointer); cdecl;
var
  Msg: TLMShowWindow;
  Gtk4Widget: TGtk4Widget;
begin
  if not Gtk4IsLiveWidgetPointer(AData) then exit;
  Gtk4Widget := TGtk4Widget(AData);
  Gtk4Widget.Visible := True;
  {do not pass message to LCL if LCL setted up control visibility}
  if Gtk4Widget.inUpdate then
    exit;
  FillChar(Msg{%H-}, SizeOf(Msg), #0);

  Msg.Msg := LM_SHOWWINDOW;
  Msg.Show := True;

  Gtk4Widget.DeliverMessage(Msg);
end;

{ GTK4: 'close-request' signal callback replaces 'delete-event'.
  Returns TRUE to prevent default close, FALSE to allow it. }
function Gtk4CloseRequestCB(AWidget: PGtkWindow; AData: gpointer): gboolean; cdecl;
begin
  if AWidget=nil then ;
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then
    Exit(False);
  Result := TGtk4Window(AData).Gtk4CloseQuery;
end;

function GtkModifierStateToShiftState(AState: TGdkModifierType;
    AIsKeyEvent: Boolean): Cardinal;
begin
  Result := 0;
  if GDK_SHIFT_MASK in AState  then
    Result := Result or MK_SHIFT;
  if GDK_CONTROL_MASK in AState  then
    Result := Result or MK_CONTROL;
  if GDK_MOD1_MASK in AState  then
  begin
    if AIsKeyEvent then
      Result := Result or KF_ALTDOWN
    else
      Result := Result or MK_ALT;
  end;
end;

{ TGtk4SplitterSide }

function TGtk4SplitterSide.CreateWidget(const Params: TCreateParams): PGtkWidget;
var
  AOverlay: PGtkOverlay;
begin
  { A pair-splitter side is a plain LCL child container: GtkOverlay with a
    GtkFixed for the LCL-positioned children plus the standard paint area
    (same structure as TGtk4GroupBox minus the frame). The previous side
    wrapper was TGtk4Window, which hard-casts the LCLObject to TCustomForm
    and runs window-only machinery (get_default_size etc.) against a
    non-window widget — the sides never propagated their real size and
    stayed 1x1. }
  FHasPaint := True;
  FWidgetType := [wtWidget, wtContainer];
  FDetachedRef := False;
  AOverlay := PGtkOverlay(gtk4_overlay_new);
  FCentralWidget := TGtkFixed.new;
  gtk4_overlay_set_child(AOverlay, FCentralWidget);
  SetupPaintArea(AOverlay);
  Result := PGtkWidget(AOverlay);
end;

{ Clear this side out of its GtkPaned slot THROUGH the paned API.
  GtkPaned does not null its start_child/end_child pointer when a child is
  unparented externally (gtkpaned.c only clears them in set_start/end_child
  and dispose), so destroying a side with plain unparent left the paned
  holding a dangling child pointer. set_*_child(nil) both unparents and
  nulls the slot; we take over the widget's last reference so the wrapper
  outlives the detach until DestroyWidget (or a re-adoption) releases it. }
procedure TGtk4SplitterSide.DetachFromPaned(APaned: PGtkPaned);
begin
  if (FWidget = nil) or (APaned = nil) then Exit;
  if FDetachedRef then Exit;
  g_object_ref(PGObject(FWidget));
  FDetachedRef := True;
  { NOTE: read the slots with gtk4_paned_get_start/end_child — the legacy
    TGtkPaned.get_child1/get_child2 binding helpers are constant-nil stubs
    (found the hard way: the slot match never fired and the paned kept
    dangling child pointers into its dispose). }
  if gtk4_paned_get_start_child(APaned) = FWidget then
    APaned^.add1(nil)  { gtk_paned_set_start_child(nil) }
  else if gtk4_paned_get_end_child(APaned) = FWidget then
    APaned^.add2(nil)  { gtk_paned_set_end_child(nil) }
  else
  begin
    { not in a slot after all — drop the ref again }
    g_object_unref(PGObject(FWidget));
    FDetachedRef := False;
  end;
end;

{ A paned slot adopted the widget again (AddSide) — the pane now holds its
  own reference, release ours. }
procedure TGtk4SplitterSide.PanedAdopted;
begin
  if FDetachedRef and (FWidget <> nil) and Gtk4IsWidget(FWidget) then
    g_object_unref(PGObject(FWidget));
  FDetachedRef := False;
end;

procedure TGtk4SplitterSide.DestroyWidget;
var
  AParent: PGtkWidget;
begin
  { If we still sit in a GtkPaned slot, clear it through the paned API
    first. This covers destruction paths that never go through the WS
    RemoveSide (e.g. RecreateWnd on SetSplitterType destroys child handles
    directly): a plain unparent leaves paned->start/end_child dangling and
    the paned's own dispose then unparents the finalized child
    (gdb-confirmed "gtk_widget_unparent: assertion GTK_IS_WIDGET failed"
    during the splitter-type recreate). }
  if (not FDetachedRef) and (FWidget <> nil) and FOwnWidget and
     Gtk4IsWidget(FWidget) then
  begin
    AParent := FWidget^.get_parent;
    if (AParent <> nil) and
       g_type_check_instance_is_a(PGTypeInstance(AParent), gtk_paned_get_type) then
      DetachFromPaned(PGtkPaned(AParent));
  end;
  { After DetachFromPaned the widget is normally parentless and we own its
    only reference — the base destroy path's unparent would be a no-op and
    the reference would leak. Release it here instead. Exception: the LCL
    allows reparenting a side to a NON-splitter container (pairsplitter.pas
    SetParent re-adds only when the new parent is a pair splitter) — then
    the widget has a new parent holding its own ref; drop just our survival
    ref and destroy through the normal unparent path so the new parent
    releases it too (codex review finding). }
  if FDetachedRef and (FWidget <> nil) and FOwnWidget and
     Gtk4IsWidget(FWidget) then
  begin
    FDetachedRef := False;
    if FWidget^.get_parent <> nil then
      g_object_unref(PGObject(FWidget))
      { fall through to inherited: unparent from the adopting container }
    else
    begin
      FOwnWidget := False;
      g_signal_handlers_disconnect_matched(PGObject(FWidget),
        [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
      g_object_unref(PGObject(FWidget));
      FWidget := nil;
      Exit;
    end;
  end;
  inherited DestroyWidget;
end;

{ TGtk4Paned }

{ GtkPaned position changed (user drag or programmatic) — the side
  allocations settle during the following layout pass, so read them from
  an idle. }
procedure Gtk4PanedPositionNotifyCB({%H-}AObject: PGObject;
  {%H-}pspec: Pointer; AData: gPointer); cdecl;
begin
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  TGtk4Paned(AData).QueueSyncSides;
end;

function Gtk4PanedSyncIdleCB(AData: gpointer): gboolean; cdecl;
begin
  Result := G_SOURCE_REMOVE_;
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  TGtk4Paned(AData).FSyncIdleId := 0;
  TGtk4Paned(AData).SyncSideSizes;
end;

function TGtk4Paned.CreateWidget(const Params: TCreateParams): PGtkWidget;
const
  ornt:array[TPairSplitterType] of TGtkOrientation=(
    GTK_ORIENTATION_HORIZONTAL,
    GTK_ORIENTATION_VERTICAL
    );
begin
  FSyncIdleId := 0;
  Result:=TGtkPaned.new(ornt[TPairSplitter(Self.LCLObject).SplitterType]);
end;

procedure TGtk4Paned.InitializeWidget;
begin
  inherited InitializeWidget;
  g_signal_connect_data(FWidget, 'notify::position',
    TGCallback(@Gtk4PanedPositionNotifyCB), Self, nil, G_CONNECT_DEFAULT);
end;

procedure TGtk4Paned.DetachEvents;
begin
  if FSyncIdleId <> 0 then
  begin
    g_source_remove(FSyncIdleId);
    FSyncIdleId := 0;
  end;
  inherited DetachEvents;
end;

procedure TGtk4Paned.SetBounds(ALeft, ATop, AWidth, AHeight: integer);
begin
  inherited SetBounds(ALeft, ATop, AWidth, AHeight);
  { Resizing the paned re-allocates both panes }
  QueueSyncSides;
end;

procedure TGtk4Paned.QueueSyncSides;
begin
  if FSyncIdleId <> 0 then Exit;
  FSyncIdleId := g_idle_add(@Gtk4PanedSyncIdleCB, Self);
end;

{ Feed the native pane allocations back into the LCL sides. The LCL has no
  other way to learn GtkPaned's layout: without this both sides stay at
  their 1x1 creation size, so their children never lay out and mouse
  routing into the sides is wrong. Mirrors what WM_SIZE/WM_MOVE deliver on
  win32 when a native splitter moves. }
procedure TGtk4Paned.SyncSideSizes;
var
  Splitter: TCustomPairSplitter;
  i, W, H, X, Y, PanedW, PanedH: Integer;
  SideW: TGtk4Widget;
  SizeMsg: TLMSize;
  MoveMsg: TLMMove;
  ASide: TPairSplitterSide;
begin
  if not IsWidgetOK or not CanSendLCLMessage then Exit;
  if not (LCLObject is TCustomPairSplitter) then Exit;
  Splitter := TCustomPairSplitter(LCLObject);
  PanedW := FWidget^.get_allocated_width;
  PanedH := FWidget^.get_allocated_height;
  for i := 0 to 1 do
  begin
    ASide := Splitter.Sides[i];
    if (ASide = nil) or not ASide.HandleAllocated then Continue;
    SideW := TGtk4Widget(ASide.Handle);
    if (SideW = nil) or not SideW.IsWidgetOK then Continue;
    W := SideW.Widget^.get_allocated_width;
    H := SideW.Widget^.get_allocated_height;
    if (W <= 0) or (H <= 0) then Continue;
    { Pane origins: side 0 at (0,0); side 1 fills the end, so its origin
      is the paned extent minus its own size along the split axis. }
    X := 0; Y := 0;
    if i = 1 then
    begin
      if Splitter.SplitterType = pstHorizontal then
        X := PanedW - W
      else
        Y := PanedH - H;
    end;
    if (ASide.Left <> X) or (ASide.Top <> Y) then
    begin
      FillChar(MoveMsg{%H-}, SizeOf(MoveMsg), 0);
      MoveMsg.Msg := LM_MOVE;
      MoveMsg.MoveType := Move_SourceIsInterface;
      MoveMsg.XPos := SmallInt(X);
      MoveMsg.YPos := SmallInt(Y);
      SideW.DeliverMessage(MoveMsg);
    end;
    if (ASide.Width <> W) or (ASide.Height <> H) then
    begin
      FillChar(SizeMsg{%H-}, SizeOf(SizeMsg), 0);
      SizeMsg.Msg := LM_SIZE;
      SizeMsg.SizeType := SIZE_RESTORED or Size_SourceIsInterface;
      SizeMsg.Width := Word(W);
      SizeMsg.Height := Word(H);
      SideW.DeliverMessage(SizeMsg);
    end;
  end;
end;

{ TGtk4Widget }

function TGtk4Widget.GtkEventMouseEnterLeave(Sender: PGtkWidget; Event: PGdkEvent): Boolean;
  cdecl;
var
  Msg: TLMessage;
  // MouseMsg: TLMMouseMove absolute Msg;
  {$IFDEF GTK4DEBUGCORE}
  MousePos: TPoint;
  {$ENDIF}
begin
  Result := False;
  FillChar(Msg{%H-}, SizeOf(Msg), #0);
  if Event^.type_ = GDK_ENTER_NOTIFY then
    Msg.Msg := LM_MOUSEENTER
  else
    Msg.Msg := LM_MOUSELEAVE;

  { Reset motion dedup on crossing: NotifyApplicationUserInput below cancels
    the hint for non-move messages, so the first motion after (re)entry must
    always be delivered or the hint timer never restarts. }
  FLastMotionValid := False;

  NotifyApplicationUserInput(LCLObject, Msg.Msg);
  Result := DeliverMessage(Msg, True) <> 0;
  {$IFDEF GTK4DEBUGCORE}
  MousePos.X := Round(Event^.crossing.x);
  MousePos.Y := Round(Event^.crossing.y);
  DebugLn('GtkEventMouseEnterLeave: mousePos ',dbgs(MousePos),' Object ',dbgsName(LCLObject),
    ' IsEnter ',dbgs(Event^.type_ = GDK_ENTER_NOTIFY),' Result=',dbgs(Result));
  {$ENDIF}
end;

function TGtk4Widget.GtkEventMouseMove(Sender: PGtkWidget; Event: PGdkEvent
  ): Boolean; cdecl;
var
  Msg: TLMMouseMove;
  MousePos: TPoint;
begin
  Result := False;

  {$IFDEF GTK4DEBUGEVENTS}
  R := GetClientBounds;
  DebugLn(['GtkEventMouseMove: ',dbgsName(LCLObject),' Send=',dbgs(Event^.motion.send_event),
  ' state=',dbgs(event^.motion.state),
  ' x=',dbgs(Round(event^.motion.x)),
  ' y=',dbgs(Round(event^.motion.y)),
  ' x_root=',dbgs(Round(event^.motion.x_root)),
  ' y_root=',dbgs(Round(event^.motion.y_root)),
  ' STOP PROCESSING ? ',dbgs(Event^.motion.send_event = NO_PROPAGATION_TO_PARENT),
  ' GtkBounds ',dbgs(R),' LCLBounds ',dbgs(LCLObject.BoundsRect),' W=',dbgs(LCLObject.Width)]
  );
  {$ENDIF}

  if Event^.motion.send_event = NO_PROPAGATION_TO_PARENT then
    exit;

  FillChar(Msg{%H-}, SizeOf(Msg), #0);

  MousePos.x := Round(Event^.motion.x);
  MousePos.y := Round(Event^.motion.y);

  OffsetMousePos(@MousePos);

  Msg.XPos := SmallInt(MousePos.X);
  Msg.YPos := SmallInt(MousePos.Y);

  { Per-widget dedup of duplicate motion events: skip only when position AND
    modifier/button state are unchanged (state is part of the key so that
    Msg.Keys updates are never lost).  Replaces the GTK2-era guard that
    compared Mouse.CursorPos (screen coords) against widget-local coords —
    a coordinate-space mismatch that discarded all synthetic (warped) motion
    and cost one XQueryPointer round-trip per event. }
  if FLastMotionValid and (MousePos.X = FLastMotionPos.X) and
     (MousePos.Y = FLastMotionPos.Y) and
     (Event^.motion.state = FLastMotionState) then exit;
  FLastMotionPos := MousePos;
  FLastMotionState := Event^.motion.state;
  FLastMotionValid := True;

  Msg.Keys := GdkModifierStateToLCL(Event^.motion.state, False);

  Msg.Msg := LM_MOUSEMOVE;

  NotifyApplicationUserInput(LCLObject, Msg.Msg);
  if Widget^.get_parent <> nil then
    Event^.motion.send_event := NO_PROPAGATION_TO_PARENT;
  DeliverMessage(Msg, True);
end;

function TGtk4Widget.GtkEventPaint(Sender: PGtkWidget; AContext: Pcairo_t
  ): Boolean; cdecl;
var
  Msg: TLMPaint;
  AStruct: TPaintStruct;
  AClipRect: TGdkRectangle;
  localClip:TRect;
  cx1, cy1, cx2, cy2: double;
begin
  Result := False;

  if not FHasPaint then
    exit;

  FillChar(Msg{%H-}, SizeOf(Msg), #0);

  Msg.Msg := LM_PAINT;
  FillChar(AStruct{%H-}, SizeOf(TPaintStruct), 0);
  Msg.PaintStruct := @AStruct;

  with PaintData do
  begin
    if GetContainerWidget = nil then
      PaintWidget := Widget
    else
      PaintWidget := GetContainerWidget;
    ClipRegion := nil;
    { GTK4: gdk_cairo_get_clip_rectangle removed. Use cairo_clip_extents. }
    cairo_clip_extents(AContext, @cx1, @cy1, @cx2, @cy2);
    AClipRect.x := Floor(cx1);
    AClipRect.y := Floor(cy1);
    AClipRect.width := Ceil(cx2) - AClipRect.x;
    AClipRect.height := Ceil(cy2) - AClipRect.y;
    localClip:=RectFromGdkRect(AClipRect);
    ClipRect := @localClip;
  end;

  FCairoContext := AContext;
  Msg.DC := BeginPaint(HWND(Self), AStruct);
  FContext := Msg.DC;

  Msg.PaintStruct^.rcPaint := PaintData.ClipRect^;
  Msg.PaintStruct^.hdc := FContext;

  try
    try
      DoBeforeLCLPaint;
      LCLObject.WindowProc(TLMessage(Msg));
      { Draw software caret on top of LCL content }
      if GTK4WidgetSet <> nil then
        GTK4WidgetSet.DrawCaret(AContext, Self);
    finally
      FCairoContext := nil;
      Fillchar(FPaintData, SizeOf(FPaintData), 0);
      FContext := 0;
      EndPaint(HWND(Self), AStruct);
    end;
  except
    Application.HandleException(nil);
  end;
end;

{ Phase 2 of two-phase designer painting: dispatches LM_PAINT with
  FDesignerDC set so IsDesignerDC returns True. This causes
  DoPaintDesignerItems to run (selection handles, grabbers).
  DoBeforeLCLPaint is NOT called — grid dots from Phase 1 are preserved.
  PaintControls exits early (IsDesignerDC=True → skip child painting). }
procedure TGtk4Widget.GtkEventDesignerPaint(Sender: PGtkWidget; AContext: Pcairo_t);
var
  Msg: TLMPaint;
  AStruct: TPaintStruct;
  AClipRect: TGdkRectangle;
  localClip: TRect;
  cx1, cy1, cx2, cy2: double;
begin
  FillChar(Msg{%H-}, SizeOf(Msg), #0);
  Msg.Msg := LM_PAINT;
  FillChar(AStruct{%H-}, SizeOf(TPaintStruct), 0);
  Msg.PaintStruct := @AStruct;

  with PaintData do
  begin
    if GetContainerWidget = nil then
      PaintWidget := Widget
    else
      PaintWidget := GetContainerWidget;
    ClipRegion := nil;
    cairo_clip_extents(AContext, @cx1, @cy1, @cx2, @cy2);
    AClipRect.x := Floor(cx1);
    AClipRect.y := Floor(cy1);
    AClipRect.width := Ceil(cx2) - AClipRect.x;
    AClipRect.height := Ceil(cy2) - AClipRect.y;
    localClip := RectFromGdkRect(AClipRect);
    ClipRect := @localClip;
  end;

  FCairoContext := AContext;
  Msg.DC := BeginPaint(HWND(Self), AStruct);
  FContext := Msg.DC;
  FDesignerDC := Msg.DC;

  Msg.PaintStruct^.rcPaint := PaintData.ClipRect^;
  Msg.PaintStruct^.hdc := FContext;

  try
    try
      { No DoBeforeLCLPaint — preserve grid dots from Phase 1 }
      LCLObject.WindowProc(TLMessage(Msg));
    finally
      FDesignerDC := 0;
      FCairoContext := nil;
      FillChar(FPaintData, SizeOf(FPaintData), 0);
      FContext := 0;
      EndPaint(HWND(Self), AStruct);
    end;
  except
    Application.HandleException(nil);
  end;
end;

procedure TGtk4Widget.GtkEventFocus(Sender: PGtkWidget; Event: PGdkEvent);
  cdecl;
var
  Msg: TLMessage;
begin
  {$IF DEFINED(GTK4DEBUGEVENTS) OR DEFINED(GTK4DEBUGFOCUS)}
  DebugLn('TGtk4Widget.GtkEventFocus ',dbgsName(LCLObject),' FocusIn ',dbgs(Event^.focus_change.in_ <> 0));
  {$ENDIF}
  { GTK4: IM focus_in/focus_out is handled by GtkEventControllerKey's
    handle_crossing callback. Do NOT call FIMContext^.focus_in/focus_out/reset
    here — double-calling confuses some IM engines (fcitx5-hangul) and can
    cause premature composition commits. Only reset on actual focus-out
    when preedit is active. }
  if (FIMContext <> nil) and (Event^.focus_change.in_ = 0) and FIMPreeditActive then
  begin
    FIMContext^.reset;
    FIMPreeditActive := False;
  end;
  FillChar(Msg{%H-}, SizeOf(Msg), #0);
  if Event^.focus_change.in_ <> 0 then
    Msg.Msg := LM_SETFOCUS
  else
    Msg.Msg := LM_KILLFOCUS;
  DeliverMessage(Msg);
end;

procedure TGtk4Widget.GtkEventDestroy; cdecl;
var
  Msg: TLMessage;
begin
  FillChar(Msg{%H-}, SizeOf(Msg), #0);
  Msg.Msg := LM_DESTROY;
  DeliverMessage(Msg);
  Release;
end;

function TGtk4Widget.IsValidHandle: Boolean;
begin
  Result := Assigned(FWidget) and Gtk4IsWidget(FWidget) and not FWidget^.in_destruction;
end;

function TGtk4Widget.IsWidgetOk: Boolean;
begin
  Result := Gtk4IsWidget(FWidget);
end;

function TGtk4Widget.IsIconic: Boolean;
var
  ASurface: PGdkWindow; { GTK4: GdkWindow = GdkSurface (renamed) }
begin
  Result := False;
  if not IsWidgetOK then Exit;
  { Only toplevel windows (GtkWindow/GtkDialog) implement GtkNative. }
  if not (wtWindow in FWidgetType) and not (wtDialog in FWidgetType) then Exit;
  ASurface := gtk4_native_get_surface(FWidget);
  if ASurface = nil then Exit;
  Result := (gdk4_toplevel_get_state(ASurface) and GDK_TOPLEVEL_STATE_MINIMIZED) <> 0;
end;

function TGtk4Widget.getType: TGType;
begin
  Result := getContainerWidget^.g_type_instance.g_class^.g_type;
end;

function TGtk4Widget.getTypeName: PgChar;
begin
  Result := g_type_name(getType);
end;

procedure TGtk4Widget.lowerWidget;
var
  AParent: PGtkWidget;
begin
  if not IsWidgetOK then Exit;
  AParent := FWidget^.get_parent;
  if AParent <> nil then
    gtk4_widget_insert_before(FWidget, AParent, gtk4_widget_get_first_child(AParent));
end;

procedure TGtk4Widget.raiseWidget;
var
  AParent: PGtkWidget;
begin
  if not IsWidgetOK then Exit;
  AParent := FWidget^.get_parent;
  if AParent <> nil then
    gtk4_widget_insert_after(FWidget, AParent, gtk4_widget_get_last_child(AParent));
end;

procedure TGtk4Widget.stackUnder(AWidget: PGtkWidget);
var
  AParent: PGtkWidget;
begin
  if not IsWidgetOK or (AWidget = nil) then Exit;
  AParent := FWidget^.get_parent;
  if AParent <> nil then
    gtk4_widget_insert_before(FWidget, AParent, AWidget);
end;

function TGtk4Widget.GetCapture: TGtk4Widget;
var
  AHandle: HWND;
begin
  Result := nil;
  { GTK4: gtk_grab_get_current removed. Use our software tracking. }
  if Gtk4CapturedWidget <> nil then
  begin
    AHandle := HwndFromGtkWidget(Gtk4CapturedWidget);
    if AHandle <> 0 then
      Result := TGtk4Widget(AHandle);
  end;
end;

function TGtk4Widget.SetCapture: HWND;
var
  ASeat: PGdkSeat;
  ASurface: PGdkWindow;
  ANative: PGtkWidget;
begin
  Result := HWND(GetCapture);
  { GTK4: gtk_grab_add removed. Track capture in software. }
  Gtk4CapturedWidget := GetContainerWidget;
  { Try native pointer grab via gdk_seat_grab for robust capture }
  if not GdkGrabInit then
    InitGdkSeatGrab;
  if Assigned(GdkpSeatGrab) then
  begin
    ANative := gtk4_widget_get_native(GetContainerWidget);
    if ANative <> nil then
    begin
      ASurface := gtk4_native_get_surface(ANative);
      if ASurface <> nil then
      begin
        ASeat := gdk_display_get_default_seat(gdk_display_get_default);
        if ASeat <> nil then
          GdkpSeatGrab(ASeat, ASurface, GDK_SEAT_CAP_POINTER,
            True, nil, nil, nil, nil);
      end;
    end;
  end;
end;

function TGtk4Widget.GtkEventKey(Sender: PGtkWidget; Event: PGdkEvent; AKeyPress: Boolean;
  AParts: TGtk4KeyParts; AHandled: PBoolean): Boolean;
  cdecl;
const
  CN_KeyDownMsgs: array[Boolean] of UINT = (CN_KEYDOWN, CN_SYSKEYDOWN);
  CN_KeyUpMsgs: array[Boolean] of UINT = (CN_KEYUP, CN_SYSKEYUP);
  LM_KeyDownMsgs: array[Boolean] of UINT = (LM_KEYDOWN, LM_SYSKEYDOWN);
  LM_KeyUpMsgs: array[Boolean] of UINT = (LM_KEYUP, LM_SYSKEYUP);
  CN_CharMsg: array[Boolean] of UINT = (CN_CHAR, CN_SYSCHAR);
  LM_CharMsg: array[Boolean] of UINT = (LM_CHAR, LM_SYSCHAR);
var
  AEvent: TGdkEventKey;
  Msg: TLMKey;
  CharMsg: TLMChar;
  AEventString: String;
  KeyValue, ACharCode: Word;
  LCLModifiers: Word;
  IsSysKey: Boolean;
  UTF8Char: TUTF8Char;
  AChar: Char;
  IsArrowKey: Boolean;
  CNResult: LRESULT;
begin
  Result := False;
  { AHandled reports to a pre-dispatching caller whether the LCL handled or
    zeroed the key in CN_KEYDOWN/LM_KEYDOWN (the entry/memo branches return
    False there so that GTK keeps editing, which hides that outcome). }
  if AHandled <> nil then
    AHandled^ := False;
  AEvent := Event^.key;
  FillChar(Msg{%H-}, SizeOf(Msg), 0);
  AEventString := AEvent.string_;

  if gdk_keyval_is_lower(AEvent.keyval) then
    KeyValue := Word(gdk_keyval_to_upper(AEvent.keyval))
  else
    KeyValue := Word(AEvent.keyval);

  // state=16 = numlock= on.

  LCLModifiers := GtkModifierStateToShiftState(AEvent.state, True);

  if length(AEventString) = 0 then
  begin
    if KeyValue = GDK_KEY_Alt_L then
      LCLModifiers := LCLModifiers or KF_ALTDOWN
    else
    if (KeyValue = GDK_KEY_Control_L) or (KeyValue = GDK_KEY_Control_R)  then
      LCLModifiers := LCLModifiers or MK_CONTROL
    else
    if (KeyValue = GDK_KEY_Shift_L) or (KeyValue = GDK_KEY_Shift_R) then
      LCLModifiers := LCLModifiers or MK_SHIFT;
    // writeln('MODIFIERS BY KEYS ',LCLModifiers);
  end;

  IsSysKey := LCLModifiers and KF_ALTDOWN <> 0;

  { Auto-repeat detection: same key pressed without intervening release.
    The bookkeeping belongs to the key-down part: a char-only call for the
    same event must not be mistaken for a repeat. }
  if kpKeyDown in AParts then
  begin
    if AKeyPress and (FLastKeyVal = KeyValue) and FLastKeyPress then
      LCLModifiers := LCLModifiers or KF_REPEAT;
    FLastKeyVal := KeyValue;
    FLastKeyPress := AKeyPress;
    { the release of the key that closed a combo list: Gtk4PopupKeyDeliverHeld }
    if AKeyPress then
    begin
      if FPopKeyHeld then
        FPopKeyDropUp := AEvent.keyval
      else
        FPopKeyDropUp := 0;
      FPopKeyHeld := False;
    end
    else if (FPopKeyDropUp <> 0) and (FPopKeyDropUp = AEvent.keyval) then
    begin
      FPopKeyDropUp := 0;
      exit;
    end;
  end;

  if not AKeyPress then
    LCLModifiers := LCLModifiers or KF_UP;

  // else
  //  writeln('KeyRelease: ',dbgsName(LCLObject),' Dump state=',AEvent.state,' hwkey=',KeyCode,' keyvalue=',KeyValue,' modifier=',AEvent.Bitfield0.is_modifier);

  { keyval table corrected by the keymap of the hardware key: see
    GdkKeyEventToLCLKey (non-Latin layouts, symbols on the digit row) }
  ACharCode := GdkKeyEventToLCLKey(AEvent.keyval, AEvent.hardware_keycode);
  if KeyValue > VK_UNDEFINED then
    KeyValue := ACharCode; // VK_UNKNOWN;

  { Char-only call: the character block copies Msg.KeyData into the char
    message and TCustomEdit.WMChar reads Ctrl/Alt from it, so supply the
    same KeyData the key-down part would have produced. }
  if not (kpKeyDown in AParts) and (ACharCode <> VK_UNKNOWN) then
  begin
    Msg.CharCode := ACharCode;
    Msg.KeyData := PtrInt((KeyValue shl 16) or (LCLModifiers shl 16) or $0001);
  end;

  if kpKeyDown in AParts then
  begin
  { Tab goes the way of every other key: CN_KEYDOWN (OnKeyDown, the control's
    own KeyDown - a grid with goTabs), then LM_KEYDOWN, where the LCL moves the
    focus (TApplication.DoTabKey) and clears the key unless the control wants
    Tab. Moving the focus here first, without telling the LCL, took Tab away
    from the controls that want it (measured: the grid lost the focus) and
    left OnKeyDown without Tab everywhere. }
  IsArrowKey := (AEventString='') and ((ACharCode = VK_UP) or (ACharCode = VK_DOWN) or (ACharCode = VK_LEFT) or (ACharCode = VK_RIGHT));

  { Keyboard context menu trigger: Menu key or Shift+F10 }
  if AKeyPress and ((ACharCode = VK_APPS) or
     ((ACharCode = VK_F10) and (LCLModifiers and KF_ALTDOWN = 0) and
      (GDK_SHIFT_MASK in AEvent.state))) then
  begin
    if DeliverKeyContextMenu then
    begin
      Result := True;
      Exit;
    end;
    { the handler may have destroyed this wrapper }
    if not CanSendLCLMessage then
      Exit;
  end;

  {$IFDEF GTK4DEBUGKEYPRESS}
  if AKeyPress then
    writeln('EVENT KeyPress: ',dbgsName(LCLObject),' Dump state=',AEvent.state,' keyvalue=',KeyValue,' modifier=',AEvent.Bitfield0.is_modifier,
    ' KeyValue ',KeyValue,' MODIFIERS ',LCLModifiers,' CharCode ',ACharCode,' EAT ',EatArrowKeys(ACharCode))
  else
    writeln('EVENT KeyRelease: ',dbgsName(LCLObject),' Dump state=',AEvent.state,' keyvalue=',KeyValue,' modifier=',AEvent.Bitfield0.is_modifier,
    ' KeyValue ',KeyValue,' MODIFIERS ',LCLModifiers,' CharCode ',ACharCode,
    ' EAT ',EatArrowKeys(ACharCode));
  {$ENDIF}

  if (ACharCode <> VK_UNKNOWN) then
  begin
    if AKeyPress then
      Msg.Msg := CN_KeyDownMsgs[IsSysKey]
    else
      Msg.Msg := CN_KeyUpMsgs[IsSysKey];
    Msg.CharCode := ACharCode;
    Msg.KeyData := PtrInt((KeyValue shl 16) or (LCLModifiers shl 16) or $0001);

    NotifyApplicationUserInput(LCLObject, Msg.Msg);

    if not CanSendLCLMessage then
      exit;

    CNResult := DeliverMessage(Msg, True);
    if AHandled <> nil then
      AHandled^ := (CNResult <> 0) or (Msg.CharCode = VK_UNKNOWN);
    { the handler may have destroyed this wrapper: check before WidgetType }
    if not CanSendLCLMessage then
      exit;
    { Arrow keys: LM_KEYDOWN is where the LCL moves the focus to the next
      control (TApplication.DoArrowKey), so it is sent only by the controls
      that are left with that (ArrowKeysToLCL: the button types, as in qt5).
      The others stop here; the key is then kept from GTK unless the native
      widget moves by it itself (ArrowKeysNative: slider, list, spin button -
      measured: their arrows did nothing). }
    if (CNResult <> 0) or (Msg.CharCode = VK_UNKNOWN) or
       (IsArrowKey and not ArrowKeysToLCL) then
    begin
      {$IFDEF GTK4DEBUGKEYPRESS}
      DebugLn('CN_KeyDownMsgs handled ... exiting');
      {$ENDIF}
      { Tab that the LCL used or cleared stays from GTK also in an entry or a
        memo (measured: a Tab cleared in OnKeyDown still moved the focus of an
        edit and was typed into a memo; qt5 and gtk2 do neither) }
      if AKeyPress and (ACharCode = VK_TAB) then
      exit(True)
      else
      if ([wtEntry,wtMemo] * WidgetType <>[]) then
      exit(false)
      else
      if IsArrowKey and (CNResult = 0) and (Msg.CharCode <> VK_UNKNOWN) and ArrowKeysNative then
      exit(False)
      else
      exit(True);
    end;

    if not CanSendLCLMessage then
      exit;

    if AKeyPress then
      Msg.Msg := LM_KeyDownMsgs[IsSysKey]
    else
      Msg.Msg := LM_KeyUpMsgs[IsSysKey];
    Msg.CharCode := ACharCode;
    Msg.KeyData := PtrInt((KeyValue shl 16) or (LCLModifiers shl 16) or $0001);

    NotifyApplicationUserInput(LCLObject, Msg.Msg);

    if not CanSendLCLMessage then
      exit;

    if ([wtListBox,wtListView,wtEntry,wtMemo] * WidgetType <> []) then
    begin
      { For native input widgets, deliver LM_KeyDown to LCL so OnKeyDown fires,
        but return False so GTK4 also handles native key behavior (selection
        change in TreeView, text input in Entry/Memo, etc.).
        Only consume the event if the LCL explicitly zeroed CharCode. }
      DeliverMessage(Msg, True);
      if not CanSendLCLMessage then exit;
      if Msg.CharCode = 0 then
      begin
        if AHandled <> nil then
          AHandled^ := True;
        exit(True);
      end;
      { Memo WantReturns=False: consume VK_RETURN so GTK4 doesn't insert newline.
        The LCL already received LM_KEYDOWN and dialog key handling will activate
        the default button if applicable. }
      if AKeyPress and (ACharCode = VK_RETURN) and (wtMemo in WidgetType) and
        (Self is TGtk4Memo) and not TGtk4Memo(Self).WantReturns then
        exit(True);
    end
    else
    if (DeliverMessage(Msg, True) <> 0) or (Msg.CharCode = 0) then
    begin
      Result := Msg.CharCode = 0;
      if (AHandled <> nil) and Result then
        AHandled^ := True;
      {$IFDEF GTK4DEBUGKEYPRESS}
      DebugLn('LM_KeyDownMsgs handled ... exiting ',dbgs(ACharCode),' Result=',dbgs(Result),' AKeyPress=',dbgs(AKeyPress));
      {$ENDIF}
      exit;
    end;

    if not CanSendLCLMessage then
      exit;

    { an arrow key the LCL did not use for moving the focus: as before, not
      passed on to GTK (the window would move the focus by its own rules) }
    if IsArrowKey then
      exit(True);

    { Tab with Ctrl or Alt is not the LCL's focus key (DoTabKey leaves it):
      what was done with every Tab before - but not for Ctrl+Tab, which
      moves nothing on qt5 (Gtk4KeyIsCtrlTab) }
    if AKeyPress and (ACharCode = VK_TAB) and
       (AEvent.state * [GDK_CONTROL_MASK, GDK_MOD1_MASK] <> []) then
    begin
      if Sender^.is_focus and (GDK_MOD1_MASK in AEvent.state) then
        Self.LCLObject.SelectNext(Self.LCLObject,true,true);
      exit(False);
    end;

  end;
  end; { kpKeyDown }

  if (kpChar in AParts) and AKeyPress and (length(AEventString) > 0) and
    { Do not send UTF8KeyPress for non-character control keys (F1-F12,
      Insert, Delete, Home, End, etc.) — same as Qt5. Enter/Return/Backspace
      are allowed through since they are meaningful character input. }
    not ((ACharCode >= VK_PRIOR) and (ACharCode <= VK_DOWN)) and  // PgUp..Arrow
    not ((ACharCode >= VK_INSERT) and (ACharCode <= VK_DELETE)) and // Ins, Del
    not ((ACharCode >= VK_F1) and (ACharCode <= VK_F24)) then     // F1..F24
  begin
    UTF8Char := AEventString;
    Result := LCLObject.IntfUTF8KeyPress(UTF8Char, 1, IsSysKey);

    if not CanSendLCLMessage then
      exit;

    if Result then
    begin
      {$IFDEF GTK4DEBUGKEYPRESS}
      DebugLn('LCLObject.IntfUTF8KeyPress handled ... exiting');
      {$ENDIF}
      exit;
    end;

    // create the CN_CHAR / CN_SYSCHAR message
    FillChar(CharMsg{%H-}, SizeOf(CharMsg), 0);
    CharMsg.Msg := CN_CharMsg[IsSysKey];
    CharMsg.KeyData := Msg.KeyData;
    AChar := AEventString[1];
    CharMsg.CharCode := Word(AChar);
    NotifyApplicationUserInput(LCLObject, CharMsg.Msg);

    if not CanSendLCLMessage then
      exit;

    Result := (DeliverMessage(CharMsg, True) <> 0) or (CharMsg.CharCode = VK_UNKNOWN);

    if not CanSendLCLMessage then
      exit;

    if Result then
    begin
      {$IFDEF GTK4DEBUGKEYPRESS}
      DebugLn('CN_CharMsg handled ... exiting');
      {$ENDIF}
      exit;
    end;

    //Send a LM_(SYS)CHAR
    CharMsg.Msg := LM_CharMsg[IsSysKey];

    NotifyApplicationUserInput(LCLObject, CharMsg.Msg);

    if not CanSendLCLMessage then
      exit;

    CNResult := DeliverMessage(CharMsg, True);

    if not CanSendLCLMessage then
      exit;

    { H11: a letter the LCL took as the shortcut of a button or a label does
      not look for a row as well (TypeAheadKey) }
    if (CNResult <> 0) and (AHandled <> nil) and ([wtListBox, wtListView] * WidgetType <> []) then
      AHandled^ := True;

    { Memo: this bubble delivery runs BEFORE the GtkTextView inserts the key
      (empirically verified), and an OnKeyPress handler may have REPLACED the
      character (DoKeyPress writes the changed char back into CharCode). The
      view will still insert the ORIGINAL key, so record the replacement for
      the memo's buffer insert-text handler to apply. Enter maps #13 <-> the
      "\n" the buffer actually inserts. Consumption needs nothing here (a
      consumed char already exited above, claiming the event). }
    if (wtMemo in WidgetType) and (Self is TGtk4Memo)
       and (CharMsg.CharCode <> VK_UNKNOWN)
       and (Char(CharMsg.CharCode) <> AChar) then
    begin
      if AChar = #13 then
        TGtk4Memo(Self).FBubbleReplaceFrom := #10
      else
        TGtk4Memo(Self).FBubbleReplaceFrom := AChar;
      if Char(CharMsg.CharCode) = #13 then
        TGtk4Memo(Self).FBubbleReplaceTo := #10
      else
        TGtk4Memo(Self).FBubbleReplaceTo := Char(CharMsg.CharCode);
      TGtk4Memo(Self).FBubbleReplacePending := True;
    end;
  end;
  if AKeyPress and (kpKeyDown in AParts) then
  begin
    {$IFDEF GTK4DEBUGKEYPRESS}
    if Msg.CharCode in FKeysToEat then
    begin
      DebugLn('EVENT: ******* KeyPress charcode is in keys to eat (FKeysToEat), charcode=',dbgs(Msg.CharCode));
    end;
    {$ENDIF}
    Result := Msg.CharCode in FKeysToEat;
  end;
end;

function TGtk4Widget.GtkEventMouse(Sender: PGtkWidget; Event: PGdkEvent): Boolean;
  cdecl;
var
  Msg: TLMMouse;
  MousePos: TPoint;
  MButton: guint;
  PopupPos: TPoint;
  PopupToplevel: PGtkWidget;
  PopupOrigX, PopupOrigY: LongInt;
  PopupSurfX, PopupSurfY: Double;
  IsDown: Boolean;
  LazButton: Byte;
  BtnKey: PtrInt;
  CtxParent: TWinControl;
  CtxWidget: TGtk4Widget;
  CtxMsg: TLMContextMenu;
  EvTime: guint32;
  CtxAtPress, CtxMark: Boolean;
begin
  Result := False;
  {$IF DEFINED(GTK4DEBUGEVENTS) OR DEFINED(GTK4DEBUGMOUSE)}
  DebugLn('TGtk4Widget.GtkEventMouse ',dbgsName(LCLObject),
    ' propagate=',dbgs(not (Event^.button.send_event = NO_PROPAGATION_TO_PARENT)));
  {$ENDIF}
  if Event^.button.send_event = NO_PROPAGATION_TO_PARENT then
    exit;

  FillChar(Msg{%H-}, SizeOf(Msg), #0);

  MousePos.x := Round(Event^.button.x);
  MousePos.y := Round(Event^.button.y);
  { Same client transform as GtkEventMouseMove: without it a press inside a
    GroupBox (frame title) or a form with a menu bar was reported one inset
    (24px) below the matching motion/ClientToScreen coordinates. }
  OffsetMousePos(@MousePos);

  Msg.Keys := GdkModifierStateToLCL(Event^.button.state, False);

  Msg.XPos := SmallInt(MousePos.X);
  Msg.YPos := SmallInt(MousePos.Y);

  MButton := Event^.button.button;
  IsDown := Event^.type_ <> GDK_BUTTON_RELEASE;

  { GDK button -> LCL button of CheckMouseButtonDownUp (1 left, 2 right,
    3 middle, 4/5 extra) and its MK_ flag. Other buttons (tilt wheel ...)
    have no LCL message. }
  case MButton of
    GTK4_LEFT_BUTTON:   begin LazButton := 1; BtnKey := MK_LBUTTON; end;
    GTK4_RIGHT_BUTTON:  begin LazButton := 2; BtnKey := MK_RBUTTON; end;
    GTK4_MIDDLE_BUTTON: begin LazButton := 3; BtnKey := MK_MBUTTON; end;
    GTK4_XBUTTON1:      begin LazButton := 4; BtnKey := MK_XBUTTON1; end;
    GTK4_XBUTTON2:      begin LazButton := 5; BtnKey := MK_XBUTTON2; end;
  else
    begin
      if IsDown then
        Gtk4LastMouse.WinHandle := 0;   { any other button ends a click sequence }
      exit;
    end;
  end;

  { GDK's button state is the state BEFORE the event: a press lacks the pressed
    button, a release still has the released one. LCL (as qt5/gtk2 deliver it):
    the pressed button is in Keys, the released left/right/middle button is not
    (other buttons still held stay); an extra button is named in both, the
    message has no other way to tell X1 from X2. }
  if IsDown then
    Msg.Keys := Msg.Keys or BtnKey
  else
  begin
    Msg.Keys := GdkModifierStateToLCL(Event^.button.state - Gtk4ButtonMaskOf(MButton), False);
    if LazButton >= 4 then
      Msg.Keys := Msg.Keys or BtnKey;
  end;

  { Message kind and click count from the LCL's common rule, the one qt5 and
    gtk2 use: same control, same button, within GetDoubleClickTime and 3
    pixels; csDoubleClicks/csTripleClicks/csQuadClicks of the control decide
    whether the 2nd/3rd/4th click is a multi click or a plain one. }
  if IsDown then
  begin
    { "In time" by the event times (see Gtk4LastPressTime): the helper compares
      its own clock with LastMouse.Time, so that field is set to "now" when the
      two presses were close enough and no sequence-breaking press lay between
      them, and to 0 (never in time) otherwise. }
    EvTime := Event^.button.time;
    if Gtk4LastPressValid and
       (guint32(EvTime - Gtk4LastPressTime) <= guint32(GetDoubleClickTime)) and
       not (Gtk4ClickBreakValid and
            (guint32(Gtk4ClickBreakTime - Gtk4LastPressTime) <= guint32(EvTime - Gtk4LastPressTime))) then
      Gtk4LastMouse.Time := GetTickCount64
    else
      Gtk4LastMouse.Time := 0;
    Gtk4LastPressTime := EvTime;
    Gtk4LastPressValid := True;
  end;
  { The helper wants the position in SCREEN coordinates (it looks the target
    control up with ScreenToClient to read its ControlStyle, and compares the
    position with the previous click). qt5 and gtk2 pass client coordinates,
    which makes the style lookup depend on where the window is on the screen
    (measured: msgmatrix mouse U2b/U2c). }
  Msg.Msg := CheckMouseButtonDownUp(TLCLHandle(Self), LCLObject, Gtk4LastMouse,
    LCLObject.ClientToScreen(MousePos), LazButton, IsDown);
  case Gtk4LastMouse.ClickCount of
    2: Msg.Keys := Msg.Keys or MK_DOUBLECLICK;
    3: Msg.Keys := Msg.Keys or MK_TRIPLECLICK;
    4: Msg.Keys := Msg.Keys or MK_QUADCLICK;
  end;

  {$IF DEFINED(GTK4DEBUGEVENTS) OR DEFINED(GTK4DEBUGMOUSE)}
  DebugLn('TGtk4Widget.GtkEventMouse ',dbgsName(LCLObject),
    ' msg=',dbgs(msg.Msg), ' point=',dbgs(Msg.XPos),',',dbgs(Msg.YPos));
  {$ENDIF}
  NotifyApplicationUserInput(LCLObject, Msg.Msg);
  Event^.button.send_event := NO_PROPAGATION_TO_PARENT;

  { taken before the handler runs: a handler that runs a message loop gets
    the next queued event delivered, which sets the mark again }
  CtxMark := FCtxMenuAtPress;
  FCtxMenuAtPress := False;
  Result := DeliverMessage(Msg, True) <> 0;
  { The LM_*DOWN/*UP delivery above runs user code that may free this wrapper
    (e.g. a windowed control freed from its own OnClick — the release path
    below would then run LM_CONTEXTMENU/LM_CLICKED against a dangling Self).
    The live-widget registry outlives us, so a pointer-value check is safe. }
  if not Gtk4IsLiveWidgetPointer(Pointer(Self)) then
    Exit;
  { An edit control with a context menu of its own (Gtk4EditHasOwnContextMenu):
    LM_CONTEXTMENU goes with the right press that was kept from GTK. }
  CtxAtPress := False;
  if IsDown and (MButton = 3) then
  begin
    CtxAtPress := CtxMark;
    FCtxMenuSent := CtxAtPress;
    if not (csDesigning in LCLObject.ComponentState) then
    begin
      { reports the selection to the program: Self may be gone after it }
      RightPressSelect(Msg.XPos, Msg.YPos);
      if not Gtk4IsLiveWidgetPointer(Pointer(Self)) then
        Exit;
    end;
  end;
  if (Event^.type_ = GDK_BUTTON_RELEASE) or CtxAtPress then
  begin
    { WM semantics (win32, and what SynEdit expects): the button DOWN and UP
      are always delivered, and LM_CONTEXTMENU follows AFTER the right
      button release.  Sending it before/instead of RBUTTONDOWN starves
      controls that open their menu from a mouse action (SynEdit's
      emcContextMenu is bound to right-button cdUp) and their duplicate
      guard (FInMouseClickEvent in DoContextPopup) then suppresses the
      generic TControl.WMContextMenu fallback as well. }
    if CtxAtPress or ((Msg.Msg = LM_RBUTTONUP) and not FCtxMenuSent) then
    begin
      { LM_CONTEXTMENU carries SCREEN coordinates (TControl.WMContextMenu
        does ScreenToClient on them).  The synthesized x_root/y_root are
        only window-CONTENT-relative in this backend — add the toplevel's
        screen origin (no-op fallback on Wayland). }
      PopupPos := Point(Round(Event^.button.x_root), Round(Event^.button.y_root));
      PopupToplevel := FWidget;
      while gtk_widget_get_parent(PopupToplevel) <> nil do
        PopupToplevel := gtk_widget_get_parent(PopupToplevel);
      if Gtk4X11GetWindowOrigin(PopupToplevel, PopupOrigX, PopupOrigY) then
      begin
        PopupSurfX := 0;
        PopupSurfY := 0;
        gtk4_native_get_surface_transform(PopupToplevel, @PopupSurfX, @PopupSurfY);
        Inc(PopupPos.X, PopupOrigX + Round(PopupSurfX));
        Inc(PopupPos.Y, PopupOrigY + Round(PopupSurfY));
      end;
      { a context-menu message of its own: in a copy of the mouse message the
        Keys would be read as hWnd and the Result of the button-up handler as
        "already handled" }
      FillChar(CtxMsg{%H-}, SizeOf(CtxMsg), 0);
      CtxMsg.Msg := LM_CONTEXTMENU;
      CtxMsg.hWnd := HWND(Self);
      CtxMsg.XPos := SmallInt(PopupPos.X);
      CtxMsg.YPos := SmallInt(PopupPos.Y);
      Result := DeliverMessage(CtxMsg, True) <> 0;
      { A context menu nobody handled is offered to the parents, nearest first,
        until one handles it (OnContextPopup setting Handled, or a PopupMenu):
        gtk2 walks the widget parents (DeliverContextMenuMessage), qt5 lets Qt
        propagate the ignored event. Not from an entry or a memo - they show
        GTK's own menu (measured: qt5/gtk2 do not ask the parents there either)
        - and not in design mode. Every wrapper is checked against the live
        registry: a handler may free controls. }
      if (not Result) and Gtk4IsLiveWidgetPointer(Pointer(Self)) and
         ([wtEntry, wtMemo] * WidgetType = []) and
         not (csDesigning in LCLObject.ComponentState) then
      begin
        CtxParent := LCLObject.Parent;
        while (not Result) and (CtxParent <> nil) and CtxParent.HandleAllocated do
        begin
          CtxWidget := TGtk4Widget(CtxParent.Handle);
          if not Gtk4IsLiveWidgetPointer(Pointer(CtxWidget)) then break;
          CtxMsg.hWnd := HWND(CtxWidget);
          CtxMsg.Result := 0;
          Result := CtxWidget.DeliverMessage(CtxMsg, True) <> 0;
          if not Gtk4IsLiveWidgetPointer(Pointer(CtxWidget)) then break;
          CtxParent := CtxWidget.LCLObject.Parent;
        end;
      end;
      if not Gtk4IsLiveWidgetPointer(Pointer(Self)) then
        Exit;
    end;
    if CtxAtPress then
    begin
      { nobody handled it (OnContextPopup left Handled False and there is no
        PopupMenu, or its AutoPopup is off): GTK's menu after all }
      if not Result then
        Gtk4PopupNativeTextMenu(Self);
      Exit;
    end;
    if Msg.Msg = LM_RBUTTONUP then
      FCtxMenuSent := False;
    { a TButtonControl is clicked by GTK's own signal (see Gtk4LegacyEventCB);
      in design mode the designer takes the mouse messages as before }
    if (LCLObject is TButtonControl) and
       not (csDesigning in LCLObject.ComponentState) then
      Exit;
    Msg.Msg := LM_CLICKED;
    DeliverMessage(Msg, True);
  end;
end;

{ LM_CONTEXTMENU of the keyboard (position -1,-1: the LCL places the menu at
  the control); True when a handler took it }
function TGtk4Widget.DeliverKeyContextMenu: Boolean;
var
  MsgPopup: TLMContextMenu;
begin
  FillChar(MsgPopup{%H-}, SizeOf(MsgPopup), 0);
  MsgPopup.Msg := LM_CONTEXTMENU;
  MsgPopup.hWnd := HWND(Self);
  MsgPopup.XPos := -1;
  MsgPopup.YPos := -1;
  Result := DeliverMessage(MsgPopup, True) <> 0;
end;

function TGtk4Widget.GetVisible: Boolean;
begin
  { Avoid querying gtk_widget_get_visible on potentially stale widget pointers.
    Keep visibility state from show/hide/SetVisible transitions. }
  Result := Assigned(FWidget) and FVisibleState;
end;

procedure TGtk4Widget.SetEnabled(AValue: Boolean);
begin
  if IsWidgetOK then
    FWidget^.set_sensitive(AValue);
end;

procedure TGtk4Widget.ApplyWidgetCss(const ACss: String);

  { GTK4: gtk_style_context_add_provider is per-widget only — CSS does NOT
    cascade to child widgets (e.g., GtkEntry's internal GtkText).
    Recursively add the same provider to all descendants so font/color
    settings propagate to internal child widgets. }
  procedure AddProviderToChildren(AWidget: PGtkWidget; AProvider: PGtkStyleProvider);
  var
    Child: PGtkWidget;
    ChildCtx: PGtkStyleContext;
    LCLChild: gpointer;
  begin
    Child := gtk4_widget_get_first_child(AWidget);
    while Child <> nil do
    begin
      { not into the controls of the LCL inside this one: they have a font and
        colours of their own (a check box without underline got the underline of
        its group box) }
      LCLChild := g_object_get_data(PGObject(Child), 'lclwidget');
      if (LCLChild = nil) or (LCLChild = gpointer(Self)) or not Gtk4IsLiveWidgetPointer(LCLChild) then
      begin
        ChildCtx := Child^.get_style_context;
        if ChildCtx <> nil then
          ChildCtx^.add_provider(AProvider, GTK_STYLE_PROVIDER_PRIORITY_APPLICATION);
        AddProviderToChildren(Child, AProvider);
      end;
      Child := gtk4_widget_get_next_sibling(Child);
    end;
  end;

var
  AContext: PGtkStyleContext;
  CssData: String;
  ContainerWidget: PGtkWidget;
begin
  if not IsWidgetOK then Exit;
  ContainerWidget := GetContainerWidget;
  AContext := ContainerWidget^.get_style_context;
  if AContext = nil then Exit;
  if FWidgetCssProvider = nil then
  begin
    FWidgetCssProvider := gtk_css_provider_new;
    AContext^.add_provider(PGtkStyleProvider(FWidgetCssProvider),
      GTK_STYLE_PROVIDER_PRIORITY_APPLICATION);
    { Propagate to all current children (e.g., GtkEntry → GtkText) }
    AddProviderToChildren(ContainerWidget, PGtkStyleProvider(FWidgetCssProvider));
  end;
  if ACss = '' then
    CssData := '* {}'
  else
    CssData := ACss;
  gtk_css_provider_load_from_data(FWidgetCssProvider, PgChar(CssData), -1, nil);
end;

procedure TGtk4Widget.SetFont(AValue: PPangoFontDescription);
var
  AFamily: Pgchar;
  ASize: gint;
  AWeight: TPangoWeight;
  AStyle: TPangoStyle;
  ASizePt: Double;
begin
  if AValue = nil then Exit;
  AFamily := pango_font_description_get_family(AValue);
  ASize := pango_font_description_get_size(AValue);
  AWeight := pango_font_description_get_weight(AValue);
  AStyle := pango_font_description_get_style(AValue);

  if ASize > 0 then
    ASizePt := ASize / PANGO_SCALE
  else
    ASizePt := 10;

  FWidgetCssFont := '';
  if AFamily <> nil then
    FWidgetCssFont := FWidgetCssFont + 'font-family: "' + String(AFamily) + '"; ';
  { GTK4: pango_context_get_font_description returns absolute (pixel) sizes
    for entry/combo widgets (CSS-resolved), but point sizes for others.
    Use 'px' for absolute sizes, 'pt' for point sizes in the CSS output. }
  if pango_font_description_get_size_is_absolute(AValue) then
    FWidgetCssFont := FWidgetCssFont + Format('font-size: %.1fpx; ', [ASizePt])
  else
    FWidgetCssFont := FWidgetCssFont + Format('font-size: %.1fpt; ', [ASizePt]);
  if AWeight >= PANGO_WEIGHT_BOLD then
    FWidgetCssFont := FWidgetCssFont + 'font-weight: bold; '
  else
    FWidgetCssFont := FWidgetCssFont + 'font-weight: normal; ';
  if AStyle = PANGO_STYLE_ITALIC then
    FWidgetCssFont := FWidgetCssFont + 'font-style: italic; '
  else if AStyle = PANGO_STYLE_OBLIQUE then
    FWidgetCssFont := FWidgetCssFont + 'font-style: oblique; '
  else
    FWidgetCssFont := FWidgetCssFont + 'font-style: normal; ';
  { fsUnderline / fsStrikeOut of the LCL font (SetLclFont); a Pango font
    description has no place for them. }
  FWidgetCssFont := FWidgetCssFont + FLclFontDecoration;

  ApplyWidgetCss('* { ' + FWidgetCssFont + FWidgetCssFgColor + FWidgetCssBgColor + FWidgetCssBorder + '}');
end;

procedure TGtk4Widget.SetFontColor(AValue: TColor);
var
  R, G, B: Byte;
begin
  if AValue = clDefault then
    FWidgetCssFgColor := ''
  else begin
    AValue := ColorToRGB(AValue);
    R := AValue and $FF;
    G := (AValue shr 8) and $FF;
    B := (AValue shr 16) and $FF;
    FWidgetCssFgColor := Format('color: rgb(%d,%d,%d); ', [R, G, B]);
  end;
  ApplyWidgetCss('* { ' + FWidgetCssFont + FWidgetCssFgColor + FWidgetCssBgColor + FWidgetCssBorder + '}');
end;

procedure TGtk4Widget.SetColor(AValue: TColor);
var
  R, G, B: Byte;
begin
  if AValue = clDefault then
    FWidgetCssBgColor := ''
  else begin
    AValue := ColorToRGB(AValue);
    R := AValue and $FF;
    G := (AValue shr 8) and $FF;
    B := (AValue shr 16) and $FF;
    FWidgetCssBgColor := Format('background-color: rgb(%d,%d,%d); ', [R, G, B]);
  end;
  ApplyWidgetCss('* { ' + FWidgetCssFont + FWidgetCssFgColor + FWidgetCssBgColor + FWidgetCssBorder + '}');
end;

procedure TGtk4Widget.SetBorderStyle(AValue: TBorderStyle);
begin
  case AValue of
    bsSingle:
      FWidgetCssBorder := 'border: 1px solid; ';
    bsNone:
      FWidgetCssBorder := 'border: none; ';
  else
    FWidgetCssBorder := '';
  end;
  ApplyWidgetCss('* { ' + FWidgetCssFont + FWidgetCssFgColor + FWidgetCssBgColor + FWidgetCssBorder + '}');
end;

function TGtk4Widget.GetStyleContext: PGtkStyleContext;
begin
  Result := nil;
  if IsWidgetOK then
    Result := GetContainerWidget^.get_style_context;
end;

function TGtk4Widget.GetFont: PPangoFontDescription;
var
  AContext: PPangoContext;
begin
  Result := nil;
  if IsWidgetOK then
  begin
    AContext := GetContainerWidget^.get_pango_context;
    Result := pango_context_get_font_description(AContext);
  end;
end;

function TGtk4Widget.CanSendLCLMessage: Boolean;
begin
  { Avoid calling Gtk type checks from late callbacks during teardown.
    A live wrapper + non-nil widget/object is sufficient for message gating. }
  Result := Gtk4IsLiveWidgetPointer(Self) and (FWidget <> nil) and (LCLObject <> nil);
end;

function TGtk4Widget.GetCairoContext: Pcairo_t;
begin
  Result := FCairoContext;
end;

function TGtk4Widget.GetEnabled: Boolean;
begin
  Result := False;
  if IsWidgetOK then
    Result := FWidget^.get_sensitive;
end;

function TGtk4Widget.GetFontColor: TColor;
var
  AStyle: PGtkStyleContext;
  AGdkRGBA: TGdkRGBA;
begin
  Result := clDefault;
  { GTK4: get_background_color removed. Return white as default. }
  if IsWidgetOK then
  begin
    AStyle := GetStyleContext;
    if AStyle=nil then ;
    AGdkRGBA.red := 1.0; AGdkRGBA.green := 1.0; AGdkRGBA.blue := 1.0; AGdkRGBA.alpha := 1.0;
    Result := TGdkRGBAToTColor(AGdkRGBA);
  end;
end;

function TGtk4Widget.GetColor: TColor;
var
  AStyle: PGtkStyleContext;
  AColor: TGdkRGBA;
begin
  Result := clDefault;
  { GTK4: get_background_color removed. Return white as default. }
  if IsWidgetOK then
  begin
    AStyle := GetStyleContext;
    if AStyle=nil then ;
    AColor.red := 1.0; AColor.green := 1.0; AColor.blue := 1.0; AColor.alpha := 1.0;
    Result := TGdkRGBAToTColor(AColor);
  end;
end;

procedure TGtk4Widget.SetStyleContext(AValue: PGtkStyleContext);
begin
  { GTK4: gtk_widget_set_style() was removed. Style is controlled via
    CSS classes and providers. This setter is intentionally a no-op. }
end;

class procedure TGtk4Widget.destroy_event(widget: PGtkWidget; data: gpointer); cdecl;
var
  AObj: TGtk4Widget;
begin
  { During application teardown, GTK can emit destroy notifications after LCL
    wrapper finalization. Only touch callback data while the wrapper is still
    tracked as a live object, and only for its own widget instance. }
  if Gtk4IsLiveWidgetPointer(data) then
  begin
    AObj := TGtk4Widget(data);
    if AObj.FWidget = widget then
    begin
      AObj.FVisibleState := False;
      AObj.FWidget := nil;
    end;
  end;
  { Avoid touching object data on teardown: GTK may emit destroy notifications
    after wrapper/object lifetimes diverge, which can trigger G_IS_OBJECT
    criticals in shutdown paths. }
  if widget <> nil then ;
end;

function TGtk4Widget.getText: String;
begin
  Result := fText; // default text storage
end;

procedure TGtk4Widget.setText(const AValue: String);
begin
  fText:=AValue;
end;

procedure TGtk4Widget.SetVisible(AValue: Boolean);
begin
  FVisibleState := AValue;
  if IsWidgetOK then
    FWidget^.set_visible(AValue);
end;

function TGtk4Widget.QueryInterface(constref iid: TGuid; out obj): LongInt; {$IFDEF WINDOWS}stdcall{$ELSE}cdecl{$ENDIF};
begin
  if GetInterface(iid, obj) then
    Result := 0
  else
    Result := E_NOINTERFACE;
end;

function TGtk4Widget._AddRef: LongInt; {$IFDEF WINDOWS}stdcall{$ELSE}cdecl{$ENDIF};
begin
  Result := -1; // no ref counting
end;

function TGtk4Widget._Release: LongInt; {$IFDEF WINDOWS}stdcall{$ELSE}cdecl{$ENDIF};
begin
  Result := -1;
end;

function TGtk4Widget.KeyControllerUsesIM: Boolean;
begin
  Result := True;
end;

function TGtk4Widget.EatArrowKeys(const AKey: Word): Boolean;
begin
  Result := AKey in [VK_LEFT, VK_UP, VK_RIGHT, VK_DOWN];
end;

{ see GtkEventKey: the native widget moves by the arrow keys itself }
function TGtk4Widget.ArrowKeysNative: Boolean;
begin
  Result := False;
end;

{ see GtkEventKey: the LCL moves the focus by the arrow keys }
function TGtk4Widget.ArrowKeysToLCL: Boolean;
begin
  Result := False;
end;

function TGtk4Widget.HasKeyCapture: Boolean;
begin
  Result := False;
end;

{ True: the CAPTURE controller gives the LCL the key-down part only
  (CN_KEYDOWN, LM_KEYDOWN) and the key goes on to the input method of the
  BUBBLE controller, which makes the character of it. }
function TGtk4Widget.KeyDownBeforeIM: Boolean;
begin
  Result := False;
end;

function TGtk4Widget.WantsKeyAtCapture(keyval: guint; state: TGdkModifierType): Boolean;
begin
  Result := False;
end;

function TGtk4Widget.KeyLeftByLCL(AVK: Word; state: TGdkModifierType): Boolean;
begin
  Result := False;
end;

function TGtk4Widget.TypeAheadKey(keyval: guint; state: TGdkModifierType): Boolean;
begin
  Result := False;
end;

{ the text of item APos that TypeAheadFind compares with; AModel is the
  GtkStringList of the items }
function TGtk4Widget.TypeAheadText(AModel: Pointer; APos: guint): string;
var
  P: Pgchar;
begin
  Result := '';
  P := gtk4_string_list_get_string(PGtkStringList(AModel), APos);
  if P <> nil then
    Result := StrPas(P);
end;

{ H9: the right button went down at X, Y (client coordinates) }
procedure TGtk4Widget.RightPressSelect(X, Y: Integer);
begin
end;

{ N-290: the search of a list by the characters typed, by the rules measured
  on qt5 (QAbstractItemView::keyboardSearch):
  - characters typed within 400 ms of each other add up to one search text
    ('t', 'h' finds "three"); a later one starts a new text;
  - the item has to begin with the text, upper and lower case alike;
  - a new text is looked for behind the current item, a longer one from the
    current item on (it may still fit); the search wraps around;
  - nothing found: nothing happens, the text stays ('t', 't' is "tt").
  AModel is the GtkStringList of the items. False when the key is not a
  character (Ctrl/Alt held, Space, a control code): the key is not taken.
  True with AFound = GTK_INVALID_LIST_POSITION: taken, nothing found. }
function TGtk4Widget.TypeAheadFind(AModel: Pointer; ACurrent: guint; keyval: guint;
  state: TGdkModifierType; out AFound: guint): Boolean;
var
  U: guint32;
  Ch, Key, S: string;
  Tick: QWord;
  Skip, Same: Boolean;
  N, Start, i, Pos: guint;
  j: Integer;
begin
  Result := False;
  AFound := GTK_INVALID_LIST_POSITION;
  if state * [GDK_CONTROL_MASK, GDK_MOD1_MASK] <> [] then Exit;
  { 0 for a key that is no character, also above $FFFF (only the Unicode
    keysyms $01xxxxxx give one there) }
  U := gdk_keyval_to_unicode(keyval);
  if (U <= 32) or (U = 127) then Exit;
  Ch := UnicodeToUTF8(U);
  if Ch = '' then Exit;
  Result := True;
  Tick := GetTickCount64;
  if (FTypeAhead = '') or (Tick - FTypeAheadTick > 400) then
  begin
    FTypeAhead := Ch;
    Skip := True;
  end
  else
  begin
    FTypeAhead := FTypeAhead + Ch;
    { the same key again and again: on from the next item }
    Same := Length(FTypeAhead) mod Length(Ch) = 0;
    j := 1;
    while Same and (j <= Length(FTypeAhead)) do
    begin
      Same := Copy(FTypeAhead, j, Length(Ch)) = Ch;
      Inc(j, Length(Ch));
    end;
    Skip := Same;
  end;
  FTypeAheadTick := Tick;
  if AModel = nil then Exit;
  N := g_list_model_get_n_items(PGListModel(AModel));
  if N = 0 then Exit;
  if (ACurrent = GTK_INVALID_LIST_POSITION) or (ACurrent >= N) then
    Start := 0
  else if Skip then
    Start := (ACurrent + 1) mod N
  else
    Start := ACurrent;
  Key := UTF8LowerCase(FTypeAhead);
  for i := 0 to N - 1 do
  begin
    Pos := (Start + i) mod N;
    S := UTF8LowerCase(TypeAheadText(AModel, Pos));
    if (Length(S) >= Length(Key)) and (CompareByte(S[1], Key[1], Length(Key)) = 0) then
    begin
      AFound := Pos;
      Exit;
    end;
  end;
end;

function TGtk4Widget.GetContext: HDC;
begin
  Result := FContext;
end;

function TGtk4Widget.CreateWidget(const Params: TCreateParams): PGtkWidget;
begin
  Result := PGtkWidget(TGtkWidget.newv(32, 0 ,nil));
end;

function TGtk4Widget.GetWidget:PGtkWidget;
begin
  if not Assigned(fWidget) then
    Self.InitializeWidget;
  Result:=fWidget;
end;

procedure Gtk4SilentLogHandler({%H-}log_domain: Pgchar;
  {%H-}log_level: TGLogLevelFlags; {%H-}message_: Pgchar;
  {%H-}user_data: gpointer); cdecl;
begin
  { Suppress GLib/GTK CRITICAL messages during gtk_window_destroy cascade.
    The GTK4 dispose cascade can trigger g_object_unref/g_signal_handler_disconnect
    on already-finalized sibling GObjects — cosmetic and harmless. }
end;

procedure TGtk4Widget.DestroyWidget;
var
  OldHandler: TGLogFunc;
begin
  if (FWidget <> nil) and FOwnWidget then
  begin
    fOwnWidget:=false;
    { Validate with Gtk4IsWidget: during shutdown the GObject may already be
      finalized (NULL class pointer) — matches GTK2 GTK_IS_OBJECT pattern. }
    if Gtk4IsWidget(FWidget) then
    begin
      g_signal_handlers_disconnect_matched(PGObject(FWidget),
        [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
      { GTK4: gtk_widget_destroy was removed.
        Toplevel windows must use gtk_window_destroy.
        Non-toplevel widgets use gtk_widget_unparent. }
      if Gtk4IsGtkWindow(PGObject(FWidget)) then
      begin
        { Suppress GLib CRITICAL messages during the brief gtk_window_destroy.
          The dispose cascade may g_object_unref/g_signal_handler_disconnect
          on already-finalized sibling GObjects — cosmetic, not real errors. }
        OldHandler := g_log_set_default_handler(@Gtk4SilentLogHandler, nil);
        try
          gtk4_window_destroy(PGtkWindow(FWidget));
        finally
          g_log_set_default_handler(OldHandler, nil);
        end;
      end
      else
        FWidget^.destroy_;
    end;
  end;
  FWidget := nil;
end;

procedure TGtk4Widget.DoBeforeLCLPaint;
begin
  //
end;

constructor TGtk4Widget.Create(const AWinControl: TWinControl;
  const AParams: TCreateParams);
begin
  inherited Create;

  FContext := 0;
  FHasPaint := False;
  FVisibleState := False;
  FWidget := nil;
  FOwner := nil;
  FCentralWidget := nil;
  FOwnWidget := True;

  FProps := nil;
  LCLObject := AWinControl;
  FKeysToEat := [VK_TAB, VK_RETURN, VK_ESCAPE];

  FParams := AParams;
  Gtk4RegisterLiveWidget(Self);
  InitializeWidget;
end;

constructor TGtk4Widget.CreateFrom(const AWinControl: TWinControl;
  AWidget: PGtkWidget);
begin
  inherited Create;
  FContext := 0;
  FHasPaint := False;
  FVisibleState := False;
  FWidget := nil;
  FOwner := nil;
  FCentralWidget := nil;
  FOwnWidget := False;

  FProps := nil;
  LCLObject := AWinControl;
  FWidget := AWidget;
  FVisibleState := AWidget <> nil;
  Gtk4RegisterLiveWidget(Self);
  if FWidget <> nil then
    g_signal_connect_data(FWidget, 'destroy', TGCallback(@TGtk4Widget.destroy_event), Self, nil, G_CONNECT_DEFAULT);
  // FKeysToEat := [VK_TAB, VK_RETURN, VK_ESCAPE];
end;

{ A control whose handle was made in a parent that is on the screen has a
  visible widget at once (InitializeWidget). Hidden again before the LCL showed
  it - made and hidden inside DisableAlign - it gets no ShowHide: Showing was
  False and stays False. Looked at once, before the next frame is drawn. It
  cannot be made hidden instead: GTK measures a hidden widget as 0, and an
  AutoSize control is measured before it is shown. }
function Gtk4HiddenBeforeShownIdleCB(AData: gpointer): gboolean; cdecl;
var
  AWin: TGtk4Widget;
begin
  Result := G_SOURCE_REMOVE_;
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  AWin := TGtk4Widget(AData);
  if not AWin.CanSendLCLMessage or not AWin.IsWidgetOK then Exit;
  if not AWin.LCLObject.HandleAllocated
  or (TGtk4Widget(AWin.LCLObject.Handle) <> AWin) then Exit;
  if AWin.LCLObject.IsControlVisible or AWin.LCLObject.Showing
  or not AWin.Visible then Exit;
  { as in Gtk4HideInvisibleChildren: no LM_SHOWWINDOW }
  AWin.BeginUpdate;
  AWin.Visible := False;
  AWin.EndUpdate;
end;

procedure TGtk4Widget.InitializeWidget;
var
  ARect: TGdkRectangle;
  i: TGtkStateType;
  AController: PGtkEventController;
begin
  FFocusableByMouse := False;
  FCentralWidget := nil;
  FCairoContext := nil;
  FContext := 0;
  FEnterLeaveTime := 0;

  FWidgetType := [wtWidget];
  FWidget := CreateWidget(FParams);
  FVisibleState := FWidget <> nil;

  if not (wtWindow in FWidgetType) then
  begin
    { GTK4: show_all removed. Use show (children are visible by default in GTK4). }
    FWidget^.show;
    { A handle can be created for a control that must stay invisible —
      TRadioGroup calls HandleNeeded on its Visible=False HiddenRadioButton,
      and LCL sends no ShowHide for a control whose showing state never
      changes. GTK4 widgets default to visible, so without this the hidden
      helper painted over the first radio item (runtime-measured). Only the
      control's OWN visible flag matters here (IsControlVisible) — the
      parent-chain check (HandleObjectShouldBeVisible) is False for every
      child created before the form is shown and hiding those caused
      0-size gtk_widget_measure criticals during the pre-show layout. }
    if Assigned(LCLObject) and not LCLObject.IsControlVisible then
    begin
      FWidget^.hide;
      FVisibleState := False;
    end
    else if Assigned(LCLObject) and (LCLObject.Parent <> nil)
    and LCLObject.Parent.Showing and not (Self is TGtk4Page) then
      g_idle_add_full(G_PRIORITY_HIGH_IDLE, @Gtk4HiddenBeforeShownIdleCB, Self, nil);
    with ARect do
    begin
      x := LCLObject.Left;
      y := LCLObject.Top;
      width := LCLObject.Width;
      height := LCLObject.Height;
    end;
    { Not a notebook page: its size is the notebook's (TGtk4WSCustomPage.SetBounds
      does nothing), so this request would never change again - and a page that
      asks for more than the notebook has is centred by GtkStack
      (gtk_stack_size_allocate): after the notebook was made narrower the page
      content was shifted left by half the difference and cut (measured). }
    if not (Self is TGtk4Page) then
      FWidget^.set_size_request(ARect.width, ARect.height);

    UpdateWidgetConstraints;
  end;
  LCLIntf.SetProp(HWND(Self),'lclwidget',Self);

  { GTK4: set_events removed (events are implicit). 'event' signal removed.
    get_background_color removed. 'draw' and 'scroll-event' signals removed.
    Event controllers replace signal-based event handling. }

  g_signal_connect_data(FWidget, 'destroy', TGCallback(@TGtk4Widget.destroy_event), Self, nil, G_CONNECT_DEFAULT);

  { Initialize RGBA arrays to sensible defaults (get_background_color removed in GTK4) }
  for i := GTK_STATE_NORMAL to GTK_STATE_INSENSITIVE do
  begin
    with FWidgetRGBA[i] do
    begin
      R := 1.0; G := 1.0; B := 1.0; Alpha := 1.0;
    end;
    FCentralWidgetRGBA[i] := FWidgetRGBA[i];
  end;

  g_signal_connect_data(FWidget,'hide', TGCallback(@Gtk4WidgetHide), Self, nil, G_CONNECT_DEFAULT);
  g_signal_connect_data(FWidget,'show', TGCallback(@Gtk4WidgetShow), Self, nil, G_CONNECT_DEFAULT);
  g_signal_connect_data(FWidget,'map', TGCallback(@Gtk4MapWidget), Self, nil, G_CONNECT_DEFAULT);
  { notify::width/height: only works in GTK4 >= 4.12, kept for forward compat }
  g_signal_connect_data(FWidget, 'notify::width', TGCallback(@Gtk4WidgetSizeChanged), Self, nil, G_CONNECT_DEFAULT);
  g_signal_connect_data(FWidget, 'notify::height', TGCallback(@Gtk4WidgetSizeChanged), Self, nil, G_CONNECT_DEFAULT);

  { GTK4 Event Controllers — replace the old 'event' signal }

  { Key events — attached to GetContainerWidget (the focus target).
    GTK2 connects key-press-event to the inner Client widget (GtkFixed),
    not the outer GtkScrolledWindow.  GTK4 must do the same: if the key
    controller sits on GtkScrolledWindow while focus is on a descendant
    GtkFixed, GtkScrolledWindow's built-in shortcut controller runs first
    and steals navigation keys.  Also, GtkEventControllerKey.handle_crossing
    only sets is_focus=True when new_target equals the controller's widget,
    so IM focus_in is never called when the controller is on a parent. }
  { Design-mode key interception — CAPTURE phase, fires before native
    GtkEntry/GtkText editing. No-op at runtime (see Gtk4DesignKeyPressedCB).
    For toplevel forms the controller goes on the WINDOW widget, not the
    inner GtkFixed: GTK4 dispatches keys along root->focus-widget only,
    and after selecting a component the focus widget is the form's
    GtkScrolledWindow — an ANCESTOR of the fixed — so a fixed-attached
    controller never sees the key (Del could not delete components).
    On the window it is the outermost capture controller and consumes
    design keys once, before any per-child design controller. }
  AController := gtk4_event_controller_key_new;
  gtk_event_controller_set_propagation_phase(AController, GTK_PHASE_CAPTURE);
  g_signal_connect_data(AController, 'key-pressed', TGCallback(@Gtk4DesignKeyPressedCB), Self, nil, G_CONNECT_DEFAULT);
  if wtWindow in FWidgetType then
    gtk4_widget_add_controller(FWidget, AController)
  else
    gtk4_widget_add_controller(GetContainerWidget, AController);

  AController := gtk4_event_controller_key_new;
  g_signal_connect_data(AController, 'key-pressed', TGCallback(@Gtk4KeyPressedCB), Self, nil, G_CONNECT_DEFAULT);
  g_signal_connect_data(AController, 'key-released', TGCallback(@Gtk4KeyReleasedCB), Self, nil, G_CONNECT_DEFAULT);
  g_signal_connect_data(AController, 'im-update', TGCallback(@Gtk4IMUpdateCB), Self, nil, G_CONNECT_DEFAULT);
  { IME: Connect input method context for non-native-text widgets.
    GtkEntry/GtkTextView have their own built-in IMContext. }
  if (FWidgetType * [wtEntry, wtMemo] = []) and KeyControllerUsesIM then
  begin
    FIMContext := PGtkIMContext(gtk_im_multicontext_new);
    if FIMContext <> nil then
    begin
      FIMKeyCtl := PGtkEventController(AController);
      PGtkEventControllerKey(AController)^.set_im_context(FIMContext);
      g_signal_connect_data(FIMContext, 'commit',
        TGCallback(@Gtk4IMCommitCB), Self, nil, G_CONNECT_DEFAULT);
      g_signal_connect_data(FIMContext, 'preedit-start',
        TGCallback(@Gtk4IMPreeditStartCB), Self, nil, G_CONNECT_DEFAULT);
      g_signal_connect_data(FIMContext, 'preedit-end',
        TGCallback(@Gtk4IMPreeditEndCB), Self, nil, G_CONNECT_DEFAULT);
      g_signal_connect_data(FIMContext, 'preedit-changed',
        TGCallback(@Gtk4IMPreeditChangedCB), Self, nil, G_CONNECT_DEFAULT);
    end;
  end;
  gtk4_widget_add_controller(GetContainerWidget, AController);

  if HasKeyCapture then
  begin
    AController := gtk4_event_controller_key_new;
    gtk_event_controller_set_propagation_phase(AController, GTK_PHASE_CAPTURE);
    g_signal_connect_data(AController, 'key-pressed', TGCallback(@Gtk4KeyCapturePressedCB), Self, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(AController, 'key-released', TGCallback(@Gtk4KeyCaptureReleasedCB), Self, nil, G_CONNECT_DEFAULT);
    FKeyCaptureCtl := PGtkEventController(g_object_ref(PGObject(AController)));
    gtk4_widget_add_controller(GetContainerWidget, AController);
  end;

  { Set client_widget on the IM context. Called here (early) for immediate
    setup, and again in Gtk4MapWidget (deferred) when widget is realized.
    GtkIMMulticontext checks client_widget==widget and returns early on
    duplicate calls. Without client_widget, the delegate IM (ibus/fcitx5)
    operates in degraded mode — Korean Hangul composition fails. }
  if FIMContext <> nil then
    gtk4_im_context_set_client_widget(FIMContext, GetContainerWidget);

  { A form with NO focusable control keeps focus on the window/scrolled-window,
    which are not descendants of the GtkFixed above, so the container key
    controller never dispatches and Form.OnKeyDown/KeyPreview was lost. Add a
    second, bare controller on the WINDOW for that case; when a child control
    has focus, the Gtk4FormKeyBelongsToChild guard inside the callbacks
    suppresses this controller's bubbled duplicate. NOTE: this is an ADDITIONAL
    controller with no IM context — RELOCATING the container controller (which
    carries the IM context) to the window was tried and caused hangs on
    control-less forms; do not retry that. }
  if wtWindow in FWidgetType then
  begin
    AController := gtk4_event_controller_key_new;
    g_signal_connect_data(AController, 'key-pressed', TGCallback(@Gtk4KeyPressedCB), Self, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(AController, 'key-released', TGCallback(@Gtk4KeyReleasedCB), Self, nil, G_CONNECT_DEFAULT);
    gtk4_widget_add_controller(FWidget, AController);
  end;

  { Legacy event controller for mouse events (click, motion, enter/leave).
    Handles all mouse-related events via the opaque GdkEvent accessors.
    GestureClick doesn't work reliably on GtkWindow with child widgets. }
  AController := gtk4_event_controller_legacy_new;
  gtk_event_controller_set_propagation_phase(AController, GTK_PHASE_CAPTURE);
  g_signal_connect_data(AController, 'event', TGCallback(@Gtk4LegacyEventCB), Self, nil, G_CONNECT_DEFAULT);
  gtk4_widget_add_controller(FWidget, AController);

  { Focus — on GetContainerWidget, matching the key controller.
    For widgets with FCentralWidget (e.g. TGtk4CustomControl backed by
    GtkScrolledWindow), focus enter/leave must track the inner content
    widget, not the outer scroll container. }
  AController := gtk4_event_controller_focus_new;
  g_signal_connect_data(AController, 'enter', TGCallback(@Gtk4FocusEnterCB), Self, nil, G_CONNECT_DEFAULT);
  g_signal_connect_data(AController, 'leave', TGCallback(@Gtk4FocusLeaveCB), Self, nil, G_CONNECT_DEFAULT);
  gtk4_widget_add_controller(GetContainerWidget, AController);

  { Scroll — on container widget (both vertical and horizontal) }
  AController := gtk4_event_controller_scroll_new(
    [GTK_EVENT_CONTROLLER_SCROLL_VERTICAL, GTK_EVENT_CONTROLLER_SCROLL_HORIZONTAL,
     GTK_EVENT_CONTROLLER_SCROLL_DISCRETE]);
  g_signal_connect_data(AController, 'scroll', TGCallback(@Gtk4ScrollCB), Self, nil, G_CONNECT_DEFAULT);
  gtk4_widget_add_controller(GetContainerWidget, AController);
end;


procedure TGtk4Widget.UpdateWidgetConstraints;
var mh,nh,mw,nw:gint;
    oldW, oldH: gint;
begin
  // some GTK4 widgets may report unacceptable for LCL values
  // i.e. GtkEntry have 152px minimal and natural width
  // this has to be handled in specific classes
  { GTK4: get_preferred_width/height removed. Use gtk_widget_measure instead.
    Temporarily clear size_request so gtk_widget_measure returns the true
    intrinsic minimum, not the inflated value from set_size_request.
    Use SetInterfaceConstraints (not Constraints.MinHeight) so we only set
    the interface-level floor, leaving the user-level constraint untouched. }
  fWidget^.get_size_request(@oldW, @oldH);
  fWidget^.set_size_request(-1, -1);

  gtk4_widget_measure(fWidget, GTK_ORIENTATION_VERTICAL, -1, @mh, @nh, nil, nil);
  gtk4_widget_measure(fWidget, GTK_ORIENTATION_HORIZONTAL, -1, @mw, @nw, nil, nil);

  fWidget^.set_size_request(oldW, oldH);

  LCLObject.Constraints.SetInterfaceConstraints(mw, mh, 0, 0);
end;

procedure TGtk4Widget.DeInitializeWidget;
begin
  DetachEvents;
  DestroyWidget;
end;

procedure TGtk4Widget.DetachEvents;
begin
  { Disconnect 'commit' signal from FIMContext (PGtkIMContext) — a standalone
    GObject not in the widget hierarchy. Without this, the callback fires with
    stale Self during widget destruction. Also unref to prevent memory leak. }
  if FIMContext <> nil then
  begin
    g_signal_handlers_disconnect_matched(PGObject(FIMContext),
      [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
    g_object_unref(PGObject(FIMContext));
    FIMContext := nil;
  end;
  { the CAPTURE key controller's callbacks carry Self }
  if FKeyCaptureCtl <> nil then
  begin
    g_signal_handlers_disconnect_matched(PGObject(FKeyCaptureCtl),
      [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
    g_object_unref(PGObject(FKeyCaptureCtl));
    FKeyCaptureCtl := nil;
  end;
  ComposeKeyForget;
  if FCapturedKeyEv <> nil then
  begin
    gdk4_event_unref(FCapturedKeyEv);
    FCapturedKeyEv := nil;
  end;
  if FPopKeyIdle <> 0 then
  begin
    g_source_remove(FPopKeyIdle);
    FPopKeyIdle := 0;
  end;
  { the key event remembered as delivered to this control: see
    Gtk4KeyNoteDelivered }
  if Gtk4KeyDelivered.Target = Pointer(Self) then
    Gtk4KeyForgetDelivered;
  SetLength(FCapturePressed, 0);
end;

procedure TGtk4Widget.RecreateWidget;
begin

end;

procedure TGtk4Widget.DestroyNotify(AWidget: PGtkWidget);
begin

end;

destructor TGtk4Widget.Destroy;
begin
  { If this widget owns the caret, stop the blink timer and clear the handle
    to prevent the timer callback from accessing freed memory. }
  if GTK4WidgetSet <> nil then
    GTK4WidgetSet.DestroyCaret(HWND(Self));
  if Gtk4CurrentFocusCtl = Self then
    Gtk4CurrentFocusCtl := nil;
  if Gtk4DeactivateCheckWin = Self then
    Gtk4CancelDeactivateCheck;
  if Gtk4ToggleFlushWidget = Self then
    Gtk4ToggleFlushWidget := nil;
  { the capture is kept as a bare widget pointer }
  if (Gtk4CapturedWidget <> nil)
     and ((Gtk4CapturedWidget = FWidget) or (Gtk4CapturedWidget = FCentralWidget)) then
    Gtk4CapturedWidget := nil;
  Gtk4UnregisterLiveWidget(Self);
  DeInitializeWidget;
  inherited Destroy;
end;

function TGtk4Widget.CanFocus: Boolean;
begin
  Result := False;
  if IsWidgetOK then
    Result := FWidget^.can_focus or GetContainerWidget^.can_focus;
end;

function TGtk4Widget.GetFocusableByMouse: Boolean;
begin
  Result := FFocusableByMouse;
end;

function TGtk4Widget.getClientOffset: TPoint;
var
  dx, dy: double;
  ABounds: graphene_rect_t;
begin
  { Offset of the client (container/central) widget's origin within the outer
    FWidget — subtracted from a widget-local mouse point to get client coords.

    The old computation mixed FWidget.get_allocation / getClientBounds, whose
    Left/Top are the widget's PARENT-relative POSITION, not an inner-vs-outer
    offset. For a widget allocated away from its parent origin AND having a
    separate central widget (e.g. a TPanel at x=267 in the IDE options dialog)
    that leaked the 267px position into the offset, so EVERY mouse coordinate
    delivered to that widget was shifted by 267. It stayed invisible because
    such panels are usually ancestors with no mouse handler and the actual
    target (deepest widget) was unaffected — but DragManager aggregates the
    ClientToScreen of every control the motion reaches, so the shifted ancestor
    value jumped past the drag threshold and a plain click reordered the palette
    page list. translate_coordinates gives the true inner-vs-outer offset
    (0 for a plain panel, the border for bordered widgets) unambiguously. }
  Result := Point(0, 0);
  if not IsWidgetOk then
    exit;
  if (Widget = GetClientOriginWidget) and (Self is TGtk4NoteBook) then
    exit; { its client area is the page; the tab bar has its own conversion }
  if Widget = GetClientOriginWidget then
  begin
    { No separate client widget: the LCL client area is the whole widget
      (its border box), but GTK counts widget coordinates from the content
      box, inside the CSS border and padding (a button: 17,5). Without this
      the mouse coordinates and ClientToScreen of buttons, edits, static
      texts and track bars were short by that inset (qt5, gtk2: 0,0). }
    ABounds.origin.x := 0;
    ABounds.origin.y := 0;
    if gtk4_widget_compute_bounds(Widget, Widget, @ABounds) then
      Result := Point(Round(ABounds.origin.x), Round(ABounds.origin.y));
    exit;
  end;
  { Origin = GetClientOriginWidget: the viewport for scrolled containers, so the
    offset no longer carries the scroll position (see GetClientOriginWidget). }
  if gtk4_widget_translate_coordinates(GetClientOriginWidget, Widget, 0, 0, @dx, @dy) then
    Result := Point(Round(dx), Round(dy));
end;

function TGtk4Widget.getWidgetPos: TPoint;
var
  Allocation: TGtkAllocation;
begin
  Result := Point(0, 0);
  if IsWidgetOk then
  begin
    FWidget^.get_allocation(@Allocation);
    Result := Point(Allocation.X, Allocation.Y);
  end;
end;

procedure TGtk4Widget.OffsetMousePos(APoint: PPoint);
begin
  with getClientOffset do
  begin
    dec(APoint^.x, x);
    dec(APoint^.y, y);
  end;
end;

function TGtk4Widget.GetClientAreaOffset: TPoint;
begin
  { Offset from the widget's top-left to its client-area origin. Must equal
    getClientOffset — the same value OffsetMousePos SUBTRACTS from an incoming
    mouse point — so that ClientToScreen (which ADDS this) and ScreenToClient
    (which SUBTRACTS it) form an exact inverse of the mouse-input path. When the
    client area is inset within FWidget (e.g. a GroupBox's frame title, ~26px),
    returning (0,0) here left ClientToScreen short by that inset: a groupbox
    ancestor then reported a screen position one title-height off, which during
    an LCL drag crossed the threshold and spuriously reordered a list. This
    matches qt5, whose ClientToScreen maps through GetContainerWidget
    (QWidget_mapToGlobal(GetContainerWidget,...)) — i.e. from the client-area
    origin — so the inset is inherently included. Widgets with no separate
    central widget yield (0,0); TGtk4Window/TGtk4NoteBook override this for the
    menu-bar / tab overhead. }
  Result := getClientOffset;
end;

function TGtk4Widget.ClientToScreen(var P: TPoint): boolean;
var
  dx, dy: double;
  SurfX, SurfY: double;
  w, parentW: PgtkWidget;
  WinX, WinY: LongInt;
begin
  Result := False;
  if not IsWidgetOk then
    exit;

  { GTK4: GdkWindow removed. Use gtk_widget_translate_coordinates to convert
    from widget coords to toplevel GtkWindow coords (content-relative).
    Then add:
      1. CSD surface transform (offset from X11 window to content area)
      2. X11 window origin (offset from root to X11 window)
    to get absolute screen coordinates.
    On Wayland, Gtk4X11GetWindowOrigin returns False — fallback to
    toplevel-relative (popup positioning uses set_transient_for). }
  w := fWidget;
  repeat
    parentW := gtk_widget_get_parent(w);
    if parentW <> nil then
      w := parentW;
  until parentW = nil;

  if gtk4_widget_translate_coordinates(fWidget, w, P.X, P.Y, @dx, @dy) then
  begin
    if (Abs(dx) > GTK4_COORD_SANITY_LIMIT) or (Abs(dy) > GTK4_COORD_SANITY_LIMIT) then
      Exit(False);
    P.X := Round(dx);
    P.Y := Round(dy);

    if Gtk4X11GetWindowOrigin(w, WinX, WinY) then
    begin
      { CSD surface transform: X11 window includes shadow/decoration area.
        gtk4_native_get_surface_transform gives the offset from X11 window
        edge to the content area. Content-relative + this offset + X11 origin
        = screen-absolute. }
      SurfX := 0;
      SurfY := 0;
      gtk4_native_get_surface_transform(w, @SurfX, @SurfY);
      Inc(P.X, WinX + Round(SurfX));
      Inc(P.Y, WinY + Round(SurfY));
    end;

    { The LCL client area may start below non-client elements (form menu
      bar, notebook tab bar).  ClientToScreen(0,0) must return the origin
      of that area, or ScreenToClient-based hit tests (hints, drag targets)
      land above the real client content and miss every child. }
    with GetClientAreaOffset do
    begin
      Inc(P.X, X);
      Inc(P.Y, Y);
    end;

    Result := True;
  end;
end;

function TGtk4Widget.BoxOriginToScreen(out P: TPoint): Boolean;
var
  AOffset: TPoint;
  ABounds: graphene_rect_t;
begin
  { Where the border box of the widget is on the screen. ClientToScreen
    gives the client origin: take the client offset off again and go from
    the content box (where GTK counts from) to the border box. }
  P := Point(0, 0);
  Result := ClientToScreen(P);
  if not Result then
    Exit;
  AOffset := GetClientAreaOffset;
  ABounds.origin.x := 0;
  ABounds.origin.y := 0;
  if not gtk4_widget_compute_bounds(fWidget, fWidget, @ABounds) then
  begin
    ABounds.origin.x := 0;
    ABounds.origin.y := 0;
  end;
  P.X := P.X - AOffset.X + Round(ABounds.origin.x);
  P.Y := P.Y - AOffset.Y + Round(ABounds.origin.y);
end;

function TGtk4Widget.ScreenToClient(var P: TPoint): Integer;
var
  dx, dy: double;
  SurfX, SurfY: double;
  w, parentW: PgtkWidget;
  WinX, WinY: LongInt;
begin
  { GTK4: inverse of ClientToScreen — translate from screen to widget coords.
    First subtract X11 origin + CSD surface transform, then translate from
    toplevel content to widget. }
  Result := -1;
  if not IsWidgetOk then
    exit;

  w := fWidget;
  repeat
    parentW := gtk_widget_get_parent(w);
    if parentW <> nil then
      w := parentW;
  until parentW = nil;

  { Subtract X11 window origin + CSD surface transform }
  if Gtk4X11GetWindowOrigin(w, WinX, WinY) then
  begin
    SurfX := 0;
    SurfY := 0;
    gtk4_native_get_surface_transform(w, @SurfX, @SurfY);
    Dec(P.X, WinX + Round(SurfX));
    Dec(P.Y, WinY + Round(SurfY));
  end;

  if gtk4_widget_translate_coordinates(w, fWidget, P.X, P.Y, @dx, @dy) then
  begin
    if (Abs(dx) > GTK4_COORD_SANITY_LIMIT) or (Abs(dy) > GTK4_COORD_SANITY_LIMIT) then
      Exit(-1);
    P.X := Round(dx);
    P.Y := Round(dy);
    { Inverse of the ClientToScreen client-area adjustment. }
    with GetClientAreaOffset do
    begin
      Dec(P.X, X);
      Dec(P.Y, Y);
    end;
    Result := 0;
  end;
end;

function TGtk4Widget.DeliverMessage(var Msg; const AIsInputEvent: Boolean
  ): LRESULT;
begin
  Result := LRESULT(AIsInputEvent);
  if LCLObject = nil then
    Exit;
  try
    if LCLObject.HandleAllocated then
    begin
      LCLObject.WindowProc(TLMessage(Msg));
      Result := TLMessage(Msg).Result;
    end;
  except
    Application.HandleException(nil);
  end;
end;

function TGtk4Widget.getClientRect: TRect;
var
  AAlloc: TGtkAllocation;
  AOverlay: PGtkWidget;
begin
  //writeln('GetClientRect ',LCLObject.Name,':',LCLObject.Name);
  Result := LCLObject.BoundsRect;
  if not IsWidgetOK then
    exit;
  if GetContainerWidget^.get_realized then
  begin
    GetContainerWidget^.get_allocation(@AAlloc);
    Result := Rect(AAlloc.x, AAlloc.y, AAlloc.width + AAlloc.x,AAlloc.height + AAlloc.y);
  end
  else
  begin
    { The central GtkFixed can report unrealized/0x0 even after the control is
      shown (it caches natural sizes); its overlay parent carries the real
      content allocation, which a GtkFrame insets for its border+label — so a
      groupbox client rect reflects the caption. Fall back to the overlay, then
      to FWidget. }
    AOverlay := gtk_widget_get_parent(GetContainerWidget);
    if (AOverlay <> nil) and (AOverlay <> FWidget) and AOverlay^.get_realized then
    begin
      AOverlay^.get_allocation(@AAlloc);
      if (AAlloc.width > 0) and (AAlloc.height > 0) then
        Result := Rect(AAlloc.x, AAlloc.y, AAlloc.width + AAlloc.x, AAlloc.height + AAlloc.y);
    end
    else if FWidget^.get_realized then
    begin
      FWidget^.get_allocation(@AAlloc);
      Result := Rect(AAlloc.x, AAlloc.y, AAlloc.width + AAlloc.x,AAlloc.height + AAlloc.y);
    end;
  end;
  Types.OffsetRect(Result, -Result.Left, -Result.Top);
end;

function TGtk4Widget.getClientBounds: TRect;
var
  AAlloc: TGtkAllocation;
begin
  { The client bounds is the inner content rectangle in the control's OWN
    coordinate space: Left/Top are the content-area offset (a border/margin,
    normally 0), NOT the widget's parent-relative position. LCL subtracts
    Left/Top from mouse coordinates (TWinControl.IsControlMouseMsg) and shifts
    the paint DC origin by them, so returning the allocation's x/y (the widget's
    position within its parent, e.g. 267 for a panel in the Options dialog) used
    to corrupt every mapped mouse coordinate and child paint origin. Match the
    qt5 semantics (QWidget_contentsRect: 0-based) — keep the size, zero the
    origin. }
  Result := Rect(0, 0, 0, 0);
  if IsWidgetOk then
  begin
    if FWidget^.get_realized then
    begin
      FWidget^.get_allocation(@AAlloc);
      Result := Rect(0, 0, AAlloc.width, AAlloc.height);
    end else
    if GetContainerWidget^.get_realized then
    begin
      GetContainerWidget^.get_allocation(@AAlloc);
      Result := Rect(0, 0, AAlloc.width, AAlloc.height);
    end;
  end;
end;

procedure TGtk4Widget.SetBounds(ALeft,ATop,AWidth,AHeight:integer);
var
  ARect: TGdkRectangle;
  Alloc: TGtkAllocation;
  AMinSize, ANaturalSize: gint;
begin
  if (Widget=nil) then
    exit;

  ARect.x := ALeft;
  ARect.y := ATop;
  ARect.width := AWidth;
  ARect.Height := AHeight;
  with Alloc do
  begin
    x := ALeft;
    y := ATop;
    width := AWidth;
    height := AHeight;
  end;

  if Self is TGtk4Button then
  begin
    AWidth:=Max(1,AWidth-4);
    AHeight:=Max(1,AHeight-4);
  end;

  BeginUpdate;
  try
    { GTK4: get_preferred_width/height removed. Use gtk_widget_measure. }
    gtk4_widget_measure(Widget, GTK_ORIENTATION_HORIZONTAL, -1, @AMinSize, @ANaturalSize, nil, nil);
    gtk4_widget_measure(Widget, GTK_ORIENTATION_VERTICAL, -1, @AMinSize, @ANaturalSize, nil, nil);

    Widget^.set_size_request(AWidth,AHeight);

    { GTK4: size_allocate now requires baseline param (-1 = no baseline) }
    gtk4_widget_size_allocate(Widget, @ARect, -1);

    { GTK4: GtkOverlay does not always propagate allocation to overlay children
      (e.g. when inside a GtkFixed that caches natural sizes). Explicitly allocate
      FPaintArea and FCentralWidget so they match the widget's dimensions.
      Without this, a GtkFixed (FCentralWidget) inside a GtkOverlay may retain
      a stale 0x0 allocation, causing all its children to be clipped invisible. }
    Alloc.x := 0;
    Alloc.y := 0;
    Alloc.width := AWidth;
    Alloc.height := AHeight;
    if Assigned(FCentralWidget) and (FCentralWidget <> FWidget)
       and not (LCLObject is TCustomGroupBox)
       and not (wtScrollingWin in FWidgetType) then
    begin
      { Only use size_allocate, not set_size_request, because set_size_request
        would affect gtk4_widget_measure results in preferredSize, preventing
        AutoSize from computing the correct intrinsic content size.

        Skipped for a groupbox: forcing the fixed to the full outer size would
        override the GtkFrame's inset (border+label) and make children cover the
        label / the client rect ignore the caption. The fixed instead fills its
        overlay via set_h/vexpand (SetupPaintArea), so GtkOverlay allocates it to
        the frame's actual content area as the layout settles.

        Skipped for scrolling widgets (wtScrollingWin: TCustomControl/TScrollBox
        with the tagged scroll GtkFixed, and Memo/ListBox/ListView whose central
        widget is the GtkScrolledWindow's scrollable child): the scrolled window
        chain owns that allocation. For the scroll GtkFixed the right size is the
        CONTENT size that SetScrollInfo pushes via set_size_request (GtkViewport
        allocates the GtkOverlay/GtkFixed at MAX(viewport, request)); for a
        scrollable child it is the scrolled window's content area minus the
        visible non-overlay scrollbars. Forcing the outer size here overwrote
        that: gtk_widget_allocate updates only the child (and its descendants)
        and clears the child's own dirty flags (gtkwidget.c:4094), the parent is
        never told, so while its own size is unchanged it skips re-allocating
        (gtkwidget.c:4062), and a viewport scroll only moves the overlay whose
        measured size is unchanged. The GtkFixed then stayed at the LCL outer
        size, so LCLGtkFixedSnapshot's content-sized painting and the overflow
        clip went blank once scrolled (KMemo/TTreeView/TSynEdit/TScrollBox after
        any resize). The direct size_allocate(Widget) above already keeps the
        chain correct; nothing else is needed (PLAN_GTK4_SCROLLFIXED_ALLOCATION.md). }
      gtk4_widget_size_allocate(FCentralWidget, @Alloc, -1);
    end;
    if Assigned(FPaintArea) then
    begin
      { Only use size_allocate, not set_size_request, because FPaintArea is an
        overlay child with halign/valign=FILL — GtkOverlay automatically sizes
        it to match the main child.  set_size_request would inflate the
        GtkOverlay's minimum size, which can feed back into AutoSize via
        gtk4_widget_measure, causing controls like OI filter edits to grow
        taller on every window resize. }
      gtk4_widget_size_allocate(PGtkWidget(FPaintArea), @Alloc, -1);
    end;

    if LCLObject.Parent <> nil then
      Move(ALeft, ATop);
  finally
    EndUpdate;
  end;
end;

procedure TGtk4Widget.SetLclFont(const AFont:TFont);

  { for the labels inside the widget, see Gtk4DecorationCss }
  procedure SetDecorationClass(AWidget: PGtkWidget);
  const
    Classes: array[1..3] of PChar = ('lcl-underline', 'lcl-strikeout', 'lcl-underline-strikeout');
  var
    i, Wanted: Integer;
  begin
    Wanted := Ord(fsUnderline in AFont.Style) + 2 * Ord(fsStrikeOut in AFont.Style);
    for i := Low(Classes) to High(Classes) do
      if i = Wanted then
        gtk4_widget_add_css_class(AWidget, Classes[i])
      else
        gtk4_widget_remove_css_class(AWidget, Classes[i]);
  end;

var
  AGtkFont: PPangoFontDescription;
  APangoStyle: TPangoStyle;
  AOwned: Boolean;
begin
  if not IsWidgetOk then exit;
  if IsFontNameDefault(AFont.Name) then
  begin
    { A copy: Self.Font is the description of the widget's Pango context
      itself. Changed in place, GTK found "its" font equal to the one the CSS
      below asks for and did not lay the text out again (measured: a
      TStaticText stayed bold on screen until its caption changed). }
    AGtkFont := Self.Font;
    if AGtkFont <> nil then
      AGtkFont := pango_font_description_copy(AGtkFont)
    else
      AGtkFont := pango_font_description_new;
    AOwned := True;
  end else
  begin
    AGtkFont := pango_font_description_from_string(PgChar(AFont.Name));
    AGtkFont^.set_family(PgChar(AFont.Name));
    AOwned := True;
  end;

  if AFont.Size <> 0 then
    AGtkFont^.set_size(Abs(AFont.Size) * PANGO_SCALE);

  if fsItalic in AFont.Style then
    APangoStyle := PANGO_STYLE_ITALIC
  else
    APangoStyle := PANGO_STYLE_NORMAL;
  AGtkFont^.set_style(APangoStyle);
  { With the default font name the description is the widget's current one,
    which carries the weight of the previous call: without the reset a font
    that was bold once stayed bold (measured; a named font starts from a new
    description). The style above is reset the same way. }
  if fsBold in AFont.Style then
    AGtkFont^.set_weight(PANGO_WEIGHT_BOLD)
  else
    AGtkFont^.set_weight(PANGO_WEIGHT_NORMAL);
  if (fsUnderline in AFont.Style) and (fsStrikeOut in AFont.Style) then
    FLclFontDecoration := 'text-decoration-line: underline line-through; '
  else if fsUnderline in AFont.Style then
    FLclFontDecoration := 'text-decoration-line: underline; '
  else if fsStrikeOut in AFont.Style then
    FLclFontDecoration := 'text-decoration-line: line-through; '
  else
    FLclFontDecoration := '';
  SetDecorationClass(FWidget);
  if GetContainerWidget <> FWidget then
    SetDecorationClass(GetContainerWidget);
  Font := AGtkFont;
  FontColor := AFont.Color;
  if AOwned then
    pango_font_description_free(AGtkFont);
end;

function TGtk4Widget.GetContainerWidget: PGtkWidget;
begin
  if Assigned(FCentralWidget) then
    Result := FCentralWidget
  else
    Result := FWidget;
end;

function TGtk4Widget.GetClientOriginWidget: PGtkWidget;
var
  W: PGtkWidget;
begin
  { Normally the container (central) widget. When the central widget sits inside a
    GtkViewport (the scroll-fixed family: TCustomControl/TScrollBox descendants, the
    form's FScrollWin), the viewport allocates it at (-hadjustment, -vadjustment)
    (gtkviewport.c), so translating from it mixes the scroll position into every mouse
    coordinate (content coordinates - a KMemo then selected from the wrong line after
    scrolling) and into ClientToScreen (drift = scroll position). The LCL contract is
    viewport-relative client coordinates (TWinControl.IsControlMouseMsg adds
    GetClientScrollOffset to message positions; qt5 and gtk2 measured the same), so the
    origin is the nearest viewport above the central widget. Widgets whose central
    widget is itself scrollable (GtkTextView, GtkListView, GtkColumnView) have no
    viewport and are unchanged. See PLAN_GTK4_SCROLLBAR_DRAG_SELECTS.md section 13. }
  Result := GetContainerWidget;
  if not Assigned(FCentralWidget) or (FCentralWidget = FWidget) then Exit;
  W := gtk_widget_get_parent(FCentralWidget);
  while (W <> nil) and (W <> FWidget) do
  begin
    if Gtk4IsViewPort(PGObject(W)) then Exit(W);
    W := gtk_widget_get_parent(W);
  end;
end;

procedure Gtk4ParentScrollOffset(AParent: TGtk4Widget; var DX, DY: Integer); forward;

function TGtk4Widget.GetPosition(out APoint: TPoint): Boolean;
var
  Alloc:TGtkAllocation;
  prnt:TGtk4Widget;
  wtype:TGType;
  ScrollDX, ScrollDY: Integer;
begin
  Result := False;
  fWidget^.get_allocation(@Alloc);
  if (alloc.X=-1) and (alloc.Y=-1) and (alloc.height=1) and (alloc.width=1) then
  // default allocation
  else
  begin
    APoint.X:=alloc.X;
    APoint.Y:=alloc.Y;
  end;

  prnt:=self.GetParent; // TGtk4Widget
  if (prnt<>nil) then
  begin
    wtype:=prnt.getType; // parent widget type
    { GTK4: gtk_layout_get_type removed (GtkLayout removed). Only check GtkFixed. }
    if (wtype<>gtk_fixed_get_type()) then
    begin
      // widget is not on a normal client area. e.g. TPage
      Apoint.X:=0;
      APoint.Y:=0;
      Result:=true;
    end
    else
    if (wtype=gtk_fixed_get_type()) then
    begin
      { GTK4: get_has_window removed. Always adjust for parent allocation. }
      prnt.Widget^.get_allocation(@alloc);
      Dec(Apoint.X, alloc.x);
      Dec(APoint.Y, alloc.y);
      { Children of LCL-managed scrolled containers are placed at
        client + adjustment (see Gtk4ParentScrollOffset) — subtract the
        same offset so LCL reads back plain client coordinates. }
      Gtk4ParentScrollOffset(prnt, ScrollDX, ScrollDY);
      Dec(APoint.X, ScrollDX);
      Dec(APoint.Y, ScrollDY);
      Result:=true;
    end;
  end;

  if (self.getType=gtk_window_get_type()) then
  begin
    { GTK4: GdkWindow removed. gdk_window_get_root_origin does not exist.
      Use LCL coords as fallback. }
    Apoint.X:=LCLObject.Left;
    Apoint.Y:=LCLObject.Top;
    Result:=true;
  end;
end;

procedure TGtk4Widget.Release;
begin
  LCLObject := nil;
  Free;
end;

procedure TGtk4Widget.Hide;
begin
  if Assigned(FWidget) then
    FWidget^.hide;
end;

function TGtk4Widget.getParent: TGtk4Widget;
begin
  Result := Gtk4WidgetFromGtkWidget(Widget^.get_parent);
end;

function TGtk4Widget.GetWindow: PGdkWindow;
begin
  { GTK4: GdkWindow removed. gtk_widget_get_window does not exist. }
  Result := nil;
end;

{ Children of an LCL-managed scrolled container must be pinned against the
  GtkViewport's physical scroll. TGtk4CustomControl hosts TCustomControl
  descendants (OI property grid, string grids, SynEdit) whose scrollbars are
  indicator-only: the LCL scrolls by repainting with its own offset and
  expects child widgets (in-place editors) at plain client coordinates.
  The paint side is already compensated (cairo_translate in
  LCLGtkFixedSnapshot); without the same shift on child placement an editor
  lands scroll-offset pixels above its row (runtime-measured in the IDE
  Object Inspector). TGtk4ScrollingWinControl (TScrollBox and friends) is
  excluded — there the viewport shift IS the scrolling mechanism and
  children must move with the content. }
procedure Gtk4ParentScrollOffset(AParent: TGtk4Widget; var DX, DY: Integer);
var
  sw: PGtkScrolledWindow;
  adj: PGtkAdjustment;
begin
  DX := 0;
  DY := 0;
  if (AParent is TGtk4CustomControl) and
     not (AParent is TGtk4ScrollingWinControl) then
  begin
    sw := TGtk4CustomControl(AParent).getScrolledWindow;
    if (sw <> nil) and Gtk4IsScrolledWindow(PGObject(sw)) then
    begin
      adj := sw^.get_hadjustment;
      if adj <> nil then
        DX := Round(adj^.get_value);
      adj := sw^.get_vadjustment;
      if adj <> nil then
        DY := Round(adj^.get_value);
    end;
  end;
end;

procedure TGtk4Widget.Move(ALeft, ATop: Integer);
var
  AParent: TGtk4Widget;
  AContainer: PGtkWidget;
  DX, DY: Integer;
begin
  { the caption edit of a list view is in the GtkFixed around the list (H8),
    but its position is that in the list }
  if (LCLObject <> nil) and (LCLObject.Parent is TCustomListView) and LCLObject.Parent.HandleAllocated
     and (TObject(LCLObject.Parent.Handle) is TGtk4ListView) then
  begin
    TGtk4ListView(LCLObject.Parent.Handle).MoveChild(FWidget, ALeft, ATop);
    Exit;
  end;
  AParent := getParent;
  if (AParent <> nil) then
  begin
    AContainer := AParent.GetContainerWidget;
    if Gtk4IsFixed(AContainer) then
    begin
      Gtk4ParentScrollOffset(AParent, DX, DY);
      gtk4_fixed_move(PGtkFixed(AContainer), FWidget, ALeft + DX, ATop + DY);
    end;
  end;
end;

procedure TGtk4Widget.Activate;
begin
  if IsWidgetOK then
  begin
    if not FWidget^.visible then
      exit;
    { GTK4: GdkWindow.raise_ and get_parent_window removed.
      Just grab focus instead. }
    if FWidget^.can_focus then
      FWidget^.grab_focus;
  end;
end;

procedure TGtk4Widget.preferredSize(var PreferredWidth,
  PreferredHeight: integer; WithThemeSpace: Boolean);
var
  AMinH: gint;
  AMinW: gint;
  CW: PGtkWidget;
  wType: GType;
  ovTop, ovBottom, ovLeft, ovRight: Integer;
  w, h: Integer;
  bounds: graphene_rect_t;
  ScrollFixed: Boolean;
begin
  if IsWidgetOK then
  begin
    CW := GetContainerWidget;
    {$IFDEF GTK4DEBUGPREFERREDSIZE}
    CW^.get_size_request(@AMinW, @AMinH);
    DebugLn('>',dbgsName(LCLObject),'.preferredSize W=',dbgs(PreferredWidth),' H=',dbgs(PreferredHeight),' WithThemeSpace ',dbgs(WithThemeSpace),' AMinW=',dbgs(AMinW),' AMinH=',dbgs(AMinH));
    {$ENDIF}
    { GTK4: gtk_widget_measure includes set_size_request in its minimum/natural
      output.  SetBounds calls set_size_request(AWidth,AHeight) to tell the
      parent layout manager the intended allocation, but that inflates the
      measured minimum/natural size returned here.  PreferredSize should return
      the INTRINSIC content size (for AutoSize).

      IMPORTANT: Do NOT temporarily clear set_size_request before measuring.
      set_size_request calls gtk_widget_queue_resize which marks the widget as
      needing re-layout.  During LCL autosize processing, this creates an
      infinite loop: preferredSize → queue_resize → autosize → preferredSize.
      Symptoms: IDE Options dialog hangs when 60+ editor frames trigger layout.

      Instead, measure normally.  gtk_widget_measure returns
      max(intrinsic, request).  When request > intrinsic we cannot recover
      the exact intrinsic, but the measured value is a safe upper bound
      that the LCL autosize can work with. }
    gtk4_widget_measure(CW, GTK_ORIENTATION_VERTICAL, -1, @AMinH, @PreferredHeight, nil, nil);
    gtk4_widget_measure(CW, GTK_ORIENTATION_HORIZONTAL, -1, @AMinW, @PreferredWidth, nil, nil);

    { Scrolling container (TScrollBox/TCustomControl): CW is the GtkFixed inside
      the GtkScrolledWindow, tagged 'lcl-scroll-fixed'. LCLFixedLayoutMeasure
      intentionally returns 0 for it (LCL manages the scroll range itself). But
      gtk_widget_measure returns MAX(layout-measure=0, set_size_request), and
      SetBounds/scroll-range code sets set_size_request on this GtkFixed to the
      logical client size (viewport + horizontal range). That leaks back here as
      the widgetset preferred size, so TWinControl.CalculatePreferredSize feeds
      it into CalculateAutoRanges -> HorzScrollBar.Range -> a larger logical
      client -> a larger set_size_request: a self-reinforcing loop that grows
      the range without bound (child Left eventually overflows SmallInt ->
      ELayoutException). qt5 does not have this leak.

      Report 0 for the scroll-fixed container (its designed intrinsic), so the
      scrollbox's preferred size comes purely from LCL's own anchor-aware
      ComputePreferredClientArea over the real children. We do NOT clear
      set_size_request (that would queue_resize and can loop) — we only ignore
      the inflated measurement. The WithThemeSpace overflow correction below is
      also skipped for these containers, so their reported preferred stays
      exactly 0 (LCL owns their client size). }
    ScrollFixed := g_object_get_data(PGObject(CW), 'lcl-scroll-fixed') <> nil;
    if ScrollFixed then
    begin
      PreferredWidth := 0;
      PreferredHeight := 0;
    end;

    { WithThemeSpace: compensate for GTK4 CSS visual overflow (box-shadow etc.)
      gtk_widget_measure does NOT include CSS effects that extend outside the
      allocation bounds. We use gtk_widget_compute_bounds to measure the full
      visual extent and cache the overflow per widget GType. }
    if WithThemeSpace and not ScrollFixed then
    begin
      wType := PGTypeInstance(CW)^.g_class^.g_type;
      if not GetGTypeOverflow(wType, ovTop, ovBottom, ovLeft, ovRight) then
      begin
        { Widget must be realized for compute_bounds to work.
          On first layout pass (before realization), overflow will be 0.
          Once any widget of this GType is realized and measured,
          the cached values apply to all subsequent calls. }
        w := CW^.get_allocated_width;
        h := CW^.get_allocated_height;
        if (w > 0) and (h > 0) and
           gtk4_widget_compute_bounds(CW, CW, @bounds) then
        begin
          ovTop := Max(0, Round(-bounds.origin.y));
          ovBottom := Max(0, Round(bounds.origin.y + bounds.size.height - h));
          ovLeft := Max(0, Round(-bounds.origin.x));
          ovRight := Max(0, Round(bounds.origin.x + bounds.size.width - w));
          SetGTypeOverflow(wType, ovTop, ovBottom, ovLeft, ovRight);
        end;
      end;
      Inc(PreferredWidth, ovLeft + ovRight);
      Inc(PreferredHeight, ovTop + ovBottom);
    end;

    {$IFDEF GTK4DEBUGPREFERREDSIZE}
    DebugLn('<',dbgsName(LCLObject),'.preferredSize W=',dbgs(PreferredWidth),' H=',dbgs(PreferredHeight),' WithThemeSpace ',dbgs(WithThemeSpace),' AMinH=',dbgs(AMinH),' AMinW=',dbgs(AMinW));
    {$ENDIF}
  end;
end;

procedure TGtk4Widget.SetCursor(ACursor: HCURSOR);
begin
  if not IsWidgetOK then Exit;
  { GTK4: Use gtk_widget_set_cursor. HCURSOR is PtrUInt(PGdkCursor).
    Passing nil resets to the default cursor. }
  { through Gtk4SetWidgetCursor: a global cursor (Screen.Cursor) stays on top }
  if ACursor <> 0 then
    Gtk4SetWidgetCursor(GetContainerWidget, PGdkCursor(ACursor))
  else
    Gtk4SetWidgetCursor(GetContainerWidget, nil);
end;

procedure TGtk4Widget.SetFocus;
begin
  if GetContainerWidget^.can_focus then
    Gtk4GrabFocusForLCL(GetContainerWidget)
  else
  if FWidget^.can_focus then
    Gtk4GrabFocusForLCL(FWidget);
end;

procedure TGtk4Widget.SetParent(AParent: TGtk4Widget; const ALeft, ATop: Integer
  );
begin
  if (FWidget = nil) or (AParent = nil) then Exit;

  if wtNotebook in AParent.WidgetType then
    Exit; // notebook pages are attached by notebook-specific code

  { Route all container parenting through TGtk4Container.AddChild.
    The old path force-cast wtContainer parents to GtkFixed, which is invalid
    for containers backed by GtkBox (e.g. toolbar host) and can corrupt GTK state. }
  if AParent is TGtk4Container then
  begin
    TGtk4Container(AParent).AddChild(FWidget, ALeft, ATop);
    Exit;
  end;

  FWidget^.set_parent(AParent.GetContainerWidget);
end;

procedure TGtk4Widget.Show;
begin
  if IsValidHandle then
  begin
    FWidget^.show;
  end;
end;

procedure TGtk4Widget.ShowAll;
begin
  { GTK4: show_all removed. Use show. }
  if IsValidHandle then
    FWidget^.show;
end;

procedure TGtk4Widget.SetupPaintArea(AOverlay: PGtkOverlay);
begin
  { GTK4: Custom painting is now handled by patching GtkFixed's snapshot vfunc
    (LCLGtkFixedSnapshot). The DrawingArea overlay is kept for allocation sizing
    but does NOT paint — draw_func is nil. LCL painting happens inside
    GtkFixed's snapshot, BEFORE child widgets, matching GTK2/Qt5 z-order. }
  FPaintArea := PGtkDrawingArea(gtk_drawing_area_new);
  { No draw_func — painting is done in LCLGtkFixedSnapshot via snapshot vfunc }
  PGtkWidget(FPaintArea)^.set_hexpand(True);
  PGtkWidget(FPaintArea)^.set_vexpand(True);
  PGtkWidget(FPaintArea)^.set_halign(GTK_ALIGN_FILL);
  PGtkWidget(FPaintArea)^.set_valign(GTK_ALIGN_FILL);
  { Prevent DrawingArea from capturing input — pass events through to widgets below }
  gtk4_widget_set_can_target(PGtkWidget(FPaintArea), False);
  PGtkWidget(FPaintArea)^.set_can_focus(False);
  gtk4_widget_set_overflow(PGtkWidget(FPaintArea), GTK4_OVERFLOW_HIDDEN);
  gtk_overlay_add_overlay(AOverlay, PGtkWidget(FPaintArea));
  { GTK4: GtkFixed (FCentralWidget) must be targetable so GTK4 hit-testing
    traverses into it and finds child WinControls (e.g. toolbar inside coolbar).
    Without this, mouse events stop at the parent overlay. }
  if Assigned(FCentralWidget) then
  begin
    gtk4_widget_set_can_target(FCentralWidget, True);
    gtk4_widget_set_overflow(FCentralWidget, GTK4_OVERFLOW_HIDDEN);
    { Fill the overlay so, where SetBounds does not force an explicit size (a
      GtkFrame-wrapped groupbox), GtkOverlay allocates the fixed to the overlay's
      actual content area — which the frame insets for its border+label — instead
      of leaving it 0x0. This lets the client area track the frame chrome as the
      layout settles, without a fixed-time allocation guess. }
    PGtkWidget(FCentralWidget)^.set_hexpand(True);
    PGtkWidget(FCentralWidget)^.set_vexpand(True);
    PGtkWidget(FCentralWidget)^.set_halign(GTK_ALIGN_FILL);
    PGtkWidget(FCentralWidget)^.set_valign(GTK_ALIGN_FILL);
    { Tag FCentralWidget with 'lclwidget' so LCLGtkFixedSnapshot can find
      the TGtk4Widget owner for painting. }
    g_object_set_data(PGObject(FCentralWidget), 'lclwidget', Self);
  end;
  { Clip the overlay itself to prevent any content leakage }
  gtk4_widget_set_overflow(PGtkWidget(AOverlay), GTK4_OVERFLOW_HIDDEN);
end;

procedure TGtk4Widget.Update(ARect: PRect);
begin
  { GTK4: gtk_widget_queue_draw_area was removed. Use queue_draw.
    Painting is now done in GtkFixed's snapshot vfunc (LCLGtkFixedSnapshot),
    so queue_draw on FCentralWidget to trigger snapshot re-rendering. }
  if IsWidgetOK then
  begin
    if Assigned(FCentralWidget) and (FCentralWidget <> FWidget) then
      FCentralWidget^.queue_draw
    else
    begin
      FWidget^.queue_draw;
      if FWidget <> GetContainerWidget then
        GetContainerWidget^.queue_draw;
    end;
  end;
end;

{ TGtk4StatusBar }

{ A psOwnerDraw panel is a drawing area: the LCL paints it in LM_DRAWITEM
  (TStatusBar.LMDrawItem -> OnDrawPanel), with the panel's own rectangle as on
  qt5 and gtk2. The area carries its panel index + 1. }
procedure Gtk4StatusPanelDrawFunc(drawing_area: PGtkDrawingArea;
  cr: Pcairo_t; width: gint; height: gint; user_data: gpointer); cdecl;
var
  ABar: TGtk4StatusBar;
  LCLBar: TStatusBar;
  Idx: PtrInt;
  Msg: TLMDrawItems;
  DS: TDrawItemStruct;
begin
  if (user_data = nil) or not Gtk4IsLiveWidgetPointer(user_data) then Exit;
  ABar := TGtk4StatusBar(user_data);
  if not ABar.IsWidgetOK or not (ABar.LCLObject is TStatusBar) then Exit;
  LCLBar := TStatusBar(ABar.LCLObject);
  if csDesigning in LCLBar.ComponentState then Exit;
  Idx := {%H-}PtrInt(g_object_get_data(PGObject(drawing_area), 'lcl-panel-index')) - 1;  if LCLBar.SimplePanel or (Idx < 0) or (Idx >= LCLBar.Panels.Count) then Exit;
  if LCLBar.Panels[Idx].Style <> psOwnerDraw then Exit;
  { an area that outlived its bar must not reach another wrapper }
  if not gtk_widget_is_ancestor(PGtkWidget(drawing_area), ABar.Widget) then Exit;
  FillChar(Msg{%H-}, SizeOf(Msg), 0);
  FillChar(DS{%H-}, SizeOf(DS), 0);
  DS.itemID := UINT(Idx);
  DS.rcItem := Rect(0, 0, width, height);
  DS._hDC := GTK4WidgetSet.CreateDCForWidget(PGtkWidget(drawing_area), nil, cr);
  Msg.Msg := LM_DRAWITEM;
  Msg.Ctl := HWND(ABar);
  Msg.DrawItemStruct := @DS;
  ABar.DeliverMessage(Msg);
  GTK4WidgetSet.ReleaseDC(0, DS._hDC);
end;

procedure TGtk4StatusBar.ClearPanels;
var
  i: Integer;
begin
  for i := High(FPanels) downto 0 do
  begin
    gtk4_box_remove(PGtkBox(FCentralWidget), PGtkWidget(FPanels[i]));
    { gtk4_box_remove unrefs the child, so no extra unref needed }
  end;
  SetLength(FPanels, 0);
  SetLength(FPanelOwnerDraw, 0);
end;

{ queue_draw on the box does not repaint a child's cached content: the
  owner-drawn panels are asked one by one }
procedure TGtk4StatusBar.Update(ARect: PRect);
var
  i: Integer;
begin
  inherited Update(ARect);
  if not IsWidgetOK then Exit;
  for i := 0 to High(FPanels) do
    if FPanelOwnerDraw[i] then
      PGtkWidget(FPanels[i])^.queue_draw;
end;

procedure TGtk4StatusBar.RecreatePanels;
var
  AStatusBar: TStatusBar;
  i, NewCount: Integer;
  ALabel: PGtkLabel;
  PanelText: String;
begin
  ClearPanels;
  if not (LCLObject is TStatusBar) then Exit;
  AStatusBar := TStatusBar(LCLObject);

  if AStatusBar.SimplePanel or (AStatusBar.Panels.Count < 1) then
    NewCount := 1
  else
    NewCount := AStatusBar.Panels.Count;

  SetLength(FPanels, NewCount);
  SetLength(FPanelOwnerDraw, NewCount);  for i := 0 to NewCount - 1 do
  begin
    FPanelOwnerDraw[i] := (not AStatusBar.SimplePanel)
      and (AStatusBar.Panels.Count > i)
      and (AStatusBar.Panels[i].Style = psOwnerDraw);
    if FPanelOwnerDraw[i] then
    begin
      ALabel := PGtkLabel(gtk_drawing_area_new);
      FPanels[i] := ALabel;
      g_object_set_data(PGObject(ALabel), 'lcl-panel-index',
        {%H-}gpointer(PtrUInt(i + 1)));
      gtk4_drawing_area_set_draw_func(PGtkDrawingArea(ALabel),
        @Gtk4StatusPanelDrawFunc, Self, nil);
      { a drawing area has no height of its own (a label has its text): take
        the height of the bar, or a bar of owner-drawn panels only is empty }
      PGtkWidget(ALabel)^.set_vexpand(True);
      if AStatusBar.Panels[i].Width > 0 then
        PGtkWidget(ALabel)^.set_size_request(AStatusBar.Panels[i].Width, -1)
      else
        PGtkWidget(ALabel)^.set_visible(False);
      PGtkWidget(ALabel)^.set_hexpand(i = NewCount - 1);
      gtk4_box_append(PGtkBox(FCentralWidget), PGtkWidget(ALabel));
      Continue;
    end;

    { Determine panel text }
    if AStatusBar.SimplePanel or (AStatusBar.Panels.Count < 1) then
      PanelText := AStatusBar.SimpleText
    else
      PanelText := AStatusBar.Panels[i].Text;

    ALabel := gtk_label_new(PgChar(PanelText));
    FPanels[i] := ALabel;

    { Set alignment }
    if (not AStatusBar.SimplePanel) and (AStatusBar.Panels.Count > i) then
    begin
      case AStatusBar.Panels[i].Alignment of
        taLeftJustify:  gtk_label_set_xalign(ALabel, 0.0);
        taRightJustify: gtk_label_set_xalign(ALabel, 1.0);
        taCenter:       gtk_label_set_xalign(ALabel, 0.5);
      end;

      { Set width via size request; hide panels with width=0 }
      if AStatusBar.Panels[i].Width > 0 then
        PGtkWidget(ALabel)^.set_size_request(AStatusBar.Panels[i].Width, -1)
      else
        PGtkWidget(ALabel)^.set_visible(False);
    end else
      gtk_label_set_xalign(ALabel, 0.0);

    { Last panel expands to fill remaining space }
    if i = NewCount - 1 then
      PGtkWidget(ALabel)^.set_hexpand(True)
    else
      PGtkWidget(ALabel)^.set_hexpand(False);

    gtk4_box_append(PGtkBox(FCentralWidget), PGtkWidget(ALabel));
  end;
end;

procedure TGtk4StatusBar.UpdatePanel(AIndex: Integer);
var
  AStatusBar: TStatusBar;
  ALabel: PGtkLabel;
  PanelText: String;
begin
  if not (LCLObject is TStatusBar) then Exit;
  AStatusBar := TStatusBar(LCLObject);

  { If panel count changed, do a full rebuild }
  if AStatusBar.SimplePanel or (AStatusBar.Panels.Count < 1) then
  begin
    if Length(FPanels) <> 1 then
    begin
      RecreatePanels;
      Exit;
    end;
  end else
  begin
    if Length(FPanels) <> AStatusBar.Panels.Count then
    begin
      RecreatePanels;
      Exit;
    end;
  end;

  { Bounds check }
  if (AIndex < 0) or (AIndex > High(FPanels)) then Exit;

  { the panel changed between text and owner-drawn: another kind of widget }
  if FPanelOwnerDraw[AIndex] <> ((not AStatusBar.SimplePanel)
    and (AStatusBar.Panels.Count > AIndex)
    and (AStatusBar.Panels[AIndex].Style = psOwnerDraw)) then
  begin
    RecreatePanels;
    Exit;
  end;

  ALabel := FPanels[AIndex];

  if FPanelOwnerDraw[AIndex] then
  begin
    if AStatusBar.Panels[AIndex].Width > 0 then
    begin
      PGtkWidget(ALabel)^.set_size_request(AStatusBar.Panels[AIndex].Width, -1);
      PGtkWidget(ALabel)^.set_visible(True);
    end else
      PGtkWidget(ALabel)^.set_visible(False);
    PGtkWidget(ALabel)^.set_hexpand(AIndex = High(FPanels));
    PGtkWidget(ALabel)^.queue_draw;
    Exit;
  end;

  { Text }
  if AStatusBar.SimplePanel then
    PanelText := AStatusBar.SimpleText
  else
    PanelText := AStatusBar.Panels[AIndex].Text;

  gtk_label_set_text(ALabel, PgChar(PanelText));

  { Alignment, width — only for non-simple panels }
  if (not AStatusBar.SimplePanel) and (AStatusBar.Panels.Count > AIndex) then
  begin
    case AStatusBar.Panels[AIndex].Alignment of
      taLeftJustify:  gtk_label_set_xalign(ALabel, 0.0);
      taRightJustify: gtk_label_set_xalign(ALabel, 1.0);
      taCenter:       gtk_label_set_xalign(ALabel, 0.5);
    end;

    if AStatusBar.Panels[AIndex].Width > 0 then
    begin
      PGtkWidget(ALabel)^.set_size_request(AStatusBar.Panels[AIndex].Width, -1);
      PGtkWidget(ALabel)^.set_visible(True);
    end else
      PGtkWidget(ALabel)^.set_visible(False);
  end;

  { Last panel gets hexpand }
  PGtkWidget(ALabel)^.set_hexpand(AIndex = High(FPanels));
end;

function TGtk4StatusBar.CreateWidget(const Params: TCreateParams): PGtkWidget;
begin
  { GTK4: GtkEventBox removed. Use GtkBox as container instead. }
  Result := TGtkBox.new(GTK_ORIENTATION_VERTICAL, 0);
  FCentralWidget := TGtkHBox.new(GTK_ORIENTATION_HORIZONTAL, 1);
  PGtkBox(FCentralWidget)^.set_homogeneous(False);
  gtk4_box_append(PGtkBox(Result), FCentralWidget);
end;

{ TGtk4Panel }

procedure TGtk4Panel.SetColor(AValue: TColor);
begin
  inherited SetColor(AValue);
end;

function TGtk4Panel.CreateWidget(const Params: TCreateParams): PGtkWidget;
var
  AOverlay: PGtkOverlay;
begin
  FHasPaint := True;
  FBorderStyle := bsNone;

  FWidgetType := [wtWidget, wtContainer];

  { GTK4: Use GtkOverlay as main widget to support custom painting.
    Hierarchy: GtkOverlay → [GtkFixed (children), GtkDrawingArea (paint)]
    Child widgets are placed in FCentralWidget (GtkFixed) via GetContainerWidget. }
  AOverlay := PGtkOverlay(gtk4_overlay_new);
  Result := PGtkWidget(AOverlay);
  FCentralWidget := TGtkFixed.new;
  gtk4_overlay_set_child(AOverlay, FCentralWidget);
  SetupPaintArea(AOverlay);

  // this is here to make TGtk4Panel shown under Plasma
  Result^.set_size_request(LCLObject.Width, LCLObject.Height);
end;

procedure TGtk4Panel.DoBeforeLCLPaint;
var
  DC: TGtk4DeviceContext;
  NColor: TColor;
begin
  inherited DoBeforeLCLPaint;
  if not Visible then
    exit;

  DC := TGtk4DeviceContext(Context);

  NColor := LCLObject.Color;
  if (NColor <> clNone) and (NColor <> clDefault) then
  begin
    DC.CurrentBrush.Color := ColorToRGB(NColor);
    DC.fillRect(0, 0, LCLObject.Width, LCLObject.Height);
  end;

  if BorderStyle <> bsNone then
  begin
    DC.CurrentPen.Color := ColorToRGB(clBtnShadow); // not sure what color to use here?
    DC.drawRect(0, 0, LCLObject.Width, LCLObject.Height, False, True);
  end;
end;

procedure TGtk4Panel.setText(const AValue: String);
begin
  if FText = AValue then
    exit;
  FText := AValue;
  if Self.Visible then
    Widget^.queue_draw;
end;

procedure TGtk4Panel.UpdateWidgetConstraints;
begin
  inherited UpdateWidgetConstraints;
end;

{ TGtk4GroupBox }

function gtk4_widget_observe_controllers(widget: PGtkWidget): PGListModel; cdecl;
  external LazGtk4_library name 'gtk_widget_observe_controllers';
function gdk4_key_event_get_keyval(event: PGdkEvent): guint; cdecl;
  external LazGtk4_library name 'gdk_key_event_get_keyval';

{ The key press a controller of AWindow is handling now (the shortcut
  controller that runs the mnemonics), or nil. Borrowed: for use before
  anything else runs. }
function Gtk4WindowCurrentKeyPress(AWindow: PGtkWidget): PGdkEvent;
var
  AList: PGListModel;
  i, n: guint;
  ACtl: PGObject;
  Ev: PGdkEvent;
begin
  Result := nil;
  if (AWindow = nil) or not Gtk4IsWidget(PGObject(AWindow)) then Exit;
  AList := gtk4_widget_observe_controllers(AWindow);
  if AList = nil then Exit;
  try
    n := g_list_model_get_n_items(AList);
    i := 0;
    while (i < n) and (Result = nil) do
    begin
      ACtl := g_list_model_get_object(AList, i);
      if ACtl <> nil then
      begin
        Ev := gtk4_event_controller_get_current_event(PGtkEventController(ACtl));
        if (Ev <> nil) and (Ord(gdk_event_get_event_type(Ev)) = GDK4_KEY_PRESS) then
          Result := Ev;
        g_object_unref(ACtl);
      end;
      Inc(i);
    end;
  finally
    g_object_unref(PGObject(AList));
  end;
end;

{ N-296: the marked letter in the caption of a static text or a group box.
  The label looks for something to activate among its parents, ends at the
  form and takes the key for that (gtk_label_mnemonic_activate): the LCL never
  saw it, and TStaticText.FocusControl did not work (measured; qt5: OnKeyDown,
  then the focus goes to FocusControl - TCustomStaticText.DialogChar).
  Not handled here: the key goes on to the focused control and from there to
  DialogChar. On a group box only Alt+Shift+letter - for the plain Alt qt5 has
  no key-down either. }
function Gtk4CaptionMnemonicCB(ALabel: PGtkWidget; {%H-}group_cycling: gboolean;
  Data: gpointer): gboolean; cdecl;
var
  W: TGtk4Widget;
  Ev: PGdkEvent;
begin
  Result := False;
  if (Data = nil) or not Gtk4IsLiveWidgetPointer(Data) then Exit;
  W := TGtk4Widget(Data);
  if not W.CanSendLCLMessage or (csDesigning in W.LCLObject.ComponentState) then Exit;
  if not (W is TGtk4StaticText) then
  begin
    Ev := Gtk4WindowCurrentKeyPress(ALabel^.get_ancestor(gtk_window_get_type));
    if (Ev = nil) or not (GDK_SHIFT_MASK in gdk4_event_get_modifier_state(Ev)) then Exit;
  end;
  { False alone would run GTK's own handler }
  g_signal_stop_emission_by_name(PGObject(ALabel), 'mnemonic-activate');
end;

{ the label carries Self (Gtk4CaptionMnemonicCB) }
procedure TGtk4GroupBox.DetachEvents;
var
  ALabel: PGtkWidget;
begin
  if IsWidgetOK then
  begin
    ALabel := PGtkFrame(Widget)^.get_label_widget;
    if ALabel <> nil then
      g_signal_handlers_disconnect_matched(PGObject(ALabel), [G_SIGNAL_MATCH_DATA],
        0, 0, nil, nil, Self);
  end;
  inherited DetachEvents;
end;

function TGtk4GroupBox.CreateWidget(const Params: TCreateParams): PGtkWidget;
var
  AOverlay: PGtkOverlay;
begin
  FHasPaint := True;
  FWidgetType := [wtWidget, wtContainer, wtGroupBox];
  Result := TGtkFrame.new(PChar(Self.LCLObject.Caption));

  { GTK4: Insert GtkOverlay between GtkFrame and GtkFixed for painting.
    Hierarchy: GtkFrame → GtkOverlay → [GtkFixed (children), GtkDrawingArea (paint)] }
  AOverlay := PGtkOverlay(gtk4_overlay_new);
  FCentralWidget := TGtkFixed.new;
  gtk4_overlay_set_child(AOverlay, FCentralWidget);
  SetupPaintArea(AOverlay);
  gtk4_frame_set_child(PGtkFrame(Result), PGtkWidget(AOverlay));

  { GTK4: set_label_align takes only xalign in GTK4 (yalign removed).
    Using 0.1 for xalign. }
  PgtkFrame(result)^.set_label_align(0.1, 0.5);
end;

function TGtk4GroupBox.getText: String;
var
  ALabel: PGtkWidget;
begin
  Result := '';
  if IsWidgetOK then
  begin
    ALabel := PGtkFrame(Widget)^.get_label_widget;
    if (ALabel = nil)
    or not g_type_check_instance_is_a(PGTypeInstance(ALabel), gtk_label_get_type) then
      exit;
    { get_label: the mnemonic form, as setText stored it (gtk_frame_get_label
      returns the text without the accelerator marks). }
    Result := ReplaceUnderscoresWithAmpersands(PGtkLabel(ALabel)^.get_label);
  end;
end;

function Gtk4GroupBoxReRectIdleCB(Data: gpointer): gboolean; cdecl;
begin
  { Runs after the frame has re-laid-out for a caption change (the overlay's
    inset content allocation is only updated on the next layout pass), so that
    re-querying getClientRect now reads the new inset. }
  Result := G_SOURCE_REMOVE_;
  if not Gtk4IsLiveWidgetPointer(Data) then exit;
  if TGtk4Widget(Data).LCLObject <> nil then
  begin
    TGtk4Widget(Data).LCLObject.InvalidateClientRectCache(True);
    TGtk4Widget(Data).LCLObject.DoAdjustClientRectChange;
  end;
end;

procedure TGtk4GroupBox.setText(const AValue: String);
var
  ALabel: PGtkWidget;
begin
  if IsWidgetOK then
  begin
    if AValue = '' then
      PGtkFrame(Widget)^.set_label_widget(nil)
    else
    begin
      ALabel := PGtkFrame(Widget)^.get_label_widget;
      if (ALabel = nil)
      or not g_type_check_instance_is_a(PGTypeInstance(ALabel), gtk_label_get_type) then
      begin
        PGtkFrame(Widget)^.set_label_widget(TGtkLabel.new(''));
        ALabel := PGtkFrame(Widget)^.get_label_widget;
      end;
      { The caption is in mnemonic form ('&x' -> '_x', '_' -> '__'), so the
        label has to read it as one: gtk_frame_set_label makes a plain
        label, which showed the underscores. }
      PGtkLabel(ALabel)^.set_text_with_mnemonic(PgChar(ReplaceAmpersandsWithUnderscores(AValue)));
      if g_object_get_data(PGObject(ALabel), 'lcl-mnemonic') = nil then
      begin
        g_object_set_data(PGObject(ALabel), 'lcl-mnemonic', Self);
        g_signal_connect_data(ALabel, 'mnemonic-activate',
          TGCallback(@Gtk4CaptionMnemonicCB), Self, nil, G_CONNECT_DEFAULT);
      end;
    end;
    { Caption presence changes the frame's reserved label height and thus the
      client area; refresh the cached client rect after the layout settles. }
    g_idle_add(@Gtk4GroupBoxReRectIdleCB, Self);
  end;
end;


{ TGtk4Editable }

function TGtk4Editable.GetReadOnly: Boolean;
begin
  Result := False;
  if IsWidgetOK then
    Result := not PGtkEditable(Widget)^.get_editable;
end;

procedure TGtk4Editable.SetReadOnly(AValue: Boolean);
begin
  if IsWidgetOK then
    PGtkEditable(Widget)^.set_editable(not AValue);
end;

{ Deferred SelStart (X11 PRIMARY race).
  LCL sets a selection as SetSelStart(a) followed by SetSelLength(n)
  (TCustomEdit.SelectAll does exactly that). Applying SelStart at once with
  gtk_editable_set_position collapses any existing selection, which makes
  GtkText release PRIMARY (XSetSelectionOwner None, time T); the following
  select_region reclaims PRIMARY with the same server time T, and the X server's
  delayed SelectionClear(T) is then not recognised as stale by GDK
  (gdkclipboard-x11.c ignores it only when time < claim time) - GDK marks the
  clipboard remote, GtkText's content provider is detached and the selection is
  cleared. Symptom: SelectAll on a focused TEdit leaves nothing selected.
  So setSelStart only records the wanted position; setSelLength consumes it and
  makes a single select_region call (no collapse in between). A lone SelStart is
  applied by a one-shot high priority idle (before the next queued event), at
  the end of the LCL message handler that set it, or right before any native
  operation that depends on the caret (setText, MaxLength, spin formatting, the
  deferred IM insert). The LCL getters report the pending value meanwhile. }

function Gtk4EditableSelStartIdleCB(AData: gpointer): gboolean; cdecl;
begin
  Result := G_SOURCE_REMOVE_;
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  { the source is removed by our return value - do not g_source_remove it again }
  TGtk4Editable(AData).FPendingSelStartIdle := 0;
  TGtk4Editable(AData).ApplyPendingSelStart;
end;

procedure TGtk4Editable.CancelPendingSelStart;
begin
  FSelStartPending := False;
  if FPendingSelStartIdle <> 0 then
  begin
    g_source_remove(FPendingSelStartIdle);
    FPendingSelStartIdle := 0;
  end;
end;

{ counts the selections the LCL sets in entries, spin buttons and combo
  boxes: a field whose selection is guarded (Gtk4SelHoldGuard) does not take
  it back once the program has selected text in another one }
var
  Gtk4SelClaimSeq: Cardinal = 0;
  { when any of them last lost its selection }
  Gtk4SelAnyLostAt: gint64 = -1000000;

procedure Gtk4SelClaimed;
begin
  Inc(Gtk4SelClaimSeq);
  if Gtk4SelClaimSeq = 0 then Inc(Gtk4SelClaimSeq);
end;

procedure TGtk4Editable.SelSetByCode;
begin
  Inc(FSelCodeSeq);
end;

procedure TGtk4Editable.SelSetDone(AHadSel: Boolean; AOldStart, AOldEnd: gint);
begin
end;

procedure TGtk4Editable.ApplyPendingSelStart;
var
  APos: Integer;
begin
  if not FSelStartPending then
    Exit;
  APos := FPendingSelStart;
  { clear our state before the native call: set_position notifies
    cursor-position and may re-enter the LCL }
  CancelPendingSelStart;
  if IsValidHandle and IsWidgetOk then
  begin
    SelSetByCode;   { now the caret is set }
    PGtkEditable(Widget)^.set_position(APos);
  end;
end;

function TGtk4Editable.DeliverMessage(var Msg; const AIsInputEvent: Boolean
  ): LRESULT;
begin
  Result := inherited DeliverMessage(Msg, AIsInputEvent);
  { a SelStart set by the LCL handler must be in place before GTK continues
    with the native action (key insert, paste, ...). The handler may have
    destroyed this wrapper: touch it only while it is still registered. }
  if Gtk4IsLiveWidgetPointer(Self) then
    ApplyPendingSelStart;
end;

procedure TGtk4Editable.DetachEvents;
begin
  CancelPendingSelStart;
  inherited DetachEvents;
end;

function TGtk4Editable.getCaretPos: TPoint;
begin
  Result := Point(0, 0);
  if not IsWidgetOk then
    exit;
  if FSelStartPending then
    Result.X := FPendingSelStart
  else
    Result.X := PGtkEditable(Widget)^.get_position;
end;

procedure TGtk4Editable.SetCaretPos(AValue: TPoint);
begin
  if not IsWidgetOk then
    exit;
  SelSetByCode;
  { an explicit caret position supersedes a pending SelStart }
  CancelPendingSelStart;
  PGtkEditable(Widget)^.set_position(AValue.X);
end;

function TGtk4Editable.getSelStart: Integer;
var
  AStart: gint;
  AStop: gint;
begin
  Result := 0;
  if not IsWidgetOk then
    exit;
  if FSelStartPending then
    Result := FPendingSelStart
  else
  if PGtkEditable(Widget)^.get_selection_bounds(@AStart, @AStop) then
    Result := AStart
  else
    { no selection: the caret, like GTK2 (Min(current_pos, selection_bound)) }
    Result := PGtkEditable(Widget)^.get_position;
end;

function TGtk4Editable.getSelLength: Integer;
var
  AStart: gint;
  AStop: gint;
begin
  Result := 0;
  if not IsWidgetOk then
    exit;
  if FSelStartPending then
    exit; { a pending SelStart collapses the selection when applied }
  if PGtkEditable(Widget)^.get_selection_bounds(@AStart, @AStop) then
  begin
    Result := AStop - AStart;
  end;
end;

procedure TGtk4Editable.setSelStart(AValue: Integer);
var
  ALen: Integer;
begin
  if not IsWidgetOk then
    exit;
  SelSetByCode;
  { clamp like GTK does on apply (characters, negative = end of text) so the
    getters report the effective position while it is pending }
  ALen := g_utf8_strlen(gtk4_editable_get_text(Widget), -1);
  if AValue < 0 then
    FPendingSelStart := ALen
  else
    FPendingSelStart := Min(AValue, ALen);
  FSelStartPending := True;
  if FPendingSelStartIdle = 0 then
    FPendingSelStartIdle := g_idle_add_full(G_PRIORITY_HIGH,
      @Gtk4EditableSelStartIdleCB, Self, nil);
end;

procedure TGtk4Editable.setSelLength(AValue: Integer);
var
  AStart: gint;
  AStop: gint;
  HadSel: Boolean;
  S0, E0: gint;
begin
  if not IsWidgetOk then
    exit;
  SelSetByCode;
  if FSelStartPending then
  begin
    { the SelStart/SelLength transaction: one select_region, no collapse }
    AStart := FPendingSelStart;
    CancelPendingSelStart;
  end else
  if not PGtkEditable(Widget)^.get_selection_bounds(@AStart, @AStop) then
    AStart := PGtkEditable(Widget)^.get_position;
  { else AStart = start of the existing selection (GTK2/Win32 semantics) }
  if InUpdate then
  begin
    PrivateCursorPos := AStart;
    PrivateSelection := AValue;
  end;
  S0 := 0;
  E0 := 0;
  HadSel := PGtkEditable(Widget)^.get_selection_bounds(@S0, @E0);
  { before GTK takes the selection from the field that has it }
  if AValue > 0 then Gtk4SelClaimed;
  PGtkEditable(Widget)^.select_region(AStart, AStart + AValue);
  SelSetDone(HadSel, S0, E0);
end;

{ TGtk4Entry }

{ cut-clipboard / copy-clipboard / paste-clipboard action signals of GtkText and
  GtkTextView (emitted by the Ctrl+X/C/V key bindings and the context menu
  actions, not by middle click or gtk_text_buffer_paste_clipboard): tell the
  LCL control like the GTK2 widgetset does. The handler runs before the GTK
  class handler, it is a notification and cannot veto the native operation. }
procedure Gtk4EditableClipboardMsg(AData: GPointer; AMsg: Cardinal);
var
  Msg: TLMessage;
begin
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  if not TGtk4Widget(AData).CanSendLCLMessage then Exit;
  if csDesigning in TGtk4Widget(AData).LCLObject.ComponentState then Exit;
  FillChar(Msg{%H-}, SizeOf(Msg), 0);
  Msg.Msg := AMsg;
  TGtk4Widget(AData).DeliverMessage(Msg);
  { the LCL handler may have destroyed the control - do not touch AData afterwards }
end;

procedure Gtk4EditableCutCB({%H-}AWidget: PGtkWidget; AData: GPointer); cdecl;
begin
  Gtk4EditableClipboardMsg(AData, LM_CUT);
end;

procedure Gtk4EditableCopyCB({%H-}AWidget: PGtkWidget; AData: GPointer); cdecl;
begin
  Gtk4EditableClipboardMsg(AData, LM_COPY);
end;

procedure Gtk4EditablePasteCB({%H-}AWidget: PGtkWidget; AData: GPointer); cdecl;
begin
  Gtk4EditableClipboardMsg(AData, LM_PASTE);
end;

{ the text is the value the LCL has for the spin edit (read as
  TGtk4WSCustomFloatSpinEdit.GetValue reads it) }
function Gtk4SpinTextIsValue(ASpin: TGtk4Widget; AText: Pgchar): Boolean;
var
  S: String;
  D: Char;
  O: TCustomFloatSpinEdit;
begin
  Result := True;
  if not (ASpin.LCLObject is TCustomFloatSpinEdit) then Exit;
  O := TCustomFloatSpinEdit(ASpin.LCLObject);
  S := StrPas(AText);
  D := DefaultFormatSettings.DecimalSeparator;
  if D <> '.' then S := StringReplace(S, '.', D, [rfReplaceAll]);
  if D <> ',' then S := StringReplace(S, ',', D, [rfReplaceAll]);
  Result := Abs(O.StrToValue(S) - O.Value) < 1E-9;
end;

{ "changed" of a typed character: GtkText moves the caret behind the character
  only after the emission of "insert-text" (gtk_text_enter_text), so OnChange
  saw the caret in front of what was just typed (measured: [0+0], qt5 [1+0]).
  It is put there now; GtkText then sets the same position again. AWidget is
  the editable with the text, AText its text. }
procedure Gtk4TypedCaret(var AMark: Boolean; APos, ALen: gint; AWidget: PGtkWidget);
var
  Ed: PGtkEditable;
  N: Integer;
begin
  if not AMark then Exit;
  AMark := False;
  if AWidget = nil then Exit;
  Ed := PGtkEditable(gtk_editable_get_delegate(PGtkEditable(AWidget)));
  if Ed = nil then Exit;
  N := g_utf8_strlen(gtk4_editable_get_text(AWidget), -1) - ALen;
  if N <= 0 then Exit;
  if gtk_editable_get_selection_bounds(Ed, nil, nil) then Exit;
  if gtk_editable_get_position(Ed) <> APos then Exit;
  gtk_editable_set_position(Ed, APos + N);
end;

procedure Gtk4UndoWriteEnd(Ed: PGtkEditable; AState: TGtk4UndoWrite); forward;

procedure Gtk4EntryChanged({%H-}AEntry: PGtkEntryBuffer; AData: GPointer); cdecl;
var
  Msg: TLMessage;
  AText: Pgchar;
begin
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  if (TObject(AData) is TGtk4Entry) and TGtk4Entry(AData).FTypedMark then
  begin
    if TGtk4Entry(AData).IsWidgetOk then
      Gtk4TypedCaret(TGtk4Entry(AData).FTypedMark, TGtk4Entry(AData).FTypedPos,
        TGtk4Entry(AData).FTypedLen, TGtk4Entry(AData).Widget)
    else
      TGtk4Entry(AData).FTypedMark := False;
    if not Gtk4IsLiveWidgetPointer(AData) then Exit;
  end;
  { GtkSpinButton writes a new text as a delete and an insert, each with a
    "changed" of its own (gtk_spin_button_default_output ->
    gtk_editable_set_text): the empty text in between is not a change
    (measured: two OnChange for every step, the first with Text = ''). }
  if (TObject(AData) is TGtk4SpinEdit) and TGtk4SpinEdit(AData).FOutputWriting
  and TGtk4SpinEdit(AData).IsWidgetOk then
  begin
    AText := gtk4_editable_get_text(TGtk4SpinEdit(AData).Widget);
    if (AText = nil) or (AText^ = #0) then Exit;
    TGtk4SpinEdit(AData).FOutputWriting := False;   { the insert: written }
    { the text of the value is nothing the user has typed: not to be undone
      (measured: Ctrl+Z in an untouched spin button emptied it; qt5 keeps
      the number) }
    Gtk4UndoWriteEnd(PGtkEditable(TGtk4SpinEdit(AData).Widget), uwLater);
    { an emptied field gets the text of its value back (Return, leaving,
      a step): the value is the one the LCL has, nothing changed (measured:
      qt5 has no OnChange here, gtk2 none on Return) }
    if TGtk4SpinEdit(AData).FRestoring then
    begin
      TGtk4SpinEdit(AData).FRestoring := False;
      { ... unless the text written is another value than the LCL has (the
        value rounded to the decimal places shown) }
      if Gtk4SpinTextIsValue(TGtk4SpinEdit(AData), AText) then Exit;
    end;
  end;
  { Design mode: do not report native text/value changes (e.g. a click on the
    spin-button arrows of a TSpinEdit) back to the LCL — the design-time
    Text/Value would be corrupted. }
  if Assigned(TGtk4Widget(AData).LCLObject) and
     (csDesigning in TGtk4Widget(AData).LCLObject.ComponentState) then
    Exit;
  { the delete half of a replace by code: the insert that follows reports }
  if (TObject(AData) is TGtk4Entry) and TGtk4Entry(AData).FSuppressChanged then
  begin
    TGtk4Entry(AData).FSuppressChanged := False;
    Exit;
  end;
  if TObject(AData) is TGtk4Entry then
    Inc(TGtk4Entry(AData).FChangesReported);
  FillChar(Msg{%H-}, SizeOf(Msg), 0);
  Msg.Msg := CM_TEXTCHANGED;
  TGtk4Widget(AData).DeliverMessage(Msg);
end;

function TGtk4Entry.GetAlignment: TAlignment;
var
  AFloat: GFloat;
begin
  Result := taLeftJustify;
  if not IsWidgetOk or not Gtk4IsEntry(Widget) then
    exit;
  AFloat := PGtkEntry(Widget)^.get_alignment;
  if AFloat = 1 then
    Result := taRightJustify
  else
  if AFloat = 0.5 then
    Result := taCenter;
end;

procedure TGtk4Entry.SetAlignment(AValue: TAlignment);
var
  AFloat: GFloat;
begin
  AFloat := 0;
  if not IsWidgetOk or not Gtk4IsEntry(Widget) then
    exit;
  case AValue of
    taCenter: AFloat := 0.5;
    taRightJustify: AFloat := 1.0;
  end;
  PGtkEntry(Widget)^.set_alignment(AFloat);
end;

function TGtk4Entry.EatArrowKeys(const AKey: Word): Boolean;
begin
  Result := AKey in [VK_UP, VK_DOWN];
end;

{ A selection that was put back after a refused character is put back once
  more when it is lost within a moment (the late loss of PRIMARY,
  Gtk4SelHoldNotify). Not what the program itself sets after that. }
procedure TGtk4Entry.SelSetByCode;
begin
  inherited SelSetByCode;
  FSel.ReselUntil := 0;
  FSel.Reselect := False;   { nor by an idle that is waiting already }
  FSel.CodeAt := g_get_monotonic_time;
end;

{ ---- a character typed over a selection (TGtk4SelHold) ---------------------
  The owner (edit, combo box) keeps the record and passes its own idle
  callback, which checks that the owner is alive and calls Gtk4SelHoldEnd. }

{ the held selection is still what it was: the same characters at the same
  place and, if asked, still selected (a handler may have changed the text
  or the selection - then it is left as the handler made it) }
function Gtk4SelHoldHash(P: Pgchar): Cardinal;
begin
  Result := 2166136261;                   { FNV-1a }
  if P = nil then Exit;
  while P^ <> #0 do
  begin
    Result := (Result xor Ord(P^)) * 16777619;
    Inc(P);
  end;
end;

function Gtk4SelHoldTextLen(Ed: PGtkEditable): Integer;
var
  P: Pgchar;
begin
  Result := -1;
  P := gtk_editable_get_chars(Ed, 0, -1);
  if P = nil then Exit;
  Result := g_utf8_strlen(P, -1);
  g_free(P);
end;

{ AChanges: the owner's count of changes now (H may be a copy made when the
  delete was held back) }
function Gtk4SelHoldStillThere(const H: TGtk4SelHold; AChanges: Cardinal;
  Ed: PGtkEditable; ASelected: Boolean): Boolean;
var
  P: Pgchar;
  S, E: gint;
begin
  Result := False;
  if (Ed = nil) or (H.HChanges <> AChanges) then Exit;
  { a change that went past the signals (GtkEntryBuffer, max-length) }
  if Gtk4SelHoldTextLen(Ed) <> H.HLen then Exit;
  if ASelected then
  begin
    if not gtk_editable_get_selection_bounds(Ed, @S, @E) then Exit;
    if (S <> H.HStart) or (E <> H.HEnd) then Exit;
  end;
  P := gtk_editable_get_chars(Ed, H.HStart, H.HEnd);
  if P = nil then Exit;
  Result := (g_utf8_strlen(P, -1) = H.HEnd - H.HStart)
    and (Gtk4SelHoldHash(P) = H.HHash);
  g_free(P);
end;

procedure Gtk4SelHoldSchedule(var H: TGtk4SelHold; AIdle: TGSourceFunc; AData: gpointer);
begin
  if H.Idle = 0 then
    H.Idle := g_idle_add_full(G_PRIORITY_HIGH, AIdle, AData, nil);
end;

{ A key press arrives at the delegate (CAPTURE; GtkText has not seen it).
  ACanHold: a key with a character of its own, no composition. With a
  selection, the delete GtkText starts the replace with may be held back.
  The idle ends the hold as soon as this event is through (high priority:
  before any other source), so nothing but GtkText's own handling of this key
  falls under it. }
procedure Gtk4SelHoldKeyPress(var H: TGtk4SelHold; Ed: PGtkEditable;
  ACanHold: Boolean; AIdle: TGSourceFunc; AData: gpointer);
begin
  H.Armed := False;
  H.Recaret := False;
  H.ReselUntil := 0;                      { a new key: what follows is its own }
  H.CodeAt := 0;
  H.ReselTries := 0;
  if not ACanHold or H.Held or (Ed = nil) then Exit;
  if not gtk_editable_get_selection_bounds(Ed, nil, nil) then Exit;
  H.Armed := True;
  H.Reselect := False;
  Gtk4SelHoldSchedule(H, AIdle, AData);
end;

{ "delete-text" of the delegate, before GtkText deletes. The first change
  after a text key press, deleting exactly the selection, is the first half
  of "replace the selection by the typed character": held back (True = the
  caller stops the emission). AOwn: a delete the widgetset itself makes. }
function Gtk4SelHoldDelete(var H: TGtk4SelHold; Ed: PGtkEditable;
  AStart, AEnd: gint; AOwn: Boolean; AIdle: TGSourceFunc; AData: gpointer): Boolean;
var
  S, E: gint;
  P: Pgchar;
begin
  Result := False;
  if not AOwn then
    H.ReselUntil := 0;                    { the text changes: nothing to put back }
  if H.Armed and not AOwn and not H.Held
  and gtk_editable_get_selection_bounds(Ed, @S, @E)
  and (S = AStart) and (E = AEnd) and (E > S) then
    P := gtk_editable_get_chars(Ed, S, E)
  else
    P := nil;
  H.Armed := False;
  if P = nil then
  begin
    Inc(H.Changes);                       { some other change of the text }
    Exit;
  end;
  H.HHash := Gtk4SelHoldHash(P);
  g_free(P);
  H.HLen := Gtk4SelHoldTextLen(Ed);
  H.HChanges := H.Changes;
  H.HStart := S;
  H.HEnd := E;
  H.HCaret := gtk_editable_get_position(Ed);
  H.Held := True;
  H.Reselect := False;
  Gtk4SelHoldSchedule(H, AIdle, AData);   { should no insertion follow }
  Result := True;
end;

{ "insert-text" arrives: the insertion a held delete was waiting for (or any
  other - the hold ends). True: a delete is held, and the caller decides
  with Gtk4SelHoldApply (the insertion goes ahead) or Gtk4SelHoldKeep
  (nothing is inserted). }
function Gtk4SelHoldTake(var H: TGtk4SelHold): Boolean;
begin
  H.Armed := False;
  H.ReselUntil := 0;
  Result := H.Held;
  H.Held := False;
  if not Result then
    Inc(H.Changes);                       { an insertion of its own }
end;

{ an insertion the widgetset makes itself (it does not go through
  Gtk4SelHoldTake): the text changes }
procedure Gtk4SelHoldNoteChange(var H: TGtk4SelHold);
begin
  Inc(H.Changes);
  H.ReselUntil := 0;
end;

{ nothing is inserted: the selection stays. GtkText drops it after the
  emission (gtk_text_enter_text), the idle selects it again. }
procedure Gtk4SelHoldKeep(var H: TGtk4SelHold; const AHeld: TGtk4SelHold;
  Ed: PGtkEditable; AIdle: TGSourceFunc; AData: gpointer);
begin
  if H.Held then Exit;                    { another key is under way }
  { only what is still selected now, after the handlers: one of them may
    have dropped the selection or changed the text on purpose }
  if not Gtk4SelHoldStillThere(AHeld, H.Changes, Ed, True) then Exit;
  H.HStart := AHeld.HStart;
  H.HEnd := AHeld.HEnd;
  H.HCaret := AHeld.HCaret;
  H.HHash := AHeld.HHash;
  H.HLen := AHeld.HLen;
  H.HChanges := AHeld.HChanges;
  H.Reselect := True;
  Gtk4SelHoldSchedule(H, AIdle, AData);
end;

function g_signal_get_invocation_hint(instance: gpointer): gpointer; cdecl;
  external LazGObject2_library name 'g_signal_get_invocation_hint';

procedure Gtk4UndoClearRetry(AData: gpointer); forward;

function Gtk4UndoClearCB(AData: gpointer): gboolean; cdecl;
var
  Ed, Dg: PGtkEditable;
begin
  Result := G_SOURCE_REMOVE_;
  Ed := PGtkEditable(AData);
  if Gtk4IsWidget(PGObject(Ed)) and not PGtkWidget(Ed)^.in_destruction then
  begin
    Dg := PGtkEditable(gtk_editable_get_delegate(Ed));
    if Dg <> nil then
    begin
      { a handler runs a message loop of its own: later }
      if g_signal_get_invocation_hint(Dg) <> nil then
      begin
        Gtk4UndoClearRetry(AData);
        Exit;
      end;
      if gtk4_editable_get_enable_undo(Ed) then
      begin
        gtk4_editable_set_enable_undo(Ed, False);
        gtk4_editable_set_enable_undo(Ed, True);
      end;
    end;
  end;
  g_object_set_data(PGObject(Ed), 'lcl-undo-clear', nil);
  g_object_unref(PGObject(Ed));
end;

procedure Gtk4UndoClearRetry(AData: gpointer);
begin
  g_timeout_add(50, @Gtk4UndoClearCB, AData);
end;

{ N-298: a text written by code is nothing the user can undo, and what was
  typed before it is not either (QLineEdit::setText; measured on qt5). The
  history of GtkText is emptied by switching it off, which is done for the
  write. But not while GtkText is emitting a signal: the write then comes from
  a handler, and that handler may have been called by an undo -
  gtk_text_history_undo goes on reading the action it has put into the redo
  list, which switching off frees (measured with valgrind: OnChange that
  writes the text, Ctrl+Z). The history is then emptied when GTK is back. }
function Gtk4UndoWriteBegin(Ed: PGtkEditable): TGtk4UndoWrite;
var
  Dg: PGtkEditable;
begin
  Result := uwNone;
  Dg := PGtkEditable(gtk_editable_get_delegate(Ed));
  if (Dg = nil) or not gtk4_editable_get_enable_undo(Ed) then Exit;
  if g_signal_get_invocation_hint(Dg) <> nil then
    Exit(uwLater);
  gtk4_editable_set_enable_undo(Ed, False);
  Result := uwOff;
end;

procedure Gtk4UndoWriteEnd(Ed: PGtkEditable; AState: TGtk4UndoWrite);
begin
  case AState of
    uwOff:
      { a masked entry has no undo history (gtk_text_set_visibility): OnChange
        may have made it one }
      if not (Gtk4IsEntry(PGObject(Ed)) and not PGtkEntry(Ed)^.get_visibility) then
        gtk4_editable_set_enable_undo(Ed, True);
    uwLater:
      if g_object_get_data(PGObject(Ed), 'lcl-undo-clear') = nil then
      begin
        g_object_set_data(PGObject(Ed), 'lcl-undo-clear', Ed);
        g_object_ref(PGObject(Ed));
        g_idle_add_full(G_PRIORITY_HIGH, @Gtk4UndoClearCB, Ed, nil);
      end;
  end;
end;

{ The selection as bound and caret (the same twice: only a caret). }
procedure Gtk4SelHoldGetCaret(Ed: PGtkEditable; out ABound, APos: gint);
var
  S, E: gint;
begin
  APos := gtk_editable_get_position(Ed);
  ABound := APos;
  if gtk_editable_get_selection_bounds(Ed, @S, @E) then
    if APos = S then ABound := E else ABound := S;
end;

{ nothing is inserted, and a handler of the character has moved the caret,
  changed the selection or written the text: what it left stays. GtkText
  puts the caret back to where it was before once the emission is over
  (gtk_text_enter_text); the idle undoes that (measured: OnKeyPress writes
  the text and clears the key - qt5 has the caret where that left it, here
  it was at the old place). }
procedure Gtk4SelHoldLeave(var H: TGtk4SelHold; Ed: PGtkEditable;
  AIdle: TGSourceFunc; AData: gpointer);
begin
  if H.Held then Exit;                    { another key is under way }
  Gtk4SelHoldGetCaret(Ed, H.RBound, H.RPos);
  H.RChanges := H.Changes;
  H.RLen := Gtk4SelHoldTextLen(Ed);
  H.Reselect := False;
  H.Recaret := True;
  Gtk4SelHoldSchedule(H, AIdle, AData);
end;

{ what the program itself has in the PRIMARY clipboard, nil = nothing (nobody,
  or another program, has the selection) }
function Gtk4PrimaryContent: Pointer;
var
  ADisplay: PGdkDisplay;
begin
  Result := nil;
  ADisplay := gdk4_display_get_default;
  if ADisplay <> nil then
    Result := gdk4_clipboard_get_content(gdk4_display_get_primary_clipboard(ADisplay));
end;

{ N-296: another part of the program has the PRIMARY selection by now - a memo
  the program selected text in, or text it has put there itself: it keeps it
  (measured: the guarded field took it back, and the selection of the memo was
  gone). The late notice the guard is for leaves nothing there. }
function Gtk4PrimaryTakenFrom(const H: TGtk4SelHold): Boolean;
var
  C: Pointer;
begin
  Result := False;
  if H.HOwner = nil then Exit;
  C := Gtk4PrimaryContent;
  Result := (C <> nil) and (C <> H.HOwner);
end;

{ The LCL has selected text in the focused field. Where the text or the
  selection was changed just before (TMaskEdit: every key writes the text and
  selects the next place), GtkText gave up the PRIMARY selection a moment ago
  and claims it again now - the late notice of the giving up makes GTK drop
  the new selection (gtk_text_content_detach; measured with TMaskEdit: the
  one place selected after BackSpace, Home, Right, Delete was gone in 2 to 4
  of 12 steps, another one each run). Such a drop is undone for a short
  while, as after a refused character (Gtk4SelHoldNotify). A key, a mouse
  press and the LCL setting the caret end it. }
procedure Gtk4SelHoldGuard(var H: TGtk4SelHold; Ed: PGtkEditable; AHadSel: Boolean;
  AOldStart, AOldEnd: gint; AClaimed: Boolean = True);
var
  S, E: gint;
  P: Pgchar;
begin
  if (Ed = nil) or H.Held or H.Recaret then Exit;
  if not gtk_editable_get_selection_bounds(Ed, @S, @E) then Exit;
  if not PGtkWidget(Ed)^.is_focus then Exit;
  { GtkText puts the same content there every time; not while it is still
    telling about the selection (AClaimed False) - that comes first }
  if AClaimed and PGtkWidget(Ed)^.get_realized then
    H.HOwner := Gtk4PrimaryContent;
  { only where a field of the program had the PRIMARY selection until now or
    gave it up a moment ago: else no late notice is coming, and what drops
    the selection then is another owner (measured: a field focused and
    selected by AutoSelect took the selection back from one the program
    selected text in right after - H.GSeq is for that now). Any field, not
    just this one (N-296): the notice is about the selection of the program
    (measured: Text set in a selected field, then SetFocus to another one -
    the selection AutoSelect made there was gone in one of ten runs). Not
    for one GTK is making itself (AClaimed False): HOwner may not be known. }
  if not AHadSel and (g_get_monotonic_time - H.LostAt > 100000)
     and (not AClaimed or (g_get_monotonic_time - Gtk4SelAnyLostAt > 100000)) then Exit;
  { the same selection once more is no new claim (measured: SelectAll on
    entering a field that was still selected armed this, and the field then
    took the selection back from the next one the program selected in) }
  if AHadSel and (AOldStart = S) and (AOldEnd = E) then
  begin
    { ... but one that was guarded stays so (SelSetByCode has ended it) }
    if (H.HStart = S) and (H.HEnd = E) and (g_get_monotonic_time < H.GUntil) then
    begin
      H.ReselUntil := H.GUntil;
      H.GSeq := Gtk4SelClaimSeq;
    end;
    Exit;
  end;
  H.Reselect := False;
  H.HStart := S;
  H.HEnd := E;
  H.HCaret := gtk_editable_get_position(Ed);
  H.HLen := Gtk4SelHoldTextLen(Ed);
  H.HChanges := H.Changes;
  P := gtk_editable_get_chars(Ed, S, E);
  H.HHash := Gtk4SelHoldHash(P);
  if P <> nil then g_free(P);
  H.ReselTries := 0;
  H.ReselUntil := g_get_monotonic_time + 200000;   { the late notice comes at once }
  H.GUntil := H.ReselUntil;
  H.GSeq := Gtk4SelClaimSeq;
end;

procedure TGtk4Entry.SelSetDone(AHadSel: Boolean; AOldStart, AOldEnd: gint);
begin
  if IsWidgetOk then
    Gtk4SelHoldGuard(FSel,
      PGtkEditable(gtk_editable_get_delegate(PGtkEditable(Widget))), AHadSel,
      AOldStart, AOldEnd);
end;

{ The LCL gives the focus: without GTK selecting the text (gtk_text_grab_focus
  does, "gtk-entry-select-on-focus"). The LCL selects it itself where
  AutoSelect says so (TCustomEdit.DoEnter); with AutoSelect off the caret
  and the selection stay (measured on qt5 and gtk2; here everything was
  selected). Not the spin button: qt5 selects its text whatever AutoSelect
  says (measured), and so does GTK. }
procedure TGtk4Entry.SetFocus;
begin
  if IsWidgetOk and Gtk4IsEntry(PGObject(Widget)) and Widget^.can_focus
  and Widget^.is_sensitive and not (wtSpinEdit in WidgetType) then
    Gtk4GrabFocusForLCL(Widget, False)
  else
    inherited SetFocus;
end;

{ the idle: the key press is through }
procedure Gtk4SelHoldEnd(var H: TGtk4SelHold; Ed: PGtkEditable);
var
  S, E: gint;
  P: Pgchar;
begin
  H.Idle := 0;
  H.Armed := False;
  if Ed = nil then
  begin
    H.Held := False;
    H.Reselect := False;
    H.Recaret := False;
    Exit;
  end;
  if H.Held then
  begin
    { no insertion followed the delete that was held back: it is done now }
    H.Held := False;
    H.Reselect := False;
    H.Recaret := False;
    if Gtk4SelHoldStillThere(H, H.Changes, Ed, True) then
      gtk_editable_delete_text(Ed, H.HStart, H.HEnd);
  end
  else if H.Recaret then
  begin
    H.Recaret := False;
    H.Reselect := False;
    if (H.RChanges <> H.Changes) or (Gtk4SelHoldTextLen(Ed) <> H.RLen) then Exit;
    Gtk4SelHoldGetCaret(Ed, S, E);
    if (S = H.RBound) and (E = H.RPos) then Exit;
    if H.RBound <> H.RPos then
    begin
      { a selection the handler made: guarded against the late loss of
        PRIMARY like the one that is selected again below }
      if H.RBound < H.RPos then
      begin
        H.HStart := H.RBound;
        H.HEnd := H.RPos;
      end
      else
      begin
        H.HStart := H.RPos;
        H.HEnd := H.RBound;
      end;
      H.HCaret := H.RPos;
      H.HLen := H.RLen;
      H.HChanges := H.Changes;
      P := gtk_editable_get_chars(Ed, H.HStart, H.HEnd);
      H.HHash := Gtk4SelHoldHash(P);
      if P <> nil then g_free(P);
      Inc(H.ReselTries);
      H.ReselUntil := g_get_monotonic_time + 500000;
    H.GSeq := 0;
    end;
    gtk_editable_select_region(Ed, H.RBound, H.RPos);
  end
  else if H.Reselect then
  begin
    { the character was refused and GtkText has put the caret at one end,
      without a selection: select what was selected, the caret on its side }
    H.Reselect := False;
    if gtk_editable_get_selection_bounds(Ed, @S, @E) then Exit;
    if not PGtkWidget(Ed)^.is_focus then Exit;
    if Gtk4PrimaryTakenFrom(H) then Exit;
    S := gtk_editable_get_position(Ed);
    if (S <> H.HStart) and (S <> H.HEnd) then Exit;
    if not Gtk4SelHoldStillThere(H, H.Changes, Ed, False) then Exit;
    { Selecting makes GtkText own the PRIMARY selection, which it gave up a
      moment ago when it dropped the selection. On X11 the notice of that
      giving up can arrive after the new claim; GTK then takes the selection
      for lost and drops it once more (gtk_text_content_detach; measured:
      most runs). For a short while such a drop is undone
      (Gtk4SelHoldNotify). }
    Inc(H.ReselTries);
    H.ReselUntil := g_get_monotonic_time + 500000;
    H.GSeq := 0;
    if H.HCaret = H.HStart then
      gtk_editable_select_region(Ed, H.HEnd, H.HStart)
    else
      gtk_editable_select_region(Ed, H.HStart, H.HEnd);
  end;
end;

{ "notify::selection-bound" / "notify::cursor-position" of the delegate (either
  end may be the one that moves): the selection that was just put back is
  gone again - once more, from the idle }
procedure Gtk4SelHoldNotify(var H: TGtk4SelHold; Ed: PGtkEditable;
  AIdle: TGSourceFunc; AData: gpointer);
var
  Has: Boolean;
begin
  Has := gtk_editable_get_selection_bounds(Ed, nil, nil);
  if H.HadSel and not Has then
  begin
    H.LostAt := g_get_monotonic_time;
    Gtk4SelAnyLostAt := H.LostAt;
  end;
  { GTK selects by itself (all of the text, on getting the focus) right after
    the LCL has dropped a selection: the same late notice is on its way
    (measured: OnShow with SetFocus and SelStart := 1 on a spin edit - all
    selected or nothing, 3 to 5 of 8 runs; qt5 and gtk2 all selected) }
  if Has and not H.HadSel and (H.ReselUntil = 0)
  and (g_get_monotonic_time - H.CodeAt < 100000) then
  begin
    H.HadSel := True;
    Gtk4SelHoldGuard(H, Ed, False, 0, 0, False);
  end;
  H.HadSel := Has;
  if H.ReselUntil = 0 then Exit;
  if (g_get_monotonic_time > H.ReselUntil) or (H.ReselTries >= 3) then
  begin
    H.ReselUntil := 0;
    Exit;
  end;
  if Has then Exit;
  { the focus is elsewhere by now, or the program has selected text in
    another field since: whoever has the selection keeps it }
  if not PGtkWidget(Ed)^.is_focus
  or ((H.GSeq <> 0) and (H.GSeq <> Gtk4SelClaimSeq))
  or Gtk4PrimaryTakenFrom(H) then
  begin
    H.ReselUntil := 0;
    Exit;
  end;
  H.Reselect := True;
  Gtk4SelHoldSchedule(H, AIdle, AData);
end;

function Gtk4EntrySelHoldIdleCB(AData: gpointer): gboolean; cdecl;
var
  Entry: TGtk4Entry;
  Ed: PGtkEditable;
begin
  Result := False;                       { once }
  if not Gtk4IsLiveWidgetPointer(AData) then Exit;
  Entry := TGtk4Entry(AData);
  Ed := nil;
  if Entry.IsWidgetOk then
    Ed := PGtkEditable(gtk_editable_get_delegate(PGtkEditable(Entry.Widget)));
  Gtk4SelHoldEnd(Entry.FSel, Ed);
end;

procedure Gtk4EntryDelegateDeleteTextCB(editable: PGtkEditable; start_pos: gint;
  end_pos: gint; user_data: gpointer); cdecl;
begin
  if not Gtk4IsLiveWidgetPointer(user_data) then exit;
  if Gtk4SelHoldDelete(TGtk4Entry(user_data).FSel, editable, start_pos, end_pos,
       TGtk4Entry(user_data).FSuppressInsertFeedback,
       @Gtk4EntrySelHoldIdleCB, user_data) then
    g_signal_stop_emission_by_name(PGObject(editable), 'delete-text');
end;

procedure Gtk4EntryDelegateSelNotifyCB(AObject: PGObject; {%H-}pspec: Pointer;
  user_data: gpointer); cdecl;
begin
  if not Gtk4IsLiveWidgetPointer(user_data) then exit;
  Gtk4SelHoldNotify(TGtk4Entry(user_data).FSel, PGtkEditable(AObject),
    @Gtk4EntrySelHoldIdleCB, user_data);
end;

{ ---- Entry typed-text key events (qt5 model) --------------------------------
  GtkText consumes printable key presses in its TARGET phase (directly or via
  the input method), so the bubble-phase LCL key controller never sees them and
  OnKeyPress/OnUTF8KeyPress/form KeyPreview never fired for typed characters.
  Following qt5 (which derives text events from QKeyEvent.text / the IM
  commitString, never from raw keyvals), we hook 'insert-text' on the entry's
  inner GtkText DELEGATE — the only place typed AND IM-committed text reliably
  arrives (the wrapper GtkEntry's editable signals fire only for programmatic
  sets) — and deliver the inserted text to the LCL as key-press events.

  A capture-phase key controller on the delegate records (never consumes)
  whether an unmodified key press is in flight: insertions outside a pending
  key (clipboard paste via menu/middle-click, programmatic writes) do not fire
  key events, and Ctrl/Alt-chorded keys (e.g. Ctrl+V) are treated as shortcuts,
  not text producers. The IM is untouched: we neither filter nor reorder its
  output — composition and commit order remain exactly native. }

{ Which keys the delegate CAPTURE controller delivers to the LCL before the
  inner GtkText sees them (PLAN_GTK4_KEY_PREDISPATCH.md §15.3):
  - text keys (printable, no Ctrl/Alt) stay on the IM/insert-text path;
  - Tab keeps the existing GtkEventKey SelectNext path (calling it from the
    delegate would make Sender^.is_focus true and move focus twice);
  - Escape and the modifier keys are not consumed by GtkText and already
    reach the outer BUBBLE controller today - leave that path untouched;
  - everything else (Return/KP_Enter, arrows, Home/End, BackSpace, Delete,
    Insert, Ctrl+letter, F-keys, Menu ...) is delivered here. Keys GtkText
    does not consume are harmless (the bubbled copy is skipped). }
function Gtk4EntryWantsPreDispatch(keyval: guint; keycode: guint;
  state: TGdkModifierType; out AVK: Word): Boolean;
var
  UChar: guint32;
begin
  Result := False;
  AVK := VK_UNKNOWN;
  if (keyval > $FFFF) and
     (state * [GDK_CONTROL_MASK, GDK_MOD1_MASK] = []) then
    exit;                                    { Unicode keysyms: text }
  UChar := gdk_keyval_to_unicode(keyval);
  if (UChar >= 32) and (UChar <> 127) and
     (state * [GDK_CONTROL_MASK, GDK_MOD1_MASK] = []) then
    exit;                                    { text key: IM path }
  { modifier keysyms: Shift/Control/Alt/Meta/Super/Hyper (0xFFE1..0xFFEE),
    Caps_Lock is in that range, Num_Lock 0xFF7F, Scroll_Lock 0xFF14,
    Mode_switch 0xFF7E, ISO_Level3_Shift 0xFE03 }
  if ((keyval >= $FFE1) and (keyval <= $FFEE)) or (keyval = $FF7F) or
     (keyval = $FF14) or (keyval = $FF7E) or (keyval = $FE03) then
    exit;
  { With Ctrl/Alt: the key GtkEventKey will report (keymap-corrected, so
    Ctrl+S is found on a Cyrillic layout too). Without them the keymap is not
    consulted: a dead key or a compose key has no virtual key in the table and
    must stay with the IM, as before. }
  if state * [GDK_CONTROL_MASK, GDK_MOD1_MASK] <> [] then
    AVK := GdkKeyEventToLCLKey(keyval, keycode)
  else
    AVK := GdkKeyToLCLKey(Word(keyval));
  if AVK in [VK_UNKNOWN, VK_TAB, VK_ESCAPE] then
    exit;
  Result := True;
end;

function Gtk4EntryDelegateKeyPressCB(controller: PGtkEventController;
  keyval: guint; keycode: guint; state: TGdkModifierType;
  user_data: gpointer): gboolean; cdecl;
var
  Entry: TGtk4Entry;
  UChar: guint32;
  Ev: PGdkEvent;
  Idx: Integer;
  VK: Word;
  Event: TGdkEvent;
  UTF8Buf: array[0..6] of char;
  Handled, Consumed, ArrowsNative: Boolean;
begin
  Result := False;
  if not Gtk4IsLiveWidgetPointer(user_data) then exit;
  Entry := TGtk4Entry(user_data);
  { --- record (gates the insert-text derived OnKeyPress; IM untouched) --- }
  { Shift+Insert pastes: what it inserts was not typed (measured: a key
    press per pasted character; qt5, gtk2 and the combo box: none) }
  Entry.FDelegateKeyPending := (state * [GDK_CONTROL_MASK, GDK_MOD1_MASK] = [])
    and ((Entry.KeyCanTypeText(keyval)
          and not ((GDK_SHIFT_MASK in state)
                   and ((keyval = GDK_KEY_Insert) or (keyval = GDK_KEY_KP_Insert))))
         or (Entry.FPreeditText <> ''));
  Entry.FPendingKeyText := '';
  if Entry.FDelegateKeyPending then
  begin
    { The key's own character — used to recognize a raw-key bypass insertion
      that raced ahead of a pending IM commit (see the deferral logic below). }
    UChar := gdk_keyval_to_unicode(keyval);
    if (UChar >= 32) and (UChar <> 127) and (UChar < $110000) then
      Entry.FPendingKeyText := UnicodeToUTF8(UChar);
  end;
  Gtk4SelHoldKeyPress(Entry.FSel,
    PGtkEditable(gtk_event_controller_get_widget(controller)),
    Entry.FDelegateKeyPending and (Entry.FPendingKeyText <> '')
      and (Entry.FPreeditText = ''),
    @Gtk4EntrySelHoldIdleCB, Entry);

  { --- pre-dispatch: deliver non-text keys to the LCL BEFORE GtkText --- }
  if not Entry.KeyPreDispatchEnabled then exit;
  Ev := gtk4_event_controller_get_current_event(controller);
  if Ev = nil then exit;
  { Same GdkEvent object again = an IM (fcitx) re-queued it after asynchronous
    processing. Do not deliver twice; answer as before. GTK re-applies our
    return value to its pressed_keys, so mirror it again. }
  Idx := Entry.FindDelivered(Ev);
  if Idx >= 0 then
  begin
    Result := Entry.FDelivered[Idx].Consumed;
    if Result then
      Entry.FinalizeConsumedPress(keyval);
    exit;
  end;
  { composing: the IM owns the key - but not the one held until its commit
    (H14), the composition may be shown for a moment longer }
  if (Entry.FPreeditText <> '') and not Entry.ComposeKeyHeldBefore(Ev) then exit;
  if not Gtk4EntryWantsPreDispatch(keyval, keycode, state, VK) then exit;

  Entry.AddDelivered(Ev);                    { registered before delivery }
  ArrowsNative := Entry.ArrowKeysNative;     { read now: a handler may free the control }
  UTF8Buf[0] := #0;
  Gtk4BuildKeyEvent(keyval, keycode, state, True, True, Event, UTF8Buf);
  Handled := False;
  Consumed := Entry.GtkEventKey(gtk_event_controller_get_widget(controller),
    @Event, True, [kpKeyDown, kpChar], @Handled);
  { plain Up/Down: GtkText has no binding, and letting them through only lets
    GtkWindow's move-focus binding steal the focus (qt5/gtk2 keep it). Not
    where the widget around the text steps by them (ArrowKeysNative: the spin
    button's change-value binding is further up, in BUBBLE). }
  Consumed := Consumed or Handled;
  if (not Consumed) and (VK in [VK_UP, VK_DOWN])
  and (state * [GDK_CONTROL_MASK, GDK_MOD1_MASK] = []) and not ArrowsNative then
  begin
    { nobody has a use for the key: it scrolls the scrolling parent, as the
      copy of any other left key does at a parent (Gtk4KeyScrollsParent) }
    Consumed := True;
    if Gtk4IsLiveWidgetPointer(user_data) then
      Gtk4KeyScrollsParent(Entry, keyval, keycode, state);
  end;
  Result := Consumed;
  if not Gtk4IsLiveWidgetPointer(user_data) then exit;  { handler freed us }
  { the key goes on to GtkText: a selection its handlers made is the key's
    to change (Gtk4SelHoldGuard) }
  if not Consumed then
  begin
    Entry.FSel.ReselUntil := 0;
    Entry.FSel.CodeAt := 0;
  end;
  { only the Return GtkText binds 'activate' to: without modifiers }
  if Consumed and (not Handled) and (VK = VK_RETURN)
     and (state * [GDK_SHIFT_MASK, GDK_CONTROL_MASK, GDK_MOD1_MASK] = []) then
  begin
    Entry.KeyReturnKept;
    if not Gtk4IsLiveWidgetPointer(user_data) then exit;
  end;
  Idx := Entry.FindDelivered(Ev);
  if Idx >= 0 then
  begin
    Entry.FDelivered[Idx].Consumed := Consumed;
    Entry.FDelivered[Idx].InProgress := False;
  end;
  if Consumed then
    Entry.FinalizeConsumedPress(keyval);
end;

procedure Gtk4EntryDelegateKeyReleaseCB(controller: PGtkEventController;
  keyval: guint; keycode: guint; state: TGdkModifierType;
  user_data: gpointer); cdecl;
var
  Entry: TGtk4Entry;
  Ev: PGdkEvent;
  WasInShadow: Boolean;
  Event: TGdkEvent;
  UTF8Buf: array[0..6] of char;
  Idx: Integer;
begin
  if not Gtk4IsLiveWidgetPointer(user_data) then exit;
  Entry := TGtk4Entry(user_data);
  if Entry.ComposeKeyUpHold(gtk4_event_controller_get_current_event(controller)) then exit;
  Entry.FDelegateKeyPending := False;
  Entry.FPendingKeyText := '';
  if not Entry.KeyPreDispatchEnabled then exit;
  { GTK looks the keyval up in this controller's pressed_keys AFTER our
    callback: if we consumed the press, the release stops here and the outer
    BUBBLE controller never sees it - deliver the KeyUp ourselves. The mirror
    entry is removed at the end (same boundary as GTK). }
  WasInShadow := Entry.ShadowHas(keyval);
  try
    Ev := gtk4_event_controller_get_current_event(controller);
    if Ev = nil then exit;
    if Entry.FindDelivered(Ev) >= 0 then exit;   { re-queued release }
    if not WasInShadow then exit;                { bubble handles it }
    Idx := Entry.AddDelivered(Ev);
    if Idx >= 0 then
      Entry.FDelivered[Idx].InProgress := True;
    UTF8Buf[0] := #0;
    Gtk4BuildKeyEvent(keyval, keycode, state, False, False, Event, UTF8Buf);
    Entry.GtkEventKey(gtk_event_controller_get_widget(controller), @Event, False);
    if not Gtk4IsLiveWidgetPointer(user_data) then exit;
    Idx := Entry.FindDelivered(Ev);
    if Idx >= 0 then
      Entry.FDelivered[Idx].InProgress := False;
  finally
    if Gtk4IsLiveWidgetPointer(user_data) then
      Entry.ShadowRemove(keyval);
  end;
end;

{ ---- IM commit-order repair (deferral, never reordering by guesswork) -------
  With some IM stacks (observed: fcitx5-frontend-gtk4 + fcitx5-hangul on GTK
  4.6), a key that is not part of the composition (e.g. space while a Hangul
  syllable is in preedit) is forwarded to the widget and INSERTED BEFORE the
  pending preedit commit arrives, so "한글이 " ends up as "한글 이". This is the
  IM module's delivery order — reproduced in pure-C GTK4 — not something LCL
  causes, but we can repair it locally: when the text being inserted is exactly
  the pending physical key's own character while a preedit is active, that
  insertion is the bypassed raw key racing ahead of the commit. We defer it,
  let the commit insert first, then insert the deferred text after it (at the
  post-commit position). For well-behaved IM stacks the commit arrives first or
  no preedit is active, the condition never matches, and all of this is a
  strict no-op. Fallback flushes (preedit cleared, focus leaves) mean the worst
  case equals today's behavior — never worse. }

procedure Gtk4EntryFlushDeferred(Entry: TGtk4Entry; editable: PGtkEditable;
  position: Pgint);
var
  S: string;
  APos: gint;
begin
  S := Entry.FDeferredText;
  if S = '' then exit;
  Entry.FDeferredText := '';
  Entry.ApplyPendingSelStart; { a caret move requested by the LCL comes first }
  Entry.FFlushingDeferred := True;
  try
    if position <> nil then
      { inside the commit's insert-text AFTER handler: position^ is the
        post-insert offset, so the deferred text lands right after the commit }
      editable^.insert_text(PgChar(S), Length(S), position)
    else
    begin
      { fallback (preedit cleared / focus leave): insert at the caret }
      APos := gtk_editable_get_position(editable);
      editable^.insert_text(PgChar(S), Length(S), @APos);
      gtk_editable_set_position(editable, APos);
    end;
  finally
    { the "changed" of the insertion reaches the LCL: the edit may be gone }
    if Gtk4IsLiveWidgetPointer(Entry) then
      Entry.FFlushingDeferred := False;
  end;
end;

procedure Gtk4EntryDelegatePreeditCB(w: PGtkWidget; preedit: Pgchar;
  user_data: gpointer); cdecl;
var
  Entry: TGtk4Entry;
begin
  if not Gtk4IsLiveWidgetPointer(user_data) then exit;
  Entry := TGtk4Entry(user_data);
  if preedit = nil then
    Entry.FPreeditText := ''
  else
    Entry.FPreeditText := string(preedit);
  { composition ended without a commit-triggered flush — release anything held }
  if (Entry.FPreeditText = '') and (Entry.FDeferredText <> '') then
    Gtk4EntryFlushDeferred(Entry, PGtkEditable(w), nil);
end;

procedure Gtk4EntryDelegateInsertAfterCB(editable: PGtkEditable;
  {%H-}new_text: Pgchar; {%H-}new_len: gint; position: Pgint;
  user_data: gpointer); cdecl;
begin
  { AFTER handler: runs once the default insert completed (never for stopped
    emissions). An accepted insert during composition is the IM commit — flush
    the deferred raw key right after it, at the updated position. }
  if not Gtk4IsLiveWidgetPointer(user_data) then exit;
  if TGtk4Entry(user_data).FSuppressInsertFeedback then exit;
  TGtk4Entry(user_data).ComposeKeyGo;
  if TGtk4Entry(user_data).FFlushingDeferred then exit;
  if TGtk4Entry(user_data).FDeferredText = '' then exit;
  Gtk4EntryFlushDeferred(TGtk4Entry(user_data), editable, position);
end;

procedure Gtk4EntryDelegateFocusLeaveCB(controller: PGtkEventController;
  user_data: gpointer); cdecl;
var
  W: PGtkWidget;
begin
  if not Gtk4IsLiveWidgetPointer(user_data) then exit;
  if TGtk4Entry(user_data).FDeferredText = '' then exit;
  W := gtk_event_controller_get_widget(controller);
  if W <> nil then
    Gtk4EntryFlushDeferred(TGtk4Entry(user_data), PGtkEditable(W), nil);
end;

procedure Gtk4EntryDelegateInsertTextCB(editable: PGtkEditable; new_text: Pgchar;
  new_len: gint; position: Pgint; user_data: gpointer); cdecl;
var
  Held: Boolean;                { the delete of the selection is held back }
  HeldSel: TGtk4SelHold;        { which }
  Changes0: Cardinal;           { before the handlers of the character run: }
  Bound0, Pos0: gint;           { the count of changes, the selection }

  { a handler of the character has moved the caret, changed the selection
    or written the text }
  function HandlersMoved: Boolean;
  var
    B, P: gint;
  begin
    Result := False;
    if not Gtk4IsLiveWidgetPointer(user_data) then exit;
    { a SelStart a handler asked for is still to be applied when the handler
      was not reached through DeliverMessage (OnUTF8KeyPress) }
    TGtk4Entry(user_data).ApplyPendingSelStart;
    if not Gtk4IsLiveWidgetPointer(user_data) then exit;
    if not Gtk4IsWidget(PGObject(editable)) then exit;
    Gtk4SelHoldGetCaret(editable, B, P);
    Result := (TGtk4Entry(user_data).FSel.Changes <> Changes0)
      or (B <> Bound0) or (P <> Pos0);
  end;

  { the character goes where a handler left the caret; a selection the
    handler made is replaced (measured on qt5 and gtk2) }
  { the character goes in at position^: for the "changed" it makes
    (Gtk4TypedCaret) }
  procedure MarkTyped;
  begin
    if (position = nil) or not Gtk4IsLiveWidgetPointer(user_data) then exit;
    if not TGtk4Entry(user_data).IsWidgetOk then exit;
    TGtk4Entry(user_data).FTypedPos := position^;
    TGtk4Entry(user_data).FTypedLen :=
      g_utf8_strlen(gtk4_editable_get_text(TGtk4Entry(user_data).Widget), -1);
    TGtk4Entry(user_data).FTypedMark := True;
  end;

  procedure AtHandlersCaret;
  var
    S, E: gint;
  begin
    if gtk_editable_get_selection_bounds(editable, @S, @E) and (E > S) then
    begin
      TGtk4Entry(user_data).FSuppressChanged := True;
      gtk_editable_delete_text(editable, S, E);
      if not Gtk4IsLiveWidgetPointer(user_data) then exit;
      TGtk4Entry(user_data).FSuppressChanged := False;
      position^ := S;
    end
    else
      position^ := gtk_editable_get_position(editable);
  end;

  { the insertion goes ahead: first the delete that was held back, not
    reported on its own (the insertion reports the change) }
  procedure ApplyHeld;
  begin
    if not Held then
    begin
      { no selection was typed over, and a handler has moved the caret: the
        character goes there (GtkText took the place before the handlers
        ran; qt5 inserts at the caret the handler left - measured) }
      if HandlersMoved then
        AtHandlersCaret;
      exit;
    end;
    Held := False;
    if not Gtk4IsLiveWidgetPointer(user_data) then exit;
    if not Gtk4SelHoldStillThere(HeldSel, TGtk4Entry(user_data).FSel.Changes,
         editable, True) then
    begin
      { a handler changed the text or the selection: the character goes
        where the caret is now (GtkText took the place before the handlers
        ran; measured: it landed inside the new text, qt5 has it at the
        caret) }
      AtHandlersCaret;
      exit;
    end;
    TGtk4Entry(user_data).FSuppressChanged := True;
    gtk_editable_delete_text(editable, HeldSel.HStart, HeldSel.HEnd);
    if not Gtk4IsLiveWidgetPointer(user_data) then exit;
    TGtk4Entry(user_data).FSuppressChanged := False;
    position^ := HeldSel.HStart;
  end;

  procedure KeepHeld;
  begin
    { what a handler left (caret, selection, text) stays as it left it }
    if HandlersMoved then
    begin
      Held := False;
      Gtk4SelHoldLeave(TGtk4Entry(user_data).FSel, editable,
        @Gtk4EntrySelHoldIdleCB, user_data);
      exit;
    end;
    if not Held then exit;
    Held := False;
    if not Gtk4IsLiveWidgetPointer(user_data) then exit;
    Gtk4SelHoldKeep(TGtk4Entry(user_data).FSel, HeldSel, editable,
      @Gtk4EntrySelHoldIdleCB, user_data);
  end;

var
  Entry: TGtk4Entry;
  AEdit: TCustomEdit;
  InStr, OutStr: string;
  UTF8In, UTF8Key: TUTF8Char;
  BytePos, CpLen: Integer;
  CharMsg: TLMChar;
  Eaten: Boolean;
begin
  Held := False;
  if not Gtk4IsLiveWidgetPointer(user_data) then exit;
  Entry := TGtk4Entry(user_data);
  if Entry.FSuppressInsertFeedback
  { the value a handler of the key sets (TGtk4SpinEdit.SetValue): GTK writes
    it while the key is still pending, and each digit came as a typed
    character (measured: OnUTF8KeyPress/OnKeyPress "9", "8" for Value := 98) }
  or ((Entry is TGtk4SpinEdit) and TGtk4SpinEdit(Entry).FCodeInsert) then
  begin
    { that one insertion only: OnChange comes after it and may let another
      key in (ProcessMessages) }
    if Entry is TGtk4SpinEdit then TGtk4SpinEdit(Entry).FCodeInsert := False;
    Gtk4SelHoldNoteChange(Entry.FSel);
    exit;
  end;
  Entry.FTypedMark := False;
  HeldSel := Entry.FSel;        { its own copy: a handler may run another key }
  Held := Gtk4SelHoldTake(Entry.FSel);
  Changes0 := Entry.FSel.Changes;
  Gtk4SelHoldGetCaret(editable, Bound0, Pos0);
  if (new_text = nil) or (new_len <= 0)
  or (Entry.LCLObject = nil) or not (Entry.LCLObject is TCustomEdit)
  or (csDesigning in Entry.LCLObject.ComponentState) then
  begin
    ApplyHeld;
    exit;
  end;
  AEdit := TCustomEdit(Entry.LCLObject);

  SetString(InStr, new_text, new_len);

  { NumbersOnly applies to EVERY insertion — typed, pasted, dropped, IM-committed
    — so it comes before the key-origin gate. The wrapper's insert-text handler
    (TGtk4Entry.InsertText) only ever fires for programmatic sets; typed text
    lands here on the delegate. Same semantics as the wrapper: an insertion
    containing any non-digit is rejected whole. Rejected text is stopped before
    the deferral below, so it never enters the deferred queue either.
    (CharCase needs nothing here: TCustomEdit.TextChanged applies it generically
    at the LCL level.) }
  if AEdit.NumbersOnly then
    for BytePos := 1 to Length(InStr) do
      if not (InStr[BytePos] in ['0'..'9']) then
      begin
        KeepHeld;
        g_signal_stop_emission_by_name(PGObject(editable), 'insert-text');
        exit;
      end;

  { key-origin gate: paste/programmatic inserts fire no key events. A deferred
    flush is key-originated by construction (its key may already be released). }
  if not (Entry.FDelegateKeyPending or Entry.FFlushingDeferred)
  or not Entry.CanSendLCLMessage then
  begin
    ApplyHeld;
    exit;
  end;

  { IM commit-order repair (see Gtk4EntryFlushDeferred above): a raw-key bypass
    insertion racing ahead of a pending commit is deferred until the commit
    lands. Matches only the pending key's own character during active preedit. }
  if (not Entry.FFlushingDeferred) and (Entry.FPreeditText <> '')
     and (InStr = Entry.FPendingKeyText) and (InStr <> Entry.FPreeditText) then
  begin
    ApplyHeld;
    if not Gtk4IsLiveWidgetPointer(user_data) then exit;
    Entry.FDeferredText := Entry.FDeferredText + InStr;
    g_signal_stop_emission_by_name(PGObject(editable), 'insert-text');
    exit;
  end;
  OutStr := '';
  BytePos := 1;
  while BytePos <= Length(InStr) do
  begin
    CpLen := UTF8CodepointSize(@InStr[BytePos]);
    if CpLen <= 0 then CpLen := 1;
    if BytePos + CpLen - 1 > Length(InStr) then CpLen := Length(InStr) - BytePos + 1;
    UTF8In := Copy(InStr, BytePos, CpLen);
    Inc(BytePos, CpLen);
    UTF8Key := UTF8In;
    Eaten := False;

    { form KeyPreview + control OnUTF8KeyPress (LCL walks parent forms first) }
    if AEdit.IntfUTF8KeyPress(UTF8Key, 1, False) or (UTF8Key = '') then
      Eaten := True;
    if not Entry.CanSendLCLMessage then begin ApplyHeld; exit; end;

    { classic single-byte OnKeyPress via CN_CHAR/LM_CHAR — mirrors the
      GtkEventKey character block used by non-native widgets. Not for a
      character the UTF-8 stage has replaced: that one is inserted as it is
      (qt5: TQtWidget.SlotKey sends the changed key and leaves; measured on
      qt5 and gtk2 with a CharCase combo box - no OnKeyPress) }
    if not Eaten and (Length(UTF8Key) = 1) and (UTF8Key = UTF8In) then
    begin
      FillChar(CharMsg{%H-}, SizeOf(CharMsg), 0);
      CharMsg.Msg := CN_CHAR;
      CharMsg.CharCode := Word(UTF8Key[1]);
      NotifyApplicationUserInput(AEdit, CharMsg.Msg);
      if not Entry.CanSendLCLMessage then begin ApplyHeld; exit; end;
      if (Entry.DeliverMessage(CharMsg, True) <> 0) or (CharMsg.CharCode = VK_UNKNOWN) then
        Eaten := True
      else
      begin
        if Char(CharMsg.CharCode) <> UTF8Key[1] then
          UTF8Key := Char(CharMsg.CharCode);   { handler replaced the char }
        { LM_CHAR is a notification; its Result does not mean "consume" (the
          default handler returns nonzero after dispatching). Only an explicitly
          zeroed CharCode eats the character here. }
        CharMsg.Msg := LM_CHAR;
        NotifyApplicationUserInput(AEdit, CharMsg.Msg);
        if not Entry.CanSendLCLMessage then begin ApplyHeld; exit; end;
        Entry.DeliverMessage(CharMsg, True);
        if not Entry.CanSendLCLMessage then begin ApplyHeld; exit; end;
        if CharMsg.CharCode = VK_UNKNOWN then
          Eaten := True
        else if Char(CharMsg.CharCode) <> UTF8Key[1] then
          UTF8Key := Char(CharMsg.CharCode);
      end;
      if not Entry.CanSendLCLMessage then begin ApplyHeld; exit; end;
    end;

    if not Eaten then
      OutStr := OutStr + UTF8Key;
  end;

  if OutStr = InStr then
  begin
    ApplyHeld;
    MarkTyped;
    exit;  { untouched — let the native insertion proceed }
  end;

  { the LCL consumed or changed the text: replace the native insertion }
  g_signal_stop_emission_by_name(PGObject(editable), 'insert-text');
  if OutStr = '' then
    KeepHeld
  else
  begin
    ApplyHeld;
    if not Gtk4IsLiveWidgetPointer(user_data) then exit;
    MarkTyped;
    Entry.FSuppressInsertFeedback := True;
    try
      editable^.insert_text(PgChar(OutStr), Length(OutStr), position);
    finally
      { its "changed" reaches the LCL: the edit may be gone }
      if Gtk4IsLiveWidgetPointer(user_data) then
        Entry.FSuppressInsertFeedback := False;
    end;
  end;
end;

procedure TGtk4Entry.InsertText(const atext:pchar;len:gint;var pos:gint;edt:TGtk4Entry);cdecl;
var
  i: integer;
  AEdit: TCustomEdit;
  AUpper, ALower: String;
begin
  AEdit := TCustomEdit(edt.LCLObject);

  if AEdit.NumbersOnly then
  begin
    for i := 0 to len-1 do
    begin
       if not (atext[i] in ['0'..'9']) then
       begin
         g_signal_stop_emission_by_name(PGObject(Self), 'insert-text');
         exit;
       end;
    end;
  end;

  { Handle CharCase: intercept insertion, stop original, insert converted text }
  case AEdit.CharCase of
    ecUpperCase:
    begin
      AUpper := UpperCase(Copy(atext, 1, len));
      if AUpper <> Copy(atext, 1, len) then
      begin
        g_signal_stop_emission_by_name(PGObject(Self), 'insert-text');
        PGtkEditable(edt.Widget)^.insert_text(PgChar(AUpper), Length(AUpper), @pos);
      end;
    end;
    ecLowerCase:
    begin
      ALower := LowerCase(Copy(atext, 1, len));
      if ALower <> Copy(atext, 1, len) then
      begin
        g_signal_stop_emission_by_name(PGObject(Self), 'insert-text');
        PGtkEditable(edt.Widget)^.insert_text(PgChar(ALower), Length(ALower), @pos);
      end;
    end;
  end;
end;

function TGtk4Entry.getText: String;
begin
  if IsValidHandle and IsWidgetOk then
    { GTK4: gtk_entry_get_text removed. Use GtkEditable interface. }
    Result := StrPas(gtk4_editable_get_text(Widget))
  else
    Result := '';
end;

procedure TGtk4Entry.setText(const AValue: String);
var
  W: PGtkWidget;
  Ed: PGtkEditable;
  Cur: PgChar;
  UndoWrite: TGtk4UndoWrite;
  Hidden: Boolean;
  CaretEnd, Deferred: Boolean;
  P, B0, P0: gint;
  Dg: PGtkEditable;
  Reported: PtrUInt;
  Msg: TLMessage;
  Seq0: Cardinal;
begin
  Deferred := False;
  { A programmatic set re-baselines the undo approximation: there is nothing to
    undo until the user edits away from this value. }
  FUndoBaseline := AValue;
  if not (IsValidHandle and IsWidgetOK) then
    Exit;
  ApplyPendingSelStart; { keep the "SelStart := a; Text := s" order }
  W := Widget;
  Ed := PGtkEditable(W);
  { "changed" runs OnChange, which may recreate the handle: the widget is kept
    for the calls below and Self is checked before it is used again }
  g_object_ref(PGObject(W));
  { Programmatic text must not fire OnKeyPress via the delegate insert-text
    hook (it is not key input). }
  FSuppressInsertFeedback := True;
  try
    { GTK4: gtk_entry_set_text removed. gtk_editable_set_text is a delete
      followed by an insert: two "changed" (OnChange fired twice and saw ''
      first) and two steps of the undo history (measured: after one typed
      character Ctrl+Z emptied the field). Text written by code is one
      change and not something the user can undo - like QLineEdit::setText:
      the same two operations are done here, the "changed" of the delete is
      not reported when an insert follows, and the undo history is emptied
      (Gtk4UndoWriteBegin). }
    UndoWrite := Gtk4UndoWriteBegin(Ed);
    Cur := gtk4_editable_get_text(W);
    Hidden := (AValue <> '') and (Cur <> nil) and (Cur^ <> #0);
    Reported := FChangesReported;
    g_object_freeze_notify(PGObject(W));
    try
      FSuppressChanged := Hidden;
      B0 := 0;
      P0 := 0;
      Dg := PGtkEditable(gtk_editable_get_delegate(Ed));
      if Dg <> nil then Gtk4SelHoldGetCaret(Dg, B0, P0);
      Seq0 := FSelCodeSeq;
      gtk_editable_delete_text(Ed, 0, -1);
      if Gtk4IsLiveWidgetPointer(Self) and (Widget = W) then
      begin
        FSuppressChanged := False;
        P := 0;
        { The caret goes behind the text, as QLineEdit::setText leaves it
          (measured on qt5, focused or not: a character typed next is
          appended, a text longer than the edit shows its end; gtk2 has
          the caret in front) - before OnChange runs, which may write the
          text again or set SelStart (measured: the caret of the outer
          write then replaced the one the handler had set; qt5 reports the
          change with the caret in place). So the "changed" of the insert
          is taken here and reported below. A spin edit keeps its own
          caret and its own reporting (the text is the value's). }
        CaretEnd := not (wtSpinEdit in WidgetType);
        FSuppressChanged := CaretEnd;
        gtk_editable_insert_text(Ed, PgChar(AValue), -1, @P);
        if CaretEnd and Gtk4IsLiveWidgetPointer(Self) and (Widget = W) then
        begin
          Deferred := not FSuppressChanged;   { Gtk4EntryChanged took it }
          FSuppressChanged := False;
          gtk_editable_set_position(Ed, P);
        end
        else if (not CaretEnd) and Gtk4IsLiveWidgetPointer(Self) and (Widget = W)
        and (Dg <> nil) and (PGtkEditable(gtk_editable_get_delegate(Ed)) = Dg) then
        begin
          { the spin button, a text that is no number (a number comes as
            the value, TGtk4SpinEdit.SetValue): the caret behind it, a
            selection where it was, as far as the new text goes (measured on
            qt5: Home, Text := '-' -> [1+0]; [0+2] selected -> [0+1]) - if
            OnChange has not set them itself }
          if Seq0 = FSelCodeSeq then
          begin
            if B0 = P0 then
            begin
              B0 := P;
              P0 := P;
            end;
            if B0 > P then B0 := P;
            if P0 > P then P0 := P;
            if not PGtkWidget(Dg)^.is_focus then B0 := P0;   { Gtk4SpinKeepCaret }
            gtk_editable_select_region(Dg, B0, P0);
            if B0 <> P0 then Gtk4SelClaimed;
            Gtk4SelHoldGuard(FSel, Dg, False, 0, 0);
          end;
        end;
      end;
    finally
      g_object_thaw_notify(PGObject(W));
    end;
    if Gtk4IsLiveWidgetPointer(Self) and (Widget = W) then
    begin
      Gtk4UndoWriteEnd(Ed, UndoWrite);
      Cur := gtk4_editable_get_text(W);
      if Cur <> nil then
        FUndoBaseline := Cur; { what the widget took (MaxLength, NumbersOnly) }
      if Deferred then
      begin
        if CanSendLCLMessage then
        begin
          Inc(FChangesReported);
          FillChar(Msg{%H-}, SizeOf(Msg), 0);
          Msg.Msg := CM_TEXTCHANGED;
          DeliverMessage(Msg);
        end;
      end
      else
      { the insert was refused altogether: the field was emptied and the only
        "changed" was the one not reported }
      if Hidden and (Reported = FChangesReported)
         and ((Cur = nil) or (Cur^ = #0)) and CanSendLCLMessage then
      begin
        FillChar(Msg{%H-}, SizeOf(Msg), 0);
        Msg.Msg := CM_TEXTCHANGED;
        DeliverMessage(Msg);
      end;
    end;
  finally
    if Gtk4IsLiveWidgetPointer(Self) then
    begin
      FSuppressInsertFeedback := False;
      FSuppressChanged := False;
    end;
    g_object_unref(PGObject(W));
  end;
end;

function TGtk4Entry.GetCanUndoState: Boolean;
begin
  Result := IsValidHandle and IsWidgetOk and (getText <> FUndoBaseline);
end;

{ Replaces the selection (inserts at the caret when there is none) with the
  operations a user edit is made of, so that it can be undone and leaves the
  caret behind the new text. The LCL default writes the whole text. One
  OnChange: the delete half of a replace is not reported. Replacing a
  selection with the same text does nothing (the default did not either). }
procedure TGtk4Entry.SetSelText(const AValue: String);
var
  W: PGtkWidget;
  Ed: PGtkEditable;
  S, E, P, P0, Room: gint;
  HasSel, Hidden, Same: Boolean;
  Old: PgChar;
  Ins: String;
  Reported: PtrUInt;
  Msg: TLMessage;
begin
  if not (IsValidHandle and IsWidgetOK) then Exit;
  ApplyPendingSelStart;
  W := Widget;
  Ed := PGtkEditable(W);
  S := 0; E := 0;
  HasSel := gtk_editable_get_selection_bounds(Ed, @S, @E) and (S <> E);
  if HasSel then
  begin
    Old := gtk_editable_get_chars(Ed, S, E);
    Same := (Old <> nil) and (StrPas(Old) = AValue);
    if Old <> nil then g_free(Old);
    if Same then
    begin
      { nothing to change; the caret ends behind the text like after a replace }
      gtk_editable_select_region(Ed, E, E);
      Exit;
    end;
  end
  else if AValue = '' then
    Exit;
  Hidden := HasSel and (AValue <> '');
  { "changed" runs OnChange, which may recreate the handle }
  g_object_ref(PGObject(W));
  FSuppressInsertFeedback := True;
  Reported := FChangesReported;
  try
    if HasSel then
    begin
      FSuppressChanged := Hidden;
      gtk_editable_delete_selection(Ed);
      if not (Gtk4IsLiveWidgetPointer(Self) and (Widget = W)) then Exit;
      FSuppressChanged := False;
    end;
    if AValue <> '' then
    begin
      { GTK 4.6.9 puts the whole string into the undo history when max-length
        cuts an insert, and undoing it then deletes text that was there before
        (measured: 'abc', max 5, 'WXYZ' after 'a', undo -> 'a'): only what
        fits is handed over }
      Ins := AValue;
      if Gtk4IsEntry(PGObject(W)) and (PGtkEntry(W)^.get_max_length > 0) then
      begin
        Room := PGtkEntry(W)^.get_max_length - gint(PGtkEntry(W)^.get_text_length);
        if Room < 0 then Room := 0;
        if UTF8Length(Ins) > Room then
          Ins := UTF8Copy(Ins, 1, Room);
      end;
      P := gtk_editable_get_position(Ed);
      P0 := P;
      if Ins <> '' then
      begin
        gtk_editable_insert_text(Ed, PgChar(Ins), -1, @P);
        if not (Gtk4IsLiveWidgetPointer(Self) and (Widget = W)) then Exit;
        { the caret goes behind the new text, unless OnChange placed it }
        S := 0; E := 0;
        if (gtk_editable_get_position(Ed) = P0)
           and not gtk_editable_get_selection_bounds(Ed, @S, @E) then
          gtk_editable_set_position(Ed, P);
      end;
      { nothing went in (NumbersOnly, MaxLength): the selection is gone and
        the only "changed" was the one not reported }
      if Hidden and (Reported = FChangesReported) and CanSendLCLMessage then
      begin
        FillChar(Msg{%H-}, SizeOf(Msg), 0);
        Msg.Msg := CM_TEXTCHANGED;
        DeliverMessage(Msg);
      end;
    end;
  finally
    if Gtk4IsLiveWidgetPointer(Self) then
    begin
      FSuppressInsertFeedback := False;
      FSuppressChanged := False;
    end;
    g_object_unref(PGObject(W));
  end;
end;

function TGtk4Entry.CreateWidget(const Params: TCreateParams): PGtkWidget;
begin
  Result := PGtkWidget(TGtkEntry.new);
  FWidgetType := FWidgetType + [wtEntry];
  fText:=Params.Caption;
  FUndoBaseline := Params.Caption;
  PrivateCursorPos := -1;
  PrivateSelection := -1;
end;

procedure TGtk4Entry.SetBounds(Left, Top, Width, Height: integer);
begin
  inherited SetBounds(Left, Top, Width, Height);
end;

procedure TGtk4Entry.InitializeWidget;
var
  ADelegate: PGtkEditable;
  AKeyRec, AFocusRec: PGtkEventController;
begin
  inherited InitializeWidget;

  Widget^.set_size_request(fParams.Width,fParams.Height);
  { GTK4: gtk_entry_set_text was removed. Use GtkEditable interface. }
  gtk4_editable_set_text(Widget, PgChar(fParams.Caption));

  Self.SetTextHint(TCustomEdit(Self.LCLObject).TextHint);
  Self.SetNumbersOnly(TCustomEdit(Self.LCLObject).NumbersOnly);
  { Apply initial border style — has_frame=False removes Adwaita entry chrome }
  Self.SetFrame(TCustomEdit(Self.LCLObject).BorderStyle = bsSingle);

  g_signal_connect_data(Widget, 'changed', TGCallback(@Gtk4EntryChanged), Self, nil, G_CONNECT_DEFAULT);
  g_signal_connect_data(Widget, 'insert-text', TGCallback(@TGtk4Entry.InsertText), Self, nil, G_CONNECT_DEFAULT);

  { Typed/IM-committed text arrives on the inner GtkText delegate, not the
    wrapper (see Gtk4EntryDelegateInsertTextCB). Hook it for OnKeyPress/
    KeyPreview, with a record-only capture key controller gating the hook to
    key-originated insertions. }
  ADelegate := gtk_editable_get_delegate(PGtkEditable(Widget));
  if ADelegate <> nil then
  begin
    g_signal_connect_data(PGObject(ADelegate), 'insert-text',
      TGCallback(@Gtk4EntryDelegateInsertTextCB), Self, nil, G_CONNECT_DEFAULT);
    { a character typed over a selection (TGtk4SelHold) }
    g_signal_connect_data(PGObject(ADelegate), 'delete-text',
      TGCallback(@Gtk4EntryDelegateDeleteTextCB), Self, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(PGObject(ADelegate), 'notify::selection-bound',
      TGCallback(@Gtk4EntryDelegateSelNotifyCB), Self, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(PGObject(ADelegate), 'notify::cursor-position',
      TGCallback(@Gtk4EntryDelegateSelNotifyCB), Self, nil, G_CONNECT_DEFAULT);
    { AFTER handler flushes text deferred by the IM commit-order repair right
      after the commit's own insertion (see Gtk4EntryFlushDeferred). }
    g_signal_connect_data(PGObject(ADelegate), 'insert-text',
      TGCallback(@Gtk4EntryDelegateInsertAfterCB), Self, nil, [G_CONNECT_AFTER]);
    g_signal_connect_data(PGObject(ADelegate), 'preedit-changed',
      TGCallback(@Gtk4EntryDelegatePreeditCB), Self, nil, G_CONNECT_DEFAULT);
    { clipboard notifications (LM_CUT/LM_COPY/LM_PASTE) come from the inner GtkText }
    g_signal_connect_data(PGObject(ADelegate), 'cut-clipboard',
      TGCallback(@Gtk4EditableCutCB), Self, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(PGObject(ADelegate), 'copy-clipboard',
      TGCallback(@Gtk4EditableCopyCB), Self, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(PGObject(ADelegate), 'paste-clipboard',
      TGCallback(@Gtk4EditablePasteCB), Self, nil, G_CONNECT_DEFAULT);
    AKeyRec := gtk4_event_controller_key_new;
    gtk_event_controller_set_propagation_phase(AKeyRec, GTK_PHASE_CAPTURE);
    g_signal_connect_data(AKeyRec, 'key-pressed',
      TGCallback(@Gtk4EntryDelegateKeyPressCB), Self, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(AKeyRec, 'key-released',
      TGCallback(@Gtk4EntryDelegateKeyReleaseCB), Self, nil, G_CONNECT_DEFAULT);
    gtk4_widget_add_controller(PGtkWidget(ADelegate), AKeyRec);
    { Keep an owned reference: if GTK destroys the entry before the wrapper
      (destroy_event path), the delegate finalizes and unrefs its controllers,
      and DetachEvents would otherwise disconnect through a freed object. }
    FDelegateKeyCtl := PGtkEventController(g_object_ref(PGObject(AKeyRec)));
    ComposeWatchText(PGtkWidget(ADelegate));
    AFocusRec := gtk4_event_controller_focus_new;
    g_signal_connect_data(AFocusRec, 'leave',
      TGCallback(@Gtk4EntryDelegateFocusLeaveCB), Self, nil, G_CONNECT_DEFAULT);
    gtk4_widget_add_controller(PGtkWidget(ADelegate), AFocusRec);
  end;
end;

function TGtk4Entry.KeyPreDispatchEnabled: Boolean;
begin
  Result := True;
end;

function TGtk4Entry.KeyCanTypeText(keyval: guint): Boolean;
begin
  Result := True;
end;

function TGtk4Entry.WasDeliveredAtCapture(AEv: PGdkEvent): Boolean;
begin
  Result := (AEv <> nil) and (FindDelivered(AEv) >= 0);
end;

function TGtk4Entry.ShadowHas(AKeyval: guint): Boolean;
var
  i: Integer;
begin
  for i := 0 to High(FGtkPressedShadow) do
    if FGtkPressedShadow[i] = AKeyval then
      exit(True);
  Result := False;
end;

procedure TGtk4Entry.ShadowAdd(AKeyval: guint);
begin
  if ShadowHas(AKeyval) then exit;           { GTK's hash table is a set }
  SetLength(FGtkPressedShadow, Length(FGtkPressedShadow) + 1);
  FGtkPressedShadow[High(FGtkPressedShadow)] := AKeyval;
end;

procedure TGtk4Entry.ShadowRemove(AKeyval: guint);
var
  i, j: Integer;
begin
  for i := 0 to High(FGtkPressedShadow) do
    if FGtkPressedShadow[i] = AKeyval then
    begin
      for j := i to High(FGtkPressedShadow) - 1 do
        FGtkPressedShadow[j] := FGtkPressedShadow[j + 1];
      SetLength(FGtkPressedShadow, Length(FGtkPressedShadow) - 1);
      exit;
    end;
end;

function TGtk4Entry.FindDelivered(AEv: PGdkEvent): Integer;
var
  i: Integer;
begin
  for i := 0 to High(FDelivered) do
    if FDelivered[i].Ev = AEv then
      exit(i);
  Result := -1;
end;

{ Registers AEv (owned reference) as delivered-in-progress. Bounded replay
  cache: at most 16 entries, the oldest COMPLETED entry is evicted first;
  in-progress entries are never evicted. }
function TGtk4Entry.AddDelivered(AEv: PGdkEvent): Integer;
const
  MaxDelivered = 16;
var
  i, j: Integer;
begin
  if Length(FDelivered) >= MaxDelivered then
  begin
    for i := 0 to High(FDelivered) do
      if not FDelivered[i].InProgress then
      begin
        gdk4_event_unref(FDelivered[i].Ev);
        for j := i to High(FDelivered) - 1 do
          FDelivered[j] := FDelivered[j + 1];
        SetLength(FDelivered, Length(FDelivered) - 1);
        break;
      end;
  end;
  SetLength(FDelivered, Length(FDelivered) + 1);
  Result := High(FDelivered);
  FDelivered[Result].Ev := gdk4_event_ref(AEv);
  FDelivered[Result].Consumed := False;
  FDelivered[Result].InProgress := True;
end;

{ A consumed press never reaches GtkText: mirror GTK's pressed_keys and close
  the key-origin gate of the insert-text hook (no insertion can come from it). }
procedure TGtk4Entry.FinalizeConsumedPress(AKeyval: guint);
begin
  ShadowAdd(AKeyval);
  FDelegateKeyPending := False;
  FPendingKeyText := '';
end;

procedure TGtk4Entry.DetachEvents;
var
  i: Integer;
  ADelegate: PGtkEditable;
begin
  { The delegate controller's callbacks carry Self: disconnect them before the
    wrapper goes away, then drop the owned event references. }
  if FDelegateKeyCtl <> nil then
  begin
    g_signal_handlers_disconnect_matched(PGObject(FDelegateKeyCtl),
      [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
    g_object_unref(PGObject(FDelegateKeyCtl));
    FDelegateKeyCtl := nil;
  end;
  for i := 0 to High(FDelivered) do
    if FDelivered[i].Ev <> nil then
      gdk4_event_unref(FDelivered[i].Ev);
  SetLength(FDelivered, 0);
  SetLength(FGtkPressedShadow, 0);
  if FSel.Idle <> 0 then
  begin
    g_source_remove(FSel.Idle);
    FSel.Idle := 0;
  end;
  { the handlers on the GtkText delegate carry Self too (the delegate can
    outlive the wrapper: a clipboard read holds a reference to it) }
  if (Widget <> nil) and Gtk4IsWidget(Widget) then
  begin
    ADelegate := gtk_editable_get_delegate(PGtkEditable(Widget));
    if ADelegate <> nil then
      g_signal_handlers_disconnect_matched(PGObject(ADelegate),
        [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
  end;
  inherited DetachEvents;
end;

{ The keys the text inside the spin button takes before the LCL key controller
  sees them (Return, Left/Right, Home/End, BackSpace, Delete, Insert,
  Ctrl+letter) are given to the LCL first, as in an edit (measured: no
  OnKeyDown for them, Return never reached the default button; qt5 and gtk2
  have both). Up/Down/Page Up/Page Down are not kept from the widget: see
  Gtk4EntryDelegateKeyPressCB and ArrowKeysNative. }
function TGtk4SpinEdit.KeyPreDispatchEnabled: Boolean;
begin
  Result := True;
end;

procedure TGtk4Entry.KeyReturnKept;
begin
end;

function Gtk4SpinOutputIdleCB(AData: gpointer): gboolean; cdecl;
var
  Spin: TGtk4SpinEdit;
  Ed: PGtkEditable;
begin
  Result := G_SOURCE_REMOVE_;
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  Spin := TGtk4SpinEdit(AData);
  Spin.FOutputIdle := 0;
  Spin.FOutputWriting := False;
  Spin.FRestoring := False;
  Spin.FFromText := False;
  if not Spin.FSelectAfter then Exit;
  Spin.FSelectAfter := False;
  if not Spin.IsWidgetOk then Exit;
  if (Spin.LCLObject <> nil) and (csDesigning in Spin.LCLObject.ComponentState) then Exit;
  Ed := PGtkEditable(gtk_editable_get_delegate(PGtkEditable(Spin.Widget)));
  if (Ed = nil) or not PGtkWidget(Ed)^.is_focus then Exit;
  gtk_editable_select_region(PGtkEditable(Spin.Widget), 0, -1);
  Gtk4SelClaimed;
  Gtk4SelHoldGuard(Spin.FSel, Ed, False, 0, 0);
end;

{ the caret and the selection of the spin button's text, for a write by the
  LCL: QSpinBox keeps the caret where the new text allows it (measured on
  qt5: End, Value := 678 -> [3+0]; here and on gtk2 the caret went to the
  front). A selection stays where it was; QSpinBox moves it behind its old
  end ([1+2] -> [3+2], all selected -> none), which is not followed. }
procedure Gtk4SpinKeepCaret(ASpin: TGtk4SpinEdit; AEd: PGtkEditable; ABound, APos: gint);
var
  B, P, L: gint;
begin
  if (AEd = nil) or not Gtk4IsLiveWidgetPointer(ASpin) or not ASpin.IsWidgetOk then Exit;
  if PGtkEditable(gtk_editable_get_delegate(PGtkEditable(ASpin.Widget))) <> AEd then Exit;
  Gtk4SelHoldGetCaret(AEd, B, P);
  if (B = ABound) and (P = APos) then Exit;
  L := g_utf8_strlen(gtk4_editable_get_text(ASpin.Widget), -1);
  if ABound > L then ABound := L;
  if APos > L then APos := L;
  { without the focus only the caret: a selection put back there is not
    guarded and was gone again in some runs (measured: 4 of 6) }
  if not PGtkWidget(AEd)^.is_focus then ABound := APos;
  gtk_editable_select_region(AEd, ABound, APos);
  { the write dropped the selection a moment ago (measured: the selection
    put back was gone again in some runs) }
  if ABound <> APos then Gtk4SelClaimed;
  Gtk4SelHoldGuard(ASpin.FSel, AEd, False, 0, 0);
end;

{ a call of ours that emits "output" is back: whatever it wrote is written }
procedure Gtk4SpinOutputDone(ASpin: TGtk4SpinEdit);
begin
  if Gtk4IsLiveWidgetPointer(ASpin) then
  begin
    ASpin.FOutputWriting := False;
    ASpin.FRestoring := False;
  end;
end;

{ "output": GtkSpinButton is going to write the text of its value, right after
  this emission (gtk_spin_button_value_changed, gtk_spin_button_set_value) -
  if the text is another one. FOutputWriting marks that write for
  Gtk4EntryChanged; it ends with the insert, or - nothing written - with a
  source that runs before the next event is taken (calls of ours end it
  themselves, Gtk4SpinOutputDone). The default does the writing (False). }
function Gtk4SpinOutputCB({%H-}ASpin: PGtkSpinButton; AData: gpointer): gboolean; cdecl;
begin
  Result := False;
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  { A step (Up, Down, Page keys, the buttons, the wheel) is the "output" that
    neither the LCL asked for nor an "input" came before (gtk_spin_button_update
    reads the text first). After it all of the new text is selected, as
    QAbstractSpinBox does (measured on qt5: Down, Page Down, button -> [0+n],
    a digit typed next replaces the value; here the caret was in front and
    the digit went before the value). From the source that runs when the
    text is written. }
  TGtk4SpinEdit(AData).FCodeInsert := TGtk4SpinEdit(AData).FCodeWrite;
  if TGtk4SpinEdit(AData).FFromText or TGtk4SpinEdit(AData).FCodeWrite then
    TGtk4SpinEdit(AData).FFromText := False
  else if gtk_widget_get_mapped(PGtkWidget(ASpin)) then
    { not the "output" of gtk_spin_button_realize }
    TGtk4SpinEdit(AData).FSelectAfter := True;
  TGtk4SpinEdit(AData).FOutputWriting := True;
  if TGtk4SpinEdit(AData).FOutputIdle = 0 then
    TGtk4SpinEdit(AData).FOutputIdle := g_idle_add_full(G_PRIORITY_HIGH,
      @Gtk4SpinOutputIdleCB, AData, nil);
end;

{ "input": an empty text is no value. GTK reads it as 0 (g_strtod of ''), so
  Return or leaving an emptied spin button set 0; qt5 and gtk2 keep the value
  it had (measured). That is the value the LCL has, which follows the text:
  the adjustment of GTK still has the one before the typing (measured: 7
  typed over 5 and deleted, Return gave 5; qt5 and gtk2 7). GTK then writes
  the text of that value; FRestoring marks that write as no change. }
function Gtk4SpinInputCB(ASpin: PGtkSpinButton; ANewValue: Pgdouble;
  AData: gpointer): gint; cdecl;
var
  AText: Pgchar;
  AObj: TWinControl;
  S: string;
  V: Double;
begin
  Result := 0;
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  TGtk4SpinEdit(AData).FFromText := True;   { the "output" that follows is no step }
  if (ANewValue = nil) or not Gtk4IsSpinButton(PGtkWidget(ASpin)) then Exit;
  AText := gtk4_editable_get_text(PGtkWidget(ASpin));
  { no more is a text that is no number (H14: a Hangul syllable before the
    digits and Return gave 0; the LCL reads such a text as the value it had) }
  S := '';
  if AText <> nil then
    S := StringReplace(StringReplace(string(AText), '.', DefaultFormatSettings.DecimalSeparator, [rfReplaceAll]),
      ',', DefaultFormatSettings.DecimalSeparator, [rfReplaceAll]);
  if not TryStrToFloat(S, V) then
  begin
    ANewValue^ := ASpin^.get_value;
    AObj := TGtk4SpinEdit(AData).LCLObject;
    if (AObj is TCustomFloatSpinEdit) and AObj.HandleAllocated
    and not (csDesigning in AObj.ComponentState) then
    begin
      ANewValue^ := TCustomFloatSpinEdit(AObj).Value;
      TGtk4SpinEdit(AData).FRestoring := True;
    end;
    Result := 1;
  end;
end;

procedure TGtk4SpinEdit.InitializeWidget;
begin
  inherited InitializeWidget;
  if not IsWidgetOk then Exit;
  g_signal_connect_data(Widget, 'output', TGCallback(@Gtk4SpinOutputCB), Self, nil, G_CONNECT_DEFAULT);
  g_signal_connect_data(Widget, 'input', TGCallback(@Gtk4SpinInputCB), Self, nil, G_CONNECT_DEFAULT);
  { neither can the text it was made with be undone }
  Gtk4UndoWriteEnd(PGtkEditable(Widget), Gtk4UndoWriteBegin(PGtkEditable(Widget)));
end;

procedure TGtk4SpinEdit.DetachEvents;
begin
  if FOutputIdle <> 0 then
  begin
    g_source_remove(FOutputIdle);
    FOutputIdle := 0;
  end;
  inherited DetachEvents;
end;

{ Return never reaches the text now, so its 'activate' does not run: do what
  GtkSpinButton does there (gtk_spin_button_activate) - take the typed text
  over as the value. }
procedure TGtk4SpinEdit.KeyReturnKept;
begin
  if IsWidgetOk and PGtkEditable(Widget)^.get_editable then
  begin
    PGtkSpinButton(Widget)^.update;
    Gtk4SpinOutputDone(Self);
  end;
end;

{ GtkSpinButton writes the text anew when the value is stepped (Up, Down, Page
  Up, Page Down) and when it takes the text over (Return; Tab - leaving). Those
  writes arrive at the delegate's insert-text while the key is down and came
  out as typed characters (measured: OnKeyPress '1','5' on Page Up). They are
  not: no such key types into a spin button, unless an input method is
  composing (then the caller keeps the key as before). }
function TGtk4SpinEdit.KeyCanTypeText(keyval: guint): Boolean;
begin
  Result := not ((keyval = GDK_KEY_Up) or (keyval = GDK_KEY_Down) or
    (keyval = GDK_KEY_KP_Up) or (keyval = GDK_KEY_KP_Down) or
    (keyval = GDK_KEY_Page_Up) or (keyval = GDK_KEY_Page_Down) or
    (keyval = GDK_KEY_KP_Page_Up) or (keyval = GDK_KEY_KP_Page_Down) or
    (keyval = GDK_KEY_Tab) or (keyval = GDK_KEY_KP_Tab) or
    (keyval = GDK_KEY_ISO_Left_Tab) or
    (keyval = GDK_KEY_Return) or (keyval = GDK_KEY_KP_Enter) or
    (keyval = GDK_KEY_ISO_Enter));
end;

procedure TGtk4Entry.UpdateWidgetConstraints;
begin
  { Measuring GtkEntry very early can trigger unstable IM-module paths
    (seen with GTK4+fcitx during startup). Keep conservative constraints. }
  if LCLObject = nil then Exit;
  if (fParams.Height > 0) and (fParams.Height > LCLObject.Constraints.MinHeight) then
    LCLObject.Constraints.MinHeight := fParams.Height
  else if LCLObject.Constraints.MinHeight < 24 then
    LCLObject.Constraints.MinHeight := 24;
end;

procedure TGtk4Entry.SetPasswordChar(APasswordChar: Char);
var
  PWChar: Integer;
begin
  if IsWidgetOK and Gtk4IsEntry(Widget) then
  begin
    PWChar := ord(APasswordChar);
    if (PWChar < 192) or (PWChar = ord('*')) then
      PWChar := 9679;
    PGtkEntry(Widget)^.set_invisible_char(PWChar);
  end;
end;

procedure TGtk4Entry.SetNumbersOnly(ANumbersOnly:boolean);
const
  ips:array[boolean]of TGtkInputPurpose=(GTK_INPUT_PURPOSE_FREE_FORM,GTK_INPUT_PURPOSE_NUMBER);
begin
  // this is not enough for numeric input - it is just a hint for GUI
  if IsWidgetOK and Gtk4IsEntry(Widget) then
    PGtkEntry(Widget)^.set_input_purpose(ips[ANumbersOnly]);
end;

procedure TGtk4Entry.SetTextHint(const AHint: string);
begin
  { Clearing must reach the native placeholder too — the old guard
    (AHint <> '') left a stale placeholder visible after the LCL
    TextHint was set back to empty. }
  if IsWidgetOK and Gtk4IsEntry(Widget) then
  begin
    if AHint <> '' then
      PGtkEntry(Widget)^.set_placeholder_text(PgChar(AHint))
    else
      PGtkEntry(Widget)^.set_placeholder_text(nil);
  end;
end;

procedure TGtk4Entry.SetFrame(const aborder: boolean);
begin
  if IsWidgetOk and Gtk4IsEntry(Widget) then
    PGtkEntry(Widget)^.set_has_frame(aborder);
end;

function TGtk4Entry.GetTextHint:string;

begin
  if IsWidgetOK and Gtk4IsEntry(Widget) then
    Result:=PGtkEntry(Widget)^.get_placeholder_text()
  else
    Result:='';
end;

procedure TGtk4Entry.SetEchoMode(AVisible: Boolean);
begin
  if IsWidgetOK and Gtk4IsEntry(Widget) then
    PGtkEntry(Widget)^.set_visibility(AVisible);
end;

procedure TGtk4Entry.SetMaxLength(AMaxLength: Integer);
begin
  if IsWidgetOK and Gtk4IsEntry(Widget) then
  begin
    ApplyPendingSelStart; { set_max_length may truncate the text }
    PGtkEntry(Widget)^.set_max_length(AMaxLength);
    PGtkEntry(Widget)^.set_width_chars(AMaxLength);
  end;

end;

function TGtk4Entry.IsWidgetOk: Boolean;
begin
  Result := (Widget <> nil) and Gtk4IsEntry(Widget);
end;

{ TGtk4SpinEdit }

function TGtk4SpinEdit.GetMaximum: Double;
var
  AFloat: gdouble;
begin
  Result := 0;
  if IsWidgetOk then
    PGtkSpinButton(Widget)^.get_range(@AFloat ,@Result);
end;

function TGtk4SpinEdit.GetMinimum: Double;
var
  AFloat: gdouble;
begin
  Result := 0;
  if IsWidgetOk then
    PGtkSpinButton(Widget)^.get_range(@Result ,@AFloat);
end;

function TGtk4SpinEdit.GetNumDigits: Integer;
begin
  Result := 0;
  if IsWidgetOk then
    Result := Integer(PGtkSpinButton(Widget)^.get_digits);
end;

function TGtk4SpinEdit.GetNumeric: Boolean;
begin
  Result := False;
  if IsWidgetOk then
    Result := PGtkSpinButton(Widget)^.get_numeric;
end;

function TGtk4SpinEdit.GetStep: Double;
var
  AFloat: Double;
begin
  Result := 0;
  if IsWidgetOk then
    PGtkSpinButton(Widget)^.get_increments(@Result, @AFloat);
end;

function TGtk4SpinEdit.GetValue: Double;
begin
  { Pure getter: the adjustment value. Do NOT call gtk_spin_button_update
    here - it rewrites the entry text and emits 'changed', which re-enters
    the LCL (TextChanged -> Value) without bound. The LCL value is read from
    the entry text by TGtk4WSCustomFloatSpinEdit.GetValue, as on gtk2. }
  Result := 0;
  if IsWidgetOk then
    Result := PGtkSpinButton(Widget)^.get_value;
end;

procedure TGtk4SpinEdit.SetNumDigits(AValue: Integer);
begin
  if IsWidgetOk then
  begin
    ApplyPendingSelStart; { set_digits reformats the text }
    FCodeWrite := True;
    PGtkSpinButton(Widget)^.set_digits(GUint(AValue));
    if not Gtk4IsLiveWidgetPointer(Self) then Exit;
    FCodeWrite := False;
    FCodeInsert := False;
    Gtk4SpinOutputDone(Self);
  end;
end;

procedure TGtk4SpinEdit.SetNumeric(AValue: Boolean);
begin
  if IsWidgetOk then
    PGtkSpinButton(Widget)^.set_numeric(AValue);
end;

procedure TGtk4SpinEdit.SetStep(AValue: Double);
var
  AStep: gdouble;
  APage: gdouble;
begin
  if IsWidgetOk then
  begin
    PGtkSpinButton(Widget)^.get_increments(@AStep, @APage);
    PGtkSpinButton(Widget)^.set_increments(AValue, APage);
  end;
end;

procedure TGtk4SpinEdit.SetValue(AValue: Double);
var
  Ed: PGtkEditable;
  B, P: gint;
  Seq: Cardinal;
begin
  if IsWidgetOk then
  begin
    ApplyPendingSelStart; { set_value rewrites the text }
    Ed := PGtkEditable(gtk_editable_get_delegate(PGtkEditable(Widget)));
    B := 0;
    P := 0;
    if Ed <> nil then Gtk4SelHoldGetCaret(Ed, B, P);
    Seq := FSelCodeSeq;
    FCodeWrite := True;
    PGtkSpinButton(Widget)^.set_value(AValue);
    if not Gtk4IsLiveWidgetPointer(Self) then Exit;
    FCodeWrite := False;
    FCodeInsert := False;
    Gtk4SpinOutputDone(Self);
    { not where OnChange has set them itself (measured on qt5: the handler's
      selection stays) }
    if Seq = FSelCodeSeq then
      Gtk4SpinKeepCaret(Self, Ed, B, P);
  end;
end;

function gtk4_event_controller_scroll_get_type: TGType; cdecl;
  external LazGtk4_library name 'gtk_event_controller_scroll_get_type';

{ The wheel does not step the value and does not take the focus: turned over a
  spin edit it changed the number of a form that was only being scrolled
  (measured; qt5 leaves the value and the focus alone). GtkSpinButton's own
  scroll controller is switched off; the event goes on to the LCL
  (OnMouseWheel) and to a scrolling parent. For a widget just made, before the
  LCL adds a controller of its own. }
procedure Gtk4DropWheelControllers(AWidget: PGtkWidget);
var
  AList: PGListModel;
  i: guint;
  ACtl: PGObject;
begin
  if AWidget = nil then Exit;
  AList := gtk4_widget_observe_controllers(AWidget);
  if AList = nil then Exit;
  i := 0;
  while i < g_list_model_get_n_items(AList) do
  begin
    ACtl := g_list_model_get_object(AList, i);
    if ACtl <> nil then
    begin
      if g_type_check_instance_is_a(PGTypeInstance(ACtl), gtk4_event_controller_scroll_get_type) then
        gtk_event_controller_set_propagation_phase(PGtkEventController(ACtl), GTK_PHASE_NONE);
      g_object_unref(ACtl);
    end;
    Inc(i);
  end;
  g_object_unref(PGObject(AList));
end;

function TGtk4SpinEdit.CreateWidget(const Params: TCreateParams): PGtkWidget;
var
  ASpin: TCustomFloatSpinEdit;
  AMin, AMax, AStep: Double;
begin
  PrivateCursorPos := -1;
  PrivateSelection := -1;
  { Read the double properties (TCustomFloatSpinEdit): the TCustomSpinEdit
    integer getters round them, so a TFloatSpinEdit with Increment 0.25 gave
    step 0 and gtk_spin_button_new_with_range returned NULL. GTK requires
    min <= max and step <> 0; LCL treats Max <= Min as "no limit"
    (TCustomFloatSpinEdit.GetLimitedValue). UpdateControl re-applies the real
    range/step right after handle creation. }
  ASpin := TCustomFloatSpinEdit(LCLObject);
  FWidgetType := FWidgetType + [wtSpinEdit];
  if ASpin.MaxValue > ASpin.MinValue then
  begin
    AMin := ASpin.MinValue;
    AMax := ASpin.MaxValue;
  end else
  begin
    AMin := -MaxDouble;
    AMax := MaxDouble;
  end;
  AStep := ASpin.Increment;
  if AStep <= 0 then
    AStep := 1;
  Result := TGtkSpinButton.new_with_range(AMin, AMax, AStep);
  Gtk4DropWheelControllers(Result);
end;

{ Up/Down change the value (GtkSpinButton's own key handling) }
function TGtk4SpinEdit.ArrowKeysNative: Boolean;
begin
  Result := True;
end;

function TGtk4SpinEdit.EatArrowKeys(const AKey: Word): Boolean;
begin
  Result := False;
end;

function TGtk4SpinEdit.IsWidgetOk: Boolean;
begin
  Result := (Widget <> nil) and Gtk4IsSpinButton(Widget);
end;

procedure TGtk4SpinEdit.SetRange(AMin, AMax: Double);
begin
  if IsWidgetOk then
  begin
    ApplyPendingSelStart; { set_range may clamp the value and rewrite the text }
    FCodeWrite := True;
    PGtkSpinButton(Widget)^.set_range(AMin, AMax);
    if not Gtk4IsLiveWidgetPointer(Self) then Exit;
    FCodeWrite := False;
    FCodeInsert := False;
    Gtk4SpinOutputDone(Self);
  end;
end;

{ TGtk4Range }

procedure Gtk4RangeChanged({%H-}ARange: PGtkRange; AData: gPointer); cdecl;
var
  Msg: TLMessage;
begin
  if (AData <> nil) and Gtk4IsLiveWidgetPointer(AData) then
  begin
    if TGtk4Widget(AData).InUpdate then
      Exit;
    { Design mode: a click/drag on the trough changes the native GtkRange
      value; do not report it back to the LCL or the design-time Position
      would be corrupted. The designer handles the click for selection. }
    if Assigned(TGtk4Widget(AData).LCLObject) and
       (csDesigning in TGtk4Widget(AData).LCLObject.ComponentState) then
      Exit;
    FillChar(Msg{%H-}, SizeOf(Msg), #0);
    Msg.Msg := LM_CHANGED;
    TGtk4Widget(AData).DeliverMessage(Msg);
  end;
end;

function TGtk4Range.GetPosition: Integer;
var
  AAdj: PGtkAdjustment;
begin
  Result := 0;
  if not IsWidgetOK then Exit;
  { GTK4: GtkScrollbar is NOT a GtkRange — use adjustment API }
  if wtScrollBar in FWidgetType then
  begin
    AAdj := gtk4_scrollbar_get_adjustment(Widget);
    if AAdj <> nil then Result := Round(AAdj^.get_value);
  end
  else
    Result := Round(PGtkRange(Widget)^.get_value);
end;

function TGtk4Range.GetRange: TPoint;
begin
  Result := Point(0, 0);
  if not IsWidgetOK then Exit;
  { GTK4: GtkScrollbar is NOT a GtkRange }
  if not (wtScrollBar in FWidgetType) then
    PGtkRange(Widget)^.get_slider_range(@Result.X, @Result.Y);
end;

procedure TGtk4Range.SetPosition(AValue: Integer);
var
  AAdj: PGtkAdjustment;
begin
  if not IsWidgetOK then Exit;
  if wtScrollBar in FWidgetType then
  begin
    AAdj := gtk4_scrollbar_get_adjustment(Widget);
    if AAdj <> nil then AAdj^.set_value(gDouble(AValue));
  end
  else
    PGtkRange(Widget)^.set_value(gDouble(AValue));
end;

procedure TGtk4Range.SetRange(AValue: TPoint);
var
  dx,dy: gdouble;
begin
  if not IsWidgetOK then Exit;
  { GTK4: GtkScrollbar has no set_range equivalent }
  if not (wtScrollBar in FWidgetType) then
  begin
    dx := AValue.X;
    dy := AValue.Y;
    PGtkRange(Widget)^.set_range(dx, dy);
  end;
end;

procedure TGtk4Range.InitializeWidget;
begin
  inherited InitializeWidget;
  { GTK4: GtkScrollbar no longer inherits from GtkRange, so 'value-changed'
    signal only exists on true GtkRange widgets (GtkScale). ScrollBar handles
    its own value-changed via adjustment signal in CreateWidget. }
  if not (wtScrollBar in FWidgetType) then
    g_signal_connect_data(GetContainerWidget, 'value-changed', TGCallback(@Gtk4RangeChanged), Self, nil, G_CONNECT_DEFAULT);
end;

procedure TGtk4Range.SetStep(AStep: Integer; APageSize: Integer);
var
  AAdj: PGtkAdjustment;
begin
  if not IsWidgetOk then Exit;
  if wtScrollBar in FWidgetType then
  begin
    AAdj := gtk4_scrollbar_get_adjustment(Widget);
    if AAdj <> nil then
    begin
      AAdj^.set_step_increment(gDouble(AStep));
      AAdj^.set_page_increment(gDouble(APageSize));
    end;
  end
  else
    PGtkRange(Widget)^.set_increments(gDouble(AStep), gDouble(APageSize));
end;

{ TGtk4TrackBar }

{ the slider moves by the arrow keys }
function TGtk4TrackBar.ArrowKeysNative: Boolean;
begin
  Result := True;
end;

{ Page Up / Page Down: by PageSize. GtkRange goes to the next tick mark instead
  when there are marks (measured: 1 with Frequency 1 and PageSize 2; qt5 2, a
  GtkScale without marks too). The directions are those of GtkRange
  (should_invert_move), which are the ones of qt5. }
function TGtk4TrackBar.KeyLeftByLCL(AVK: Word; state: TGdkModifierType): Boolean;
var
  AAdj: PGtkAdjustment;
  AVal: gdouble;
  Up: Boolean;
begin
  Result := False;
  if not (AVK in [VK_PRIOR, VK_NEXT]) or not IsWidgetOK then Exit;
  if csDesigning in LCLObject.ComponentState then Exit;
  if state * [GDK_SHIFT_MASK, GDK_CONTROL_MASK, GDK_MOD1_MASK] <> [] then Exit;
  AAdj := PGtkRange(Widget)^.get_adjustment;
  if (AAdj = nil) or (AAdj^.get_page_increment <= 0) then Exit;
  Result := True;
  Up := (AVK = VK_PRIOR) xor GetReversed;
  if FOrientation = trVertical then Up := not Up;
  AVal := PGtkRange(Widget)^.get_value;
  if Up then
    AVal := AVal + AAdj^.get_page_increment
  else
    AVal := AVal - AAdj^.get_page_increment;
  { limited to the range by GTK; "value-changed" tells the LCL }
  PGtkRange(Widget)^.set_value(AVal);
end;

{ no text: character keys come as key presses, see TGtk4Button }
function TGtk4TrackBar.KeyControllerUsesIM: Boolean;
begin
  Result := False;
end;

function TGtk4TrackBar.GetReversed: Boolean;
begin
  Result := False;
  if IsWidgetOK then
    Result := PGtkScale(Widget)^.get_inverted;
end;

procedure TGtk4TrackBar.SetReversed(AValue: Boolean);
begin
  if IsWidgetOK then
    PGtkScale(Widget)^.set_inverted(AValue);
end;

function TGtk4TrackBar.CreateWidget(const Params: TCreateParams): PGtkWidget;
var
  ATrack: TCustomTrackBar;
begin
  ATrack := TCustomTrackBar(LCLObject);
  FWidgetType := FWidgetType + [wtTrackBar];

 { Result := TGtkHBox.new(1,0);
  fCentralWidget:=PGtkWidget(TGtkScale.new(Ord(ATrack.Orientation), nil));
  PgtkBox(Result)^.add(fCentralWidget);}

  Result :=PGtkWidget(TGtkScale.new(TGtkOrientation(ATrack.Orientation), nil));

  FOrientation := ATrack.Orientation;
  if ATrack.Reversed then
    PGtkScale(Result)^.set_inverted(True);
  PGtkScale(Result)^.set_digits(0);
end;

procedure TGtk4TrackBar.SetBounds(ALeft, ATop, AWidth, AHeight: integer);
begin
  Widget^.set_size_request(AWidth,AHeight);
  inherited SetBounds(ALeft, ATop, AWidth, AHeight);
end;

function TGtk4TrackBar.GetTrackBarOrientation: TTrackBarOrientation;
begin
  Result := FOrientation;
end;

procedure TGtk4TrackBar.SetScalePos(AValue: TTrackBarScalePos);
begin
  if IsWidgetOK then
    PGtkScale(Widget)^.set_value_pos(TGtkPositionType(AValue));
end;

procedure TGtk4TrackBar.SetTickMarks(AValue: TTickMark; ATickStyle: TTickStyle);
var
  fldw: Integer;
  i,cnt: Int64; { Int64: Max near High(Integer) must not wrap the loop/span }
  Track:TCustomTrackbar;
const
  tick_map:array[TTrackBarOrientation,0..1] of TGtkPositionType =
    ((GTK_POS_TOP,GTK_POS_BOTTOM), // trHorizontal
     (GTK_POS_LEFT,GTK_POS_RIGHT) // trVertical
    );
begin
  if IsWidgetOK then
  begin
    PGtkScale(Widget)^.set_draw_value(ATickStyle <> tsNone);
    if ATickStyle = tsNone then
      PGtkScale(Widget)^.clear_marks
    else
    begin
      PGtkScale(Widget)^.clear_marks;
      Track:=TCustomTrackbar(LCLObject);
      if Track.Frequency > 0 then
      begin
        { Place tick marks at Frequency intervals (matching Qt5 behavior) }
        if Track.Orientation=trHorizontal then
          fldw:=Track.Width
        else
          fldw:=Track.Height;
        cnt:=round(abs(Int64(Track.Max)-Int64(Track.Min))/Track.Frequency);
        { Guard: skip if marks would be too dense for the widget size.
          Compare the mark COUNT against the widget pixel size (at least
          ~1px per mark). The old test compared cnt*Frequency — the range
          span in range units — against pixels, so any range wider than
          the widget in numeric value (e.g. 0..1000 on a 420px track)
          silently drew no marks even when only a handful were due. }
        if cnt < fldw then
        begin
          i := Track.Min;
          while i <= Track.Max do
          begin
            if AValue in [tmBoth, tmTopLeft] then
              PGtkScale(Widget)^.add_mark(gDouble(i), tick_map[Track.Orientation,0], nil);
            if AValue in [tmBoth, tmBottomRight] then
              PGtkScale(Widget)^.add_mark(gDouble(i), tick_map[Track.Orientation,1], nil);
            i := i + Track.Frequency;
          end;
        end;
      end;
    end;
  end;
end;

{ TGtk4ScrollBar }

{ GTK4: GtkScrollbar no longer inherits from GtkRange.
  Must use gtk4_scrollbar_get_adjustment instead of PGtkRange cast. }

{ Adjustment value-changed for a standalone TScrollBar. Deliver the new
  position as LM_HSCROLL/LM_VSCROLL so the LCL scroll path (DoScroll) runs:
  it fires OnScroll, clamps, and updates Position (which fires OnChange) —
  matching GTK2 (Gtk2RangeScrollCB) and Qt5. Never feed the adjustment
  upper back into TScrollBar.SetParams: doing so grew LCL Max by PageSize
  on every native change (see Gtk4ScrollAdjChangedCB for the same pattern
  on scrolled windows). }
procedure Gtk4ScrollBarAdjChangedCB(AAdj: PGtkAdjustment; AData: TGtk4ScrollBar); cdecl;
var
  Msg: TLMVScroll;
  AValue, AMaxValue: gdouble;
begin
  if (AAdj = nil) or (AData = nil) then Exit;
  if not Gtk4IsLiveWidgetPointer(AData) then Exit;
  if (AData.LCLObject = nil) or AData.InUpdate then Exit;
  { Design mode: do not report native changes back or the design-time
    Position would be corrupted (same rule as Gtk4RangeChanged). }
  if csDesigning in AData.LCLObject.ComponentState then Exit;

  FillChar(Msg{%H-}, SizeOf(Msg), #0);
  if TCustomScrollBar(AData.LCLObject).Kind = sbHorizontal then
    Msg.Msg := LM_HSCROLL
  else
    Msg.Msg := LM_VSCROLL;

  AValue := AAdj^.get_value;
  if AAdj^.get_page_size > 0 then
    AMaxValue := AAdj^.get_upper - AAdj^.get_page_size
  else
    AMaxValue := AAdj^.get_upper;
  if AValue > AMaxValue then
    AValue := AMaxValue;
  if AValue < AAdj^.get_lower then
    AValue := AAdj^.get_lower;

  { GTK moves the value in several steps (a click in the trough is animated)
    and they are fractions: two steps that round to the position the LCL
    already has would be two OnScroll calls for nothing. }
  if Round(AValue) = TCustomScrollBar(AData.LCLObject).Position then Exit;

  with Msg do
  begin
    Pos := Round(AValue);
    if Pos < High(SmallPos) then
      SmallPos := Pos
    else
      SmallPos := High(SmallPos);
    ScrollBar := HWND(AData);
    { GtkAdjustment value-changed carries no scroll-type detail (unlike
      GtkRange change-value on gtk2), so report a plain position change. }
    ScrollCode := SB_THUMBPOSITION;
  end;
  DeliverMessage(AData.LCLObject, Msg);
end;

procedure TGtk4ScrollBar.DetachEvents;
var
  AAdj: PGtkAdjustment;
begin
  { Disconnect value-changed from Adjustment (child GObject, not FWidget) }
  if IsWidgetOk then
  begin
    AAdj := gtk4_scrollbar_get_adjustment(Widget);
    if AAdj <> nil then
      g_signal_handlers_disconnect_matched(PGObject(AAdj),
        [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
  end;
  inherited DetachEvents;
end;

function TGtk4ScrollBar.CreateWidget(const Params: TCreateParams): PGtkWidget;
var
  AScrollbar: TCustomScrollBar;
  AAdj: PGtkAdjustment;
begin
  AScrollBar := TCustomScrollBar(LCLObject);
  FWidgetType := FWidgetType + [wtScrollBar];
  Result := TGtkScrollbar.new(TGtkOrientation(AScrollBar.Kind), nil);
  AAdj := gtk4_scrollbar_get_adjustment(Result);
  if AAdj <> nil then
    with AScrollBar do
    begin
      { upper = Max like gtk2 (gtk clamps the reachable value to
        upper - page_size). upper = Max + PageSize let the native value
        exceed the LCL maximum and snap back. }
      AAdj^.configure(Position, Min, Max,
        SmallChange, LargeChange, PageSize);
      AAdj^.set_value(Position);
      g_signal_connect_data(AAdj,
           'value-changed', TGCallback(@Gtk4ScrollBarAdjChangedCB), Self, nil, G_CONNECT_DEFAULT);
    end;
end;

procedure TGtk4ScrollBar.SetParams;
var
  AAdj: PGtkAdjustment;
begin
  if not IsWidgetOk then
    exit;
  AAdj := gtk4_scrollbar_get_adjustment(Widget);
  if AAdj = nil then Exit;
  with TCustomScrollbar(LCLObject) do
  begin
    { upper = Max like gtk2 — see CreateWidget }
    AAdj^.configure(Position, Min, Max,
      SmallChange, LargeChange, PageSize);
    AAdj^.set_value(Position);
    AAdj^.changed;
  end;
end;

{ TGtk4Calendar }

procedure Gtk4CalendarDaySelected({%H-}ACalendar: PGtkCalendar; AData: gpointer); cdecl;
var
  Msg: TLMessage;
begin
  if (AData <> nil) and Gtk4IsLiveWidgetPointer(AData) then
  begin
    { Design mode: clicking a day changes the native GtkCalendar date; do not
      report it back to the LCL or the design-time Date would be corrupted. }
    if Assigned(TGtk4Calendar(AData).LCLObject) and
       (csDesigning in TGtk4Calendar(AData).LCLObject.ComponentState) then
      Exit;
    TGtk4Calendar(AData).ClampDate;
    if not TGtk4Calendar(AData).InUpdate then
    begin
      FillChar(Msg{%H-}, SizeOf(Msg), #0);
      Msg.Msg := LM_DAYCHANGED;
      TGtk4Calendar(AData).DeliverMessage(Msg);
    end;
  end;
end;

{ Connected to notify::month — the only complete month-change hook: every
  GtkCalendar month change (arrow buttons, adjacent-month day cells, DnD,
  programmatic select_day) funnels through gtk_calendar_select_day, which
  emits notify::month (gtkcalendar.c). The prev/next-month SIGNALS fire for
  the header arrows only, so connecting those missed the other paths. }
procedure Gtk4CalendarMonthChanged({%H-}AObject: PGObject;
  {%H-}pspec: PGParamSpec; AData: gpointer); cdecl;
var
  Msg: TLMessage;
begin
  if (AData <> nil) and Gtk4IsLiveWidgetPointer(AData) then
  begin
    if Assigned(TGtk4Calendar(AData).LCLObject) and
       (csDesigning in TGtk4Calendar(AData).LCLObject.ComponentState) then
      Exit;
    if not TGtk4Calendar(AData).InUpdate then
    begin
      FillChar(Msg{%H-}, SizeOf(Msg), #0);
      Msg.Msg := LM_MONTHCHANGED;
      TGtk4Calendar(AData).DeliverMessage(Msg);
    end;
  end;
end;

{ Connected to notify::year — see Gtk4CalendarMonthChanged for why the
  property notification, not the prev/next-year arrow signals, is used. }
procedure Gtk4CalendarYearChanged({%H-}AObject: PGObject;
  {%H-}pspec: PGParamSpec; AData: gpointer); cdecl;
var
  Msg: TLMessage;
begin
  if (AData <> nil) and Gtk4IsLiveWidgetPointer(AData) then
  begin
    if Assigned(TGtk4Calendar(AData).LCLObject) and
       (csDesigning in TGtk4Calendar(AData).LCLObject.ComponentState) then
      Exit;
    if not TGtk4Calendar(AData).InUpdate then
    begin
      FillChar(Msg{%H-}, SizeOf(Msg), #0);
      Msg.Msg := LM_YEARCHANGED;
      TGtk4Calendar(AData).DeliverMessage(Msg);
    end;
  end;
end;

function TGtk4Calendar.CreateWidget(const Params: TCreateParams): PGtkWidget;
begin
  FWidgetType := [wtWidget, wtCalendar];
  Result := TGtkCalendar.new;
  Result^.set_can_focus(True);
  gtk4_widget_set_focusable(Result, True);
  { Connect Calendar change signals → LCL OnDayChanged/OnMonthChanged/OnYearChanged.
    Signals are on FWidget itself (no wrapper), so base DestroyWidget disconnects them. }
  g_signal_connect_data(PGObject(Result),
    'day-selected', TGCallback(@Gtk4CalendarDaySelected), Self, nil, G_CONNECT_DEFAULT);
  { GTK4 GtkCalendar has no 'month-changed' signal (GTK3 leftover;
    connecting it only produced a GLib "signal is invalid" warning).
    notify::month / notify::year are the complete replacements: every
    month/year change funnels through gtk_calendar_select_day, which emits
    them — the prev/next-month/year SIGNALS only fire for the header
    arrows and would miss adjacent-month day clicks, DnD, and programmatic
    changes. }
  g_signal_connect_data(PGObject(Result),
    'notify::month', TGCallback(@Gtk4CalendarMonthChanged), Self, nil, G_CONNECT_DEFAULT);
  g_signal_connect_data(PGObject(Result),
    'notify::year', TGCallback(@Gtk4CalendarYearChanged), Self, nil, G_CONNECT_DEFAULT);
end;

{ GTK4 calendar dates go through GDateTime (see the compat bindings): the
  legacy binding helpers keep the GTK3 shapes — select_day(guint) passed an
  integer as a GDateTime pointer (access violation, runtime-confirmed) and
  get_date's out-params were never written. The wrapper keeps the GTK3
  ZERO-BASED month contract the WS layer already applies (+1/-1). }
procedure TGtk4Calendar.GetDate(out AYear, AMonth, ADay: LongWord);
var
  dt: PGDateTime;
begin
  AYear := 0;
  AMonth := 0;
  ADay := 0;
  if not IsWidgetOk then Exit;
  dt := gtk4_calendar_get_date(PGtkCalendar(GetContainerWidget));
  if dt = nil then Exit;
  AYear := LongWord(g_date_time_get_year(dt));
  AMonth := LongWord(g_date_time_get_month(dt) - 1); { zero-based contract }
  ADay := LongWord(g_date_time_get_day_of_month(dt));
  g_date_time_unref(dt);
end;

procedure TGtk4Calendar.SetDate(const AYear, AMonth, ADay: LongWord);
var
  dt: PGDateTime;
begin
  if not IsWidgetOK then Exit;
  dt := g_date_time_new_local(gint(AYear), gint(AMonth) + 1, gint(ADay),
    0, 0, 0);
  if dt = nil then Exit; { invalid date components }
  gtk4_calendar_select_day(PGtkCalendar(GetContainerWidget), dt);
  g_date_time_unref(dt);
end;

procedure TGtk4Calendar.SetDisplayOptions(
  const ADisplayOptions: TGtkCalendarDisplayOptions);
begin
  if IsWidgetOK then
    PGtkCalendar(GetContainerWidget)^.set_display_options(ADisplayOptions);
end;

procedure TGtk4Calendar.ClampDate;
var
  Year, Month, Day: LongWord;
  CurDate, ClampedDate: TDateTime;
  Y, M, D: Word;
begin
  if FUpdatingDate then Exit;
  if (FMinDate = 0) and (FMaxDate = 0) then Exit;
  if not IsWidgetOK then Exit;

  GetDate(Year, Month, Day);
  try
    CurDate := EncodeDate(Year, Month + 1, Day);
  except
    Exit;
  end;

  ClampedDate := CurDate;
  if (FMinDate <> 0) and (CurDate < FMinDate) then
    ClampedDate := FMinDate
  else if (FMaxDate <> 0) and (CurDate > FMaxDate) then
    ClampedDate := FMaxDate;

  if ClampedDate <> CurDate then
  begin
    FUpdatingDate := True;
    try
      DecodeDate(ClampedDate, Y, M, D);
      SetDate(Y, M - 1, D);
    finally
      FUpdatingDate := False;
    end;
  end;
end;

procedure TGtk4Calendar.SetMinMaxDate(AMinDate, AMaxDate: TDateTime);
begin
  FMinDate := AMinDate;
  FMaxDate := AMaxDate;
  { day-selected signal is always connected in CreateWidget —
    ClampDate is called from the callback when min/max are set }
  ClampDate;
end;

procedure TGtk4Calendar.RemoveMinMaxDates;
begin
  FMinDate := 0;
  FMaxDate := 0;
end;

{ TGtk4StaticText }

function TGtk4StaticText.GetAlignment: TAlignment;
var
  X: gfloat;
  Y: gfloat;
begin
  Result := taLeftJustify;
  if IsWidgetOK then
  begin
    PGtkLabel(GetContainerWidget)^.get_alignment(@X, @Y);
    if X = 1 then
      Result := taRightJustify
    else
    if X = 0.5 then
      Result := taCenter;
  end;
end;

function TGtk4StaticText.GetStaticBorderStyle: TStaticBorderStyle;
begin
  { GTK4 removed GtkFrame get_shadow_type (the old code read a removed/stubbed
    API and always returned sbsNone). Track the value we applied instead. }
  Result := FBorderStyle;
end;

procedure TGtk4StaticText.SetAlignment(AValue: TAlignment);
begin
  { GTK4: GtkMisc.set_alignment removed. Use set_xalign/set_yalign on GtkLabel. }
  if IsWidgetOk then
    PGtkLabel(GetContainerWidget)^.set_xalign(AGtkJustificationF[AValue]);
end;

procedure TGtk4StaticText.SetStaticBorderStyle(AValue: TStaticBorderStyle);
begin
  FBorderStyle := AValue;
  if not IsWidgetOK then
    exit;
  { GTK4 removed GtkFrame set_shadow_type; drive the frame border via CSS
    classes defined in TGtk4WidgetSet.LoadCSSTheme's display provider.
    sbsSingle carries no class — it keeps the theme's own frame border, which
    is consistent and theme-coloured (overriding the colour ourselves fought
    the theme and flipped light/dark with focus state). }
  gtk4_widget_remove_css_class(Widget, 'lcl-static-none');
  gtk4_widget_remove_css_class(Widget, 'lcl-static-sunken');
  case AValue of
    sbsNone: gtk4_widget_add_css_class(Widget, 'lcl-static-none');
    sbsSunken: gtk4_widget_add_css_class(Widget, 'lcl-static-sunken');
  end;
end;

function TGtk4StaticText.getText: String;
begin
  Result := '';
  if IsWidgetOk then
  begin
    { With ShowAccelChar the label holds the mnemonic form ('_x', '__');
      get_text would return it without the accelerator marks. }
    if PGtkLabel(getContainerWidget)^.get_use_underline then
      Result := ReplaceUnderscoresWithAmpersands(PGtkLabel(getContainerWidget)^.get_label)
    else
      Result := PGtkLabel(getContainerWidget)^.get_text;
  end;
end;

procedure TGtk4StaticText.setText(const AValue: String);
begin
  if IsWidgetOk then
  begin
    { ShowAccelChar: '&x' marks an accelerator and '&&' is one ampersand;
      without it the caption is shown as written (set_text also switches
      use-underline off again). }
    if (LCLObject is TCustomStaticText) and TCustomStaticText(LCLObject).ShowAccelChar then
      PGtkLabel(getContainerWidget)^.set_text_with_mnemonic(PgChar(ReplaceAmpersandsWithUnderscores(AValue)))
    else
      PGtkLabel(getContainerWidget)^.set_text(PgChar(AValue));
  end;
end;

{ the label carries Self (Gtk4CaptionMnemonicCB) }
procedure TGtk4StaticText.DetachEvents;
begin
  if (FCentralWidget <> nil) and Gtk4IsWidget(PGObject(FCentralWidget)) then
    g_signal_handlers_disconnect_matched(PGObject(FCentralWidget), [G_SIGNAL_MATCH_DATA],
      0, 0, nil, nil, Self);
  inherited DetachEvents;
end;

{ GTK gives a label its new CSS font with the next frame only. Until then it is
  measured with the font it had, and AutoSize, which asks right after SetFont,
  cut the text of a larger font. The difference between the two fonts is added;
  it is 0 as soon as the label has its font. }
procedure TGtk4StaticText.preferredSize(var PreferredWidth,
  PreferredHeight: integer; WithThemeSpace: Boolean);
var
  AFont: TFont;
  ADesc: PPangoFontDescription;
  ALayout: PPangoLayout;
  OldW, OldH, NewW, NewH: gint;
begin
  inherited preferredSize(PreferredWidth, PreferredHeight, WithThemeSpace);
  if not IsWidgetOK or (LCLObject = nil) or (Font = nil) then Exit;
  { the font as SetLclFont asks for it }
  AFont := LCLObject.Font;
  if IsFontNameDefault(AFont.Name) then
    ADesc := pango_font_description_copy(Font)
  else
  begin
    ADesc := pango_font_description_from_string(PgChar(AFont.Name));
    ADesc^.set_family(PgChar(AFont.Name));
  end;
  if AFont.Size <> 0 then
    ADesc^.set_size(Abs(AFont.Size) * PANGO_SCALE)
  else if ADesc^.get_size <= 0 then
    ADesc^.set_size(10 * PANGO_SCALE);
  if fsItalic in AFont.Style then
    ADesc^.set_style(PANGO_STYLE_ITALIC)
  else
    ADesc^.set_style(PANGO_STYLE_NORMAL);
  if fsBold in AFont.Style then
    ADesc^.set_weight(PANGO_WEIGHT_BOLD)
  else
    ADesc^.set_weight(PANGO_WEIGHT_NORMAL);
  ALayout := pango_layout_copy(gtk_label_get_layout(PGtkLabel(GetContainerWidget)));
  pango_layout_set_width(ALayout, -1);
  pango_layout_get_pixel_size(ALayout, @OldW, @OldH);
  pango_layout_set_font_description(ALayout, ADesc);
  pango_layout_get_pixel_size(ALayout, @NewW, @NewH);
  Inc(PreferredWidth, NewW - OldW);
  Inc(PreferredHeight, NewH - OldH);
  g_object_unref(ALayout);
  pango_font_description_free(ADesc);
end;

function TGtk4StaticText.CreateWidget(const Params: TCreateParams): PGtkWidget;
var
  AStaticText: TCustomStaticText;
begin
  FWidgetType := FWidgetType + [wtStaticText];
  AStaticText := TCustomStaticText(LCLObject);
  Result := TGtkFrame.new('');
  { GTK4: set_shadow_type removed from GtkFrame }
  FCentralWidget := TGtkLabel.new('');
  g_signal_connect_data(FCentralWidget, 'mnemonic-activate',
    TGCallback(@Gtk4CaptionMnemonicCB), Self, nil, G_CONNECT_DEFAULT);
  { GTK4: set_has_window removed }
  PGtkFrame(Result)^.set_label_widget(nil);
  { GTK4: gtk_container_add removed. Use gtk4_frame_set_child. }
  gtk4_frame_set_child(PGtkFrame(Result), FCentralWidget);
  { GTK4: GtkMisc.set_alignment removed. Use set_xalign on GtkLabel. }
  PGtkLabel(FCentralWidget)^.set_xalign(AGtkJustificationF[AStaticText.Alignment]);
end;

{ TGtk4ProgressBar }

function TGtk4ProgressBar.GetOrientation: TProgressBarOrientation;
var
  AOrientation: TGtkOrientation;
begin
  Result := pbHorizontal;
  if IsWidgetOk then
  begin
    AOrientation := PGtkOrientable(getContainerWidget)^.get_orientation;
    if AOrientation = GTK_ORIENTATION_HORIZONTAL then
    begin
      if PGtkProgressBar(getContainerWidget)^.get_inverted then
        Result := pbRightToLeft
      else
        Result := pbHorizontal;
    end else
    begin
      { GTK4: a non-inverted vertical progress bar grows top to bottom
        (gtkprogressbar.c set_inverted doc), so inverted = pbVertical
        (bottom to top). Mirrors SetOrientation — the old mapping here was
        swapped and read pbVertical back as pbTopDown and vice versa. }
      if PGtkProgressBar(getContainerWidget)^.get_inverted then
        Result := pbVertical
      else
        Result := pbTopDown;
    end;
  end;
end;

function TGtk4ProgressBar.GetPosition: Integer;
var
  ABar: TCustomProgressBar;
begin
  Result := 0;
  if not IsWidgetOk then Exit;
  { Map the native 0..1 fraction back through Min/Max — the inverse of
    SetPosition. Round(fraction) alone only ever yielded 0 or 1. }
  if Assigned(LCLObject) then
  begin
    ABar := TCustomProgressBar(LCLObject);
    Result := ABar.Min + Round(
      PGtkProgressBar(GetContainerWidget)^.get_fraction * (ABar.Max - ABar.Min));
  end else
    Result := Round(PGtkProgressBar(GetContainerWidget)^.get_fraction);
end;

function TGtk4ProgressBar.GetShowText: Boolean;
begin
  Result := False;
  if IsWidgetOK then
    Result := PGtkProgressBar(GetContainerWidget)^.get_show_text;
end;

function TGtk4ProgressBar.GetStyle: TProgressBarStyle;
begin
  Result := pbstNormal;
  if Assigned(LCLObject) and IsWidgetOk then
    Result := TCustomProgressBar(LCLObject).Style;
end;

procedure TGtk4ProgressBar.SetOrientation(AValue: TProgressBarOrientation);
begin
  if IsWidgetOk then
  begin
    case AValue of
      pbHorizontal,pbRightToLeft:
      begin
        PGtkOrientable(GetContainerWidget)^.set_orientation(GTK_ORIENTATION_HORIZONTAL);
        PGtkProgressBar(GetContainerWidget)^.set_inverted(AValue = pbRightToLeft);
      end;
      pbVertical, pbTopDown:
      begin
        PGtkOrientable(GetContainerWidget)^.set_orientation(GTK_ORIENTATION_VERTICAL);
        PGtkProgressBar(GetContainerWidget)^.set_inverted(AValue = pbVertical);
      end;
    end;
  end;
end;

procedure TGtk4ProgressBar.SetPosition(AValue: Integer);
var
  ABar: TCustomProgressBar;
  fraction: gDouble;
begin
  if not Assigned(LCLObject) or not IsWidgetOK then
    exit;
  ABar := TCustomProgressBar(LCLObject);
  if ((ABar.Max - ABar.Min) <> 0) then
    fraction := (AValue - ABar.Min) / (ABar.Max - ABar.Min)
  else
    fraction := 0;
  PGtkProgressBar(GetContainerWidget)^.set_fraction(fraction);
end;

procedure TGtk4ProgressBar.SetShowText(AValue: Boolean);
begin
  if IsWidgetOK then
    PGtkProgressBar(GetContainerWidget)^.set_show_text(AValue);
end;

function ProgressPulseTimeout(data: gpointer): gboolean; cdecl;
begin
  Result := False;
  if (data = nil) or not Gtk4IsWidget(data) then exit;
  Result := {%H-}PtrUInt(g_object_get_data(data, 'lclprogressbarstyle')) = 1;
  if Result then
    PGtkProgressBar(Data)^.pulse;
end;

procedure ProgressDestroy(data: gpointer); cdecl;
begin
  g_source_remove({%H-}PtrUInt(data));
end;

procedure TGtk4ProgressBar.SetStyle(AValue: TProgressBarStyle);
begin
  if IsWidgetOk then
  begin
    g_object_set_data(GetContainerWidget,'lclprogressbarstyle', {%H-}Pointer(PtrUInt(Ord(AValue))));
    if AValue = pbstNormal then
    begin
      { Remove the pulse timer NOW via its destroy notify (ProgressDestroy →
        g_source_remove on the still-live source). Without this the source
        dies by itself (ProgressPulseTimeout returns False on the cleared
        style flag) but the stored id stays behind, and the next marquee
        set_data_full — or widget destruction — would g_source_remove a
        stale id (GLib-CRITICAL "Source ID not found"). }
      g_object_set_data(GetContainerWidget, 'timeout', nil);
      Position := TCustomProgressBar(LCLObject).Position;
    end else
    begin
      g_object_set_data_full(GetContainerWidget, 'timeout',
        {%H-}Pointer(PtrUInt(g_timeout_add(100, @ProgressPulseTimeout, GetContainerWidget))), @ProgressDestroy);
      PGtkProgressBar(GetContainerWidget)^.pulse;
    end;
  end;
end;

{we must override preferred width since gtk4 have strange opinion about minimum width of progress bar}
procedure get_progress_preferred_width(widget: PGtkWidget; minimum_width: Pgint; natural_width: Pgint); cdecl;
var
  Handle: HWND;
begin
  Handle := HwndFromGtkWidget(Widget);
  if Handle <> 0 then
  begin
    minimum_width^ := TGtk4Widget(Handle).LCLObject.Width;
    natural_width^ := TGtk4Widget(Handle).LCLObject.Width;
  end else
  begin
    minimum_width^ := 0;
    natural_width^ := 0;
    {$IFDEF GTK4DEBUGCORE}
    DebugLn('ERROR: get_progress_preferred_width cannot find GtkWidget LCL Handle ....');
    {$ENDIF}
  end;
end;

function TGtk4ProgressBar.CreateWidget(const Params: TCreateParams): PGtkWidget;
begin
  FWidgetType := FWidgetType + [wtProgressBar];
  { GTK4: GtkEventBox removed. Use GtkBox as container instead. }
  Result := TGtkBox.new(GTK_ORIENTATION_VERTICAL, 0);
  FCentralWidget := TGtkProgressBar.new;
  { GTK4: Progress bar must expand to fill the GtkBox container.
    Without this, GtkProgressBar uses its minimum size from CSS. }
  FCentralWidget^.set_hexpand(True);
  FCentralWidget^.set_vexpand(True);
  gtk4_box_append(PGtkBox(Result), FCentralWidget);
  FCentralWidget^.set_can_focus(True);
  gtk4_widget_set_focusable(FCentralWidget, True);
end;

procedure TGtk4ProgressBar.InitializeWidget;
begin
  inherited InitializeWidget;
  { GTK4: Use set_size_request with both dimensions to override
    the progress bar's CSS-defined minimum size. }
  if Assigned(FCentralWidget) and Assigned(LCLObject) then
    FCentralWidget^.set_size_request(LCLObject.Width, LCLObject.Height);
end;

{ TGtk4Container }

procedure TGtk4Container.AddChild(AWidget: PGtkWidget; const ALeft, ATop: Integer);
var
  DX, DY: Integer;
begin
  if Assigned(FCentralWidget) then
  begin
    { GTK4: GtkBin removed. FCentralWidget is the GtkFixed directly.
      Same viewport-scroll pinning as TGtk4Widget.Move — a child added while
      an LCL-managed container is scrolled must not inherit the shift. }
    Gtk4ParentScrollOffset(Self, DX, DY);
    gtk4_fixed_put(PGtkFixed(FCentralWidget), AWidget, ALeft + DX, ATop + DY);
  end
  else
  begin
    { GTK4: PGtkContainer^.add removed. Use gtk_widget_set_parent as fallback. }
    AWidget^.set_parent(Widget);
  end;
end;

{ TGtk4ToolBar }

procedure TGtk4ToolBar.ClearGlyphs;
var i:integer;
begin
  if Assigned(fBmpList) then
  for i:=fBmpList.Count-1 downto 0 do
    TObject(fBmpList[i]).Free;
end;

destructor TGtk4ToolBar.Destroy;
begin
  ClearGlyphs;
  fBmpList.Free;
  inherited Destroy;
end;

procedure TGtk4ToolBar.ButtonClicked(data: gPointer);cdecl;
begin
  if TObject(data) is TToolButton then
  TToolButton(data).Click;
end;

function TGtk4ToolBar.CreateWidget(const Params: TCreateParams): PGtkWidget;
var
  AOverlay: PGtkOverlay;
begin
  FHasPaint := True;
  FWidgetType := [wtWidget, wtContainer];
  { Keep toolbar rendering in LCL (like GTK2/Qt5 path) instead of creating
    native GTK4 buttons once at handle creation time. This preserves dynamic
    ImageList-driven icon updates used by IDE toolbars/component palette. }
  AOverlay := PGtkOverlay(gtk4_overlay_new);
  Result := PGtkWidget(AOverlay);
  FCentralWidget := TGtkFixed.new;
  { GTK4: GtkFixed must be targetable so hit-testing reaches the toolbar
    and mouse events propagate through the capture phase to our controller. }
  gtk4_widget_set_can_target(FCentralWidget, True);
  gtk4_overlay_set_child(AOverlay, FCentralWidget);
  SetupPaintArea(AOverlay);

  if not Assigned(fBmpList) then
    fBmpList := TList.Create;

  ClearGlyphs;
end;

{ TGtk4Page }

procedure TGtk4Page.setText(const AValue: String);
var
  bs:string;
begin
  inherited;
  if Assigned(FPageLabel) then
  begin
    bs:=ReplaceAmpersandsWithUnderscores(Avalue);
    { Plain text: a caption is not Pango markup ('<', a lone '&' made the
      label reject it; '<b>' was rendered as bold). }
    FPageLabel^.set_text_with_mnemonic(PChar(bs));
  end;
end;

{ N-291: Alt + the mnemonic letter of a tab caption goes to that page, from
  any control of the window (measured: qt5 and gtk2; the LCL offers the
  accelerator to the active page only). The label emits mnemonic-activate,
  but GtkLabel finds nothing to activate: in GTK 4 the tab label is not a
  child of the notebook, and the notebook connects its own handler to the tab
  widget (the box), which the label does not reach. The page change goes the
  way of a click on a tab ('switch-page'); the focus is left to the LCL, as
  for Left/Right on the tabs. }
function Gtk4PageMnemonicCB(ALabel: PGtkWidget; {%H-}group_cycling: gboolean;
  Data: gpointer): gboolean; cdecl;
var
  APage: TGtk4Page;
  NB: PGtkWidget;
  AIndex: gint;
  ASeat: PGdkSeat;
  AKeyboard: PGdkDevice;
begin
  Result := False;
  if (Data = nil) or not Gtk4IsLiveWidgetPointer(Data) then Exit;
  APage := TGtk4Page(Data);
  if not APage.CanSendLCLMessage or not APage.IsWidgetOK then Exit;
  if csDesigning in APage.LCLObject.ComponentState then Exit;
  { GTK takes Alt+Shift+letter and Alt+Ctrl+letter as the mnemonic too; the
    tabs of qt5 and gtk2 answer the plain Alt only (measured) }
  ASeat := gdk_display_get_default_seat(gdk_display_get_default);
  if ASeat = nil then Exit;
  AKeyboard := gdk_seat_get_keyboard(ASeat);
  if AKeyboard = nil then Exit;
  if TGdkModifierType(gtk4_device_get_modifier_state(AKeyboard)) *
     [GDK_SHIFT_MASK, GDK_CONTROL_MASK] <> [] then Exit;
  NB := ALabel^.get_ancestor(gtk_notebook_get_type);
  if (NB = nil) or NB^.in_destruction then Exit;
  AIndex := PGtkNotebook(NB)^.page_num(APage.Widget);
  if AIndex < 0 then Exit;
  Result := True;
  if PGtkNotebook(NB)^.get_current_page <> AIndex then
    PGtkNotebook(NB)^.set_current_page(AIndex);
end;

function TGtk4Page.CreateWidget(const Params: TCreateParams): PGtkWidget;
begin
  FWidgetType := FWidgetType + [wtContainer];
  { Tab widget: a box containing optional image + label }
  FTabBox := PGtkBox(gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 4));
  FPageLabel := TGtkLabel.new(PChar(Params.Caption));
  FPageLabel^.set_use_underline(True);
  g_signal_connect_data(FPageLabel, 'mnemonic-activate',
    TGCallback(@Gtk4PageMnemonicCB), Self, nil, G_CONNECT_DEFAULT);
  FTabImage := nil;
  gtk4_box_append(FTabBox, PGtkWidget(FPageLabel));
  Self.FHasPaint := True;
  // ref it to save it in case TabVisible is set to false
  PGtkWidget(FTabBox)^.ref;
  Result := PGtkWidget(gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 0));
  FCentralWidget := TGtkFixed.new;
  { Tag FCentralWidget so LCLGtkFixedSnapshot can find the TGtk4Page owner
    and call GtkEventPaint → PaintControls for TGraphicControl children
    (e.g. TImage on a TTabSheet). }
  g_object_set_data(PGObject(FCentralWidget), 'lclwidget', Self);
  { see LCLFixedLayoutMeasure }
  g_object_set_data(PGObject(FCentralWidget), 'lcl-page-fixed', Self);
  { GTK4: GtkFixed has zero natural size when it has no GTK children (only
    TGraphicControl children like TImage). Without expand, GtkBoxLayout
    allocates natural_width=0 → LCLGtkFixedSnapshot skips painting.
    Set expand so GtkFixed fills the entire GtkBox cell. }
  FCentralWidget^.set_hexpand(True);
  FCentralWidget^.set_vexpand(True);
  { GTK4: pack_start removed. Use gtk4_box_append. }
  gtk4_box_append(PGtkBox(Result), FCentralWidget);
end;

{ Takes the page out of its notebook when the page handle goes away while the
  notebook stays: TabVisible := False, freeing a page, re-creating the page
  handle. This is the one place that removes a page (the LCL destroys the
  page handle after every TWSCustomTabControl.RemovePage, and frees a page
  without calling RemovePage at all). GTK 4 keeps the page widget in an
  internal GtkStack, so without this the widget - and its tab - stayed in
  the notebook for good.
  Nothing is done while the notebook itself is going away: GTK disposes its
  pages then, and removing them one by one here was the double remove of the
  shutdown path. remove_page drops the last reference of the page widget. }
procedure TGtk4Page.RemoveFromNotebook;
var
  ATab: TCustomTabControl;
  ANoteBook: TGtk4NoteBook;
  NB: PGtkNotebook;
  AIndex: gint;
begin
  if (LCLObject = nil) or not (LCLObject.Parent is TCustomTabControl) then Exit;
  ATab := TCustomTabControl(LCLObject.Parent);
  if (csDestroying in ATab.ComponentState)
  or (csDestroyingHandle in ATab.ControlState)
  or not ATab.HandleAllocated then Exit;
  if Assigned(Application) and Application.Terminated then Exit;
  if (ATab.Owner <> nil) and (csDestroying in ATab.Owner.ComponentState) then Exit;
  ANoteBook := TGtk4NoteBook(ATab.Handle);
  if ANoteBook.IsDestroyingNotebook or not ANoteBook.IsWidgetOK then Exit;
  if not Gtk4IsNoteBook(ANoteBook.GetContainerWidget) then Exit;
  NB := PGtkNotebook(ANoteBook.GetContainerWidget);
  if PGtkWidget(NB)^.in_destruction then Exit;
  AIndex := NB^.page_num(FWidget);
  if AIndex < 0 then Exit;
  { GTK selects a neighbour when the current page goes; the LCL keeps its own
    PageIndex and sends it afterwards (as on qt5, which removes inside an
    update bracket too) }
  ANoteBook.BeginUpdate;
  try
    NB^.remove_page(AIndex);
  finally
    ANoteBook.EndUpdate;
  end;
end;

procedure TGtk4Page.DestroyWidget;
var
  AParent: PGtkWidget;
  AAncestor: PGtkWidget;
  AOwnByNotebookStack: Boolean;
  ALevel: Integer;
begin
  AParent := nil;
  if (FWidget <> nil) and Gtk4IsWidget(FWidget) and (not FWidget^.in_destruction) then
    AParent := FWidget^.get_parent;
  AOwnByNotebookStack := False;
  AAncestor := AParent;
  ALevel := 0;
  while (AAncestor <> nil) and (ALevel < 6) do
  begin
    if Gtk4IsNoteBook(AAncestor) then
    begin
      AOwnByNotebookStack := True;
      Break;
    end;
    if Get3WidgetClassName(AAncestor) = 'GtkStack' then
    begin
      AOwnByNotebookStack := True;
      Break;
    end;
    AAncestor := AAncestor^.get_parent;
    Inc(ALevel);
  end;
  if AOwnByNotebookStack then
  begin
    FOwnWidget := False;
    RemoveFromNotebook;
  end;
  if (FPageLabel <> nil) and Gtk4IsWidget(PGtkWidget(FPageLabel)) then
    g_signal_handlers_disconnect_matched(PGObject(FPageLabel),
      [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
  // unref the tab box (which owns the label and optional image)
  if (FTabBox <> nil) and Gtk4IsWidget(PGtkWidget(FTabBox)) then
    PGtkWidget(FTabBox)^.unref;
  inherited DestroyWidget;
end;

procedure TGtk4Page.UpdateTabImage;
var
  APage: TCustomPage;
  ATabCtl: TCustomTabControl;
  AImageList: TCustomImageList;
  AImageIndex: Integer;
  ABmp: TBitmap;
  APixbuf: PGdkPixbuf;
  ARes: TScaledImageListResolution;
begin
  if not IsWidgetOK then Exit;
  APage := TCustomPage(LCLObject);
  if (APage = nil) or (APage.Parent = nil) then Exit;
  ATabCtl := TCustomTabControl(APage.Parent);
  AImageList := ATabCtl.Images;
  AImageIndex := ATabCtl.GetImageIndex(APage.PageIndex);

  if Assigned(AImageList) and (AImageIndex >= 0) and (AImageIndex < AImageList.Count) then
  begin
    ABmp := TBitmap.Create;
    try
      { the size asked for with ImagesWidth, like the LCL does for the image
        list it sends (TCustomTabControl.DoImageListChange); scale factor 1:
        GTK scales a GtkImage itself }
      ARes := AImageList.ResolutionForPPI[ATabCtl.ImagesWidth, ATabCtl.Font.PixelsPerInch, 1];
      ARes.GetBitmap(AImageIndex, ABmp);
      if ABmp.HandleAllocated then
      begin
        APixbuf := Gtk4BitmapToPixbuf(ABmp);
        if APixbuf <> nil then
        begin
          if FTabImage = nil then
          begin
            FTabImage := TGtkImage.new_from_pixbuf(APixbuf);
            { Insert image before the label (prepend) }
            gtk4_box_prepend(FTabBox, PGtkWidget(FTabImage));
          end else
            FTabImage^.set_from_pixbuf(APixbuf);
          { a GtkImage draws at the icon size (16) whatever the size of the
            pixbuf, unless it is told the size }
          FTabImage^.set_pixel_size(Max(ABmp.Width, ABmp.Height));
          g_object_unref(APixbuf);
        end;
      end;
    finally
      ABmp.Free;
    end;
  end else
  begin
    { No valid image — remove the image widget if it exists }
    if FTabImage <> nil then
    begin
      gtk4_box_remove(FTabBox, PGtkWidget(FTabImage));
      FTabImage := nil;
    end;
  end;
end;

{ TabWidth/TabHeight of the tab control: the size of a whole tab. GTK has no
  fixed tab size, so the box of the tab label asks for what is left of that
  size inside the padding and border of the tab. A tab does not get smaller
  than its content (qt5 cuts the caption). 0 = the natural size. }
procedure TGtk4Page.ApplyTabSize;
var
  ATabCtl: TCustomTabControl;
  ATab: PGtkWidget;
  B: TGtkBorder;
  W, H: Integer;
begin
  if (FTabBox = nil) or not Gtk4IsWidget(PGtkWidget(FTabBox)) then Exit;
  if (LCLObject = nil) or not (LCLObject.Parent is TCustomTabControl) then Exit;
  ATabCtl := TCustomTabControl(LCLObject.Parent);
  W := ATabCtl.TabWidth;
  H := ATabCtl.TabHeight;
  ATab := PGtkWidget(FTabBox)^.get_parent;
  if ATab <> nil then
  begin
    FillChar(B{%H-}, SizeOf(B), 0);
    ATab^.get_style_context^.get_padding(@B);
    Dec(W, B.left + B.right); Dec(H, B.top + B.bottom);
    FillChar(B, SizeOf(B), 0);
    ATab^.get_style_context^.get_border(@B);
    Dec(W, B.left + B.right); Dec(H, B.top + B.bottom);
  end;
  if ATabCtl.TabWidth <= 0 then W := -1 else if W < 1 then W := 1;
  if ATabCtl.TabHeight <= 0 then H := -1 else if H < 1 then H := 1;
  PGtkWidget(FTabBox)^.set_size_request(W, H);
end;

function TGtk4Page.getClientRect: TRect;
begin
  Result := inherited getClientRect;
end;

{ TGtk4NoteBook }

function NotebookPageRealToLCLIndex(const ATabControl: TCustomTabControl; AIndex: integer): integer;
var
  I: Integer;
  PageCnt: Integer;
begin
  if ATabControl = nil then
    Exit(AIndex);
  Result := AIndex;
  if csDesigning in ATabControl.ComponentState then exit;
  if csDestroying in ATabControl.ComponentState then exit;
  PageCnt := ATabControl.PageCount;
  if PageCnt <= 0 then
    Exit(AIndex);
  I := 0;
  while (I < PageCnt) and (I <= Result) do
  begin
    if (I < ATabControl.PageCount) and (ATabControl.Page[I] <> nil)
      and (not ATabControl.Page[I].TabVisible) then
      Inc(Result);
    Inc(I);
  end;
end;

function gtk4_notebook_get_page(notebook: PGtkNotebook; child: PGtkWidget): PGObject; cdecl;
  external LazGtk4_library name 'gtk_notebook_get_page';

function gtk4_g_main_depth: gint; cdecl; external LazGLib2_library name 'g_main_depth';

type
  PGtk4HeldObject = ^TGtk4HeldObject;
  TGtk4HeldObject = record
    Obj: PGObject;
    Depth: gint;           { g_main_depth when it was to be let go }
  end;

{ a loop that a handler runs inside the press is deeper: not yet }
function Gtk4ReleaseObjectCB(AData: gpointer): gboolean; cdecl;
var
  Held: PGtk4HeldObject;
begin
  Held := PGtk4HeldObject(AData);
  Result := gtk4_g_main_depth > Held^.Depth;
  if Result then Exit;
  g_object_unref(Held^.Obj);
  Dispose(Held);
end;

{ N-296: the page GTK is changing to may leave the notebook in a handler of
  the program. gtk_notebook_gesture_pressed goes on with the record it has of
  the page after 'switch-page' (measured: freed memory read, Gtk-CRITICAL
  gtk_widget_child_focus). The record is held (APage, may be nil) and, when
  the page is gone, let go only after the press is through. }
procedure Gtk4ReleaseNoteBookPage(ANoteBook: PGtkNotebook; AChild: PGtkWidget;
  APage: PGObject);
var
  Held: PGtk4HeldObject;
begin
  if APage = nil then Exit;
  if (ANoteBook^.page_num(AChild) >= 0)
     and (gtk4_notebook_get_page(ANoteBook, AChild) = APage) then
    g_object_unref(APage)
  else
  begin
    New(Held);
    Held^.Obj := APage;
    { the callback counts itself: outside of any dispatch that is 1 as well }
    Held^.Depth := gtk4_g_main_depth;
    if Held^.Depth < 1 then Held^.Depth := 1;
    g_timeout_add(100, @Gtk4ReleaseObjectCB, Held);
  end;
end;

{ N-296: is a press on a tab of this notebook waiting in the queue, the page
  not changed yet? (see Gtk4DeferredEventWaits) }
function Gtk4TabPressPending(ACtl: TGtk4Widget; ANoteBook: PGtkNotebook): Boolean;
var
  i: Integer;
  Info: PDeferredMouseEvent;
begin
  Result := False;
  if Gtk4DeferredMouseEvents = nil then Exit;
  for i := 0 to Gtk4DeferredMouseEvents.Count - 1 do
  begin
    Info := PDeferredMouseEvent(Gtk4DeferredMouseEvents[i]);
    if (Info^.Ctl = ACtl) and (Info^.NbPage >= 0)
       and (Info^.NbPage = ANoteBook^.get_current_page) then
      Exit(True);
  end;
end;

{ N-296: does the notebook show the page the LCL has as its current one by now,
  and is that another one than APage, which GTK is changing to? ACtl may be
  gone: it is this notebook's when its widget is still the one of the signal
  (that one is held by the emission). By widget: a page that was removed
  meanwhile moves the numbers. }
function Gtk4NoteBookWentOn(ACtl: Pointer; ANoteBook: PGtkNotebook; APage: PGtkWidget): Boolean;
var
  NB: TGtk4Widget;
  TC: TCustomTabControl;
  Shown: PGtkWidget;
  P: TCustomPage;
begin
  Result := False;
  Shown := ANoteBook^.get_nth_page(ANoteBook^.get_current_page);
  if (Shown = nil) or (Shown = APage) then Exit;
  if not Gtk4IsLiveWidgetPointer(ACtl) then Exit;
  NB := TGtk4Widget(ACtl);
  if not NB.IsWidgetOK or (NB.GetContainerWidget <> PGtkWidget(ANoteBook))
     or not (NB.LCLObject is TCustomTabControl) then Exit;
  TC := TCustomTabControl(NB.LCLObject);
  if (TC.PageIndex < 0) or (TC.PageIndex >= TC.PageCount) then Exit;
  P := TC.Page[TC.PageIndex];
  Result := (P <> nil) and P.HandleAllocated and (TGtk4Widget(P.Handle).Widget = Shown);
end;

procedure GtkNotebookAfterSwitchPage(widget: PGtkWidget; {%H-}page: PGtkWidget; pagenum: integer; data: gPointer); cdecl;
var
  ACtl: TGtk4Widget;
  ATabControl: TCustomTabControl;
  Mess: TLMNotify;
  NMHdr: tagNMHDR;
  LCLPageIndex: Integer;
  Sw: TGtk4PageSwitch;
  PageRec: PGObject;
  HadRoot: Boolean;
begin
  if widget=nil then ;
  if not Gtk4IsLiveWidgetPointer(Data) then
    Exit;
  ACtl := TGtk4Widget(Data);
  if (not ACtl.CanSendLCLMessage) or ACtl.InUpdate then
    exit;
  { N-296: the number the page has now - OnChanging may have removed a page
    before it (measured: PageIndex went to the page after the one shown) }
  pagenum := PGtkNotebook(widget)^.page_num(page);
  if (pagenum < 0) or (not (ACtl.LCLObject is TCustomTabControl)) then
    Exit;
  ATabControl := TCustomTabControl(ACtl.LCLObject);
  if csDestroying in ATabControl.ComponentState then
    Exit;
  {page is deleted}
 { DebugLn('GtkNotebookAfterSwitchPage ');
  if TGtk4NoteBook(Data).getPagesCount < TCustomTabControl(TGtk4NoteBook(Data).LCLObject).PageCount then
  begin
    DebugLn('GtkNotebookAfterSwitchPage PageIsDeleted');
    exit;
  end;}
  FillChar(Mess{%H-}, SizeOf(Mess), 0);
  Mess.Msg := LM_NOTIFY;
  FillChar(NMHdr{%H-}, SizeOf(NMHdr), 0);
  NMHdr.code := TCN_SELCHANGE;
  NMHdr.hwndFrom := HWND(ACtl);
  LCLPageIndex := NotebookPageRealToLCLIndex(ATabControl, pagenum);  //use this to set pageindex to the correct page.
  NMHdr.idFrom := LCLPageIndex;
  Mess.NMHdr := @NMHdr;
  HadRoot := widget^.get_ancestor(gtk_window_get_type) <> nil;
  PageRec := gtk4_notebook_get_page(PGtkNotebook(widget), page);
  if PageRec <> nil then g_object_ref(PageRec);
  Sw.Ctl := ACtl;
  Sw.Obj := ACtl.LCLObject;
  Sw.Outer := Gtk4PageSwitches;
  if Gtk4TabPressPending(ACtl, PGtkNotebook(widget)) then
    Gtk4PageSwitches := @Sw;
  try
    ACtl.DeliverMessage(Mess);
  finally
    Gtk4PageSwitches := Sw.Outer;
    { N-296: OnChange is user code, and GTK's own handler comes after this
      one. The page has left the notebook (measured: the program hung), or
      the notebook its window (see GtkNotebookSwitchPage), or OnChange went
      to another page itself, which is shown by now (measured: GTK went on to
      the page asked for first, while PageIndex was the other one). }
    if (PGtkNotebook(widget)^.page_num(page) < 0)
       or (HadRoot and (widget^.get_ancestor(gtk_window_get_type) = nil))
       or Gtk4NoteBookWentOn(data, PGtkNotebook(widget), page) then
      g_signal_stop_emission_by_name(PGObject(widget), 'switch-page');
    Gtk4ReleaseNoteBookPage(PGtkNotebook(widget), page, PageRec);
  end;
end;

procedure Gtk4NotebookBeforeSwitch(widget: PGtkWidget; page: PGtkWidget; pagenum: integer; data: gPointer);
var
  ACtl: TGtk4Widget;
  ATabControl: TCustomTabControl;
  Mess: TLMNotify;
  NMHdr: tagNMHDR;
  CurPage, TL, F: PGtkWidget;
  HadRoot: Boolean;
begin
  if not Gtk4IsLiveWidgetPointer(Data) then
    Exit;
  ACtl := TGtk4Widget(Data);
  if (not ACtl.CanSendLCLMessage) or ACtl.InUpdate then
    exit;
  if (widget = nil) or (pagenum < 0) or (not (ACtl.LCLObject is TCustomTabControl)) then
    Exit;
  ATabControl := TCustomTabControl(ACtl.LCLObject);
  if csDestroying in ATabControl.ComponentState then
    Exit;
  HadRoot := widget^.get_ancestor(gtk_window_get_type) <> nil;

  {$IFDEF GTK4DEBUGCORE}
  DebugLn('GtkNotebookSwitchPage Data ',dbgHex({%H-}PtrUInt(Data)),' Realized ',dbgs(Widget^.get_realized),' pageNum=',dbgs(pageNum));
  {$ENDIF}

  {page is deleted}
 { c1:=TGtk4NoteBook(Data).getPagesCount;
  c2:=TCustomTabControl(TGtk4NoteBook(Data).LCLObject).PageCount;
  if c1 < c2 then
  begin
    DebugLn('GtkNotebookSwitchPage PageIsDeleted ');
    exit;
  end;}

  FillChar(Mess{%H-}, SizeOf(Mess), 0);
  Mess.Msg := LM_NOTIFY;
  FillChar(NMHdr{%H-}, SizeOf(NMHdr), 0);
  NMHdr.code := TCN_SELCHANGING;
  NMHdr.hwndFrom := HWND(ACtl);
  NMHdr.idFrom := NotebookPageRealToLCLIndex(ATabControl, pagenum);  //use this to set pageindex to the correct page.
  Mess.NMHdr := @NMHdr;
  Mess.Result := 0;
  ACtl.DeliverMessage(Mess);
  if Mess.Result <> 0 then
  begin
    g_signal_stop_emission_by_name(PGObject(Widget), 'switch-page');
    Exit;
  end;
  { The focus is in the page that goes: put it on the tabs first, the state
    Left/Right on the tabs start from. Otherwise GTK moves it twice - GtkStack
    into the new page and then GtkNotebook one step on (measured: Alt+mnemonic
    and Ctrl+PageDown from a control in a page ended on the second control of
    the new page; the LCL chooses the first, as on qt5). }
  { OnChanging is user code, and so is the OnExit run by the focus change
    below: the page asked for may have left the notebook (TabVisible := False,
    Free). GTK's own handler, which runs after this one, looks the page up
    and does not expect that (measured: the program hung). widget is held by
    the emission; page is only compared. }
  if PGtkNotebook(widget)^.page_num(page) < 0 then
  begin
    g_signal_stop_emission_by_name(PGObject(widget), 'switch-page');
    Exit;
  end;
  { N-295: or the notebook itself has left the window (OnChanging made the
    handle anew): GTK's handler asks the root for its focus (measured:
    Gtk-CRITICAL gtk_root_get_focus). Not a notebook that was in no window
    before - it gets its first page that way. }
  if HadRoot and (widget^.get_ancestor(gtk_window_get_type) = nil) then
  begin
    g_signal_stop_emission_by_name(PGObject(widget), 'switch-page');
    Exit;
  end;
  if not Gtk4IsLiveWidgetPointer(Data) or not ACtl.IsWidgetOK then Exit;
  CurPage := PGtkNotebook(widget)^.get_nth_page(PGtkNotebook(widget)^.get_current_page);
  TL := widget^.get_ancestor(gtk_window_get_type);
  if (CurPage = nil) or (TL = nil) then Exit;
  F := gtk_window_get_focus(PGtkWindow(TL));
  if (F <> nil) and F^.is_ancestor(CurPage) then
  begin
    ACtl.SetFocus;
    { or the notebook has left the window in OnExit, as above }
    if (PGtkNotebook(widget)^.page_num(page) < 0)
       or (widget^.get_ancestor(gtk_window_get_type) = nil) then
      g_signal_stop_emission_by_name(PGObject(widget), 'switch-page');
  end;
end;

procedure GtkNotebookSwitchPage(widget: PGtkWidget; page: PGtkWidget; pagenum: integer; data: gPointer); cdecl;
var
  Sw: TGtk4PageSwitch;
  PageRec: PGObject;
begin
  if (widget = nil) or not Gtk4IsLiveWidgetPointer(Data) then
    Exit;
  PageRec := gtk4_notebook_get_page(PGtkNotebook(widget), page);
  if PageRec <> nil then g_object_ref(PageRec);
  Sw.Ctl := TGtk4Widget(Data);
  Sw.Obj := Sw.Ctl.LCLObject;
  Sw.Outer := Gtk4PageSwitches;
  if Gtk4TabPressPending(TGtk4Widget(Data), PGtkNotebook(widget)) then
    Gtk4PageSwitches := @Sw;
  try
    Gtk4NotebookBeforeSwitch(widget, page, pagenum, data);
  finally
    Gtk4PageSwitches := Sw.Outer;
    Gtk4ReleaseNoteBookPage(PGtkNotebook(widget), page, PageRec);
  end;
end;

function TGtk4NoteBook.CreateWidget(const Params: TCreateParams): PGtkWidget;
begin
  FWidgetType := FWidgetType + [wtNotebook];
  { GTK4: GtkNotebook is placed directly in GtkFixed (no GtkBox wrapper).
    A GtkBox wrapper causes GtkBoxLayout to re-allocate the notebook at
    its intrinsic minimum on subsequent layout passes, overriding our
    LCLFixedLayoutAllocate patch that constrains children to set_size_request. }
  Result := PGtkWidget(TGtkNotebook.new);
  PGtkNoteBook(Result)^.set_scrollable(True);
  if (nboHidePageListPopup in TCustomTabControl(LCLObject).Options) then
    PGtkNoteBook(Result)^.popup_disable;
  PGtkNoteBook(Result)^.show;

  g_signal_connect_data(Result,'switch-page', TGCallback(@GtkNotebookSwitchPage), Self, nil, G_CONNECT_DEFAULT);
  // this one triggers after above switch-page
  g_signal_connect_data(Result,'switch-page', TGCallback(@GtkNotebookAfterSwitchPage), Self, nil, G_CONNECT_DEFAULT);
end;

procedure TGtk4NoteBook.DestroyWidget;
begin
  FDestroyingNotebook := True;
  inherited DestroyWidget;
end;

function Gtk4NoteBookTabBarIdleCB(Data: gpointer): gboolean; cdecl;
begin
  { see TGtk4NoteBook.TabBarSizeChanged; the notebook takes the source away
    when it goes (DetachEvents) }
  Result := G_SOURCE_REMOVE_;
  if not Gtk4IsLiveWidgetPointer(Data) then exit;
  TGtk4NoteBook(Data).FTabBarIdleId := 0;
  if TGtk4NoteBook(Data).LCLObject <> nil then
  begin
    TGtk4NoteBook(Data).LCLObject.InvalidateClientRectCache(True);
    TGtk4NoteBook(Data).LCLObject.DoAdjustClientRectChange;
  end;
end;

procedure TGtk4NoteBook.DetachEvents;
begin
  FDestroyingNotebook := True;
  if FTabBarIdleId <> 0 then
  begin
    g_source_remove(FTabBarIdleId);
    FTabBarIdleId := 0;
  end;
  if (FWidget <> nil) and Gtk4IsWidget(FWidget) then
    g_signal_handlers_disconnect_matched(PGObject(FWidget),
      [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
  inherited DetachEvents;
end;

procedure TGtk4NoteBook.InitializeWidget;
begin
  inherited;
  SetTabPosition(TCustomTabControl(LCLObject).TabPosition);
end;

{ N-288: the tab strip takes no text. With the input method context the
  character keys were committed as text only - no OnKeyDown, no KeyPreview,
  and a key a handler removed still came as a character (measured; qt5 and
  gtk2 deliver the key-down). See TGtk4Button. }
{ N-293: what TCustomTabControl.MaybeSelectFirstControlOnPage does, for the
  page shown now. False: nothing there to focus. The handlers of OnEnter and
  OnExit run in here. }
function Gtk4NoteBookFirstOfPage(NB: TGtk4NoteBook; out AForm: TCustomForm): TWinControl;
var
  TC: TCustomTabControl;
  APage: TCustomPage;
begin
  Result := nil;
  AForm := nil;
  if not (NB.LCLObject is TCustomTabControl) then Exit;
  TC := TCustomTabControl(NB.LCLObject);
  if csDesigning in TC.ComponentState then Exit;
  if (TC.PageIndex < 0) or (TC.PageIndex >= TC.PageCount) then Exit;
  APage := TC.Page[TC.PageIndex];
  AForm := GetParentForm(TC);
  if (AForm = nil) or (APage = nil) then Exit;
  if not (APage.Visible and APage.Enabled and (APage.ControlCount > 0)) then Exit;
  Result := TWinControlAccess(APage).FindNextControl(TC, True, True, False);
end;

function TGtk4NoteBook.FocusFirstOfPage: Boolean;
var
  AForm: TCustomForm;
  C: TWinControl;
begin
  C := Gtk4NoteBookFirstOfPage(Self, AForm);
  Result := C <> nil;
  if Result then
    AForm.ActiveControl := C;
end;

{ N-295: the control FocusFirstOfPage chooses, when it is the active control
  of the form now }
function TGtk4NoteBook.FirstOfPageWidget: TGtk4Widget;
var
  AForm: TCustomForm;
  C: TWinControl;
begin
  Result := nil;
  C := Gtk4NoteBookFirstOfPage(Self, AForm);
  if (C <> nil) and (AForm.ActiveControl = C) and C.HandleAllocated then
    Result := TGtk4Widget(C.Handle);
end;

{ N-295: the page shown now has a control FocusFirstOfPage would choose }
function TGtk4NoteBook.HasFirstOfPage: Boolean;
var
  AForm: TCustomForm;
begin
  Result := Gtk4NoteBookFirstOfPage(Self, AForm) <> nil;
end;

function TGtk4NoteBook.KeyControllerUsesIM: Boolean;
begin
  Result := False;
end;

{ Left and Right with the focus on the tabs go to the previous and the next
  page (measured: qt5 and gtk2; here nothing happened). GtkNotebook does that
  from its focus handler, called by the move-focus binding of GtkWindow, and
  an arrow key the LCL left alone is kept from that binding (GtkEventKey).
  Left/Right whatever side the tabs are on, with any modifier, and not
  Up/Down: qt5 (measured). The page change goes the way of a click on a tab
  ('switch-page'). }
function TGtk4NoteBook.KeyLeftByLCL(AVK: Word; {%H-}state: TGdkModifierType): Boolean;
begin
  Result := False;
  if not (AVK in [VK_LEFT, VK_RIGHT]) then Exit;
  if not IsWidgetOK or not FWidget^.is_focus then Exit;
  Result := True;
  if AVK = VK_RIGHT then
    PGtkNotebook(FWidget)^.next_page
  else
    PGtkNotebook(FWidget)^.prev_page;
end;

function TGtk4NoteBook.GetClientAreaOffset: TPoint;
var
  TabBarChild: PGtkWidget;
  TabBarH: gint;
begin
  { Client area (the page/stack region) starts below the tab bar — same
    measurement as getClientRect.  Without this offset, ControlAtPos maps
    hit-test points one tab-bar height too high and misses page content
    (e.g. component palette buttons never receive hints).
    Only handled for top tabs (the getClientRect math has the same
    assumption); other positions keep the previous (0,0) behaviour.
    NO 37px fallback here (unlike getClientRect): when the tab bar is not
    mapped — hidden tabs (ShowTabs=False) or pre-realize — the offset must
    be 0, or hidden-tab notebooks would hit-test 37px too low. }
  Result := Point(0, 0);
  if PGtkNoteBook(GetContainerWidget)^.get_tab_pos <> GTK_POS_TOP then
    Exit;
  TabBarH := 0;
  TabBarChild := gtk4_widget_get_first_child(GetContainerWidget);
  if (TabBarChild <> nil) and TabBarChild^.get_mapped then
    TabBarH := TabBarChild^.get_allocated_height;
  if TabBarH > 0 then
    Result := Point(0, TabBarH);
end;

{ The client area of a notebook of the given size: the notebook minus its tab
  bar. Not the allocation of the current page: its size request drives the
  minimum of the GtkStack, which would come back here and keep the page from
  shrinking.

  The tab bar is the GtkBox among the two children, the other being the
  GtkStack of the pages (gtknotebook.c gtk_notebook_init) - not always the
  first child: with the tabs at the bottom or on the right the stack comes
  first (gtk_notebook_update_tab_pos). Its size is measured, not read from
  its allocation, which is that of the last layout: right after the tabs
  changed (TabHeight, an image, ShowTabs, TabPosition) the allocation is
  still the old one, or empty. A hidden tab bar (ShowTabs = False) takes
  nothing; at the left or right it takes width, not height. }
function TGtk4NoteBook.ClientRectFor(AWidth, AHeight: Integer): TRect;
var
  NB, AChild, AHeader: PGtkWidget;
  AMin, ANat: gint;
  B: TGtkBorder;
begin
  Result := Rect(0, 0, Max(0, AWidth), Max(0, AHeight));
  NB := GetContainerWidget;
  if NB = nil then Exit;
  { the frame of the notebook itself (border and padding of its CSS node - one
    pixel a side with the usual theme) is not page area: GTK gives the tab bar
    and the pages what is left inside it (measured: 498x148 of 500x150).
    Without this the page was two pixels wider and higher than what is shown,
    and what stood at its right and bottom edge was cut. }
  B.left := 0; B.right := 0; B.top := 0; B.bottom := 0;
  NB^.get_style_context^.get_border(@B);
  AWidth := AWidth - B.left - B.right;
  AHeight := AHeight - B.top - B.bottom;
  B.left := 0; B.right := 0; B.top := 0; B.bottom := 0;
  NB^.get_style_context^.get_padding(@B);
  AWidth := AWidth - B.left - B.right;
  AHeight := AHeight - B.top - B.bottom;
  Result := Rect(0, 0, Max(0, AWidth), Max(0, AHeight));
  AHeader := nil;
  AChild := gtk4_widget_get_first_child(NB);
  while AChild <> nil do
  begin
    if g_type_check_instance_is_a(PGTypeInstance(AChild), gtk_box_get_type) then
    begin
      AHeader := AChild;
      Break;
    end;
    AChild := gtk4_widget_get_next_sibling(AChild);
  end;
  if AHeader = nil then Exit;
  if not AHeader^.get_visible then
  begin
    { hidden although the tabs are to be shown: there is no page yet
      (gtk_notebook_init hides the bar until one is added). Reserve the usual
      height, as was done here before; the first page asks again
      (InsertPage). }
    if PGtkNotebook(NB)^.get_show_tabs and
       (PGtkNotebook(NB)^.get_tab_pos in [GTK_POS_TOP, GTK_POS_BOTTOM]) then
      Result.Bottom := Max(0, AHeight - 37);
    Exit;
  end;

  AMin := 0;
  ANat := 0;
  if PGtkNotebook(NB)^.get_tab_pos in [GTK_POS_LEFT, GTK_POS_RIGHT] then
  begin
    gtk4_widget_measure(AHeader, GTK_ORIENTATION_HORIZONTAL, -1, @AMin, @ANat, nil, nil);
    Result.Right := Max(0, AWidth - ANat);
  end else
  begin
    gtk4_widget_measure(AHeader, GTK_ORIENTATION_VERTICAL, -1, @AMin, @ANat, nil, nil);
    Result.Bottom := Max(0, AHeight - ANat);
  end;
end;

function TGtk4NoteBook.getClientRect: TRect;
var
  NB: PGtkWidget;
begin
  NB := GetContainerWidget;
  if NB = nil then Exit(Rect(0, 0, 0, 0));
  Result := ClientRectFor(NB^.get_allocated_width, NB^.get_allocated_height);
end;

function TGtk4NoteBook.getPagesCount: integer;
begin
  Result := 0;
  if IsWidgetOk then
    Result := PGtkNoteBook(GetContainerWidget)^.get_n_pages;
end;

procedure EnumerateChildren(ANotebook: PGtkNoteBook);
var
  AList: PGList;
  i: Integer;
  AWidget: PGtkWidget;
  AMinimumH, ANaturalH, ANaturalW, AMinimumW: gint;
begin
  AList := ANoteBook^.get_children;
  for i := 0 to g_list_length(AList) - 1 do
  begin
    AWidget := PGtkWidget(g_list_nth_data(AList, I));
    { GTK4: get_preferred_width/height removed. Use gtk_widget_measure. }
    gtk4_widget_measure(AWidget, GTK_ORIENTATION_VERTICAL, -1, @AMinimumH, @ANaturalH, nil, nil);
    gtk4_widget_measure(AWidget, GTK_ORIENTATION_HORIZONTAL, -1, @AMinimumW, @ANaturalW, nil, nil);
    DebugLn(Format('Child[%d] MinH %d NatH %d MinW %d NatW %d ALLOCW %d ALLOCH %d child_type %s',
      [I, AMinimumH, ANaturalH, AMinimumW, ANaturalW,
      AWidget^.get_allocated_width, AWidget^.get_allocated_height, g_type_name(ANotebook^.child_type)]));
  end;
  g_list_free(AList);
end;

procedure TGtk4NoteBook.InsertPage(ACustomPage: TCustomPage; AIndex: Integer);
var
  Gtk4Page: TGtk4Page;
begin
  if IsWidgetOK then
  begin
    Gtk4Page := TGtk4Page(ACustomPage.Handle);
    with PGtkNoteBook(GetContainerWidget)^ do begin
      insert_page(Gtk4Page.Widget, PGtkWidget(Gtk4Page.FTabBox), AIndex);
      Gtk4Page.ApplyTabSize;
      // Check why this give sometimes: Gtk-WARNING: Negative content width -1 (allocation 1, extents 1x1) while allocating gadget (node notebook, owner GtkNotebook)
      resize_children;
    end;
    { the first page shows the tab bar; a tab may be higher than the others }
    TabBarSizeChanged;
  end;
end;

procedure TGtk4NoteBook.MovePage(ACustomPage: TCustomPage; ANewIndex: Integer);
begin
  if IsWidgetOK then
    PGtkNoteBook(GetContainerWidget)^.reorder_child(TGtk4Widget(ACustomPage.Handle).Widget, ANewIndex);
end;

procedure TGtk4NoteBook.RemovePage(AIndex: Integer; AExpectedChild: PGtkWidget);
var
  AMinSizeW, AMinSizeH, ANaturalSizeW, ANaturalSizeH: gint;
  NB: PGtkNotebook;
  AChild: PGtkWidget;
  PageCount, ARemoveIndex: Integer;
  procedure TraceSkip(const AReason: String);
  begin
    DebugLn(Format('[GTK4-TRACE][NB.RemovePage] SKIP reason=%s lcl=%s index=%d expected=%p widget=%p',
      [AReason, dbgsName(LCLObject), AIndex, Pointer(AExpectedChild), Pointer(FWidget)]));  end;
begin
  if FDestroyingNotebook then
  begin
    TraceSkip('destroying-flag');
    Exit;
  end;
  if (LCLObject = nil) or (csDestroying in LCLObject.ComponentState) then
  begin
    TraceSkip('lcl-destroying');
    Exit;
  end;
  if Assigned(Application) and Application.Terminated then
  begin
    TraceSkip('app-terminated');
    Exit;
  end;
  if IsWidgetOK then
  begin
    NB:=PGtkNotebook(GetContainerWidget);
    if NB = nil then
    begin
      TraceSkip('nb-nil');
      Exit;
    end;
    if NB^.in_destruction then
    begin
      TraceSkip('nb-in-destruction');
      Exit;
    end;
    DebugLn(Format('[GTK4-TRACE][NB.RemovePage] ENTER lcl=%s index=%d expected=%p pages=%d nb=%p',
      [dbgsName(LCLObject), AIndex, Pointer(AExpectedChild), NB^.get_n_pages, Pointer(NB)]));
    ARemoveIndex := AIndex;
    if AExpectedChild <> nil then
    begin
      if (not Gtk4IsWidget(AExpectedChild)) or AExpectedChild^.in_destruction then
      begin
        TraceSkip('expected-invalid-or-destroying');
        Exit;
      end;
      if AExpectedChild^.get_parent <> PGtkWidget(NB) then
      begin
        DebugLn(Format('[GTK4-TRACE][NB.RemovePage] PARENT-MISMATCH expected=%p parent=%p nb=%p',
          [Pointer(AExpectedChild), Pointer(AExpectedChild^.get_parent), Pointer(NB)]));
        TraceSkip('expected-parent-mismatch');
        Exit;
      end;
      ARemoveIndex := NB^.page_num(AExpectedChild);
      if ARemoveIndex < 0 then
      begin
        TraceSkip('expected-page-num-negative');
        Exit;
      end;
      AChild := AExpectedChild;
    end
    else
    begin
      PageCount := NB^.get_n_pages;
      if (AIndex < 0) or (AIndex >= PageCount) then
      begin
        TraceSkip('index-out-of-range');
        Exit;
      end;
      AChild := NB^.get_nth_page(AIndex);
      if (AChild = nil) or (AChild^.get_parent = nil) then
      begin
        TraceSkip('child-or-parent-nil');
        Exit;
      end;
      if AChild^.in_destruction then
      begin
        TraceSkip('child-in-destruction');
        Exit;
      end;
      if AChild^.get_parent <> PGtkWidget(NB) then
      begin
        DebugLn(Format('[GTK4-TRACE][NB.RemovePage] INDEX-CHILD-PARENT-MISMATCH child=%p parent=%p nb=%p',
          [Pointer(AChild), Pointer(AChild^.get_parent), Pointer(NB)]));
        TraceSkip('index-child-parent-mismatch');
        Exit;
      end;
    end;
    DebugLn(Format('[GTK4-TRACE][NB.RemovePage] CALL remove_page idx=%d child=%p parent=%p nb=%p',
      [ARemoveIndex, Pointer(AChild), Pointer(AChild^.get_parent), Pointer(NB)]));
    NB^.remove_page(ARemoveIndex);
    { GTK4: get_preferred_width/height removed. Use gtk_widget_measure. }
    gtk4_widget_measure(PGtkWidget(NB), GTK_ORIENTATION_HORIZONTAL, -1, @AMinSizeW, @ANaturalSizeW, nil, nil);
    gtk4_widget_measure(PGtkWidget(NB), GTK_ORIENTATION_VERTICAL, -1, @AMinSizeH, @ANaturalSizeH, nil, nil);
    NB^.resize_children;
  end;
end;

procedure TGtk4NoteBook.SetPageIndex(AIndex: Integer);
var
  NB: PGtkNotebook;
  CurPage, TL, F, Target, PrevHold: PGtkWidget;
begin
  if not IsWidgetOK then Exit;
  NB := PGtkNotebook(GetContainerWidget);
  { N-293: the focus is in the page that goes - on the tabs first, as in
    GtkNotebookSwitchPage (which is not run for a change made by the program):
    GTK moved it twice, into the new page and one control on, before the LCL
    chose the first one (measured: the second control of the new page got
    OnEnter and OnExit in between; gtk2 has neither) }
  if NB^.get_current_page <> AIndex then
  begin
    CurPage := NB^.get_nth_page(NB^.get_current_page);
    TL := PGtkWidget(NB)^.get_ancestor(gtk_window_get_type);
    if (CurPage <> nil) and (TL <> nil) then
    begin
      F := gtk_window_get_focus(PGtkWindow(TL));
      Target := NB^.get_nth_page(AIndex);
      { in the page shown, or in another one that is not the page asked for
        (N-296): OnChange that goes on to a third page finds the focus in the
        page GTK has not shown yet (measured: it stayed there, hidden, and
        no key reached the program any more) }
      if (F <> nil) and (F <> PGtkWidget(NB)) and F^.is_ancestor(PGtkWidget(NB))
         and ((Target = nil) or not ((F = Target) or F^.is_ancestor(Target))) then
      begin
        if not NB^.get_show_tabs then
        begin
          { N-295: without tabs (ShowTabs = False) the notebook takes no
            focus, and the LCL has taken its own from the page that goes
            already (the form has no active control here), so it chooses
            nothing afterwards: GTK moved the focus twice as above and the
            LCL followed it (measured: OnEnter and OnExit of the first and
            the second control, then the first again; gtk2: the first, once).
            To nothing instead, not told to the LCL, and after the change to
            the control the LCL would choose - when there is one. OnExit ran
            before this; OnEnter runs in FocusFirstOfPage. }
          if HasFirstOfPage then
          begin
            { Target is only compared }
            Target := NB^.get_nth_page(AIndex);
            g_object_ref(NB);
            g_object_ref(TL);
            try
              { the one before is put back: OnChange of the control that
                loses the focus can come here again, for another window }
              PrevHold := Gtk4FocusNotifyHoldWin;
              Gtk4FocusNotifyHoldWin := TL;
              try
                gtk_window_set_focus(PGtkWindow(TL), nil);
              finally
                Gtk4FocusNotifyHoldWin := PrevHold;
              end;
              { the control that lost it may have had text of an input
                method to give up, and OnChange ran }
              if Gtk4IsLiveWidgetPointer(Self) and IsWidgetOK
                 and (PGtkNotebook(GetContainerWidget) = NB)
                 and (Target <> nil) and (NB^.page_num(Target) >= 0) then
              begin
                NB^.set_current_page(NB^.page_num(Target));
                if Gtk4IsLiveWidgetPointer(Self) and IsWidgetOK
                   and (PGtkNotebook(GetContainerWidget) = NB) then
                  FocusFirstOfPage;
              end;
              { the LCL gave no control the focus after all (the form is not
                the active one): the loss it was not told above }
              if (not TL^.in_destruction)
                 and (gtk_window_get_focus(PGtkWindow(TL)) = nil)
                 and Gtk4CurrentFocusInWindow(PGObject(TL)) then
                Gtk4DeliverFocusChange(nil);
            finally
              g_object_unref(TL);
              g_object_unref(NB);
            end;
            Exit;
          end;
        end
        else
        begin
          { OnExit is user code: the notebook may be gone after it, and the
            page asked for may have another index or have left (TabVisible).
            Target is only compared. }
          Target := NB^.get_nth_page(AIndex);
          g_object_ref(NB);
          try
            SetFocus;
            if not Gtk4IsLiveWidgetPointer(Self) or not IsWidgetOK
               or (PGtkNotebook(GetContainerWidget) <> NB) then Exit;
            if Target = nil then Exit;
            AIndex := NB^.page_num(Target);
            if AIndex < 0 then Exit;
          finally
            g_object_unref(NB);
          end;
        end;
      end;
    end;
  end;
  NB^.set_current_page(AIndex);
end;

{ The tabs may have changed their size or place (TabHeight, a tab image,
  TabPosition, ShowTabs, the first page): the client area of the pages changes with it, but the control
  itself keeps its size, so nothing tells the LCL. Ask it to read the client
  rectangle again once GTK has laid the tab bar out (getClientRect reads the
  allocation of the bar). }
procedure TGtk4NoteBook.TabBarSizeChanged;
begin
  if not IsWidgetOK or FDestroyingNotebook or (FTabBarIdleId <> 0) then Exit;
  FTabBarIdleId := g_idle_add(@Gtk4NoteBookTabBarIdleCB, Self);
end;

procedure TGtk4NoteBook.SetShowTabs(const AShowTabs: Boolean);
begin
  if IsWidgetOK then
    PGtkNoteBook(GetContainerWidget)^.set_show_tabs(AShowTabs);
end;

procedure TGtk4NoteBook.SetTabPosition(const ATabPosition: TTabPosition);
const
  GtkPositionTypeMap: array[TTabPosition] of TGtkPositionType =
  (
    { tpTop    } GTK_POS_TOP,
    { tpBottom } GTK_POS_BOTTOM,
    { tpLeft   } GTK_POS_LEFT,
    { tpRight  } GTK_POS_RIGHT
  );
begin
  if IsWidgetOK then
    PGtkNoteBook(GetContainerWidget)^.set_tab_pos(GtkPositionTypeMap[ATabPosition]);
end;

procedure TGtk4NoteBook.SetTabLabelText(AChild: TCustomPage; const AText: String);
begin
  if IsWidgetOK then
    TGtk4Widget(AChild.Handle).setText(AText);
end;

function TGtk4NoteBook.GetTabLabelText(AChild: TCustomPage): String;
begin
  if IsWidgetOK then
    Result := TGtk4Widget(AChild.Handle).getText
  else
    Result := '';
end;

{ TGtk4MenuShell - GTK4: GMenu model based }

var
  Gtk4MenuItemCounter: Integer = 0;

constructor TGtk4MenuShell.Create(const AMenu: TMenu; AExistingWidget: PGtkWidget);
begin
  inherited Create;
  MenuObject := AMenu;
  FCentralWidget := nil;
  if AExistingWidget <> nil then
  begin
    { Wrapping an existing widget (e.g. form's PopoverMenuBar).
      The model and action group will be set by the caller (WS layer).
      Don't create our own — they'd just leak. }
    FOwnWidget := False;
    FWidget := AExistingWidget;
    FMenuModel := nil;
    FActionGroup := nil;
  end else
  begin
    { Creating a new menu (e.g. popup menu). Create our own model/group. }
    FOwnWidget := True;
    FMenuModel := PGMenu(g_menu_new);
    FActionGroup := g_simple_action_group_new;
  end;
  InitializeWidget;
end;

procedure TGtk4MenuShell.InitializeWidget;
begin
  if FOwnWidget then
    FWidget := CreateWidget(FParams);

  { For wrapped external widgets (main menu bar owned by TGtk4Window),
    avoid storing Self as destroy callback data to prevent stale-pointer calls
    after wrapper destruction. }
  if (FWidget <> nil) and FOwnWidget then
    g_signal_connect_data(FWidget, 'destroy', TGCallback(@TGtk4Widget.destroy_event), Self, nil, G_CONNECT_DEFAULT);
  LCLIntf.SetProp(HWND(Self),'lclwidget',Self);
end;

destructor TGtk4MenuShell.Destroy;
begin
  { Only free model/action group if we own them (popup menus).
    For main menus, these belong to the TGtk4Window. }
  if FOwnWidget then
  begin
    if FMenuModel <> nil then
    begin
      if Gtk4IsObject(PGObject(FMenuModel)) then
        g_object_unref(FMenuModel);
      FMenuModel := nil;
    end;
    if FActionGroup <> nil then
    begin
      if Gtk4IsObject(PGObject(FActionGroup)) then
        g_object_unref(FActionGroup);
      FActionGroup := nil;
    end;
  end;
  inherited Destroy;
end;


{ TGtk4MenuBar - GTK4: uses GtkPopoverMenuBar }

function TGtk4MenuBar.CreateWidget(const Params: TCreateParams): PGtkWidget;
begin
  FWidgetType := [wtWidget, wtMenuBar];
  Result := gtk4_popover_menu_bar_new_from_model(PGMenuModel(FMenuModel));
  { Install action group on the menu bar widget so actions are found }
  gtk_widget_insert_action_group(Result, PgChar('menu'), PGActionGroup(FActionGroup));
end;

{ TGtk4Menu - GTK4: uses GtkPopoverMenu for popup menus }

function TGtk4Menu.CreateWidget(const Params: TCreateParams): PGtkWidget;
begin
  FWidgetType := [wtWidget, wtMenu];
  Result := gtk4_popover_menu_new_from_model(PGMenuModel(FMenuModel));
  gtk4_popover_set_has_arrow(Result, False);
  gtk_widget_insert_action_group(Result, PgChar('menu'), PGActionGroup(FActionGroup));
end;

{ TGtk4MenuItem - GTK4: GMenuItem + GSimpleAction pair }

function TGtk4MenuItem.GetCaption: string;
begin
  if MenuItem <> nil then
    Result := MenuItem.Caption
  else
    Result := '';
end;

procedure TGtk4MenuItem.SetCaption(const AValue: string);
begin
  { GTK4: GMenu is immutable per-item. To change label, we'd need to
    rebuild the menu model. For now, store and rebuild on next attach. }
  if MenuItem <> nil then
    MenuItem.Caption := AValue;
end;

function TGtk4MenuItem.CreateWidget(const Params: TCreateParams): PGtkWidget;
begin
  { GTK4: Menu items are not widgets. We don't create a GtkWidget here.
    Instead, GMenuItem objects are inserted into GMenu models.
    Return nil - the "handle" for a menu item is the TGtk4MenuItem object itself. }
  Result := nil;
  FWidgetType := [wtWidget, wtMenuItem];
end;

{ State value for a radio menu item's string-state action: the GMenuItem
  target is the fixed 'on', so 'on' marks the item toggled and '' clears it. }
function Gtk4RadioMenuStateValue(AChecked: Boolean): PgChar;
begin
  if AChecked then
    Result := 'on'
  else
    Result := '';
end;

{ Build a checked-state variant matching the ACTION's actual state type.
  TMenuItem.RadioItem can be flipped at runtime: the LCL setter changes the
  sibling FRadioItem fields directly and only recreates SELF's handle, so a
  sibling can be RadioItem=True in the LCL while still owning the boolean
  action created earlier — deciding the variant type from the LCL flag would
  send a mismatched type. }
function Gtk4MenuCheckStateVariant(AAction: PGSimpleAction; AChecked: Boolean): PGVariant;
var
  StateType: PGVariantType;
begin
  StateType := g_action_get_state_type(PGAction(AAction));
  if (StateType <> nil) and
     (g_variant_type_peek_string(StateType)^ = 's') then
    Result := g_variant_new_string(Gtk4RadioMenuStateValue(AChecked))
  else
    Result := g_variant_new_boolean(AChecked);
end;

constructor TGtk4MenuItem.Create(const AMenuItem: TMenuItem);
var
  ALabel: string;
  RadioType: PGVariantType;
begin
  inherited Create;
  MenuItem := AMenuItem;
  FOwnWidget := False; { No widget to own }
  Lock := 0;

  { Generate unique action name }
  Inc(Gtk4MenuItemCounter);
  FActionName := 'item-' + IntToStr(Gtk4MenuItemCounter);

  { Create GSimpleAction for this menu item }
  if AMenuItem.Caption = cLineCaption then
  begin
    { Separator - no action needed }
    FAction := nil;
    FGMenuItem := nil;
  end
  else if AMenuItem.RadioItem then
  begin
    { Radio items need a STRING-state action plus a target on the menu
      item: GtkMenuTrackerItem assigns ROLE_RADIO (radio dot) only when
      the item carries a target and the action is stateful, with
      toggled = (state == target); a boolean state renders a CHECK mark
      (gtkmenutrackeritem.c). The parameter type must match the target
      type or the tracker disables the item. Exclusivity stays LCL-driven
      (per-item actions, sibling sync in SetCheck), so the target is a
      fixed 'on' and unchecked items hold ''. }
    RadioType := g_variant_type_new('s');
    FAction := g_simple_action_new_stateful(
      PgChar(FActionName), RadioType,
      g_variant_new_string(Gtk4RadioMenuStateValue(AMenuItem.Checked)));
    g_variant_type_free(RadioType);
    g_simple_action_set_enabled(FAction, AMenuItem.Enabled);
  end
  else if AMenuItem.IsCheckItem then
  begin
    { Stateful boolean action for check items }
    FAction := g_simple_action_new_stateful(
      PgChar(FActionName), nil,
      g_variant_new_boolean(AMenuItem.Checked));
    g_simple_action_set_enabled(FAction, AMenuItem.Enabled);
  end
  else
  begin
    { Normal action }
    FAction := g_simple_action_new(PgChar(FActionName), nil);
    g_simple_action_set_enabled(FAction, AMenuItem.Enabled);
  end;
  if (FAction <> nil) and Gtk4IsObject(PGObject(FAction)) then
    g_object_set_data(PGObject(FAction), 'lcl-menuitem', AMenuItem);

  { Create GMenuItem }
  if AMenuItem.Caption = cLineCaption then
  begin
    { Separator: represented as a section boundary in GMenu }
    FGMenuItem := nil;
  end
  else
  begin
    ALabel := ReplaceAmpersandsWithUnderscores(AMenuItem.Caption);
    FGMenuItem := g_menu_item_new(PgChar(ALabel), PgChar('menu.' + FActionName));
    { Keep our own strong reference. The menu model API may consume/unref
      temporary items when inserting them into a GMenu. }
    if (FGMenuItem <> nil) and Gtk4IsObject(PGObject(FGMenuItem)) then
    begin
      { Radio items: attach the fixed target so the menu tracker assigns
        the radio role (see the action comment above). }
      if AMenuItem.RadioItem then
        g_menu_item_set_action_and_target_value(FGMenuItem,
          PgChar('menu.' + FActionName), g_variant_new_string('on'));
      g_object_ref(PGObject(FGMenuItem));
      { GTK4 menu accelerator parsing can hit regex assertions if accel is NULL.
        Keep it initialized and let SetShortCut overwrite it when needed. }
      g_menu_item_set_attribute_value(FGMenuItem, 'accel',
        g_variant_new_string(''));
    end;
  end;

  FSubMenu := nil;
  FSubAction := nil;
  FSubHasNested := False;

  InitializeWidget;
end;

destructor TGtk4MenuItem.Destroy;
begin
  if FAction <> nil then
  begin
    if Gtk4IsObject(PGObject(FAction)) then
    begin
      g_signal_handlers_disconnect_matched(PGObject(FAction), [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
      g_object_set_data(PGObject(FAction), 'lcl-menuitem', nil);
    end;
  end;
  if FSubAction <> nil then
  begin
    { the cleared data is what stops its callback (it may be running: the
      item can be freed from the OnClick it delivers) }
    if Gtk4IsObject(PGObject(FSubAction)) then
    begin
      g_object_set_data(PGObject(FSubAction), 'lcl-menuitem', nil);
      g_object_unref(PGObject(FSubAction));
    end;
    FSubAction := nil;
  end;
  if FSubMenu <> nil then
  begin
    if Gtk4IsObject(PGObject(FSubMenu)) then
      g_object_unref(PGObject(FSubMenu));
    FSubMenu := nil;
  end;
  if FGMenuItem <> nil then
  begin
    if Gtk4IsObject(PGObject(FGMenuItem)) then
      g_object_unref(PGObject(FGMenuItem));
    FGMenuItem := nil;
  end;
  if FAction <> nil then
  begin
    if Gtk4IsObject(PGObject(FAction)) then
      g_object_unref(PGObject(FAction));
    FAction := nil;
  end;
  inherited Destroy;
end;

{ GAction 'activate' callback - dispatches LM_ACTIVATE to the LCL TMenuItem }
procedure Gtk4MenuActionActivated({%H-}action: PGSimpleAction;
  {%H-}parameter: PGVariant; user_data: gpointer); cdecl;
var
  Msg: TLMessage;
  LCLMenuItem: TMenuItem;
begin
  LCLMenuItem := nil;
  if (action <> nil) and Gtk4IsObject(PGObject(action)) then
    LCLMenuItem := TMenuItem(g_object_get_data(PGObject(action), 'lcl-menuitem'));
  if Assigned(LCLMenuItem) and not (csDestroying in LCLMenuItem.ComponentState) then
  begin
    FillChar(Msg{%H-}, SizeOf(Msg), #0);
    Msg.Msg := LM_ACTIVATE;
    LCLMenuItem.Dispatch(Msg);
  end;
  if user_data = nil then ;
end;

{ GAction 'change-state' callback for check/radio items }
procedure Gtk4MenuActionChangeState({%H-}action: PGSimpleAction;
  value: PGVariant; user_data: gpointer); cdecl;
var
  LCLMenuItem: TMenuItem;
begin
  { Do NOT blindly accept GTK's proposed toggle: the LCL owns check/radio
    state (gtk2 parity — the native indicator must mirror
    TMenuItem.Checked). Dispatch the click first (LM_ACTIVATE → Click,
    which applies AutoCheck / runs OnClick and reaches WS SetCheck when
    Checked changes), then force the native state to the LCL truth. This
    keeps an item whose OnClick leaves Checked unchanged from drifting
    (previously the indicator toggled natively while the LCL state did
    not). set_state does not re-emit change-state, so no recursion. }
  if action = nil then Exit;
  { Hold a ref across the dispatch: the click handler may free the menu
    item, whose destructor unrefs the action — probing a possibly-freed
    GObject afterwards would itself be use-after-free. Our ref keeps the
    object alive; the destructor clears the 'lcl-menuitem' data first,
    which is the reliable signal to skip the post-dispatch sync. }
  g_object_ref(PGObject(action));
  try
    Gtk4MenuActionActivated(action, nil, user_data);
    LCLMenuItem := TMenuItem(g_object_get_data(PGObject(action), 'lcl-menuitem'));
    if Assigned(LCLMenuItem) and not (csDestroying in LCLMenuItem.ComponentState) then
      g_simple_action_set_state(action,
        Gtk4MenuCheckStateVariant(action, LCLMenuItem.Checked));
  finally
    g_object_unref(PGObject(action));
  end;
  if value = nil then ;
end;

procedure TGtk4MenuItem.InitializeWidget;
begin
  { GTK4: Menu items are NOT widgets. Do NOT call SetProp — it triggers
    GetWidget which loops forever since FWidget is nil.
    Just connect the GAction 'activate' signal. }
  if FAction <> nil then
  begin
    if MenuItem.IsCheckItem or MenuItem.RadioItem then
      g_signal_connect_data(FAction, 'change-state',
        TGCallback(@Gtk4MenuActionChangeState), Self, nil, G_CONNECT_DEFAULT)
    else
      g_signal_connect_data(FAction, 'activate',
        TGCallback(@Gtk4MenuActionActivated), nil, nil, G_CONNECT_DEFAULT);
  end;
end;

procedure TGtk4MenuItem.SetCheck(ACheck: boolean);
var
  i: Integer;
  Sibling: TMenuItem;
begin
  { A plain command has an action without state: there is no mark to set
    (g_simple_action_set_state asserts). TGtk4WSMenuItem.SetCheck gives an
    item that becomes checked an action with a state first
    (MakeCheckAction). }
  if (FAction <> nil) and (g_action_get_state_type(PGAction(FAction)) = nil) then
    Exit;
  if (FAction <> nil) and (Lock = 0) then
  begin
    Inc(Lock);
    try
      { The variant type must match the ACTION's state type — see
        Gtk4MenuCheckStateVariant for why the LCL RadioItem flag alone
        cannot decide it. }
      g_simple_action_set_state(FAction,
        Gtk4MenuCheckStateVariant(FAction, ACheck));
    finally
      Dec(Lock);
    end;
    { Radio group: LCL TurnSiblingsOff only clears the siblings' FChecked
      field and never calls WS SetCheck for them — gtk2/qt5 get away with
      that through native radio grouping (GtkRadioMenuItem/QActionGroup).
      Our per-item boolean actions have no native grouping, so sync the
      sibling action states here or their indicators stay stale
      (runtime-confirmed: both radio actions read true after switching). }
    if ACheck and (MenuItem <> nil) and MenuItem.RadioItem and
       (MenuItem.Parent <> nil) then
    begin
      for i := 0 to MenuItem.Parent.Count - 1 do
      begin
        Sibling := MenuItem.Parent.Items[i];
        if (Sibling <> MenuItem) and Sibling.RadioItem and
           (Sibling.GroupIndex = MenuItem.GroupIndex) and
           Sibling.HandleAllocated then
          TGtk4MenuItem(Sibling.Handle).SetCheck(False);
      end;
    end;
  end;
end;

{ Push the LCL Checked state of every radio item in this item's group onto
  its native action. Called from RegroupMenuItem after LCL SetGroupIndex ran
  TurnSiblingsOff — which clears sibling FChecked DIRECTLY without any WS
  SetCheck, so a merged sibling's native action would otherwise stay stale
  ('on' while the LCL says unchecked → two radio dots in one group). LCL has
  already enforced exactly-one-checked, so each item's own Checked is
  authoritative; set states directly (no sibling cascade). }
procedure TGtk4MenuItem.SyncGroupToLCL;
var
  i: Integer;
  Item: TMenuItem;
  ItemGtk: TGtk4MenuItem;
begin
  if (MenuItem = nil) or (MenuItem.Parent = nil) then Exit;
  for i := 0 to MenuItem.Parent.Count - 1 do
  begin
    Item := MenuItem.Parent.Items[i];
    if Item.RadioItem and (Item.GroupIndex = MenuItem.GroupIndex) and
       Item.HandleAllocated and (TObject(Item.Handle) is TGtk4MenuItem) then
    begin
      ItemGtk := TGtk4MenuItem(Item.Handle);
      if (ItemGtk.FAction <> nil) and (ItemGtk.Lock = 0) then
      begin
        Inc(ItemGtk.Lock);
        try
          g_simple_action_set_state(ItemGtk.FAction,
            Gtk4MenuCheckStateVariant(ItemGtk.FAction, Item.Checked));
        finally
          Dec(ItemGtk.Lock);
        end;
      end;
    end;
  end;
end;

procedure TGtk4MenuItem.SetEnabled(AEnabled: boolean);
begin
  if FAction <> nil then
    g_simple_action_set_enabled(FAction, AEnabled);
end;

{ Turns the action of a plain command into one that has a state, so the item
  can show a check mark: a new action of the same name takes the place of the
  old one (the kind of a GSimpleAction is fixed when it is created). The
  GMenuItem refers to the action by name and stays as it is; an open menu
  follows at once - GtkMenuTrackerItem takes the role of the item from the
  action it finds under that name (gtk_menu_tracker_item_action_added). }
function TGtk4MenuItem.MakeCheckAction(AGroup: PGSimpleActionGroup; AChecked: Boolean): Boolean;
var
  AOld, ANew: PGSimpleAction;
begin
  Result := False;
  if (FAction = nil) or (MenuItem = nil) or MenuItem.RadioItem then Exit;
  if not Gtk4IsObject(PGObject(FAction)) then Exit;
  if g_action_get_state_type(PGAction(FAction)) <> nil then Exit;
  ANew := g_simple_action_new_stateful(PgChar(FActionName), nil,
    g_variant_new_boolean(AChecked));
  if ANew = nil then Exit;
  g_simple_action_set_enabled(ANew, MenuItem.Enabled);
  g_object_set_data(PGObject(ANew), 'lcl-menuitem', MenuItem);
  g_signal_connect_data(ANew, 'change-state',
    TGCallback(@Gtk4MenuActionChangeState), Self, nil, G_CONNECT_DEFAULT);
  AOld := FAction;
  FAction := ANew;
  Result := True;
  { the old action may be the one whose 'activate' is running (an OnClick
    that sets Checked): its emission holds it; without the data its callback
    does nothing more }
  g_object_set_data(PGObject(AOld), 'lcl-menuitem', nil);
  g_object_unref(PGObject(AOld));
  { in the group only if the old one is: BuildMenuItems adds the action of
    an item that is not in the model yet. Last, and nothing of Self after
    it: the group announces the exchange at once and the rows of an open
    menu react (a row loses the focus for the moment), which can reach
    application code. }
  if (AGroup <> nil) and Gtk4IsObject(PGObject(AGroup))
  and (g_action_map_lookup_action(PGActionMap(AGroup), PgChar(g_action_get_name(PGAction(ANew)))) <> nil) then
    g_action_map_add_action(PGActionMap(AGroup), PGAction(ANew));
end;

{ Remembers (and holds) the GMenu that is this item's submenu in the model. }
procedure TGtk4MenuItem.SetSubMenuModel(AModel: PGMenu);
begin
  if FSubMenu = AModel then Exit;
  if (AModel <> nil) and Gtk4IsObject(PGObject(AModel)) then
    g_object_ref(PGObject(AModel))
  else
    AModel := nil;
  if (FSubMenu <> nil) and Gtk4IsObject(PGObject(FSubMenu)) then
    g_object_unref(PGObject(FSubMenu));
  FSubMenu := AModel;
end;


{ TGtk4ScrollableWin}

function TGtk4ScrollableWin.GetHScrollBarPolicy: TGtkPolicyType;
var
  AScrollWin: PGtkScrolledWindow;
  APolicy: TGtkPolicyType;
begin
  Result := GTK_POLICY_AUTOMATIC;
  AScrollWin := getScrolledWindow;
  if not Gtk4IsScrolledWindow(AScrollWin) then
    exit;
  AScrollWin^.get_policy(@Result, @APolicy);
end;

function TGtk4ScrollableWin.GetVScrollBarPolicy: TGtkPolicyType;
var
  AScrollWin: PGtkScrolledWindow;
  APolicy: TGtkPolicyType;
begin
  Result := GTK_POLICY_AUTOMATIC;
  AScrollWin := getScrolledWindow;
  if not Gtk4IsScrolledWindow(AScrollWin) then
    exit;
  AScrollWin^.get_policy(@APolicy, @Result);
end;

procedure TGtk4ScrollableWin.SetBorderStyle(AValue: TBorderStyle);
begin
  if FBorderStyle=AValue then Exit;
  FBorderStyle:=AValue;
  { GTK4: set_shadow_type removed from GtkScrolledWindow.
    Use CSS border instead (same approach as TGtk4Widget.SetBorderStyle). }
  inherited SetBorderStyle(AValue);
end;

procedure TGtk4ScrollableWin.SetHScrollBarPolicy(AValue: TGtkPolicyType);
var
  AScrollWin: PGtkScrolledWindow;
  APolicyH, APolicyV: TGtkPolicyType;
begin
  AScrollWin := getScrolledWindow;
  if not Gtk4IsScrolledWindow(AScrollWin) then
    exit;
  AScrollWin^.get_policy(@APolicyH, @APolicyV);
  if APolicyH <> AValue then
    AScrollWin^.set_policy(AValue, APolicyV);
end;

procedure TGtk4ScrollableWin.SetVScrollBarPolicy(AValue: TGtkPolicyType);
var
  AScrollWin: PGtkScrolledWindow;
  APolicyH, APolicyV: TGtkPolicyType;
begin
  AScrollWin := getScrolledWindow;
  if not Gtk4IsScrolledWindow(AScrollWin) then
    exit;
  AScrollWin^.get_policy(@APolicyH, @APolicyV);
  if APolicyV <> AValue then
    AScrollWin^.set_policy(APolicyH, AValue);
end;

function Gtk4RangeScrollCB(ARange: PGtkRange; AScrollType: TGtkScrollType;
  AValue: gdouble; AData: TGtk4Widget): gboolean; cdecl;
var
  Msg: TLMVScroll;
  MaxValue: gdouble;
  Widget: PGtkWidget;
  StateFlags: TGtkStateFlags;
begin
  Result := False;

  Widget := PGTKWidget(ARange);
  {$IFDEF SYNSCROLLDEBUG}
  DebugLn(Format('Trace:[Gtk4RangeScrollCB] Value: %d', [RoundToInt(AValue)]),' IsHScrollBar ',dbgs(PGtkOrientable(ARange)^.get_orientation = GTK_ORIENTATION_HORIZONTAL));
  {$ENDIF}
  if PGtkOrientable(ARange)^.get_orientation = GTK_ORIENTATION_HORIZONTAL then
    Msg.Msg := LM_HSCROLL
  else
    Msg.Msg := LM_VSCROLL;

  if ARange^.adjustment^.page_size > 0 then
    MaxValue := ARange^.adjustment^.upper - ARange^.adjustment^.page_size
  else
    MaxValue := ARange^.adjustment^.upper;

  if (AValue > MaxValue) then
    AValue := MaxValue
  else if (AValue < ARange^.adjustment^.lower) then
    AValue := ARange^.adjustment^.lower;

  with Msg do
  begin
    Pos := Round(AValue);
    if Pos < High(SmallPos) then
      SmallPos := Pos
    else
      SmallPos := High(SmallPos);
    { ScrollBar HWND is not used by LCL scroll handlers (TControlScrollBar.ScrollHandler).
      Passing parent widget handle for API compatibility. }
    ScrollBar := HWND(AData);
    ScrollCode := Gtk4ScrollTypeToScrollCode(AScrollType);
  end;
  DeliverMessage(AData.LCLObject, Msg);

  if Msg.Scrollcode = SB_THUMBTRACK then
  begin
    StateFlags := Widget^.get_state_flags;
    if not (GTK_STATE_FLAG_ACTIVE in StateFlags) then
    begin
      Msg.ScrollCode := SB_THUMBPOSITION;
      DeliverMessage(AData.LCLObject, Msg);
      Msg.ScrollCode := SB_ENDSCROLL;
      DeliverMessage(AData.LCLObject, Msg);
    end;
  end else
    Widget^.set_state_flags([GTK_STATE_FLAG_ACTIVE], True);

  if (AData.LCLObject is TScrollingWinControl) and
  ((Msg.ScrollCode=SB_LINEUP) or (Msg.ScrollCode=SB_LINEDOWN)) then
    Result:=True;
end;

{ Re-apply the LCL client coordinates of every windowed child so that
  TGtk4Widget.Move recomputes the GtkFixed position with the current
  adjustment value. Used by LCL-managed scrolled containers after a native
  adjustment change (see Gtk4ParentScrollOffset). }
procedure Gtk4RepinScrolledChildren(AWinControl: TWinControl);
var
  i: Integer;
  Child: TControl;
begin
  for i := 0 to AWinControl.ControlCount - 1 do
  begin
    Child := AWinControl.Controls[i];
    if (Child is TWinControl) and TWinControl(Child).HandleAllocated then
      TGtk4Widget(TWinControl(Child).Handle).Move(Child.Left, Child.Top);
  end;
end;

function Gtk4ScrollFixedRedrawIdleCB(AData: gpointer): gboolean; cdecl;
begin
  Result := G_SOURCE_REMOVE_;
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  { still inside the fixed's snapshot (a nested main loop is pumping while LCL
    paint code runs): a queue_draw now would be discarded, try again later }
  if Gtk4ScrollFixedSnapshotDepth > 0 then Exit(G_SOURCE_CONTINUE);   { keep the source }
  TGtk4ScrollableWin(AData).FRedrawIdleId := 0;
  if TGtk4Widget(AData).GetContainerWidget <> nil then
    TGtk4Widget(AData).GetContainerWidget^.queue_draw;
end;

{ The client rectangle of a scroll box shrinks when a scrollbar appears and
  grows when it goes, but only at the next GTK layout - after the LCL has asked
  for it (TControlScrollBar.UpdateScrollBar) and cached the old answer. GTK4
  has no size-allocate signal; the layout shows as the adjustment's page_size
  changing ("changed"). Tell the LCL then, from idle: the signal comes from
  the middle of the layout, or from inside SetScrollInfo. Without this the
  LCL page stays too large by the scrollbar size and the end of the content
  is out of the LCL's range. }
{ SetScrollInfo sizes the scroll GtkFixed as (nMax - nPage) + viewport, so that
  the adjustment's last position is the LCL's. The LCL sends the range from its
  Resize, before GTK has laid the control out at the new size: the viewport
  used there is the old one and the content comes out wrong by the change of
  size (a scroll box made 60 px taller could not reach its last 60 px). Redo
  the sum when the layout is done, with the range and page SetScrollInfo was
  given. }
procedure Gtk4ScrollReapplyContentSize(AWin: TGtk4ScrollableWin);
var
  SW: PGtkScrolledWindow;
  CW, sb: PGtkWidget;
  Alloc: TGtkAllocation;
  View: array[Boolean] of gint;
  Req, NewReq: array[Boolean] of gint;
  V: Boolean;
  Sum: Int64;
begin
  SW := AWin.GetScrolledWindow;
  CW := AWin.GetContainerWidget;
  if (SW = nil) or (CW = nil) or not Gtk4IsScrolledWindow(SW) then Exit;
  if g_object_get_data(PGObject(CW), 'lcl-scroll-fixed') = nil then Exit;
  PGtkWidget(SW)^.get_allocation(@Alloc);
  if (Alloc.width <= 0) or (Alloc.height <= 0) then Exit;
  View[False] := Alloc.width;
  View[True] := Alloc.height;
  sb := SW^.get_vscrollbar;
  if (sb <> nil) and sb^.get_visible and sb^.get_child_visible then
    Dec(View[False], gtk_widget_get_allocated_width(sb));
  sb := SW^.get_hscrollbar;
  if (sb <> nil) and sb^.get_visible and sb^.get_child_visible then
    Dec(View[True], gtk_widget_get_allocated_height(sb));
  CW^.get_size_request(@Req[False], @Req[True]);
  NewReq := Req;
  for V := False to True do
  begin
    if View[V] < 1 then View[V] := 1;
    { -1: SetScrollInfo found nothing to scroll on this axis }
    if (Req[V] = -1) or not (AWin.SIHasRange[V] and AWin.SIHasPage[V]) then Continue;
    Sum := Int64(AWin.SIMax[V]) - AWin.SIPage[V] + View[V];
    if Sum > High(gint) then Continue;
    if Sum < View[V] then Sum := View[V];
    NewReq[V] := Sum;
  end;
  if (NewReq[False] <> Req[False]) or (NewReq[True] <> Req[True]) then
    CW^.set_size_request(NewReq[False], NewReq[True]);
end;

function Gtk4ScrollClientRectIdleCB(AData: gpointer): gboolean; cdecl;
var
  AWin: TGtk4ScrollableWin;
begin
  Result := G_SOURCE_REMOVE_;
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  AWin := TGtk4ScrollableWin(AData);
  AWin.FClientIdleId := 0;
  if not AWin.CanSendLCLMessage then Exit;
  if not AWin.IsWidgetOK then Exit;
  if not AWin.LCLObject.HandleAllocated then Exit;
  Gtk4ScrollReapplyContentSize(AWin);
  if not ((AWin.LCLObject is TScrollingWinControl)
    or (AWin is TGtk4Memo) or (AWin is TGtk4ListView)) then Exit;
  { drops the cached rectangle, asks again and resizes only if the answer is
    not the one the controls were last aligned to (asking the LCL for its
    ClientRect to compare here would refresh the cache and hide a change) }
  try
    AWin.LCLObject.DoAdjustClientRectChange;
  except
    { OnResize of the program: an exception must not leave through GLib }
    Application.HandleException(nil);
  end;
end;

{ Runs before the layout of the next frame, the idle source after it }
function Gtk4ScrollStyleTickCB({%H-}AWidget: PGtkWidget; {%H-}AClock: PGdkFrameClock;
  AData: gpointer): gboolean; cdecl;
begin
  Result := G_SOURCE_REMOVE_;
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  if TGtk4ScrollableWin(AData).FClientIdleId = 0 then
    TGtk4ScrollableWin(AData).FClientIdleId := g_idle_add(@Gtk4ScrollClientRectIdleCB, AData);
end;

procedure Gtk4ScrollStyleChanged(AWin: TGtk4ScrollableWin);
var
  HPol, VPol: TGtkPolicyType;
begin
  if not AWin.LCLObject.Showing then
  begin
    AWin.LCLObject.InvalidateClientRectCache(False);
    Exit;
  end;
  AWin.GetScrolledWindow^.get_policy(@HPol, @VPol);
  { once per change of the style, not whenever an automatic bar comes or goes:
    a program that fits its columns to ClientWidth could switch such a bar off
    and on without end }
  if (HPol = GTK_POLICY_AUTOMATIC) or (VPol = GTK_POLICY_AUTOMATIC) then
    gtk_widget_add_tick_callback(PGtkWidget(AWin.GetScrolledWindow), @Gtk4ScrollStyleTickCB, AWin, nil);
  AWin.LCLObject.DoAdjustClientRectChange;
end;

procedure Gtk4ScrollClientRectCB(AAdj: PGtkAdjustment; AData: TGtk4ScrollableWin); cdecl;
begin
  if (AAdj = nil) or (AData = nil) then Exit;
  if not Gtk4IsLiveWidgetPointer(AData) then Exit;
  if AData.FClientIdleId <> 0 then Exit;
  if not AData.CanSendLCLMessage then Exit;
  if not AData.IsWidgetOK then Exit;
  { no comparison here: GtkScrolledWindow allocates the viewport (this
    signal) before its scrollbars, whose sizes getClientRect subtracts }
  AData.FClientIdleId := g_idle_add(@Gtk4ScrollClientRectIdleCB, AData);
end;

{ Connected to "changed" and "value-changed" of both adjustments of a scrolling
  container (SetScrollBarsSignalHandlers). The scroll GtkFixed's cairo node
  covers only the viewport-visible region (LCLGtkFixedSnapshot), so whenever the
  visible region moves (value) or grows (page_size) the fixed must be
  re-snapshotted even when the LCL side does not repaint: GTK reuses a widget's
  cached render node when only its parent moved or grew (gtkwidget.c:11646,
  :4062). Independent of Gtk4ScrollAdjChangedCB's InUpdate guard on purpose
  (SetScrollInfo configures the adjustment inside BeginUpdate). If the change
  happens while the fixed is being snapshotted (LCL paint code changing the
  scroll state), queue_draw would be swallowed by the draw_needed flag that the
  snapshot clears afterwards (gtkwidget.c:3545, :11629) - defer it to idle. }
procedure Gtk4ScrollFixedRedrawCB(AAdj: PGtkAdjustment; AData: TGtk4ScrollableWin); cdecl;
var
  CW: PGtkWidget;
begin
  if (AAdj = nil) or (AData = nil) then Exit;
  if not Gtk4IsLiveWidgetPointer(AData) then Exit;
  if AData.LCLObject = nil then Exit;
  CW := AData.GetContainerWidget;
  if (CW = nil) or (g_object_get_data(PGObject(CW), 'lcl-scroll-fixed') = nil) then Exit;
  if Gtk4ScrollFixedSnapshotDepth > 0 then
  begin
    if AData.FRedrawIdleId = 0 then     { coalesce; removed in DetachEvents }
      AData.FRedrawIdleId := g_idle_add(@Gtk4ScrollFixedRedrawIdleCB, AData);
  end
  else
    CW^.queue_draw;
end;

procedure Gtk4ScrollAdjChangedCB(AAdj: PGtkAdjustment; AData: TGtk4ScrollableWin); cdecl;
var
  Msg: TLMVScroll;
  HBar, VBar: PGtkScrollbar;
  HAdj, VAdj: PGtkAdjustment;
  AValue, AMaxValue: gdouble;
  OldAxis, OldPos, NewPos: Integer;
  LCLBar: TControlScrollBar;
begin
  if (AAdj = nil) or (AData = nil) then Exit;
  if not Gtk4IsLiveWidgetPointer(AData) then Exit;
  if (AData.LCLObject = nil) or AData.InUpdate then Exit;

  HBar := AData.getHorizontalScrollbar;
  VBar := AData.getVerticalScrollbar;
  if HBar <> nil then
    HAdj := gtk4_scrollbar_get_adjustment(PGtkWidget(HBar))
  else
    HAdj := nil;
  if VBar <> nil then
    VAdj := gtk4_scrollbar_get_adjustment(PGtkWidget(VBar))
  else
    VAdj := nil;

  if AAdj = HAdj then
    Msg.Msg := LM_HSCROLL
  else if AAdj = VAdj then
    Msg.Msg := LM_VSCROLL
  else
    Exit;

  AValue := AAdj^.get_value;
  AMaxValue := AAdj^.get_upper - AAdj^.get_page_size;
  if AValue > AMaxValue then
    AValue := AMaxValue;
  if AValue < AAdj^.get_lower then
    AValue := AAdj^.get_lower;

  with Msg do
  begin
    Pos := Round(AValue);
    if Pos < High(SmallPos) then
      SmallPos := Pos
    else
      SmallPos := High(SmallPos);
    ScrollBar := HWND(AData);
    ScrollCode := SB_THUMBTRACK;
  end;

  { TScrollBox, a scrolling form, a frame: the viewport has already scrolled
    and the LCL has to follow, or VertScrollBar.Position stays where it was
    (then "Position := 0" does nothing, and a TLabel in the box is looked up
    at the wrong place for mouse clicks). SB_THUMBTRACK is ignored unless
    Tracking is set (TControlScrollBar.ScrollHandler), so report a finished
    move. The LCL answers with ScrollBy for the difference; that must not
    move the adjustment a second time (NativeScrollAxis, see
    TGtk4WSWinControl.ScrollBy). Controls that scroll themselves (SynEdit,
    grids, the object inspector) keep getting SB_THUMBTRACK. }
  if AData.LCLObject is TScrollingWinControl then
  begin
    Msg.ScrollCode := SB_THUMBPOSITION;
    { GtkViewport places its child at -(int)value (gtkviewport.c:545): a
      drag leaves fractions, and a rounded-up position would put a TLabel
      one pixel away from where it is drawn }
    Msg.Pos := Trunc(AValue);
    if Msg.Pos < High(Msg.SmallPos) then
      Msg.SmallPos := Msg.Pos
    else
      Msg.SmallPos := High(Msg.SmallPos);
    if Msg.Msg = LM_HSCROLL then
      LCLBar := TScrollingWinControl(AData.LCLObject).HorzScrollBar
    else
      LCLBar := TScrollingWinControl(AData.LCLObject).VertScrollBar;
    if LCLBar <> nil then
      OldPos := LCLBar.Position
    else
      OldPos := 0;
    OldAxis := AData.NativeScrollAxis;
    if Msg.Msg = LM_HSCROLL then
      AData.NativeScrollAxis := 1
    else
      AData.NativeScrollAxis := 2;
    try
      DeliverMessage(AData.LCLObject, Msg);
    finally
      if Gtk4IsLiveWidgetPointer(AData) then
        AData.NativeScrollAxis := OldAxis;
    end;
    { The LCL clamps the position to its own range. When that is where it
      already was, SetPosition returns before it looks at the scrollbar, and
      the viewport would stay further than Position: bring it back. Only
      then - when the position did change, SetPosition has compared it with
      the scrollbar itself, and whatever the control scrolled after that is
      its own business. }
    if Gtk4IsLiveWidgetPointer(AData) and (AData.LCLObject <> nil) and (LCLBar <> nil)
    and not (csDesigning in AData.LCLObject.ComponentState) then
    begin
      NewPos := LCLBar.Position;
      if (NewPos = OldPos) and (Trunc(AAdj^.get_value) > NewPos)
      and (NewPos >= Max(0, LCLBar.Range - LCLBar.Page)) then
      begin
        AData.BeginUpdate;
        try
          gtk_adjustment_set_value(AAdj, NewPos);
        finally
          AData.EndUpdate;
        end;
      end;
    end;
    Exit;
  end;

  DeliverMessage(AData.LCLObject, Msg);

  { LCL-managed scrolled containers (see Gtk4ParentScrollOffset): the
    viewport physically shifted all GtkFixed children with this adjustment
    change, but LCL semantics keep TCustomControl children at their client
    coordinates. Re-apply each child's LCL position so the placement
    compensation picks up the new adjustment value. }
  if Gtk4IsLiveWidgetPointer(AData) and (AData is TGtk4CustomControl) and
     not (AData is TGtk4ScrollingWinControl) and
     Assigned(AData.LCLObject) then
    Gtk4RepinScrolledChildren(AData.LCLObject);
end;

procedure TGtk4ScrollableWin.DetachEvents;
var
  sb: PGtkScrollbar;
  AAdj: PGtkAdjustment;
begin
  if FRedrawIdleId <> 0 then
  begin
    g_source_remove(FRedrawIdleId);
    FRedrawIdleId := 0;
  end;
  if FClientIdleId <> 0 then
  begin
    g_source_remove(FClientIdleId);
    FClientIdleId := 0;
  end;
  { Disconnect adjustment value-changed signals (connected to child GObjects,
    not FWidget). These would fire with stale Self during widget destruction. }
  sb := getHorizontalScrollbar;
  if sb <> nil then
  begin
    AAdj := gtk4_scrollbar_get_adjustment(PGtkWidget(sb));
    if AAdj <> nil then
      g_signal_handlers_disconnect_matched(PGObject(AAdj),
        [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
  end;
  sb := getVerticalScrollbar;
  if sb <> nil then
  begin
    AAdj := gtk4_scrollbar_get_adjustment(PGtkWidget(sb));
    if AAdj <> nil then
      g_signal_handlers_disconnect_matched(PGObject(AAdj),
        [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
  end;
  inherited DetachEvents;
end;

procedure TGtk4ScrollableWin.SetScrollBarsSignalHandlers;
var
  sb: PGtkScrollbar;
  AAdj: PGtkAdjustment;
begin
  { GTK4 scrollbars do not provide GtkRange "change-value"; connect to their
    GtkAdjustment "value-changed" signal instead. }
  FBorderStyle := bsNone;
  sb := getHorizontalScrollbar;
  if sb <> nil then
  begin
    AAdj := gtk4_scrollbar_get_adjustment(PGtkWidget(sb));
    if AAdj <> nil then
      g_signal_connect_data(AAdj, 'value-changed',
        TGCallback(@Gtk4ScrollAdjChangedCB), Self, nil, G_CONNECT_DEFAULT);
      { visible-region cairo node: re-snapshot the scroll GtkFixed on any
        adjustment change (see Gtk4ScrollFixedRedrawCB) }
      g_signal_connect_data(AAdj, 'changed',
        TGCallback(@Gtk4ScrollFixedRedrawCB), Self, nil, G_CONNECT_DEFAULT);
      g_signal_connect_data(AAdj, 'changed',
        TGCallback(@Gtk4ScrollClientRectCB), Self, nil, G_CONNECT_DEFAULT);
      g_signal_connect_data(AAdj, 'value-changed',
        TGCallback(@Gtk4ScrollFixedRedrawCB), Self, nil, G_CONNECT_DEFAULT);
  end;
  sb := getVerticalScrollbar;
  if sb <> nil then
  begin
    AAdj := gtk4_scrollbar_get_adjustment(PGtkWidget(sb));
    if AAdj <> nil then
      g_signal_connect_data(AAdj, 'value-changed',
        TGCallback(@Gtk4ScrollAdjChangedCB), Self, nil, G_CONNECT_DEFAULT);
      { visible-region cairo node: re-snapshot the scroll GtkFixed on any
        adjustment change (see Gtk4ScrollFixedRedrawCB) }
      g_signal_connect_data(AAdj, 'changed',
        TGCallback(@Gtk4ScrollFixedRedrawCB), Self, nil, G_CONNECT_DEFAULT);
      g_signal_connect_data(AAdj, 'changed',
        TGCallback(@Gtk4ScrollClientRectCB), Self, nil, G_CONNECT_DEFAULT);
      g_signal_connect_data(AAdj, 'value-changed',
        TGCallback(@Gtk4ScrollFixedRedrawCB), Self, nil, G_CONNECT_DEFAULT);
  end;
end;

function TGtk4ScrollableWin.getClientBounds: TRect;
var
  Allocation: TGtkAllocation;
begin
  { 0-based inner rect (see TGtk4Widget.getClientBounds): Left/Top are the
    content offset, not the viewport's parent-relative position. }
  Result := Rect(0, 0, 0, 0);
  if IsWidgetOK then
  begin
    getContainerWidget^.get_allocation(@Allocation);
    Result := Rect(0, 0, Allocation.width, Allocation.height);
  end;
end;

{ GtkTextBuffer "insert-text" callback for Memo MaxLength and CharCase enforcement }
procedure Gtk4MemoBufferInsertText(buffer: PGtkTextBuffer; location: PGtkTextIter;
  new_text: PgChar; new_text_length: gint; Data: gpointer); cdecl;
var
  AMemo: TGtk4Memo;
  AEdit: TCustomEdit;
  CurrentCharCount, NewCharCount, AllowedChars: gint;
  ATruncEnd: PgChar;
  ATruncLen: gint;
  AConverted: String;
  ATextStr: String;
begin
  if (Data = nil) or not Gtk4IsLiveWidgetPointer(Data) then Exit;
  AMemo := TGtk4Memo(Data);
  if not AMemo.CanSendLCLMessage then
    Exit;
  AEdit := TCustomEdit(AMemo.LCLObject);

  { MaxLength enforcement }
  if AEdit.MaxLength > 0 then
  begin
    CurrentCharCount := buffer^.get_char_count;
    NewCharCount := g_utf8_strlen(new_text, new_text_length);
    if CurrentCharCount + NewCharCount > AEdit.MaxLength then
    begin
      AllowedChars := AEdit.MaxLength - CurrentCharCount;
      if AllowedChars <= 0 then
      begin
        g_signal_stop_emission_by_name(PGObject(buffer), 'insert-text');
        Exit;
      end;
      { Truncate to allowed number of UTF-8 characters }
      ATruncEnd := g_utf8_offset_to_pointer(new_text, AllowedChars);
      ATruncLen := ATruncEnd - new_text;
      g_signal_stop_emission_by_name(PGObject(buffer), 'insert-text');
      buffer^.insert(location, new_text, ATruncLen);
      Exit;
    end;
  end;

  { CharCase enforcement }
  case AEdit.CharCase of
    ecUpperCase:
    begin
      ATextStr := Copy(new_text, 1, new_text_length);
      AConverted := UpperCase(ATextStr);
      if AConverted <> ATextStr then
      begin
        g_signal_stop_emission_by_name(PGObject(buffer), 'insert-text');
        buffer^.insert(location, PgChar(AConverted), Length(AConverted));
      end;
    end;
    ecLowerCase:
    begin
      ATextStr := Copy(new_text, 1, new_text_length);
      AConverted := LowerCase(ATextStr);
      if AConverted <> ATextStr then
      begin
        g_signal_stop_emission_by_name(PGObject(buffer), 'insert-text');
        buffer^.insert(location, PgChar(AConverted), Length(AConverted));
      end;
    end;
  end;
end;

function Gtk4FixedBarsClientRect(AWin: TGtk4ScrollableWin; AWidth, AHeight: Integer; out R: TRect): Boolean;
var
  AScrollWin: PGtkScrolledWindow;
  AOuter, AInner: PGtkWidget;
  HPol, VPol: TGtkPolicyType;

  function Room(ABar: PGtkWidget; APolicy: TGtkPolicyType; AOrientation: TGtkOrientation): gint;
  begin
    Result := 0;
    if APolicy = GTK_POLICY_ALWAYS then
      gtk4_widget_measure(ABar, AOrientation, -1, @Result, nil, nil, nil)
    else if (APolicy = GTK_POLICY_AUTOMATIC) and AOuter^.get_realized and AInner^.get_realized then
    begin
      if AOrientation = GTK_ORIENTATION_HORIZONTAL then
        Result := gtk_widget_get_allocated_width(AOuter) - gtk_widget_get_allocated_width(AInner)
      else
        Result := gtk_widget_get_allocated_height(AOuter) - gtk_widget_get_allocated_height(AInner);
      if Result < 0 then Result := 0;
    end;
  end;

begin
  Result := False;
  R := Rect(0, 0, 0, 0);
  AScrollWin := AWin.GetScrolledWindow;
  if not Gtk4IsScrolledWindow(AScrollWin) then Exit;
  AOuter := PGtkWidget(AScrollWin);
  AInner := AWin.GetContainerWidget;
  if (AInner = nil) or not Gtk4IsWidget(AInner) then Exit;
  AScrollWin^.get_policy(@HPol, @VPol);
  if (HPol = GTK_POLICY_AUTOMATIC) and (VPol = GTK_POLICY_AUTOMATIC) then Exit;
  R.Right := Max(0, AWidth - Room(PGtkWidget(AScrollWin^.get_vscrollbar), VPol, GTK_ORIENTATION_HORIZONTAL));
  R.Bottom := Max(0, AHeight - Room(PGtkWidget(AScrollWin^.get_hscrollbar), HPol, GTK_ORIENTATION_VERTICAL));
  Result := True;
end;

{ TGtk4Memo }

{ As qt5 (TQtAbstractScrollArea.setScrollStyle): a style that names one bar
  leaves the other one as it is, and that is AUTOMATIC from the start.
  An overlay bar fades out and takes no room, with ALWAYS too, and it grows for
  200 ms when it becomes a real one (its room cannot be known before). So never
  an overlay bar, as in the lists and scroll boxes. }
procedure Gtk4SetMemoScrollStyle(AScrollWin: PGtkScrolledWindow; const AStyle: TScrollStyle);
var
  HPol, VPol: TGtkPolicyType;
  AScrollStyle: TGtkScrollStyle;
begin
  if not Gtk4IsScrolledWindow(AScrollWin) then Exit;
  AScrollWin^.get_policy(@HPol, @VPol);
  AScrollStyle := Gtk4TranslateScrollStyle(AStyle);
  if not (AStyle in [ssVertical, ssAutoVertical]) then
    HPol := AScrollStyle.Horizontal;
  if not (AStyle in [ssHorizontal, ssAutoHorizontal]) then
    VPol := AScrollStyle.Vertical;
  AScrollWin^.set_overlay_scrolling(False);
  AScrollWin^.set_policy(HPol, VPol);
end;

{ An automatic bar came or went, or may have: the client rectangle the LCL
  keeps is asked for again next time. No OnResize, see Gtk4ScrollStyleChanged;
  no code of the program runs here (GTK is allocating). }
procedure Gtk4MemoAdjChangedCB({%H-}AAdj: PGtkAdjustment; AData: gpointer); cdecl;
begin
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  if not TGtk4Memo(AData).CanSendLCLMessage then Exit;
  try
    TGtk4Memo(AData).LCLObject.InvalidateClientRectCache(False);
  except
    { the loop guard of the LCL (TControl.InvalidatePreferredSize) raises; an
      exception must not pass through the frames of GTK }
    on ELayoutException do ;
  end;
end;

function TGtk4Memo.CreateWidget(const Params: TCreateParams): PGtkWidget;
var
  AMemo: TCustomMemo;
  ABuffer: PGtkTextBuffer;
begin
  FScrollX := 0;
  FScrollY := 0;
  FWantReturns := True;

  FKeysToEat := [];
  AMemo := TCustomMemo(LCLObject);

  FWidgetType := FWidgetType + [wtMemo, wtScrollingWin];
  Result := PGtkScrolledWindow(PGtkScrolledWindow(gtk4_scrolled_window_new));

  FCentralWidget := PGtkTextView(TGtkTextView.new);

  { GTK4: set_has_window removed }

  { a word longer than the line is broken (qt5), GTK_WRAP_WORD let it run out
    to the right and asked for a horizontal bar }
  if AMemo.WordWrap then
    PGtkTextView(FCentralWidget)^.set_wrap_mode(GTK_WRAP_WORD_CHAR)
  else
    PGtkTextView(FCentralWidget)^.set_wrap_mode(GTK_WRAP_NONE);

  ABuffer := PGtkTextBuffer^.new(PGtkTextTagTable^.new);
  ABuffer^.set_text(PgChar(AMemo.Text), -1);
  PGtkTextView(FCentralWidget)^.set_buffer(ABuffer);

  { GTK4: gtk_container_add removed. Use gtk4_scrolled_window_set_child. }
  gtk4_scrolled_window_set_child(PGtkScrolledWindow(Result), FCentralWidget);

  Gtk4SetMemoScrollStyle(PGtkScrolledWindow(Result), AMemo.ScrollBars);
  { disconnected in TGtk4ScrollableWin.DetachEvents }
  g_signal_connect_data(PGtkScrolledWindow(Result)^.get_hadjustment, 'changed',
    TGCallback(@Gtk4MemoAdjChangedCB), Self, nil, G_CONNECT_DEFAULT);
  g_signal_connect_data(PGtkScrolledWindow(Result)^.get_vadjustment, 'changed',
    TGCallback(@Gtk4MemoAdjChangedCB), Self, nil, G_CONNECT_DEFAULT);

  { GTK4: set_shadow_type removed from GtkScrolledWindow }
  PGtkScrolledWindow(Result)^.get_vscrollbar^.set_can_focus(False);
  PGtkScrolledWindow(Result)^.get_hscrollbar^.set_can_focus(False);

  FCentralWidget^.set_can_focus(True);
  gtk4_widget_set_focusable(FCentralWidget, True);
  { GTK4 focus model: leave can_focus=True (default) on ScrolledWindow so
    descendants can be focused.  See TGtk4CustomControl.CreateWidget comment. }
end;

procedure TGtk4Memo.DetachEvents;
var
  ABuffer: PGtkTextBuffer;
begin
  if FReplaceIdle <> 0 then
  begin
    g_source_remove(FReplaceIdle);
    FReplaceIdle := 0;
  end;
  { Disconnect 'insert-text' signal from PGtkTextBuffer (not FWidget).
    Without this, the callback fires with stale Self during widget destruction. }
  if (FCentralWidget <> nil) and Gtk4IsWidget(FCentralWidget) then
  begin
    ABuffer := PGtkTextView(FCentralWidget)^.get_buffer;
    if ABuffer <> nil then
      g_signal_handlers_disconnect_matched(PGObject(ABuffer),
        [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
  end;
  inherited DetachEvents;
end;

{ ---- Memo IM commit-order repair (deferral only) ----------------------------
  Unlike GtkText (whose TARGET-phase handling consumes printable presses before
  the bubble-phase LCL key controller — which is why the ENTRY derives its key
  events from the delegate's insert-text), GtkTextView lets key presses reach
  the LCL bubble controller FIRST: empirically the GtkEventKey character block
  already delivers OnKeyPress/UTF8KeyPress (form KeyPreview included) for every
  typed memo character, including Enter (#13), and OnKeyPress consumption
  already blocks the native insertion. So the memo needs NO event delivery
  here; adding one double-fires every accepted character. What the memo does
  share with the entry is the fcitx5-gtk4 commit-ordering defect ("한글이 " ->
  "한글 이" — reproduced in a pure-C GtkTextView), so only the commit-order
  DEFERRAL is hooked on the buffer: a record-only capture key controller
  remembers the pending key's character, and an insertion equal to it while a
  preedit is active is deferred until the commit lands (same discriminator and
  flush triggers as the entry; flushed inserts pass through silently — their
  key event was already delivered by the bubble path at press time). }

function Gtk4MemoKeyRecPressCB({%H-}controller: PGtkEventController;
  keyval: guint; {%H-}keycode: guint; state: TGdkModifierType;
  user_data: gpointer): gboolean; cdecl;
var
  AMemo: TGtk4Memo;
  UChar: guint32;
begin
  Result := False; { record only — never consume, never disturb the IM }
  if not Gtk4IsLiveWidgetPointer(user_data) then exit;
  AMemo := TGtk4Memo(user_data);
  AMemo.FKeyPending := state * [GDK_CONTROL_MASK, GDK_MOD1_MASK] = [];
  AMemo.FPendingKeyText := '';
  AMemo.FBubbleReplacePending := False;  { new press invalidates any recording }
  if AMemo.FKeyPending then
  begin
    UChar := gdk_keyval_to_unicode(keyval);
    if (UChar >= 32) and (UChar <> 127) and (UChar < $110000) then
      AMemo.FPendingKeyText := UnicodeToUTF8(UChar);
  end;
  { the keys GtkTextView commits text for (gtk_text_view_commit_text) }
  AMemo.FKeyReplaces := AMemo.FKeyPending and ((AMemo.FPendingKeyText <> '')
    or (keyval = GDK_KEY_Return) or (keyval = GDK_KEY_KP_Enter)
    or (keyval = GDK_KEY_ISO_Enter)
    or (((keyval = GDK_KEY_Tab) or (keyval = GDK_KEY_KP_Tab))
        and not (GDK_SHIFT_MASK in state)));
end;

procedure Gtk4MemoKeyRecReleaseCB({%H-}controller: PGtkEventController;
  {%H-}keyval: guint; {%H-}keycode: guint; {%H-}state: TGdkModifierType;
  user_data: gpointer); cdecl;
begin
  if not Gtk4IsLiveWidgetPointer(user_data) then exit;
  TGtk4Memo(user_data).FKeyPending := False;
  TGtk4Memo(user_data).FKeyReplaces := False;
  TGtk4Memo(user_data).FPendingKeyText := '';
end;

procedure Gtk4MemoFlushDeferred(AMemo: TGtk4Memo; buffer: PGtkTextBuffer;
  location: PGtkTextIter);
var
  S: string;
begin
  S := AMemo.FDeferredText;
  if S = '' then exit;
  AMemo.FDeferredText := '';
  AMemo.FFlushingDeferred := True;
  try
    if location <> nil then
      { inside the commit's insert-text AFTER handler: location has been
        revalidated to the end of the inserted text, so the deferred raw key
        lands right after the commit }
      buffer^.insert(location, PgChar(S), Length(S))
    else
    begin
      { fallback (preedit cleared / focus leave): insert at the caret }
      buffer^.begin_user_action;
      try
        buffer^.insert_at_cursor(PgChar(S), Length(S));
      finally
        buffer^.end_user_action;
      end;
    end;
  finally
    AMemo.FFlushingDeferred := False;
  end;
end;

procedure Gtk4MemoPreeditCB({%H-}w: PGtkWidget; preedit: Pgchar;
  user_data: gpointer); cdecl;
var
  AMemo: TGtk4Memo;
  ABuffer: PGtkTextBuffer;
begin
  if not Gtk4IsLiveWidgetPointer(user_data) then exit;
  AMemo := TGtk4Memo(user_data);
  if preedit = nil then
    AMemo.FPreeditText := ''
  else
    AMemo.FPreeditText := string(preedit);
  if (AMemo.FPreeditText = '') and (AMemo.FDeferredText <> '') then
  begin
    ABuffer := PGtkTextView(AMemo.FCentralWidget)^.get_buffer;
    if ABuffer <> nil then
      Gtk4MemoFlushDeferred(AMemo, ABuffer, nil);
  end;
end;

procedure Gtk4MemoInsertDeferCB(buffer: PGtkTextBuffer;
  location: PGtkTextIter; new_text: PgChar; new_text_length: gint;
  Data: gpointer); cdecl;
var
  AMemo: TGtk4Memo;
  InStr: string;
begin
  if not Gtk4IsLiveWidgetPointer(Data) then exit;
  AMemo := TGtk4Memo(Data);
  if AMemo.FSuppressInsertFeedback then exit;
  if AMemo.FFlushingDeferred then exit;  { flushed text passes untouched }
  if (new_text = nil) or (new_text_length <= 0) then exit;
  if not AMemo.FKeyPending then exit;    { not key input (paste etc.) }

  SetString(InStr, new_text, new_text_length);

  { an OnKeyPress handler replaced the character during the bubble delivery
    (recorded in GtkEventKey) — the view is inserting the ORIGINAL key, swap
    in the replacement }
  if AMemo.FBubbleReplacePending then
  begin
    AMemo.FBubbleReplacePending := False;
    if (InStr = AMemo.FBubbleReplaceFrom) and (AMemo.FBubbleReplaceTo <> '') then
    begin
      g_signal_stop_emission_by_name(PGObject(buffer), 'insert-text');
      AMemo.FSuppressInsertFeedback := True;
      try
        { the MaxLength/CharCase handler still runs for this re-insert }
        buffer^.insert(location, PgChar(AMemo.FBubbleReplaceTo),
          Length(AMemo.FBubbleReplaceTo));
      finally
        AMemo.FSuppressInsertFeedback := False;
      end;
      exit;
    end;
  end;

  if AMemo.FPreeditText = '' then exit;

  { a raw-key bypass insertion racing ahead of the pending IM commit -- defer
    it (same discriminator as the entry: only the pending physical key's own
    character, never a commit) }
  if (InStr = AMemo.FPendingKeyText) and (InStr <> AMemo.FPreeditText) then
  begin
    AMemo.FDeferredText := AMemo.FDeferredText + InStr;
    g_signal_stop_emission_by_name(PGObject(buffer), 'insert-text');
  end;
end;

procedure Gtk4MemoInsertAfterCB(buffer: PGtkTextBuffer;
  location: PGtkTextIter; {%H-}new_text: PgChar; {%H-}new_text_length: gint;
  Data: gpointer); cdecl;
begin
  { AFTER handler: never runs for stopped emissions; an accepted insert during
    composition is the IM commit — flush the deferred raw key right after it }
  if not Gtk4IsLiveWidgetPointer(Data) then exit;
  if TGtk4Memo(Data).FSuppressInsertFeedback then exit;
  if TGtk4Memo(Data).FFlushingDeferred then exit;
  if TGtk4Memo(Data).FDeferredText = '' then exit;
  Gtk4MemoFlushDeferred(TGtk4Memo(Data), buffer, location);
end;

procedure Gtk4MemoFocusLeaveCB({%H-}controller: PGtkEventController;
  user_data: gpointer); cdecl;
var
  ABuffer: PGtkTextBuffer;
begin
  if not Gtk4IsLiveWidgetPointer(user_data) then exit;
  if TGtk4Memo(user_data).FDeferredText = '' then exit;
  ABuffer := PGtkTextView(TGtk4Memo(user_data).FCentralWidget)^.get_buffer;
  if ABuffer <> nil then
    Gtk4MemoFlushDeferred(TGtk4Memo(user_data), ABuffer, nil);
end;

{ 'changed' of the memo's GtkTextBuffer -> CM_TEXTCHANGED (TCustomEdit.TextChanged:
  Modified, OnChange), as the entry does from its own 'changed'. Nothing told
  the LCL of a change of the memo's text before (measured: OnChange never came,
  neither for typing nor for Lines.Add or Text := ). }
procedure Gtk4MemoBufferChanged({%H-}ABuffer: PGtkTextBuffer; AData: gpointer); cdecl;
var
  Msg: TLMessage;
  AMemo: TGtk4Memo;
begin
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  AMemo := TGtk4Memo(AData);
  if not AMemo.CanSendLCLMessage then Exit;
  if csDesigning in AMemo.LCLObject.ComponentState then Exit;
  { a write by code made of several buffer operations reports once, at its end }
  if AMemo.FChangeLock > 0 then
  begin
    AMemo.FChangePending := True;
    Exit;
  end;
  AMemo.FChangePending := False;   { reported now, with this one }
  FillChar(Msg{%H-}, SizeOf(Msg), 0);
  Msg.Msg := CM_TEXTCHANGED;
  AMemo.DeliverMessage(Msg);
end;

procedure TGtk4Memo.LockChange;
begin
  Inc(FChangeLock);
end;

procedure TGtk4Memo.UnlockChange;
var
  Msg: TLMessage;
begin
  if FChangeLock > 0 then
    Dec(FChangeLock);
  if (FChangeLock = 0) and FChangePending then
  begin
    FChangePending := False;
    if not CanSendLCLMessage then Exit;
    if csDesigning in LCLObject.ComponentState then Exit;
    FillChar(Msg{%H-}, SizeOf(Msg), 0);
    Msg.Msg := CM_TEXTCHANGED;
    DeliverMessage(Msg);
  end;
end;

procedure Gtk4MemoBufferLockCB({%H-}ABuffer: PGtkTextBuffer; AData: gpointer); cdecl;
begin
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  TGtk4Memo(AData).LockChange;
end;

procedure Gtk4MemoBufferUnlockCB({%H-}ABuffer: PGtkTextBuffer; AData: gpointer); cdecl;
begin
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  TGtk4Memo(AData).UnlockChange;
end;

function Gtk4MemoReplaceIdleCB(AData: gpointer): gboolean; cdecl;
begin
  Result := False;                       { once }
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  TGtk4Memo(AData).FReplaceIdle := 0;
  TGtk4Memo(AData).FReplaceHold := False;
  { a change that was held back and that no insertion has reported }
  TGtk4Memo(AData).LockChange;
  TGtk4Memo(AData).UnlockChange;
end;

{ "begin-user-action" / "end-user-action" of the buffer. A character typed
  over a selection of more than one character is two user actions - GtkTextView
  ends the first after the delete and begins another for the insert, to have
  two steps to undo (gtk_text_view_commit_text) - and was two OnChange, the
  first with the selection gone (measured; qt5 one). The delete of such a
  replace (Gtk4MemoBufferDeleteCB) is not reported at the end of its user
  action: the insert that follows reports. }
procedure Gtk4MemoBufferActionBeginCB({%H-}ABuffer: PGtkTextBuffer; AData: gpointer); cdecl;
begin
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  Inc(TGtk4Memo(AData).FUserActions);
  TGtk4Memo(AData).LockChange;
end;

procedure Gtk4MemoBufferActionEndCB({%H-}ABuffer: PGtkTextBuffer; AData: gpointer); cdecl;
var
  AMemo: TGtk4Memo;
begin
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  AMemo := TGtk4Memo(AData);
  if AMemo.FUserActions > 0 then
    Dec(AMemo.FUserActions);
  if AMemo.FReplaceHold and (AMemo.FUserActions = 0) and (AMemo.FChangeLock = 1)
  and AMemo.FChangePending then
  begin
    AMemo.FReplaceHold := False;
    AMemo.FChangeLock := 0;              { FChangePending stays: owed }
    { should no insertion follow }
    if AMemo.FReplaceIdle = 0 then
      AMemo.FReplaceIdle := g_idle_add_full(G_PRIORITY_HIGH,
        @Gtk4MemoReplaceIdleCB, AMemo, nil);
    Exit;
  end;
  AMemo.FReplaceHold := False;
  AMemo.UnlockChange;
end;

{ "delete-range" of the buffer, before the delete: the selection, more than
  one character, deleted inside a user action while a key with a character
  is being handled - the first half of typing over a selection }
procedure Gtk4MemoBufferDeleteCB(ABuffer: PGtkTextBuffer; AStart, AEnd: PGtkTextIter;
  AData: gpointer); cdecl;
var
  AMemo: TGtk4Memo;
  S, E: TGtkTextIter;
  A, B: gint;
begin
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  AMemo := TGtk4Memo(AData);
  AMemo.FReplaceHold := False;
  if (AMemo.FUserActions <> 1) or (AMemo.FChangeLock <> 1) then Exit;
  if not AMemo.FKeyPending or not AMemo.FKeyReplaces then Exit;
  if (AStart = nil) or (AEnd = nil) then Exit;
  if not ABuffer^.get_selection_bounds(@S, @E) then Exit;
  A := gtk_text_iter_get_offset(AStart);
  B := gtk_text_iter_get_offset(AEnd);
  if (B - A <= 1) or (gtk_text_iter_get_offset(@S) <> A)
  or (gtk_text_iter_get_offset(@E) <> B) then Exit;
  AMemo.FReplaceHold := True;
end;

procedure TGtk4Memo.InitializeWidget;
var
  ABuffer: PGtkTextBuffer;
  AKeyRec, AFocusRec: PGtkEventController;
begin
  inherited InitializeWidget;
  ABuffer := PGtkTextView(FCentralWidget)^.get_buffer;
  if ABuffer <> nil then
  begin
    g_signal_connect_data(ABuffer, 'insert-text',
      TGCallback(@Gtk4MemoBufferInsertText), Self, nil, G_CONNECT_DEFAULT);
    { IM commit-order deferral (key events for typed memo text come from the
      bubble-phase key path, not from here — see the comment block above) }
    g_signal_connect_data(ABuffer, 'insert-text',
      TGCallback(@Gtk4MemoInsertDeferCB), Self, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(ABuffer, 'insert-text',
      TGCallback(@Gtk4MemoInsertAfterCB), Self, nil, [G_CONNECT_AFTER]);
    { OnChange: the buffer is the one place every change of the text passes -
      typed, deleted, pasted, undone, written by code }
    g_signal_connect_data(ABuffer, 'changed',
      TGCallback(@Gtk4MemoBufferChanged), Self, nil, G_CONNECT_DEFAULT);
    { one OnChange for one act of the user: typing over a selection and a
      paste over one are a delete and an insert inside one user action, an
      undo or redo replays several (measured: two OnChange each; qt5 one) }
    g_signal_connect_data(ABuffer, 'begin-user-action',
      TGCallback(@Gtk4MemoBufferActionBeginCB), Self, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(ABuffer, 'end-user-action',
      TGCallback(@Gtk4MemoBufferActionEndCB), Self, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(ABuffer, 'delete-range',
      TGCallback(@Gtk4MemoBufferDeleteCB), Self, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(ABuffer, 'undo',
      TGCallback(@Gtk4MemoBufferLockCB), Self, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(ABuffer, 'undo',
      TGCallback(@Gtk4MemoBufferUnlockCB), Self, nil, [G_CONNECT_AFTER]);
    g_signal_connect_data(ABuffer, 'redo',
      TGCallback(@Gtk4MemoBufferLockCB), Self, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(ABuffer, 'redo',
      TGCallback(@Gtk4MemoBufferUnlockCB), Self, nil, [G_CONNECT_AFTER]);
  end;
  g_signal_connect_data(PGObject(FCentralWidget), 'preedit-changed',
    TGCallback(@Gtk4MemoPreeditCB), Self, nil, G_CONNECT_DEFAULT);
  { clipboard notifications (LM_CUT/LM_COPY/LM_PASTE) from the GtkTextView }
  g_signal_connect_data(PGObject(FCentralWidget), 'cut-clipboard',
    TGCallback(@Gtk4EditableCutCB), Self, nil, G_CONNECT_DEFAULT);
  g_signal_connect_data(PGObject(FCentralWidget), 'copy-clipboard',
    TGCallback(@Gtk4EditableCopyCB), Self, nil, G_CONNECT_DEFAULT);
  g_signal_connect_data(PGObject(FCentralWidget), 'paste-clipboard',
    TGCallback(@Gtk4EditablePasteCB), Self, nil, G_CONNECT_DEFAULT);
  AKeyRec := gtk4_event_controller_key_new;
  gtk_event_controller_set_propagation_phase(AKeyRec, GTK_PHASE_CAPTURE);
  g_signal_connect_data(AKeyRec, 'key-pressed',
    TGCallback(@Gtk4MemoKeyRecPressCB), Self, nil, G_CONNECT_DEFAULT);
  g_signal_connect_data(AKeyRec, 'key-released',
    TGCallback(@Gtk4MemoKeyRecReleaseCB), Self, nil, G_CONNECT_DEFAULT);
  gtk4_widget_add_controller(FCentralWidget, AKeyRec);
  AFocusRec := gtk4_event_controller_focus_new;
  g_signal_connect_data(AFocusRec, 'leave',
    TGCallback(@Gtk4MemoFocusLeaveCB), Self, nil, G_CONNECT_DEFAULT);
  gtk4_widget_add_controller(FCentralWidget, AFocusRec);
end;

function TGtk4Memo.EatArrowKeys(const AKey: Word): Boolean;
begin
  Result := False;
end;

procedure TGtk4Memo.preferredSize(var PreferredWidth, PreferredHeight: integer;
  WithThemeSpace: Boolean);
begin
  { As qt5 (sizeHint of a scroll area) - not the size of the text, which is
    what GTK measures: a memo anchored in a scroll box or with AutoSize became
    as high as its text when the LCL asked again. }
  PreferredWidth := 256;
  PreferredHeight := 192;
end;

function TGtk4Memo.getClientRect: TRect;
begin
  if not (IsWidgetOK and FWidget^.get_realized
    and Gtk4FixedBarsClientRect(Self, gtk_widget_get_allocated_width(FWidget),
      gtk_widget_get_allocated_height(FWidget), Result)) then
    Result := inherited getClientRect;
end;

function TGtk4Memo.getHorizontalScrollbar: PGtkScrollbar;
begin
  Result := nil;
  if not IsWidgetOk then
    exit;
  Result := PGtkScrollBar(PGtkScrolledWindow(Widget)^.get_hscrollbar);
end;

function TGtk4Memo.getVerticalScrollbar: PGtkScrollbar;
begin
  Result := nil;
  if not IsWidgetOk then
    exit;
  Result := PGtkScrollBar(PGtkScrolledWindow(Widget)^.get_vscrollbar);
end;

function TGtk4Memo.GetScrolledWindow: PGtkScrolledWindow;
begin
  if IsWidgetOK then
    Result := PGtkScrolledWindow(Widget)
  else
    Result := nil;
end;

function TGtk4Memo.GetAlignment: TAlignment;
var
  AJustification: TGtkJustification;
begin
  Result := taLeftJustify;
  if IsWidgetOk then
  begin
    AJustification := PGtkTextView(GetContainerWidget)^.get_justification;
    if AJustification = GTK_JUSTIFY_RIGHT then
      Result := taRightJustify
    else
    if AJustification = GTK_JUSTIFY_CENTER then
      Result := taCenter;
  end;
end;

function TGtk4Memo.GetReadOnly: Boolean;
begin
  Result := True;
  if IsWidgetOk then
    Result := not PGtkTextView(GetContainerWidget)^.get_editable;
end;

function TGtk4Memo.GetWantTabs: Boolean;
begin
  Result := False;
  if IsWidgetOK then
    Result := PGtkTextView(GetContainerWidget)^.get_accepts_tab;
end;

function TGtk4Memo.GetWordWrap: Boolean;
begin
  Result := True;
  if IsWidgetOk then
    Result := PGtkTextView(GetContainerWidget)^.get_wrap_mode = GTK_WRAP_WORD_CHAR;
end;

procedure TGtk4Memo.SetAlignment(AValue: TAlignment);
begin
  if IsWidgetOk then
    PGtkTextView(GetContainerWidget)^.set_justification(AGtkJustification[AValue]);
end;

procedure TGtk4Memo.SetReadOnly(AValue: Boolean);
begin
  if IsWidgetOk then
    PGtkTextView(GetContainerWidget)^.set_editable(not AValue);
end;

procedure TGtk4Memo.SetWantTabs(AValue: Boolean);
begin
  if IsWidgetOK then
    PGtkTextView(GetContainerWidget)^.set_accepts_tab(AValue);
end;

procedure TGtk4Memo.SetWordWrap(AValue: Boolean);
begin
  if IsWidgetOk then
  begin
    if AValue then
      PGtkTextView(GetContainerWidget)^.set_wrap_mode(GTK_WRAP_WORD_CHAR)
    else
      PGtkTextView(GetContainerWidget)^.set_wrap_mode(GTK_WRAP_NONE);
  end;
end;

function TGtk4Memo.getText: String;
var
  ABuffer: PGtkTextBuffer;
  AIter: TGtkTextIter;
  ALastIter: TGtkTextIter;
begin
  Result := '';
  if IsWidgetOk then
  begin
    ABuffer := PGtkTextView(FCentralWidget)^.get_buffer;
    ABuffer^.get_start_iter(@AIter);
    ABuffer^.get_end_iter(@ALastIter);
    Result := ABuffer^.get_text(@AIter, @ALastIter, False);
  end;
end;

procedure TGtk4Memo.setText(const AValue: String);
var
  ABuffer: PGtkTextBuffer;
  AIter: TGtkTextIter;
begin
  if IsWidgetOk then
  begin
    ABuffer := PGtkTextView(FCentralWidget)^.get_buffer;
    LockChange;  { set_text deletes, then inserts: one OnChange }
    try
      { programmatic text must not fire OnKeyPress via the buffer insert hook }
      FSuppressInsertFeedback := True;
      try
        ABuffer^.set_text(PgChar(AValue), -1);
      finally
        FSuppressInsertFeedback := False;
      end;
      { the iterator was passed as nil here, which GTK refuses
        (gtk_text_buffer_get_start_iter: iter != NULL) }
      ABuffer^.get_start_iter(@AIter);
      ABuffer^.place_cursor(@AIter);
    finally
      { the last statement: OnChange may free the memo }
      UnlockChange;
    end;
  end;
end;

{ TGtk4ListBox }

procedure Gtk4ListBoxSelectionChanged({%H-}ASelection: PGtkTreeSelection; AData: GPointer); cdecl;
var
  Msg: TLMessage;
begin
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  FillChar(Msg{%H-}, SizeOf(Msg), #0);
  Msg.Msg := LM_SELCHANGE;
  if not TGtk4Widget(AData).InUpdate then
    TGtk4Widget(AData).DeliverMessage(Msg, False);
end;

{ GtkListView factory callbacks for ListBox }

procedure Gtk4LB_FactorySetup({%H-}factory: PGtkSignalListItemFactory;
  listitem: PGtkListItem; {%H-}user_data: gpointer); cdecl;
var
  ALabel: PGtkWidget;
begin
  ALabel := gtk_label_new(nil);
  gtk_label_set_xalign(PGtkLabel(ALabel), 0.0);
  gtk_widget_set_halign(ALabel, GTK_ALIGN_FILL);
  gtk4_list_item_set_child(listitem, ALabel);
end;

procedure Gtk4LB_FactoryBind({%H-}factory: PGtkSignalListItemFactory;
  listitem: PGtkListItem; {%H-}user_data: gpointer); cdecl;
var
  ALabel: PGtkWidget;
  AItem: PGtkStringObject;
  AText: PChar;
begin
  ALabel := gtk4_list_item_get_child(listitem);
  AItem := PGtkStringObject(gtk4_list_item_get_item(listitem));
  if AItem <> nil then
  begin
    AText := gtk4_string_object_get_string(AItem);
    gtk_label_set_text(PGtkLabel(ALabel), AText);
  end;
  { for TGtk4ListBox.FocusedRowIndex; cleared in Gtk4LB_FactoryUnbind }
  g_object_set_data(PGObject(ALabel), 'lcl-listitem', listitem);
end;

procedure Gtk4LB_FactoryUnbind({%H-}factory: PGtkSignalListItemFactory;
  listitem: PGtkListItem; {%H-}user_data: gpointer); cdecl;
var
  ALabel: PGtkWidget;
begin
  ALabel := gtk4_list_item_get_child(listitem);
  if ALabel <> nil then
    g_object_set_data(PGObject(ALabel), 'lcl-listitem', nil);
end;

{ ---- owner-drawn list rows ----
  TGtk4ListBox / TGtk4CheckListBox with lbOwnerDrawFixed or lbOwnerDrawVariable,
  and the list of an editable owner-drawn combo (TGtk4ComboBox). The row's
  child (check list: the widget after the check button) is a GtkDrawingArea;
  the LCL measures it in LM_MEASUREITEM when the row is bound and paints it in
  LM_DRAWLISTITEM. The area carries its GtkListItem from bind to unbind, so the
  index and the selection are read when it is painted, not when it was bound. }

const
  Gtk4ODAreaTag = 'lcl-od-area';      { marks the drawing area of a row }
  Gtk4ODInBoxTag = 'lcl-od-inbox';    { the area sits in a box (check list) }
  Gtk4ODHookedTag = 'lcl-od-hooked';  { the row already reports its state }

function Gtk4OD_AreaOfRow(ARow: PGtkWidget): PGtkWidget;
begin
  Result := gtk4_widget_get_first_child(ARow);
  if Result = nil then Exit;
  if g_object_get_data(PGObject(Result), Gtk4ODAreaTag) <> nil then Exit;
  Result := gtk4_widget_get_last_child(Result);
  if (Result <> nil)
  and (g_object_get_data(PGObject(Result), Gtk4ODAreaTag) = nil) then
    Result := nil;
end;

function Gtk4OD_RowOfArea(AArea: PGtkWidget): PGtkWidget;
begin
  Result := gtk_widget_get_parent(AArea);
  if (Result <> nil)
  and (g_object_get_data(PGObject(AArea), Gtk4ODInBoxTag) <> nil) then
    Result := gtk_widget_get_parent(Result);
end;

{ GTK keeps a widget's rendered content until that widget is invalidated: a
  row that becomes selected, focused or hovered repaints itself but not its
  child. The row has no LCL data; the area is looked up when it happens. }
procedure Gtk4OD_RowStateChanged(ARow: PGtkWidget; {%H-}AFlags: guint;
  {%H-}AData: gpointer); cdecl;
var
  Area: PGtkWidget;
begin
  Area := Gtk4OD_AreaOfRow(ARow);
  if Area <> nil then
    gtk_widget_queue_draw(Area);
end;

const
  Gtk4ODMeasureTag = 'lcl-od-measure';  { the area waits for Gtk4OD_MeasureIdle }
  Gtk4ODIdleTag = 'lcl-od-idle';        { on the list: the idle is scheduled }
  Gtk4ODOwnerTag = 'lcl-od-owner';      { on the list: the wrapper to ask }

procedure Gtk4OD_DrawFunc(drawing_area: PGtkDrawingArea;
  cr: Pcairo_t; width: gint; height: gint; user_data: gpointer); cdecl;
var
  AWidget: TGtk4Widget;
  LI: Pointer;
  Pos: guint;
  Count: Integer;
  Row, ListW: PGtkWidget;
  Flags: TGtkStateFlags;
  State: TOwnerDrawState;
  Msg: TLMDrawListItem;
  DS: TDrawListItemStruct;
  OX, OY: Integer;
  DX, DY: Double;
begin
  if (user_data = nil) or not Gtk4IsLiveWidgetPointer(user_data) then Exit;
  AWidget := TGtk4Widget(user_data);
  if not AWidget.IsWidgetOK or (AWidget.LCLObject = nil) then Exit;
  LI := g_object_get_data(PGObject(drawing_area), 'lcl-listitem');
  if LI = nil then Exit;
  Pos := gtk4_list_item_get_position(PGtkListItem(LI));
  if Pos = GTK_INVALID_LIST_POSITION then Exit;
  if AWidget.LCLObject is TCustomListBox then
    Count := TCustomListBox(AWidget.LCLObject).Items.Count
  else if AWidget.LCLObject is TCustomComboBox then
    Count := TCustomComboBox(AWidget.LCLObject).Items.Count
  else
    Exit;
  if Integer(Pos) >= Count then Exit;
  { an area that outlived its control must not reach a wrapper that happens
    to live at the same address now }
  if not gtk_widget_is_ancestor(PGtkWidget(drawing_area), AWidget.Widget) then
    Exit;
  { not measured yet (see Gtk4OD_BindArea): the idle queues the drawing }
  if g_object_get_data(PGObject(drawing_area), Gtk4ODMeasureTag) <> nil then
    Exit;

  Row := Gtk4OD_RowOfArea(PGtkWidget(drawing_area));
  { GTK paints the row (and its selection) under the area, as gtk2 does }
  State := [odBackgroundPainted];
  if gtk4_list_item_get_selected(PGtkListItem(LI)) then
    Include(State, odSelected);
  if not gtk_widget_is_sensitive(PGtkWidget(drawing_area)) then
    Include(State, odDisabled)
  else if Row <> nil then
  begin
    Flags := gtk_widget_get_state_flags(Row);
    { bit 14 = GTK_STATE_FLAG_FOCUS_WITHIN: the row or, in a check list, its
      check button has the keyboard focus (a row with a focusable child never
      takes the focus itself, gtklistitemwidget.c gtk_list_item_widget_focus) }
    if (GTK_STATE_FLAG_FOCUSED in Flags)
    or (TGtkStateFlagsIdx(14) in Flags) then Include(State, odFocused);
    if GTK_STATE_FLAG_PRELIGHT in Flags then Include(State, odHotLight);
  end;
  if AWidget is TGtk4CheckListBox then
  begin
    if TGtk4CheckListBox(AWidget).GetItemState(Integer(Pos)) = cbChecked then
      Include(State, odChecked);
    { ItemEnabled only makes the check button insensitive }
    if not TGtk4CheckListBox(AWidget).GetItemEnabled(Integer(Pos)) then
      Include(State, odDisabled);
  end;

  { the item rectangle in the coordinates of the list, as on qt5 and gtk2 }
  OX := 0; OY := 0;
  DX := 0; DY := 0;
  ListW := nil;
  if Row <> nil then ListW := gtk_widget_get_parent(Row);
  if (ListW <> nil) and gtk4_widget_translate_coordinates(
    PGtkWidget(drawing_area), ListW, 0, 0, @DX, @DY) then
  begin
    OX := Round(DX); OY := Round(DY);
  end;

  FillChar(Msg{%H-}, SizeOf(Msg), 0);
  FillChar(DS{%H-}, SizeOf(DS), 0);
  cairo_save(cr);
  cairo_translate(cr, -OX, -OY);
  DS.ItemID := UINT(Pos);
  DS.Area := Rect(OX, OY, OX + width, OY + height);
  DS.ItemState := State;
  DS.DC := GTK4WidgetSet.CreateDCForWidget(PGtkWidget(drawing_area), nil, cr);
  Msg.Msg := LM_DrawListItem;
  Msg.DrawListItemStruct := @DS;
  AWidget.DeliverMessage(TLMessage(Msg));
  GTK4WidgetSet.ReleaseDC(0, DS.DC);
  cairo_restore(cr);
end;

{ the height the LCL wants for an item: ItemHeight, the standard text height,
  or what OnMeasureItem says (TCustomListBox/TCustomComboBox.LMMeasureItem) }
function Gtk4OD_MeasureItem(AWidget: TGtk4Widget; AIndex: Integer): Integer;
var
  Msg: TLMMeasureItem;
  MS: TMeasureItemStruct;
begin
  FillChar(Msg{%H-}, SizeOf(Msg), 0);
  FillChar(MS{%H-}, SizeOf(MS), 0);
  Msg.Msg := LM_MeasureItem;
  MS.itemID := UINT(AIndex);
  Msg.MeasureItemStruct := @MS;
  AWidget.DeliverMessage(TLMessage(Msg));
  Result := Integer(MS.itemHeight);
  if Result <= 0 then Result := 20;
end;

procedure Gtk4OD_MeasureArea(AArea: PGtkWidget; AWidget: TGtk4Widget);
var
  LI: Pointer;
  Pos: guint;
  H: Integer;
begin
  g_object_set_data(PGObject(AArea), Gtk4ODMeasureTag, nil);
  LI := g_object_get_data(PGObject(AArea), 'lcl-listitem');
  if LI = nil then Exit;
  Pos := gtk4_list_item_get_position(PGtkListItem(LI));
  if Pos = GTK_INVALID_LIST_POSITION then Exit;
  { OnMeasureItem is application code: the area must outlive it }
  g_object_ref(PGObject(AArea));
  H := Gtk4OD_MeasureItem(AWidget, Integer(Pos));
  { the handler may have scrolled or changed the list: the height is for the
    item it was asked about, not for one the row was given meanwhile (that
    bind measured the row itself) }
  if Gtk4IsLiveWidgetPointer(AWidget) and AWidget.IsWidgetOK
  and (g_object_get_data(PGObject(AArea), 'lcl-listitem') = LI)
  and (gtk4_list_item_get_position(PGtkListItem(LI)) = Pos) then
  begin
    gtk4_drawing_area_set_content_height(PGtkDrawingArea(AArea), H);
    gtk_widget_queue_draw(AArea);
  end;
  g_object_unref(PGObject(AArea));
end;

{ Measures the rows that were bound while the item list was being changed.
  Data is the list widget, referenced for the idle. }
function Gtk4OD_MeasureIdle(AData: gpointer): gboolean; cdecl;
var
  ListW, Row, Area: PGtkWidget;
  Owner: TGtk4Widget;
  Areas: array of PGtkWidget;
  i, N: Integer;
begin
  Result := G_SOURCE_REMOVE_;
  ListW := PGtkWidget(AData);
  g_object_set_data(PGObject(ListW), Gtk4ODIdleTag, nil);
  Owner := TGtk4Widget(g_object_get_data(PGObject(ListW), Gtk4ODOwnerTag));
  if (Owner = nil) or not Gtk4IsLiveWidgetPointer(Owner) then Exit;
  if not Owner.IsWidgetOK
  or not gtk_widget_is_ancestor(ListW, Owner.Widget) then Exit;
  { the handlers may change the list: take the areas first }
  Areas := nil;
  N := 0;
  Row := gtk4_widget_get_first_child(ListW);
  while Row <> nil do
  begin
    Area := Gtk4OD_AreaOfRow(Row);
    if (Area <> nil)
    and (g_object_get_data(PGObject(Area), Gtk4ODMeasureTag) <> nil) then
    begin
      SetLength(Areas, N + 1);
      Areas[N] := Area;
      g_object_ref(PGObject(Area));
      Inc(N);
    end;
    Row := gtk4_widget_get_next_sibling(Row);
  end;
  for i := 0 to N - 1 do
  begin
    if Gtk4IsLiveWidgetPointer(Owner) and Owner.IsWidgetOK
    and (gtk_widget_get_parent(Areas[i]) <> nil) then
      Gtk4OD_MeasureArea(Areas[i], Owner);
    g_object_unref(PGObject(Areas[i]));
  end;
end;

procedure Gtk4OD_UnrefNotify(AData: gpointer); cdecl;
begin
  g_object_unref(PGObject(AData));
end;

procedure Gtk4OD_BindArea(AArea: PGtkWidget; listitem: PGtkListItem;
  AWidget: TGtk4Widget);
var
  Row, ListW: PGtkWidget;
  Pos: guint;
begin
  g_object_set_data(PGObject(AArea), 'lcl-listitem', listitem);
  Row := Gtk4OD_RowOfArea(AArea);
  if (Row <> nil)
  and (g_object_get_data(PGObject(Row), Gtk4ODHookedTag) = nil) then
  begin
    g_object_set_data(PGObject(Row), Gtk4ODHookedTag, {%H-}gpointer(1));
    g_signal_connect_data(Row, 'state-flags-changed',
      TGCallback(@Gtk4OD_RowStateChanged), nil, nil, G_CONNECT_DEFAULT);
  end;
  Pos := gtk4_list_item_get_position(listitem);
  if Pos = GTK_INVALID_LIST_POSITION then Exit;
  ListW := nil;
  if Row <> nil then ListW := gtk_widget_get_parent(Row);
  if AWidget.InUpdate and (ListW <> nil) then
  begin
    { GTK rebinds the rows below an inserted or deleted item from inside the
      model change, when the LCL-side item list (Objects) is not yet in step:
      OnMeasureItem would see another item's data. Measure once the change is
      over, before GTK lays the list out (its resize runs at priority 110). }
    g_object_set_data(PGObject(AArea), Gtk4ODMeasureTag, {%H-}gpointer(1));
    g_object_set_data(PGObject(ListW), Gtk4ODOwnerTag, AWidget);
    if g_object_get_data(PGObject(ListW), Gtk4ODIdleTag) = nil then
    begin
      g_object_set_data(PGObject(ListW), Gtk4ODIdleTag, {%H-}gpointer(1));
      g_object_ref(PGObject(ListW));
      g_idle_add_full(G_PRIORITY_HIGH_IDLE, @Gtk4OD_MeasureIdle, ListW,
        @Gtk4OD_UnrefNotify);
    end;
    gtk_widget_queue_draw(AArea);
  end else
    Gtk4OD_MeasureArea(AArea, AWidget);
end;

{ every owner-drawn row of a list: paint again, or measure again as well }
procedure Gtk4OD_RefreshRows(AList: PGtkWidget; AWidget: TGtk4Widget;
  AMeasure: Boolean);
var
  Row, Area: PGtkWidget;
begin
  if AList = nil then Exit;
  Row := gtk4_widget_get_first_child(AList);
  while Row <> nil do
  begin
    Area := Gtk4OD_AreaOfRow(Row);
    Row := gtk4_widget_get_next_sibling(Row);
    if Area = nil then Continue;
    if AMeasure then
    begin
      g_object_set_data(PGObject(Area), Gtk4ODMeasureTag, {%H-}gpointer(1));
      g_object_set_data(PGObject(AList), Gtk4ODOwnerTag, AWidget);
      if g_object_get_data(PGObject(AList), Gtk4ODIdleTag) = nil then
      begin
        g_object_set_data(PGObject(AList), Gtk4ODIdleTag, {%H-}gpointer(1));
        g_object_ref(PGObject(AList));
        g_idle_add_full(G_PRIORITY_HIGH_IDLE, @Gtk4OD_MeasureIdle, AList,
          @Gtk4OD_UnrefNotify);
      end;
    end else
      gtk_widget_queue_draw(Area);
  end;
end;

function Gtk4OD_NewArea(AWidgetData: gpointer): PGtkWidget;
begin
  Result := gtk_drawing_area_new;
  g_object_set_data(PGObject(Result), Gtk4ODAreaTag, {%H-}gpointer(1));
  gtk_widget_set_hexpand(Result, True);
  gtk4_drawing_area_set_draw_func(PGtkDrawingArea(Result),
    @Gtk4OD_DrawFunc, AWidgetData, nil);
end;

procedure Gtk4OD_FactorySetup({%H-}factory: PGtkSignalListItemFactory;
  listitem: PGtkListItem; user_data: gpointer); cdecl;
begin
  if user_data = nil then Exit;
  gtk4_list_item_set_child(listitem, Gtk4OD_NewArea(user_data));
end;

procedure Gtk4OD_FactoryBind({%H-}factory: PGtkSignalListItemFactory;
  listitem: PGtkListItem; user_data: gpointer); cdecl;
var
  Area: PGtkWidget;
begin
  if (user_data = nil) or not Gtk4IsLiveWidgetPointer(user_data) then Exit;
  if not TGtk4Widget(user_data).IsWidgetOK then Exit;
  Area := gtk4_list_item_get_child(listitem);
  if (Area = nil)
  or (g_object_get_data(PGObject(Area), Gtk4ODAreaTag) = nil) then Exit;
  Gtk4OD_BindArea(Area, listitem, TGtk4Widget(user_data));
end;

procedure Gtk4LB_SelectionChanged({%H-}model: Pointer;
  {%H-}position: guint; {%H-}n_items: guint; user_data: gpointer); cdecl;
var
  Msg: TLMessage;
begin
  if (user_data = nil) or not Gtk4IsLiveWidgetPointer(user_data) then Exit;
  { Design mode: clicking an item changes the native selection; do not report
    it as a selection change or the design-time ItemIndex would be corrupted.
    The designer handles the click for selecting the list control itself. }
  if Assigned(TGtk4Widget(user_data).LCLObject) and
     (csDesigning in TGtk4Widget(user_data).LCLObject.ComponentState) then
    Exit;
  FillChar(Msg{%H-}, SizeOf(Msg), #0);
  Msg.Msg := LM_SELCHANGE;
  if not TGtk4Widget(user_data).InUpdate then
  begin
    { the user selected: GTK's focus row went along (N-222) }
    TGtk4ListBox(user_data).FKeyRowValid := True;
    TGtk4Widget(user_data).DeliverMessage(Msg, False);
  end;
end;

{ GtkListView factory callbacks for CheckListBox }

procedure Gtk4CLB_CheckToggled(check: PGtkCheckButton; user_data: gpointer); cdecl; forward;

procedure Gtk4CLB_FactorySetup({%H-}factory: PGtkSignalListItemFactory;
  listitem: PGtkListItem; user_data: gpointer); cdecl;
var
  ABox, ACheck, ALabel: PGtkWidget;
begin
  ABox := gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 4);
  ACheck := gtk_check_button_new;
  gtk4_box_append(PGtkBox(ABox), ACheck);
  if user_data <> nil then
  begin
    { owner-drawn (the check list passes itself only then): the LCL paints
      the part after the check button, as on gtk2 }
    ALabel := Gtk4OD_NewArea(user_data);
    g_object_set_data(PGObject(ALabel), Gtk4ODInBoxTag, {%H-}gpointer(1));
    gtk_widget_set_valign(ACheck, GTK_ALIGN_CENTER);
  end else
  begin
    ALabel := gtk_label_new(nil);
    gtk_label_set_xalign(PGtkLabel(ALabel), 0.0);
    gtk_widget_set_hexpand(ALabel, True);
    PGtkLabel(ALabel)^.set_ellipsize(PANGO_ELLIPSIZE_END);
  end;
  gtk4_box_append(PGtkBox(ABox), ALabel);
  gtk4_list_item_set_child(listitem, ABox);
  { Connect the toggle handler once per check button. Connecting in bind
    added one more handler on every rebind (GLib does not deduplicate), so a
    recycled row toggled its item several times per click. Until the first
    bind stores 'lcl-listbox' the handler exits. }
  g_signal_connect_data(ACheck, 'toggled',
    TGCallback(@Gtk4CLB_CheckToggled), nil, nil, G_CONNECT_DEFAULT);
end;

procedure Gtk4CLB_CheckToggled(check: PGtkCheckButton; user_data: gpointer); cdecl;
var
  AListBox: TGtk4CheckListBox;
  APosition: guint;
  Msg: TLMessage;
  AListItem: Pointer;
begin
  AListBox := TGtk4CheckListBox(g_object_get_data(PGObject(check), 'lcl-listbox'));
  if (AListBox = nil) or not Gtk4IsLiveWidgetPointer(AListBox) then Exit;
  if not AListBox.IsWidgetOk then Exit;
  if AListBox.InUpdate then Exit;
  AListItem := g_object_get_data(PGObject(check), 'lcl-listitem');
  if AListItem = nil then Exit;
  APosition := gtk4_list_item_get_position(PGtkListItem(AListItem));
  if APosition = GTK_INVALID_LIST_POSITION then Exit;
  if not (AListBox.LCLObject is TCustomCheckListBox) then Exit;
  if Integer(APosition) >= TCustomCheckListBox(AListBox.LCLObject).Items.Count then Exit;
  { Design mode: do not flip the item's checked state — the designer owns
    the click (component selection). }
  if Assigned(AListBox.LCLObject) and
     (csDesigning in AListBox.LCLObject.ComponentState) then
    Exit;

  { The LCL computes the next state (AllowGrayed cycle) and stores it through
    the widgetset, which also puts the check button into that state. }
  TCustomCheckListBox(AListBox.LCLObject).Toggle(APosition);

  FillChar(Msg{%H-}, SizeOf(Msg), #0);
  Msg.Msg := LM_CHANGED;
  Msg.WParam := APosition;
  DeliverMessage(AListBox.LCLObject, Msg);
end;

{ The row no longer shows an item (recycled, or about to be torn down - GTK
  emits unbind before it detaches the child, the teardown signal comes after).
  Forget the GtkListItem so that nothing can use it once it is gone. }
procedure Gtk4CLB_FactoryUnbind({%H-}factory: PGtkSignalListItemFactory;
  listitem: PGtkListItem; {%H-}user_data: gpointer); cdecl;
var
  ABox, ACheck: PGtkWidget;
begin
  ABox := gtk4_list_item_get_child(listitem);
  if ABox = nil then Exit;
  ACheck := gtk4_widget_get_first_child(ABox);
  if ACheck = nil then Exit;
  g_object_set_data(PGObject(ACheck), 'lcl-listitem', nil);
  g_object_set_data(PGObject(ACheck), 'lcl-listbox', nil);
  { the owner-drawn area carries the list item too }
  ACheck := gtk4_widget_get_next_sibling(ACheck);
  if (ACheck <> nil)
  and (g_object_get_data(PGObject(ACheck), Gtk4ODAreaTag) <> nil) then
    g_object_set_data(PGObject(ACheck), 'lcl-listitem', nil);
end;

procedure Gtk4CLB_FactoryBind({%H-}factory: PGtkSignalListItemFactory;
  listitem: PGtkListItem; user_data: gpointer); cdecl;
var
  ABox, ACheck, ALabel: PGtkWidget;
  AItem: PGtkStringObject;
  AText: PChar;
  APosition: guint;
  AListBox: TGtk4CheckListBox;
  AState: TCheckBoxState;
  AEnabled: Boolean;
  ACheckListBox: TCustomCheckListBox;
begin
  if (user_data = nil) or not Gtk4IsLiveWidgetPointer(user_data) then Exit;
  ABox := gtk4_list_item_get_child(listitem);
  ACheck := gtk4_widget_get_first_child(ABox);
  ALabel := gtk4_widget_get_next_sibling(ACheck);
  APosition := gtk4_list_item_get_position(listitem);
  AListBox := TGtk4CheckListBox(user_data);

  { Bind text }
  AItem := PGtkStringObject(gtk4_list_item_get_item(listitem));
  if (AItem <> nil)
  and (g_object_get_data(PGObject(ALabel), Gtk4ODAreaTag) = nil) then
  begin
    AText := gtk4_string_object_get_string(AItem);
    gtk_label_set_text(PGtkLabel(ALabel), AText);
  end;

  { Bind check state }
  ACheckListBox := TCustomCheckListBox(AListBox.LCLObject);
  if Integer(APosition) < ACheckListBox.Items.Count then
  begin
    AState := ACheckListBox.State[APosition];
    AEnabled := ACheckListBox.ItemEnabled[APosition];

    { Block signal during programmatic set }
    g_signal_handlers_block_matched(ACheck,
      [G_SIGNAL_MATCH_FUNC], 0, 0, nil, @Gtk4CLB_CheckToggled, nil);
    gtk4_check_button_set_active(PGtkCheckButton(ACheck), AState = cbChecked);
    g_object_set(ACheck, 'inconsistent', [gboolean(AState = cbGrayed), nil]);
    gtk_widget_set_sensitive(ACheck, AEnabled);
    g_signal_handlers_unblock_matched(ACheck,
      [G_SIGNAL_MATCH_FUNC], 0, 0, nil, @Gtk4CLB_CheckToggled, nil);
  end;

  { Store references for toggle callback }
  g_object_set_data(PGObject(ACheck), 'lcl-listbox', AListBox);
  g_object_set_data(PGObject(ACheck), 'lcl-position', gpointer(PtrUInt(APosition)));
  { the row's GtkListItem: its position is current even after rows were
    inserted or removed above it (GTK renumbers bound rows without a rebind);
    cleared again in Gtk4CLB_FactoryUnbind }
  g_object_set_data(PGObject(ACheck), 'lcl-listitem', listitem);
  { the toggle handler is connected once, in Gtk4CLB_FactorySetup }

  { owner-drawn: measure and repaint the area. Last: OnMeasureItem is
    application code. }
  if g_object_get_data(PGObject(ALabel), Gtk4ODAreaTag) <> nil then
    Gtk4OD_BindArea(ALabel, listitem, AListBox);
end;

{ TGtk4CheckListBox: per-item state }

{ the keys (Gtk4CLBStateKey, Gtk4CLBDisabledKey) are declared in gtk4private:
  TGtkStringListStrings carries the data over when it replaces an item object }

function Gtk4CLB_ModelItem(AListBox: TGtk4CheckListBox; AIndex: Integer): PGObject;
begin
  Result := nil;
  if (AListBox.ListModel = nil) or (AIndex < 0) then Exit;
  if guint(AIndex) >= g_list_model_get_n_items(PGListModel(AListBox.ListModel)) then Exit;
  { transfer full }
  Result := PGObject(g_list_model_get_item(PGListModel(AListBox.ListModel), guint(AIndex)));
end;

function TGtk4CheckListBox.GetItemState(AIndex: Integer): TCheckBoxState;
var
  Item: PGObject;
  V: PtrUInt;
begin
  Result := cbUnchecked;
  if not IsWidgetOK then Exit;
  Item := Gtk4CLB_ModelItem(Self, AIndex);
  if Item = nil then Exit;
  V := PtrUInt(g_object_get_data(Item, Gtk4CLBStateKey));
  if V <= PtrUInt(Ord(High(TCheckBoxState))) then
    Result := TCheckBoxState(V);
  g_object_unref(Item);
end;

procedure TGtk4CheckListBox.SetItemState(AIndex: Integer; AState: TCheckBoxState);
var
  Item: PGObject;
begin
  if not IsWidgetOK then Exit;
  Item := Gtk4CLB_ModelItem(Self, AIndex);
  if Item = nil then Exit;
  g_object_set_data(Item, Gtk4CLBStateKey, gpointer(PtrUInt(Ord(AState))));
  g_object_unref(Item);
  SyncRow(AIndex);
end;

function TGtk4CheckListBox.GetItemEnabled(AIndex: Integer): Boolean;
var
  Item: PGObject;
begin
  Result := True;
  if not IsWidgetOK then Exit;
  Item := Gtk4CLB_ModelItem(Self, AIndex);
  if Item = nil then Exit;
  Result := g_object_get_data(Item, Gtk4CLBDisabledKey) = nil;
  g_object_unref(Item);
end;

procedure TGtk4CheckListBox.SetItemEnabled(AIndex: Integer; AEnabled: Boolean);
var
  Item: PGObject;
begin
  if not IsWidgetOK then Exit;
  Item := Gtk4CLB_ModelItem(Self, AIndex);
  if Item = nil then Exit;
  if AEnabled then
    g_object_set_data(Item, Gtk4CLBDisabledKey, nil)
  else
    g_object_set_data(Item, Gtk4CLBDisabledKey, gpointer(PtrUInt(1)));
  g_object_unref(Item);
  SyncRow(AIndex);
end;

{ Put the check button of the row that currently shows item AIndex (if any)
  into the stored state. A redraw does not re-run the factory bind, and a
  model splice would disturb selection and scrolling, so the bound row is
  looked up among the view's children: row widget -> our box -> check button. }
{ AIndex < 0: every bound row }
procedure TGtk4CheckListBox.SyncRow(AIndex: Integer);
var
  Row, Box, Check: PGtkWidget;
  LI: Pointer;
  Pos: Integer;
  AState: TCheckBoxState;
begin
  if not IsWidgetOK or (FCentralWidget = nil) then Exit;
  Row := gtk4_widget_get_first_child(FCentralWidget);
  while Row <> nil do
  begin
    Box := gtk4_widget_get_first_child(Row);
    if Box <> nil then
    begin
      Check := gtk4_widget_get_first_child(Box);
      if (Check <> nil) and
         (g_object_get_data(PGObject(Check), 'lcl-listbox') = Pointer(Self)) then
      begin
        LI := g_object_get_data(PGObject(Check), 'lcl-listitem');
        if (LI <> nil) and ((AIndex < 0) or
           (gtk4_list_item_get_position(PGtkListItem(LI)) = guint(AIndex))) then
        begin
          Pos := Integer(gtk4_list_item_get_position(PGtkListItem(LI)));
          AState := GetItemState(Pos);
          g_signal_handlers_block_matched(Check,
            [G_SIGNAL_MATCH_FUNC], 0, 0, nil, @Gtk4CLB_CheckToggled, nil);
          gtk4_check_button_set_active(PGtkCheckButton(Check), AState = cbChecked);
          g_object_set(Check, 'inconsistent', [gboolean(AState = cbGrayed), nil]);
          gtk_widget_set_sensitive(Check, GetItemEnabled(Pos));
          g_signal_handlers_unblock_matched(Check,
            [G_SIGNAL_MATCH_FUNC], 0, 0, nil, @Gtk4CLB_CheckToggled, nil);
          { owner-drawn: the item's state is part of what the LCL paints }
          if FOwnerDraw and (gtk4_widget_get_next_sibling(Check) <> nil) then
            gtk_widget_queue_draw(gtk4_widget_get_next_sibling(Check));
          if AIndex >= 0 then Exit;
        end;
      end;
    end;
    Row := gtk4_widget_get_next_sibling(Row);
  end;
end;

function TGtk4ListBox.CreateWidget(const Params: TCreateParams): PGtkWidget;
var
  AListBox: TCustomListBox;
  StringList: PGtkStringList;
  Factory: PGtkSignalListItemFactory;
  ItemList: TGtkStringListStrings;
begin
  FScrollX := 0;
  FScrollY := 0;
  FListBoxStyle := lbStandard;

  FWidgetType := FWidgetType + [wtListBox, wtScrollingWin];
  FIsListView := True;
  AListBox := TCustomListBox(LCLObject);

  Result := PGtkScrolledWindow(gtk4_scrolled_window_new);
  Result^.show;

  { GtkStringList as data model }
  StringList := gtk4_string_list_new(nil);
  FListModel := StringList;

  { Selection model }
  if AListBox.MultiSelect then
    FSelectionModel := gtk4_multi_selection_new(PGListModel(StringList))
  else
  begin
    FSelectionModel := gtk4_single_selection_new(PGListModel(StringList));
    { LCL: a list box starts without a selection (ItemIndex = -1), keeps it
      that way when items arrive, and ItemIndex := -1 clears it. GTK's default
      selects the first item. can-unselect stays False: it is what lets the
      USER clear the selection (space or Ctrl+click on the selected row), which
      qt5/gtk2 do not; code clears it with set_selected, which does not ask. }
    gtk4_single_selection_set_autoselect(FSelectionModel, False);
  end;

  { Factory. The LCL recreates the handle when Style or ItemHeight changes
    (TGtk4WSCustomListBox.SetStyle, TCustomListBox.SetItemHeight), so the kind
    of row is fixed here. }
  FOwnerDraw := AListBox.Style <> lbStandard;
  Factory := gtk4_signal_list_item_factory_new;
  if FOwnerDraw then
  begin
    g_signal_connect_data(Factory, 'setup',
      TGCallback(@Gtk4OD_FactorySetup), Self, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(Factory, 'bind',
      TGCallback(@Gtk4OD_FactoryBind), Self, nil, G_CONNECT_DEFAULT);
    { the list takes over the caller's reference; this one is for DetachEvents }
    FODFactory := Factory;
    g_object_ref(PGObject(Factory));
  end else
  begin
    g_signal_connect_data(Factory, 'setup',
      TGCallback(@Gtk4LB_FactorySetup), nil, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(Factory, 'bind',
      TGCallback(@Gtk4LB_FactoryBind), nil, nil, G_CONNECT_DEFAULT);
  end;
  g_signal_connect_data(Factory, 'unbind',
    TGCallback(@Gtk4LB_FactoryUnbind), nil, nil, G_CONNECT_DEFAULT);

  { GtkListView for a single-column list; GtkGridView for TListBox.Columns>0.
    Both are GtkListBase widgets sharing the exact same selection-model +
    factory API, so the whole data path is identical — only the widget and the
    item geometry (row-major grid vs vertical list) differ. }
  FGridColumns := AListBox.Columns;
  FIsGridView := FGridColumns > 0;
  if FIsGridView then
  begin
    FCentralWidget := PGtkWidget(gtk4_grid_view_new(
      PGtkSelectionModel(FSelectionModel), PGtkListItemFactory(Factory)));
    { Fix the grid to exactly Columns columns (min=max) for LCL's fixed
      column-count semantics rather than GtkGridView's default reflow. }
    gtk4_grid_view_set_min_columns(PGtkGridView(FCentralWidget), guint(FGridColumns));
    gtk4_grid_view_set_max_columns(PGtkGridView(FCentralWidget), guint(FGridColumns));
  end
  else
    FCentralWidget := PGtkWidget(gtk4_list_view_new(
      PGtkSelectionModel(FSelectionModel), PGtkListItemFactory(Factory)));
  if FOwnerDraw then
    gtk4_widget_add_css_class(FCentralWidget, 'lcl-ownerdraw');

  { TStrings wrapper }
  ItemList := TGtkStringListStrings.Create(StringList, LCLObject);
  g_object_set_data(PGObject(FCentralWidget), GtkListItemLCLListTag, ItemList);

  { Selection changed signal }
  g_signal_connect_data(PGObject(FSelectionModel), 'selection-changed',
    TGCallback(@Gtk4LB_SelectionChanged), Self, nil, G_CONNECT_DEFAULT);

  gtk4_scrolled_window_set_child(PGtkScrolledWindow(Result), FCentralWidget);

  PGtkScrolledWindow(Result)^.get_vscrollbar^.set_can_focus(False);
  PGtkScrolledWindow(Result)^.get_hscrollbar^.set_can_focus(False);
  PGtkScrolledWindow(Result)^.set_policy(GTK_POLICY_NEVER, GTK_POLICY_AUTOMATIC);
  FListBoxStyle := AListBox.Style;
end;

{ the list moves its selection by the arrow keys }
function TGtk4ListBox.ArrowKeysNative: Boolean;
begin
  Result := True;
end;

{ a list takes no text: without the input method context the character keys
  come as key presses (OnKeyDown, OnKeyPress), see TGtk4Button }
function TGtk4ListBox.KeyControllerUsesIM: Boolean;
begin
  Result := False;
end;

{ the focused row takes Space (its selection) before the list's controller }
function TGtk4ListBox.HasKeyCapture: Boolean;
begin
  Result := True;
end;

function TGtk4ListBox.WantsKeyAtCapture(keyval: guint; state: TGdkModifierType): Boolean;
begin
  Result := ((keyval = GDK_KEY_space) or (keyval = GDK_KEY_KP_Space))
    and not (GDK_MOD1_MASK in state);
end;

{ The position of a row widget of a list: the GtkListItem its child carries
  from bind to unbind (list box; check list: the first child of that), or the
  number noted on the cell (TListView). }
function Gtk4ListRowPosition(ARow: PGtkWidget): Integer;
var
  Child: PGtkWidget;
  LI: Pointer;
  Pos: guint;
  Depth: Integer;
begin
  Result := -1;
  if ARow = nil then Exit;
  Child := gtk4_widget_get_first_child(ARow);
  Depth := 0;
  while (Child <> nil) and (Depth < 4) do
  begin
    LI := g_object_get_data(PGObject(Child), 'lcl-listitem');
    if LI <> nil then
    begin
      Pos := gtk4_list_item_get_position(PGtkListItem(LI));
      if Pos <> GTK_INVALID_LIST_POSITION then
        Result := Integer(Pos);
      Exit;
    end;
    if g_object_get_data(PGObject(Child), 'lcl-list-view') <> nil then
      Exit(Integer({%H-}PtrUInt(g_object_get_data(PGObject(Child), 'lcl-item-position'))));
    Child := gtk4_widget_get_first_child(Child);
    Inc(Depth);
  end;
end;

{ the row of AList at X, Y (its own coordinates), -1: none there }
function Gtk4ListRowAt(AList: PGtkWidget; X, Y: Double): Integer;
var
  Walk: PGtkWidget;
begin
  Result := -1;
  if (AList = nil) or not AList^.get_mapped then Exit;
  Walk := gtk4_widget_pick(AList, X, Y, GTK_PICK_DEFAULT or GTK_PICK_INSENSITIVE);
  while (Walk <> nil) and (Walk <> AList) do
  begin
    if Walk^.get_parent = AList then
      Exit(Gtk4ListRowPosition(Walk));
    Walk := Walk^.get_parent;
  end;
end;

{ N-222: the keys of a GTK list start from its focus row, the row the user was
  on last. A row selected by code (ItemIndex) does not move it, and GTK 4.6 has
  no call that does, so the first arrow key left the selected row (measured;
  in qt5 and gtk2 it starts there). Called for a key the LCL left alone,
  before GTK acts on it: the focus goes to row AIdx, and GTK's own binding
  moves on from there. AIdx < 0: no row is selected, a moving key goes to the
  first one (qt5, gtk2). True = the key is done. AOwner reports the selection
  to the program and may be gone after that. }
function Gtk4ListKeyFromRow(AOwner: TGtk4Widget; AList: PGtkWidget; AIdx: Integer;
  AMulti: Boolean; AVK: Word; state: TGdkModifierType): Boolean;
var
  Row: PGtkWidget;
begin
  Result := (AIdx < 0) or (AVK = VK_SPACE);
  if AIdx < 0 then
    AIdx := 0;
  { From here on only the list, held: a new row of an owner-drawn list asks for
    its height and a selection is reported - user code, which may free AOwner. }
  g_object_ref(PGObject(AList));
  gtk4_widget_activate_action(AList, 'list.scroll-to-item', 'u', guint(AIdx));
  Row := gtk4_widget_get_first_child(AList);
  while (Row <> nil) and (Gtk4ListRowPosition(Row) <> AIdx) do
    Row := gtk4_widget_get_next_sibling(Row);
  if (Row <> nil) and AList^.get_mapped then
    Row^.grab_focus;
  if Result and AList^.get_mapped then
  begin
    { Space is on its way to the row that had the focus: what the binding of
      the row does with it, for this row }
    if AVK = VK_SPACE then
      gtk4_widget_activate_action(AList, 'list.select-item', '(ubb)', guint(AIdx), gint(1), gint(0))
    else if not (AMulti and (GDK_CONTROL_MASK in state)) then
      gtk4_widget_activate_action(AList, 'list.select-item', '(ubb)', guint(AIdx), gint(0), gint(0));
  end;
  g_object_unref(PGObject(AList));
  { freed by that code: the caller must not go on with it }
  if not Gtk4IsLiveWidgetPointer(AOwner) then
    Result := True;
end;

{ The program moved the focus away in OnKeyDown: GTK's binding would take it
  back into the list. qt5 leaves it there and moves the selection all the
  same; so does this. True = that was the case, the key is done. }
function Gtk4ListKeyFocusGone(AList: PGtkWidget; AIdx, ACount: Integer; AVK: Word): Boolean;
var
  Root, F: PGtkWidget;
begin
  Result := False;
  Root := gtk4_widget_get_root(AList);
  if (Root = nil) or not Gtk4IsGtkWindow(PGObject(Root)) then Exit;
  F := gtk_window_get_focus(PGtkWindow(Root));
  if (F = nil) or (F = AList) or F^.is_ancestor(AList) or AList^.is_ancestor(F) then Exit;
  Result := True;
  case AVK of
    VK_UP: if AIdx >= 0 then Dec(AIdx);
    VK_DOWN: if AIdx >= 0 then Inc(AIdx);
    VK_HOME: AIdx := 0;
    VK_END: AIdx := ACount - 1;
  else
    Exit;
  end;
  if (AIdx >= 0) and (AIdx < ACount) then
    gtk4_widget_activate_action(AList, 'list.select-item', '(ubb)', guint(AIdx), gint(0), gint(0));
end;

{ H9: the right button selects the row under it, as the left one does (qt5) -
  not with Ctrl or Shift, and not a row that is part of a selection of
  several. GTK leaves the right button alone. }
procedure Gtk4ListRightPress(AList: PGtkWidget; AModel: Pointer; AMulti: Boolean; X, Y: Integer);
var
  Idx: Integer;
begin
  if (AList = nil) or (AModel = nil) then Exit;
  if AMulti and ((GetKeyState(VK_SHIFT) < 0) or (GetKeyState(VK_CONTROL) < 0)) then Exit;
  Idx := Gtk4ListRowAt(AList, X, Y);
  if (Idx < 0) or gtk4_selection_model_is_selected(PGtkSelectionModel(AModel), guint(Idx)) then Exit;
  gtk4_widget_activate_action(AList, 'list.select-item', '(ubb)', guint(Idx), gint(0), gint(0));
end;

procedure Gtk4ListFocusRow(AList: PGtkWidget; APos: guint); forward;
procedure Gtk4ListShowRow(AList: PGtkWidget; APos: guint); forward;
procedure Gtk4ListShowRowCancel(AList: PGtkWidget); forward;

function TGtk4ListBox.KeyboardRow(AVK: Word; state: TGdkModifierType): Boolean;
var
  Idx: Integer;
  Multi: Boolean;
begin
  Result := False;
  if not (AVK in [VK_UP, VK_DOWN, VK_LEFT, VK_RIGHT, VK_PRIOR, VK_NEXT, VK_HOME,
    VK_END, VK_SPACE]) or (state * [GDK_MOD1_MASK, GDK_SUPER_MASK, GDK_HYPER_MASK,
    GDK_META_MASK] <> []) then Exit;
  if not IsWidgetOK or (FCentralWidget = nil) or not FCentralWidget^.get_mapped then Exit;
  if g_list_model_get_n_items(PGListModel(FListModel)) = 0 then Exit;
  Multi := GetMultiSelect;
  Idx := GetItemIndex;
  if not FIsGridView and Gtk4ListKeyFocusGone(FCentralWidget, Idx,
     Integer(g_list_model_get_n_items(PGListModel(FListModel))), AVK) then
    Exit(True);
  if Idx < 0 then
  begin
    { a multi selection the user emptied keeps the row the user is on }
    if Multi and FKeyRowValid and (FocusedRowIndex >= 0) then Exit;
    { Home and End need no start }
    if AVK in [VK_HOME, VK_END, VK_SPACE] then Exit;
  end
  else if FKeyRowValid or (FocusedRowIndex = Idx) then
  begin
    FKeyRowValid := True;
    Exit;
  end;
  FKeyRowValid := True;
  Result := Gtk4ListKeyFromRow(Self, FCentralWidget, Idx, Multi, AVK, state);
end;

{ H11: characters look for a row (qt5), see TypeAheadFind }
function TGtk4ListBox.TypeAheadKey(keyval: guint; state: TGdkModifierType): Boolean;
var
  Cur, Found: guint;
  Idx: Integer;
begin
  Result := False;
  if not IsWidgetOK or (FCentralWidget = nil) or not FCentralWidget^.get_mapped then Exit;
  Idx := GetItemIndex;
  if Idx < 0 then
    Cur := GTK_INVALID_LIST_POSITION
  else
    Cur := guint(Idx);
  Result := TypeAheadFind(FListModel, Cur, keyval, state, Found);
  if not Result or (Found = GTK_INVALID_LIST_POSITION) or (Found = Cur) then Exit;
  FKeyRowValid := True;
  { runs user code: nothing of Self after it }
  Gtk4ListFocusRow(FCentralWidget, Found);
end;

procedure TGtk4ListBox.RightPressSelect(X, Y: Integer);
begin
  if not IsWidgetOK then Exit;
  FKeyRowValid := False;
  Gtk4ListRightPress(FCentralWidget, FSelectionModel, GetMultiSelect, X, Y);
  if Gtk4IsLiveWidgetPointer(Self) then
    FKeyRowValid := False; { GTK's focus row did not go along }
end;

{ the row the user was on is gone with the items }
procedure TGtk4ListBox.ItemsCleared;
begin
  FKeyRowValid := False;
end;

function TGtk4ListBox.KeyLeftByLCL(AVK: Word; state: TGdkModifierType): Boolean;
begin
  Result := KeyboardRow(AVK, state);
end;

function TGtk4ListBox.EatArrowKeys(const AKey: Word): Boolean;
begin
  Result := False;
end;

procedure TGtk4ListBox.DetachEvents;
begin
  { Disconnect signals on FSelectionModel (not FWidget) }
  if FSelectionModel <> nil then
    g_signal_handlers_disconnect_matched(PGObject(FSelectionModel),
      [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
  { the owner-draw factory calls back with Self }
  if FODFactory <> nil then
  begin
    g_signal_handlers_disconnect_matched(PGObject(FODFactory),
      [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
    g_object_unref(PGObject(FODFactory));
    FODFactory := nil;
  end;
  inherited DetachEvents;
end;

{ Invalidate: queue_draw on the list does not repaint the cached content of
  the rows' drawing areas - ask each owner-drawn row. }
procedure TGtk4ListBox.Update(ARect: PRect);
var
  Row, Area: PGtkWidget;
begin
  inherited Update(ARect);
  if (not FOwnerDraw) or (not IsWidgetOK) or (FCentralWidget = nil) then Exit;
  Row := gtk4_widget_get_first_child(FCentralWidget);
  while Row <> nil do
  begin
    Area := Gtk4OD_AreaOfRow(Row);
    if Area <> nil then
      gtk_widget_queue_draw(Area);
    Row := gtk4_widget_get_next_sibling(Row);
  end;
end;

{ The rectangle of the row that shows item AIndex, in list coordinates, when
  that row exists (GTK creates rows for the visible part only). Rows of an
  lbOwnerDrawVariable list differ in height, so the uniform arithmetic of
  GetItemRect/GetIndexAtXY does not hold for them. }
function TGtk4ListBox.OwnerDrawRowRect(AIndex: Integer; out ARect: TRect): Boolean;
var
  Row, Area: PGtkWidget;
  LI: Pointer;
  X, Y: Double;
begin
  Result := False;
  ARect := Rect(0, 0, 0, 0);
  if (not FOwnerDraw) or (not IsWidgetOK) or (FCentralWidget = nil) then Exit;
  Row := gtk4_widget_get_first_child(FCentralWidget);
  while Row <> nil do
  begin
    Area := Gtk4OD_AreaOfRow(Row);
    if (Area <> nil) and Row^.get_mapped then
    begin
      LI := g_object_get_data(PGObject(Area), 'lcl-listitem');
      if (LI <> nil)
      and (gtk4_list_item_get_position(PGtkListItem(LI)) = guint(AIndex))
      and gtk4_widget_translate_coordinates(Row, FCentralWidget, 0, 0, @X, @Y) then
      begin
        ARect := Rect(Round(X), Round(Y), Round(X) + Row^.get_allocated_width,
          Round(Y) + Row^.get_allocated_height);
        Exit(True);
      end;
    end;
    Row := gtk4_widget_get_next_sibling(Row);
  end;
end;

{ the item whose row contains the point, -1 when no row does }
function TGtk4ListBox.OwnerDrawRowAt(X, Y: Integer): Integer;
var
  Row, Area: PGtkWidget;
  LI: Pointer;
  RX, RY: Double;
  Pos: guint;
begin
  Result := -1;
  if (not FOwnerDraw) or (not IsWidgetOK) or (FCentralWidget = nil) then Exit;
  Row := gtk4_widget_get_first_child(FCentralWidget);
  while Row <> nil do
  begin
    Area := Gtk4OD_AreaOfRow(Row);
    if (Area <> nil) and Row^.get_mapped
    and gtk4_widget_translate_coordinates(Row, FCentralWidget, 0, 0, @RX, @RY)
    and (X >= Round(RX)) and (X < Round(RX) + Row^.get_allocated_width)
    and (Y >= Round(RY)) and (Y < Round(RY) + Row^.get_allocated_height) then
    begin
      LI := g_object_get_data(PGObject(Area), 'lcl-listitem');
      if LI = nil then Exit;
      Pos := gtk4_list_item_get_position(PGtkListItem(LI));
      if Pos <> GTK_INVALID_LIST_POSITION then
        Result := Integer(Pos);
      Exit;
    end;
    Row := gtk4_widget_get_next_sibling(Row);
  end;
end;

procedure TGtk4ListBox.InitializeWidget;
begin
  inherited InitializeWidget;
  { GtkListView: selection-changed already connected in CreateWidget }
end;

function TGtk4ListBox.getHorizontalScrollbar: PGtkScrollbar;
begin
  Result := nil;
  if not IsWidgetOk then
    exit;
  Result := PGtkScrollBar(PGtkScrolledWindow(Widget)^.get_hscrollbar);
end;

function TGtk4ListBox.getVerticalScrollbar: PGtkScrollbar;
begin
  Result := nil;
  if not IsWidgetOk then
    exit;
  Result := PGtkScrollBar(PGtkScrolledWindow(Widget)^.get_vscrollbar);
end;

function TGtk4ListBox.GetScrolledWindow: PGtkScrolledWindow;
begin
  if IsWidgetOK then
    Result := PGtkScrolledWindow(Widget)
  else
    Result := nil;
end;

function TGtk4ListBox.GetItemIndex: Integer;
var
  Sel: guint;
  ABitset: PGtkBitset;
begin
  Result := -1;
  if not IsWidgetOk then Exit;
  if FIsListView then
  begin
    if GetMultiSelect then
    begin
      { a GtkMultiSelection has no "selected" position. The current row is
        the focused one while it is selected (the row clicked last), else the
        first selected row (a selection made by code does not move focus). }
      Result := FocusedRowIndex;
      if (Result >= 0) and GetItemSelected(Result) then Exit;
      Result := -1;
      ABitset := gtk4_selection_model_get_selection(PGtkSelectionModel(FSelectionModel));
      if ABitset <> nil then
      begin
        if gtk4_bitset_get_size(ABitset) > 0 then
          Result := Integer(gtk4_bitset_get_nth(ABitset, 0));
        gtk4_bitset_unref(ABitset);
      end;
      Exit;
    end;
    Sel := gtk4_single_selection_get_selected(PGtkSingleSelection(FSelectionModel));
    if Sel = GTK_INVALID_LIST_POSITION then
      Result := -1
    else
      Result := Integer(Sel);
  end else
  begin
    Result := -1;
  end;
end;

function TGtk4ListBox.GetMultiSelect: Boolean;
begin
  Result := False;
  if not IsWidgetOk then Exit;
  if FIsListView then
    Result := g_type_check_instance_is_a(PGTypeInstance(FSelectionModel),
      gtk4_multi_selection_get_type)
  else
    Result := False;
end;

procedure TGtk4ListBox.SetItemIndex(AValue: Integer);
begin
  if not IsWidgetOk then Exit;
  FKeyRowValid := False;
  if FIsListView then
  begin
    if AValue < 0 then
    begin
      Gtk4ListShowRowCancel(FCentralWidget);
      { GtkSingleSelection does not implement unselect_all/unselect_range
        (the interface defaults do nothing): clear its position instead }
      if GetMultiSelect then
        gtk4_selection_model_unselect_all(PGtkSelectionModel(FSelectionModel))
      else
        gtk4_single_selection_set_selected(PGtkSingleSelection(FSelectionModel),
          GTK_INVALID_LIST_POSITION);
    end else
    begin
      gtk4_selection_model_select_item(PGtkSelectionModel(FSelectionModel),
        guint(AValue), True);
      { H10: the row comes into view (qt5: setCurrentRow) }
      Gtk4ListShowRow(FCentralWidget, guint(AValue));
    end;
  end;
end;

procedure TGtk4ListBox.SetListBoxStyle(AValue: TListBoxStyle);
begin
  if FListBoxStyle=AValue then Exit;
  FListBoxStyle:=AValue;
end;

procedure TGtk4ListBox.SetMultiSelect(AValue: Boolean);
begin
  if not IsWidgetOk then Exit;
  { MultiSelect requires recreation (different selection model type) }
end;

function TGtk4ListBox.GetSelCount: Integer;
var
  ABitset: PGtkBitset;
begin
  Result := 0;
  if not IsWidgetOk then Exit;
  if FIsListView then
  begin
    ABitset := gtk4_selection_model_get_selection(PGtkSelectionModel(FSelectionModel));
    if ABitset <> nil then
    begin
      Result := gtk4_bitset_get_size(ABitset);
      gtk4_bitset_unref(ABitset);
    end;
  end;
end;

function TGtk4ListBox.GetSelection: PGtkTreeSelection;
begin
  { Not used in GtkListView path }
  Result := nil;
end;

{ Height of a row as GTK laid it out, 0 while no row is on screen. The
  vertical adjustment's upper bound divided by the item count is not the row
  height when the items do not fill the viewport (upper is then the viewport
  height). }
function TGtk4ListBox.MeasuredRowHeight: Integer;
var
  Row: PGtkWidget;
begin
  Result := 0;
  if not IsWidgetOK or (FCentralWidget = nil) then Exit;
  Row := gtk4_widget_get_first_child(FCentralWidget);
  while Row <> nil do
  begin
    if Row^.get_mapped and (Row^.get_allocated_height > 0) then
      Exit(Row^.get_allocated_height);
    Row := gtk4_widget_get_next_sibling(Row);
  end;
end;

{ The row GTK's keyboard focus is on inside the list (it stays there while the
  list itself is not focused): GTK's counterpart of the current row of qt5 and
  the cursor row of gtk2. -1 when focus never entered a row or the row is not
  bound (Gtk4ListRowPosition). }
function TGtk4ListBox.FocusedRowIndex: Integer;
begin
  Result := -1;
  if not IsWidgetOK or (FCentralWidget = nil) then Exit;
  Result := Gtk4ListRowPosition(gtk4_widget_get_focus_child(FCentralWidget));
end;

function TGtk4ListBox.GetItemSelected(const AIndex: Integer): Boolean;
begin
  Result := False;
  if not IsWidgetOK then Exit;
  if FIsListView then
    Result := gtk4_selection_model_is_selected(
      PGtkSelectionModel(FSelectionModel), guint(AIndex));
end;

procedure TGtk4ListBox.SelectItem(const AIndex: Integer; ASelected: Boolean);
begin
  if not IsWidgetOK then Exit;
  { Selected[] of a multi selection does not move the current row (qt5) }
  if not GetMultiSelect then
    FKeyRowValid := False;
  if FIsListView then
  begin
    if ASelected then
      gtk4_selection_model_select_item(PGtkSelectionModel(FSelectionModel),
        guint(AIndex), not GetMultiSelect)
    else if GetMultiSelect then
      gtk4_selection_model_unselect_item(PGtkSelectionModel(FSelectionModel),
        guint(AIndex))
    else if gtk4_selection_model_is_selected(PGtkSelectionModel(FSelectionModel),
      guint(AIndex)) then
      { single selection: unselect_item is refused (can-unselect is False) }
      gtk4_single_selection_set_selected(PGtkSingleSelection(FSelectionModel),
        GTK_INVALID_LIST_POSITION);
  end;
end;

procedure TGtk4ListBox.SetTopIndex(const AIndex: Integer);
var
  Adj: PGtkAdjustment;
  RowH, NewVal: Double;
  NItems: guint;
begin
  if not IsWidgetOk then Exit;
  if FIsListView then
  begin
    Adj := PGtkScrolledWindow(Widget)^.get_vadjustment;
    if Adj = nil then Exit;
    NItems := g_list_model_get_n_items(PGListModel(FListModel));
    if NItems = 0 then Exit;
    RowH := Adj^.get_upper / NItems;
    NewVal := AIndex * RowH;
    { TopIndex after ItemIndex: this one decides }
    Gtk4ListShowRowCancel(FCentralWidget);
    Adj^.set_value(NewVal);
  end;
end;

{ TGtk4CheckListBox }

function TGtk4CheckListBox.CreateWidget(const Params: TCreateParams
  ): PGtkWidget;
var
  ACheckListBox: TCustomCheckListBox;
  StringList: PGtkStringList;
  Factory: PGtkSignalListItemFactory;
  ItemList: TGtkStringListStrings;
begin
  FScrollX := 0;
  FScrollY := 0;
  FWidgetType := FWidgetType + [wtListBox, wtCheckListBox, wtScrollingWin];
  FIsListView := True;
  ACheckListBox := TCustomCheckListBox(LCLObject);
  FListBoxStyle := lbStandard;

  Result := PGtkScrolledWindow(gtk4_scrolled_window_new);
  Result^.show;

  { GtkStringList as data model }
  StringList := gtk4_string_list_new(nil);
  FListModel := StringList;

  { Selection model }
  if ACheckListBox.MultiSelect then
    FSelectionModel := gtk4_multi_selection_new(PGListModel(StringList))
  else
  begin
    FSelectionModel := gtk4_single_selection_new(PGListModel(StringList));
    { see TGtk4ListBox.CreateWidget }
    gtk4_single_selection_set_autoselect(FSelectionModel, False);
  end;

  { Factory with CheckButton; see TGtk4ListBox.CreateWidget for owner draw }
  FOwnerDraw := ACheckListBox.Style <> lbStandard;
  Factory := gtk4_signal_list_item_factory_new;
  if FOwnerDraw then
  begin
    g_signal_connect_data(Factory, 'setup',
      TGCallback(@Gtk4CLB_FactorySetup), Self, nil, G_CONNECT_DEFAULT);
    FODFactory := Factory;
    g_object_ref(PGObject(Factory));
  end else
    g_signal_connect_data(Factory, 'setup',
      TGCallback(@Gtk4CLB_FactorySetup), nil, nil, G_CONNECT_DEFAULT);
  g_signal_connect_data(Factory, 'bind',
    TGCallback(@Gtk4CLB_FactoryBind), Self, nil, G_CONNECT_DEFAULT);
  g_signal_connect_data(Factory, 'unbind',
    TGCallback(@Gtk4CLB_FactoryUnbind), nil, nil, G_CONNECT_DEFAULT);

  FGridColumns := ACheckListBox.Columns;
  FIsGridView := FGridColumns > 0;

  { GtkListView, or GtkGridView when Columns>0 (shared model/factory API). }
  if FIsGridView then
  begin
    FCentralWidget := PGtkWidget(gtk4_grid_view_new(
      PGtkSelectionModel(FSelectionModel), PGtkListItemFactory(Factory)));
    gtk4_grid_view_set_min_columns(PGtkGridView(FCentralWidget), guint(FGridColumns));
    gtk4_grid_view_set_max_columns(PGtkGridView(FCentralWidget), guint(FGridColumns));
  end
  else
    FCentralWidget := PGtkWidget(gtk4_list_view_new(
      PGtkSelectionModel(FSelectionModel), PGtkListItemFactory(Factory)));
  if FOwnerDraw then
    gtk4_widget_add_css_class(FCentralWidget, 'lcl-ownerdraw');

  { TStrings wrapper }
  ItemList := TGtkStringListStrings.Create(StringList, LCLObject);
  g_object_set_data(PGObject(FCentralWidget), GtkListItemLCLListTag, ItemList);

  { Selection changed signal }
  g_signal_connect_data(PGObject(FSelectionModel), 'selection-changed',
    TGCallback(@Gtk4LB_SelectionChanged), Self, nil, G_CONNECT_DEFAULT);

  gtk4_scrolled_window_set_child(PGtkScrolledWindow(Result), FCentralWidget);

  PGtkScrolledWindow(Result)^.get_vscrollbar^.set_can_focus(False);
  PGtkScrolledWindow(Result)^.get_hscrollbar^.set_can_focus(False);
  PGtkScrolledWindow(Result)^.set_policy(GTK_POLICY_NEVER, GTK_POLICY_AUTOMATIC);
  FListBoxStyle := ACheckListBox.Style;
end;

{ ---- GtkColumnView factory callbacks and selection handler ---- }

function Gtk4CV_HasCustomDraw(LV: TCustomListView): Boolean;
begin
  Result := TCustomListViewAccess(LV).IsCustomDrawn(dtItem, cdPrePaint) or
            TCustomListViewAccess(LV).IsCustomDrawn(dtSubItem, cdPrePaint);
end;

procedure Gtk4CV_CheckToggled(button: PGtkCheckButton; {%H-}user_data: gpointer); cdecl;
var
  Box: PGtkWidget;
  LV: TGtk4ListView;
  Position: PtrUInt;
  ListItem: TListItem;
  AListView: TCustomListView;
  Msg: TLMNotify;
  NM: TNMListView;
begin
  Box := PGtkWidget(button)^.get_parent;
  if Box = nil then Exit;
  LV := TGtk4ListView(g_object_get_data(PGObject(Box), 'lcl-list-view'));
  if (LV = nil) or not Gtk4IsLiveWidgetPointer(LV) then Exit;
  Position := PtrUInt(g_object_get_data(PGObject(Box), 'lcl-item-position'));
  AListView := TCustomListView(LV.LCLObject);
  if (AListView = nil) or (Integer(Position) >= AListView.Items.Count) then Exit;
  { Design mode: do not flip the item's checked state — the designer owns
    the click (component selection). }
  if csDesigning in AListView.ComponentState then Exit;
  ListItem := AListView.Items[Position];
  if ListItem = nil then Exit;
  { Report the toggle instead of writing ListItem.Checked here: the LCL
    compares the widgetset's value with its own (DoItemChecked) and only then
    stores it and fires OnItemChecked. While the notification runs,
    ItemGetChecked answers with the native value for this row. }
  LV.CheckNotifyIndex := Integer(Position);
  LV.CheckNotifyValue := gtk4_check_button_get_active(button);
  FillChar(Msg{%H-}, SizeOf(Msg), 0);
  Msg.Msg := CN_NOTIFY;
  FillChar(NM{%H-}, SizeOf(NM), 0);
  NM.hdr.hwndfrom := HWND(LV);
  NM.hdr.code := LVN_ITEMCHANGED;
  NM.iItem := Integer(Position);
  NM.iSubItem := 0;
  NM.uChanged := LVIF_STATE;
  Msg.NMHdr := @NM.hdr;
  LV.DeliverMessage(Msg);
  { OnItemChecked is user code: the list view may be gone, the row may have
    been deleted or re-bound to another item }
  if not Gtk4IsLiveWidgetPointer(LV) then Exit;
  LV.CheckNotifyIndex := -1;
  if not LV.IsWidgetOk then Exit;
  if (PGtkWidget(button)^.get_parent <> Box) or
     (PtrUInt(g_object_get_data(PGObject(Box), 'lcl-item-position')) <> Position) or
     (g_object_get_data(PGObject(Box), 'lcl-list-view') <> Pointer(LV)) then Exit;
  AListView := TCustomListView(LV.LCLObject);
  if (AListView = nil) or (Integer(Position) >= AListView.Items.Count) then Exit;
  { the handler may have set another value for this row (ItemSetChecked skips
    the row that is being reported): show what the LCL holds now }
  if AListView.Items[Position].Checked <> gtk4_check_button_get_active(button) then
  begin
    g_signal_handlers_block_matched(PGObject(button),
      [G_SIGNAL_MATCH_FUNC], 0, 0, nil, @Gtk4CV_CheckToggled, nil);
    gtk4_check_button_set_active(button, AListView.Items[Position].Checked);
    g_signal_handlers_unblock_matched(PGObject(button),
      [G_SIGNAL_MATCH_FUNC], 0, 0, nil, @Gtk4CV_CheckToggled, nil);
  end;
end;

{ Bitmap for a list item's icon cell. State image takes the single icon
  slot when StateImages is assigned and StateIndex is valid — the same
  semantics as qt5 (Qt items have one icon slot; ItemSetStateImage sets it
  and ItemSetImage preserves it while StateIndex >= 0). Falls back to the
  normal item image, or nil (hide) when neither applies. }
function Gtk4LVItemImageBitmap(AView: TGtk4ListView; AItem: TListItem): TBitmap;
begin
  Result := nil;
  if (AView = nil) or (AItem = nil) then Exit;
  if Assigned(AView.StateImages) and (AItem.StateIndex >= 0) and
     (AItem.StateIndex < AView.StateImages.Count) and
     (AView.StateImages[AItem.StateIndex] <> nil) then
    Exit(TBitmap(AView.StateImages[AItem.StateIndex]));
  if Assigned(AView.Images) and (AItem.ImageIndex >= 0) and
     (AItem.ImageIndex < AView.Images.Count) and
     (AView.Images[AItem.ImageIndex] <> nil) then
    Result := TBitmap(AView.Images[AItem.ImageIndex]);
end;

{ The bitmap of a column view cell: column 0 shows the image of the item (or
  its state image), any other column the image of its sub item
  (TListItem.SubItemImages), out of the same image list. }
function Gtk4LVCellImageBitmap(AView: TGtk4ListView; AItem: TListItem;
  AColumn: Integer): TBitmap;
var
  Idx: Integer;
begin
  if AColumn <= 0 then
    Exit(Gtk4LVItemImageBitmap(AView, AItem));
  Result := nil;
  if (AView = nil) or (AItem = nil) or not Assigned(AView.Images) then Exit;
  if AColumn - 1 >= AItem.SubItems.Count then Exit;
  Idx := AItem.SubItemImages[AColumn - 1];
  if (Idx >= 0) and (Idx < AView.Images.Count) and (AView.Images[Idx] <> nil) then
    Result := TBitmap(AView.Images[Idx]);
end;

procedure Gtk4CV_FactorySetup({%H-}factory: PGtkSignalListItemFactory;
  listitem: PGtkListItem; {%H-}user_data: gpointer); cdecl;
var
  Box: PGtkWidget;
  CheckBtn: PGtkWidget;
  Image: PGtkWidget;
  ALabel: PGtkWidget;
  CssProvider: PGtkCssProvider;
begin
  Box := PGtkWidget(TGtkBox.new(GTK_ORIENTATION_HORIZONTAL, 4));

  { Checkbox — hidden by default, shown in Bind when FCheckboxes = True }
  CheckBtn := PGtkWidget(gtk_check_button_new);
  CheckBtn^.hide;
  gtk4_box_append(PGtkBox(Box), CheckBtn);
  g_object_set_data(PGObject(Box), 'lcl-check-button', CheckBtn);
  g_signal_connect_data(PGObject(CheckBtn), 'toggled',
    TGCallback(@Gtk4CV_CheckToggled), nil, nil, G_CONNECT_DEFAULT);

  Image := PGtkWidget(TGtkImage.new);
  Image^.hide; { show only when image is assigned }
  ALabel := PGtkWidget(TGtkLabel.new(nil));
  ALabel^.set_halign(GTK_ALIGN_START);
  ALabel^.set_hexpand(True);
  { Ellipsize so the label's minimum width is small (~"..."), preventing
    negative width allocation when the column is narrower than the
    combined intrinsic widths of CheckBtn + Image + Label + spacing. }
  PGtkLabel(ALabel)^.set_ellipsize(PANGO_ELLIPSIZE_END);
  gtk4_box_append(PGtkBox(Box), Image);
  gtk4_box_append(PGtkBox(Box), ALabel);

  { Row coloring: create per-cell CssProvider.
    g_object_set_data_full with g_object_unref ensures the initial ref from
    gtk_css_provider_new is released when Box is destroyed. add_provider holds
    its own ref so the provider stays alive while the style context exists. }
  CssProvider := gtk_css_provider_new;
  Box^.get_style_context^.add_provider(
    PGtkStyleProvider(CssProvider), GTK_STYLE_PROVIDER_PRIORITY_APPLICATION);
  g_object_set_data_full(PGObject(Box), 'lcl-css-provider', CssProvider,
    TGDestroyNotify(@g_object_unref));

  gtk4_list_item_set_child(listitem, Box);
end;

procedure Gtk4CV_FactoryBind({%H-}factory: PGtkSignalListItemFactory;
  listitem: PGtkListItem; user_data: gpointer); cdecl;
var
  Data: PColumnFactoryData;
  Position: guint;
  Box: PGtkWidget;
  CheckBtn, Image, LabelW: PGtkWidget;
  ALclItem: TListItem;
  LV: TCustomListView;
  S: String;
  ABmp: TBitmap;
  APixbuf: PGdkPixbuf;
  { IntfCustomDraw }
  CssProvider: PGtkCssProvider;
  TmpDC, OldDC: HDC;
  LVTarget: TCustomDrawTarget;
  LVState: TCustomDrawState;
  DefaultBrushColor, NewBrushColor: TColor;
  CssStr: String;
  C: TColorRef;
  { CustomDraw icon rendering }
  IconW, IconH: Integer;
  IconRect: TRect;
  DrawY: Integer;
  IconSurface: Pcairo_surface_t;
  cr: Pcairo_t;
begin
  Data := PColumnFactoryData(user_data);
  if Data = nil then Exit;
  { GTK 4.6: a column view cell is itself a list item widget, and both the
    cell and its row run "list.select-item" when the button is released
    (gtklistitemwidget.c click_gesture_released), so Ctrl+click toggled the
    row twice and multi-selection could not be built up with the mouse.
    Leave selecting to the row. GTK resets the flag on every rebind. }
  gtk4_list_item_set_selectable(listitem, False);
  Position := gtk4_list_item_get_position(listitem);
  Box := gtk4_list_item_get_child(listitem);
  if Box = nil then Exit;

  LV := TCustomListView(Data^.ListView.LCLObject);
  if LV = nil then Exit;

  if Integer(Position) >= LV.Items.Count then Exit;
  ALclItem := LV.Items[Position];

  { Box children: CheckBtn(0) → Image(1) → Label(2) }
  CheckBtn := gtk4_widget_get_first_child(Box);
  Image := gtk4_widget_get_next_sibling(CheckBtn);
  LabelW := gtk4_widget_get_last_child(Box);

  { Set text }
  if Data^.ColumnIndex = 0 then
    S := ALclItem.Caption
  else if Data^.ColumnIndex - 1 < ALclItem.SubItems.Count then
    S := ALclItem.SubItems[Data^.ColumnIndex - 1]
  else
    S := '';
  PGtkLabel(LabelW)^.set_text(PgChar(S));

  { Checkbox binding (first column only) }
  if CheckBtn <> nil then
  begin
    g_object_set_data(PGObject(Box), 'lcl-list-view', Data^.ListView);
    g_object_set_data(PGObject(Box), 'lcl-item-position', gpointer(PtrUInt(Position)));
    { column + 1, so that a box that was never bound (no data) is not taken
      for the first column }
    g_object_set_data(PGObject(Box), 'lcl-column', gpointer(PtrUInt(Data^.ColumnIndex + 1)));
    if Data^.ListView.FCheckboxes and (Data^.ColumnIndex = 0) then
    begin
      { Block signal to avoid feedback loop during programmatic set }
      g_signal_handlers_block_matched(PGObject(CheckBtn),
        [G_SIGNAL_MATCH_FUNC], 0, 0, nil, @Gtk4CV_CheckToggled, nil);
      gtk4_check_button_set_active(PGtkCheckButton(CheckBtn), ALclItem.Checked);
      g_signal_handlers_unblock_matched(PGObject(CheckBtn),
        [G_SIGNAL_MATCH_FUNC], 0, 0, nil, @Gtk4CV_CheckToggled, nil);
      CheckBtn^.show;
    end else
      CheckBtn^.hide;
  end;

  { Set image — in the first column the state image takes the slot when set
    (qt5 semantics, see Gtk4LVItemImageBitmap); the other columns show the
    image of their sub item }
  ABmp := Gtk4LVCellImageBitmap(Data^.ListView, ALclItem, Data^.ColumnIndex);
  if (Image <> nil) and (ABmp <> nil) then
  begin
    APixbuf := Gtk4BitmapToPixbuf(ABmp);
    if APixbuf <> nil then
    begin
      PGtkImage(Image)^.set_from_pixbuf(APixbuf);
      { a GtkImage draws at the icon size (16) unless it is told the size }
      PGtkImage(Image)^.set_pixel_size(Max(ABmp.Width, ABmp.Height));
      g_object_unref(APixbuf);
      Image^.show;
    end else
      Image^.hide;
  end
  else if (Data^.ColumnIndex = 0) and (Image <> nil) and
          Gtk4CV_HasCustomDraw(LV) then
  begin
    { CustomDraw icon rendering: OnCustomDrawItem draws icons via
      TPaletteComponent.Images etc. Capture the drawing on a small
      cairo image surface, then convert to GdkPixbuf for the GtkImage. }
    IconW := 24; IconH := 24;
    if Assigned(TCustomListViewAccess(LV).SmallImages) then
    begin
      IconW := TCustomListViewAccess(LV).SmallImages.Width;
      IconH := TCustomListViewAccess(LV).SmallImages.Height;
    end;
    { Get the rect that the CustomDraw handler will use via Item.DisplayRect(drIcon).
      Translate our cairo context so the handler's drawing maps to (0,0) on the surface. }
    IconRect := ALclItem.DisplayRect(drIcon);
    if (IconRect.Right <= IconRect.Left) or (IconRect.Bottom <= IconRect.Top) then
      IconRect := Rect(0, 0, IconW, IconH);
    DrawY := IconRect.Top + (IconRect.Bottom - IconRect.Top - IconH) div 2;

    IconSurface := cairo_image_surface_create(CAIRO_FORMAT_ARGB32, IconW, IconH);
    cr := cairo_create(IconSurface);
    cairo_translate(cr, Double(-IconRect.Left), Double(-DrawY));

    TmpDC := GTK4WidgetSet.CreateDCForWidget(nil, nil, cr);
    OldDC := TCustomListViewAccess(LV).Canvas.Handle;
    TCustomListViewAccess(LV).Canvas.Handle := TmpDC;
    try
      TCustomListViewAccess(LV).IntfCustomDraw(
        dtItem, cdPrePaint, Integer(Position), 0, [], nil);
    finally
      TCustomListViewAccess(LV).Canvas.Handle := OldDC;
      GTK4WidgetSet.ReleaseDC(0, TmpDC);
    end;
    cairo_destroy(cr);

    cairo_surface_flush(IconSurface);
    APixbuf := gdk_pixbuf_get_from_surface(IconSurface, 0, 0, IconW, IconH);
    cairo_surface_destroy(IconSurface);
    if APixbuf <> nil then
    begin
      PGtkImage(Image)^.set_from_pixbuf(APixbuf);
      { the icon size, as before: a reused cell may carry the size of a bitmap }
      PGtkImage(Image)^.set_pixel_size(-1);
      g_object_unref(APixbuf);
      Image^.show;
    end else
      Image^.hide;
  end
  else if Image <> nil then
    Image^.hide;

  { IntfCustomDraw row coloring — apply background via per-cell CssProvider }
  if Gtk4CV_HasCustomDraw(LV) then
  begin
    CssProvider := PGtkCssProvider(g_object_get_data(PGObject(Box), 'lcl-css-provider'));
    if CssProvider <> nil then
    begin
      TmpDC := GTK4WidgetSet.CreateDCForWidget(PGtkWidget(nil), nil, nil);
      OldDC := TCustomListViewAccess(LV).Canvas.Handle;
      TCustomListViewAccess(LV).Canvas.Handle := TmpDC;
      try
        if Data^.ColumnIndex = 0 then
          LVTarget := dtItem
        else
          LVTarget := dtSubItem;
        LVState := [];
        if gtk4_selection_model_is_selected(
          PGtkSelectionModel(Data^.ListView.SelectionModel), Position) then
          Include(LVState, cdsSelected);

        DefaultBrushColor := TGtk4DeviceContext(TmpDC).CurrentBrush.Color;

        TCustomListViewAccess(LV).IntfCustomDraw(
          LVTarget, cdPrePaint, Integer(Position), Data^.ColumnIndex, LVState, nil);

        NewBrushColor := TGtk4DeviceContext(TmpDC).CurrentBrush.Color;
        if NewBrushColor <> DefaultBrushColor then
        begin
          C := ColorToRGB(NewBrushColor);
          CssStr := Format('* { background-color: #%.2x%.2x%.2x; }',
            [Red(C), Green(C), Blue(C)]);
          gtk_css_provider_load_from_data(CssProvider, PgChar(CssStr), -1, nil);
        end else
          gtk_css_provider_load_from_data(CssProvider, PgChar('* {}'), -1, nil);
      finally
        TCustomListViewAccess(LV).Canvas.Handle := OldDC;
        GTK4WidgetSet.ReleaseDC(0, TmpDC);
      end;
    end;
  end;
end;

procedure Gtk4CV_FactoryUnbind({%H-}factory: PGtkSignalListItemFactory;
  listitem: PGtkListItem; {%H-}user_data: gpointer); cdecl;
var
  Box: PGtkWidget;
  CssProvider: PGtkCssProvider;
begin
  Box := gtk4_list_item_get_child(listitem);
  if Box = nil then Exit;
  { Reset CSS to avoid stale styles on recycled items }
  CssProvider := PGtkCssProvider(g_object_get_data(PGObject(Box), 'lcl-css-provider'));
  if CssProvider <> nil then
    gtk_css_provider_load_from_data(CssProvider, PgChar('* {}'), -1, nil);
end;

procedure Gtk4CV_SelectionChanged({%H-}model: PGtkSelectionModel;
  position: guint; n_items: guint; user_data: gpointer); cdecl;
var
  Msg: TLMNotify;
  NM: TNMListView;
  Widget: TGtk4ListView;
  i: guint;
  Old: Pointer;
  IsSel, WasSel: Boolean;
begin
  Widget := TGtk4ListView(user_data);
  if (Widget = nil) or not Gtk4IsLiveWidgetPointer(user_data) then Exit;
  if Widget.InUpdate then
  begin
    { a change made by the LCL itself or by a rebind restoring the selection:
      nothing to report, but it is what the LCL knows from now on }
    Widget.SyncSelShadow;
    Exit;
  end;
  { Design mode: clicking a row changes the native selection; do not report it
    or the design-time selection state would be corrupted. The designer owns
    the click (selecting the list control itself). }
  if Assigned(Widget.LCLObject) and
     (csDesigning in Widget.LCLObject.ComponentState) then
  begin
    Widget.SyncSelShadow;
    Exit;
  end;

  { the user selected: GTK's focus row went along }
  Widget.FKeyRow := -1;
  Widget.FKeyRowValid := True;

  { The signal names a range that MAY have changed. Report only the rows whose
    state differs from what the LCL was last told, with the old state filled
    in: the LCL ignores a notification whose old and new state are equal, so a
    deselection sent with uOldState = 0 never reached OnSelectItem. }
  Old := Widget.FSelShadow;   { taken over: nested suppressed changes replace the field }
  Widget.FSelShadow := nil;
  Widget.BeginUpdate;
  for i := 0 to n_items - 1 do
  begin
    { a handler may have removed rows }
    if (position + i) >= g_list_model_get_n_items(PGListModel(model)) then Break;
    if (Widget.LCLObject = nil) or
       (Integer(position + i) >= TCustomListView(Widget.LCLObject).Items.Count) then Break;
    IsSel := gtk4_selection_model_is_selected(model, position + i);
    WasSel := (Old <> nil) and gtk4_bitset_contains(Old, position + i);
    if IsSel = WasSel then Continue;
    FillChar(Msg{%H-}, SizeOf(Msg), 0);
    Msg.Msg := CN_NOTIFY;
    FillChar(NM{%H-}, SizeOf(NM), 0);
    NM.hdr.hwndfrom := HWND(Widget);
    NM.hdr.code := LVN_ITEMCHANGED;
    NM.iItem := Integer(position + i);
    NM.iSubItem := 0;
    NM.uChanged := LVIF_STATE;
    if IsSel then
      NM.uNewState := LVIS_SELECTED
    else
      NM.uOldState := LVIS_SELECTED;
    Msg.NMHdr := @NM.hdr;
    Widget.DeliverMessage(Msg);
    { OnSelectItem / OnChange are user code: the list view may be gone }
    if not Gtk4IsLiveWidgetPointer(user_data) then
    begin
      if Old <> nil then gtk4_bitset_unref(Old);
      Exit;
    end;
  end;
  if Old <> nil then gtk4_bitset_unref(Old);
  Widget.EndUpdate;
  { EndUpdate may flush a deferred rebind, which runs custom-draw handlers }
  if not Gtk4IsLiveWidgetPointer(user_data) then Exit;
  if Widget.IsWidgetOk then
    Widget.SyncSelShadow;
end;

{ items-changed of the selection model (rows inserted/removed/replaced): the
  positions of the remembered selection are stale. GtkSingleSelection and
  GtkMultiSelection adjust their selection silently here (no
  selection-changed), which is what the LCL expects for structural changes. }
procedure Gtk4CV_ModelItemsChanged({%H-}model: PGListModel; {%H-}position: guint;
  {%H-}removed: guint; {%H-}added: guint; user_data: gpointer); cdecl;
begin
  if (user_data = nil) or not Gtk4IsLiveWidgetPointer(user_data) then Exit;
  TGtk4ListView(user_data).SyncSelShadow;
end;

procedure Gtk4CV_FactoryDataDestroy(data: gpointer; {%H-}closure: PGClosure); cdecl;
begin
  if data <> nil then
    Dispose(PColumnFactoryData(data));
end;

{ ---- GtkColumnView OwnerDraw factory callbacks ---- }

procedure Gtk4CV_ItemDrawFunc({%H-}drawing_area: PGtkDrawingArea;
  cr: Pcairo_t; width: gint; height: gint; user_data: gpointer); cdecl;
var
  Data: PColumnFactoryData;
  Msg: TLMDrawListItem;
  Position: Integer;
  State: TOwnerDrawState;
  IsSelected: Boolean;
  Walk: PGtkWidget;
  Depth: Integer;
begin
  Data := PColumnFactoryData(user_data);
  if (Data = nil) or (Data^.ListView = nil) then Exit;
  Position := Integer({%H-}PtrUInt(g_object_get_data(
    PGObject(drawing_area), 'lcl-item-position')));
  IsSelected := Boolean({%H-}PtrUInt(g_object_get_data(
    PGObject(drawing_area), 'lcl-item-selected')));

  State := [odBackgroundPainted];
  if IsSelected then Include(State, odSelected);
  { odDisabled / odFocused as on qt5 (see Gtk4DropDownItemDrawFunc) }
  if not gtk_widget_is_sensitive(PGtkWidget(drawing_area)) then
    Include(State, odDisabled)
  else
  begin
    { the focused item is the row that has the keyboard focus (an ancestor
      of the cell), selected or not }
    Walk := gtk_widget_get_parent(PGtkWidget(drawing_area));
    Depth := 0;
    while (Walk <> nil) and (Depth < 6) do
    begin
      if Walk^.has_focus then
      begin
        Include(State, odFocused);
        Break;
      end;
      Walk := gtk_widget_get_parent(Walk);
      Inc(Depth);
    end;
  end;

  FillChar(Msg{%H-}, SizeOf(Msg), 0);
  Msg.Msg := CN_DRAWITEM;
  New(Msg.DrawListItemStruct);
  try
    FillChar(Msg.DrawListItemStruct^, SizeOf(TDrawListItemStruct), 0);
    Msg.DrawListItemStruct^.ItemID := UINT(Position);
    Msg.DrawListItemStruct^.Area := Rect(0, 0, width, height);
    Msg.DrawListItemStruct^.DC := GTK4WidgetSet.CreateDCForWidget(
      PGtkWidget(drawing_area), nil, cr);
    Msg.DrawListItemStruct^.ItemState := State;
    Data^.ListView.DeliverMessage(TLMessage(Msg));
    GTK4WidgetSet.ReleaseDC(0, Msg.DrawListItemStruct^.DC);
  finally
    Dispose(Msg.DrawListItemStruct);
  end;
end;

procedure Gtk4CV_FactorySetup_OwnerDraw({%H-}factory: PGtkSignalListItemFactory;
  listitem: PGtkListItem; user_data: gpointer); cdecl;
var
  DrawArea: PGtkDrawingArea;
  Data: PColumnFactoryData;
  LV: TCustomListView;
  ItemH: Integer;
begin
  Data := PColumnFactoryData(user_data);
  if (Data = nil) or (Data^.ListView = nil) then Exit;
  LV := TCustomListView(Data^.ListView.LCLObject);
  DrawArea := PGtkDrawingArea(gtk_drawing_area_new);
  ItemH := TCustomListViewAccess(LV).DefaultItemHeight;
  if ItemH <= 0 then
    ItemH := 20;
  gtk4_drawing_area_set_content_height(DrawArea, ItemH);
  gtk4_drawing_area_set_draw_func(DrawArea,
    @Gtk4CV_ItemDrawFunc, user_data, nil);
  gtk4_list_item_set_child(listitem, PGtkWidget(DrawArea));
end;

procedure Gtk4CV_FactoryBind_OwnerDraw({%H-}factory: PGtkSignalListItemFactory;
  listitem: PGtkListItem; user_data: gpointer); cdecl;
var
  DrawArea: PGtkDrawingArea;
  Position: guint;
begin
  if user_data = nil then Exit;
  { GTK 4.6: a column view cell is itself a list item widget, and both the
    cell and its row run "list.select-item" when the button is released
    (gtklistitemwidget.c click_gesture_released), so Ctrl+click toggled the
    row twice and multi-selection could not be built up with the mouse.
    Leave selecting to the row. GTK resets the flag on every rebind. }
  gtk4_list_item_set_selectable(listitem, False);
  Position := gtk4_list_item_get_position(listitem);
  DrawArea := PGtkDrawingArea(gtk4_list_item_get_child(listitem));
  if DrawArea = nil then Exit;

  g_object_set_data(PGObject(DrawArea), 'lcl-list-view',
    PColumnFactoryData(user_data)^.ListView);
  g_object_set_data(PGObject(DrawArea), 'lcl-item-position',
    {%H-}gpointer(PtrUInt(Position)));
  g_object_set_data(PGObject(DrawArea), 'lcl-item-selected',
    {%H-}gpointer(PtrUInt(Ord(gtk4_list_item_get_selected(listitem)))));

  PGtkWidget(DrawArea)^.queue_draw;
end;

{ ---- GtkGridView factory callbacks ---- }

procedure Gtk4GV_FactorySetup_Icon({%H-}factory: PGtkSignalListItemFactory;
  listitem: PGtkListItem; {%H-}user_data: gpointer); cdecl;
var
  Box: PGtkWidget;
  Image: PGtkWidget;
  ALabel: PGtkWidget;
begin
  { Vertical box: Image on top, Label below }
  Box := PGtkWidget(TGtkBox.new(GTK_ORIENTATION_VERTICAL, 4));
  Box^.set_halign(GTK_ALIGN_CENTER);
  Image := PGtkWidget(TGtkImage.new);
  Image^.hide;
  ALabel := PGtkWidget(TGtkLabel.new(nil));
  ALabel^.set_halign(GTK_ALIGN_FILL);
  PGtkLabel(ALabel)^.set_ellipsize(PANGO_ELLIPSIZE_END);
  { The grid makes as many columns as cells of the minimum width fit (up to
    7). Without a width that minimum is an ellipsis, or one character of a
    wrapping caption, and the captions had some 18px. The same width for
    every cell also keeps the number of columns from changing with the
    captions that happen to be on screen. }
  PGtkLabel(ALabel)^.set_width_chars(10);
  PGtkLabel(ALabel)^.set_max_width_chars(14);
  gtk4_box_append(PGtkBox(Box), Image);
  gtk4_box_append(PGtkBox(Box), ALabel);
  gtk4_list_item_set_child(listitem, Box);
end;

procedure Gtk4GV_FactorySetup_SmallIcon({%H-}factory: PGtkSignalListItemFactory;
  listitem: PGtkListItem; {%H-}user_data: gpointer); cdecl;
var
  Box: PGtkWidget;
  Image: PGtkWidget;
  ALabel: PGtkWidget;
begin
  { Horizontal box: Image left, Label right }
  Box := PGtkWidget(TGtkBox.new(GTK_ORIENTATION_HORIZONTAL, 4));
  Image := PGtkWidget(TGtkImage.new);
  Image^.hide;
  ALabel := PGtkWidget(TGtkLabel.new(nil));
  ALabel^.set_halign(GTK_ALIGN_START);
  ALabel^.set_hexpand(True);
  PGtkLabel(ALabel)^.set_ellipsize(PANGO_ELLIPSIZE_END);
  gtk4_box_append(PGtkBox(Box), Image);
  gtk4_box_append(PGtkBox(Box), ALabel);
  gtk4_list_item_set_child(listitem, Box);
end;

procedure Gtk4GV_FactoryBind({%H-}factory: PGtkSignalListItemFactory;
  listitem: PGtkListItem; user_data: gpointer); cdecl;
var
  Data: PColumnFactoryData;
  Position: guint;
  Box: PGtkWidget;
  Image, LabelW: PGtkWidget;
  ALclItem: TListItem;
  LV: TCustomListView;
  ABmp: TBitmap;
  APixbuf: PGdkPixbuf;
begin
  Data := PColumnFactoryData(user_data);
  if Data = nil then Exit;
  Position := gtk4_list_item_get_position(listitem);
  Box := gtk4_list_item_get_child(listitem);
  if Box = nil then Exit;

  LV := TCustomListView(Data^.ListView.LCLObject);
  if (LV = nil) or (Integer(Position) >= LV.Items.Count) then Exit;
  ALclItem := LV.Items[Position];

  { Store position metadata for pick-based hit testing (matches ColumnView pattern) }
  g_object_set_data(PGObject(Box), 'lcl-list-view', Data^.ListView);
  g_object_set_data(PGObject(Box), 'lcl-item-position', {%H-}gpointer(PtrUInt(Position)));

  { Box children: Image(first) → Label(last) }
  Image := gtk4_widget_get_first_child(Box);
  LabelW := gtk4_widget_get_last_child(Box);

  { Set text }
  PGtkLabel(LabelW)^.set_text(PgChar(ALclItem.Caption));
  { IconOptions.WrapText (vsIcon): the caption wraps inside its cell instead
    of ending in an ellipsis. Set on every bind: cells are reused, and the
    option may change while they exist (SetProperty rebinds the rows). }
  if TCustomListViewAccess(LV).ViewStyle = vsIcon then
  begin
    if TCustomListViewAccess(LV).IconOptions.WrapText then
    begin
      PGtkLabel(LabelW)^.set_ellipsize(PANGO_ELLIPSIZE_NONE);
      PGtkLabel(LabelW)^.set_line_wrap_mode(PANGO_WRAP_WORD_CHAR);
      PGtkLabel(LabelW)^.set_line_wrap(True);
      PGtkLabel(LabelW)^.set_justify(GTK_JUSTIFY_CENTER);
    end else
    begin
      PGtkLabel(LabelW)^.set_line_wrap(False);
      PGtkLabel(LabelW)^.set_ellipsize(PANGO_ELLIPSIZE_END);
    end;
  end;

  { Set image — state image takes the slot when set (qt5 semantics,
    see Gtk4LVItemImageBitmap) }
  ABmp := Gtk4LVItemImageBitmap(Data^.ListView, ALclItem);
  if ABmp <> nil then
  begin
    APixbuf := Gtk4BitmapToPixbuf(ABmp);
    if APixbuf <> nil then
    begin
      PGtkImage(Image)^.set_from_pixbuf(APixbuf);
      { a GtkImage draws at the icon size (16) unless it is told the size }
      PGtkImage(Image)^.set_pixel_size(Max(ABmp.Width, ABmp.Height));
      g_object_unref(APixbuf);
      Image^.show;
    end else
      Image^.hide;
  end else
    Image^.hide;
end;

{ ---- GtkColumnView sort infrastructure ---- }

var
  { the column whose sorter was asked first by the compare that
    Gtk4CV_SorterChanged runs: the column object, since the index of a column
    changes when one in front of it is inserted or deleted }
  GLastSortColumn: Pointer = nil;

function Gtk4CV_ColumnSorterCompare({%H-}a: gconstpointer;
  {%H-}b: gconstpointer; user_data: gpointer): gint; cdecl;
begin
  { Record which column's sorter was invoked first: the view sorter asks its
    primary sort column first and, as the answer is "equal", the others
    after it (gtk_column_view_sorter_compare) }
  if GLastSortColumn = nil then
    GLastSortColumn := user_data;
  Result := 0; { All equal — LCL manages sort order }
end;

procedure Gtk4CV_SorterChanged(sorter: PGtkSorter;
  {%H-}change: gint; user_data: gpointer); cdecl;
var
  Widget: TGtk4ListView;
  Msg: TLMNotify;
  NM: TNMListView;
  ColIdx: Integer;
  AClicked: Pointer;
begin
  Widget := TGtk4ListView(user_data);
  if (Widget = nil) or not Gtk4IsLiveWidgetPointer(user_data) then Exit;
  if (Widget.FCentralWidget = nil) or (Widget.FColumnObjects = nil) then Exit;
  { Which column? GTK 4.6 does not say (gtk_column_view_sorter_get_primary_
    sort_column came with 4.10), and nothing sorts with this sorter - the LCL
    sorts its own items - so nobody calls the compare functions of the
    columns, which is where the column used to be noted: no click was ever
    reported. Have the view sorter compare two things: it asks the sorter of
    its primary sort column first. The functions never look at the items,
    which only have to be two different pointers. }
  { not a click: the LCL set the sort indicator (ColumnSetSortIndicator), a
    column is being deleted, or a batch is running }
  if Widget.FSettingSortColumn or Widget.InUpdate then Exit;
  { A click on a header makes its column the primary one, and a click on
    the primary one turns its order round (gtk_column_view_sorter_add_
    column): the primary column is the one that was clicked. }
  GLastSortColumn := nil;
  gtk4_sorter_compare(sorter, sorter, Widget.FCentralWidget);
  AClicked := GLastSortColumn;
  GLastSortColumn := nil;
  { not found: a column that is being deleted (ColumnDelete takes it out of
    the list first; GTK reports a change of the sort order when the column
    that is sorted by leaves the view) }
  if AClicked = nil then Exit;
  ColIdx := Widget.FColumnObjects.IndexOf(AClicked);
  if ColIdx < 0 then Exit;

  FillChar(Msg{%H-}, SizeOf(Msg), 0);
  Msg.Msg := CN_NOTIFY;
  FillChar(NM{%H-}, SizeOf(NM), 0);
  NM.hdr.hwndfrom := HWND(Widget);
  NM.hdr.code := LVN_COLUMNCLICK;
  NM.iItem := -1;
  NM.iSubItem := ColIdx;
  Msg.NMHdr := @NM.hdr;
  Widget.DeliverMessage(Msg);
end;

{ TGtk4ListView }

function Gtk4WS_ListViewItemPreSelected({%H-}selection: PGtkTreeSelection; {%H-}model: PGtkTreeModel;
  path: PGtkTreePath; path_is_currently_selected: GBoolean; AData: GPointer): GBoolean; cdecl;
begin
  if path_is_currently_selected then ;
  // this function is called *before* the item is selected
  // The result should be True to allow the Item to change selection
  Result := True;

  if (AData = nil) or TGtk4Widget(AData).InUpdate then
    exit;

  if not Assigned(TGtk4ListView(AData).FPreselectedIndices) then
    TGtk4ListView(AData).FPreselectedIndices := TFPList.Create;

  if TGtk4ListView(AData).FPreselectedIndices.IndexOf({%H-}Pointer(PtrInt(gtk_tree_path_get_indices(path)^))) = -1 then
    TGtk4ListView(AData).FPreselectedIndices.Add({%H-}Pointer(PtrInt(gtk_tree_path_get_indices(path)^)));
end;

procedure Gtk4WS_ListViewItemSelected(ASelection: PGtkTreeSelection; AData: GPointer); cdecl;
var
  AList: PGList;
  Msg: TLMNotify;
  NM: TNMListView;
  Path: PGtkTreePath;
  Indices: Integer;
  i, j: Integer;
  B: Boolean;
begin
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  if TGtk4Widget(AData).InUpdate then
    exit;
  if not Assigned(TGtk4ListView(AData).FPreselectedIndices) then
    exit;
  AList := gtk_tree_selection_get_selected_rows(ASelection, nil);
  TGtk4Widget(AData).BeginUpdate; // dissalow entering Gtk4WS_ListViewItemPreSelected
  try
    for i := 0 to TGtk4ListView(AData).FPreselectedIndices.Count - 1 do
    begin
      FillChar(Msg{%H-}, SizeOf(Msg), 0);
      Msg.Msg := CN_NOTIFY;
      FillChar(NM{%H-}, SizeOf(NM), 0);
      NM.hdr.hwndfrom := HWND(TGtk4Widget(AData));
      NM.hdr.code := LVN_ITEMCHANGED;
      NM.iItem := {%H-}PtrInt(TGtk4ListView(AData).FPreselectedIndices.Items[i]);
      NM.iSubItem := 0;
      B := False;
      for j := 0 to g_list_length(AList) - 1 do
      begin
        Path := g_list_nth_data(AList, guint(j));
        if Path <> nil then
        begin
          Indices := gtk_tree_path_get_indices(Path)^;
          B := Indices = {%H-}PtrUInt(TGtk4ListView(AData).FPreselectedIndices.Items[i]);
          if B then
            break;
        end;
      end;
      if not B then
        NM.uOldState := LVIS_SELECTED
      else
        NM.uNewState := LVIS_SELECTED;
      NM.uChanged := LVIF_STATE;
      Msg.NMHdr := @NM.hdr;
      DeliverMessage(TGtk4Widget(AData).LCLObject, Msg);
    end;
  finally
    FreeAndNil(TGtk4ListView(AData).FPreselectedIndices);
    if AList <> nil then
      g_list_free(AList);
    TGtk4Widget(AData).EndUpdate;
  end;
end;

function TGtk4ListView.CreateWidget(const Params: TCreateParams): PGtkWidget;
var
  AListView: TCustomListView;
  AScrollStyle: TGtkScrollStyle;
  StringList: PGtkStringList;
  Factory: PGtkSignalListItemFactory;
  FactoryData: PColumnFactoryData;
  CVSorter: PGtkSorter;
  CVColumn: PGtkColumnViewColumn;
begin
  CheckNotifyIndex := -1;
  FImages := nil;
  FScrollX := 0;
  FScrollY := 0;
  FPreselectedIndices := nil;
  FKeyRow := -1;
  FIsColumnView := False;
  FIsGridView := False;
  FSelectionModel := nil;
  FListModel := nil;
  FColumnFactories := nil;
  FColumnObjects := nil;
  FColumnSorters := nil;
  AListView := TCustomListView(LCLObject);
  Result := PGtkWidget(gtk4_scrolled_window_new);

  if TListView(AListView).ViewStyle in [vsIcon, vsSmallIcon] then
  begin
    { GtkGridView path — replaces deprecated GtkIconView }
    FWidgetType := FWidgetType + [wtListView, wtScrollingWin];
    FIsTreeView := False;
    FIsColumnView := False;
    FIsGridView := True;

    StringList := gtk4_string_list_new(nil);
    FListModel := StringList;

    if TListView(AListView).MultiSelect then
      FSelectionModel := gtk4_multi_selection_new(PGListModel(StringList))
    else
    begin
      FSelectionModel := gtk4_single_selection_new(PGListModel(StringList));
      gtk4_single_selection_set_autoselect(FSelectionModel, False);
      gtk4_single_selection_set_can_unselect(FSelectionModel, True);
    end;

    Factory := PGtkSignalListItemFactory(gtk4_signal_list_item_factory_new);
    New(FactoryData);
    FactoryData^.ListView := Self;
    FactoryData^.ColumnIndex := 0;

    if TListView(AListView).ViewStyle = vsIcon then
      g_signal_connect_data(PGObject(Factory), 'setup',
        TGCallback(@Gtk4GV_FactorySetup_Icon), FactoryData, nil, G_CONNECT_DEFAULT)
    else
      g_signal_connect_data(PGObject(Factory), 'setup',
        TGCallback(@Gtk4GV_FactorySetup_SmallIcon), FactoryData, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(PGObject(Factory), 'bind',
      TGCallback(@Gtk4GV_FactoryBind), FactoryData, @Gtk4CV_FactoryDataDestroy, G_CONNECT_DEFAULT);

    FCentralWidget := gtk4_grid_view_new(
      PGtkSelectionModel(FSelectionModel), PGtkListItemFactory(Factory));

    if TListView(AListView).MultiSelect then
      gtk4_grid_view_set_enable_rubberband(PGtkGridView(FCentralWidget), True);

    FCentralWidget^.show;
    gtk4_scrolled_window_set_child(PGtkScrolledWindow(Result), FCentralWidget);

    AScrollStyle := Gtk4TranslateScrollStyle(TListView(AListView).ScrollBars);
    PGtkScrolledWindow(Result)^.set_policy(AScrollStyle.Horizontal, AScrollStyle.Vertical);
    PGtkScrolledWindow(Result)^.set_overlay_scrolling(False);
    PGtkScrolledWindow(Result)^.set_kinetic_scrolling(False);
    { Keep the scrolled window's preferred size bounded (see preferredSize): do
      NOT let the ColumnView's/TreeView's all-rows natural size propagate up, so
      an autosizing parent can't inflate the list to fit every row. }
    PGtkScrolledWindow(Result)^.set_propagate_natural_width(False);
    PGtkScrolledWindow(Result)^.set_propagate_natural_height(False);
    PGtkScrolledWindow(Result)^.get_vscrollbar^.set_can_focus(False);
    PGtkScrolledWindow(Result)^.get_hscrollbar^.set_can_focus(False);
    FCentralWidget^.set_can_focus(True);
    gtk4_widget_set_focusable(FCentralWidget, True);

    g_signal_connect_data(PGObject(FSelectionModel), 'selection-changed',
      TGCallback(@Gtk4CV_SelectionChanged), Self, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(PGObject(FSelectionModel), 'items-changed',
      TGCallback(@Gtk4CV_ModelItemsChanged), Self, nil, G_CONNECT_DEFAULT);
  end
  else
  begin
    { GtkColumnView path — new for vsReport/vsList }
    FWidgetType := FWidgetType + [wtListView, wtScrollingWin];
    FIsTreeView := True;  { WS layer compat: "not icon view" }
    FIsColumnView := True;

    StringList := gtk4_string_list_new(nil);
    FListModel := StringList;

    if TListView(AListView).MultiSelect then
      FSelectionModel := gtk4_multi_selection_new(PGListModel(StringList))
    else
    begin
      FSelectionModel := gtk4_single_selection_new(PGListModel(StringList));
      gtk4_single_selection_set_autoselect(FSelectionModel, False);
      gtk4_single_selection_set_can_unselect(FSelectionModel, True);
    end;

    FCentralWidget := PGtkWidget(gtk4_column_view_new(
      PGtkSelectionModel(FSelectionModel)));

    FColumnFactories := TFPList.Create;
    FColumnObjects := TFPList.Create;
    FColumnSorters := TFPList.Create;

    { vsList: the captions only, in one column without a header row (qt5).
      The LCL inserts its columns after this; until it does, and when it has
      none, a column of the widgetset shows the captions. }
    UpdateListColumns(TListView(AListView).ViewStyle = vsList);

    { Sorter "changed" signal — fires on column header click }
    CVSorter := gtk4_column_view_get_sorter(PGtkColumnView(FCentralWidget));
    if CVSorter <> nil then
      g_signal_connect_data(PGObject(CVSorter), 'changed',
        TGCallback(@Gtk4CV_SorterChanged), Self, nil, G_CONNECT_DEFAULT);

    { Grid lines — set via SetProperties called by LCL after handle creation }

    { Headers visibility for vsList }
    if TListView(AListView).ViewStyle = vsList then
      SetHeaderVisible(False);

    FCentralWidget^.show;
    gtk4_scrolled_window_set_child(PGtkScrolledWindow(Result), FCentralWidget);

    AScrollStyle := Gtk4TranslateScrollStyle(TListView(AListView).ScrollBars);
    PGtkScrolledWindow(Result)^.set_policy(AScrollStyle.Horizontal, AScrollStyle.Vertical);
    PGtkScrolledWindow(Result)^.set_overlay_scrolling(False);
    PGtkScrolledWindow(Result)^.set_kinetic_scrolling(False);
    { Keep the scrolled window's preferred size bounded (see preferredSize): do
      NOT let the ColumnView's/TreeView's all-rows natural size propagate up, so
      an autosizing parent can't inflate the list to fit every row. }
    PGtkScrolledWindow(Result)^.set_propagate_natural_width(False);
    PGtkScrolledWindow(Result)^.set_propagate_natural_height(False);
    PGtkScrolledWindow(Result)^.get_vscrollbar^.set_can_focus(False);
    PGtkScrolledWindow(Result)^.get_hscrollbar^.set_can_focus(False);
    FCentralWidget^.set_can_focus(True);
    gtk4_widget_set_focusable(FCentralWidget, True);

    { Selection changed signal }
    g_signal_connect_data(PGObject(FSelectionModel), 'selection-changed',
      TGCallback(@Gtk4CV_SelectionChanged), Self, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(PGObject(FSelectionModel), 'items-changed',
      TGCallback(@Gtk4CV_ModelItemsChanged), Self, nil, G_CONNECT_DEFAULT);
  end;
end;

{ selection_changed: removed — was dead code for old GtkIconView path.
  All selection handling now uses Gtk4CV_SelectionChanged callback. }

{ no text: character keys come as key presses, see TGtk4Button }
function TGtk4ListView.KeyControllerUsesIM: Boolean;
begin
  Result := False;
end;

function gtk4_list_view_get_type: TGType; cdecl;
  external LazGtk4_library name 'gtk_list_view_get_type';

{ the GTK list with the rows: the list inside a GtkColumnView, or the grid }
function TGtk4ListView.RowList: PGtkWidget;
begin
  Result := nil;
  if not IsWidgetOK or (FCentralWidget = nil) then Exit;
  if FIsGridView then
    Result := FCentralWidget
  else if FIsColumnView then
  begin
    { the header row comes first }
    Result := gtk4_widget_get_first_child(FCentralWidget);
    while (Result <> nil) and
      not g_type_check_instance_is_a(PGTypeInstance(Result), gtk4_list_view_get_type) do
      Result := gtk4_widget_get_next_sibling(Result);
  end;
end;

{ The focus goes to the list with the rows, not to the GtkColumnView around
  it: that one has no key bindings. }
procedure TGtk4ListView.SetFocus;
var
  List: PGtkWidget;
begin
  List := RowList;
  if (List = nil) or (List = FCentralWidget) or not List^.can_focus then
  begin
    inherited SetFocus;
    Exit;
  end;
  Gtk4GrabFocusForLCL(List);
end;

{ H7: the list moves its selection by the arrow keys }
function TGtk4ListView.ArrowKeysNative: Boolean;
begin
  Result := True;
end;

function TGtk4ListView.HasKeyCapture: Boolean;
begin
  Result := True;
end;

{ the keys the rows, and the list inside the GtkColumnView, take before the
  key controller of the control }
function TGtk4ListView.WantsKeyAtCapture(keyval: guint; state: TGdkModifierType): Boolean;
begin
  Result := False;
  if GDK_MOD1_MASK in state then Exit;
  case keyval of
    GDK_KEY_space, GDK_KEY_KP_Space: Result := True;
    GDK_KEY_Up, GDK_KEY_KP_Up, GDK_KEY_Down, GDK_KEY_KP_Down,
    GDK_KEY_Left, GDK_KEY_KP_Left, GDK_KEY_Right, GDK_KEY_KP_Right,
    GDK_KEY_Page_Up, GDK_KEY_KP_Page_Up, GDK_KEY_Page_Down, GDK_KEY_KP_Page_Down,
    GDK_KEY_Home, GDK_KEY_KP_Home, GDK_KEY_End, GDK_KEY_KP_End,
    { select all, unselect all }
    GDK_KEY_a, GDK_KEY_slash, GDK_KEY_backslash:
      Result := FIsColumnView and ((GDK_CONTROL_MASK in state)
        or not ((keyval = GDK_KEY_a) or (keyval = GDK_KEY_slash) or (keyval = GDK_KEY_backslash)));
  end;
end;

{ H7: the arrow keys start from the selected item, see Gtk4ListKeyFromRow }
function TGtk4ListView.KeyLeftByLCL(AVK: Word; state: TGdkModifierType): Boolean;
var
  List: PGtkWidget;
  ABitset: PGtkBitset;
  Idx, FocusRow: Integer;
  Multi: Boolean;
begin
  Result := False;
  if not (AVK in [VK_UP, VK_DOWN, VK_PRIOR, VK_NEXT, VK_LEFT, VK_RIGHT, VK_HOME, VK_END]) then Exit;
  if state * [GDK_MOD1_MASK, GDK_SUPER_MASK, GDK_HYPER_MASK, GDK_META_MASK] <> [] then Exit;
  List := RowList;
  if (List = nil) or not List^.get_mapped then Exit;
  { Left and Right do not change the row (qt5); GTK would go to the first one }
  if FIsColumnView and (AVK in [VK_LEFT, VK_RIGHT]) then Exit(True);
  if g_list_model_get_n_items(PGListModel(FListModel)) = 0 then Exit;
  Multi := g_type_check_instance_is_a(PGTypeInstance(FSelectionModel), gtk4_multi_selection_get_type);
  FocusRow := Gtk4ListRowPosition(gtk4_widget_get_focus_child(List));
  Idx := FKeyRow;
  FKeyRow := -1;
  if (Idx < 0) or (Idx >= Integer(g_list_model_get_n_items(PGListModel(FListModel)))) then
  begin
    Idx := -1;
    ABitset := gtk4_selection_model_get_selection(PGtkSelectionModel(FSelectionModel));
    if ABitset <> nil then
    begin
      if (FocusRow >= 0) and gtk4_bitset_contains(ABitset, guint(FocusRow)) then
        Idx := FocusRow
      else if gtk4_bitset_get_size(ABitset) > 0 then
        Idx := Integer(gtk4_bitset_get_nth(ABitset, 0));
      gtk4_bitset_unref(ABitset);
    end;
  end;
  if FIsColumnView and Gtk4ListKeyFocusGone(List, Idx,
     Integer(g_list_model_get_n_items(PGListModel(FListModel))), AVK) then Exit(True);
  { nothing selected and nothing to start from: the key does nothing in qt5 }
  if (Idx < 0) and (FocusRow < 0) then Exit(True);
  if (FocusRow >= 0) and ((FocusRow = Idx) or (Idx < 0) or FKeyRowValid) then
  begin
    FKeyRowValid := True;
    Exit;
  end;
  FKeyRowValid := True;
  Result := Gtk4ListKeyFromRow(Self, List, Idx, Multi, AVK, state);
end;

{ H11: the model only counts the rows, the texts are the captions }
function TGtk4ListView.TypeAheadText(AModel: Pointer; APos: guint): string;
var
  AItems: TListItems;
begin
  Result := '';
  AItems := TCustomListView(LCLObject).Items;
  if Integer(APos) < AItems.Count then
    Result := AItems[Integer(APos)].Caption;
end;

function TGtk4ListView.TypeAheadKey(keyval: guint; state: TGdkModifierType): Boolean;
var
  Cur, Found: guint;
  List: PGtkWidget;
  ABitset: PGtkBitset;
  FocusRow: Integer;
begin
  Result := False;
  List := RowList;
  if (List = nil) or not List^.get_mapped then Exit;
  { the items of an OwnerData list are asked for one by one, and qt5 has no
    texts to search there }
  if TListView(LCLObject).OwnerData then Exit;
  Cur := GTK_INVALID_LIST_POSITION;
  ABitset := gtk4_selection_model_get_selection(PGtkSelectionModel(FSelectionModel));
  if ABitset <> nil then
  begin
    { of several selected rows the one the user is on }
    FocusRow := Gtk4ListRowPosition(gtk4_widget_get_focus_child(List));
    if (FocusRow >= 0) and gtk4_bitset_contains(ABitset, guint(FocusRow)) then
      Cur := guint(FocusRow)
    else if gtk4_bitset_get_size(ABitset) > 0 then
      Cur := gtk4_bitset_get_nth(ABitset, 0);
    gtk4_bitset_unref(ABitset);
  end;
  Result := TypeAheadFind(FListModel, Cur, keyval, state, Found);
  if not Result or (Found = GTK_INVALID_LIST_POSITION) or (Found = Cur) then Exit;
  FKeyRow := -1;
  FKeyRowValid := True;
  { runs user code: nothing of Self after it }
  Gtk4ListFocusRow(List, Found);
end;

procedure TGtk4ListView.RightPressSelect(X, Y: Integer);
var
  List: PGtkWidget;
  lx, ly: Double;
begin
  List := RowList;
  if (List = nil) or not gtk4_widget_translate_coordinates(GetClientOriginWidget, List,
    X, Y, @lx, @ly) then Exit;
  Gtk4ListRightPress(List, FSelectionModel,
    g_type_check_instance_is_a(PGTypeInstance(FSelectionModel), gtk4_multi_selection_get_type),
    Round(lx), Round(ly));
  if Gtk4IsLiveWidgetPointer(Self) then
  begin
    FKeyRow := -1;
    FKeyRowValid := False;
  end;
end;

{ H8: a GtkColumnView or GtkGridView takes no children of ours. The LCL has
  one, the edit for the captions (TCustomListView.ShowEditor); it goes into
  the GtkFixed the list itself is in, above the list. }
function TGtk4ListView.ChildPos(ALeft, ATop: Integer; out AFixed: PGtkWidget;
  out APos: TPoint): Boolean;
var
  dx, dy: Double;
begin
  Result := False;
  AFixed := nil;
  APos := Point(0, 0);
  if not IsWidgetOK then Exit;
  AFixed := FWidget^.get_parent;
  if (AFixed = nil) or not Gtk4IsFixed(AFixed) then Exit;
  dx := 0;
  dy := 0;
  if not gtk4_widget_translate_coordinates(GetClientOriginWidget, AFixed, 0, 0, @dx, @dy) then Exit;
  APos := Point(Round(dx) + ALeft, Round(dy) + ATop);
  Result := True;
end;

procedure TGtk4ListView.AddChild(AWidget: PGtkWidget; const ALeft, ATop: Integer);
var
  AFixed: PGtkWidget;
  P: TPoint;
begin
  if ChildPos(ALeft, ATop, AFixed, P) then
    gtk4_fixed_put(PGtkFixed(AFixed), AWidget, P.X, P.Y);
end;

procedure TGtk4ListView.MoveChild(AWidget: PGtkWidget; ALeft, ATop: Integer);
var
  AFixed: PGtkWidget;
  P: TPoint;
begin
  if not ChildPos(ALeft, ATop, AFixed, P) then Exit;
  if AWidget^.get_parent = AFixed then
    gtk4_fixed_move(PGtkFixed(AFixed), AWidget, P.X, P.Y)
  else if AWidget^.get_parent = nil then
    gtk4_fixed_put(PGtkFixed(AFixed), AWidget, P.X, P.Y)
  else if Gtk4IsFixed(AWidget^.get_parent) then
  begin
    { the list got another parent since }
    g_object_ref(PGObject(AWidget));
    gtk4_fixed_remove(PGtkFixed(AWidget^.get_parent), AWidget);
    gtk4_fixed_put(PGtkFixed(AFixed), AWidget, P.X, P.Y);
    g_object_unref(PGObject(AWidget));
  end;
end;

function TGtk4ListView.EatArrowKeys(const AKey: Word): Boolean;
begin
  Result := False;
end;

procedure TGtk4ListView.DetachEvents;
var
  CVSorter: Pointer;
begin
  { Disconnect signals on FSelectionModel (not FWidget) }
  if FSelectionModel <> nil then
    g_signal_handlers_disconnect_matched(PGObject(FSelectionModel),
      [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
  { Disconnect ColumnView sorter 'changed' signal }
  if FIsColumnView and (FCentralWidget <> nil) and Gtk4IsWidget(FCentralWidget) then
  begin
    CVSorter := gtk4_column_view_get_sorter(PGtkColumnView(FCentralWidget));
    if CVSorter <> nil then
      g_signal_handlers_disconnect_matched(PGObject(CVSorter),
        [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
  end;
  inherited DetachEvents;
end;

destructor TGtk4ListView.Destroy;
var
  i: Integer;
begin
  ClearImages;
  FreeAndNil(FImages);
  ClearStateImages;
  FreeAndNil(FStateImages);
  FreeAndNil(FPreselectedIndices);
  if FSelShadow <> nil then
  begin
    gtk4_bitset_unref(FSelShadow);
    FSelShadow := nil;
  end;
  FreeAndNil(FColumnFactories);
  { the references of the constructors (ColumnInsert); the view, if it still
    lives, keeps its own until it goes }
  if FIsColumnView and (FColumnObjects <> nil) then
    for i := 0 to FColumnObjects.Count - 1 do
      g_object_unref(FColumnObjects[i]);
  FreeAndNil(FColumnObjects);
  FreeAndNil(FColumnSorters);
  if FListFallbackColumn <> nil then
  begin
    { the reference of its constructor (UpdateListColumns) }
    g_object_unref(FListFallbackColumn);
    FListFallbackColumn := nil;
  end;
  inherited Destroy;
end;

function TGtk4ListView.getClientRect: TRect;
begin
  if not (IsWidgetOK and FWidget^.get_realized
    and Gtk4FixedBarsClientRect(Self, gtk_widget_get_allocated_width(FWidget),
      gtk_widget_get_allocated_height(FWidget), Result)) then
    Result := inherited getClientRect;
end;

function TGtk4ListView.getHorizontalScrollbar: PGtkScrollbar;
begin
  Result := nil;
  if not IsWidgetOk then
    exit;
  Result := PGtkScrollBar(PGtkScrolledWindow(Widget)^.get_hscrollbar);
end;

function TGtk4ListView.getVerticalScrollbar: PGtkScrollbar;
begin
  Result := nil;
  if not IsWidgetOk then
    exit;
  Result := PGtkScrollBar(PGtkScrolledWindow(Widget)^.get_vscrollbar);
end;

function TGtk4ListView.GetScrolledWindow: PGtkScrolledWindow;
begin
  if IsWidgetOK then
    Result := PGtkScrolledWindow(Widget)
  else
    Result := nil;
end;

procedure TGtk4ListView.ClearImages;
var
  i: Integer;
begin
  if Assigned(FImages) then
  begin
    for i := FImages.Count - 1 downto 0 do
      if FImages[i] <> nil then
        TGtk4Object(FImages[i]).Free;
    FImages.Clear;
  end;
end;

procedure TGtk4ListView.ClearStateImages;
var
  i: Integer;
begin
  if Assigned(FStateImages) then
  begin
    for i := FStateImages.Count - 1 downto 0 do
      if FStateImages[i] <> nil then
        TObject(FStateImages[i]).Free;
    FStateImages.Clear;
  end;
end;

procedure TGtk4ListView.ColumnDelete(AIndex: Integer);
var
  AColumn: PGtkTreeViewColumn;
  CVColumn: PGtkColumnViewColumn;
  WasSetting: Boolean;
begin
  if not IsWidgetOK then Exit;
  if FIsColumnView then
  begin
    if (AIndex >= 0) and (AIndex < FColumnObjects.Count) then
    begin
      CVColumn := PGtkColumnViewColumn(FColumnObjects[AIndex]);
      { out of our lists first: removing the column that the view is sorted
        by makes GTK report a change of the sort order from inside
        remove_column (Gtk4CV_SorterChanged), and the LCL has no such column
        any more }
      FColumnObjects.Delete(AIndex);
      FColumnFactories.Delete(AIndex);
      if (FColumnSorters <> nil) and (AIndex < FColumnSorters.Count) then
        FColumnSorters.Delete(AIndex);
      { the view goes on to the column it was sorted by before: not a click }
      WasSetting := FSettingSortColumn;
      FSettingSortColumn := True;
      try
        gtk4_column_view_remove_column(PGtkColumnView(FCentralWidget), CVColumn);
      finally
        FSettingSortColumn := WasSetting;
      end;
      { the reference of its constructor (ColumnInsert); the view has dropped
        its own }
      g_object_unref(CVColumn);
      if AIndex < FColumnObjects.Count then
        RenumberColumnFactories;
      if LCLObject <> nil then
        UpdateListColumns(TCustomListViewAccess(LCLObject).ViewStyle = vsList);
    end;
  end
  else if IsTreeView then
  begin
    AColumn := PGtkTreeView(GetContainerWidget)^.get_column(AIndex);
    if (AColumn <> nil) then
      PGtkTreeView(GetContainerWidget)^.remove_column(AColumn);
  end;
end;

function TGtk4ListView.ColumnGetWidth(AIndex: Integer): Integer;
var
  AColumn: PGtkTreeViewColumn;
begin
  Result := 0;
  if not IsWidgetOK then Exit;
  if FIsColumnView then
  begin
    if (AIndex >= 0) and (AIndex < FColumnObjects.Count) then
      Result := gtk4_column_view_column_get_fixed_width(
        PGtkColumnViewColumn(FColumnObjects[AIndex]));
  end
  else if IsTreeView then
  begin
    AColumn := PGtkTreeView(GetContainerWidget)^.get_column(AIndex);
    if (AColumn <> nil) then
      Result := AColumn^.get_width;
  end;
end;

{ ListView checkbox data function — sets toggle state from TListItem.Checked }
procedure Gtk4WSLV_ListViewGetCheckedDataFunc({%H-}tree_column: PGtkTreeViewColumn;
  cell: PGtkCellRenderer; tree_model: PGtkTreeModel; iter: PGtkTreeIter; AData: GPointer); cdecl;
var
  ListItem: TListItem;
  APath: PGtkTreePath;
begin
  gtk_tree_model_get(tree_model, iter, [0, @ListItem, -1]);

  if (ListItem = nil) and TCustomListView(TGtk4Widget(AData).LCLObject).OwnerData then
  begin
    APath := gtk_tree_model_get_path(tree_model, iter);
    ListItem := TCustomListView(TGtk4Widget(AData).LCLObject).Items[gtk_tree_path_get_indices(APath)^];
    gtk_tree_path_free(APath);
  end;

  if ListItem = nil then
    Exit;
  gtk_cell_renderer_toggle_set_active(PGtkCellRendererToggle(cell), ListItem.Checked);
end;

{ ListView checkbox toggled signal handler }
procedure Gtk4WS_ListViewItemCheckedChanged({%H-}renderer: PGtkCellRendererToggle;
  PathStr: Pgchar; AData: GPointer); cdecl;
var
  LV: TCustomListView;
  Index: Integer;
  ListItem: TListItem;
begin
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  LV := TCustomListView(TGtk4Widget(AData).LCLObject);
  Index := StrToInt(String(PathStr));
  if (Index < 0) or (Index >= LV.Items.Count) then Exit;
  ListItem := LV.Items.Item[Index];
  if ListItem <> nil then
  begin
    ListItem.Checked := not ListItem.Checked;
    PGtkWidget(TGtk4Widget(AData).GetContainerWidget)^.queue_draw;
  end;
end;

procedure Gtk4WSLV_ListViewGetPixbufDataFuncForColumn(tree_column: PGtkTreeViewColumn;
  {%H-}cell: PGtkCellRenderer; tree_model: PGtkTreeModel; iter: PGtkTreeIter; AData: GPointer); cdecl;
var
  ListItem: TListItem;
  Images: TFPList;
  // Widgets: PTVWidgets;
  ListColumn: TListColumn;
  ImageIndex: Integer;
  ColumnIndex: Integer;
  APath: PGtkTreePath;
  gv:TGValue;
  pb:PgdkPixbuf;
  ABmp: TBitmap;
begin
  fillchar(gv,sizeof(gv),0);
  gv.init(G_TYPE_OBJECT);
  gv.set_instance(nil);
  PGtkCellRendererPixbuf(cell)^.set_property('pixbuf',@gv);

  gtk_tree_model_get(tree_model, iter, [0, @ListItem, -1]);

  ListColumn := TListColumn(g_object_get_data(tree_column, 'TListColumn'));
  if ListColumn = nil then
    Exit;
  ColumnIndex := ListColumn.Index;
  Images := TGtk4ListView(AData).Images;
  if Images = nil then
    Exit;
  ImageIndex := -1;

  if (ListItem = nil) and TCustomListView(TGtk4Widget(AData).LCLObject).OwnerData then
  begin
    APath := gtk_tree_model_get_path(tree_model,iter);
    ListItem := TCustomListView(TGtk4Widget(AData).LCLObject).Items[gtk_tree_path_get_indices(APath)^];
    gtk_tree_path_free(APath);
  end;

  if ListItem = nil then
    Exit;

  if ColumnIndex = 0 then
    ImageIndex := ListItem.ImageIndex
  else
    if ColumnIndex -1 <= ListItem.SubItems.Count-1 then
      ImageIndex := ListItem.SubItemImages[ColumnIndex-1];

  pb := nil;
  if (ImageIndex > -1) and (ImageIndex <= Images.Count-1) and
     (Images.Items[ImageIndex] <> nil) then
  begin
    ABmp := TBitmap(Images.Items[ImageIndex]);
    pb := Gtk4BitmapToPixbuf(ABmp);
  end;

  gv.set_instance(pb);
  PGtkCellRendererPixbuf(cell)^.set_property('pixbuf',@gv);
  if pb <> nil then
    g_object_unref(pb);
end;

procedure Gtk4WS_ListViewColumnClicked(column: PGtkTreeViewColumn; AData: GPointer); cdecl;
var
  AColumn: TListColumn;
  Msg: TLMNotify;
  NM: TNMListView;
begin
  AColumn := TListColumn(g_object_get_data(PGObject(column), 'TListColumn'));

  if (AColumn = nil) or (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then
    exit;

  FillChar(Msg{%H-}, SizeOf(Msg), 0);
  Msg.Msg := CN_NOTIFY;

  FillChar(NM{%H-}, SizeOf(NM), 0);
  NM.hdr.hwndfrom := {%H-}PtrUInt(AData);
  NM.hdr.code := LVN_COLUMNCLICK;
  NM.iItem := -1;
  NM.iSubItem := AColumn.Index;
  Msg.NMHdr := @NM.hdr;
  DeliverMessage(TGtk4Widget(AData).LCLObject, Msg);
end;

procedure TGtk4ListView.ColumnInsert(AIndex: Integer; AColumn: TListColumn);
var
  AGtkColumn: PGtkTreeViewColumn;
  PixRenderer,
  TextRenderer: PGtkCellRenderer;
  Factory: PGtkSignalListItemFactory;
  CVColumn: PGtkColumnViewColumn;
  FactoryData: PColumnFactoryData;
  ColumnSorter: PGtkSorter;
begin
  if not IsWidgetOK or not IsTreeView then
    exit;

  if FIsColumnView then
  begin
    Factory := PGtkSignalListItemFactory(gtk4_signal_list_item_factory_new);

    New(FactoryData);
    FactoryData^.ListView := Self;
    FactoryData^.ColumnIndex := AIndex;

    if TCustomListViewAccess(LCLObject).OwnerDraw and
       (TCustomListViewAccess(LCLObject).ViewStyle = vsReport) then
    begin
      { OwnerDraw: GtkDrawingArea-based rendering }
      g_signal_connect_data(PGObject(Factory), 'setup',
        TGCallback(@Gtk4CV_FactorySetup_OwnerDraw), FactoryData, nil, G_CONNECT_DEFAULT);
      g_signal_connect_data(PGObject(Factory), 'bind',
        TGCallback(@Gtk4CV_FactoryBind_OwnerDraw), FactoryData, @Gtk4CV_FactoryDataDestroy, G_CONNECT_DEFAULT);
    end else
    begin
      { Standard: GtkBox(CheckBtn+Image+Label) rendering }
      g_signal_connect_data(PGObject(Factory), 'setup',
        TGCallback(@Gtk4CV_FactorySetup), FactoryData, nil, G_CONNECT_DEFAULT);
      g_signal_connect_data(PGObject(Factory), 'bind',
        TGCallback(@Gtk4CV_FactoryBind), FactoryData, nil, G_CONNECT_DEFAULT);
      g_signal_connect_data(PGObject(Factory), 'unbind',
        TGCallback(@Gtk4CV_FactoryUnbind), FactoryData, @Gtk4CV_FactoryDataDestroy, G_CONNECT_DEFAULT);
    end;

    CVColumn := PGtkColumnViewColumn(gtk4_column_view_column_new(
      PgChar(AColumn.Caption), PGtkListItemFactory(Factory)));
    gtk4_column_view_column_set_resizable(CVColumn, True);
    gtk4_column_view_column_set_expand(CVColumn, AIndex = 0);

    gtk4_column_view_insert_column(PGtkColumnView(FCentralWidget),
      AIndex, CVColumn);

    if AIndex <= FColumnFactories.Count then
      FColumnFactories.Insert(AIndex, Factory)
    else
      FColumnFactories.Add(Factory);
    if AIndex <= FColumnObjects.Count then
      FColumnObjects.Insert(AIndex, CVColumn)
    else
      FColumnObjects.Add(CVColumn);

    g_object_set_data(PGObject(CVColumn), PgChar('TListColumn'), gpointer(AColumn));
    { for RenumberColumnFactories; the data lives as long as the factory,
      which the column owns }
    g_object_set_data(PGObject(CVColumn), PgChar('lcl-factory-data'), FactoryData);

    { Attach a custom sorter — makes header clickable with sort arrow }
    if FColumnSorters <> nil then
    begin
      ColumnSorter := gtk4_custom_sorter_new(
        @Gtk4CV_ColumnSorterCompare, CVColumn, nil);
      gtk4_column_view_column_set_sorter(CVColumn, ColumnSorter);
      { the column keeps the sorter (g_set_object); the list only borrows it }
      g_object_unref(ColumnSorter);
      if AIndex <= FColumnSorters.Count then
        FColumnSorters.Insert(AIndex, ColumnSorter)
      else
        FColumnSorters.Add(ColumnSorter);
    end;
    { last, when our lists are complete: the rebind runs the bind of every
      row (OnData, custom draw) }
    if AIndex < FColumnObjects.Count - 1 then
      RenumberColumnFactories;
    UpdateListColumns(TCustomListViewAccess(LCLObject).ViewStyle = vsList);
  end
  else
  begin
    AGtkColumn := TGtkTreeViewColumn.new;

    PixRenderer := gtk_cell_renderer_pixbuf_new();
    TextRenderer := LCLIntfCellRenderer_New;

    AGtkColumn^.pack_start(PixRenderer, False);
    AGtkColumn^.pack_start(TextRenderer, True);

    AGtkColumn^.set_cell_data_func(PixRenderer, @Gtk4WSLV_ListViewGetPixbufDataFuncForColumn, Self, nil);
    AGtkColumn^.set_cell_data_func(PGtkCellRenderer(TextRenderer), TGtkTreeCellDataFunc(@LCLIntfCellRenderer_CellDataFunc), Self, nil);

    g_object_set_data(AGtkColumn, PgChar('TListColumn'), gpointer(AColumn));

    g_signal_connect_data(AGtkColumn,'clicked', TGCallback(@Gtk4WS_ListViewColumnClicked), Self, nil, G_CONNECT_DEFAULT);
    PGtkTreeView(GetContainerWidget)^.insert_column(AGtkColumn, AIndex);
    AGtkColumn^.set_clickable(True);
  end;
end;

procedure TGtk4ListView.SetAlignment(AIndex: Integer; AColumn: TListColumn;
  AAlignment: TAlignment);
var
  AGtkColumn: PGtkTreeViewColumn;
  AFloat: Double;
  AList: PGList;
  textrenderer: PGtkCellRenderer;
  Value: TGValue;
begin
  if not IsWidgetOK or not IsTreeView then
    exit;
  if FIsColumnView then
    exit; { GtkColumnView: alignment is handled within the factory cell widget }
  AGtkColumn := PGtkTreeView(getContainerWidget)^.get_column(AIndex);
  if AGtkColumn = nil then
    exit;

  AFloat := 0;
  case AAlignment of
    taRightJustify: AFloat := 1;
    taCenter: AFloat := 0.5;
  end;


  AList := PGtkCellLayout(AGtkColumn)^.get_cells;
  // AList := gtk_tree_view_column_get_cell_renderers(AColumn);
  textrenderer := PGtkCellRenderer(g_list_last(AList)^.data);
  g_list_free(AList);

  Value.g_type := G_TYPE_FLOAT;
  Value.set_float(AFloat);
  g_object_set_property(textrenderer, PChar('xalign'), @Value);

  {now we call set alignment because it calls update over visible rows in col}
  AGtkColumn^.set_alignment(AFloat);
end;

procedure TGtk4ListView.SetColumnAutoSize(AIndex: Integer;
  AColumn: TListColumn; AAutoSize: Boolean);
const
  SizingMap: array[Boolean] of TGtkTreeViewColumnSizing = (
    GTK_TREE_VIEW_COLUMN_FIXED {2},
    GTK_TREE_VIEW_COLUMN_AUTOSIZE {1}
  );
var
  AGtkColumn: PGtkTreeViewColumn;
begin
  if not IsWidgetOK or not IsTreeView then
    exit;
  if FIsColumnView then
  begin
    if (AIndex >= 0) and (AIndex < FColumnObjects.Count) then
    begin
      gtk4_column_view_column_set_resizable(
        PGtkColumnViewColumn(FColumnObjects[AIndex]), True);
      { GtkColumnView auto-size: use expand=True + fixed_width=-1 }
      if AAutoSize then
        gtk4_column_view_column_set_fixed_width(
          PGtkColumnViewColumn(FColumnObjects[AIndex]), -1);
    end;
    Exit;
  end;
  AGtkColumn := PGtkTreeView(getContainerWidget)^.get_column(AIndex);
  if AGtkColumn <> nil then
  begin
    AGtkColumn^.set_resizable(True);
    AGtkColumn^.set_sizing(SizingMap[AAutoSize]);
  end;
end;

procedure TGtk4ListView.SetColumnCaption(AIndex: Integer; AColumn: TListColumn;
  const ACaption: String);
var
  AGtkColumn: PGtkTreeViewColumn;
  AHeaderWidget, AChild: PGtkWidget;
begin
  if not IsWidgetOK or not IsTreeView then
    exit;
  if FIsColumnView then
  begin
    if (AIndex >= 0) and (AIndex < FColumnObjects.Count) then
      gtk4_column_view_column_set_title(
        PGtkColumnViewColumn(FColumnObjects[AIndex]), PgChar(ACaption));
    Exit;
  end;
  AGtkColumn := PGtkTreeView(getContainerWidget)^.get_column(AIndex);
  if AGtkColumn <> nil then
  begin
    AGtkColumn^.set_title(PgChar(ACaption));
    { If a custom header widget (GtkBox with image+label) is set,
      also update the label inside it }
    AHeaderWidget := AGtkColumn^.get_widget;
    if (AHeaderWidget <> nil) and g_type_check_instance_is_a(
        PGTypeInstance(AHeaderWidget), gtk_box_get_type) then
    begin
      AChild := gtk4_widget_get_last_child(AHeaderWidget);
      if (AChild <> nil) and g_type_check_instance_is_a(
          PGTypeInstance(AChild), gtk_label_get_type) then
        PGtkLabel(AChild)^.set_text(PgChar(ACaption));
    end;
  end;
end;

procedure TGtk4ListView.ColumnSetImage(AIndex: Integer; AImageIndex: Integer);
var
  AGtkColumn: PGtkTreeViewColumn;
  ABox: PGtkBox;
  AImage: PGtkWidget;
  ALabel: PGtkLabel;
  ATitle: Pgchar;
  ABmp: TBitmap;
  APixbuf: PGdkPixbuf;
begin
  if not IsWidgetOK or not IsTreeView then
    exit;
  if FIsColumnView then
    exit; { GtkColumnView: column images handled within factory }
  AGtkColumn := PGtkTreeView(getContainerWidget)^.get_column(AIndex);
  if AGtkColumn = nil then
    exit;

  if (AImageIndex >= 0) and Assigned(FImages) and (AImageIndex < FImages.Count)
    and (FImages[AImageIndex] <> nil) then
  begin
    ABmp := TBitmap(FImages[AImageIndex]);
    APixbuf := Gtk4BitmapToPixbuf(ABmp);
    if APixbuf = nil then
      exit;

    { Get current column title for the label }
    ATitle := AGtkColumn^.get_title;

    { Create horizontal box with image + label }
    ABox := PGtkBox(TGtkBox.new(GTK_ORIENTATION_HORIZONTAL, 4));
    AImage := PGtkWidget(TGtkImage.new_from_pixbuf(APixbuf));
    g_object_unref(APixbuf);
    ALabel := TGtkLabel.new(ATitle);

    gtk4_box_append(ABox, AImage);
    gtk4_box_append(ABox, PGtkWidget(ALabel));

    { Replace default header with custom widget }
    AGtkColumn^.set_widget(PGtkWidget(ABox));
  end else
  begin
    { Remove custom header widget, revert to title }
    AGtkColumn^.set_widget(nil);
  end;
end;

procedure TGtk4ListView.SetColumnMaxWidth(AIndex: Integer;
  AColumn: TListColumn; AMaxWidth: Integer);
var
  AGtkColumn: PGtkTreeViewColumn;
begin
  if not IsWidgetOK or not IsTreeView then
    exit;
  if FIsColumnView then
    Exit; { GtkColumnViewColumn has no max-width API }
  AGtkColumn := PGtkTreeView(getContainerWidget)^.get_column(AIndex);
  if AGtkColumn <> nil then
  begin
    if AMaxWidth <= 0 then
      AGtkColumn^.set_max_width(10000)
    else
      AGtkColumn^.set_max_width(AMaxWidth);
  end;
end;

procedure TGtk4ListView.SetColumnMinWidth(AIndex: Integer;
  AColumn: TListColumn; AMinWidth: Integer);
var
  AGtkColumn: PGtkTreeViewColumn;
begin
  if not IsWidgetOK or not IsTreeView then
    exit;
  if FIsColumnView then
  begin
    { GtkColumnViewColumn: use fixed_width as minimum when positive }
    { not in vsList: see UpdateListColumns }
    if (AIndex >= 0) and (AIndex < FColumnObjects.Count) and (AMinWidth > 0) and
       (TListView(LCLObject).ViewStyle <> vsList) then
      gtk4_column_view_column_set_fixed_width(
        PGtkColumnViewColumn(FColumnObjects[AIndex]), AMinWidth);
    Exit;
  end;
  AGtkColumn := PGtkTreeView(getContainerWidget)^.get_column(AIndex);
  if AGtkColumn <> nil then
    AGtkColumn^.set_min_width(AMinWidth);
end;

procedure TGtk4ListView.SetColumnWidth(AIndex: Integer; AColumn: TListColumn;
  AWidth: Integer);
var
  AGtkColumn: PGtkTreeViewColumn;
begin
  if not IsWidgetOK or not IsTreeView then
    exit;
  if FIsColumnView then
  begin
    { not in vsList: see UpdateListColumns }
    if (AIndex >= 0) and (AIndex < FColumnObjects.Count) and
       (TListView(LCLObject).ViewStyle <> vsList) then
      gtk4_column_view_column_set_fixed_width(
        PGtkColumnViewColumn(FColumnObjects[AIndex]), AWidth + Ord(AWidth < 1));
    Exit;
  end;
  AGtkColumn := PGtkTreeView(getContainerWidget)^.get_column(AIndex);
  if AGtkColumn <> nil then
  begin
    AGtkColumn^.set_fixed_width(AWidth + Ord(AWidth < 1));
  end;
end;

{ The header row of a column view. GtkColumnView 4.6 has no API for it: the
  row is the first child of the view (gtk_column_view_init), a
  GtkListItemWidget; the list itself is the second. An invisible header
  measures 0 and is not allocated (gtk_column_view_allocate). }
procedure TGtk4ListView.SetHeaderVisible(AVisible: Boolean);
var
  AHeader: PGtkWidget;
begin
  if not FIsColumnView or (FCentralWidget = nil) then Exit;
  AHeader := gtk4_widget_get_first_child(FCentralWidget);
  if (AHeader = nil) or (gtk4_widget_get_next_sibling(AHeader) = nil) then Exit;
  if StrComp(g_type_name_from_instance(PGTypeInstance(AHeader)), 'GtkListItemWidget') <> 0 then Exit;
  if AHeader^.get_visible <> AVisible then
    AHeader^.set_visible(AVisible);
end;

{ A column was inserted in front of others, or one in front was deleted: the
  factory of every column behind it still bound its cells with the index it
  was created with (column 1 went on showing the first sub item after
  column 0 was deleted). Give every factory its index and bind the rows
  again. The first column is the one that takes the spare width, as at
  insertion. }
procedure TGtk4ListView.RenumberColumnFactories;
var
  i: Integer;
  AData: PColumnFactoryData;
begin
  if not FIsColumnView or (FColumnObjects = nil) then Exit;
  for i := 0 to FColumnObjects.Count - 1 do
  begin
    AData := PColumnFactoryData(g_object_get_data(PGObject(FColumnObjects[i]), 'lcl-factory-data'));
    if AData <> nil then
      AData^.ColumnIndex := i;
    gtk4_column_view_column_set_expand(PGtkColumnViewColumn(FColumnObjects[i]), i = 0);
  end;
  if InUpdate then
    FRowsDirty := True
  else
    RebindAllRows;
end;

{ vsList shows the captions of the items only (qt5): the first LCL column,
  and while there is none a column of the widgetset. The other columns stay
  in the view, invisible, so that the column indices do not change. }
procedure TGtk4ListView.UpdateListColumns(AIsList: Boolean);
var
  i: Integer;
  Factory: PGtkSignalListItemFactory;
  FactoryData: PColumnFactoryData;
  CVColumn: PGtkColumnViewColumn;
begin
  if not FIsColumnView or (FCentralWidget = nil) or (FColumnObjects = nil) then Exit;
  if (FListFallbackColumn <> nil) and (not AIsList or (FColumnObjects.Count > 0)) then
  begin
    CVColumn := PGtkColumnViewColumn(FListFallbackColumn);
    FListFallbackColumn := nil;
    gtk4_column_view_remove_column(PGtkColumnView(FCentralWidget), CVColumn);
    g_object_unref(CVColumn);
  end;
  if not AIsList then Exit;
  if (FColumnObjects.Count = 0) and (FListFallbackColumn = nil) then
  begin
    Factory := PGtkSignalListItemFactory(gtk4_signal_list_item_factory_new);
    New(FactoryData);
    FactoryData^.ListView := Self;
    FactoryData^.ColumnIndex := 0;
    g_signal_connect_data(PGObject(Factory), 'setup',
      TGCallback(@Gtk4CV_FactorySetup), FactoryData, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(PGObject(Factory), 'bind',
      TGCallback(@Gtk4CV_FactoryBind), FactoryData, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(PGObject(Factory), 'unbind',
      TGCallback(@Gtk4CV_FactoryUnbind), FactoryData, @Gtk4CV_FactoryDataDestroy, G_CONNECT_DEFAULT);

    CVColumn := PGtkColumnViewColumn(gtk4_column_view_column_new('', PGtkListItemFactory(Factory)));
    gtk4_column_view_column_set_resizable(CVColumn, False);
    gtk4_column_view_column_set_expand(CVColumn, True);
    gtk4_column_view_insert_column(PGtkColumnView(FCentralWidget), 0, CVColumn);
    { the reference of the constructor stays with FListFallbackColumn }
    FListFallbackColumn := CVColumn;
  end;
  { The first column shows the captions whatever its Visible says (qt5 leaves
    the column visibility alone in this style). No fixed widths: GTK counts
    the fixed width of a hidden column into the width of the view
    (gtk_column_view_measure_across), and the caption column takes the whole
    width, like the column of the widgetset does. }
  for i := 0 to FColumnObjects.Count - 1 do
  begin
    gtk4_column_view_column_set_fixed_width(PGtkColumnViewColumn(FColumnObjects[i]), -1);
    gtk4_column_view_column_set_expand(PGtkColumnViewColumn(FColumnObjects[i]), i = 0);
    gtk4_column_view_column_set_visible(PGtkColumnViewColumn(FColumnObjects[i]), i = 0);
  end;
end;

procedure TGtk4ListView.SetColumnVisible(AIndex: Integer; AColumn: TListColumn;
  AVisible: Boolean);
var
  AGtkColumn: PGtkTreeViewColumn;
begin
  if not IsWidgetOK or not IsTreeView then
    exit;
  if FIsColumnView then
  begin
    if (AIndex >= 0) and (AIndex < FColumnObjects.Count) then
      gtk4_column_view_column_set_visible(
        PGtkColumnViewColumn(FColumnObjects[AIndex]),
        (AVisible and (TListView(LCLObject).ViewStyle = vsReport)) or
          ((TListView(LCLObject).ViewStyle = vsList) and (AIndex = 0)));
    Exit;
  end;
  AGtkColumn := PGtkTreeView(getContainerWidget)^.get_column(AIndex);
  if AGtkColumn <> nil then
  begin
    AGtkColumn^.set_visible(AVisible and (TListView(LCLObject).ViewStyle in [vsList, vsReport]));
  end;
end;

procedure TGtk4ListView.ColumnSetSortIndicator(const AIndex: Integer;
  const AColumn: TListColumn; const ASortIndicator: TSortIndicator);
const
  GtkOrder : array [ TSortIndicator] of TGtkSortType = (GTK_SORT_ASCENDING {0}, GTK_SORT_ASCENDING {0}, GTK_SORT_DESCENDING {1});
var
  AGtkColumn: PGtkTreeViewColumn;
  CVColumn: PGtkColumnViewColumn;
  WasSetting: Boolean;
begin
  if FIsColumnView then
  begin
    if (AIndex >= 0) and (AIndex < FColumnObjects.Count) then
    begin
      CVColumn := PGtkColumnViewColumn(FColumnObjects[AIndex]);
      { GTK reports this like a click on the header (Gtk4CV_SorterChanged) }
      WasSetting := FSettingSortColumn;
      FSettingSortColumn := True;
      try
        if ASortIndicator = siNone then
          gtk4_column_view_sort_by_column(PGtkColumnView(FCentralWidget), nil, GTK_SORT_ASCENDING)
        else
          gtk4_column_view_sort_by_column(PGtkColumnView(FCentralWidget), CVColumn, GtkOrder[ASortIndicator]);
      finally
        FSettingSortColumn := WasSetting;
      end;
    end;
    Exit;
  end;
  AGtkColumn := PGtkTreeView(getContainerWidget)^.get_column(AIndex);

  if AGtkColumn <> nil then
  begin
    if ASortIndicator = siNone then
      AGtkColumn^.set_sort_indicator(false)
    else
    begin
      AGtkColumn^.set_sort_indicator(true);
      AgtkColumn^.set_sort_order(GtkOrder[ASortIndicator]);
    end;
  end;
end;

procedure TGtk4ListView.ItemDelete(AIndex: Integer);
var
  AModel: PGtkTreeModel;
  Iter: TGtkTreeIter;
begin
  if FIsColumnView or FIsGridView then
  begin
    if (FListModel <> nil) and (AIndex >= 0) then
    begin
      gtk4_string_list_remove(PGtkStringList(FListModel), AIndex);
      { Emptied by a Clear (LCL deletes down to 0): remember to reset the scroll
        to the top on EndUpdate. GTK keeps the old adjustment value across a
        model refill, so switching to another page would otherwise leave the
        view scrolled to the previous position (qt5 resets to top). }
      if g_list_model_get_n_items(PGListModel(FListModel)) = 0 then
        FWasCleared := True;
    end;
    Exit;
  end;
  AModel := PGtkTreeView(getContainerWidget)^.get_model;
  if gtk_tree_model_iter_nth_child(AModel, @Iter, nil, AIndex) then
    gtk_list_store_remove(PGtkListStore(AModel), @Iter);
end;

procedure TGtk4ListView.ItemInsert(AIndex: Integer; AItem: TListItem);
var
  AModel: PGtkTreeModel;
  Iter: TGtkTreeIter;
  NewIndex: Integer;
  EmptyStr: Pgchar;
  EmptyArr: array[0..1] of Pgchar;
begin
  if not IsWidgetOK then
    exit;
  if FIsColumnView or FIsGridView then
  begin
    { Insert empty placeholder string into GtkStringList }
    if FListModel <> nil then
    begin
      EmptyStr := PgChar('');
      EmptyArr[0] := EmptyStr;
      EmptyArr[1] := nil;
      if AIndex = -1 then
        gtk4_string_list_append(PGtkStringList(FListModel), EmptyStr)
      else
        gtk4_string_list_splice(PGtkStringList(FListModel), AIndex, 0, @EmptyArr[0]);
    end;
    Exit;
  end;
  AModel := PGtkTreeView(getContainerWidget)^.get_model;

  if AIndex = -1 then
    NewIndex := AModel^.iter_n_children(nil)
  else
    NewIndex := AIndex;

  gtk_list_store_insert_with_values(PGtkListStore(AModel), @Iter, NewIndex,
    [0, Pointer(AItem), -1]);
end;

{ Force a factory rebind of one ColumnView/GridView row. queue_draw only
  repaints the existing cell widgets — it never re-runs the factory bind —
  so per-item visual changes (state image, image index) would stay stale
  until the row is recycled. Emitting items_changed alone is ALSO not
  enough: GtkListItemManager reacquires the released widget when the item
  object at the position is unchanged, and gtk_list_item_widget_update
  rebinds only when the item differs (gtklistitemmanager.c
  try_reacquire_list_item). Therefore splice the GtkStringList row so the
  placeholder object really is replaced — the reacquire fails and the
  factory setup/bind runs again. The selection model drops selection for
  a replaced item, so save and restore it. }
procedure TGtk4ListView.ItemRebindRow(AIndex: Integer);
var
  WasSelected: Boolean;
  EmptyArr: array[0..1] of Pgchar;
begin
  if not IsWidgetOK then Exit;
  if not (FIsColumnView or FIsGridView) then Exit;
  if (FListModel = nil) or (FSelectionModel = nil) then Exit;
  if (AIndex < 0) or
     (guint(AIndex) >= g_list_model_get_n_items(PGListModel(FListModel))) then
    Exit;
  WasSelected := gtk4_selection_model_is_selected(
    PGtkSelectionModel(FSelectionModel), guint(AIndex));
  BeginUpdate; { suppress selection-changed feedback to the LCL }
  try
    EmptyArr[0] := PgChar('');
    EmptyArr[1] := nil;
    gtk4_string_list_splice(PGtkStringList(FListModel), guint(AIndex), 1,
      @EmptyArr[0]);
    if WasSelected then
      gtk4_selection_model_select_item(PGtkSelectionModel(FSelectionModel),
        guint(AIndex), False);
  finally
    EndUpdate;
  end;
end;

{ The check button that currently shows item AIndex in the first column, or
  nil. Bound cells carry 'lcl-list-view' / 'lcl-item-position' on their box
  (Gtk4CV_FactoryBind); the box sits a few levels below the column view
  (list view -> row -> cell -> box). }
function Gtk4CV_FindCheckButton(Root: PGtkWidget; LV: Pointer; AIndex: Integer;
  Depth: Integer): PGtkWidget;
var
  Child: PGtkWidget;
begin
  Result := nil;
  if (Root = nil) or (Depth > 6) then Exit;
  Child := gtk4_widget_get_first_child(Root);
  while Child <> nil do
  begin
    if g_object_get_data(PGObject(Child), 'lcl-list-view') = LV then
    begin
      { one of our cell boxes: never descend into it }
      if PtrUInt(g_object_get_data(PGObject(Child), 'lcl-item-position')) = PtrUInt(AIndex) then
      begin
        Result := PGtkWidget(g_object_get_data(PGObject(Child), 'lcl-check-button'));
        if (Result <> nil) and Result^.get_visible then Exit; { column 0 }
        Result := nil;
      end;
    end else
    begin
      Result := Gtk4CV_FindCheckButton(Child, LV, AIndex, Depth + 1);
      if Result <> nil then Exit;
    end;
    Child := gtk4_widget_get_next_sibling(Child);
  end;
end;

{ Checked is stored in the TListItem; the check button of a bound row gets it
  in the factory bind only (a redraw never re-runs bind). Set the bound
  button directly instead of re-binding the row: TListItem.SetChecked calls
  this even for an unchanged value and may be called from a custom-draw
  handler, i.e. from inside the bind of that very row - a model splice there
  would re-enter the factory. }
procedure TGtk4ListView.ItemSetChecked(AIndex: Integer);
var
  Check: PGtkWidget;
  LV: TCustomListView;
begin
  if not IsWidgetOK then Exit;
  if FIsColumnView then
  begin
    { the LCL has taken over the value of the user toggle that is being
      reported (TCustomListView.DoItemChecked): from here on it answers for
      itself, also to the OnItemChecked handler }
    if AIndex = CheckNotifyIndex then
      CheckNotifyIndex := -1;
    LV := TCustomListView(LCLObject);
    if (LV = nil) or (AIndex < 0) or (AIndex >= LV.Items.Count) then Exit;
    Check := Gtk4CV_FindCheckButton(FCentralWidget, Self, AIndex, 0);
    if Check = nil then Exit; { row not on screen: bind will show the value }
    if gtk4_check_button_get_active(PGtkCheckButton(Check)) = LV.Items[AIndex].Checked then Exit;
    g_signal_handlers_block_matched(PGObject(Check),
      [G_SIGNAL_MATCH_FUNC], 0, 0, nil, @Gtk4CV_CheckToggled, nil);
    gtk4_check_button_set_active(PGtkCheckButton(Check), LV.Items[AIndex].Checked);
    g_signal_handlers_unblock_matched(PGObject(Check),
      [G_SIGNAL_MATCH_FUNC], 0, 0, nil, @Gtk4CV_CheckToggled, nil);
    Exit;
  end;
  if FIsGridView then Exit; { icon views have no check box }
  if IsTreeView then
    GetContainerWidget^.queue_draw;
end;

procedure TGtk4ListView.SyncSelShadow;
var
  Live: PGtkBitset;
begin
  if FSelShadow <> nil then
  begin
    gtk4_bitset_unref(FSelShadow);
    FSelShadow := nil;
  end;
  if (FIsColumnView or FIsGridView) and (FSelectionModel <> nil) and IsWidgetOK then
  begin
    { a private copy: GtkMultiSelection hands out its live bitset
      (gtk_multi_selection_get_selection_in_range returns a ref of
      self->selected) and changes it in place before selection-changed }
    Live := gtk4_selection_model_get_selection(PGtkSelectionModel(FSelectionModel));
    if Live <> nil then
    begin
      FSelShadow := gtk4_bitset_copy(Live);
      gtk4_bitset_unref(Live);
    end;
  end;
end;

{ LVN_ITEMCHANGED for one row whose selection the LCL changed by code
  (TListItem.Selected := ...). The native change itself runs inside
  BeginUpdate; qt5 and gtk2 report it, and TCustomListView only fires
  OnSelectItem / updates Selected from this notification. }
procedure TGtk4ListView.NotifyItemSelection(AIndex: Integer; ASelected: Boolean);
var
  Msg: TLMNotify;
  NM: TNMListView;
begin
  if not CanSendLCLMessage then Exit;
  FillChar(Msg{%H-}, SizeOf(Msg), 0);
  Msg.Msg := CN_NOTIFY;
  FillChar(NM{%H-}, SizeOf(NM), 0);
  NM.hdr.hwndfrom := HWND(Self);
  NM.hdr.code := LVN_ITEMCHANGED;
  NM.iItem := AIndex;
  NM.iSubItem := 0;
  NM.uChanged := LVIF_STATE;
  if ASelected then
    NM.uNewState := LVIS_SELECTED
  else
    NM.uOldState := LVIS_SELECTED;
  Msg.NMHdr := @NM.hdr;
  { nothing may follow: the handlers are user code }
  DeliverMessage(Msg);
end;

{ Rebind every ColumnView/GridView row — used when a whole image list is
  (re)assigned at runtime and already-bound rows must pick it up. Splices
  the entire GtkStringList so every placeholder object is replaced (see
  ItemRebindRow for why items_changed with unchanged objects is not
  enough), saving and restoring the selected positions. }
procedure TGtk4ListView.RebindAllRows;
var
  N, i: guint;
  j: Integer;
  Selected: TFPList;
  Additions: array of Pgchar;
begin
  if not IsWidgetOK then Exit;
  if not (FIsColumnView or FIsGridView) then Exit;
  if (FListModel = nil) or (FSelectionModel = nil) then Exit;
  N := g_list_model_get_n_items(PGListModel(FListModel));
  if N = 0 then Exit;
  Selected := TFPList.Create;
  BeginUpdate; { suppress selection-changed feedback to the LCL }
  try
    for i := 0 to N - 1 do
      if gtk4_selection_model_is_selected(
           PGtkSelectionModel(FSelectionModel), i) then
        Selected.Add({%H-}Pointer(PtrUInt(i)));
    SetLength(Additions, N + 1);
    for i := 0 to N - 1 do
      Additions[i] := PgChar('');
    Additions[N] := nil;
    gtk4_string_list_splice(PGtkStringList(FListModel), 0, N, @Additions[0]);
    for j := 0 to Selected.Count - 1 do
      gtk4_selection_model_select_item(PGtkSelectionModel(FSelectionModel),
        guint({%H-}PtrUInt(Selected[j])), False);
  finally
    EndUpdate;
    Selected.Free;
  end;
end;

procedure TGtk4ListView.preferredSize(var PreferredWidth, PreferredHeight: integer;
  WithThemeSpace: Boolean);
begin
  { A SCROLLING list must report a BOUNDED preferred size, not its full content
    extent. TGtk4Widget.preferredSize measures GetContainerWidget (the
    ColumnView/TreeView), whose natural size spans every row. Inside an
    autosizing parent (e.g. the options-page TScrollBox) that inflates the frame
    to fit all rows, so the list is allocated its whole content height, loses its
    own scrollbar, and the outer scrollbox scrolls instead — the content jumps
    out of view on a page switch (qt5 keeps a fixed-height list with its own
    scrollbar).

    Measure the GtkScrolledWindow (FWidget) instead of the content: with
    propagate-natural off (see CreateWidget) it returns a bounded value, so the
    real size comes from the LCL align/anchors (viewport) with the list scrolling
    internally. A list WITHOUT scrollbars (ssNone) is meant to show everything,
    so keep the content-based preferred there. }
  if (LCLObject is TListView)
  and (TListView(LCLObject).ScrollBars = ssNone) then
  begin
    inherited preferredSize(PreferredWidth, PreferredHeight, WithThemeSpace);
    Exit;
  end;
  PreferredWidth := 0;
  PreferredHeight := 0;
  if not (IsWidgetOK and Gtk4IsScrolledWindow(PGObject(FWidget))) then Exit;
  gtk4_widget_measure(FWidget, GTK_ORIENTATION_HORIZONTAL, -1, nil,
    @PreferredWidth, nil, nil);
  gtk4_widget_measure(FWidget, GTK_ORIENTATION_VERTICAL, -1, nil,
    @PreferredHeight, nil, nil);
end;

procedure TGtk4ListView.EndUpdate;
var
  ASW: PGtkScrolledWindow;
  AAdj: PGtkAdjustment;
  DoRebind, DoResetScroll: Boolean;
begin
  inherited EndUpdate;
  if InUpdate then Exit;   { only act when the outermost batch closes }
  { Snapshot and clear the deferred-work flags up front. RebindAllRows below runs
    its own Begin/EndUpdate, which re-enters this method; clearing first makes
    that re-entrant call a no-op so each action runs exactly once, in this
    (outermost) frame. }
  DoRebind := FRowsDirty;
  DoResetScroll := FWasCleared;
  FRowsDirty := False;
  FWasCleared := False;
  { A single deferred ColumnView/GridView factory rebind (requested by
    ItemSetText during the batch) so rows show text set after their placeholder
    was bound. }
  if DoRebind then
    RebindAllRows;
  { If the model was emptied by a Clear this batch (a page/content switch), reset
    the scroll to the top-left. GTK preserves the old adjustment value across a
    model refill, so without this the new (often shorter) list stays scrolled to
    the previous position — qt5 resets to the top. }
  if DoResetScroll then
  begin
    ASW := GetScrolledWindow;
    if ASW <> nil then
    begin
      AAdj := ASW^.get_vadjustment;
      if AAdj <> nil then AAdj^.set_value(0);
      AAdj := ASW^.get_hadjustment;
      if AAdj <> nil then AAdj^.set_value(0);
    end;
  end;
end;

procedure TGtk4ListView.ModelNotifyItemsChanged;
var
  N: guint;
  AModel: PGtkTreeModel;
  Iter: TGtkTreeIter;
  LV: TCustomListView;
  I: Integer;
begin
  if not IsWidgetOK then Exit;
  LV := TCustomListView(LCLObject);
  if LV = nil then Exit;
  if FIsColumnView or FIsGridView then
  begin
    { Signal that all items changed — forces factory rebind of visible rows.
      MUST use the actual GTK model item count, NOT LV.Items.Count, because
      during InitializeWnd SetSort is called BEFORE items are synced to the
      model (WSCreateItems). Using LV.Items.Count when the model is empty
      emits an invalid items_changed signal (removed=N on 0-item model),
      causing GtkColumnView to enter an infinite loop. }
    if FListModel <> nil then
    begin
      N := g_list_model_get_n_items(PGListModel(FListModel));
      if N > 0 then
        g_list_model_items_changed(PGListModel(FListModel), 0, N, N);
    end;
    Exit;
  end;
  { TreeView: model stores Pointer(AItem) per row — must reorder rows }
  N := LV.Items.Count;
  if N = 0 then Exit;
  AModel := PGtkTreeView(GetContainerWidget)^.get_model;
  if AModel = nil then Exit;
  gtk_list_store_clear(PGtkListStore(AModel));
  for I := 0 to LV.Items.Count - 1 do
    gtk_list_store_insert_with_values(PGtkListStore(AModel), @Iter, I,
      [0, Pointer(LV.Items[I]), -1]);
end;

procedure TGtk4ListView.UpdateItem(AIndex:integer;AItem: TListItem);
var
  Path: PGtkTreePath;
  ItemRect: TGdkRectangle;
begin
  if FIsColumnView or FIsGridView then
  begin
    { GtkColumnView/GtkGridView: trigger rebind by queue_draw }
    if IsWidgetOK then
      GetContainerWidget^.queue_draw;
    Exit;
  end;
  Path := gtk_tree_path_new_from_indices(AIndex, [-1]);
  PGtkTreeView(GetContainerWidget)^.get_cell_area(Path, nil, @ItemRect);
  gtk_tree_path_free(Path);
end;

procedure TGtk4ListView.ItemSetText(AIndex, ASubIndex: Integer;
  AItem: TListItem; const AText: String);
var
  Path: PGtkTreePath;
  ItemRect: TGdkRectangle;
  AContainer: PGtkWidget;
begin
  if not IsWidgetOK then
    exit;
  if FIsColumnView or FIsGridView then
  begin
    { GtkColumnView/GtkGridView: the factory binds a row as soon as ItemInsert
      appends its placeholder — which, for a live/realized view, happens BEFORE
      the LCL fills in Caption/SubItems. queue_draw only repaints existing cell
      widgets, it never re-runs the factory bind (see ItemRebindRow), so the
      just-set text would never appear (row stays blank after a refill).
      During a BeginUpdate/EndUpdate batch (bulk fill) defer to a single
      RebindAllRows in EndUpdate — rebinding per cell would splice the model
      once per subitem (O(cells), visibly slow for large lists). Outside a
      batch (single-cell edit) rebind just this row immediately. }
    if InUpdate then
      FRowsDirty := True
    else
      ItemRebindRow(AIndex);
    Exit;
  end;
  if IsTreeView then
  begin
    Path := gtk_tree_path_new_from_indices(AIndex, [-1]);
    if GetContainerWidget^.get_realized then
    begin
      PGtkTreeView(GetContainerWidget)^.get_cell_area(Path, nil, @ItemRect);
    end;
    gtk_tree_path_free(Path);
  end else
  begin
    UpdateItem(AIndex, AItem);
  end;
  AContainer := GetContainerWidget;
  if Gtk4IsWidget(AContainer) and (not AContainer^.in_destruction)
    and (ItemRect.height <> 0) then
    AContainer^.queue_draw;
end;

{ The cell box that currently shows item AIndex in column AColumn, or nil when
  that row is not bound. }
function Gtk4CV_FindColumnBox(Root: PGtkWidget; LV: Pointer; AIndex, AColumn: Integer;
  Depth: Integer): PGtkWidget;
var
  Child: PGtkWidget;
begin
  Result := nil;
  if (Root = nil) or (Depth > 6) then Exit;
  Child := gtk4_widget_get_first_child(Root);
  while Child <> nil do
  begin
    if g_object_get_data(PGObject(Child), 'lcl-list-view') = LV then
    begin
      { one of our cell boxes: never descend into it }
      if (PtrUInt(g_object_get_data(PGObject(Child), 'lcl-item-position')) = PtrUInt(AIndex))
      and (PtrUInt(g_object_get_data(PGObject(Child), 'lcl-column')) = PtrUInt(AColumn + 1)) then
        Exit(Child);
    end else
    begin
      Result := Gtk4CV_FindColumnBox(Child, LV, AIndex, AColumn, Depth + 1);
      if Result <> nil then Exit;
    end;
    Child := gtk4_widget_get_next_sibling(Child);
  end;
end;

{ The cell box that currently shows item AIndex in the first column, or nil
  when that row is not bound (same walk as Gtk4CV_FindCheckButton). }
function Gtk4CV_FindFirstColumnBox(Root: PGtkWidget; LV: Pointer; AIndex: Integer;
  Depth: Integer): PGtkWidget;
var
  Child: PGtkWidget;
begin
  Result := nil;
  if (Root = nil) or (Depth > 6) then Exit;
  Child := gtk4_widget_get_first_child(Root);
  while Child <> nil do
  begin
    if g_object_get_data(PGObject(Child), 'lcl-list-view') = LV then
    begin
      { one of our cell boxes: never descend into it }
      if (PtrUInt(g_object_get_data(PGObject(Child), 'lcl-item-position')) = PtrUInt(AIndex))
      and (PtrUInt(g_object_get_data(PGObject(Child), 'lcl-column')) = 1) then
        Exit(Child);
    end else
    begin
      Result := Gtk4CV_FindFirstColumnBox(Child, LV, AIndex, Depth + 1);
      if Result <> nil then Exit;
    end;
    Child := gtk4_widget_get_next_sibling(Child);
  end;
end;

{ Column view: the image (AIcon) or the label widget that currently shows
  item AIndex in the first column; nil when the row is not bound or the
  widget is hidden (an item without image has no icon rectangle). }
function TGtk4ListView.ItemPartWidget(AIndex: Integer; AIcon: Boolean): PGtkWidget;
var
  Box: PGtkWidget;
begin
  Result := nil;
  if not IsWidgetOK or not FIsColumnView then Exit;
  Box := Gtk4CV_FindFirstColumnBox(GetContainerWidget, Self, AIndex, 0);
  if Box = nil then Exit;
  { Box children: CheckBtn -> Image -> Label (Gtk4CV_FactorySetup) }
  if AIcon then
  begin
    Result := gtk4_widget_get_first_child(Box);
    if Result <> nil then
      Result := gtk4_widget_get_next_sibling(Result);
  end else
    Result := gtk4_widget_get_last_child(Box);
  if (Result <> nil) and not Result^.get_visible then
    Result := nil;
end;

procedure TGtk4ListView.ItemSetImage(AIndex, ASubIndex: Integer; AItem: TListItem);
var
  Path: PGtkTreePath;
  ItemRect: TGdkRectangle;
  AContainer: PGtkWidget;
  Box, Image: PGtkWidget;
  ABmp: TBitmap;
  APixbuf: PGdkPixbuf;
begin
  if not IsWidgetOK then
    exit;
  if FIsColumnView or FIsGridView then
  begin
    { The image of a bound row is set in the factory bind only, and a redraw
      never runs it again: an ImageIndex assigned after the row was bound
      (Items.Add, then ImageIndex) stayed invisible. Set the bound image
      directly, like ItemSetChecked does for the check button (no model
      splice: this may be called from inside the bind of that row). A row
      that is not bound gets its image when it is. }
    if FIsColumnView and (ASubIndex >= 0) and (AItem <> nil) then
    begin
      { ASubIndex: 0 = the item, n = sub item n-1, which is column n }
      Box := Gtk4CV_FindColumnBox(GetContainerWidget, Self, AIndex, ASubIndex, 0);
      if Box <> nil then
      begin
        { Box children: CheckBtn -> Image -> Label (Gtk4CV_FactorySetup) }
        Image := gtk4_widget_get_first_child(Box);
        if Image <> nil then
          Image := gtk4_widget_get_next_sibling(Image);
        ABmp := Gtk4LVCellImageBitmap(Self, AItem, ASubIndex);
        if (Image <> nil) and (ABmp <> nil) then
        begin
          APixbuf := Gtk4BitmapToPixbuf(ABmp);
          if APixbuf <> nil then
          begin
            PGtkImage(Image)^.set_from_pixbuf(APixbuf);
            PGtkImage(Image)^.set_pixel_size(Max(ABmp.Width, ABmp.Height));
            g_object_unref(APixbuf);
            Image^.show;
          end else
            Image^.hide;
        end
        else if (Image <> nil) and (LCLObject is TCustomListView)
        and ((ASubIndex > 0) or not Gtk4CV_HasCustomDraw(TCustomListView(LCLObject))) then
          Image^.hide;
      end;
    end;
    { The same for the one cell of an item in vsIcon/vsSmallIcon (box
      children: Image -> Label, Gtk4GV_FactoryBind; these boxes carry no
      column number, which reads as -1 here). }
    if FIsGridView and (ASubIndex = 0) and (AItem <> nil) then
    begin
      Box := Gtk4CV_FindColumnBox(GetContainerWidget, Self, AIndex, -1, 0);
      if Box <> nil then
      begin
        Image := gtk4_widget_get_first_child(Box);
        ABmp := Gtk4LVItemImageBitmap(Self, AItem);
        APixbuf := nil;
        if (Image <> nil) and (ABmp <> nil) then
          APixbuf := Gtk4BitmapToPixbuf(ABmp);
        if APixbuf <> nil then
        begin
          PGtkImage(Image)^.set_from_pixbuf(APixbuf);
          PGtkImage(Image)^.set_pixel_size(Max(ABmp.Width, ABmp.Height));
          g_object_unref(APixbuf);
          Image^.show;
        end
        else if Image <> nil then
          Image^.hide;
      end;
    end;
    GetContainerWidget^.queue_draw;
    Exit;
  end;
  if IsTreeView then
  begin
    Path := gtk_tree_path_new_from_indices(AIndex, [-1]);
    if GetContainerWidget^.get_realized then
    begin
      PGtkTreeView(GetContainerWidget)^.get_cell_area(Path, nil, @ItemRect);
    end;
    gtk_tree_path_free(Path);
  end else
  begin
    UpdateItem(AIndex, AItem);
  end;
  AContainer := GetContainerWidget;
  if Gtk4IsWidget(AContainer) and (not AContainer^.in_destruction)
    and (ItemRect.height <> 0) then
    AContainer^.queue_draw;
end;

procedure TGtk4ListView.ItemSetState(const AIndex: Integer;
  const AItem: TListItem; const AState: TListItemState; const AIsSet: Boolean);
var
  Path: PGtkTreePath;
  ATreeSelection: PGtkTreeSelection;
begin
  if not IsWidgetOK then
    exit;

  { GtkColumnView/GtkGridView path — uses GtkSelectionModel }
  if FIsColumnView or FIsGridView then
  begin
    case AState of
      lisSelected:
      begin
        { of a multi selection it does not move the row the keyboard is on }
        if AIsSet and not g_type_check_instance_is_a(PGTypeInstance(FSelectionModel),
           gtk4_multi_selection_get_type) then
          FKeyRowValid := False;
        if AIsSet then
          gtk4_selection_model_select_item(
            PGtkSelectionModel(FSelectionModel), AIndex, False)
        else
          gtk4_selection_model_unselect_item(
            PGtkSelectionModel(FSelectionModel), AIndex);
      end;
      lisFocused:
      begin
        { GTK 4.6 has no call that moves the focus row of a list; it goes there
          with the next arrow key (KeyLeftByLCL) }
        if AIsSet then
        begin
          FKeyRow := AIndex;
          FKeyRowValid := False;
        end;
      end;
    end;
    Exit;
  end;

  case AState of
    lisCut,
    lisDropTarget:
    begin
      { Not implemented in GTK2 or Qt5 backends either. }
    end;

    lisFocused:
    begin
      Path := gtk_tree_path_new_from_string(PgChar(IntToStr(AIndex)));
      if AIsSet then
        PGtkTreeView(getContainerWidget)^.set_cursor(Path, nil, False)
      else
        PGtkTreeView(GetContainerWidget)^.set_cursor(Path, nil, False);
      if Path <> nil then
        gtk_tree_path_free(Path);
    end;

    lisSelected:
    begin
      Path := gtk_tree_path_new_from_string(PgChar(IntToStr(AIndex)));
      ATreeSelection := PGtkTreeView(GetContainerWidget)^.get_selection;
      if AIsSet and not ATreeSelection^.path_is_selected(Path) then
        ATreeSelection^.select_path(Path)
      else
      if not AIsSet and ATreeSelection^.path_is_selected(Path) then
        ATreeSelection^.unselect_path(Path);
      if Path <> nil then
        gtk_tree_path_free(Path);
    end;
  end;

end;

function TGtk4ListView.ItemGetState(const AIndex: Integer;
  const AItem: TListItem; const AState: TListItemState; out AIsSet: Boolean
  ): Boolean;
var
  Path: PGtkTreePath;
  Column: PPGtkTreeViewColumn;
  APath: PGtkTreePath;
  AStr: PChar;
begin
  Result := False;
  AIsSet := False;
  if not IsWidgetOK then
    exit;

  { GtkColumnView/GtkGridView path — uses GtkSelectionModel }
  if FIsColumnView or FIsGridView then
  begin
    case AState of
      lisSelected:
      begin
        AIsSet := gtk4_selection_model_is_selected(
          PGtkSelectionModel(FSelectionModel), AIndex);
        Result := True;
      end;
      lisFocused:
      begin
        { GTK 4.6 has no direct focus query for ColumnView/GridView items.
          Return False (not focused). }
        Result := True;
        AIsSet := False;
      end;
    end;
    Exit;
  end;

  case AState of
    lisCut,
    lisDropTarget:
    begin
      { Not implemented in GTK2 or Qt5 backends either. }
    end;
    lisFocused:
    begin
      Path := nil;
      Column := nil;
      PGtkTreeView(GetContainerWidget)^.get_cursor(@Path, Column);
      if Assigned(Path) then
      begin
        AStr := gtk_tree_path_to_string(Path);
        AIsSet := (StrToIntDef(AStr,-1) = AIndex);
        if AStr <> nil then
          g_free(AStr);
        gtk_tree_path_free(Path);
        Result := True;
      end;
    end;

    lisSelected:
    begin
      APath := gtk_tree_path_new_from_string(PChar(IntToStr(AIndex)));
      AIsSet := PGtkTreeView(GetContainerWidget)^.get_selection^.path_is_selected(APath);
      if APath <> nil then
        gtk_tree_path_free(APath);
      Result := True;
    end;
  end;
end;

procedure TGtk4ListView.UpdateImageCellsSize;
var
  i: Integer;
  ATreeView: PGtkTreeView;
  AGtkColumn: PGtkTreeViewColumn;
  AList: PGList;
  APixRenderer: PGtkCellRenderer;
  ABmp: TBitmap;
  AWidth, AHeight: gint;
  ANumCols: Integer;
begin
  if not IsWidgetOK or not IsTreeView or FIsColumnView then Exit;
  if (Images = nil) or (Images.Count = 0) then Exit;
  ABmp := TBitmap(Images.Items[0]);
  AWidth := ABmp.Width + 2;
  AHeight := ABmp.Height + 2;
  ATreeView := PGtkTreeView(GetContainerWidget);
  ANumCols := ATreeView^.get_n_columns;
  for i := 0 to ANumCols - 1 do
  begin
    AGtkColumn := ATreeView^.get_column(i);
    if AGtkColumn = nil then Continue;
    AList := PGtkCellLayout(AGtkColumn)^.get_cells;
    if AList = nil then Continue;
    { PixRenderer is packed first in ColumnInsert, so it is the first cell }
    APixRenderer := PGtkCellRenderer(g_list_first(AList)^.data);
    g_list_free(AList);
    if APixRenderer <> nil then
      APixRenderer^.set_fixed_size(AWidth, AHeight);
    AGtkColumn^.queue_resize;
  end;
end;

procedure TGtk4ListView.AddRemoveCheckboxRenderer(const Add: Boolean);
var
  AGtkColumn: PGtkTreeViewColumn;
  PixRenderer,
  TextRenderer: PGtkCellRenderer;
  ToggleRenderer: PGtkCellRendererToggle;
begin
  if not IsWidgetOK or not IsTreeView then
    Exit;

  if FIsColumnView then
  begin
    if FCheckboxes = Add then
      Exit;
    FCheckboxes := Add;
    { The bind callback shows/hides the check buttons, and only a model
      change runs it again (a redraw does not). }
    if InUpdate then
      FRowsDirty := True
    else
      RebindAllRows;
    Exit;
  end;

  AGtkColumn := PGtkTreeView(GetContainerWidget)^.get_column(0);
  if AGtkColumn = nil then
    Exit;

  { Clear all renderers from the column }
  gtk_cell_layout_clear(PGtkCellLayout(AGtkColumn));

  if Add then
  begin
    { Create and pack: Toggle → Pixbuf → Text }
    ToggleRenderer := gtk_cell_renderer_toggle_new;
    PixRenderer := gtk_cell_renderer_pixbuf_new;
    TextRenderer := LCLIntfCellRenderer_New;

    AGtkColumn^.pack_start(PGtkCellRenderer(ToggleRenderer), False);
    AGtkColumn^.pack_start(PixRenderer, False);
    AGtkColumn^.pack_start(TextRenderer, True);

    AGtkColumn^.set_cell_data_func(PGtkCellRenderer(ToggleRenderer),
      @Gtk4WSLV_ListViewGetCheckedDataFunc, Self, nil);
    AGtkColumn^.set_cell_data_func(PixRenderer,
      @Gtk4WSLV_ListViewGetPixbufDataFuncForColumn, Self, nil);
    AGtkColumn^.set_cell_data_func(PGtkCellRenderer(TextRenderer),
      TGtkTreeCellDataFunc(@LCLIntfCellRenderer_CellDataFunc), Self, nil);

    g_signal_connect_data(ToggleRenderer, 'toggled',
      TGCallback(@Gtk4WS_ListViewItemCheckedChanged), Self, nil, G_CONNECT_DEFAULT);
  end
  else
  begin
    { Create and pack: Pixbuf → Text (no toggle) }
    PixRenderer := gtk_cell_renderer_pixbuf_new;
    TextRenderer := LCLIntfCellRenderer_New;

    AGtkColumn^.pack_start(PixRenderer, False);
    AGtkColumn^.pack_start(TextRenderer, True);

    AGtkColumn^.set_cell_data_func(PixRenderer,
      @Gtk4WSLV_ListViewGetPixbufDataFuncForColumn, Self, nil);
    AGtkColumn^.set_cell_data_func(PGtkCellRenderer(TextRenderer),
      TGtkTreeCellDataFunc(@LCLIntfCellRenderer_CellDataFunc), Self, nil);
  end;
end;

procedure TGtk4ListView.SetHideSelection(AValue: Boolean);
begin
  if FHideSelection = AValue then Exit;
  FHideSelection := AValue;
  if not IsWidgetOK then Exit;
  { Use global CSS class '.lcl-hide-sel' defined in TGtk4WidgetSet.Create }
  if AValue then
    gtk4_widget_add_css_class(GetContainerWidget, 'lcl-hide-sel')
  else
    gtk4_widget_remove_css_class(GetContainerWidget, 'lcl-hide-sel');
end;

{ TGtk4ComboBox }

function TGtk4ComboBox.PopoverVisible: Boolean;
begin
  Result := (FPopover <> nil) and Gtk4IsWidget(FPopover) and
    (not FPopover^.in_destruction) and FPopover^.get_visible;
end;

function TGtk4ComboBox.GetItemIndex: Integer;
var
  Sel: guint;
begin
  Result := -1;
  if PopoverVisible then
    Exit(FCommittedIndex); { the model only previews while dropped down }
  if FSelectionModel <> nil then
  begin
    Sel := gtk4_single_selection_get_selected(PGtkSingleSelection(FSelectionModel));
    if Sel <> GTK_INVALID_LIST_POSITION then
      Result := Integer(Sel);
  end;
end;

function TGtk4ComboBox.GetModelIndex: Integer;
begin
  Result := GetItemIndex;
end;

{ An item was inserted (ADelta = 1) or deleted (ADelta = -1) at AIndex: the
  committed row keeps pointing at the same item. GTK moves the model's
  selection by itself. }
procedure TGtk4ComboBox.ItemsShifted(AIndex, ADelta: Integer);
begin
  if FCommittedIndex < 0 then Exit;
  if ADelta > 0 then
  begin
    if FCommittedIndex >= AIndex then Inc(FCommittedIndex);
  end else
  if FCommittedIndex = AIndex then
    FCommittedIndex := -1
  else if FCommittedIndex > AIndex then
    Dec(FCommittedIndex);
end;

procedure TGtk4ComboBox.SetModelIndex(AValue: Integer);
begin
  if FSelectionModel = nil then Exit;
  if AValue < 0 then
  begin
    FCommittedIndex := -1;
    gtk4_single_selection_set_selected(PGtkSingleSelection(FSelectionModel),
      GTK_INVALID_LIST_POSITION);
  end else
  begin
    FCommittedIndex := AValue;
    gtk4_single_selection_set_selected(PGtkSingleSelection(FSelectionModel), guint(AValue));
  end;
end;

procedure TGtk4ComboBox.SetDroppedDown(AValue: boolean);
begin
  if not IsWidgetOK then Exit;
  if (FPopover = nil) or not Gtk4IsWidget(FPopover) or FPopover^.in_destruction then Exit;
  if AValue then
    gtk4_popover_popup(FPopover)
  else
    gtk4_popover_popdown(FPopover);
end;

procedure TGtk4ComboBox.SetItemIndex(AValue: Integer);
var
  AText: PChar;
begin
  if FSelectionModel = nil then Exit;
  if AValue < 0 then
    FCommittedIndex := -1
  else
    FCommittedIndex := AValue;
  if AValue < 0 then
  begin
    gtk4_single_selection_set_selected(PGtkSingleSelection(FSelectionModel),
      GTK_INVALID_LIST_POSITION);
    if FEntry <> nil then
    begin
      ApplyPendingSelStart; { keep the "SelStart := a; ItemIndex := i" order }
      BeginEntryWrite;
      try
        gtk4_editable_set_text(FEntry, '');
      finally
        EndEntryWrite;
      end;
    end;
  end else
  begin
    gtk4_single_selection_set_selected(PGtkSingleSelection(FSelectionModel), guint(AValue));
    { Sync entry text with selected item }
    if FEntry <> nil then
    begin
      AText := gtk4_string_list_get_string(PGtkStringList(FListModel), guint(AValue));
      if AText <> nil then
      begin
        ApplyPendingSelStart;
        BeginEntryWrite;
        try
          gtk4_editable_set_text(FEntry, AText);
        finally
          EndEntryWrite;
        end;
      end;
    end;
  end;
end;

{ ---- Editable ComboBox factory callbacks ---- }

procedure Gtk4ECB_FactorySetup({%H-}factory: PGtkSignalListItemFactory;
  listitem: PGtkListItem; {%H-}user_data: gpointer); cdecl;
var
  ALabel: PGtkWidget;
begin
  ALabel := TGtkLabel.new('');
  PGtkLabel(ALabel)^.set_xalign(0);
  ALabel^.set_halign(GTK_ALIGN_FILL);
  gtk4_list_item_set_child(listitem, ALabel);
end;

procedure Gtk4ECB_FactoryBind({%H-}factory: PGtkSignalListItemFactory;
  listitem: PGtkListItem; {%H-}user_data: gpointer); cdecl;
var
  ALabel: PGtkWidget;
  AItem: PGtkStringObject;
  AText: PChar;
begin
  ALabel := gtk4_list_item_get_child(listitem);
  AItem := PGtkStringObject(gtk4_list_item_get_item(listitem));
  if AItem <> nil then
  begin
    AText := gtk4_string_object_get_string(AItem);
    gtk_label_set_text(PGtkLabel(ALabel), AText);
  end;
end;

{ ---- Editable ComboBox signal callbacks ---- }

procedure Gtk4ECB_EntryChanged({%H-}AEditable: PGtkWidget; AData: gpointer); cdecl;
var
  Msg: TLMessage;
begin
  if (AData <> nil) and Gtk4IsLiveWidgetPointer(AData) then
  begin
    if (TObject(AData) is TGtk4ComboBox) and TGtk4ComboBox(AData).FTypedMark then
    begin
      if TGtk4ComboBox(AData).EntryOk then
        Gtk4TypedCaret(TGtk4ComboBox(AData).FTypedMark, TGtk4ComboBox(AData).FTypedPos,
          TGtk4ComboBox(AData).FTypedLen, TGtk4ComboBox(AData).FEntry)
      else
        TGtk4ComboBox(AData).FTypedMark := False;
      if not Gtk4IsLiveWidgetPointer(AData) then Exit;
    end;
    if TGtk4Widget(AData).InUpdate then
      Exit;
    { the delete half of "a character typed over the selection": the insert
      that follows reports (Gtk4ComboDelegateInsertTextCB) }
    if (TObject(AData) is TGtk4ComboBox) and TGtk4ComboBox(AData).FSelSkipChanged then
    begin
      TGtk4ComboBox(AData).FSelSkipChanged := False;
      Exit;
    end;
    { Design mode: do not report combo text changes or the design-time
      Text/ItemIndex would be corrupted. }
    if Assigned(TGtk4Widget(AData).LCLObject) and
       (csDesigning in TGtk4Widget(AData).LCLObject.ComponentState) then
      Exit;
    FillChar(Msg{%H-}, SizeOf(Msg), #0);
    Msg.Msg := LM_CHANGED;
    TGtk4Widget(AData).DeliverMessage(Msg);
  end;
end;

procedure Gtk4ECB_ButtonClicked({%H-}AButton: PGtkWidget; AData: gpointer); cdecl;
var
  ACombo: TGtk4ComboBox;
begin
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  ACombo := TGtk4ComboBox(AData);
  if not ACombo.IsWidgetOK then Exit;
  { Design mode: do not open the dropdown — the designer owns the click. }
  if Assigned(ACombo.LCLObject) and
     (csDesigning in ACombo.LCLObject.ComponentState) then Exit;
  if (ACombo.FPopover = nil) or not Gtk4IsWidget(ACombo.FPopover)
    or ACombo.FPopover^.in_destruction then Exit;
  if ACombo.FPopover^.get_visible then
    gtk4_popover_popdown(ACombo.FPopover)
  else
  begin
    { Match popover width to the combo box width. IntfGetItems and
      CBN_DROPDOWN are sent once from the notify::visible handler (like the
      GTK2 popup-shown handler), for this path and SetDroppedDown alike. }
    ACombo.FPopover^.set_size_request(
      ACombo.Widget^.get_allocated_width, -1);
    gtk4_popover_popup(ACombo.FPopover);
  end;
end;

procedure Gtk4ECB_SelectionChanged({%H-}AModel: PGtkSelectionModel;
  {%H-}position: guint; {%H-}n_items: guint; AData: gpointer); cdecl;
var
  ACombo: TGtk4ComboBox;
  Sel: guint;
  AText: PChar;
  Msg: TLMessage;
begin
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  ACombo := TGtk4ComboBox(AData);
  if not ACombo.IsWidgetOK then Exit;
  if ACombo.InUpdate then Exit;
  { Design mode: do not apply selection changes or the design-time
    ItemIndex/Text would be corrupted. }
  if Assigned(ACombo.LCLObject) and
     (csDesigning in ACombo.LCLObject.ComponentState) then Exit;
  { While the dropdown is open the selection only previews (hover, arrow keys);
    the commit happens in Gtk4ECB_ListActivate (click / Return). }
  if ACombo.PopoverVisible then Exit;
  Sel := gtk4_single_selection_get_selected(PGtkSingleSelection(ACombo.FSelectionModel));
  if Sel <> GTK_INVALID_LIST_POSITION then
  begin
    ACombo.FCommittedIndex := Integer(Sel);
    { Update entry text }
    AText := gtk4_string_list_get_string(PGtkStringList(ACombo.FListModel), Sel);
    if (ACombo.FEntry <> nil) and (AText <> nil) then
    begin
      ACombo.ApplyPendingSelStart;
      ACombo.BeginUpdate;
      ACombo.BeginEntryWrite;
      try
        gtk4_editable_set_text(ACombo.FEntry, AText);
      finally
        ACombo.EndEntryWrite;
        ACombo.EndUpdate;
      end;
    end;
    { Close popover }
    if (ACombo.FPopover <> nil) and Gtk4IsWidget(ACombo.FPopover)
      and (not ACombo.FPopover^.in_destruction)
      and ACombo.FPopover^.get_visible then
      gtk4_popover_popdown(ACombo.FPopover);
    { Notify LCL }
    FillChar(Msg{%H-}, SizeOf(Msg), #0);
    Msg.Msg := LM_CHANGED;
    ACombo.DeliverMessage(Msg);
  end;
end;

{ N-286: the keyboard starts at the current item of an opened combo list
  (qt5). GTK focuses the first row when the popover is mapped. The row of APos
  needs a widget first (rows far outside the view have none): list.select-item
  on the position that is selected already creates it and changes nothing. }
function Gtk4ListShowRowTick(AList: PGtkWidget; {%H-}AClock: PGdkFrameClock;
  AData: gpointer): gboolean; cdecl;
begin
  { closed again before it got a size: a tick callback of a hidden list
    would go on being called with every frame (measured) }
  if not AList^.get_mapped then
  begin
    g_object_set_data(PGObject(AList), 'lcl-show-row-tick', nil);
    Exit(False);
  end;
  { the list of a popover that has just been mapped has no size yet (in a
    GtkDropDown the list has one but its scrolled window does not), and
    list.scroll-to-item does nothing without it }
  if (AList^.get_allocated_height <= 0) or ((AList^.get_parent <> nil) and
     (AList^.get_parent^.get_allocated_height <= 0)) then Exit(True);
  g_object_set_data(PGObject(AList), 'lcl-show-row-tick', nil);
  gtk4_widget_activate_action(AList, 'list.scroll-to-item', 'u', guint({%H-}PtrUInt(AData)));
  Result := False;
end;

procedure Gtk4ListShowRowCancel(AList: PGtkWidget);
var
  Tick: guint;
begin
  if (AList = nil) or not Gtk4IsWidget(AList) then Exit;
  Tick := guint({%H-}PtrUInt(g_object_get_data(PGObject(AList), 'lcl-show-row-tick')));
  if Tick = 0 then Exit;
  AList^.remove_tick_callback(Tick);
  g_object_set_data(PGObject(AList), 'lcl-show-row-tick', nil);
end;

{ Second frame: rows added just before have their place by now }
function Gtk4ListShowRowAgainTick(AList: PGtkWidget; {%H-}AClock: PGdkFrameClock;
  AData: gpointer): gboolean; cdecl;
begin
  if g_object_get_data(PGObject(AList), 'lcl-show-row-wait') <> nil then
  begin
    g_object_set_data(PGObject(AList), 'lcl-show-row-wait', nil);
    Exit(True);
  end;
  Result := Gtk4ListShowRowTick(AList, AClock, AData);
end;

{ H10: scroll row APos into view - now, for a program that reads TopIndex next,
  and once more after the next layout }
procedure Gtk4ListShowRow(AList: PGtkWidget; APos: guint);
var
  Tick: guint;
begin
  Gtk4ListShowRowCancel(AList);
  if (AList = nil) or not Gtk4IsWidget(AList) or not AList^.get_mapped then Exit;
  { a new row of an owner-drawn list asks for its height: user code }
  g_object_ref(PGObject(AList));
  gtk4_widget_activate_action(AList, 'list.scroll-to-item', 'u', APos);
  if AList^.get_mapped then
  begin
    g_object_set_data(PGObject(AList), 'lcl-show-row-wait', gpointer(PtrUInt(1)));
    Tick := AList^.add_tick_callback(@Gtk4ListShowRowAgainTick, {%H-}gpointer(PtrUInt(APos)), nil);
    g_object_set_data(PGObject(AList), 'lcl-show-row-tick', {%H-}gpointer(PtrUInt(Tick)));
  end;
  g_object_unref(PGObject(AList));
end;

procedure Gtk4ListFocusRow(AList: PGtkWidget; APos: guint);
var
  Row: PGtkWidget;
  Tick: guint;
begin
  if (AList = nil) or not Gtk4IsWidget(AList) or not AList^.get_mapped then Exit;
  Tick := guint({%H-}PtrUInt(g_object_get_data(PGObject(AList), 'lcl-show-row-tick')));
  if Tick <> 0 then AList^.remove_tick_callback(Tick);
  Tick := AList^.add_tick_callback(@Gtk4ListShowRowTick, {%H-}gpointer(PtrUInt(APos)), nil);
  g_object_set_data(PGObject(AList), 'lcl-show-row-tick', {%H-}gpointer(PtrUInt(Tick)));
  g_object_ref(PGObject(AList));   { OnClick / OnSelectItem of a list box or list view }
  gtk4_widget_activate_action(AList, 'list.select-item', '(ubb)', APos, gint(0), gint(0));
  { creating the row may run OnMeasureItem / OnDrawItem of an owner-drawn
    combo: the list may have been closed by it }
  if AList^.get_mapped then
  begin
    Row := gtk4_widget_get_first_child(AList);
    while (Row <> nil) and not (GTK_STATE_FLAG_SELECTED in Row^.get_state_flags) do
      Row := gtk4_widget_get_next_sibling(Row);
    if Row <> nil then
      Row^.grab_focus;
  end;
  g_object_unref(PGObject(AList));
end;

procedure Gtk4ECB_PopoverNotifyVisible({%H-}AObject: PGObject;
  {%H-}pspec: PGParamSpec; AData: GPointer); cdecl;
var
  ACombo: TGtk4ComboBox;
  Sel: guint;
  List: PGtkWidget;
  Model: PGObject;
begin
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  ACombo := TGtk4ComboBox(AData);
  if not ACombo.IsWidgetOK then Exit;
  if (ACombo.FPopover = nil) or not Gtk4IsWidget(ACombo.FPopover)
    or ACombo.FPopover^.in_destruction then Exit;
  if ACombo.FPopover^.get_visible then
  begin
    { opening: the model holds the committed index - remember it, the model
      becomes a preview until activate / cancel }
    ACombo.FActivated := False;
    ACombo.FCommittedIndex := -1;
    if ACombo.FSelectionModel <> nil then
    begin
      Sel := gtk4_single_selection_get_selected(PGtkSingleSelection(ACombo.FSelectionModel));
      if Sel <> GTK_INVALID_LIST_POSITION then
        ACombo.FCommittedIndex := Integer(Sel);
    end;
    { GTK2 order: let the LCL fill the items just in time, then CBN_DROPDOWN -
      exactly once, for the arrow button and SetDroppedDown alike }
    if Assigned(ACombo.LCLObject) and (ACombo.LCLObject is TCustomComboBox) then
      TCustomComboBox(ACombo.LCLObject).IntfGetItems;
    { OnGetItems is user code: re-validate before the notification }
    if not Gtk4IsLiveWidgetPointer(AData) then Exit;
    if not ACombo.CanSendLCLMessage then Exit;
    if not ACombo.PopoverVisible then Exit;
    List := ACombo.FListView;
    Model := PGObject(ACombo.FSelectionModel);
    if (List = nil) or (Model = nil) then
    begin
      { nothing may follow: OnDropDown may close or destroy the combo }
      LCLSendDropDownMsg(TCustomComboBox(ACombo.LCLObject));
      Exit;
    end;
    g_object_ref(PGObject(List));
    g_object_ref(Model);
    LCLSendDropDownMsg(TCustomComboBox(ACombo.LCLObject));
    { OnDropDown is user code: it may close, destroy or recreate the combo (a
      new object may sit at the address of AData), so ACombo is not touched
      any more - only the two GTK objects held above. N-286: the keyboard
      starts at the current item, also the one OnDropDown set (qt5). A list
      that is no longer shown is not mapped and is left alone. }
    Sel := gtk4_single_selection_get_selected(PGtkSingleSelection(Model));
    if Sel <> GTK_INVALID_LIST_POSITION then
      Gtk4ListFocusRow(List, Sel);
    g_object_unref(Model);
    g_object_unref(PGObject(List));
  end else
  begin
    if not ACombo.FActivated then
    begin
      { cancelled (Escape / outside click / programmatic close): drop the preview }
      if ACombo.FSelectionModel <> nil then
      begin
        if (ACombo.FCommittedIndex >= 0) and
           (ACombo.FCommittedIndex < Integer(g_list_model_get_n_items(PGListModel(ACombo.FListModel)))) then
          Sel := guint(ACombo.FCommittedIndex)
        else
        begin
          Sel := GTK_INVALID_LIST_POSITION;
          ACombo.FCommittedIndex := -1;
        end;
        ACombo.BeginUpdate;
        try
          gtk4_single_selection_set_selected(PGtkSingleSelection(ACombo.FSelectionModel), Sel);
        finally
          ACombo.EndUpdate;
        end;
      end;
    end;
    ACombo.FActivated := False;
    { the LCL close-up handler may destroy the combo: nothing after this call }
    LCLSendCloseUpMsg(ACombo.LCLObject);
  end;
end;

{ GtkListView::activate - click (single-click-activate) or Return on a row }
procedure Gtk4ECB_ListActivate({%H-}AList: PGtkWidget; position: guint; AData: gpointer); cdecl;
var
  ACombo: TGtk4ComboBox;
begin
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  ACombo := TGtk4ComboBox(AData);
  if not ACombo.IsWidgetOK then Exit;
  if ACombo.InUpdate then Exit;
  if Assigned(ACombo.LCLObject) and
     (csDesigning in ACombo.LCLObject.ComponentState) then Exit;
  if position = GTK_INVALID_LIST_POSITION then Exit;
  ACombo.CommitSelection(Integer(position));
end;

function TGtk4ComboBox.CreateWidget(const Params: TCreateParams): PGtkWidget;
var
  ABox: PGtkWidget;
  StringList: PGtkStringList;
  Factory: PGtkSignalListItemFactory;
  ItemList: TGtkStringListStrings;
  ACombo: TCustomComboBox;
  DropH: Integer;
begin
  FWidgetType := FWidgetType + [wtComboBox];
  ACombo := TCustomComboBox(LCLObject);
  FOwnerDrawn := ACombo.Style.IsOwnerDrawn;
  FOwnerDrawVariable := ACombo.Style.IsVariable;

  { Main container: GtkBox (horizontal) with linked style }
  ABox := PGtkWidget(TGtkBox.new(GTK_ORIENTATION_HORIZONTAL, 0));
  gtk4_widget_add_css_class(ABox, 'linked');
  Result := ABox;

  { GtkEntry — text input }
  FEntry := PGtkWidget(TGtkEntry.new);
  gtk4_box_append(PGtkBox(ABox), FEntry);
  FEntry^.set_hexpand(True);
  g_object_set_data(PGObject(FEntry), 'lclwidget', Self);
  if ACombo.ReadOnly then
    PGtkEditable(FEntry)^.set_editable(False);

  { Set initial text }
  if Self.LCLObject.Caption <> '' then
  begin
    FUndoWrite := Gtk4UndoWriteBegin(PGtkEditable(FEntry));
    gtk4_editable_set_text(FEntry, PChar(Self.LCLObject.Caption));
    Gtk4UndoWriteEnd(PGtkEditable(FEntry), FUndoWrite);
    FUndoWrite := uwNone;
  end;

  { Dropdown button with arrow icon }
  FButton := PGtkWidget(TGtkButton.new);
  gtk4_button_set_child(PGtkButton(FButton),
    gtk4_image_new_from_icon_name('pan-down-symbolic'));
  gtk4_widget_add_css_class(FButton, 'combo');
  FButton^.set_can_focus(False);
  gtk4_box_append(PGtkBox(ABox), FButton);

  { Model: GtkStringList + GtkSingleSelection }
  StringList := gtk4_string_list_new(nil);
  FListModel := StringList;
  FSelectionModel := gtk4_single_selection_new(PGListModel(StringList));
  gtk4_single_selection_set_autoselect(PGtkSingleSelection(FSelectionModel), False);
  gtk4_single_selection_set_can_unselect(PGtkSingleSelection(FSelectionModel), True);

  { Factory: simple label for each item; csOwnerDrawEditable*: a drawing area
    the LCL paints (see "owner-drawn list rows"). WS SetStyle recreates the
    handle when the kind changes. }
  Factory := gtk4_signal_list_item_factory_new;
  if FOwnerDrawn then
  begin
    g_signal_connect_data(PGObject(Factory), 'setup',
      TGCallback(@Gtk4OD_FactorySetup), Self, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(PGObject(Factory), 'bind',
      TGCallback(@Gtk4OD_FactoryBind), Self, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(PGObject(Factory), 'unbind',
      TGCallback(@Gtk4LB_FactoryUnbind), nil, nil, G_CONNECT_DEFAULT);
    { the list takes over the caller's reference; this one is for DetachEvents }
    FODFactory := Factory;
    g_object_ref(PGObject(Factory));
  end else
  begin
    g_signal_connect_data(PGObject(Factory), 'setup',
      TGCallback(@Gtk4ECB_FactorySetup), nil, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(PGObject(Factory), 'bind',
      TGCallback(@Gtk4ECB_FactoryBind), nil, nil, G_CONNECT_DEFAULT);
  end;

  { GtkListView inside a ScrolledWindow }
  FListView := PGtkWidget(gtk4_list_view_new(
    PGtkSelectionModel(FSelectionModel), PGtkListItemFactory(Factory)));
  if FOwnerDrawn then
    gtk4_widget_add_css_class(FListView, 'lcl-ownerdraw');
  gtk4_list_view_set_single_click_activate(PGtkListView(FListView), True);
  FScrollWin := PGtkWidget(gtk4_scrolled_window_new);
  PGtkScrolledWindow(FScrollWin)^.set_policy(GTK_POLICY_NEVER, GTK_POLICY_AUTOMATIC);
  gtk4_scrolled_window_set_child(PGtkScrolledWindow(FScrollWin), FListView);

  { Dropdown height: use DropDownCount if set, otherwise default 200px }
  FDropDownCount := ACombo.DropDownCount;
  DropH := DropDownHeight;
  FScrollWin^.set_size_request(-1, DropH);

  { GtkPopover attached to the box }
  FPopover := gtk4_popover_new;
  gtk4_popover_set_child(FPopover, FScrollWin);
  gtk4_popover_set_has_arrow(FPopover, False);
  gtk4_popover_set_position(FPopover, GTK_POS_BOTTOM);
  FPopover^.set_parent(ABox);
  FPopover^.set_size_request(Params.Width, -1);

  { Items wrapper: reuse TGtkStringListStrings }
  ItemList := TGtkStringListStrings.Create(StringList, LCLObject);
  { the LCL hands Sorted over only to a TStringList (TCustomComboBox.InitializeWnd);
    take it from the LCL-side list, as gtk2 does }
  if TCustomComboBox(LCLObject).Items is TStringList then
    ItemList.Sorted := TStringList(TCustomComboBox(LCLObject).Items).Sorted;
  g_object_set_data(PGObject(Result), GtkListItemLCLListTag, ItemList);
end;

function TGtk4ComboBox.EatArrowKeys(const AKey: Word): Boolean;
begin
  Result := AKey in [VK_UP, VK_DOWN];
end;

{ The text inside the entry takes its keys before the LCL key controller sees
  them (measured: no OnKeyDown for Return, Left/Right, Home/End, BackSpace,
  Delete, Insert, Ctrl+letter; Return never reached the default button; qt5
  and gtk2 have both). Those keys are given to the LCL first, from the CAPTURE
  controller, by the rule of the edit (Gtk4EntryWantsPreDispatch):
  - a key that types text stays with the input method, and so does every key
    while the input method is composing;
  - Tab, Escape and the modifier keys reach the BUBBLE controller as they are;
  - so do Up and Down, which pick the item there (KeyLeftByLCL).
  The list of a dropped-down combo is another native: its keys do not come by
  here. }
{ an input method composes in the text }
function TGtk4ComboBox.Composing: Boolean;
begin
  Result := (FImPreeditText <> '') and EntryOk and not PopoverVisible;
end;

function TGtk4ComboBox.HasKeyCapture: Boolean;
begin
  Result := True;
end;

function TGtk4ComboBox.WantsKeyAtCapture(keyval: guint; state: TGdkModifierType): Boolean;
var
  UChar: guint32;
  VK: Word;
begin
  Result := False;
  if (FImPreeditText <> '') and not FComposeKeyPassed then exit;
  if not EntryOk or PopoverVisible then exit;
  if ((keyval >= $FFE1) and (keyval <= $FFEE)) or (keyval = $FF7F) or
     (keyval = $FF14) or (keyval = $FF7E) or (keyval = $FE03) then
    exit;
  VK := GdkKeyToLCLKey(Word(keyval));
  if state * [GDK_CONTROL_MASK, GDK_MOD1_MASK] = [] then
  begin
    if keyval > $FFFF then exit;
    UChar := gdk_keyval_to_unicode(keyval);
    if (UChar >= 32) and (UChar <> 127) then exit;
    { a dead key or a compose key has no virtual key: the input method's }
    if VK = VK_UNKNOWN then exit;
  end;
  if VK in [VK_TAB, VK_ESCAPE, VK_UP, VK_DOWN] then exit;
  { PageUp/PageDown as well (N-290), with any modifier (N-292), and F4 (N-287);
    the text has no use for them }
  if VK in [VK_PRIOR, VK_NEXT, VK_F4] then exit;
  { AutoDropDown: TCustomComboBox.KeyDown opens the list for every letter,
    digit and Space, whatever the modifiers - Ctrl+C or Ctrl+V too. The list
    is a popover that takes the keyboard (measured: the paste never arrived,
    the keys after it went to the list). These keys stay as they were. }
  if (VK in [VK_SPACE, VK_0..VK_Z, VK_NUMPAD0..VK_DIVIDE])
     and (LCLObject is TCustomComboBox) and TCustomComboBox(LCLObject).AutoDropDown then
    exit;
  Result := True;
end;

{ N-287: F4 on a combo box as QComboBox has it (measured on qt5): it opens the
  closed list, without a modifier and if there is an item; it closes the open
  one, whatever the modifiers. }
function Gtk4ComboF4(AOpen: Boolean; state: TGdkModifierType; ACount: guint): Boolean;
begin
  Result := AOpen or ((ACount > 0) and (state * [GDK_SHIFT_MASK, GDK_CONTROL_MASK,
    GDK_MOD1_MASK, GDK_SUPER_MASK, GDK_HYPER_MASK, GDK_META_MASK] = []));
end;

{ Up/Down on the closed combo pick the previous/next item (qt5); the entry has
  no such key. A pick by the user, like a row activated in the list. }
function TGtk4ComboBox.KeyLeftByLCL(AVK: Word; state: TGdkModifierType): Boolean;
var
  Idx: Integer;
begin
  Result := False;
  if AVK = VK_F4 then
  begin
    if not IsWidgetOK or InUpdate or (FListModel = nil) then Exit;
    Result := Gtk4ComboF4(PopoverVisible, state,
      g_list_model_get_n_items(PGListModel(FListModel)));
    { nothing of Self after this: OnDropDown / OnCloseUp are user code }
    if Result then
      SetDroppedDown(not PopoverVisible);
    Exit;
  end;
  { N-290: PageDown/PageUp like Down/Up (measured on qt5) }
  if not (AVK in [VK_UP, VK_DOWN, VK_PRIOR, VK_NEXT]) then Exit;
  { N-292: the modifiers as in TGtk4DropDown.KeyLeftByLCL }
  if (AVK = VK_UP) and (GDK_CONTROL_MASK in state) then Exit;
  if (AVK = VK_DOWN) and (state * [GDK_CONTROL_MASK, GDK_MOD1_MASK] <> []) then Exit;
  if not IsWidgetOK or PopoverVisible or InUpdate then Exit;
  if (FSelectionModel = nil) or (FListModel = nil) then Exit;
  Result := True;
  Idx := GetItemIndex;
  if AVK in [VK_DOWN, VK_NEXT] then
    Inc(Idx)
  else
    Dec(Idx);
  if (Idx < 0) or
     (Idx >= Integer(g_list_model_get_n_items(PGListModel(FListModel)))) then Exit;
  CommitSelection(Idx);
end;

{ N-290: a character typed into the open list. The move is a preview like
  Up/Down there: the pick is made by Return or a click. }
function TGtk4ComboBox.TypeAheadKey(keyval: guint; state: TGdkModifierType): Boolean;
var
  Found: guint;
begin
  Result := False;
  if not IsWidgetOK or not PopoverVisible then Exit;
  if (FSelectionModel = nil) or (FListModel = nil) or (FListView = nil) then Exit;
  Result := TypeAheadFind(FListModel,
    gtk4_single_selection_get_selected(PGtkSingleSelection(FSelectionModel)),
    keyval, state, Found);
  if Result and (Found <> GTK_INVALID_LIST_POSITION) then
    Gtk4ListFocusRow(FListView, Found);
end;

function TGtk4ComboBox.getText: String;
begin
  Result := '';
  if FEntry <> nil then
    Result := StrPas(gtk4_editable_get_text(FEntry));
end;

procedure TGtk4ComboBox.setText(const AValue: String);
begin
  if FEntry <> nil then
  begin
    ApplyPendingSelStart; { keep the "SelStart := a; Text := s" order }
    { Text written by code is not an edit by the user: no LM_CHANGED
      (a combo's OnChange is for user changes - qt5 and gtk2 send none) }
    BeginUpdate;
    BeginEntryWrite;
    try
      gtk4_editable_set_text(FEntry, PChar(AValue));
      { the caret behind the text (qt5; see TGtk4Entry.setText) }
      if Gtk4IsWidget(PGObject(FEntry)) then
        gtk_editable_set_position(PGtkEditable(FEntry), -1);
    finally
      EndEntryWrite;
      EndUpdate;
    end;
  end;
end;

procedure TGtk4ComboBox.BeginEntryWrite;
begin
  FImDeferredText := '';
  FImFlushing := True;
  if (FUndoWrite = uwNone) and EntryOk then
    FUndoWrite := Gtk4UndoWriteBegin(PGtkEditable(FEntry));
end;

procedure TGtk4ComboBox.EndEntryWrite;
begin
  FImFlushing := False;
  if (FUndoWrite <> uwNone) and EntryOk then
    Gtk4UndoWriteEnd(PGtkEditable(FEntry), FUndoWrite);
  FUndoWrite := uwNone;
end;

procedure TGtk4ComboBox.CommitSelection(APosition: Integer);
var
  AText: PChar;
  Old: Integer;
  Msg: TLMessage;
  WasVisible: Boolean;
  TextChanged: Boolean;
  OldText: PChar;
begin
  if (FSelectionModel = nil) or (FListModel = nil) then Exit;
  if (APosition < 0) or
     (APosition >= Integer(g_list_model_get_n_items(PGListModel(FListModel)))) then Exit;
  WasVisible := PopoverVisible;
  if WasVisible then
    Old := FCommittedIndex
  else
    Old := GetItemIndex;
  { the model: a no-op when hover / arrow keys already previewed this row }
  BeginUpdate;
  try
    gtk4_single_selection_set_selected(PGtkSingleSelection(FSelectionModel), guint(APosition));
  finally
    EndUpdate;
  end;
  FCommittedIndex := APosition;
  AText := gtk4_string_list_get_string(PGtkStringList(FListModel), guint(APosition));
  TextChanged := True;
  if (FEntry <> nil) and (AText <> nil) then
  begin
    OldText := gtk4_editable_get_text(FEntry);
    TextChanged := (OldText = nil) or (StrComp(OldText, AText) <> 0);
    ApplyPendingSelStart;
    BeginUpdate;
    BeginEntryWrite;
    try
      gtk4_editable_set_text(FEntry, AText);
      { N-292: an item picked by a key in the closed combo box leaves the
        caret behind the text (measured on qt5: Down, x gives "i6x"; here and
        on gtk2 it was "xi6") }
      if not WasVisible then
        PGtkEditable(FEntry)^.set_position(-1);
    finally
      EndEntryWrite;
      EndUpdate;
    end;
  end;
  if WasVisible then
  begin
    FActivated := True; { tells the notify::visible handler not to restore }
    gtk4_popover_popdown(FPopover);
    { CBN_CLOSEUP was delivered synchronously: the LCL may have destroyed us }
    if not CanSendLCLMessage then Exit;
  end;
  { like the GTK2 'changed' callback: LM_CHANGED, then LM_SELCHANGE (OnSelect)
    when the index actually changed }
  { picking the row that is already shown changes nothing: no OnChange
    (qt5 reports the text change only) }
  if TextChanged or (Old <> APosition) then
  begin
    FillChar(Msg{%H-}, SizeOf(Msg), #0);
    Msg.Msg := LM_CHANGED;
    DeliverMessage(Msg);
    if not CanSendLCLMessage then Exit;
  end;
  if Old <> APosition then
    LCLSendSelectionChangedMsg(LCLObject);
end;

{ ---- combo entry: IM commit-order deferral ---------------------------------
  Mirror of the TGtk4Entry mechanism (see "IM commit-order repair" above and
  Gtk4EntryFlushDeferred): with fcitx5-frontend-gtk4 a key outside the
  composition (space, punctuation) can be inserted BEFORE the pending preedit
  commit, so "한글이 " becomes "한글 이". When the inserted text is exactly the
  pending physical key's own character while a preedit is active, that insert
  is held and re-inserted right after the commit. Invariants kept from the
  entry version: exact raw-key match, the queue is cleared before the flush
  inserts, the AFTER handler's position is used. Typed text gives
  OnUTF8KeyPress / OnKeyPress from the same hook (Gtk4ComboDelegateInsertTextCB),
  as in TGtk4Entry; no NumbersOnly here (a combo has none). }

procedure Gtk4ComboFlushDeferred(ACombo: TGtk4ComboBox; editable: PGtkEditable;
  position: Pgint);
var
  S: string;
  APos: gint;
begin
  S := ACombo.FImDeferredText;
  if S = '' then exit;
  ACombo.FImDeferredText := '';
  ACombo.ApplyPendingSelStart; { a caret move requested by the LCL comes first }
  ACombo.FImFlushing := True;
  ACombo.FImFlushDeferred := True;
  { the insertion reaches the LCL (OnKeyPress, OnChange): the combo or its
    entry may be gone when it is back }
  g_object_ref(PGObject(editable));
  try
    if position <> nil then
      { inside the commit's insert-text AFTER handler: position^ is the
        post-insert offset, so the deferred text lands right after the commit }
      editable^.insert_text(PgChar(S), Length(S), position)
    else
    begin
      { fallback (preedit cleared / focus leave): insert at the caret }
      APos := gtk_editable_get_position(editable);
      editable^.insert_text(PgChar(S), Length(S), @APos);
      if Gtk4IsLiveWidgetPointer(ACombo) and ACombo.EntryOk
      and not PGtkWidget(editable)^.in_destruction then
        gtk_editable_set_position(editable, APos);
    end;
  finally
    if Gtk4IsLiveWidgetPointer(ACombo) then
    begin
      ACombo.FImFlushing := False;
      ACombo.FImFlushDeferred := False;
    end;
    g_object_unref(PGObject(editable));
  end;
end;

{ a character typed over a selection (TGtk4SelHold), as the edit does }
function Gtk4ComboSelHoldIdleCB(AData: gpointer): gboolean; cdecl;
var
  ACombo: TGtk4ComboBox;
  Ed: PGtkEditable;
begin
  Result := False;                       { once }
  if not Gtk4IsLiveWidgetPointer(AData) then Exit;
  ACombo := TGtk4ComboBox(AData);
  Ed := nil;
  if ACombo.EntryOk then
    Ed := PGtkEditable(gtk_editable_get_delegate(PGtkEditable(ACombo.FEntry)));
  Gtk4SelHoldEnd(ACombo.FSel, Ed);
end;

procedure Gtk4ComboDelegateDeleteTextCB(editable: PGtkEditable; start_pos: gint;
  end_pos: gint; user_data: gpointer); cdecl;
begin
  if not Gtk4IsLiveWidgetPointer(user_data) then exit;
  if Gtk4SelHoldDelete(TGtk4ComboBox(user_data).FSel, editable, start_pos, end_pos,
       TGtk4ComboBox(user_data).FImReplacing or TGtk4ComboBox(user_data).FImFlushing,
       @Gtk4ComboSelHoldIdleCB, user_data) then
    g_signal_stop_emission_by_name(PGObject(editable), 'delete-text');
end;

procedure Gtk4ComboDelegateSelNotifyCB(AObject: PGObject; {%H-}pspec: Pointer;
  user_data: gpointer); cdecl;
begin
  if not Gtk4IsLiveWidgetPointer(user_data) then exit;
  Gtk4SelHoldNotify(TGtk4ComboBox(user_data).FSel, PGtkEditable(AObject),
    @Gtk4ComboSelHoldIdleCB, user_data);
end;

function Gtk4ComboDelegateKeyPressCB(controller: PGtkEventController;
  keyval: guint; {%H-}keycode: guint; state: TGdkModifierType;
  user_data: gpointer): gboolean; cdecl;
var
  ACombo: TGtk4ComboBox;
  UChar: guint32;
begin
  Result := False; { record only - never consume, never disturb the IM }
  if not Gtk4IsLiveWidgetPointer(user_data) then exit;
  ACombo := TGtk4ComboBox(user_data);
  ACombo.FImKeyPending := state * [GDK_CONTROL_MASK, GDK_MOD1_MASK] = [];
  ACombo.FImKeyPreedit := ACombo.FImPreeditText <> '';
  ACombo.FImPendingKeyText := '';
  if ACombo.FImKeyPending then
  begin
    UChar := gdk_keyval_to_unicode(keyval);
    if (UChar >= 32) and (UChar <> 127) and (UChar < $110000) then
      ACombo.FImPendingKeyText := UnicodeToUTF8(UChar);
  end;
  Gtk4SelHoldKeyPress(ACombo.FSel,
    PGtkEditable(gtk_event_controller_get_widget(controller)),
    ACombo.FImKeyPending and (ACombo.FImPendingKeyText <> '')
      and (ACombo.FImPreeditText = ''),
    @Gtk4ComboSelHoldIdleCB, ACombo);
end;

procedure Gtk4ComboDelegateKeyReleaseCB({%H-}controller: PGtkEventController;
  {%H-}keyval: guint; {%H-}keycode: guint; {%H-}state: TGdkModifierType;
  user_data: gpointer); cdecl;
begin
  if not Gtk4IsLiveWidgetPointer(user_data) then exit;
  TGtk4ComboBox(user_data).FImKeyPending := False;
  TGtk4ComboBox(user_data).FImKeyPreedit := False;
  TGtk4ComboBox(user_data).FImPendingKeyText := '';
end;

procedure Gtk4ComboDelegatePreeditCB(w: PGtkWidget; preedit: Pgchar;
  user_data: gpointer); cdecl;
var
  ACombo: TGtk4ComboBox;
begin
  if not Gtk4IsLiveWidgetPointer(user_data) then exit;
  ACombo := TGtk4ComboBox(user_data);
  if preedit = nil then
    ACombo.FImPreeditText := ''
  else
    ACombo.FImPreeditText := string(preedit);
  { composition ended without a commit-triggered flush - release anything held }
  if (ACombo.FImPreeditText = '') and (ACombo.FImDeferredText <> '') then
    Gtk4ComboFlushDeferred(ACombo, PGtkEditable(w), nil);
end;

procedure Gtk4ComboDelegateInsertTextCB(editable: PGtkEditable; new_text: Pgchar;
  new_len: gint; position: Pgint; user_data: gpointer); cdecl;
var
  ACombo: TGtk4ComboBox;
  ACtl: TWinControl;
  InStr, OutStr: string;
  UTF8In, UTF8Key: TUTF8Char;
  BytePos, CpLen: Integer;
  CharMsg: TLMChar;
  Eaten, WasFlushing, IsFlush: Boolean;
  Held: Boolean;                { the delete of the selection is held back }
  HeldSel: TGtk4SelHold;        { which }
  Changes0: Cardinal;           { before the handlers of the character run: }
  Bound0, Pos0: gint;           { the count of changes, the selection }

  { a handler of the character has moved the caret, changed the selection
    or written the text (as in Gtk4EntryDelegateInsertTextCB) }
  function HandlersMoved: Boolean;
  var
    B, P: gint;
  begin
    Result := False;
    if not Gtk4IsLiveWidgetPointer(user_data) then exit;
    TGtk4ComboBox(user_data).ApplyPendingSelStart;  { see the edit }
    if not Gtk4IsLiveWidgetPointer(user_data) then exit;
    if not Gtk4IsWidget(PGObject(editable)) then exit;
    Gtk4SelHoldGetCaret(editable, B, P);
    Result := (TGtk4ComboBox(user_data).FSel.Changes <> Changes0)
      or (B <> Bound0) or (P <> Pos0);
  end;

  { the character goes where a handler left the caret; a selection the
    handler made is replaced (as in Gtk4EntryDelegateInsertTextCB) }
  { the character goes in at position^: for the "changed" it makes
    (Gtk4TypedCaret) }
  procedure MarkTyped;
  begin
    if (position = nil) or not Gtk4IsLiveWidgetPointer(user_data) then exit;
    if not TGtk4ComboBox(user_data).EntryOk then exit;
    TGtk4ComboBox(user_data).FTypedPos := position^;
    TGtk4ComboBox(user_data).FTypedLen :=
      g_utf8_strlen(gtk4_editable_get_text(TGtk4ComboBox(user_data).FEntry), -1);
    TGtk4ComboBox(user_data).FTypedMark := True;
  end;

  procedure AtHandlersCaret;
  var
    S, E: gint;
  begin
    if gtk_editable_get_selection_bounds(editable, @S, @E) and (E > S) then
    begin
      TGtk4ComboBox(user_data).FSelSkipChanged := True;
      gtk_editable_delete_text(editable, S, E);
      if not Gtk4IsLiveWidgetPointer(user_data) then exit;
      TGtk4ComboBox(user_data).FSelSkipChanged := False;
      position^ := S;
    end
    else
      position^ := gtk_editable_get_position(editable);
  end;

  { the insertion goes ahead: first the delete that was held back, not
    reported on its own (the insertion reports the change) }
  procedure ApplyHeld;
  begin
    if not Held then
    begin
      { a handler has moved the caret: the character goes there }
      if HandlersMoved then
        AtHandlersCaret;
      exit;
    end;
    Held := False;
    if not Gtk4IsLiveWidgetPointer(user_data) then exit;
    if not Gtk4IsWidget(PGObject(editable)) then exit;
    if not Gtk4SelHoldStillThere(HeldSel, TGtk4ComboBox(user_data).FSel.Changes,
         editable, True) then
    begin
      { a handler changed the text or the selection: at the caret, as the
        edit does }
      AtHandlersCaret;
      exit;
    end;
    TGtk4ComboBox(user_data).FSelSkipChanged := True;
    gtk_editable_delete_text(editable, HeldSel.HStart, HeldSel.HEnd);
    if not Gtk4IsLiveWidgetPointer(user_data) then exit;
    TGtk4ComboBox(user_data).FSelSkipChanged := False;
    position^ := HeldSel.HStart;
  end;

  procedure KeepHeld;
  begin
    { what a handler left (caret, selection, text) stays as it left it }
    if HandlersMoved then
    begin
      Held := False;
      Gtk4SelHoldLeave(TGtk4ComboBox(user_data).FSel, editable,
        @Gtk4ComboSelHoldIdleCB, user_data);
      exit;
    end;
    if not Held then exit;
    Held := False;
    if not Gtk4IsLiveWidgetPointer(user_data) then exit;
    Gtk4SelHoldKeep(TGtk4ComboBox(user_data).FSel, HeldSel, editable,
      @Gtk4ComboSelHoldIdleCB, user_data);
  end;

begin
  Held := False;
  if not Gtk4IsLiveWidgetPointer(user_data) then exit;
  ACombo := TGtk4ComboBox(user_data);
  if ACombo.FImReplacing then
  begin
    Gtk4SelHoldNoteChange(ACombo.FSel);
    exit;
  end;
  { a programmatic write; the flush of the deferred text is typed text. The
    flush is this one emission: what an LCL handler writes below is not. }
  IsFlush := ACombo.FImFlushDeferred;
  ACombo.FImFlushDeferred := False;
  if ACombo.FImFlushing and not IsFlush then
  begin
    Gtk4SelHoldNoteChange(ACombo.FSel);
    exit;
  end;
  ACombo.FTypedMark := False;   { one left by an insertion GTK refused }
  HeldSel := ACombo.FSel;       { its own copy: a handler may run another key }
  Held := Gtk4SelHoldTake(ACombo.FSel);
  Changes0 := ACombo.FSel.Changes;
  Gtk4SelHoldGetCaret(editable, Bound0, Pos0);
  if (new_text = nil) or (new_len <= 0)
  or (Assigned(ACombo.LCLObject) and (csDesigning in ACombo.LCLObject.ComponentState))
  { key-origin gate: paste/programmatic inserts fire no key events }
  or not (ACombo.FImKeyPending or IsFlush) then
  begin
    ApplyHeld;
    exit;
  end;
  SetString(InStr, new_text, new_len);
  if (not IsFlush) and (ACombo.FImPreeditText <> '')
     and (InStr = ACombo.FImPendingKeyText) and (InStr <> ACombo.FImPreeditText) then
  begin
    ApplyHeld;
    if not Gtk4IsLiveWidgetPointer(user_data) then exit;
    ACombo.FImDeferredText := ACombo.FImDeferredText + InStr;
    g_signal_stop_emission_by_name(PGObject(editable), 'insert-text');
    exit;
  end;

  { Typed text -> OnUTF8KeyPress / OnKeyPress, code point by code point, as
    Gtk4EntryDelegateInsertTextCB does for an edit (the text the input method
    gives is the only source of typed characters; measured: an editable combo
    had neither event for a letter, qt5 and gtk2 have both). A key that has no
    text of its own and no composition is not typing: what arrives while it
    is down is a paste (Shift+Insert held, measured) or a drop. The
    composition counts as it was when the key went down too: the simple input
    method closes the preedit before it commits (a dead key ending a
    sequence, gtk_im_context_simple_commit_string). }
  if (not IsFlush) and (ACombo.FImPendingKeyText = '')
  and (ACombo.FImPreeditText = '') and not ACombo.FImKeyPreedit then begin ApplyHeld; exit; end;
  if not ACombo.CanSendLCLMessage then begin ApplyHeld; exit; end;
  if not (ACombo.LCLObject is TWinControl) then begin ApplyHeld; exit; end;
  ACtl := TWinControl(ACombo.LCLObject);
  OutStr := '';
  BytePos := 1;
  while BytePos <= Length(InStr) do
  begin
    CpLen := UTF8CodepointSize(@InStr[BytePos]);
    if CpLen <= 0 then CpLen := 1;
    if BytePos + CpLen - 1 > Length(InStr) then CpLen := Length(InStr) - BytePos + 1;
    UTF8In := Copy(InStr, BytePos, CpLen);
    Inc(BytePos, CpLen);
    UTF8Key := UTF8In;
    Eaten := False;

    if ACtl.IntfUTF8KeyPress(UTF8Key, 1, False) or (UTF8Key = '') then
      Eaten := True;
    if not Gtk4IsLiveWidgetPointer(user_data) or not ACombo.CanSendLCLMessage then begin ApplyHeld; exit; end;

    { no OnKeyPress for a character the UTF-8 stage has replaced (CharCase;
      as in Gtk4EntryDelegateInsertTextCB) }
    if not Eaten and (Length(UTF8Key) = 1) and (UTF8Key = UTF8In) then
    begin
      FillChar(CharMsg{%H-}, SizeOf(CharMsg), 0);
      CharMsg.Msg := CN_CHAR;
      CharMsg.CharCode := Word(UTF8Key[1]);
      NotifyApplicationUserInput(ACtl, CharMsg.Msg);
      if not Gtk4IsLiveWidgetPointer(user_data) or not ACombo.CanSendLCLMessage then begin ApplyHeld; exit; end;
      if (ACombo.DeliverMessage(CharMsg, True) <> 0) or (CharMsg.CharCode = VK_UNKNOWN) then
        Eaten := True
      else
      begin
        if Char(CharMsg.CharCode) <> UTF8Key[1] then
          UTF8Key := Char(CharMsg.CharCode);
        CharMsg.Msg := LM_CHAR;
        NotifyApplicationUserInput(ACtl, CharMsg.Msg);
        if not Gtk4IsLiveWidgetPointer(user_data) or not ACombo.CanSendLCLMessage then begin ApplyHeld; exit; end;
        ACombo.DeliverMessage(CharMsg, True);
        if not Gtk4IsLiveWidgetPointer(user_data) or not ACombo.CanSendLCLMessage then begin ApplyHeld; exit; end;
        if CharMsg.CharCode = VK_UNKNOWN then
          Eaten := True
        else if Char(CharMsg.CharCode) <> UTF8Key[1] then
          UTF8Key := Char(CharMsg.CharCode);
      end;
      if not Gtk4IsLiveWidgetPointer(user_data) or not ACombo.CanSendLCLMessage then begin ApplyHeld; exit; end;
    end;

    if not Eaten then
      OutStr := OutStr + UTF8Key;
  end;

  { a handler that wrote the text ended the write guard (EndEntryWrite): the
    flush is still going on }
  if IsFlush then ACombo.FImFlushing := True;

  if OutStr = InStr then
  begin
    ApplyHeld;
    MarkTyped;
    exit;  { untouched: the native insertion goes on }
  end;

  { the LCL used up or changed the text: replace the native insertion }
  if not Gtk4IsWidget(PGObject(editable)) then exit;
  g_signal_stop_emission_by_name(PGObject(editable), 'insert-text');
  if OutStr = '' then
    KeepHeld
  else
  begin
    ApplyHeld;
    if not Gtk4IsLiveWidgetPointer(user_data) then exit;
    if not Gtk4IsWidget(PGObject(editable)) then exit;
    MarkTyped;
    WasFlushing := ACombo.FImFlushing;
    ACombo.FImReplacing := True;
    ACombo.FImFlushing := True;
    try
      editable^.insert_text(PgChar(OutStr), Length(OutStr), position);
    finally
      { its "changed" reaches the LCL: the combo may be gone }
      if Gtk4IsLiveWidgetPointer(user_data) then
      begin
        ACombo.FImReplacing := False;
        ACombo.FImFlushing := WasFlushing;
      end;
    end;
  end;
end;

procedure Gtk4ComboDelegateInsertAfterCB(editable: PGtkEditable;
  {%H-}new_text: Pgchar; {%H-}new_len: gint; position: Pgint;
  user_data: gpointer); cdecl;
begin
  { AFTER handler: runs once the default insert completed (never for stopped
    emissions). An accepted insert during composition is the IM commit - flush
    the deferred raw key right after it, at the updated position. }
  if not Gtk4IsLiveWidgetPointer(user_data) then exit;
  TGtk4ComboBox(user_data).ComposeKeyGo;
  if TGtk4ComboBox(user_data).FImFlushing then exit;
  if TGtk4ComboBox(user_data).FImDeferredText = '' then exit;
  Gtk4ComboFlushDeferred(TGtk4ComboBox(user_data), editable, position);
end;

procedure Gtk4ComboDelegateFocusLeaveCB(controller: PGtkEventController;
  user_data: gpointer); cdecl;
var
  W: PGtkWidget;
begin
  if not Gtk4IsLiveWidgetPointer(user_data) then exit;
  if TGtk4ComboBox(user_data).FImDeferredText = '' then exit;
  W := gtk_event_controller_get_widget(controller);
  if W <> nil then
    Gtk4ComboFlushDeferred(TGtk4ComboBox(user_data), PGtkEditable(W), nil);
end;

{ ---- entry selection: deferred SelStart transaction (see TGtk4Editable) ---- }

function TGtk4ComboBox.EntryOk: Boolean;
begin
  Result := IsValidHandle and (FEntry <> nil) and Gtk4IsWidget(FEntry) and
    not FEntry^.in_destruction;
end;

function Gtk4ComboBoxSelStartIdleCB(AData: gpointer): gboolean; cdecl;
begin
  Result := G_SOURCE_REMOVE_;
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  { the source is removed by our return value - do not g_source_remove it again }
  TGtk4ComboBox(AData).FPendingSelStartIdle := 0;
  TGtk4ComboBox(AData).ApplyPendingSelStart;
end;

procedure TGtk4ComboBox.CancelPendingSelStart;
begin
  FSelStartPending := False;
  if FPendingSelStartIdle <> 0 then
  begin
    g_source_remove(FPendingSelStartIdle);
    FPendingSelStartIdle := 0;
  end;
end;

procedure TGtk4ComboBox.ApplyPendingSelStart;
var
  APos: Integer;
begin
  if not FSelStartPending then
    Exit;
  APos := FPendingSelStart;
  { clear our state before the native call: set_position may re-enter the LCL }
  CancelPendingSelStart;
  if EntryOk then
    PGtkEditable(FEntry)^.set_position(APos);
end;

function TGtk4ComboBox.DeliverMessage(var Msg; const AIsInputEvent: Boolean
  ): LRESULT;
begin
  Result := inherited DeliverMessage(Msg, AIsInputEvent);
  { a SelStart set by the LCL handler must be in place before GTK continues
    with the native action. The handler may have destroyed this wrapper. }
  if Gtk4IsLiveWidgetPointer(Self) then
    ApplyPendingSelStart;
end;

function TGtk4ComboBox.GetEntrySelStart: Integer;
var
  AStart, AEnd: gint;
begin
  Result := 0;
  if not EntryOk then
    Exit;
  if FSelStartPending then
    Result := FPendingSelStart
  else
  if PGtkEditable(FEntry)^.get_selection_bounds(@AStart, @AEnd) then
    Result := AStart
  else
    Result := PGtkEditable(FEntry)^.get_position;
end;

function TGtk4ComboBox.GetEntrySelLength: Integer;
var
  AStart, AEnd: gint;
begin
  Result := 0;
  if not EntryOk then
    Exit;
  if FSelStartPending then
    Exit; { a pending SelStart collapses the selection when applied }
  if PGtkEditable(FEntry)^.get_selection_bounds(@AStart, @AEnd) then
    Result := AEnd - AStart;
end;

procedure TGtk4ComboBox.SetEntrySelStart(AValue: Integer);
var
  ALen: Integer;
begin
  if not EntryOk then
    Exit;
  FSel.ReselUntil := 0;   { set by code: not put back (TGtk4Entry.SelSetByCode) }
  FSel.Reselect := False;
  { clamp like GTK does on apply (characters, negative = end of text) }
  ALen := g_utf8_strlen(gtk4_editable_get_text(FEntry), -1);
  if AValue < 0 then
    FPendingSelStart := ALen
  else
    FPendingSelStart := Min(AValue, ALen);
  FSelStartPending := True;
  if FPendingSelStartIdle = 0 then
    FPendingSelStartIdle := g_idle_add_full(G_PRIORITY_HIGH,
      @Gtk4ComboBoxSelStartIdleCB, Self, nil);
end;

procedure TGtk4ComboBox.SetEntrySelLength(AValue: Integer);
var
  AStart, AEnd: gint;
  HadSel: Boolean;
  S0, E0: gint;
  Dg: PGtkEditable;
begin
  if not EntryOk then
    Exit;
  FSel.ReselUntil := 0;   { set by code: not put back }
  FSel.Reselect := False;
  if FSelStartPending then
  begin
    { the SelStart/SelLength transaction: one select_region, no collapse }
    AStart := FPendingSelStart;
    CancelPendingSelStart;
  end else
  if not PGtkEditable(FEntry)^.get_selection_bounds(@AStart, @AEnd) then
    AStart := PGtkEditable(FEntry)^.get_position;
  { else AStart = start of the existing selection (GTK2/Win32 semantics) }
  S0 := 0;
  E0 := 0;
  HadSel := PGtkEditable(FEntry)^.get_selection_bounds(@S0, @E0);
  if AValue > 0 then Gtk4SelClaimed;
  PGtkEditable(FEntry)^.select_region(AStart, AStart + AValue);
  { N-294: as TGtk4Entry.SelSetDone - the text gave up the PRIMARY selection
    a moment ago (a character typed over the selection) and claims it again
    here; the late notice of the giving up makes GTK drop the new selection
    (measured with AutoComplete: typing 'a','l' ended as "allpha" instead
    of "alpha" in 6 of 24 runs - the second letter did not replace the
    completed part; 0 of 30 with this). Such a drop is undone for a short
    while (Gtk4SelHoldGuard). }
  if EntryOk then
  begin
    Dg := PGtkEditable(gtk_editable_get_delegate(PGtkEditable(FEntry)));
    if Dg <> nil then
      Gtk4SelHoldGuard(FSel, Dg, HadSel, S0, E0);
  end;
end;

function TGtk4ComboBox.CanFocus: Boolean;
begin
  Result := False;
  if IsWidgetOK and (FEntry <> nil) then
    Result := FEntry^.can_focus;
end;

procedure TGtk4ComboBox.SetFocus;
begin
  if Assigned(LCLObject) and IsWidgetOK and (FEntry <> nil) then
    Gtk4GrabFocusForLCL(FEntry)
  else
    inherited SetFocus;
end;

procedure TGtk4ComboBox.SetDropDownCount(AValue: Integer);
var
  DropH: Integer;
begin
  FDropDownCount := AValue;
  if IsWidgetOK and (FScrollWin <> nil) then
  begin
    DropH := DropDownHeight;
    FScrollWin^.set_size_request(-1, DropH);
  end;
end;

{ DropDownCount rows of 24 pixels; of ItemHeight when the list is owner-drawn
  with rows of one height }
function TGtk4ComboBox.DropDownHeight: Integer;
var
  RowH: Integer;
begin
  if FDropDownCount <= 0 then Exit(200);
  RowH := 24;
  if FOwnerDrawn and (not FOwnerDrawVariable) and (LCLObject is TCustomComboBox)
  and (TCustomComboBoxAccess(LCLObject).ItemHeight > 0) then
    RowH := TCustomComboBoxAccess(LCLObject).ItemHeight;
  Result := FDropDownCount * RowH;
end;

{ Invalidate reaches the rows of the list as well (see TGtk4ListBox.Update) }
procedure TGtk4ComboBox.Update(ARect: PRect);
begin
  inherited Update(ARect);
  if FOwnerDrawn and IsWidgetOK then
    Gtk4OD_RefreshRows(FListView, Self, False);
end;

{ ItemHeight changed: the rows that exist ask the LCL again }
procedure TGtk4ComboBox.OwnerDrawRemeasure;
begin
  if (not FOwnerDrawn) or (not IsWidgetOK) then Exit;
  Gtk4OD_RefreshRows(FListView, Self, True);
  if FScrollWin <> nil then
    FScrollWin^.set_size_request(-1, DropDownHeight);
end;

procedure TGtk4ComboBox.DetachEvents;
var
  ADelegate: PGtkEditable;
begin
  CancelPendingSelStart;
  FImDeferredText := '';
  if FSel.Idle <> 0 then
  begin
    g_source_remove(FSel.Idle);
    FSel.Idle := 0;
  end;
  { Disconnect signals connected to child GObjects (not FWidget).
    DestroyWidget only disconnects FWidget signals. The IM hooks live on the
    entry's GtkText delegate; its key/focus controllers are widget-owned (GTK
    destroys them with the GtkText) and every callback is live-guarded. }
  if (FEntry <> nil) and Gtk4IsWidget(FEntry) then
  begin
    ADelegate := gtk_editable_get_delegate(PGtkEditable(FEntry));
    if ADelegate <> nil then
      g_signal_handlers_disconnect_matched(PGObject(ADelegate),
        [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
  end;
  if FEntry <> nil then
    g_signal_handlers_disconnect_matched(PGObject(FEntry),
      [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
  if FButton <> nil then
    g_signal_handlers_disconnect_matched(PGObject(FButton),
      [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
  if FListView <> nil then
    g_signal_handlers_disconnect_matched(PGObject(FListView),
      [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
  if FSelectionModel <> nil then
    g_signal_handlers_disconnect_matched(PGObject(FSelectionModel),
      [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
  if FPopover <> nil then
    g_signal_handlers_disconnect_matched(PGObject(FPopover),
      [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
  { the owner-draw factory calls back with Self }
  if FODFactory <> nil then
  begin
    g_signal_handlers_disconnect_matched(PGObject(FODFactory),
      [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
    g_object_unref(PGObject(FODFactory));
    FODFactory := nil;
  end;
  inherited DetachEvents;
end;

procedure TGtk4ComboBox.InitializeWidget;
var
  ADelegate: PGtkEditable;
  AKeyRec, AFocusRec: PGtkEventController;
begin
  inherited InitializeWidget;

  { Entry changed → LM_CHANGED }
  g_signal_connect_data(PGObject(FEntry), 'changed',
    TGCallback(@Gtk4ECB_EntryChanged), Self, nil, G_CONNECT_DEFAULT);

  { IM commit-order deferral on the entry's GtkText delegate (see
    Gtk4ComboFlushDeferred); record-only capture key controller + preedit +
    insert-text before/after + focus leave, as TGtk4Entry does. }
  ADelegate := gtk_editable_get_delegate(PGtkEditable(FEntry));
  if ADelegate <> nil then
  begin
    g_signal_connect_data(PGObject(ADelegate), 'insert-text',
      TGCallback(@Gtk4ComboDelegateInsertTextCB), Self, nil, G_CONNECT_DEFAULT);
    { a character typed over a selection (TGtk4SelHold) }
    g_signal_connect_data(PGObject(ADelegate), 'delete-text',
      TGCallback(@Gtk4ComboDelegateDeleteTextCB), Self, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(PGObject(ADelegate), 'notify::selection-bound',
      TGCallback(@Gtk4ComboDelegateSelNotifyCB), Self, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(PGObject(ADelegate), 'notify::cursor-position',
      TGCallback(@Gtk4ComboDelegateSelNotifyCB), Self, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(PGObject(ADelegate), 'insert-text',
      TGCallback(@Gtk4ComboDelegateInsertAfterCB), Self, nil, [G_CONNECT_AFTER]);
    g_signal_connect_data(PGObject(ADelegate), 'preedit-changed',
      TGCallback(@Gtk4ComboDelegatePreeditCB), Self, nil, G_CONNECT_DEFAULT);
    AKeyRec := gtk4_event_controller_key_new;
    gtk_event_controller_set_propagation_phase(AKeyRec, GTK_PHASE_CAPTURE);
    g_signal_connect_data(AKeyRec, 'key-pressed',
      TGCallback(@Gtk4ComboDelegateKeyPressCB), Self, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(AKeyRec, 'key-released',
      TGCallback(@Gtk4ComboDelegateKeyReleaseCB), Self, nil, G_CONNECT_DEFAULT);
    gtk4_widget_add_controller(PGtkWidget(ADelegate), AKeyRec);
    ComposeWatchText(PGtkWidget(ADelegate));
    AFocusRec := gtk4_event_controller_focus_new;
    g_signal_connect_data(AFocusRec, 'leave',
      TGCallback(@Gtk4ComboDelegateFocusLeaveCB), Self, nil, G_CONNECT_DEFAULT);
    gtk4_widget_add_controller(PGtkWidget(ADelegate), AFocusRec);
  end;

  { Button clicked → toggle popover }
  g_signal_connect_data(PGObject(FButton), 'clicked',
    TGCallback(@Gtk4ECB_ButtonClicked), Self, nil, G_CONNECT_DEFAULT);

  { Selection changed → update entry, close popover }
  g_signal_connect_data(PGObject(FSelectionModel), 'selection-changed',
    TGCallback(@Gtk4ECB_SelectionChanged), Self, nil, G_CONNECT_DEFAULT);

  { Row activated (click / Return) → commit the dropdown transaction }
  g_signal_connect_data(PGObject(FListView), 'activate',
    TGCallback(@Gtk4ECB_ListActivate), Self, nil, G_CONNECT_DEFAULT);

  { Popover visibility → dropdown/closeup events }
  g_signal_connect_data(PGObject(FPopover), 'notify::visible',
    TGCallback(@Gtk4ECB_PopoverNotifyVisible), Self, nil, G_CONNECT_DEFAULT);
  PopupKeyAttach(FPopover);
end;

procedure TGtk4ComboBox.DestroyWidget;
begin
  { Ensure popup-related pointers are cleared before base destroy path runs.
    LCL may still query DroppedDown during teardown. }
  FPopover := nil;
  FEntry := nil;
  FButton := nil;
  FListView := nil;
  FScrollWin := nil;
  FSelectionModel := nil;
  FListModel := nil;
  inherited DestroyWidget;
end;

function TGtk4ComboBox.GetDroppedDown: boolean;
begin
  Result := False;
  if not IsWidgetOK then Exit;
  if (FPopover <> nil) and Gtk4IsWidget(FPopover) and (not FPopover^.in_destruction) then
    Result := FPopover^.get_visible;
end;

{ ---- TGtk4DropDown ---- }

procedure Gtk4DropDownSelectedChanged({%H-}AObject: PGObject;
  {%H-}pspec: PGParamSpec; AData: GPointer); cdecl;
var
  Msg: TLMessage;
begin
  if (AData <> nil) and Gtk4IsLiveWidgetPointer(AData) then
  begin
    if TGtk4Widget(AData).InUpdate then
      Exit;
    { GObject may deliver this notification late: a write made by code while
      a notification of the same object is being dispatched (ItemIndex := n in
      OnSelect) is queued and arrives after the BeginUpdate guard is gone.
      Report only an index the LCL does not know yet. }
    if (TGtk4Widget(AData) is TGtk4DropDown) and
       not TGtk4DropDown(AData).TakeIndexChange then
      Exit;
    { Not in an update = the user picked a row (index and model writes by the
      LCL are guarded with BeginUpdate): LM_CHANGED, then LM_SELCHANGE
      (OnSelect) like the editable combo and qt5. }
    FillChar(Msg{%H-}, SizeOf(Msg), #0);
    Msg.Msg := LM_CHANGED;
    TGtk4Widget(AData).DeliverMessage(Msg);
    { OnChange is user code: it may have destroyed or recreated the combo }
    if not Gtk4IsLiveWidgetPointer(AData) then Exit;
    if not TGtk4Widget(AData).CanSendLCLMessage then Exit;
    LCLSendSelectionChangedMsg(TGtk4Widget(AData).LCLObject);
  end;
end;

{ 'toggled' of the internal GtkToggleButton: GtkDropDown opens and closes its
  popover from this button's active state only (gtkdropdown.c button_toggled,
  popover_closed, row_activated), so it is the one place that sees every
  open/close - arrow click, keyboard, SetDroppedDown, Escape, outside click.
  On a row pick GTK deactivates the button before it commits the selection,
  so the order is CloseUp, Change, Select. }
procedure Gtk4DropDownButtonToggled(AButton: PGtkToggleButton; AData: gpointer); cdecl;
var
  ADrop: TGtk4DropDown;
  List, DD: PGtkWidget;
  Sel: guint;
begin
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  ADrop := TGtk4DropDown(AData);
  if not ADrop.CanSendLCLMessage then Exit;
  if not (ADrop.LCLObject is TCustomComboBox) then Exit;
  if csDesigning in ADrop.LCLObject.ComponentState then Exit;
  if gtk_toggle_button_get_active(AButton) then
  begin
    { same order as the editable combo: fill the items just in time, then
      CBN_DROPDOWN. OnGetItems is user code: re-validate afterwards. }
    TCustomComboBox(ADrop.LCLObject).IntfGetItems;
    if not Gtk4IsLiveWidgetPointer(AData) then Exit;
    if not ADrop.CanSendLCLMessage then Exit;
    { OnGetItems closed the list again: its close-up has been delivered }
    if (ADrop.FToggleButton = nil) or
       not gtk_toggle_button_get_active(PGtkToggleButton(ADrop.FToggleButton)) then Exit;
    List := ADrop.FPopupList;
    DD := ADrop.FWidget;
    if (List = nil) or (DD = nil) then
    begin
      { nothing may follow: OnDropDown may close or destroy the combo }
      LCLSendDropDownMsg(TCustomComboBox(ADrop.LCLObject));
      Exit;
    end;
    g_object_ref(PGObject(List));
    g_object_ref(PGObject(DD));
    LCLSendDropDownMsg(TCustomComboBox(ADrop.LCLObject));
    { see Gtk4ECB_PopoverNotifyVisible: ADrop is not touched any more, only
      the two GTK objects held above. N-286. }
    Sel := gtk4_drop_down_get_selected(PGtkDropDown(DD));
    if Sel <> GTK_INVALID_LIST_POSITION then
      Gtk4ListFocusRow(List, Sel);
    g_object_unref(PGObject(DD));
    g_object_unref(PGObject(List));
  end else
    { nothing may follow: OnCloseUp may destroy the combo }
    LCLSendCloseUpMsg(ADrop.LCLObject);
end;

{ 'activate' of the popup's GtkListView, after GtkDropDown's own handler.
  GtkDropDown commits the popup's *selected* row and ignores the activated
  position (gtkdropdown.c row_activated). With no current item nothing is
  selected in the popup, so Return on the focused row closed the list without
  a pick. Commit the activated row in that case, as a user pick. }
procedure Gtk4DropDownRowActivated({%H-}AList: PGtkWidget; APosition: guint;
  AData: gpointer); cdecl;
var
  ADrop: TGtk4DropDown;
begin
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  ADrop := TGtk4DropDown(AData);
  if not ADrop.IsWidgetOK or ADrop.InUpdate then Exit;
  if gtk4_drop_down_get_selected(PGtkDropDown(ADrop.Widget)) <> GTK_INVALID_LIST_POSITION then Exit;
  if not (ADrop.LCLObject is TCustomComboBox) then Exit;
  if Integer(APosition) >= TCustomComboBox(ADrop.LCLObject).Items.Count then Exit;
  gtk4_drop_down_set_selected(PGtkDropDown(ADrop.Widget), APosition);
end;

function Gtk4FindDescendantByClass(AParent: PGtkWidget; const AClassName: string): PGtkWidget;
var
  Child: PGtkWidget;
begin
  Result := nil;
  Child := gtk4_widget_get_first_child(AParent);
  while (Child <> nil) and (Result = nil) do
  begin
    if Get3WidgetClassName(Child) = AClassName then
      Result := Child
    else
      Result := Gtk4FindDescendantByClass(Child, AClassName);
    Child := gtk4_widget_get_next_sibling(Child);
  end;
end;

{ ---- TGtk4DropDown OwnerDraw factory callbacks ---- }

procedure Gtk4DropDownItemDrawFunc({%H-}drawing_area: PGtkDrawingArea;
  cr: Pcairo_t; width: gint; height: gint; user_data: gpointer); cdecl;
var
  Msg: TLMDrawListItem;
  ItemIndex: Integer;
  State: TOwnerDrawState;
  IsSelected: Boolean;
begin
  if user_data = nil then Exit;
  ItemIndex := Integer({%H-}PtrUInt(g_object_get_data(
    PGObject(drawing_area), 'lcl-item-position')));
  IsSelected := Boolean({%H-}PtrUInt(g_object_get_data(
    PGObject(drawing_area), 'lcl-item-selected')));

  State := [odBackgroundPainted];
  if IsSelected then
    Include(State, odSelected);
  { odDisabled / odFocused as on qt5: a disabled control draws its items
    disabled; the current item of the focused control is the focused one
    (the item shown in the closed button is never "selected" for GTK). }
  if not gtk_widget_is_sensitive(PGtkWidget(drawing_area)) then
    Include(State, odDisabled)
  else if (TGtk4Widget(user_data).LCLObject is TCustomComboBox)
  and (TCustomComboBox(TGtk4Widget(user_data).LCLObject).ItemIndex = ItemIndex)
  and TCustomComboBox(TGtk4Widget(user_data).LCLObject).Focused then
    Include(State, odFocused);

  FillChar(Msg{%H-}, SizeOf(Msg), 0);
  Msg.Msg := LM_DrawListItem;
  New(Msg.DrawListItemStruct);
  try
    FillChar(Msg.DrawListItemStruct^, SizeOf(TDrawListItemStruct), 0);
    Msg.DrawListItemStruct^.ItemID := UINT(ItemIndex);
    Msg.DrawListItemStruct^.Area := Rect(0, 0, width, height);
    Msg.DrawListItemStruct^.DC := GTK4WidgetSet.CreateDCForWidget(
      PGtkWidget(drawing_area), nil, cr);
    Msg.DrawListItemStruct^.ItemState := State;
    TGtk4Widget(user_data).DeliverMessage(TLMessage(Msg));
    GTK4WidgetSet.ReleaseDC(0, Msg.DrawListItemStruct^.DC);
  finally
    Dispose(Msg.DrawListItemStruct);
  end;
end;

procedure Gtk4DropDownFactorySetup({%H-}factory: PGtkSignalListItemFactory;
  listitem: PGtkListItem; user_data: gpointer); cdecl;
var
  DrawArea: PGtkDrawingArea;
  ACombo: TCustomComboBox;
  ItemH: Integer;
begin
  if user_data = nil then Exit;
  ACombo := TCustomComboBox(TGtk4Widget(user_data).LCLObject);
  DrawArea := PGtkDrawingArea(gtk_drawing_area_new);
  ItemH := TCustomComboBoxAccess(ACombo).ItemHeight;
  if ItemH <= 0 then
    ItemH := 20; { fallback default }
  gtk4_drawing_area_set_content_height(DrawArea, ItemH);
  gtk4_drawing_area_set_draw_func(DrawArea,
    @Gtk4DropDownItemDrawFunc, user_data, nil);
  gtk4_list_item_set_child(listitem, PGtkWidget(DrawArea));
end;

procedure Gtk4DropDownFactoryBind({%H-}factory: PGtkSignalListItemFactory;
  listitem: PGtkListItem; user_data: gpointer); cdecl;
var
  DrawArea: PGtkDrawingArea;
  Position: guint;
  ACombo: TCustomComboBox;
  MeasureMsg: TLMMeasureItem;
  MeasureStruct: TMeasureItemStruct;
  ItemH: Integer;
begin
  if user_data = nil then Exit;
  Position := gtk4_list_item_get_position(listitem);
  DrawArea := PGtkDrawingArea(gtk4_list_item_get_child(listitem));
  if DrawArea = nil then Exit;

  { Store position and selected state for the draw callback }
  g_object_set_data(PGObject(DrawArea), 'lcl-item-position',
    {%H-}gpointer(PtrUInt(Position)));
  g_object_set_data(PGObject(DrawArea), 'lcl-item-selected',
    {%H-}gpointer(PtrUInt(Ord(gtk4_list_item_get_selected(listitem)))));

  ACombo := TCustomComboBox(TGtk4Widget(user_data).LCLObject);

  { csOwnerDrawVariable: query height via LM_MeasureItem }
  if ACombo.Style.IsVariable then
  begin
    FillChar(MeasureMsg{%H-}, SizeOf(MeasureMsg), 0);
    MeasureMsg.Msg := LM_MeasureItem;
    FillChar(MeasureStruct{%H-}, SizeOf(MeasureStruct), 0);
    MeasureStruct.itemID := Position;
    ItemH := TCustomComboBoxAccess(ACombo).ItemHeight;
    if ItemH <= 0 then
      ItemH := 20;
    MeasureStruct.itemHeight := UINT(ItemH);
    MeasureMsg.MeasureItemStruct := @MeasureStruct;
    TGtk4Widget(user_data).DeliverMessage(TLMessage(MeasureMsg));
    gtk4_drawing_area_set_content_height(DrawArea, Integer(MeasureStruct.itemHeight));
  end;

  { Trigger redraw }
  PGtkWidget(DrawArea)^.queue_draw;
end;

function TGtk4DropDown.CreateWidget(const Params: TCreateParams): PGtkWidget;
var
  StringList: PGtkStringList;
  ItemList: TGtkStringListStrings;
  ACombo: TCustomComboBox;
begin
  FWidgetType := FWidgetType + [wtComboBox];
  StringList := gtk4_string_list_new(nil);
  Result := gtk4_drop_down_new(PGListModel(StringList), nil);

  ACombo := TCustomComboBox(LCLObject);
  if ACombo.Style.IsOwnerDrawn then
  begin
    { OwnerDraw: use GtkSignalListItemFactory for custom rendering }
    FFactory := PGtkSignalListItemFactory(gtk4_signal_list_item_factory_new);
    g_signal_connect_data(PGObject(FFactory), 'setup',
      TGCallback(@Gtk4DropDownFactorySetup), Self, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(PGObject(FFactory), 'bind',
      TGCallback(@Gtk4DropDownFactoryBind), Self, nil, G_CONNECT_DEFAULT);
    gtk4_drop_down_set_factory(PGtkDropDown(Result), PGtkListItemFactory(FFactory));
  end;

  ItemList := TGtkStringListStrings.Create(StringList, LCLObject);
  { see TGtk4ComboBox.CreateWidget }
  if ACombo.Items is TStringList then
    ItemList.Sorted := TStringList(ACombo.Items).Sorted;
  g_object_set_data(PGObject(Result), GtkListItemLCLListTag, ItemList);
  { GtkDropDown takes ownership of the model ref from gtk4_drop_down_new,
    but we passed a floating ref from gtk4_string_list_new, so no unref needed. }
end;

procedure TGtk4DropDown.DetachEvents;
begin
  { Disconnect signals on FFactory (not FWidget) }
  if FFactory <> nil then
    g_signal_handlers_disconnect_matched(PGObject(FFactory),
      [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
  { the internal toggle button is a child object: the base disconnect does
    not reach it }
  if FToggleButton <> nil then
  begin
    g_signal_handlers_disconnect_matched(PGObject(FToggleButton),
      [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
    g_object_unref(PGObject(FToggleButton));
    FToggleButton := nil;
  end;
  if FPopupList <> nil then
  begin
    g_signal_handlers_disconnect_matched(PGObject(FPopupList),
      [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
    g_object_unref(PGObject(FPopupList));
    FPopupList := nil;
  end;
  inherited DetachEvents;
end;

{ The end of a guarded write (index, text, items): whatever the native index
  is now, the LCL caused it. }
procedure TGtk4DropDown.EndUpdate;
begin
  inherited EndUpdate;
  if (not InUpdate) and IsWidgetOK then
    FKnownIndex := GetItemIndex;
end;

function TGtk4DropDown.OwnerDrawn: Boolean;
begin
  Result := FFactory <> nil;
end;

function TGtk4DropDown.TakeIndexChange: Boolean;
var
  Cur: Integer;
begin
  Result := False;
  if not IsWidgetOK then Exit;
  Cur := GetItemIndex;
  if Cur = FKnownIndex then Exit;
  FKnownIndex := Cur;
  Result := True;
end;

procedure TGtk4DropDown.InitializeWidget;
begin
  inherited InitializeWidget;
  FKnownIndex := GetItemIndex;
  g_signal_connect_data(FWidget, 'notify::selected',
    TGCallback(@Gtk4DropDownSelectedChanged), Self, nil, G_CONNECT_DEFAULT);
  if FToggleButton = nil then
  begin
    FToggleButton := GetInternalToggleButton;
    if FToggleButton <> nil then
    begin
      g_object_ref(PGObject(FToggleButton));
      g_signal_connect_data(FToggleButton, 'toggled',
        TGCallback(@Gtk4DropDownButtonToggled), Self, nil, G_CONNECT_DEFAULT);
    end;
  end;
  if FPopupList = nil then
  begin
    { the popover is the dropdown's last child; the button shows the current
      item without a list view }
    FPopupList := Gtk4FindDescendantByClass(FWidget, 'GtkListView');
    if FPopupList <> nil then
    begin
      g_object_ref(PGObject(FPopupList));
      g_signal_connect_data(FPopupList, 'activate',
        TGCallback(@Gtk4DropDownRowActivated), Self, nil, [G_CONNECT_AFTER]);
      PopupKeyAttach(FPopupList^.get_ancestor(gtk_popover_get_type));
    end;
  end;
end;

function TGtk4DropDown.GetItemIndex: Integer;
var
  Sel: guint;
begin
  Result := -1;
  if IsWidgetOK then
  begin
    Sel := gtk4_drop_down_get_selected(PGtkDropDown(FWidget));
    if Sel <> GTK_INVALID_LIST_POSITION then
      Result := Integer(Sel);
  end;
end;

procedure TGtk4DropDown.SetItemIndex(AValue: Integer);
begin
  if IsWidgetOK then
  begin
    if AValue < 0 then
      gtk4_drop_down_set_selected(PGtkDropDown(FWidget), GTK_INVALID_LIST_POSITION)
    else
      gtk4_drop_down_set_selected(PGtkDropDown(FWidget), guint(AValue));
  end;
end;

function TGtk4DropDown.getText: String;
var
  Idx: Integer;
  Model: PGListModel;
begin
  Result := '';
  if not IsWidgetOK then Exit;
  Idx := GetItemIndex;
  if Idx < 0 then Exit;
  Model := gtk4_drop_down_get_model(PGtkDropDown(FWidget));
  if Model <> nil then
    Result := StrPas(gtk4_string_list_get_string(PGtkStringList(Model), guint(Idx)));
end;

procedure TGtk4DropDown.setText(const AValue: String);
var
  Model: PGListModel;
  i: Integer;
  Cnt: guint;
  S: Pgchar;
begin
  if not IsWidgetOK then Exit;
  Model := gtk4_drop_down_get_model(PGtkDropDown(FWidget));
  if Model = nil then Exit;
  Cnt := g_list_model_get_n_items(Model);
  for i := 0 to Integer(Cnt) - 1 do
  begin
    S := gtk4_string_list_get_string(PGtkStringList(Model), guint(i));
    if (S <> nil) and (StrPas(S) = AValue) then
    begin
      { a write by code is not a user pick: no LM_CHANGED/LM_SELCHANGE }
      BeginUpdate;
      try
        SetItemIndex(i);
      finally
        EndUpdate;
      end;
      Exit;
    end;
  end;
  { String not found — deselect }
  BeginUpdate;
  try
    SetItemIndex(-1);
  finally
    EndUpdate;
  end;
end;

function TGtk4DropDown.EatArrowKeys(const AKey: Word): Boolean;
begin
  Result := AKey in [VK_UP, VK_DOWN];
end;

{ no text: character keys come as key presses, see TGtk4Button }
function TGtk4DropDown.KeyControllerUsesIM: Boolean;
begin
  Result := False;
end;

{ The focus is on the internal toggle button, which takes Return and Space
  (they open the list) before the LCL key controller of the GtkDropDown sees
  them (measured: no OnKeyDown, and Return did not reach the default button).
  Keys typed while the list is open belong to the popup - another native, this
  controller does not get them. }
function TGtk4DropDown.HasKeyCapture: Boolean;
begin
  Result := True;
end;

function TGtk4DropDown.WantsKeyAtCapture(keyval: guint; state: TGdkModifierType): Boolean;
begin
  Result := ((keyval = GDK_KEY_Return) or (keyval = GDK_KEY_KP_Enter) or
             (keyval = GDK_KEY_ISO_Enter) or
             (keyval = GDK_KEY_space) or (keyval = GDK_KEY_KP_Space))
    and (state * [GDK_CONTROL_MASK, GDK_MOD1_MASK] = []);
end;

{ Up/Down on the closed combo pick the previous/next item (qt5, gtk2);
  GtkDropDown has no such key. A pick by the user: set_selected outside an
  update goes the way of a row picked in the list (Gtk4DropDownSelectedChanged). }
function TGtk4DropDown.KeyLeftByLCL(AVK: Word; state: TGdkModifierType): Boolean;
var
  Idx, N: Integer;
  Model: PGListModel;
begin
  Result := False;
  if AVK = VK_F4 then
  begin
    if not IsWidgetOK or InUpdate then Exit;
    Model := gtk4_drop_down_get_model(PGtkDropDown(FWidget));
    if Model = nil then Exit;
    Result := Gtk4ComboF4(GetDroppedDown, state, g_list_model_get_n_items(Model));
    { nothing of Self after this: OnDropDown / OnCloseUp are user code }
    if Result then
      SetDroppedDown(not GetDroppedDown);
    Exit;
  end;
  { N-290: PageDown/PageUp go one item on like Down/Up, Home/End to the first
    and the last one (measured on qt5) }
  if not (AVK in [VK_UP, VK_DOWN, VK_PRIOR, VK_NEXT, VK_HOME, VK_END]) then Exit;
  { N-292: the modifiers as QComboBox::keyPressEvent takes them (measured on
    qt5): Up not with Ctrl, Down neither with Ctrl nor with Alt (Alt+Down
    opens the list); PageUp, PageDown, Home and End with any }
  if (AVK = VK_UP) and (GDK_CONTROL_MASK in state) then Exit;
  if (AVK = VK_DOWN) and (state * [GDK_CONTROL_MASK, GDK_MOD1_MASK] <> []) then Exit;
  if not IsWidgetOK or GetDroppedDown then Exit;
  Result := True;
  Model := gtk4_drop_down_get_model(PGtkDropDown(FWidget));
  if Model = nil then Exit;
  N := Integer(g_list_model_get_n_items(Model));
  Idx := GetItemIndex;
  case AVK of
    VK_DOWN, VK_NEXT: Inc(Idx);
    VK_UP, VK_PRIOR: Dec(Idx);
    VK_HOME: Idx := 0;
    else Idx := N - 1;
  end;
  if (Idx < 0) or (Idx >= N) or (Idx = GetItemIndex) then Exit;
  gtk4_drop_down_set_selected(PGtkDropDown(FWidget), guint(Idx));
end;

{ N-290: a character typed on the combo. Closed: the item found becomes the
  current one, a pick by the user like Up/Down (qt5). Open: the list goes
  there, and Return or a click picks. }
function TGtk4DropDown.TypeAheadKey(keyval: guint; state: TGdkModifierType): Boolean;
var
  Found, Cur: guint;
  Model: PGListModel;
  Sel: PGtkSelectionModel;
begin
  Result := False;
  if not IsWidgetOK then Exit;
  if csDesigning in LCLObject.ComponentState then Exit;
  Model := gtk4_drop_down_get_model(PGtkDropDown(FWidget));
  if Model = nil then Exit;
  if GetDroppedDown then
  begin
    if (FPopupList = nil) or not Gtk4IsWidget(FPopupList) then Exit;
    { the list has a selection of its own, which follows the keyboard }
    Sel := gtk4_list_view_get_model(PGtkListView(FPopupList));
    if Sel = nil then Exit;
    Cur := gtk4_single_selection_get_selected(PGtkSingleSelection(Sel));
    Result := TypeAheadFind(Model, Cur, keyval, state, Found);
    if Result and (Found <> GTK_INVALID_LIST_POSITION) then
      Gtk4ListFocusRow(FPopupList, Found);
  end
  else
  begin
    if InUpdate then Exit;
    Cur := gtk4_drop_down_get_selected(PGtkDropDown(FWidget));
    Result := TypeAheadFind(Model, Cur, keyval, state, Found);
    { nothing may follow: OnChange / OnSelect are user code }
    if Result and (Found <> GTK_INVALID_LIST_POSITION) and (Found <> Cur) then
      gtk4_drop_down_set_selected(PGtkDropDown(FWidget), Found);
  end;
end;

function TGtk4DropDown.CanFocus: Boolean;
begin
  Result := IsWidgetOK and FWidget^.can_focus;
end;

procedure TGtk4DropDown.SetFocus;
begin
  if IsWidgetOK then
    Gtk4GrabFocusForLCL(FWidget)
  else
    inherited SetFocus;
end;

function TGtk4DropDown.GetInternalToggleButton: PGtkWidget;
begin
  { GtkDropDown is a final type (cannot be subclassed), but it opens/closes its
    popover purely from its internal GtkToggleButton's active state
    (gtkdropdown.c: button_toggled -> gtk_popover_popup/popdown). The button is
    the first child of the dropdown node (gtkdropdown.ui: first <child> is the
    "button" GtkToggleButton, second is the popover). Return it so DroppedDown
    can drive it; return nil (caller no-ops) if the structure ever differs. }
  Result := nil;
  if not IsWidgetOK then
    exit;
  Result := gtk4_widget_get_first_child(Widget);
  if (Result <> nil) and (Get3WidgetClassName(Result) <> 'GtkToggleButton') then
    Result := nil;
end;

procedure TGtk4DropDown.SetDroppedDown(AValue: boolean);
var
  ABtn: PGtkWidget;
begin
  ABtn := GetInternalToggleButton;
  if ABtn = nil then
    Exit;
  { N-290: set_active emits 'toggled' - OnDropDown / OnCloseUp, user code -
    and notifies 'active' on the button afterwards. A handler that makes the
    LCL re-create the handle (Style := ...) destroyed the button in between
    (measured: two GLib criticals from that notify). Nothing of Self is
    touched after the call. }
  g_object_ref(PGObject(ABtn));
  { Pass compile-time gboolean literals, matching the rest of the widgetset. }
  if AValue then
    gtk_toggle_button_set_active(PGtkToggleButton(ABtn), True)
  else
    gtk_toggle_button_set_active(PGtkToggleButton(ABtn), False);
  g_object_unref(PGObject(ABtn));
end;

function TGtk4DropDown.GetDroppedDown: boolean;
var
  ABtn: PGtkWidget;
begin
  Result := False;
  ABtn := GetInternalToggleButton;
  if ABtn <> nil then
    Result := gtk_toggle_button_get_active(PGtkToggleButton(ABtn)) <> False;
end;

{ TGtk4Button }

function TGtk4Button.getLayout: Integer;
begin
  Result := FLayout;
end;

function TGtk4Button.getMargin: Integer;
begin
  Result := FMargin;
end;

procedure TGtk4Button.SetLayout(AValue: Integer);
begin
  FLayout := AValue;
  if IsWidgetOk then
  begin
    { GTK4: set_image_position removed. Layout via margin/spacing. }
    SetMargin(FMargin);
    SetSpacing(FSpacing);
  end;
end;

procedure TGtk4Button.SetMargin(AValue: Integer);
var
  AChild: PGtkWidget;
begin
  FMargin := AValue;
  if not IsWidgetOk then Exit;
  { GTK4: GtkButton.set_alignment removed. Use halign/valign on child. }
  AChild := gtk4_button_get_child(PGtkButton(FWidget));
  if AChild = nil then Exit;
  if AValue < 0 then
  begin
    { Margin = -1 → center content (default) }
    AChild^.set_halign(GTK_ALIGN_CENTER);
    AChild^.set_valign(GTK_ALIGN_CENTER);
    AChild^.set_margin_start(0);
    AChild^.set_margin_end(0);
    AChild^.set_margin_top(0);
    AChild^.set_margin_bottom(0);
  end else
  begin
    { Push content toward the layout edge by AValue pixels }
    case TGtkPositionType(FLayout) of
      GTK_POS_LEFT:
      begin
        AChild^.set_halign(GTK_ALIGN_START);
        AChild^.set_valign(GTK_ALIGN_CENTER);
        AChild^.set_margin_start(AValue);
        AChild^.set_margin_end(0);
        AChild^.set_margin_top(0);
        AChild^.set_margin_bottom(0);
      end;
      GTK_POS_RIGHT:
      begin
        AChild^.set_halign(GTK_ALIGN_END);
        AChild^.set_valign(GTK_ALIGN_CENTER);
        AChild^.set_margin_start(0);
        AChild^.set_margin_end(AValue);
        AChild^.set_margin_top(0);
        AChild^.set_margin_bottom(0);
      end;
      GTK_POS_TOP:
      begin
        AChild^.set_halign(GTK_ALIGN_CENTER);
        AChild^.set_valign(GTK_ALIGN_START);
        AChild^.set_margin_start(0);
        AChild^.set_margin_end(0);
        AChild^.set_margin_top(AValue);
        AChild^.set_margin_bottom(0);
      end;
      GTK_POS_BOTTOM:
      begin
        AChild^.set_halign(GTK_ALIGN_CENTER);
        AChild^.set_valign(GTK_ALIGN_END);
        AChild^.set_margin_start(0);
        AChild^.set_margin_end(0);
        AChild^.set_margin_top(0);
        AChild^.set_margin_bottom(AValue);
      end;
    end;
  end;
end;

procedure TGtk4Button.SetSpacing(AValue: Integer);
var
  AChild: PGtkWidget;
  AImage: PGtkWidget;
begin
  FSpacing := AValue;
  if AValue < 0 then
    FSpacing := 2;
  if not IsWidgetOk then Exit;
  { GTK4: image-spacing style property removed. Set margin on the image
    widget inside the button's child box, layout-aware. }
  AChild := gtk4_button_get_child(PGtkButton(FWidget));
  if AChild = nil then Exit;
  { The child is a GtkBox when both image and label are present.
    Find the first child (image) via GTK4 widget iteration. }
  if not g_type_check_instance_is_a(PGTypeInstance(AChild), gtk_box_get_type()) then
    Exit;
  AImage := gtk4_widget_get_first_child(AChild);
  if AImage = nil then Exit;
  if AValue < 0 then
    AValue := 0;
  { Clear all spacing margins first }
  AImage^.set_margin_start(0);
  AImage^.set_margin_end(0);
  AImage^.set_margin_top(0);
  AImage^.set_margin_bottom(0);
  { Apply spacing to the edge facing the label, based on layout }
  case TGtkPositionType(FLayout) of
    GTK_POS_LEFT:   AImage^.set_margin_end(AValue);
    GTK_POS_RIGHT:  AImage^.set_margin_start(AValue);
    GTK_POS_TOP:    AImage^.set_margin_bottom(AValue);
    GTK_POS_BOTTOM: AImage^.set_margin_top(AValue);
  end;
end;

procedure TGtk4Button.ButtonClicked(pData: pointer); cdecl;
var
  Wrapper: TGtk4Widget;
begin
  if TObject(pdata) is TCustomButton then
  begin
    { In design mode the designer must handle clicks, not the button itself.
      GTK4 'clicked' signal bypasses the LCL message queue so the designer's
      IsDesignMsg filter never sees it — skip Click entirely. }
    if csDesigning in TCustomButton(pdata).ComponentState then
      Exit;
    { the data of this signal is the LCL button: its wrapper tells whether a
      mouse handler freed it }
    Wrapper := nil;
    if TCustomButton(pdata).HandleAllocated then
      Wrapper := TGtk4Widget(TCustomButton(pdata).Handle);
    if (Wrapper <> nil) and Gtk4DeferredQueueHasButtonEventFor(Wrapper) then
      Gtk4FlushMouseBeforeClick;
    if (Wrapper <> nil) and
       (not Gtk4IsLiveWidgetPointer(Pointer(Wrapper)) or (Pointer(Wrapper.LCLObject) <> pdata)) then
      Exit;
    TCustomButton(pdata).Click;
  end;
end;

procedure TGtk4Button.SetImage(AImage: TBitmap);
begin
  if Assigned(fImage) then
    fImage.free;
  fImage:=AImage;
end;

function TGtk4Button.getText: String;
var
  AChild, AItem: PGtkWidget;
  p: PgChar;
begin
  Result := '';
  if not IsWidgetOK then Exit;
  { When a glyph is shown the button child is a GtkBox (image+label), not the
    button's internal label, so gtk_button_get_label() returns empty. Read the
    caption from the box's label instead — symmetric with setText. Without this,
    TWinControl.RealGetText reads '' back into TControl.Caption once the handle
    exists, and the next RebuildButtonChild (from SetLayout/Margin/Spacing)
    rebuilds the box with an empty label, wiping the visible text. }
  AChild := gtk4_button_get_child(PGtkButton(FWidget));
  if (AChild <> nil) and g_type_check_instance_is_a(
      PGTypeInstance(AChild), gtk_box_get_type()) then
  begin
    AItem := gtk4_widget_get_first_child(AChild);
    while AItem <> nil do
    begin
      if g_type_check_instance_is_a(
          PGTypeInstance(AItem), gtk_label_get_type()) then
      begin
        p := PGtkLabel(AItem)^.get_label();
        if p <> nil then
          Result := ReplaceUnderscoresWithAmpersands(p);
        Exit;
      end;
      AItem := gtk4_widget_get_next_sibling(AItem);
    end;
  end;
  p := PGtkButton(FWidget)^.get_label();
  if p <> nil then
    Result := ReplaceUnderscoresWithAmpersands(p);
end;

procedure TGtk4Button.setText(const AValue: String);
var
  AChild, AItem: PGtkWidget;
  AText: PgChar;
begin
  if not IsWidgetOk then Exit;
  AText := PgChar(ReplaceAmpersandsWithUnderscores(AValue));
  AChild := gtk4_button_get_child(PGtkButton(FWidget));
  { If child is a GtkBox (image+label layout), find and update the label }
  if (AChild <> nil) and g_type_check_instance_is_a(
      PGTypeInstance(AChild), gtk_box_get_type()) then
  begin
    AItem := gtk4_widget_get_first_child(AChild);
    while AItem <> nil do
    begin
      if g_type_check_instance_is_a(
          PGTypeInstance(AItem), gtk_label_get_type()) then
      begin
        PGtkLabel(AItem)^.set_label(AText);
        Exit;
      end;
      AItem := gtk4_widget_get_next_sibling(AItem);
    end;
  end;
  { Fallback: standard label }
  PGtkButton(FWidget)^.set_label(AText);
end;

{ N-296: of the buttons, check boxes and radio buttons of the form of B whose
  caption has the letter AChar marked: the one after the focused one, else
  the first. nil when there are not two (the other one is a tab, a label ...:
  GTK's way then). }
function Gtk4NextOfMnemonicGroup(B: TGtk4Widget; AChar: guint32): TGtk4Widget;
var
  First, Next: TGtk4Widget;
  N: Integer;
  TakeNext: Boolean;

  procedure Look(AParent: TWinControl);
  var
    i: Integer;
    C: TWinControl;
    H: TGtk4Widget;
  begin
    for i := 0 to AParent.ControlCount - 1 do
      if AParent.Controls[i] is TWinControl then
      begin
        C := TWinControl(AParent.Controls[i]);
        if not C.HandleAllocated or not C.CanFocus then Continue;
        H := TGtk4Widget(C.Handle);
        if Gtk4IsLiveWidgetPointer(H) and (H is TGtk4Button) and IsAccel(Word(AChar), C.Caption) then
        begin
          Inc(N);
          if First = nil then First := H;
          if TakeNext and (Next = nil) then Next := H;
          if H = Gtk4CurrentFocusCtl then TakeNext := True;
        end;
        Look(C);
      end;
  end;

var
  AForm: TCustomForm;
begin
  Result := nil;
  if (AChar <= 32) or (AChar > $FFFF) or not (B.LCLObject is TControl) then Exit;
  AForm := GetParentForm(TControl(B.LCLObject));
  if AForm = nil then Exit;
  First := nil;
  Next := nil;
  N := 0;
  TakeNext := False;
  Look(AForm);
  if N < 2 then Exit;
  if Next <> nil then Result := Next else Result := First;
end;

{ N-295: the mnemonic of a button, a toggle box, a check box or a radio
  button. GTK runs it from the window, before any control gets the key, and
  takes Alt+Shift+letter for it as well (Shift is a consumed modifier there).
  - Alt+Shift+letter: to the LCL instead, as a key of the focused control -
    OnKeyDown and KeyPreview see it and can take it, a menu shortcut comes
    first, and TWinControl.DialogChar presses the button (measured on qt5:
    the key-down of the letter, then the click; gtk4 clicked without one).
    Alt+letter stays with GTK: qt5 has no key-down for it either.
  - Alt+letter on a check box or a radio button: the focus goes there too,
    as GtkToggleButton does for itself (gtk_toggle_button_mnemonic_activate)
    and as qt5 and gtk2 do (measured); GTK activates it after this.
  Handlers of the program run in both. }
function Gtk4ButtonMnemonicCB(AWidget: PGtkWidget; group_cycling: gboolean;
  Data: gpointer): gboolean; cdecl;
var
  B, Tgt: TGtk4Widget;
  TL: PGtkWidget;
  Ev: PGdkEvent;
  AState: TGdkModifierType;
  AKeyval, AKeycode: guint;
  Event: TGdkEvent;
  UTF8Buf: array[0..6] of char;
begin
  Result := False;
  if (Data = nil) or not Gtk4IsLiveWidgetPointer(Data) then Exit;
  B := TGtk4Widget(Data);
  if not B.CanSendLCLMessage or not B.IsWidgetOK then Exit;
  if csDesigning in B.LCLObject.ComponentState then Exit;
  TL := AWidget^.get_ancestor(gtk_window_get_type);
  Ev := Gtk4WindowCurrentKeyPress(TL);
  if Ev <> nil then
  begin
    AState := gdk4_event_get_modifier_state(Ev);
    AKeyval := gdk4_key_event_get_keyval(Ev);
    { any character: LM_SYSCHAR carries one byte, so DialogChar presses
      nothing for the others - as on qt5 and gtk2 (N-296, measured with
      Alt+Shift+O-umlaut: the key-down and no click) }
    if (GDK_SHIFT_MASK in AState) and (gdk_keyval_to_unicode(AKeyval) > 32) then
    begin
      Tgt := Gtk4CurrentFocusCtl;
      { no control of this window has the focus of the LCL: GTK's way }
      if (Tgt = nil) or not Gtk4CurrentFocusInWindow(PGObject(TL))
         or not Tgt.CanSendLCLMessage then Exit;
      AKeycode := gdk4_key_event_get_keycode(Ev);
      UTF8Buf[0] := #0;
      Gtk4BuildKeyEvent(AKeyval, AKeycode, AState, True, True, Event, UTF8Buf);
      Tgt.GtkEventKey(Tgt.Widget, @Event, True, [kpKeyDown, kpChar]);
      Exit(True);
    end;
  end;
  if group_cycling then
  begin
    { two or more with one letter: nothing is pressed, the focus goes round.
      GTK starts after the mnemonic used last (the second button first,
      measured); qt5 and gtk2 start with the first one }
    if Ev <> nil then
    begin
      Tgt := Gtk4NextOfMnemonicGroup(B, gdk_keyval_to_unicode(AKeyval));
      if Tgt <> nil then
      begin
        Tgt.SetFocus;
        Result := True;
      end;
    end;
    Exit;
  end;
  if (B is TGtk4CheckBox) and (B.LCLObject is TWinControl)
     and TWinControl(B.LCLObject).CanFocus then
  begin
    B.SetFocus;
    { OnExit took the control away or made its handle anew: AWidget, kept by
      the emission, is not to be activated (a radio button would still
      uncheck the others of its group). One that OnExit only hid or disabled
      is: qt5 and gtk2 do it (measured, N-296). }
    if not Gtk4IsLiveWidgetPointer(Data) or (TGtk4Widget(Data).Widget <> AWidget)
       or (AWidget^.get_ancestor(gtk_window_get_type) = nil) then
      Result := True;
  end;
end;

function TGtk4Button.CreateWidget(const Params: TCreateParams): PGtkWidget;
var
  btn:PGtkButton absolute Result;
begin
  Result := PGtkWidget(TGtkButton.new);

  btn^.set_use_underline(true);
  g_signal_connect_data(btn, 'mnemonic-activate',
    TGCallback(@Gtk4ButtonMnemonicCB), Self, nil, G_CONNECT_DEFAULT);

  g_signal_connect_data(btn,'clicked',
        TGCallback(@TGtk4Button.ButtonClicked), LCLObject, nil, G_CONNECT_DEFAULT);

  { no csClickEvents (TCustomButton takes it out itself): with it the LCL
    clicks on LM_LBUTTONUP, and GTK's 'clicked' is the click here }

  FMargin := -1;
  FLayout := ord(GTK_POS_LEFT);
  FSpacing := 2; // default gtk4 spacing is 2
end;

destructor TGtk4Button.Destroy;
begin
  SetImage(nil);
  inherited Destroy;
end;

{ Button, toggle, check box, radio button: no input method context on the key
  controller. The context takes the press of every character key and of the
  space bar before the controller emits key-pressed (GtkIMContextSimple commits
  any non-control keyval), so OnKeyDown never came for them and GTK's own
  space binding of the button never ran: Space neither clicked a button nor
  toggled a check box (measured; qt5 and gtk2 do both). These controls take no
  text, so nothing is composed in them. }
{ arrow keys on a button move the focus to the neighbouring control }
function TGtk4Button.ArrowKeysToLCL: Boolean;
begin
  Result := True;
end;

function TGtk4Button.KeyControllerUsesIM: Boolean;
begin
  Result := False;
end;

function TGtk4Button.IsWidgetOk: Boolean;
begin
  Result := (FWidget <> nil) and Gtk4IsButton(FWidget);
end;

procedure TGtk4Button.SetDefault(const ADefault: Boolean);
begin
  { GTK4 removed can-default; the binding's set_can_default helper
    redirects to set_can_focus, which made the LCL's active-default
    bookkeeping (WSSetDefault passes FActive) turn the Default button
    UNFOCUSABLE whenever another control became the active default —
    tabbing back to the OK button stopped working. receives_default is
    the GTK4 property for default-button semantics and does not touch
    focusability. Return-key activation itself is LCL-driven
    (TCustomForm.DefaultControl), same as gtk2 where the native
    grab_default call is commented out. }
  if IsWidgetOk then
    GetContainerWidget^.set_receives_default(ADefault);
end;

{ TGtk4ToggleButton }
procedure Gtk4Toggled(AWidget: PGtkToggleButton; AData: gPointer); cdecl;
var
  Msg: TLMessage;
  SavedWidget: TGtk4Widget;
  SavedOld, PendingNew: TCheckBoxState;
  StateWritten: Boolean;
begin
  if not Gtk4IsLiveWidgetPointer(AData) then Exit;
  { Design mode: a click toggles the native GtkCheckButton state; do not
    report it back to the LCL or the design-time Checked/State would be
    corrupted. The designer handles the click for selection. }
  if (TGtk4Widget(AData).LCLObject <> nil) and
     (csDesigning in TGtk4Widget(AData).LCLObject.ComponentState) then
    Exit;
  FillChar(Msg{%H-}, SizeOf(Msg), 0);
  Msg.Msg := LM_CHANGED;
  if (TGtk4Widget(AData).LCLObject <> nil) and not TGtk4Widget(AData).InUpdate then
  begin
    { Only the control that was clicked: the peer of a radio group that GTK
      unchecks first (gtk_check_button_set_active) has no mouse message of its
      own waiting, and the group is in the middle of its change then. }
    if Gtk4DeferredQueueHasButtonEventFor(TGtk4Widget(AData)) then
    begin
      { GTK has changed the state already; a mouse handler that reads Checked
        gets the state before the click, as with qt5 and gtk2 (their mouse
        messages come before the toggle). }
      if TGtk4Widget(AData) is TGtk4CheckBox then
        PendingNew := TGtk4CheckBox(AData).GetState
      else
        PendingNew := cbUnchecked;
      SavedWidget := Gtk4ToggleFlushWidget;
      SavedOld := Gtk4ToggleFlushOld;
      if TGtk4Widget(AData) is TGtk4CheckBox then
        Gtk4ToggleFlushOld := TGtk4CheckBox(AData).FLastState
      else if gtk_toggle_button_get_active(AWidget) then
        Gtk4ToggleFlushOld := cbUnchecked
      else
        Gtk4ToggleFlushOld := cbChecked;
      Gtk4ToggleFlushWidget := TGtk4Widget(AData);
      try
        Gtk4FlushMouseBeforeClick;
      finally
        StateWritten := Gtk4ToggleFlushWidget <> TGtk4Widget(AData);
        Gtk4ToggleFlushWidget := SavedWidget;
        Gtk4ToggleFlushOld := SavedOld;
      end;
      if not Gtk4IsLiveWidgetPointer(AData) or (TGtk4Widget(AData).LCLObject = nil) then Exit;
      { A handler wrote a state of its own, which the LCL has reported: the
        click now toggles that one, as it does where the mouse messages come
        before the toggle (measured, qt5 and gtk2). A radio button gets the
        state GTK had given it; the AllowGrayed cycle is UserToggled's, from
        the written state. Writing a radio button changes its group peers,
        whose handlers may free this one. }
      if StateWritten then
      begin
        TGtk4Widget(AData).BeginUpdate;
        try
          if TGtk4Widget(AData) is TGtk4RadioButton then
            TGtk4CheckBox(AData).SetState(PendingNew)
          else if TGtk4Widget(AData) is TGtk4CheckBox then
          begin
            if not TCustomCheckBox(TGtk4Widget(AData).LCLObject).AllowGrayed then
            begin
              if TGtk4CheckBox(AData).GetState = cbUnchecked then
                TGtk4CheckBox(AData).SetState(cbChecked)
              else
                TGtk4CheckBox(AData).SetState(cbUnchecked);
            end;
          end else
            gtk_toggle_button_set_active(AWidget, not gtk_toggle_button_get_active(AWidget));
        finally
          if Gtk4IsLiveWidgetPointer(AData) then
            TGtk4Widget(AData).EndUpdate;
        end;
        if not Gtk4IsLiveWidgetPointer(AData) or (TGtk4Widget(AData).LCLObject = nil) then Exit;
      end;
    end;
    if TGtk4Widget(AData) is TGtk4CheckBox then
      TGtk4CheckBox(AData).UserToggled;
    TGtk4Widget(AData).DeliverMessage(Msg, False);
  end;
end;

procedure TGtk4ToggleButton.InitializeWidget;
begin
  inherited InitializeWidget;
  g_signal_connect_data(FWidget, 'toggled', TGCallback(@Gtk4Toggled), Self, nil, G_CONNECT_DEFAULT);
  g_signal_connect_data(FWidget, 'mnemonic-activate', TGCallback(@Gtk4ButtonMnemonicCB), Self, nil, G_CONNECT_DEFAULT);
end;

function TGtk4ToggleButton.CreateWidget(const Params: TCreateParams): PGtkWidget;
var
  btn: PGtkToggleButton;
begin
  btn := TGtkToggleButton.new;
  btn^.use_underline := True;
  Result := PGtkWidget(btn);
end;

{ TGtk4CheckBox }

function TGtk4CheckBox.GetState: TCheckBoxState;
begin
  Result := cbUnchecked;
  if IsWidgetOk then
  begin
    { GTK4: GtkCheckButton has its own API, not inherited from GtkToggleButton. }
    if gtk4_check_button_get_inconsistent(PGtkCheckButton(FWidget)) then
      Result := cbGrayed
    else
    if gtk4_check_button_get_active(PGtkCheckButton(FWidget)) then
      Result := cbChecked;
  end;
end;

{ A native toggle that was not written by the LCL (user click, key, or the
  group peer of a radio button). GtkCheckButton only flips 'active'; with
  AllowGrayed the LCL contract is the three-step cycle unchecked -> grayed ->
  checked -> unchecked (qt5/gtk2), so put the native widget into the next state
  of the cycle before the single LM_CHANGED is delivered. }
procedure TGtk4CheckBox.UserToggled;
var
  Next: TCheckBoxState;
begin
  if not IsWidgetOk then Exit;
  if (LCLObject is TCustomCheckBox) and TCustomCheckBox(LCLObject).AllowGrayed
     and not (Self is TGtk4RadioButton) then
  begin
    case FLastState of
      cbUnchecked: Next := cbGrayed;
      cbGrayed: Next := cbChecked;
    else
      Next := cbUnchecked;
    end;
    BeginUpdate; { the corrective writes are not further toggles }
    try
      SetState(Next);
    finally
      EndUpdate;
    end;
  end else
    FLastState := GetState;
end;

procedure TGtk4CheckBox.SetState(AValue: TCheckBoxState);
begin
  FLastState := AValue;
  if IsWidgetOK then
  begin
    { GTK4: GtkCheckButton has its own API, not inherited from GtkToggleButton. }
    if AValue = cbGrayed then
      gtk4_check_button_set_inconsistent(PGtkCheckButton(FWidget), True)
    else
    begin
      { 'active' and 'inconsistent' are independent GtkCheckButton properties:
        set_active does NOT clear inconsistent. Without clearing it here, a
        cbGrayed -> cbChecked/cbUnchecked change stays reported as cbGrayed
        because GetState checks inconsistent first. }
      gtk4_check_button_set_inconsistent(PGtkCheckButton(FWidget), False);
      gtk4_check_button_set_active(PGtkCheckButton(FWidget), AValue = cbChecked);
    end;
  end;
end;

function TGtk4CheckBox.CreateWidget(const Params: TCreateParams): PGtkWidget;
var
  check: PGtkCheckButton;
begin
  check := TGtkCheckButton.new;
  Result := PGtkWidget(check);
  { GTK4: GtkCheckButton is no longer a subclass of GtkButton.
    Use GTK4-specific API instead of inherited GtkButton methods. }
  gtk4_check_button_set_use_underline(check, True);
end;

function TGtk4CheckBox.getText: String;
var
  p: Pgchar;
begin
  if IsWidgetOk then
  begin
    { GTK4: GtkCheckButton is not a GtkButton. Use its own label API. }
    p := gtk4_check_button_get_label(PGtkCheckButton(FWidget));
    if p <> nil then
      Result := ReplaceUnderscoresWithAmpersands(p)
    else
      Result := '';
  end else
    Result := '';
end;

procedure TGtk4CheckBox.setText(const AValue: String);
begin
  { GTK4: GtkCheckButton is not a GtkButton. Use its own label API. }
  if IsWidgetOk then
    gtk4_check_button_set_label(PGtkCheckButton(FWidget),
      PgChar(ReplaceAmpersandsWithUnderscores(AValue)));
end;

function TGtk4CheckBox.IsWidgetOk: Boolean;
begin
  { GTK4: GtkCheckButton is not a GtkButton. Don't use Gtk4IsButton check. }
  Result := (FWidget <> nil) and Gtk4IsWidget(PGObject(FWidget));
end;

{ TGtk4RadioButton }

function TGtk4RadioButton.CreateWidget(const Params: TCreateParams): PGtkWidget;
var
  btn: PGtkRadioButton;
  w: PGtkWidget;
  ctl, Parent: TWinControl;
  rb: TRadioButton;
  //pl: PGsList;
  i: Integer;
begin
  { The hidden radio button (TRadioGroup ItemIndex=-1 helper) gets a REAL
    native widget like every other radio: the previous nil-widget special
    case made downstream generic WS calls (SetBiDiMode direction,
    ConstraintsChange size_request) hit a nil GtkWidget — three
    Gtk-CRITICALs at every TRadioGroup creation (runtime-measured). LCL
    creates it with Visible=False, so the real widget is never shown. It
    deliberately does NOT join the native group (see below): LCL drives
    every button's checked state explicitly, and staying ungrouped keeps
    the proven ItemIndex=-1 semantics while avoiding a stale native group
    after TRadioGroup rebuilds its item buttons. }
  Result := nil;
  btn := TGtkRadioButton.new(nil);
  { GTK4: GtkCheckButton (parent of radio) is NOT a GtkButton.
    Must use GtkCheckButton-specific API, not inherited GtkButton property. }
  gtk4_check_button_set_use_underline(PGtkCheckButton(btn), True);
  Result := PGtkWidget(btn);
  ctl := Self.LCLObject;
  if Assigned(ctl) then
  begin
    Parent := ctl.Parent;
    { Native grouping MUST use gtk_check_button_set_group — the legacy
      TGtkRadioButton.join_group binding is an empty stub, so siblings
      were never grouped natively (runtime-confirmed: setting one radio
      active left the other checked both natively and in the LCL). }
    if (Parent is TRadioGroup) then
    begin
      { The HiddenRadioButton stays out of the native group (see the
        comment at the top of this function) — both as a JOINER and as the
        group ANCHOR: after Items.Clear + Items.Add rebuilds the hidden
        button can temporarily be Controls[0], so scan for the first real
        item button instead of blindly anchoring to Controls[0]. }
      if (TRadioGroup(Parent).Items.Count>0) and
         (ctl.Name<>'HiddenRadioButton') then
      begin
        rb := nil;
        for i := 0 to Parent.ControlCount - 1 do
          if (Parent.Controls[i] is TRadioButton) and
             (Parent.Controls[i] <> ctl) and
             (Parent.Controls[i].Name <> 'HiddenRadioButton') and
             TRadioButton(Parent.Controls[i]).HandleAllocated then
          begin
            rb := TRadioButton(Parent.Controls[i]);
            Break;
          end;
        if rb <> nil then
        begin
          w := TGtk4RadioButton(rb.Handle).Widget;
          if w <> nil then
            gtk4_check_button_set_group(PGtkCheckButton(Result), PGtkCheckButton(w));
        end;
      end
    end
    else
    begin
      for i := 0 to Parent.ControlCount - 1 do
        if (Parent.Controls[i] is TRadioButton) and
           TWinControl(Parent.Controls[i]).HandleAllocated then
        begin
          rb := TRadioButton(Parent.Controls[i]);
          w := TGtk4RadioButton(rb.Handle).Widget;
          gtk4_check_button_set_group(PGtkCheckButton(Result), PGtkCheckButton(w));
          Break;
        end;
    end;
  end;
end;


{ TGtk4CustomControl }

function TGtk4CustomControl.CreateWidget(const Params: TCreateParams): PGtkWidget;
var
  AOverlay: PGtkOverlay;
begin
  FScrollX := 0;
  FScrollY := 0;
  FHasPaint := True;
  FWidgetType := [wtWidget, wtContainer, wtTabControl, wtScrollingWin, wtCustomControl];

  // this hack is requred for controls without custom WS classes
  if LCLObject is TUpDown then
    include(FWidgetType, wtSpinEdit);

  Result := PGtkScrolledWindow(gtk4_scrolled_window_new);

  { GTK4: Insert GtkOverlay between ScrolledWindow and GtkFixed for painting.
    Hierarchy: ScrolledWindow → [Viewport(auto)] → GtkOverlay → [GtkFixed (children), GtkDrawingArea (paint)] }
  AOverlay := PGtkOverlay(gtk4_overlay_new);
  FCentralWidget := TGtkFixed.new;
  { Tag GtkFixed as inside a ScrolledWindow so LCLFixedLayoutMeasure reports
    small minimum (matching GTK2's GtkLayout which doesn't inflate min size). }
  g_object_set_data(PGObject(FCentralWidget), 'lcl-scroll-fixed', GPointer(1));
  gtk4_overlay_set_child(AOverlay, FCentralWidget);
  SetupPaintArea(AOverlay);
  gtk4_scrolled_window_set_child(PGtkScrolledWindow(Result), PGtkWidget(AOverlay));

  { GTK4: POLICY_NEVER — matching GTK2.  SetScrollInfo resets set_size_request
    to -1 when hiding the scrollbar, so the tagged GtkFixed minimum stays 0
    and NEVER does not propagate a large minimum upward.  Overlay disabled. }
  PGtkScrolledWindow(Result)^.set_policy(GTK_POLICY_NEVER, GTK_POLICY_NEVER);
  PGtkScrolledWindow(Result)^.set_overlay_scrolling(False);
  PGtkScrolledWindow(Result)^.set_kinetic_scrolling(False);
  { GTK4 focus model: can_focus is a TREE-LEVEL flag — setting it to False
    on GtkScrolledWindow blocks ALL descendants from receiving focus via
    get_effective_can_focus(). Leave can_focus=True (default) on ScrolledWindow
    so descendants can be focused.  Use focusable=False (default) to prevent
    the ScrolledWindow itself from accepting focus. }
  { GTK4: Respect csNoFocus — container GtkFixed should not accept focus
    from child widgets (e.g. GtkEntry in OI filter edits). Qt5 does the same. }
  if not (csNoFocus in LCLObject.ControlStyle) then
  begin
    FCentralWidget^.set_can_focus(True);
    gtk4_widget_set_focusable(FCentralWidget, True);
  end
  else
  begin
    FCentralWidget^.set_can_focus(False);
    gtk4_widget_set_focusable(FCentralWidget, False);
  end;
  { GtkFixed layout containers must never grab focus on mouse click —
    that steals focus from child input widgets (GtkEntry, GtkTextView).
    Tab/keyboard focus still works (focusable=True is preserved). }
  FCentralWidget^.set_focus_on_click(False);
end;

{ A custom-drawn control (grid, tree, SynEdit) keeps its input method, and that
  took the press of every character key before 'key-pressed' (measured: no
  OnKeyDown for a letter or Space; qt5 and gtk2 give it). The key-down part of
  such a key - one the input method may turn into text: a character, no Ctrl,
  no Alt - is delivered from the CAPTURE controller, ahead of the input method
  (the order of gtk2); the key is kept from the input method only when the LCL
  used it up. Every other key goes the way it went. }
function TGtk4CustomControl.HasKeyCapture: Boolean;
begin
  Result := True;
end;

function TGtk4CustomControl.KeyDownBeforeIM: Boolean;
begin
  Result := True;
end;

function TGtk4CustomControl.WantsKeyAtCapture(keyval: guint; state: TGdkModifierType): Boolean;
var
  UChar: guint32;
begin
  Result := False;
  if state * [GDK_CONTROL_MASK, GDK_MOD1_MASK] <> [] then exit;
  UChar := gdk_keyval_to_unicode(keyval);
  Result := (UChar >= 32) and (UChar <> 127);
end;

function TGtk4CustomControl.EatArrowKeys(const AKey: Word): Boolean;
begin
  Result := False;
end;

procedure TGtk4CustomControl.InitializeWidget;
begin
  inherited InitializeWidget;
  SetScrollBarsSignalHandlers;
  { GTK4: 'scroll-event' signal removed. Scroll handling is via
    Gtk4ScrollCB event controller connected in base InitializeWidget. }
end;

procedure TGtk4CustomControl.UpdateWidgetConstraints;
begin
  ;
end;

function TGtk4CustomControl.getClientRect: TRect;
var
  Allocation: TGtkAllocation;
  sb: PGtkWidget;
  sbSize: gint;
begin
  { GTK4: The client rect must be the VIEWPORT size (visible area), not the
    GtkFixed allocation.  GtkFixed may be enlarged via set_size_request to the
    full content size for scrolling.  Using GtkFixed allocation would make the
    LCL think everything fits → scrollbars never appear.
    Use FWidget (GtkScrolledWindow) allocation minus visible scrollbar space. }
  if IsWidgetOK then
  begin
    FWidget^.get_allocation(@Allocation);
    Result := Rect(0, 0, Allocation.width, Allocation.height);
    { Subtract visible scrollbar dimensions. GtkScrolledWindow shows and hides
      its scrollbars with child-visible (gtkscrolledwindow.c:1763, :1772);
      "visible" stays set, and a hidden bar keeps its last allocation. }
    sb := PGtkScrolledWindow(FWidget)^.get_vscrollbar;
    if (sb <> nil) and sb^.get_visible and sb^.get_child_visible then
    begin
      sbSize := gtk_widget_get_allocated_width(sb);
      Dec(Result.Right, sbSize);
    end;
    sb := PGtkScrolledWindow(FWidget)^.get_hscrollbar;
    if (sb <> nil) and sb^.get_visible and sb^.get_child_visible then
    begin
      sbSize := gtk_widget_get_allocated_height(sb);
      Dec(Result.Bottom, sbSize);
    end;
    if Result.Right < 0 then Result.Right := 0;
    if Result.Bottom < 0 then Result.Bottom := 0;
  end
  else
    Result := Rect(0, 0, 0, 0);
end;

function TGtk4CustomControl.getClientBounds: TRect;
begin
  { Same logic as getClientRect — viewport size, not GtkFixed content size.
    getClientBounds returns rect with position relative to FWidget. For
    GtkScrolledWindow the viewport starts at (0,0) within the widget. }
  Result := getClientRect;
end;

function TGtk4CustomControl.getHorizontalScrollbar: PGtkScrollbar;
begin
  Result := nil;
  if not IsWidgetOk then
    exit;
  Result := PGtkScrollBar(PGtkScrolledWindow(Widget)^.get_hscrollbar);
  if Result <> nil then
    g_object_set_data(Result,'lclwidget',Self);
end;

function TGtk4CustomControl.getVerticalScrollbar: PGtkScrollbar;
begin
  Result := nil;
  if not IsWidgetOk then
    exit;
  Result := PGtkScrollBar(PGtkScrolledWindow(Widget)^.get_vscrollbar);
  if Result <> nil then
    g_object_set_data(Result,'lclwidget',Self);
end;

function TGtk4CustomControl.GetScrolledWindow: PGtkScrolledWindow;
begin
  if IsWidgetOK then
    Result := PGtkScrolledWindow(Widget)
  else
    Result := nil;
end;

procedure TGtk4CustomControl.SetFocus;
var
  sb: PGtkWidget;
  VAdj, HAdj: PGtkAdjustment;
  OldVValue, OldHValue: gdouble;
begin
  { GTK4: grab_focus on a child inside GtkScrolledWindow triggers
    scroll-to-focus, which changes the adjustment value.  For custom controls
    (TreeView etc.) the LCL manages scroll position independently — the
    GTK-initiated scroll causes a spurious WMVScroll that scrolls the control
    on the first focus acquisition.
    Fix: save adjustment values, call grab_focus inside BeginUpdate (suppresses
    Gtk4ScrollAdjChangedCB), then restore original values so the viewport
    position is preserved. }
  VAdj := nil;
  HAdj := nil;
  OldVValue := 0;
  OldHValue := 0;
  if IsWidgetOK then
  begin
    sb := PGtkScrolledWindow(FWidget)^.get_vscrollbar;
    if sb <> nil then
    begin
      VAdj := gtk4_scrollbar_get_adjustment(sb);
      if VAdj <> nil then
        OldVValue := VAdj^.get_value;
    end;
    sb := PGtkScrolledWindow(FWidget)^.get_hscrollbar;
    if sb <> nil then
    begin
      HAdj := gtk4_scrollbar_get_adjustment(sb);
      if HAdj <> nil then
        OldHValue := HAdj^.get_value;
    end;
  end;

  BeginUpdate;
  try
    inherited SetFocus;
    { Restore within BeginUpdate so the value-changed from set_value
      is also suppressed. }
    if VAdj <> nil then
      VAdj^.set_value(OldVValue);
    if HAdj <> nil then
      HAdj^.set_value(OldHValue);
  finally
    EndUpdate;
  end;
end;

{ TGtk4ScrollingWinControl }

{ GtkScrolledWindow has key bindings of its own ("scroll-child": Ctrl+arrows,
  Page Up/Down, Home/End, gtkscrolledwindow.c:905-918). They do nothing while
  no bar is shown (may_vscroll), which was always so for a form; with a bar
  they would scroll the form and end the key there, before the controller of
  the GtkWindow. Stopped unhandled, the key goes on as it did. }
function Gtk4WindowScrollChildCB(AScrollWin: PGtkScrolledWindow; AScroll: gint;
  AHorizontal: gboolean; AData: gpointer): gboolean; cdecl;
begin
  g_signal_stop_emission_by_name(PGObject(AScrollWin), 'scroll-child');
  Result := False;
end;

function TGtk4ScrollingWinControl.CreateWidget(const Params: TCreateParams
  ): PGtkWidget;
var
  AOverlay: PGtkOverlay;
begin
  FHasPaint := True;
  FScrollX := 0;
  FScrollY := 0;
  FWidgetType := [wtWidget, wtContainer, wtScrollingWin, wtScrollingWinControl];
  Result := PGtkScrolledWindow(gtk4_scrolled_window_new);

  { GTK4: Insert GtkOverlay between ScrolledWindow and GtkFixed for painting.
    Hierarchy: ScrolledWindow → [Viewport(auto)] → GtkOverlay → [GtkFixed (children), GtkDrawingArea (paint)] }
  AOverlay := PGtkOverlay(gtk4_overlay_new);
  FCentralWidget := TGtkFixed.new;
  { Tag GtkFixed as inside a ScrolledWindow so LCLFixedLayoutMeasure reports
    small minimum (matching GTK2's GtkLayout which doesn't inflate min size). }
  g_object_set_data(PGObject(FCentralWidget), 'lcl-scroll-fixed', GPointer(1));
  gtk4_overlay_set_child(AOverlay, FCentralWidget);
  SetupPaintArea(AOverlay);
  gtk4_scrolled_window_set_child(PGtkScrolledWindow(Result), PGtkWidget(AOverlay));

  PGtkScrolledWindow(Result)^.get_vscrollbar^.set_can_focus(False);
  PGtkScrolledWindow(Result)^.get_hscrollbar^.set_can_focus(False);
  { the key bindings of GtkScrolledWindow do not scroll a scroll box, as they
    do not scroll a form (TGtk4Window.CreateWidget): the keys a control in it
    leaves alone scroll it through the LCL (Gtk4KeyScrollsParent). Measured:
    Ctrl+Page Down in an edit in a scroll box moved the box sideways by a
    page; qt5 does nothing. }
  g_signal_connect_data(Result, 'scroll-child',
    TGCallback(@Gtk4WindowScrollChildCB), nil, nil, G_CONNECT_DEFAULT);
  { GTK4: POLICY_NEVER — matching GTK2.  SetScrollInfo resets set_size_request
    to -1 when hiding, so tagged GtkFixed minimum stays 0 and NEVER does not
    propagate a large minimum upward.  Overlay disabled. }
  PGtkScrolledWindow(Result)^.set_policy(GTK_POLICY_NEVER, GTK_POLICY_NEVER);
  PGtkScrolledWindow(Result)^.set_overlay_scrolling(False);
  PGtkScrolledWindow(Result)^.set_kinetic_scrolling(False);
  { GTK4 focus model: leave can_focus=True (default) on ScrolledWindow so
    descendants can be focused.  See TGtk4CustomControl.CreateWidget comment. }
  if not (csNoFocus in LCLObject.ControlStyle) then
  begin
    FCentralWidget^.set_can_focus(True);
    gtk4_widget_set_focusable(FCentralWidget, True);
  end
  else
  begin
    FCentralWidget^.set_can_focus(False);
    gtk4_widget_set_focusable(FCentralWidget, False);
  end;
  { GtkFixed layout containers must never grab focus on mouse click —
    that steals focus from child input widgets (GtkEntry, GtkTextView).
    Tab/keyboard focus still works (focusable=True is preserved). }
  FCentralWidget^.set_focus_on_click(False);
end;

{ TGtk4Window }

function TGtk4Window.GetTitle: String;
begin
  if Gtk4IsGtkWindow(fWidget) then
    Result:=PGtkWindow(fWidget)^.get_title()
  else
    Result:=''
end;

procedure TGtk4Window.SetIcon(AValue: PGdkPixBuf);
begin
  if Assigned(FIcon) then
  begin
    FIcon^.unref;
    FIcon := nil;
  end;
  if Gtk4IsGdkPixbuf(AValue) then
    FIcon := PGdkPixbuf(AValue)^.copy
  else
    FIcon := nil;
  { GTK4 removed gtk_window_set_icon(GdkPixbuf*) — only themed-icon-name
    lookup (gtk_window_set_icon_name) exists, so the binding call below is a
    documented no-op. FIcon is still cached for LCL-side queries. Follow-up
    (if per-pixbuf window icons are ever needed on X11): export the pixbuf
    via _NET_WM_ICON directly. }
  ApplyIcon;
end;

function TGtk4Window.GetSkipTaskBarHint: Boolean;
begin
  Result := FSkipTaskbar;
end;


procedure TGtk4Window.SetTitle(const AValue: String);
begin
  if Gtk4IsGtkWindow(fWidget) then
    PGtkWindow(FWidget)^.set_title(PGChar(AValue))
end;

function Gtk4WindowSyncOverheadIdleCB(AData: gpointer): gboolean; cdecl;
begin
  Result := G_SOURCE_REMOVE_;
  if not Gtk4IsLiveWidgetPointer(AData) then Exit;
  if not (TObject(AData) is TGtk4Window) then Exit;
  if not TGtk4Window(AData).IsWidgetOk then Exit;
  TGtk4Window(AData).SyncNonClientOverhead;
end;

{ GTK4: 'window-state-event' removed. Window state is tracked via
  'notify::maximized' and 'notify::fullscreened' property change signals.
  This callback handles both signals and sends LM_SIZE to the LCL. }
procedure Gtk4WindowStateNotifyCB({%H-}AObject: PGObject;
  {%H-}pspec: PGParamSpec; AData: gPointer); cdecl;
var
  AWindow: PGtkWindow;
  TheForm: TCustomForm;
  SizeMsg: TLMSize;
  W, H: Integer;
  AWgt: TGtk4Widget;
begin
  AWgt := TGtk4Widget(AData);
  if not AWgt.CanSendLCLMessage then Exit;
  if not (AWgt.LCLObject is TCustomForm) then Exit;
  TheForm := TCustomForm(AWgt.LCLObject);
  AWindow := PGtkWindow(AWgt.Widget);

  { the window manager answered: from here on the state GTK reports counts.
    Leaving maximized/fullscreen: the position may be reported (or set) now }
  if AWgt is TGtk4Window then
  begin
    TGtk4Window(AWgt).FStateAskedAt := 0;
    TGtk4Window(AWgt).ScheduleMoveCheck;
    TGtk4Window(AWgt).ScheduleSizeCheck;
  end;

  { The menu bar came or went while the window was maximized: the height
    of the window follows when it is normal again. Not from here - the
    layout of the restore is not settled, and the new size is reported to
    the form, whose handlers may do anything to this window. }
  if (AWgt is TGtk4Window) and not gtk4_window_is_fullscreen(AWindow)
  and not AWindow^.is_maximized
  and (TGtk4Window(AWgt).AppliedOverhead <> TGtk4Window(AWgt).GetNonClientOverhead) then
    g_idle_add(@Gtk4WindowSyncOverheadIdleCB, AWgt);

  { A window that is hidden has no state of its own: GTK answers "normal"
    for it, and its allocation is gone. The form keeps the state and the
    size it had (measured: a maximized form that was hidden became 1x1). }
  if not AWgt.Widget^.get_mapped then Exit;

  { Determine the current window state }
  if gtk4_window_is_fullscreen(AWindow) then
    SizeMsg.SizeType := SIZE_FULLSCREEN + Size_SourceIsInterface
  else if AWindow^.is_maximized then
    SizeMsg.SizeType := SIZE_MAXIMIZED + Size_SourceIsInterface
  else
    SizeMsg.SizeType := SIZE_RESTORED + Size_SourceIsInterface;

  { Avoid redundant messages }
  case SizeMsg.SizeType - Size_SourceIsInterface of
    SIZE_RESTORED:    if TheForm.WindowState = wsNormal then Exit;
    SIZE_MAXIMIZED:   if TheForm.WindowState = wsMaximized then Exit;
    SIZE_FULLSCREEN:  if TheForm.WindowState = wsFullScreen then Exit;
  end;

  W := AWgt.Widget^.get_allocated_width;
  H := AWgt.Widget^.get_allocated_height;
  { not allocated yet (the state came before the first layout): the state
    only, with the size the form has }
  if (W <= 0) or (H <= 0) then
  begin
    W := TheForm.Width;
    H := TheForm.Height;
  end;

  SizeMsg.Msg := LM_SIZE;
  SizeMsg.Width := Word(W);
  SizeMsg.Height := Word(H);
  SizeMsg.Result := 0;
  AWgt.DeliverMessage(SizeMsg);

  { Notify application when main form is minimized/restored.
    Note: GTK4 minimize is compositor-controlled and there is no reliable
    'notify::minimized' signal, so we only handle maximize/fullscreen here. }
  if TheForm = Application.MainForm then
  begin
    if (SizeMsg.SizeType - Size_SourceIsInterface) = SIZE_RESTORED then
      Application.IntfAppRestore;
  end;
end;

{ GTK4: When a window's scrollbar is hidden (our AUTOMATIC-policy workaround
  to prevent GtkFixed min-size propagation), the ScrolledWindow adjustment may
  still change when the viewport shrinks below the content, causing unwanted
  auto-scroll to the bottom.  Pin the adjustment to 0 when the scrollbar is
  not visible. }
procedure Gtk4WindowVScrollPinCB(AAdjustment: PGtkAdjustment; AData: gpointer); cdecl;
var
  AWidget: TGtk4Window;
  SW: PGtkScrolledWindow;
  SBar: PGtkWidget;
begin
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  AWidget := TGtk4Window(AData);
  if not AWidget.IsWidgetOk then Exit;
  SW := AWidget.GetScrolledWindow;
  if SW = nil then Exit;
  SBar := SW^.get_vscrollbar;
  if (SBar <> nil) and not SBar^.get_visible then
    if gtk_adjustment_get_value(AAdjustment) <> 0 then
      gtk_adjustment_set_value(AAdjustment, 0);
end;

{ The form's scroll bars report to the LCL like a scroll box's
  (TGtk4ScrollableWin.SetScrollBarsSignalHandlers; here the widget is not
  there yet, so the adjustments are given). }
procedure Gtk4WindowConnectScroll(AWin: TGtk4ScrollableWin; AAdj: PGtkAdjustment);
begin
  if AAdj = nil then Exit;
  g_signal_connect_data(AAdj, 'value-changed',
    TGCallback(@Gtk4ScrollAdjChangedCB), AWin, nil, G_CONNECT_DEFAULT);
  g_signal_connect_data(AAdj, 'changed',
    TGCallback(@Gtk4ScrollFixedRedrawCB), AWin, nil, G_CONNECT_DEFAULT);
  g_signal_connect_data(AAdj, 'changed',
    TGCallback(@Gtk4ScrollClientRectCB), AWin, nil, G_CONNECT_DEFAULT);
  g_signal_connect_data(AAdj, 'value-changed',
    TGCallback(@Gtk4ScrollFixedRedrawCB), AWin, nil, G_CONNECT_DEFAULT);
end;

{ What the visible scroll bars of the form take from its client area. }
procedure Gtk4WindowSubtractScrollBars(AScrollWin: PGtkScrolledWindow; var W, H: gint);
var
  sb: PGtkWidget;
  HPol, VPol: TGtkPolicyType;
begin
  if (AScrollWin = nil) or not Gtk4IsScrolledWindow(AScrollWin) then Exit;
  { child-visible is what GtkScrolledWindow shows a bar by, but only from its
    first allocation on: until then the flag is set and the bar is one pixel
    wide (measured: a form's client rectangle one pixel short right after
    Show). A form's bar is there by policy ALWAYS only. }
  AScrollWin^.get_policy(@HPol, @VPol);
  sb := AScrollWin^.get_vscrollbar;
  if (VPol = GTK_POLICY_ALWAYS) and (sb <> nil) and sb^.get_visible and sb^.get_child_visible then
    Dec(W, gtk_widget_get_allocated_width(sb));
  sb := AScrollWin^.get_hscrollbar;
  if (HPol = GTK_POLICY_ALWAYS) and (sb <> nil) and sb^.get_visible and sb^.get_child_visible then
    Dec(H, gtk_widget_get_allocated_height(sb));
  if W < 0 then W := 0;
  if H < 0 then H := 0;
end;

procedure Gtk4WindowHScrollPinCB(AAdjustment: PGtkAdjustment; AData: gpointer); cdecl;
var
  AWidget: TGtk4Window;
  SW: PGtkScrolledWindow;
  SBar: PGtkWidget;
begin
  if (AData = nil) or not Gtk4IsLiveWidgetPointer(AData) then Exit;
  AWidget := TGtk4Window(AData);
  if not AWidget.IsWidgetOk then Exit;
  SW := AWidget.GetScrolledWindow;
  if SW = nil then Exit;
  SBar := SW^.get_hscrollbar;
  if (SBar <> nil) and not SBar^.get_visible then
    if gtk_adjustment_get_value(AAdjustment) <> 0 then
      gtk_adjustment_set_value(AAdjustment, 0);
end;

{$IFDEF UNIX}
{ --- X11 XSizeHints support ---
  GTK4 removed gtk_window_set_geometry_hints and has no max-size API.
  On X11, we set PMaxSize in XSizeHints directly via Xlib to let the
  window manager enforce max width/height during interactive resize.
  Functions are loaded dynamically to avoid hard dependency on X11. }
type
  { Must match Xlib XSizeHints layout. flags = C long (PtrInt), rest = C int. }
  TX11SizeHints = record
    flags: PtrInt;
    x, y: Integer;
    width, height: Integer;
    min_width, min_height: Integer;
    max_width, max_height: Integer;
    width_inc, height_inc: Integer;
    min_aspect_x, min_aspect_y: Integer;
    max_aspect_x, max_aspect_y: Integer;
    base_width, base_height: Integer;
    win_gravity: Integer;
  end;
  PX11SizeHints = ^TX11SizeHints;

  TX11GetWMNormalHints = function(display: Pointer; w: PtrUInt;
    hints_return: PX11SizeHints; supplied_return: Pointer): Integer; cdecl;
  TX11SetWMNormalHints = procedure(display: Pointer; w: PtrUInt;
    hints: PX11SizeHints); cdecl;
  TX11TranslateCoordinates = function(display: Pointer; src_w, dest_w: PtrUInt;
    src_x, src_y: LongInt; out dest_x, dest_y: LongInt;
    out child_return: PtrUInt): LongInt; cdecl;
  TX11DefaultRootWindow = function(display: Pointer): PtrUInt; cdecl;
  TX11MoveWindow = function(display: Pointer; w: PtrUInt;
    x, y: LongInt): LongInt; cdecl;
  TX11InternAtom = function(display: Pointer; name: PChar;
    only_if_exists: LongBool): PtrUInt; cdecl;
  { format=32 expects data as C long array (8 bytes each on LP64) —
    pass a PtrUInt variable's address for a single Atom. }
  TX11ChangeProperty = function(display: Pointer; w: PtrUInt;
    prop, proptype: PtrUInt; format: LongInt; mode: LongInt;
    data: Pointer; nelements: LongInt): LongInt; cdecl;
  TGdkX11GetXDisplay = function(display: PGdkDisplay): Pointer; cdecl;
  TGdkX11SurfaceGetXid = function(surface: Pointer): PtrUInt; cdecl;

  { Must match Xlib XSetWindowAttributes layout (x86_64: XID/unsigned long/long
    = 8 bytes → PtrUInt/PtrInt, int/Bool = 4 bytes → Integer). Only
    override_redirect is used; the rest keep the layout correct. }
  TX11SetWindowAttributes = record
    background_pixmap: PtrUInt;      { Pixmap (XID) }
    background_pixel: PtrUInt;       { unsigned long }
    border_pixmap: PtrUInt;         { Pixmap (XID) }
    border_pixel: PtrUInt;          { unsigned long }
    bit_gravity: Integer;           { int }
    win_gravity: Integer;           { int }
    backing_store: Integer;         { int }
    backing_planes: PtrUInt;        { unsigned long }
    backing_pixel: PtrUInt;         { unsigned long }
    save_under: Integer;            { Bool }
    event_mask: PtrInt;             { long }
    do_not_propagate_mask: PtrInt;  { long }
    override_redirect: Integer;     { Bool }
    colormap: PtrUInt;              { Colormap (XID) }
    cursor: PtrUInt;                { Cursor (XID) }
  end;
  PX11SetWindowAttributes = ^TX11SetWindowAttributes;

  TX11ChangeWindowAttributes = function(display: Pointer; w: PtrUInt;
    valuemask: PtrUInt; attributes: PX11SetWindowAttributes): LongInt; cdecl;
  TX11RaiseWindow = function(display: Pointer; w: PtrUInt): LongInt; cdecl;
  TGdkX11SurfaceSetBool = procedure(surface: Pointer; AValue: gboolean); cdecl;
  TX11GetWindowProperty = function(display: Pointer; w: PtrUInt; prop: PtrUInt;
    long_offset, long_length: PtrInt; delete: LongBool; req_type: PtrUInt;
    actual_type: PPtrUInt; actual_format: PLongInt;
    nitems, bytes_after: PPtrUInt; prop_return: PPointer): LongInt; cdecl;
  TX11Free = function(data: Pointer): LongInt; cdecl;
  TX11QueryPointer = function(display: Pointer; w: PtrUInt;
    out root_return, child_return: PtrUInt;
    out root_x, root_y, win_x, win_y: LongInt; out mask_return: LongWord): LongInt; cdecl;
  TGdkX11MonitorGetWorkarea = procedure(monitor: Pointer; workarea: PGdkRectangle); cdecl;
  TGdkX11DisplayGetPrimaryMonitor = function(display: Pointer): Pointer; cdecl;
  TGdkSurfaceGetScaleFactor = function(surface: Pointer): LongInt; cdecl;

  { Start of Xlib XConfigureEvent (the fields up to the window id). }
  TX11ConfigureEventHead = record
    type_: Integer;                  { int }
    serial: PtrUInt;                 { unsigned long }
    send_event: Integer;             { Bool }
    display: Pointer;
    event: PtrUInt;                  { Window that selected the event }
    window: PtrUInt;                 { Window that was configured }
  end;
  PX11ConfigureEventHead = ^TX11ConfigureEventHead;
  TX11SendEvent = function(display: Pointer; w: PtrUInt; propagate: LongBool;
    event_mask: PtrInt; event: Pointer): LongInt; cdecl;

  { Xlib XClientMessageEvent (x86_64: long/XID/Atom = 8 bytes, int/Bool = 4),
    padded to the size of the XEvent union (24 longs), which XSendEvent reads. }
  TX11ClientMessageEvent = record
    type_: Integer;                  { int }
    serial: PtrUInt;                 { unsigned long }
    send_event: Integer;             { Bool }
    display: Pointer;
    window: PtrUInt;                 { Window }
    message_type: PtrUInt;           { Atom }
    format: Integer;                 { int }
    data: array[0..4] of PtrInt;     { long[5] }
    pad: array[0..11] of PtrInt;
  end;

const
  X11_ClientMessage = 33;                      { X.h: ClientMessage }
  X11_ConfigureNotify = 22;                    { X.h: ConfigureNotify }
  X11_XA_CARDINAL = PtrUInt(6);                { Xatom.h: XA_CARDINAL }
  X11_SubstructureNotifyMask = PtrInt(1) shl 19;
  X11_SubstructureRedirectMask = PtrInt(1) shl 20;
  X11_PMaxSize = PtrInt(1) shl 5;
  X11_CWOverrideRedirect = PtrUInt(1) shl 9;   { X.h: CWOverrideRedirect }
  X11_PropModeReplace = 0;                     { X.h: PropModeReplace }
  X11_XA_ATOM = PtrUInt(4);                    { Xatom.h: XA_ATOM }

var
  X11HintsInit: Boolean = False;
  X11HintsOK: Boolean = False;
  X11pGetXDisplay: TGdkX11GetXDisplay = nil;
  X11pGetXid: TGdkX11SurfaceGetXid = nil;
  X11pGetHints: TX11GetWMNormalHints = nil;
  X11pSetHints: TX11SetWMNormalHints = nil;
  X11pTranslateCoordinates: TX11TranslateCoordinates = nil;
  X11pDefaultRootWindow: TX11DefaultRootWindow = nil;
  X11pMoveWindow: TX11MoveWindow = nil;
  X11pChangeWindowAttributes: TX11ChangeWindowAttributes = nil;
  X11pRaiseWindow: TX11RaiseWindow = nil;
  X11pInternAtom: TX11InternAtom = nil;
  X11pChangeProperty: TX11ChangeProperty = nil;
  X11pSetSkipTaskbar: TGdkX11SurfaceSetBool = nil;
  X11pSendEvent: TX11SendEvent = nil;
  X11pGetWindowProperty: TX11GetWindowProperty = nil;
  X11pFree: TX11Free = nil;
  X11pQueryPointer: TX11QueryPointer = nil;
  X11pMonitorWorkarea: TGdkX11MonitorGetWorkarea = nil;
  X11pPrimaryMonitor: TGdkX11DisplayGetPrimaryMonitor = nil;
  X11pSurfaceScale: TGdkSurfaceGetScaleFactor = nil;
  { Forms whose moves are reported (TGtk4Window), and whether the display's
    xevent signal is connected. }
  X11TrackedWindows: TFPList = nil;
  X11ConfigureHooked: Boolean = False;

procedure InitX11SizeHints;
var
  hGdk, hX11: TLibHandle;
begin
  X11HintsInit := True;
  X11HintsOK := False;
  { GTK4 compiles GDK into libgtk-4.so.1 (no separate libgdk-4.so.1) }
  hGdk := LoadLibrary('libgtk-4.so.1');
  if hGdk = NilHandle then
    Exit;
  { Keep libraries loaded for app lifetime — no FreeLibrary }
  X11pGetXDisplay := TGdkX11GetXDisplay(GetProcAddress(hGdk, 'gdk_x11_display_get_xdisplay'));
  X11pGetXid := TGdkX11SurfaceGetXid(GetProcAddress(hGdk, 'gdk_x11_surface_get_xid'));
  X11pSetSkipTaskbar := TGdkX11SurfaceSetBool(GetProcAddress(hGdk, 'gdk_x11_surface_set_skip_taskbar_hint'));
  X11pMonitorWorkarea := TGdkX11MonitorGetWorkarea(GetProcAddress(hGdk, 'gdk_x11_monitor_get_workarea'));
  X11pPrimaryMonitor := TGdkX11DisplayGetPrimaryMonitor(GetProcAddress(hGdk, 'gdk_x11_display_get_primary_monitor'));
  X11pSurfaceScale := TGdkSurfaceGetScaleFactor(GetProcAddress(hGdk, 'gdk_surface_get_scale_factor'));
  hX11 := LoadLibrary('libX11.so.6');
  if hX11 = NilHandle then
    Exit;
  X11pGetHints := TX11GetWMNormalHints(GetProcAddress(hX11, 'XGetWMNormalHints'));
  X11pSetHints := TX11SetWMNormalHints(GetProcAddress(hX11, 'XSetWMNormalHints'));
  X11pTranslateCoordinates := TX11TranslateCoordinates(GetProcAddress(hX11, 'XTranslateCoordinates'));
  X11pDefaultRootWindow := TX11DefaultRootWindow(GetProcAddress(hX11, 'XDefaultRootWindow'));
  X11pMoveWindow := TX11MoveWindow(GetProcAddress(hX11, 'XMoveWindow'));
  X11pChangeWindowAttributes := TX11ChangeWindowAttributes(GetProcAddress(hX11, 'XChangeWindowAttributes'));
  X11pRaiseWindow := TX11RaiseWindow(GetProcAddress(hX11, 'XRaiseWindow'));
  X11pInternAtom := TX11InternAtom(GetProcAddress(hX11, 'XInternAtom'));
  X11pChangeProperty := TX11ChangeProperty(GetProcAddress(hX11, 'XChangeProperty'));
  X11pSendEvent := TX11SendEvent(GetProcAddress(hX11, 'XSendEvent'));
  X11pGetWindowProperty := TX11GetWindowProperty(GetProcAddress(hX11, 'XGetWindowProperty'));
  X11pFree := TX11Free(GetProcAddress(hX11, 'XFree'));
  X11pQueryPointer := TX11QueryPointer(GetProcAddress(hX11, 'XQueryPointer'));
  X11HintsOK := Assigned(X11pGetXDisplay) and Assigned(X11pGetXid)
    and Assigned(X11pSetHints);
end;
{$ENDIF}

{$IFDEF UNIX}
{ X display, window id and surface of a realized toplevel on the X11 backend.
  False on any other backend (the gdk_x11_* calls must not see a Wayland
  display) and before the widget is realized. }
function Gtk4X11ToplevelInfo(AWidget: PGtkWidget; out XDisplay: Pointer;
  out XWindow: PtrUInt; out Surface: Pointer): Boolean;
var
  Display: PGdkDisplay;
begin
  Result := False;
  XDisplay := nil;
  XWindow := 0;
  Surface := nil;
  if (AWidget = nil) or not Gtk4IsWidget(PGObject(AWidget)) then Exit;
  if not AWidget^.get_realized then Exit;
  Display := AWidget^.get_display;
  if Display = nil then Exit;
  if StrPas(g_type_name(PGTypeInstance(Display)^.g_class^.g_type)) <> 'GdkX11Display' then Exit;
  if not X11HintsInit then
    InitX11SizeHints;
  if not Assigned(X11pGetXDisplay) or not Assigned(X11pGetXid) then Exit;
  Surface := gtk4_native_get_surface(AWidget);
  if Surface = nil then Exit;
  XDisplay := X11pGetXDisplay(Display);
  if XDisplay = nil then Exit;
  XWindow := X11pGetXid(Surface);
  Result := XWindow <> 0;
end;
{$ENDIF}

{$IFDEF UNIX}
{ Position of the window frame (what the LCL calls Left/Top of a form): the
  origin of the client window minus the decoration the window manager put
  around it (_NET_FRAME_EXTENTS: left, right, top, bottom). Reporting the
  client origin instead makes every "move to Left/Top" shift the window by
  the size of the title bar. }
{ X11 counts in device pixels, GTK and the LCL in application pixels: with
  a scale factor (GDK_SCALE=2, a HiDPI desktop) every position read from or
  given to the X server goes through it. 1 on an ordinary screen. }
function Gtk4X11SurfaceScale(ASurface: Pointer): Integer;
begin
  { not TGdkWindow.get_scale_factor: that binding is a stub (always 1) }
  Result := 1;
  if not X11HintsInit then
    InitX11SizeHints;
  if (ASurface <> nil) and Assigned(X11pSurfaceScale) then
    Result := X11pSurfaceScale(ASurface);
  if Result < 1 then
    Result := 1;
end;

function Gtk4X11GetFramePos(AWidget: PGtkWidget; out X, Y: LongInt): Boolean;
var
  XDisplay, Surface: Pointer;
  XWindow, ChildReturn, AType, NItems, BytesAfter: PtrUInt;
  AFormat, AScale: LongInt;
  AData: Pointer;
begin
  Result := False;
  X := 0;
  Y := 0;
  if not Gtk4X11ToplevelInfo(AWidget, XDisplay, XWindow, Surface) then Exit;
  if not Assigned(X11pTranslateCoordinates) or not Assigned(X11pDefaultRootWindow) then Exit;
  ChildReturn := 0;
  if X11pTranslateCoordinates(XDisplay, XWindow,
    X11pDefaultRootWindow(XDisplay), 0, 0, X, Y, ChildReturn) = 0 then Exit;
  Result := True;
  { the frame is taken off in device pixels, the result divided once }
  AScale := Gtk4X11SurfaceScale(Surface);
  try
  if not Assigned(X11pGetWindowProperty) or not Assigned(X11pFree)
  or not Assigned(X11pInternAtom) then Exit;
  AData := nil;
  AType := 0;
  AFormat := 0;
  NItems := 0;
  BytesAfter := 0;
  if (X11pGetWindowProperty(XDisplay, XWindow,
        X11pInternAtom(XDisplay, '_NET_FRAME_EXTENTS', False), 0, 4, False,
        X11_XA_CARDINAL, @AType, @AFormat, @NItems, @BytesAfter, @AData) = 0)
  and (AData <> nil) then
  begin
    if (AType = X11_XA_CARDINAL) and (AFormat = 32) and (NItems >= 4) then
    begin
      Dec(X, LongInt(PPtrUInt(AData)[0]));
      Dec(Y, LongInt(PPtrUInt(AData)[2]));
    end;
    X11pFree(AData);
  end;
  finally
    if AScale > 1 then
    begin
      X := X div AScale;
      Y := Y div AScale;
    end;
  end;
end;

function Gtk4WindowMoveIdleCB(AData: gpointer): gboolean; cdecl;
begin
  Result := False;
  if not Gtk4IsLiveWidgetPointer(AData) then Exit;
  if not (TObject(AData) is TGtk4Window) then Exit;
  TGtk4Window(AData).FMoveIdle := 0;
  TGtk4Window(AData).CheckSendLMMove;
end;

{ GdkX11Display::xevent. GTK 4 has no signal for "the window was moved", so
  the ConfigureNotify of a tracked form is noticed here; the position itself
  is read later from an idle. Always returns False: GDK must see the event. }
function Gtk4X11XEventCB({%H-}ADisplay: PGdkDisplay; AXEvent: Pointer;
  {%H-}AData: gpointer): gboolean; cdecl;
var
  i: Integer;
  W: PtrUInt;
begin
  Result := False;
  if (AXEvent = nil) or (X11TrackedWindows = nil) then Exit;
  if PX11ConfigureEventHead(AXEvent)^.type_ <> X11_ConfigureNotify then Exit;
  W := PX11ConfigureEventHead(AXEvent)^.window;
  if (W = 0) or (W <> PX11ConfigureEventHead(AXEvent)^.event) then Exit;
  for i := 0 to X11TrackedWindows.Count - 1 do
    if TGtk4Window(X11TrackedWindows[i]).FXWindow = W then
    begin
      TGtk4Window(X11TrackedWindows[i]).ScheduleMoveCheck;
      Break;
    end;
end;
{$ENDIF}

{ Neither minimized, maximized nor fullscreen. GTK learns about a state the
  window manager set only after its answer, so the state the form asked for
  counts too (a form shown with WindowState = wsMaximized). }
function TGtk4Window.IsNormalState: Boolean;
begin
  Result := False;
  if not IsWidgetOk or not Gtk4IsGtkWindow(FWidget) then Exit;
  if IsIconic or PGtkWindow(FWidget)^.is_maximized
  or gtk4_window_is_fullscreen(PGtkWindow(FWidget)) then Exit;
  { the rest only for forms whose position is tracked (FXWindow): others,
    such as a designer form, keep the plain GTK answer }
  if FXWindow <> 0 then
  begin
    if (LCLObject is TCustomForm)
    and (TCustomForm(LCLObject).WindowState <> wsNormal) then Exit;
    if FStateAskedAt <> 0 then
    begin
      { a request the window manager never answers (refused, or the window
        had the state already) must not block the window for good }
      if g_get_monotonic_time - FStateAskedAt < 3000000 then Exit;
      FStateAskedAt := 0;
    end;
  end;
  Result := True;
end;

procedure TGtk4Window.ScheduleMoveCheck;
begin
  {$IFDEF UNIX}
  if FXWindow = 0 then Exit;
  if FMoveIdle = 0 then
    FMoveIdle := g_idle_add(@Gtk4WindowMoveIdleCB, Self);
  {$ENDIF}
end;

{ The size of a maximized, fullscreen or tiled window. GTK keeps the default
  size of a window as it was before such a state (should_remember_size in
  gtkwindow.c), so there the default size is not the size the window has:
  the allocation is (measured: a maximized form kept the client size and the
  bounds it had before, its anchored children did not follow). False = the
  default size counts, as everywhere else. }
function TGtk4Window.StateSize(out W, H: gint): Boolean;
const
  NotRemembered = GDK_TOPLEVEL_STATE_MAXIMIZED or GDK_TOPLEVEL_STATE_FULLSCREEN
    or GDK_TOPLEVEL_STATE_TILED;
var
  Surface: PGdkWindow;
begin
  Result := False;
  W := 0;
  H := 0;
  if not IsWidgetOk or not Gtk4IsGtkWindow(FWidget) then Exit;
  if not FWidget^.get_realized or not FWidget^.get_mapped then Exit;
  Surface := gtk4_native_get_surface(FWidget);
  if Surface = nil then Exit;
  if (gdk4_toplevel_get_state(Surface) and NotRemembered) = 0 then Exit;
  W := FWidget^.get_allocated_width;
  H := FWidget^.get_allocated_height;
  Result := (W > 0) and (H > 0);
end;

function Gtk4WindowSizeIdleCB(AData: gpointer): gboolean; cdecl;
begin
  Result := False;
  if not Gtk4IsLiveWidgetPointer(AData) then Exit;
  if not (TObject(AData) is TGtk4Window) then Exit;
  TGtk4Window(AData).FSizeIdle := 0;
  TGtk4Window(AData).CheckStateSize;
end;

procedure TGtk4Window.ScheduleSizeCheck;
begin
  if FSizeIdle = 0 then
    FSizeIdle := g_idle_add(@Gtk4WindowSizeIdleCB, Self);
end;

{ the surface got a size: GTK has allocated the window by now (its own
  handler of "layout" is connected at realize, before this one) }
procedure Gtk4WindowSurfaceLayoutCB(ASurface: PGObject; {%H-}AWidth, {%H-}AHeight: gint;
  AData: gpointer); cdecl;
begin
  if not Gtk4IsLiveWidgetPointer(AData) then Exit;
  if not (TObject(AData) is TGtk4Window) then Exit;
  if not TGtk4Window(AData).IsWidgetOk
  or (Pointer(gtk4_native_get_surface(TGtk4Window(AData).Widget)) <> Pointer(ASurface)) then Exit;
  TGtk4Window(AData).ScheduleSizeCheck;
end;

{ Tells the form the size its window has when that is not the size the form
  has: entering a state whose size the default size does not follow
  (StateSize), a size change in such a state, and leaving it - the default
  size did not change then, so nothing else reports. The state the form has
  is not touched: a state GTK and the form do not agree on yet is left to
  Gtk4WindowStateNotifyCB. }
procedure TGtk4Window.CheckStateSize;
var
  W, H: gint;
  MinW, MinH: gint;
  TheForm: TCustomForm;
  Msg: TLMSize;
  AType: PtrInt;
begin
  if not IsWidgetOk or not Gtk4IsGtkWindow(FWidget) then Exit;
  if not FWidget^.get_mapped then Exit;   { hidden since the check was asked for }
  if not CanSendLCLMessage or InUpdate then Exit;
  if not (LCLObject is TCustomForm) then Exit;
  TheForm := TCustomForm(LCLObject);
  if csDesigning in TheForm.ComponentState then Exit;
  if IsIconic or (TheForm.WindowState = wsMinimized) then Exit;
  if StateSize(W, H) then
  begin
    if gtk4_window_is_fullscreen(PGtkWindow(FWidget)) then
    begin
      if TheForm.WindowState <> wsFullScreen then Exit;
      AType := SIZE_FULLSCREEN;
    end else
    if PGtkWindow(FWidget)^.is_maximized then
    begin
      if TheForm.WindowState <> wsMaximized then Exit;
      AType := SIZE_MAXIMIZED;
    end else
    begin
      if TheForm.WindowState <> wsNormal then Exit;
      AType := SIZE_RESTORED;
    end;
  end else
  begin
    if (TheForm.WindowState <> wsNormal) or (FStateAskedAt <> 0) then Exit;
    if PGtkWindow(FWidget)^.is_maximized
    or gtk4_window_is_fullscreen(PGtkWindow(FWidget)) then Exit;
    PGtkWindow(FWidget)^.get_default_size(@W, @H);
    FWidget^.get_size_request(@MinW, @MinH);
    if (MinW > 0) and (W < MinW) then W := MinW;
    if (MinH > 0) and (H < MinH) then H := MinH;
    if (W <= 0) or (H <= 0) then Exit;
    AType := SIZE_RESTORED;
  end;
  Dec(H, GetNonClientOverhead);
  if H < 1 then H := 1;
  if (W = TheForm.Width) and (H = TheForm.Height)
  and not TheForm.ClientRectNeedsInterfaceUpdate then Exit;
  TheForm.InvalidateClientRectCache(False);
  FillChar(Msg{%H-}, SizeOf(Msg), #0);
  Msg.Msg := LM_SIZE;
  Msg.SizeType := AType or Size_SourceIsInterface;
  Msg.Width := Word(W);
  Msg.Height := Word(H);
  DeliverMessage(Msg);
end;

{ GTK 4 removed gtk_window_move. On X11 a decorated, mapped form is moved
  with XMoveWindow: the window manager reads the request as the position of
  the frame. Nothing is sent when the frame is already known to be there
  (the same rule as gtk2), so a resize does not pull a window back, and not
  while the window is minimized, maximized or fullscreen. Undecorated
  windows keep their own path in SetBounds. }
procedure TGtk4Window.PlaceFrame(ALeft, ATop: Integer; AForce: Boolean);
{$IFDEF UNIX}
var
  XDisplay, Surface: Pointer;
  XWindow: PtrUInt;
begin
  if not IsWidgetOk or not Gtk4IsGtkWindow(FWidget) then Exit;
  if FXWindow = 0 then Exit;                { only forms that are tracked }
  if wtHintWindow in FWidgetType then Exit;
  { undecorated: SetBounds moves it itself; here only for the first place
    after a map }
  if not AForce and not PGtkWindow(FWidget)^.get_decorated then Exit;
  if not FWidget^.get_mapped then Exit;
  if not IsNormalState then
  begin
    { shown maximized (or minimized, fullscreen): the place is given when
      the window becomes normal, see CheckSendLMMove }
    if AForce then
      FPlacePending := True;
    { a place given to a maximized window is not applied: the form is told
      again where the window is (qt5, gtk2: Left/Top stay those of the
      maximized window) }
    if FMoveTracked and ((FLastMoveX <> ALeft) or (FLastMoveY <> ATop))
    and PGtkWindow(FWidget)^.is_maximized and not IsIconic
    and not gtk4_window_is_fullscreen(PGtkWindow(FWidget)) then
    begin
      FMoveTracked := False;
      ScheduleMoveCheck;
    end;
    Exit;
  end;
  if not AForce and FMoveTracked
  and (FLastMoveX = ALeft) and (FLastMoveY = ATop) then Exit;
  if not Gtk4X11ToplevelInfo(FWidget, XDisplay, XWindow, Surface) then Exit;
  if not Assigned(X11pMoveWindow) then Exit;
  FPlacePending := False;
  X11pMoveWindow(XDisplay, XWindow, ALeft * Gtk4X11SurfaceScale(Surface),
    ATop * Gtk4X11SurfaceScale(Surface));
  { What was asked for is the reference for the next comparison, not what
    was last read: of two requests A, B, A made before the window manager
    answered, the last one must not be taken for "already there". If the
    window manager decides otherwise, its (possibly synthetic)
    ConfigureNotify makes CheckSendLMMove report the real place. }
  FLastMoveX := SmallInt(ALeft);
  FLastMoveY := SmallInt(ATop);
  FMoveTracked := True;
end;
{$ELSE}
begin
end;
{$ENDIF}

{ GTK 4 has no skip-taskbar property on GtkWindow; the X11 backend keeps the
  function (gdk_x11_surface_set_skip_taskbar_hint), which works before and
  after the window is mapped. Nothing happens on other backends. }
procedure TGtk4Window.SetSkipTaskBarHint(AValue: Boolean);
{$IFDEF UNIX}
var
  XDisplay, Surface: Pointer;
  XWindow: PtrUInt;
{$ENDIF}
begin
  FSkipTaskbar := AValue;
  {$IFDEF UNIX}
  if Gtk4X11ToplevelInfo(FWidget, XDisplay, XWindow, Surface)
  and Assigned(X11pSetSkipTaskbar) then
    X11pSetSkipTaskbar(Surface, AValue);
  {$ENDIF}
end;

procedure TGtk4Window.SetStayOnTop(AValue: Boolean);
begin
  FStayOnTop := AValue;
  { while the application has taken the flags away (modal form, inactive
    application) a form does not get it; AppRestoreStayOnTopFlags gives it }
  if AValue and Gtk4WidgetSet.StayOnTopSuspended then Exit;
  X11SetAbove(AValue);
end;

{ GTK 4.6 has no keep-above call. On X11 ask the window manager directly
  (EWMH _NET_WM_STATE client message). Only a mapped window is managed, and
  GDK rewrites _NET_WM_STATE when it maps a window, so this is sent again
  after every show (ApplyWindowHints). Does not change FStayOnTop: the
  application-wide remove/restore of the flags uses it too. }
procedure TGtk4Window.X11SetAbove(AValue: Boolean);
{$IFDEF UNIX}
var
  XDisplay, Surface: Pointer;
  XWindow: PtrUInt;
  Ev: TX11ClientMessageEvent;
begin
  if not Gtk4X11ToplevelInfo(FWidget, XDisplay, XWindow, Surface) then Exit;
  if not FWidget^.get_mapped then Exit;
  if not Assigned(X11pSendEvent) or not Assigned(X11pInternAtom)
  or not Assigned(X11pDefaultRootWindow) then Exit;
  FillChar(Ev{%H-}, SizeOf(Ev), 0);
  Ev.type_ := X11_ClientMessage;
  Ev.send_event := 1;
  Ev.display := XDisplay;
  Ev.window := XWindow;
  Ev.message_type := X11pInternAtom(XDisplay, '_NET_WM_STATE', False);
  Ev.format := 32;
  Ev.data[0] := Ord(AValue);         { _NET_WM_STATE_ADD = 1, _REMOVE = 0 }
  Ev.data[1] := PtrInt(X11pInternAtom(XDisplay, '_NET_WM_STATE_ABOVE', False));
  Ev.data[2] := 0;
  Ev.data[3] := 1;                   { source: normal application }
  X11pSendEvent(XDisplay, X11pDefaultRootWindow(XDisplay), False,
    X11_SubstructureRedirectMask or X11_SubstructureNotifyMask, @Ev);
end;
{$ELSE}
begin
end;
{$ENDIF}

{ Hand FIcon to the toplevel surface (X11: _NET_WM_ICON). GTK 4 removed
  gtk_window_set_icon; gdk_toplevel_set_icon_list is what is left. }
procedure TGtk4Window.ApplyIcon;
var
  Surface: PGdkWindow;
  ATexture: PGObject;
  AList: PGList;
  AGdkPixbuf: PGdkPixbuf;
begin
  if not IsWidgetOk or not Gtk4IsGtkWindow(FWidget) then Exit;
  if not FWidget^.get_realized then Exit;
  Surface := gtk4_native_get_surface(FWidget);
  if Surface = nil then Exit;
  if Gtk4IsGdkPixbuf(FIcon) then
  begin
    { FIcon is a copy of the pixels of a TGtk4Image: blue first }
    AGdkPixbuf := Gtk4PixbufToGdkOrder(FIcon);
    if AGdkPixbuf = nil then Exit;
    ATexture := gdk_texture_new_for_pixbuf(AGdkPixbuf);
    g_object_unref(AGdkPixbuf);
    if ATexture = nil then Exit;
    AList := g_list_append(nil, ATexture);
    gdk4_toplevel_set_icon_list(Surface, AList);
    g_list_free(AList);
    g_object_unref(ATexture);
    FIconApplied := True;
  end
  else if FIconApplied then
  begin
    gdk4_toplevel_set_icon_list(Surface, nil);
    FIconApplied := False;
  end;
end;

{ What has to be repeated when the window is shown: called by the widgetset
  after present/show. }
procedure TGtk4Window.ApplyWindowHints;
begin
  if not IsWidgetOk or not Gtk4IsGtkWindow(FWidget) then Exit;
  if FSkipTaskbar then
    SetSkipTaskBarHint(True);
  if FStayOnTop and not Gtk4WidgetSet.StayOnTopSuspended then
    X11SetAbove(True);
  ApplyIcon;
end;

{ Minimizing is only visible in the state of the toplevel surface (GtkWindow
  has properties for maximized and fullscreened, not for minimized). }
procedure Gtk4SurfaceStateNotifyCB(ASurface: PGObject; {%H-}pspec: PGParamSpec;
  AData: gPointer); cdecl;
var
  AWgt: TGtk4Window;
  TheForm: TCustomForm;
  IsMin: Boolean;
  SizeMsg: TLMSize;
begin
  if not Gtk4IsLiveWidgetPointer(AData) then Exit;
  if not (TObject(AData) is TGtk4Window) then Exit;
  AWgt := TGtk4Window(AData);
  { only the surface this window has now }
  if not AWgt.IsWidgetOk
  or (Pointer(gtk4_native_get_surface(AWgt.Widget)) <> Pointer(ASurface)) then Exit;
  IsMin := (gdk4_toplevel_get_state(PGdkWindow(ASurface))
    and GDK_TOPLEVEL_STATE_MINIMIZED) <> 0;
  if IsMin = AWgt.MinimizedSeen then Exit;
  AWgt.MinimizedSeen := IsMin;
  AWgt.FStateAskedAt := 0;
  AWgt.ScheduleMoveCheck;
  if not AWgt.CanSendLCLMessage then Exit;
  if not (AWgt.LCLObject is TCustomForm) then Exit;
  TheForm := TCustomForm(AWgt.LCLObject);
  if csDesigning in TheForm.ComponentState then Exit;

  { tell the form only what it does not know yet (a minimize or restore by
    the window manager); WindowState := ... set the state already }
  if IsMin <> (TheForm.WindowState = wsMinimized) then
  begin
    FillChar(SizeMsg{%H-}, SizeOf(SizeMsg), 0);
    SizeMsg.Msg := LM_SIZE;
    if IsMin then
      SizeMsg.SizeType := SIZE_MINIMIZED
    else if gtk4_window_is_fullscreen(PGtkWindow(AWgt.Widget)) then
      SizeMsg.SizeType := SIZE_FULLSCREEN
    else if PGtkWindow(AWgt.Widget)^.is_maximized then
      SizeMsg.SizeType := SIZE_MAXIMIZED
    else
      SizeMsg.SizeType := SIZE_RESTORED;
    SizeMsg.SizeType := SizeMsg.SizeType + Size_SourceIsInterface;
    SizeMsg.Width := Word(TheForm.Width);
    SizeMsg.Height := Word(TheForm.Height);
    AWgt.DeliverMessage(SizeMsg);
  end;

  if (Application <> nil) and (TheForm = Application.MainForm) then
  begin
    if IsMin then
      Application.IntfAppMinimize
    else
      Application.IntfAppRestore;
  end;
end;

procedure TGtk4Window.ConnectSurfaceState;
var
  Surface: PGdkWindow;
  {$IFDEF UNIX}
  XDisplay, XSurface: Pointer;
  XWindow: PtrUInt;
  {$ENDIF}
begin
  if not IsWidgetOk or not Gtk4IsGtkWindow(FWidget) then Exit;
  if not FWidget^.get_realized then Exit;
  Surface := gtk4_native_get_surface(FWidget);
  if Surface = nil then Exit;
  {$IFDEF UNIX}
  if Gtk4X11ToplevelInfo(FWidget, XDisplay, XWindow, XSurface) then
  begin
    FXWindow := XWindow;
    if X11TrackedWindows = nil then
      X11TrackedWindows := TFPList.Create;
    if X11TrackedWindows.IndexOf(Self) < 0 then
      X11TrackedWindows.Add(Self);
    if not X11ConfigureHooked then
    begin
      X11ConfigureHooked := True;
      { the display of this window: Gtk4X11ToplevelInfo said it is X11 }
      g_signal_connect_data(FWidget^.get_display, 'xevent',
        TGCallback(@Gtk4X11XEventCB), nil, nil, G_CONNECT_DEFAULT);
    end;
  end;
  {$ENDIF}
  { the surface is new after an unrealize: mark the one that is connected }
  if g_object_get_data(PGObject(Surface), 'lcl-state-notify') = Pointer(Self) then Exit;
  g_object_set_data(PGObject(Surface), 'lcl-state-notify', Self);
  FMinimizedSeen := (gdk4_toplevel_get_state(Surface)
    and GDK_TOPLEVEL_STATE_MINIMIZED) <> 0;
  g_signal_connect_data(Surface, 'notify::state',
    TGCallback(@Gtk4SurfaceStateNotifyCB), Self, nil, G_CONNECT_DEFAULT);
  g_signal_connect_data(Surface, 'layout',
    TGCallback(@Gtk4WindowSurfaceLayoutCB), Self, nil, G_CONNECT_DEFAULT);
end;

function Gtk4X11GetWindowOrigin(AWidget: PGtkWidget; out X, Y: LongInt): Boolean;
{$IFDEF UNIX}
var
  Display: PGdkDisplay;
  Surface: PGdkWindow;
  XDisplay: Pointer;
  XWindow, RootWindow, ChildReturn: PtrUInt;
begin
  Result := False;
  X := 0;
  Y := 0;
  if (AWidget = nil) or not Gtk4IsWidget(PGObject(AWidget)) then Exit;
  if not X11HintsInit then
    InitX11SizeHints;
  if not Assigned(X11pTranslateCoordinates) or not Assigned(X11pGetXDisplay)
     or not Assigned(X11pGetXid) or not Assigned(X11pDefaultRootWindow) then
    Exit;
  Display := gdk_display_get_default;
  if Display = nil then Exit;
  { the gdk_x11_* calls must not see a Wayland display (as Gtk4X11ToplevelInfo) }
  if StrPas(g_type_name(PGTypeInstance(Display)^.g_class^.g_type)) <> 'GdkX11Display' then Exit;
  XDisplay := X11pGetXDisplay(Display);
  if XDisplay = nil then Exit;
  Surface := gtk4_native_get_surface(AWidget);
  if Surface = nil then Exit;
  XWindow := X11pGetXid(Surface);
  RootWindow := X11pDefaultRootWindow(XDisplay);
  ChildReturn := 0;
  Result := X11pTranslateCoordinates(XDisplay, XWindow, RootWindow,
    0, 0, X, Y, ChildReturn) <> 0;
  if Result then
  begin
    X := X div Gtk4X11SurfaceScale(Surface);
    Y := Y div Gtk4X11SurfaceScale(Surface);
  end;
end;
{$ELSE}
begin
  Result := False;
  X := 0;
  Y := 0;
end;
{$ENDIF}

{$IFDEF UNIX}
{ The default display when it is an X11 display, with its Xlib display. }
function Gtk4X11DefaultDisplay(out XDisplay: Pointer): Boolean;
var
  Display: PGdkDisplay;
begin
  Result := False;
  XDisplay := nil;
  Display := gdk_display_get_default;
  if Display = nil then Exit;
  if StrPas(g_type_name(PGTypeInstance(Display)^.g_class^.g_type)) <> 'GdkX11Display' then Exit;
  if not X11HintsInit then
    InitX11SizeHints;
  if not Assigned(X11pGetXDisplay) then Exit;
  XDisplay := X11pGetXDisplay(Display);
  Result := XDisplay <> nil;
end;
{$ENDIF}

function Gtk4X11ScreenScale: Integer;
{$IFDEF UNIX}
var
  XDisplay: Pointer;
  AMonitors: PGListModel;
  AMonitor: PGdkMonitor;
begin
  { the scale factor is one for the whole X screen }
  Result := 1;
  if not Gtk4X11DefaultDisplay(XDisplay) then Exit;
  AMonitors := gtk4_display_get_monitors(gdk_display_get_default);
  if (AMonitors <> nil) and (g_list_model_get_n_items(AMonitors) > 0) then
  begin
    AMonitor := PGdkMonitor(g_list_model_get_item(AMonitors, 0));
    if AMonitor <> nil then
    begin
      Result := gdk_monitor_get_scale_factor(AMonitor);
      g_object_unref(AMonitor);
    end;
  end;
  if Result < 1 then
    Result := 1;
end;
{$ELSE}
begin
  Result := 1;
end;
{$ENDIF}

function Gtk4X11QueryPointer(out X, Y: LongInt): Boolean;
{$IFDEF UNIX}
var
  XDisplay: Pointer;
  ARoot, AChild: PtrUInt;
  AWinX, AWinY, AScale: LongInt;
  AMask: LongWord;
begin
  Result := False;
  X := 0;
  Y := 0;
  if not Gtk4X11DefaultDisplay(XDisplay) then Exit;
  if not Assigned(X11pQueryPointer) or not Assigned(X11pDefaultRootWindow) then Exit;
  ARoot := 0; AChild := 0; AWinX := 0; AWinY := 0; AMask := 0;
  Result := X11pQueryPointer(XDisplay, X11pDefaultRootWindow(XDisplay),
    ARoot, AChild, X, Y, AWinX, AWinY, AMask) <> 0;
  if Result then
  begin
    AScale := Gtk4X11ScreenScale;
    X := X div AScale;
    Y := Y div AScale;
  end;
end;
{$ELSE}
begin
  Result := False;
  X := 0;
  Y := 0;
end;
{$ENDIF}

function Gtk4X11GetFrameExtents(AWidget: PGtkWidget; out ALeft, ARight, ATop, ABottom: LongInt): Boolean;
{$IFDEF UNIX}
var
  XDisplay, Surface: Pointer;
  XWindow, AType, NItems, BytesAfter: PtrUInt;
  AFormat: LongInt;
  AData: Pointer;
begin
  Result := False;
  ALeft := 0; ARight := 0; ATop := 0; ABottom := 0;
  if not Gtk4X11ToplevelInfo(AWidget, XDisplay, XWindow, Surface) then Exit;
  if not Assigned(X11pGetWindowProperty) or not Assigned(X11pFree)
  or not Assigned(X11pInternAtom) then Exit;
  AData := nil;
  AType := 0;
  AFormat := 0;
  NItems := 0;
  BytesAfter := 0;
  if (X11pGetWindowProperty(XDisplay, XWindow,
        X11pInternAtom(XDisplay, '_NET_FRAME_EXTENTS', False), 0, 4, False,
        X11_XA_CARDINAL, @AType, @AFormat, @NItems, @BytesAfter, @AData) = 0)
  and (AData <> nil) then
  begin
    if (AType = X11_XA_CARDINAL) and (AFormat = 32) and (NItems >= 4) then
    begin
      ALeft := LongInt(PPtrUInt(AData)[0]) div Gtk4X11SurfaceScale(Surface);
      ARight := LongInt(PPtrUInt(AData)[1]) div Gtk4X11SurfaceScale(Surface);
      ATop := LongInt(PPtrUInt(AData)[2]) div Gtk4X11SurfaceScale(Surface);
      ABottom := LongInt(PPtrUInt(AData)[3]) div Gtk4X11SurfaceScale(Surface);
      Result := True;
    end;
    X11pFree(AData);
  end;
end;
{$ELSE}
begin
  Result := False;
  ALeft := 0; ARight := 0; ATop := 0; ABottom := 0;
end;
{$ENDIF}

function Gtk4PrimaryMonitorIndex: guint;
{$IFDEF UNIX}
var
  XDisplay: Pointer;
  APrimary: Pointer;
  AMonitors: PGListModel;
  AItem: Pointer;
  i, n: guint;
begin
  Result := 0;
  if not Gtk4X11DefaultDisplay(XDisplay) then Exit;
  if not Assigned(X11pPrimaryMonitor) then Exit;
  APrimary := X11pPrimaryMonitor(gdk_display_get_default); { not ours }
  if APrimary = nil then Exit;
  AMonitors := gtk4_display_get_monitors(gdk_display_get_default);
  if AMonitors = nil then Exit;
  n := g_list_model_get_n_items(AMonitors);
  i := 0;
  while i < n do
  begin
    AItem := g_list_model_get_item(AMonitors, i);
    if AItem <> nil then
      g_object_unref(AItem);
    if AItem = APrimary then
      Exit(i);
    Inc(i);
  end;
end;
{$ELSE}
begin
  Result := 0;
end;
{$ENDIF}

function Gtk4X11MonitorWorkarea(AMonitor: PGdkMonitor; out ARect: TGdkRectangle): Boolean;
{$IFDEF UNIX}
var
  XDisplay: Pointer;
begin
  Result := False;
  ARect.x := 0; ARect.y := 0; ARect.width := 0; ARect.height := 0;
  if AMonitor = nil then Exit;
  if not Gtk4X11DefaultDisplay(XDisplay) then Exit;
  if not Assigned(X11pMonitorWorkarea) then Exit;
  if StrPas(g_type_name(PGTypeInstance(AMonitor)^.g_class^.g_type)) <> 'GdkX11Monitor' then Exit;
  X11pMonitorWorkarea(AMonitor, @ARect);
  Result := (ARect.width > 0) and (ARect.height > 0)
    and (ARect.width <= 32768) and (ARect.height <= 32768);
end;
{$ELSE}
begin
  Result := False;
  ARect.x := 0; ARect.y := 0; ARect.width := 0; ARect.height := 0;
end;
{$ENDIF}

{ GTK4: notify::default-height / default-width callback.
  Two responsibilities:
  1. Enforce max constraints by snapping back (synchronous — critical on X11
     where the WM caches XSizeHints at drag start).
  2. Deliver LM_SIZE to the LCL.  In GTK4, notify::width/height does NOT
     fire for GtkWindow — only notify::default-width/height does.  Without
     this, the LCL never learns about user-initiated window resizes.
  FEnforcingMax prevents recursion (our set_default_size triggers another
  notify). }
procedure Gtk4WindowNotifyDefaultSizeCB({%H-}AWidget: PGObject;
  {%H-}pspec: Pointer; AData: gpointer); cdecl;
var
  AWindow: TGtk4Window;
  CurW, CurH: gint;
  MinW, MinH: gint;
  NeedFix: Boolean;
  Msg: TLMSize;
begin
  { Safety: verify the Pascal widget object is still attached to this GObject.
    During destruction, the GtkWindow may emit notify signals after the
    Pascal object has been freed or detached. }
  if g_object_get_data(AWidget, 'lclwidget') = nil then Exit;
  AWindow := TGtk4Window(AData);
  if (AWindow = nil) or not AWindow.IsWidgetOk then Exit;
  if AWindow.FEnforcingMax then Exit; { prevent recursion }

  PGtkWindow(AWindow.Widget)^.get_default_size(@CurW, @CurH);

  { GTK won't display below its minimum (set_size_request), but
    get_default_size may return a value below that minimum.
    Clamp up so our size reporting reflects the actual window. }
  AWindow.Widget^.get_size_request(@MinW, @MinH);
  if (MinW > 0) and (CurW < MinW) then CurW := MinW;
  if (MinH > 0) and (CurH < MinH) then CurH := MinH;

  { --- Constraint enforcement --- }
  if (AWindow.FMaxWidth > 0) or (AWindow.FMaxHeight > 0) then
  begin
    NeedFix := False;
    if (AWindow.FMaxHeight > 0) and (CurH > AWindow.FMaxHeight) then
    begin
      CurH := AWindow.FMaxHeight;
      NeedFix := True;
    end;
    if (AWindow.FMaxWidth > 0) and (CurW > AWindow.FMaxWidth) then
    begin
      CurW := AWindow.FMaxWidth;
      NeedFix := True;
    end;

    if NeedFix then
    begin
      AWindow.FEnforcingMax := True;
      try
        PGtkWindow(AWindow.Widget)^.set_default_size(CurW, CurH);
      finally
        AWindow.FEnforcingMax := False;
      end;
    end;
    { Do NOT rewrite WM_NORMAL_HINTS here — see Gtk4WindowAfterPaintCB.
      The snap-back above is the sole max-size enforcement. }
  end;

  { --- Deliver LM_SIZE to LCL --- }
  if not Assigned(AWindow.LCLObject) then Exit;
  if not AWindow.CanSendLCLMessage then Exit;
  if AWindow.InUpdate then Exit;
  if (CurW <= 0) or (CurH <= 0) then Exit;
  { maximized, fullscreen, tiled: the default size is not the size of the
    window (TGtk4Window.StateSize) }
  if AWindow.StateSize(MinW, MinH) then
  begin
    AWindow.ScheduleSizeCheck;
    Exit;
  end;

  { GTK4: Convert GtkWindow size to LCL Height by subtracting non-client
    overhead (menu bar).  This is the inverse of SetBounds which adds
    overhead before set_default_size.  The LCL Height convention is:
    Height = client area (excluding menu bar), matching getClientRect. }
  Dec(CurH, AWindow.GetNonClientOverhead);
  if CurH < 1 then CurH := 1;

  { Invalidate the cached client rect so that WMSize (triggered by LM_SIZE
    below) recomputes it with fresh, consistent values.  We must NOT call
    DoAdjustClientRectChange here because GetWindowSize may still return
    stale allocation while the LCLObject dimensions haven't been updated yet
    by WMSize — that mismatch inflates the client rect and mispositions
    anchored children.  Qt5 follows the same pattern: alignment runs only
    after SetBounds has updated the form's dimensions. }
  if ((CurW <> AWindow.LCLObject.Width) or (CurH <> AWindow.LCLObject.Height) or
     AWindow.LCLObject.ClientRectNeedsInterfaceUpdate) then
    AWindow.LCLObject.InvalidateClientRectCache(False);

  FillChar(Msg{%H-}, SizeOf(Msg), #0);
  Msg.Msg := LM_SIZE;
  Msg.SizeType := SIZE_RESTORED or Size_SourceIsInterface;
  Msg.Width := Word(CurW);
  Msg.Height := Word(CurH);
  AWindow.DeliverMessage(Msg);

  { Check for position changes and send LM_MOVE if needed }
  AWindow.CheckSendLMMove;
end;

{ Per-frame move polling for max-constrained windows.  Connected only when
  FMaxWidth/FMaxHeight > 0 (SetMaxSize/ConnectAfterPaint).  Do NOT rewrite
  WM_NORMAL_HINTS here: GTK4's compute_toplevel_size unconditionally rewrites
  the hints (PMinSize only) on every layout pass, so reasserting PMaxSize per
  frame makes the hint content toggle min-only <-> min+max at frame rate.
  Mutter re-evaluates window features on each change (fixed height <->
  vertically resizable), rebuilding the frame — visible as rapid full-width
  flicker at the window bottom whenever hover animations produce frames.
  Max size is enforced solely by the notify::default-size snap-back in
  Gtk4WindowNotifyDefaultSizeCB. }
procedure Gtk4WindowAfterPaintCB({%H-}AClock: PGdkFrameClock; AData: gpointer); cdecl;
var
  AWindow: TGtk4Window;
begin
  if (AData = nil) or not Gtk4IsWidget(PGtkWidget(AData)) then Exit;
  AWindow := TGtk4Window(g_object_get_data(PGObject(AData), 'lclwidget'));
  if (AWindow = nil) or not AWindow.IsWidgetOk then Exit;
  { Track window position changes and send LM_MOVE }
  AWindow.CheckSendLMMove;
end;

class function TGtk4Window.decoration_flags(Aform: TCustomForm): TGdkWMDecoration;
var
  icns:TBorderIcons;
  bs:TFormBorderStyle;
begin
  Result := [];
  icns:=AForm.BorderIcons;
  bs:=AForm.BorderStyle;

  case bs of
  bsSingle: Include(Result, GDK_DECOR_TITLE{GDK_DECOR_BORDER});
  bsDialog:
      Result += [GDK_DECOR_BORDER, GDK_DECOR_TITLE];
  bsSizeable:
    begin
      if biMaximize in icns then
        Include(Result, GDK_DECOR_MAXIMIZE);
      if biMinimize in icns then
        Include(Result, GDK_DECOR_MINIMIZE);
      Result += [GDK_DECOR_BORDER, GDK_DECOR_RESIZEH, GDK_DECOR_TITLE];
    end;
  bsSizeToolWin:
    Result += [GDK_DECOR_BORDER, GDK_DECOR_RESIZEH, GDK_DECOR_TITLE];
  bsToolWindow:
    Include(Result, GDK_DECOR_BORDER);
  bsNone: Result := [];
  end;

  if GDK_DECOR_TITLE in Result then
  if biSystemMenu in icns then
     Include(Result, GDK_DECOR_MENU);
end;

function TGtk4Window.ShowState(nstate:integer):boolean; // winapi ShowWindow
begin
  if not Gtk4IsGtkWindow(fWidget) then
    exit(false);
  if not Gtk4WindowCanPresent(Self) then
  begin
    Hide;
    exit(true);
  end;
  { what was asked for is known at once; what the window has follows later
    (Gtk4WindowStateNotifyCB then records the answer) }
  if nstate in [SW_SHOWMAXIMIZED, SW_MINIMIZE, SW_SHOWMINIMIZED,
    SW_SHOWMINNOACTIVE, SW_SHOWFULLSCREEN] then
    FStateAskedAt := g_get_monotonic_time
  else
    FStateAskedAt := 0;
  FNormalAsked := nstate in [SW_SHOWNORMAL, SW_RESTORE];
  case nstate of
  SW_SHOWNORMAL:
    begin
      { GTK4: GdkWindow state query removed. Just present the window.
        unmaximize leaves the fullscreen state alone, so wsFullScreen ->
        wsNormal has to drop it explicitly (only when it is set). }
      if gtk4_window_is_fullscreen(PGtkWindow(fWidget)) then
        PGtkWindow(fWidget)^.unfullscreen;
      PGtkWindow(fWidget)^.unmaximize;
      PGtkWindow(fWidget)^.present;
    end;
  SW_SHOWMAXIMIZED:
    begin
      if gtk4_window_is_fullscreen(PGtkWindow(fWidget)) then
        PGtkWindow(fWidget)^.unfullscreen;
      PGtkWindow(fWidget)^.maximize;
    end;
  SW_MINIMIZE, SW_SHOWMINIMIZED, SW_SHOWMINNOACTIVE:
    gtk4_window_minimize(PGtkWindow(fWidget));
  SW_SHOWFULLSCREEN: PGtkWindow(fWidget)^.fullscreen;
  SW_RESTORE:
    begin
      { Restore from minimized, maximized or fullscreen to normal state }
      PGtkWindow(fWidget)^.unmaximize;
      gtk_window_unminimize(PGtkWindow(fWidget));
      PGtkWindow(fWidget)^.unfullscreen;
      PGtkWindow(fWidget)^.present;
    end;
  SW_SHOWNOACTIVATE:
    begin
      { Show without activating — present would steal focus }
      PGtkWidget(fWidget)^.show;
    end;
  else
    PGtkWidget(fWidget)^.show;
  end;
  Result := true;
  Gtk4TellUntoldFocus(Self); { the last step: handlers of the program run }
end;

procedure TGtk4Window.UpdateWindowState; // LCL WindowState
const
  ShowCommands: array[TWindowState] of Integer =
      (SW_SHOWNORMAL, SW_MINIMIZE, SW_SHOWMAXIMIZED, SW_SHOWFULLSCREEN);
begin
  ShowState(ShowCommands[TCustomForm(LCLObject).WindowState]);
end;

function TGtk4Window.CreateWidget(const Params: TCreateParams): PGtkWidget;
var
  AForm: TCustomForm;
begin
  FIcon := nil;
  FScrollX := 0;
  FScrollY := 0;
  FMaxWidth := 0;
  FMaxHeight := 0;
  FComputeSizeId := 0;
  FEnforcingMax := False;

  FHasPaint := True;
  AForm := TCustomForm(LCLObject);

  if not Assigned(LCLObject.Parent) then
  begin
    { GTK4: gtk_window_new() takes no args, always creates toplevel }
    Result := gtk4_window_new;
    FWidget := Result;
    Title := Params.Caption;
    { GTK4: gdk_window_set_decorations removed. Use gtk_window_set_decorated. }
    gtk_window_set_decorated(PGtkWindow(Result), AForm.BorderStyle <> bsNone);
    if AForm.AlphaBlend then
      gtk_widget_set_opacity(Result, TForm(LCLObject).AlphaBlendValue/255);

    FWidgetType := [wtWidget, wtLayout, wtScrollingWin, wtWindow];
  end else
  begin
    { GTK4: gtk_scrolled_window_new() takes no args }
    Result := gtk4_scrolled_window_new;
    FWidgetType := [wtWidget, wtLayout, wtScrollingWin, wtCustomControl]
  end;
  Text := Params.Caption;

  { GTK4: TGtkVBox removed. Use gtk_box_new with vertical orientation. }
  FBox := PGtkBox(gtk_box_new(GTK_ORIENTATION_VERTICAL, 0));

  { GTK4: Create GMenu model + GtkPopoverMenuBar instead of GtkMenuBar }
  FMenuModel := nil;
  FMenuActionGroup := nil;
  FMenuBar := nil;
  if (AForm.Menu <> nil) then
  begin
    FMenuModel := PGMenu(g_menu_new);
    FMenuActionGroup := g_simple_action_group_new;
    FMenuBar := gtk4_popover_menu_bar_new_from_model(PGMenuModel(FMenuModel));
    gtk_widget_insert_action_group(FMenuBar, PgChar('menu'), PGActionGroup(FMenuActionGroup));
    g_object_set_data(Result,'lclmenubar',GPointer(1));
    gtk4_box_append(FBox, FMenuBar);
  end;

  { GTK4: gtk_scrolled_window_new() takes no args }
  FScrollWin := PGtkScrolledWindow(gtk4_scrolled_window_new);
  g_object_set_data(FScrollWin,'lclscrollingwindow',GPointer(1));
  g_object_set_data(PGObject(FScrollWin), 'lclwidget', Self);

  { GTK4: TGtkLayout removed. Use TGtkFixed instead. }
  FCentralWidget := TGtkFixed.new;
  g_object_set_data(PGObject(FCentralWidget), 'lclwidget', Self);
  g_object_set_data(PGObject(FCentralWidget), 'lcl-scroll-fixed', GPointer(1));
  gtk4_widget_set_can_target(FCentralWidget, True);

  { GTK4: ScrolledWindow.add / add_with_viewport removed. Use set_child. }
  gtk4_scrolled_window_set_child(FScrollWin, FCentralWidget);

  { GTK4: Use GtkOverlay so the DrawingArea renders ON TOP of form content.
    Hierarchy: GtkBox → GtkOverlay → [ScrolledWindow (main), DrawingArea (overlay)]
    This ensures custom painting appears above all child widgets. }
  FOverlay := PGtkWidget(gtk4_overlay_new);
  FOverlay^.set_hexpand(True);
  FOverlay^.set_vexpand(True);
  PGtkWidget(FScrollWin)^.set_hexpand(True);
  PGtkWidget(FScrollWin)^.set_vexpand(True);
  gtk4_overlay_set_child(PGtkOverlay(FOverlay), PGtkWidget(FScrollWin));

  SetupPaintArea(PGtkOverlay(FOverlay));

  { GTK4: pack_end removed. Use gtk4_box_append (appends at end). }
  gtk4_box_append(FBox, FOverlay);

  { GTK4: Start with POLICY_NEVER — matching GTK2 behaviour. The patched
    LCLFixedLayoutMeasure returns minimum=0 for tagged GtkFixed children,
    so POLICY_NEVER no longer propagates a large minimum to the window.
    LCL manages scrollbar visibility via ShowScrollBar/SetScrollInfo which
    switch to POLICY_ALWAYS/POLICY_NEVER as needed. Overlay scrolling is
    disabled so GTK4 does not show transient scrollbar indicators on hover
    (which would conflict with LCL scrollbar management and cause flicker). }
  FScrollWin^.set_policy(GTK_POLICY_NEVER, GTK_POLICY_NEVER);
  FScrollWin^.set_overlay_scrolling(False);
  FScrollWin^.set_kinetic_scrolling(False);
  FScrollWin^.set_propagate_natural_height(False);
  FScrollWin^.set_propagate_natural_width(False);
  g_signal_connect_data(
    gtk_scrolled_window_get_vadjustment(FScrollWin), 'value-changed',
    TGCallback(@Gtk4WindowVScrollPinCB), Self, nil, G_CONNECT_DEFAULT);
  g_signal_connect_data(
    gtk_scrolled_window_get_hadjustment(FScrollWin), 'value-changed',
    TGCallback(@Gtk4WindowHScrollPinCB), Self, nil, G_CONNECT_DEFAULT);
  FScrollWin^.get_vscrollbar^.set_can_focus(False);
  FScrollWin^.get_hscrollbar^.set_can_focus(False);
  Gtk4WindowConnectScroll(Self, gtk_scrolled_window_get_vadjustment(FScrollWin));
  Gtk4WindowConnectScroll(Self, gtk_scrolled_window_get_hadjustment(FScrollWin));
  g_signal_connect_data(FScrollWin, 'scroll-child',
    TGCallback(@Gtk4WindowScrollChildCB), nil, nil, G_CONNECT_DEFAULT);

  { GTK4: PGtkContainer^.add removed. Use gtk_window_set_child for windows. }
  if wtWindow in FWidgetType then
    gtk4_window_set_child(PGtkWindow(Result), PGtkWidget(FBox))
  else
    gtk4_scrolled_window_set_child(PGtkScrolledWindow(Result), PGtkWidget(FBox));

  if wtWindow in FWidgetType then
  begin
    g_signal_connect_data(Result, 'close-request', TGCallback(@Gtk4CloseRequestCB), Self, nil, G_CONNECT_DEFAULT);
    { GTK4: Track window state changes via property notify signals }
    g_signal_connect_data(Result, 'notify::maximized', TGCallback(@Gtk4WindowStateNotifyCB), Self, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(Result, 'notify::fullscreened', TGCallback(@Gtk4WindowStateNotifyCB), Self, nil, G_CONNECT_DEFAULT);
    { GTK4: notify::width/height does NOT fire for GtkWindow — only child
      widgets.  Use notify::default-width/height instead.  This callback
      handles both constraint enforcement and LM_SIZE delivery. }
    FComputeSizeId := g_signal_connect_data(Result, 'notify::default-height',
      TGCallback(@Gtk4WindowNotifyDefaultSizeCB), Self, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(Result, 'notify::default-width',
      TGCallback(@Gtk4WindowNotifyDefaultSizeCB), Self, nil, G_CONNECT_DEFAULT);
    { Single-source LCL focus delivery — see Gtk4WindowFocusWidgetCB. }
    g_signal_connect_data(Result, 'notify::focus-widget',
      TGCallback(@Gtk4WindowFocusWidgetCB), Self, nil, G_CONNECT_DEFAULT);
    g_signal_connect_data(Result, 'notify::is-active',
      TGCallback(@Gtk4WindowIsActiveCB), Self, nil, G_CONNECT_DEFAULT);
  end;

  if AForm.FormStyle = fsSplash then
  begin
    gtk_window_set_decorated(PGtkWindow(Result), False);
    PGtkWindow(Result)^.set_resizable(False);
    Result^.set_size_request(Params.Width, Params.Height);
    FCentralWidget^.set_size_request(Params.Width, Params.Height);
  end;

  { GTK4: Set initial default size BEFORE UpdateWindowState calls present().
    Without this, present() maps the window at its natural content size
    (the GtkFixed bounding box), which can be much larger than intended.
    set_default_size must be called before the first show/present. }
  if wtWindow in FWidgetType then
  begin
    PGtkWindow(Result)^.set_default_size(Params.Width, Params.Height);
  end;

  { GTK4: Do NOT call UpdateWindowState here. UpdateWindowState calls
    ShowState(SW_SHOWNORMAL) which calls present() — this makes the
    GtkWindow visible immediately during CreateWidget, even for forms
    that should remain hidden (e.g. dialogs created but not yet shown).
    Window state is applied in ShowHide when the form becomes visible. }
end;

function TGtk4Window.EatArrowKeys(const AKey: Word): Boolean;
begin
  Result := False;
end;

function TGtk4Window.getText: String;
begin
  // query widget
  Result:=Title;
  // return cached
  if Result='' then
    Result := inherited GetText;
end;

procedure TGtk4Window.setText(const AValue: String);
begin
  // set cached text
  inherited SetText(AValue);
  // set widget text
  Title := AValue;
end;

function TGtk4Window.GetMenuBarHeight: Integer;
var
  MenuH: gint;
begin
  Result := 0;
  if (FMenuBar <> nil) and FMenuBar^.get_visible then
  begin
    { Use allocated height when available (accurate after realization).
      Include CSS margins — they consume space in the parent GtkBox
      but are NOT included in allocated_height. }
    MenuH := FMenuBar^.get_allocated_height;
    if MenuH > 0 then
      Result := MenuH
        + gtk_widget_get_margin_top(FMenuBar)
        + gtk_widget_get_margin_bottom(FMenuBar)
    else
    begin
      { Before realization, measure natural height }
      MenuH := 0;
      gtk4_widget_measure(FMenuBar, GTK_ORIENTATION_VERTICAL, -1,
        nil, @MenuH, nil, nil);
      Result := MenuH;
    end;
  end;
end;

procedure TGtk4Window.SyncNonClientOverhead;
var
  ANew: Integer;
  W, H, MinW, MinH: gint;
begin
  { The menu bar got its items, or lost them, after the size of the window
    was set: SetBounds added the height the bar had then (none while it was
    empty). Without this the window kept its size and the client area gave
    the height of the bar away - a form designed 440 high had 416 left
    (qt5 and gtk2 make the window higher). }
  if not IsWidgetOk or not Gtk4IsGtkWindow(fWidget) then
    Exit;
  ANew := GetNonClientOverhead;
  if ANew <> ConstraintOverhead then
  begin
    { the height limits of the LCL are client heights: they were given to
      GTK with the height of the bar of that moment (ConstraintsChange) }
    if FMaxHeight > 0 then
      Inc(FMaxHeight, ANew - ConstraintOverhead);
    MinW := 0;
    MinH := 0;
    FWidget^.get_size_request(@MinW, @MinH);
    if (MinH > 0) and (MinH + ANew - ConstraintOverhead > 0) then
      FWidget^.set_size_request(MinW, MinH + ANew - ConstraintOverhead);
    ConstraintOverhead := ANew;
  end;
  if ANew = AppliedOverhead then
    Exit;
  { Not while the window is maximized or fullscreen: a new default size
    then keeps the window from coming back (measured under mutter: it
    stayed at the size of the screen). See Gtk4WindowStateNotifyCB. }
  if PGtkWindow(Widget)^.is_maximized or gtk4_window_is_fullscreen(PGtkWindow(Widget)) then
    Exit;
  W := 0;
  H := 0;
  PGtkWindow(Widget)^.get_default_size(@W, @H);
  if (W <= 0) or (H <= 0) then
    Exit; { no size yet: SetBounds will add the height itself }
  H := H + ANew - AppliedOverhead;
  AppliedOverhead := ANew;
  if (FMaxHeight > 0) and (H > FMaxHeight) then
    H := FMaxHeight;
  MinW := 0;
  MinH := 0;
  FWidget^.get_size_request(@MinW, @MinH);
  if (MinH > 0) and (H < MinH) then
    H := MinH;
  if H < 1 then
    H := 1;
  PGtkWindow(Widget)^.set_default_size(W, H);
end;

function TGtk4Window.GetNonClientOverhead: Integer;
var
  Viewport: PGtkWidget;
  BoxNatH, ViewportNatH: gint;
begin
  { Compute total vertical space consumed by non-client elements
    between the window content area and the actual client viewport.
    This includes: menu bar + CSS margins + GtkBox CSS padding +
    GtkOverlay CSS + GtkScrolledWindow CSS borders/frame.

    The client area = the GtkViewport inside FScrollWin, which is
    FCentralWidget's parent.  This is where the LCL places child controls.

    Use widget measurements (natural heights) which are stable regardless
    of current allocation state. Do NOT use get_allocated_height — during
    constraint changes the window and viewport allocations are out of sync,
    giving wildly wrong overhead (e.g. 52 instead of 26). This caused
    getClientRect to under-report the client area, shrinking CoolBar. }
  Viewport := nil;
  if (FCentralWidget <> nil) then
    Viewport := FCentralWidget^.get_parent;

  if (FBox <> nil) and (Viewport <> nil) then
  begin
    { Measure overhead from natural heights.
      For a vertical GtkBox containing MenuBar + Overlay:
        Box.natural = Menu.natural + Overlay.natural + padding
      The viewport is nested: Overlay → ScrolledWindow → Viewport.
      Overhead = Box.natural - Viewport.natural captures ALL
      intermediate CSS (GtkBox padding, ScrolledWindow frame, etc.) }
    BoxNatH := 0;
    ViewportNatH := 0;
    gtk4_widget_measure(PGtkWidget(FBox), GTK_ORIENTATION_VERTICAL, -1,
      nil, @BoxNatH, nil, nil);
    { With a scroll bar shown the two no longer compare: the scrolled window
      adds the height of its horizontal bar (gtkscrolledwindow.c:1869) and
      the viewport asks for the whole content. What is around the scrolled
      window is the overhead then, the bars are counted by the client
      rectangle (Gtk4WindowSubtractScrollBars). }
    if (FScrollWin <> nil) and Gtk4IsScrolledWindow(FScrollWin)
    and ((HScrollBarPolicy = GTK_POLICY_ALWAYS) or (VScrollBarPolicy = GTK_POLICY_ALWAYS)) then
      Viewport := PGtkWidget(FScrollWin);
    gtk4_widget_measure(Viewport, GTK_ORIENTATION_VERTICAL, -1,
      nil, @ViewportNatH, nil, nil);
    if BoxNatH > ViewportNatH then
      Result := BoxNatH - ViewportNatH
    else
      Result := GetMenuBarHeight;
  end
  else
    Result := GetMenuBarHeight;
end;

function TGtk4Window.getClientRect: TRect;
var
  W, H, MinW, MinH: gint;
begin
  { GTK4: Use get_default_size for the window dimensions.  During
    interactive resize, notify::default-width/height fires BEFORE GTK
    has re-allocated children — get_allocated_width/height would return
    stale values at that point.  get_default_size is updated immediately
    and reflects the current window content size. }
  if not IsWidgetOK then
  begin
    Result := LCLObject.BoundsRect;
    Types.OffsetRect(Result, -Result.Left, -Result.Top);
    Exit;
  end;

  { a form inside another control is no GtkWindow: its allocation counts }
  if not StateSize(W, H) and Gtk4IsGtkWindow(FWidget) then
    PGtkWindow(FWidget)^.get_default_size(@W, @H);

  { Before set_default_size is called, values are -1. Fall back to allocation. }
  if (W <= 0) or (H <= 0) then
  begin
    W := FWidget^.get_allocated_width;
    H := FWidget^.get_allocated_height;
  end;

  { Before realization, fall back to LCLObject bounds }
  if (W <= 0) and (H <= 0) then
  begin
    Result := LCLObject.BoundsRect;
    Types.OffsetRect(Result, -Result.Left, -Result.Top);
    Exit;
  end;

  { GTK4: get_default_size can return a value below the GTK minimum
    (from set_size_request). The actual window will never be smaller
    than the minimum, so clamp up to avoid under-reporting. }
  FWidget^.get_size_request(@MinW, @MinH);
  if (MinW > 0) and (W > 0) and (W < MinW) then W := MinW;
  if (MinH > 0) and (H > 0) and (H < MinH) then H := MinH;

  { Subtract non-client overhead (menu bar + CSS margins/padding) }
  Dec(H, GetNonClientOverhead);
  if H < 0 then H := 0;
  Gtk4WindowSubtractScrollBars(FScrollWin, W, H);

  Result := Rect(0, 0, W, H);
end;

function TGtk4Window.GetClientAreaOffset: TPoint;
begin
  { Form client area starts below the menu bar (getClientBounds subtracts
    the same overhead from the height). }
  Result := Point(0, GetNonClientOverhead);
end;

function TGtk4Window.getClientBounds: TRect;
var
  W, H, MinW, MinH: gint;
begin
  { Must be consistent with getClientRect — use get_default_size for
    immediate values during interactive resize. }
  if not IsWidgetOK then
  begin
    Result := Rect(0, 0, 0, 0);
    Exit;
  end;

  { a form inside another control is no GtkWindow: its allocation counts }
  if not StateSize(W, H) and Gtk4IsGtkWindow(FWidget) then
    PGtkWindow(FWidget)^.get_default_size(@W, @H);
  if (W <= 0) or (H <= 0) then
  begin
    W := FWidget^.get_allocated_width;
    H := FWidget^.get_allocated_height;
  end;

  if (W <= 0) and (H <= 0) then
  begin
    Result := Rect(0, 0, 0, 0);
    Exit;
  end;

  { Clamp up to GTK minimum — same as getClientRect }
  FWidget^.get_size_request(@MinW, @MinH);
  if (MinW > 0) and (W > 0) and (W < MinW) then W := MinW;
  if (MinH > 0) and (H > 0) and (H < MinH) then H := MinH;

  Dec(H, GetNonClientOverhead);
  if H < 0 then H := 0;
  Gtk4WindowSubtractScrollBars(FScrollWin, W, H);

  Result := Rect(0, 0, W, H);
end;

procedure TGtk4Window.SetBounds(ALeft,ATop,AWidth,AHeight:integer);
var
  MinW, MinH: gint;
  CurW, CurH: gint;
  Overhead: Integer;
  OldApplied: Integer;
  Msg: TLMSize;
  {$IFDEF UNIX}
  Surface: Pointer;
  {$ENDIF}
begin
  CurW := 0;
  CurH := 0;
  BeginUpdate;
  try
    { GTK4: application code must not call gtk_widget_size_allocate() on
      toplevel windows. Only apply size through gtk_window_set_default_size().
      Positioning is compositor-managed in GTK4/Wayland. }
    if AWidth < 1 then AWidth := 1;
    if AHeight < 1 then AHeight := 1;
    if Gtk4IsGtkWindow(fWidget) then
    begin
      { GTK4: The LCL Height = client area (excluding menu bar), but
        GtkWindow default_size = full content (including menu bar).
        Add non-client overhead so that LCL Height maps correctly to
        the GtkWindow size. This compensates for LCL constraint
        clamping (Constraints.MaxHeight) which operates on LCL Height
        without knowing about the menu bar overhead. }
      OldApplied := AppliedOverhead;
      AppliedOverhead := GetNonClientOverhead;
      Inc(AHeight, AppliedOverhead);
      { GTK4: Clamp to max constraints. FMaxHeight is already in
        GtkWindow coordinates (includes menu bar height). }
      if (FMaxWidth > 0) and (AWidth > FMaxWidth) then
        AWidth := FMaxWidth;
      if (FMaxHeight > 0) and (AHeight > FMaxHeight) then
        AHeight := FMaxHeight;
      { GTK4: Clamp UP to the GTK minimum (from set_size_request).
        GTK won't display the window smaller than its minimum, but
        get_default_size would return the unclamped value, causing
        getClientRect to report a size smaller than actual. }
      FWidget^.get_size_request(@MinW, @MinH);
      if (MinW > 0) and (AWidth < MinW) then AWidth := MinW;
      if (MinH > 0) and (AHeight < MinH) then AHeight := MinH;
      { A width smaller than the one the window has is applied like any
        other: a realized window used to keep its width here (a guard for
        the height of the IDE main bar from early sessions), which left a
        shown form unable to get narrower by code and ClientWidth := n
        computing with a client width the window did not have (measured).
        The IDE main bar keeps its size and comes back with it without
        the guard (measured under a window manager, wide and wrapped). }
      { not while maximized, fullscreen or tiled: the default size is the
        size the window goes back to, and the size it has now is not ours
        to set (StateSize) }
      if not StateSize(MinW, MinH) then
        PGtkWindow(Widget)^.set_default_size(AWidth, AHeight)
      else
        AppliedOverhead := OldApplied;  { nothing was applied: the size the
          window goes back to still has the overhead it was set with }

      {$IFDEF UNIX}
      { GTK4: gtk_window_move() was removed. Use X11 XMoveWindow to position
        undecorated popup windows (SynCompletion, hints) at absolute screen
        coordinates.  Decorated windows are positioned by the WM — do NOT
        call XMoveWindow on them (it fights with the WM, causing drift).
        On Wayland, absolute positioning is not available — the compositor
        positions popups relative to their parent (set_transient_for). }
      if Widget^.get_realized and ((ALeft <> 0) or (ATop <> 0))
         and not PGtkWindow(Widget)^.get_decorated then
      begin
        if not X11HintsInit then
          InitX11SizeHints;
        if Assigned(X11pMoveWindow) and Assigned(X11pGetXDisplay)
           and Assigned(X11pGetXid) then
        begin
          Surface := gtk4_native_get_surface(Widget);
          if Surface <> nil then
            {%H-}X11pMoveWindow(
              X11pGetXDisplay(gdk_display_get_default),
              X11pGetXid(Surface),
              ALeft * Gtk4X11SurfaceScale(Surface),
              ATop * Gtk4X11SurfaceScale(Surface));
        end;
      end;
      PlaceFrame(ALeft, ATop, False);
      {$ENDIF}
    end;
  finally
    EndUpdate;
  end;

  { GTK4: Deliver LM_SIZE that was suppressed by the InUpdate guard in
    Gtk4WindowNotifyDefaultSizeCB.  The notify::default-height signal fires
    synchronously during set_default_size (inside BeginUpdate/EndUpdate), so
    LM_SIZE delivery is skipped.  Without this, the LCL never learns about
    the new window height and doesn't re-layout children (CoolBar, toolbar
    icons).  Horizontal resize accidentally fixes this because GTK fires
    notify::default-width from outside any InUpdate context.
    The (CurW <> Width) / (CurH <> Height) guard prevents infinite oscillation:
    after the first delivery, LCLObject dimensions match and no further
    delivery occurs. }
  if Gtk4IsGtkWindow(fWidget) and Assigned(LCLObject) and
     CanSendLCLMessage and not InUpdate and StateSize(CurW, CurH) then
    ScheduleSizeCheck
  else
  if Gtk4IsGtkWindow(fWidget) and Assigned(LCLObject) and
     CanSendLCLMessage and not InUpdate then
  begin
    PGtkWindow(FWidget)^.get_default_size(@CurW, @CurH);
    FWidget^.get_size_request(@MinW, @MinH);
    if (MinW > 0) and (CurW < MinW) then CurW := MinW;
    if (MinH > 0) and (CurH < MinH) then CurH := MinH;
    if (CurW > 0) and (CurH > 0) then
    begin
      Overhead := GetNonClientOverhead;
      Dec(CurH, Overhead);
      if CurH < 1 then CurH := 1;
      if ((CurW <> LCLObject.Width) or (CurH <> LCLObject.Height) or
         LCLObject.ClientRectNeedsInterfaceUpdate) then
      begin
        LCLObject.InvalidateClientRectCache(False);
        FillChar(Msg{%H-}, SizeOf(Msg), #0);
        Msg.Msg := LM_SIZE;
        Msg.SizeType := SIZE_RESTORED or Size_SourceIsInterface;
        Msg.Width := Word(CurW);
        Msg.Height := Word(CurH);
        DeliverMessage(Msg);
      end;
    end;
  end;
end;


function TGtk4Window.getHorizontalScrollbar: PGtkScrollbar;
begin
  Result := nil;
  if not IsWidgetOk then
    exit;
  if (FScrollWin = nil) or (not Gtk4IsScrolledWindow(FScrollWin)) then
    exit;
  Result := PGtkScrollBar(FScrollWin^.get_hscrollbar);
  if (Result <> nil) and (not Gtk4IsWidget(PGObject(Result))) then
    Result := nil;
end;

function TGtk4Window.getVerticalScrollbar: PGtkScrollbar;
begin
  Result := nil;
  if not IsWidgetOk then
    exit;
  if (FScrollWin = nil) or (not Gtk4IsScrolledWindow(FScrollWin)) then
    exit;
  Result := PGtkScrollBar(FScrollWin^.get_vscrollbar);
  if (Result <> nil) and (not Gtk4IsWidget(PGObject(Result))) then
    Result := nil;
end;

function TGtk4Window.GetScrolledWindow: PGtkScrolledWindow;
begin
  if IsWidgetOK then
    Result := FScrollWin
  else
    Result := nil;
end;

procedure TGtk4Window.DoBeforeLCLPaint;
var
  DC: TGtk4DeviceContext;
  NColor: TColor;
begin
  inherited DoBeforeLCLPaint;
  if not Visible then
    exit;
  DC := TGtk4DeviceContext(Context);
  NColor := LCLObject.Color;
  if (NColor <> clNone) and (NColor <> clDefault) then
  begin
    DC.CurrentBrush.Color := ColorToRGB(NColor);
    DC.fillRect(0, 0, LCLObject.Width, LCLObject.Height);
  end;
end;

procedure TGtk4Window.DetachEvents;
var
  Adj: PGtkAdjustment;
  FrameClock: PGdkFrameClock;
  Surface: PGdkWindow;
begin
  { Disconnect signals on non-FWidget GObjects before DestroyWidget runs.
    During shutdown GTK may have already finalized these objects, so we
    must validate each GObject with Gtk4IsObject before touching it.
    Pattern follows GTK2 (GTK_IS_OBJECT check) and TGtk4MenuShell.Destroy. }
  if (FScrollWin <> nil) and Gtk4IsObject(PGObject(FScrollWin)) then
  begin
    Adj := gtk_scrolled_window_get_vadjustment(FScrollWin);
    if (Adj <> nil) and Gtk4IsObject(PGObject(Adj)) then
      g_signal_handlers_disconnect_matched(PGObject(Adj),
        [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
    Adj := gtk_scrolled_window_get_hadjustment(FScrollWin);
    if (Adj <> nil) and Gtk4IsObject(PGObject(Adj)) then
      g_signal_handlers_disconnect_matched(PGObject(Adj),
        [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
  end;
  if FAfterPaintId <> 0 then
  begin
    if (FWidget <> nil) and Gtk4IsWidget(FWidget) then
    begin
      FrameClock := FWidget^.get_frame_clock;
      if (FrameClock <> nil) and Gtk4IsObject(PGObject(FrameClock)) then
        g_signal_handler_disconnect(PGObject(FrameClock), FAfterPaintId);
    end;
    FAfterPaintId := 0;
  end;
  if FMoveIdle <> 0 then
  begin
    g_source_remove(FMoveIdle);
    FMoveIdle := 0;
  end;
  if FSizeIdle <> 0 then
  begin
    g_source_remove(FSizeIdle);
    FSizeIdle := 0;
  end;
  FXWindow := 0;
  {$IFDEF UNIX}
  if X11TrackedWindows <> nil then
    X11TrackedWindows.Remove(Self);
  {$ENDIF}
  if (FWidget <> nil) and Gtk4IsGtkWindow(FWidget) and FWidget^.get_realized then
  begin
    Surface := gtk4_native_get_surface(FWidget);
    if (Surface <> nil) and Gtk4IsObject(PGObject(Surface))
    and (g_object_get_data(PGObject(Surface), 'lcl-state-notify') = Pointer(Self)) then
    begin
      g_signal_handlers_disconnect_matched(PGObject(Surface),
        [G_SIGNAL_MATCH_DATA], 0, 0, nil, nil, Self);
      g_object_set_data(PGObject(Surface), 'lcl-state-notify', nil);
    end;
  end;
  inherited DetachEvents;
end;

destructor TGtk4Window.Destroy;
begin
  if Gtk4FocusInHiddenWin = Self then
    Gtk4FocusInHiddenWin := nil;
  if FMoveIdle <> 0 then
  begin
    g_source_remove(FMoveIdle);
    FMoveIdle := 0;
  end;
  if FSizeIdle <> 0 then
  begin
    g_source_remove(FSizeIdle);
    FSizeIdle := 0;
  end;
  {$IFDEF UNIX}
  if X11TrackedWindows <> nil then
    X11TrackedWindows.Remove(Self);
  {$ENDIF}
  if Gtk4IsGdkPixbuf(FIcon) then
  begin
    FIcon^.unref;
    FIcon := nil;
  end;
  { Unref ref-counted GObjects — validate with Gtk4IsObject first because
    during shutdown GTK may have already finalized them (GTK2: GTK_IS_OBJECT
    pattern, already used in TGtk4MenuShell.Destroy). }
  if (FMenuModel <> nil) and Gtk4IsObject(PGObject(FMenuModel)) then
    g_object_unref(PGObject(FMenuModel));
  FMenuModel := nil;
  if (FMenuActionGroup <> nil) and Gtk4IsObject(PGObject(FMenuActionGroup)) then
    g_object_unref(PGObject(FMenuActionGroup));
  FMenuActionGroup := nil;
  inherited Destroy;
  { After inherited: FWidget destroyed, child widgets gone.
    Nil stale pointers to prevent accidental use. }
  FBox := nil;
  FScrollWin := nil;
  FOverlay := nil;
  FMenuBar := nil;
end;

procedure TGtk4Window.Activate;
begin
  if Gtk4IsGtkWindow(fWidget) then
  begin
    if not Gtk4WindowCanPresent(Self) then
      Exit;
    { GTK4: GdkWindow^.raise_ removed. present() handles raising+focusing. }
    PGtkWindow(FWidget)^.present;
  end;
end;

function TGtk4Window.Gtk4CloseQuery: Boolean;
var
  Msg : TLMessage;
begin
  {$IFDEF GTK4DEBUGCORE}
    DebugLn('TGtk4Window.Gtk4CloseQuery');
  {$ENDIF}
  FillChar(Msg{%H-}, SizeOf(Msg), 0);

  Msg.Msg := LM_CLOSEQUERY;

  { No LCL recipient (DeliverMessage would return 0 without delivering):
    let the GTK default handler destroy the window. }
  if (LCLObject = nil) or not LCLObject.HandleAllocated then
    Exit(False);

  { TCustomForm.WMCloseQuery runs Close itself (hide/free/minimize per the
    OnClose action) and always returns 0. Returning TRUE from close-request
    stops the GTK default handler, which would otherwise gtk_window_destroy
    the window even when the LCL form chose caHide/caNone. Same contract as
    gtk2 gtkdeleteCB (delete-event) and qt5 QEventClose (QEvent_ignore). }
  Result := DeliverMessage(Msg) = 0;
end;

function TGtk4Window.GetWindow: PGdkWindow;
begin
  { GTK4: FWidget^.window (GdkWindow) removed. Return nil. }
  Result := nil;
end;

procedure TGtk4Window.EnsureMenuBar;
begin
  if FMenuBar <> nil then exit;
  if FBox = nil then exit;

  { Create menu bar on demand when a menu is assigned after form creation }
  FMenuModel := PGMenu(g_menu_new);
  FMenuActionGroup := g_simple_action_group_new;
  FMenuBar := gtk4_popover_menu_bar_new_from_model(PGMenuModel(FMenuModel));
  gtk_widget_insert_action_group(FMenuBar, PgChar('menu'), PGActionGroup(FMenuActionGroup));
  { Prepend to the box so it appears at the top }
  gtk4_box_prepend(FBox, FMenuBar);
end;

function TGtk4Window.GetMenuBar: PGtkWidget;
begin
  Result := FMenuBar;
end;

function TGtk4Window.GetMenuModel: PGMenu;
begin
  EnsureMenuBar;
  Result := FMenuModel;
end;

function TGtk4Window.GetMenuActionGroup: PGSimpleActionGroup;
begin
  EnsureMenuBar;
  Result := FMenuActionGroup;
end;

function TGtk4Window.GetBox: PGtkBox;
begin
  Result := FBox;
end;

procedure TGtk4Window.SetMaxSize(AMaxWidth, AMaxHeight: Integer);
var
  FrameClock: PGdkFrameClock;
begin
  { GTK4 CSS does not support max-width/max-height (GTK3-only properties) —
    enforcement is done solely via the notify::default-size snap-back in
    Gtk4WindowNotifyDefaultSizeCB.  X11 WM_NORMAL_HINTS PMaxSize is NOT
    used: GTK4 rewrites the hints on every layout pass, so keeping our max
    in them causes a WM-visible hint war (see Gtk4WindowAfterPaintCB). }
  FMaxWidth := AMaxWidth;
  FMaxHeight := AMaxHeight;
  ConnectComputeSize;

  { GTK4/X11: Connect to the frame clock's after-paint signal for move
    polling of max-constrained windows (LM_MOVE).  Max size itself is
    enforced by the notify::default-size snap-back — WM_NORMAL_HINTS must
    not be rewritten here (see Gtk4WindowAfterPaintCB comment). }
  if IsWidgetOk and (FAfterPaintId = 0)
     and ((AMaxWidth > 0) or (AMaxHeight > 0)) then
  begin
    FrameClock := Widget^.get_frame_clock;
    if FrameClock <> nil then
      FAfterPaintId := g_signal_connect_data(FrameClock, 'after-paint',
        TGCallback(@Gtk4WindowAfterPaintCB), Widget, nil, G_CONNECT_DEFAULT);
  end;
end;

procedure TGtk4Window.ConnectAfterPaint;
var
  FrameClock: PGdkFrameClock;
begin
  if FAfterPaintId <> 0 then Exit; { already connected }
  if (FMaxWidth <= 0) and (FMaxHeight <= 0) then Exit;
  if not IsWidgetOk then Exit;
  FrameClock := Widget^.get_frame_clock;
  if FrameClock <> nil then
    FAfterPaintId := g_signal_connect_data(FrameClock, 'after-paint',
      TGCallback(@Gtk4WindowAfterPaintCB), Widget, nil, G_CONNECT_DEFAULT);
end;

procedure TGtk4Window.ConnectComputeSize;
begin
  if FComputeSizeId <> 0 then Exit; { already connected }
  if not IsWidgetOk then Exit;
  { Connect to GtkWindow property notifications to detect user resize.
    GTK4 removed gtk_window_set_geometry_hints and has no set_max_size API,
    so we monitor default-height/width and snap back when exceeded.
    Both signals use the same handler — it checks both dimensions. }
  FComputeSizeId := g_signal_connect_data(Widget, 'notify::default-height',
    TGCallback(@Gtk4WindowNotifyDefaultSizeCB), Self, nil, G_CONNECT_DEFAULT);
  g_signal_connect_data(Widget, 'notify::default-width',
    TGCallback(@Gtk4WindowNotifyDefaultSizeCB), Self, nil, G_CONNECT_DEFAULT);
end;

{ NOTE: currently unused — kept for potential future use.  All PMaxSize call
  sites were removed because GTK4 rewrites WM_NORMAL_HINTS on every layout
  pass, turning any reassertion into a WM-visible hint war (frame flicker).
  Max size is enforced by the notify::default-size snap-back instead. }
procedure TGtk4Window.ApplyX11SizeHints;
{$IFDEF UNIX}
var
  Display: PGdkDisplay;
  Surface: PGdkWindow;
  XDisplay: Pointer;
  XWindow: PtrUInt;
  Hints: TX11SizeHints;
  Supplied: PtrInt;
begin
  if not IsWidgetOk then Exit;
  if (FMaxWidth <= 0) and (FMaxHeight <= 0) then Exit;

  if not X11HintsInit then
    InitX11SizeHints;
  if not X11HintsOK then Exit;

  Display := gdk_display_get_default;
  if Display = nil then Exit;

  XDisplay := X11pGetXDisplay(Display);
  if XDisplay = nil then Exit;

  Surface := gtk4_native_get_surface(Widget);
  if Surface = nil then Exit;

  XWindow := X11pGetXid(Surface);
  if XWindow = 0 then Exit;

  { Read existing hints — preserves GTK4-set min size, base size, etc. }
  FillChar(Hints, SizeOf(Hints), 0);
  Supplied := 0;
  if Assigned(X11pGetHints) then
    X11pGetHints(XDisplay, XWindow, @Hints, @Supplied);

  { Add max size constraint }
  Hints.flags := Hints.flags or X11_PMaxSize;
  if FMaxWidth > 0 then
    Hints.max_width := FMaxWidth
  else
    Hints.max_width := 32767; { effectively unlimited }
  if FMaxHeight > 0 then
    Hints.max_height := FMaxHeight
  else
    Hints.max_height := 32767;

  X11pSetHints(XDisplay, XWindow, @Hints);
end;
{$ELSE}
begin
  { X11 size hints not available on non-Unix }
end;
{$ENDIF}

{ GTK4/X11: Make this window an override-redirect popup (GTK2's
  GTK_WINDOW_POPUP / Qt5's QtBypassWindowManagerHint equivalent). The WM then
  fully ignores the window — it won't reposition it (XMoveWindow sticks) and
  won't give it focus (so the owning editor keeps focus and the completion
  popup isn't dismissed by an app-deactivate).
  MUST be called before the window is mapped: X evaluates override_redirect at
  map time. Realizes the widget (creates the unmapped GdkSurface), sets the
  attribute, then positions it at the LCL screen coordinates.
  On Wayland (X11 procs unresolved), only the realize happens — harmless. }
procedure TGtk4Window.PreparePopupShow;
{$IFDEF UNIX}
var
  Display: PGdkDisplay;
  Surface: PGdkWindow;
  XDisplay: Pointer;
  XWindow: PtrUInt;
  Attrs: TX11SetWindowAttributes;
begin
  if not IsWidgetOk then Exit;

  { Ensure the X window exists (unmapped) so we can set attributes before map. }
  gtk_widget_realize(Widget);

  if not X11HintsInit then
    InitX11SizeHints;
  if not Assigned(X11pChangeWindowAttributes) or not Assigned(X11pGetXDisplay)
     or not Assigned(X11pGetXid) then
    Exit;

  Display := gdk_display_get_default;
  if Display = nil then Exit;
  XDisplay := X11pGetXDisplay(Display);
  if XDisplay = nil then Exit;
  Surface := gtk4_native_get_surface(Widget);
  if Surface = nil then Exit;
  XWindow := X11pGetXid(Surface);
  if XWindow = 0 then Exit;

  FillChar(Attrs, SizeOf(Attrs), 0);
  Attrs.override_redirect := 1;
  X11pChangeWindowAttributes(XDisplay, XWindow, X11_CWOverrideRedirect, @Attrs);

  { Position at the LCL screen coordinates (SynCompletion sets Form.SetBounds
    with absolute screen coords; Left/Top are that screen position). }
  if Assigned(X11pMoveWindow) and Assigned(LCLObject) then
    X11pMoveWindow(XDisplay, XWindow,
      LCLObject.Left * Gtk4X11SurfaceScale(Surface),
      LCLObject.Top * Gtk4X11SurfaceScale(Surface));
end;
{$ELSE}
begin
  { Override-redirect popups are X11-only }
end;
{$ENDIF}

{ GTK4/X11: Raise an override-redirect popup above other windows after it is
  mapped. WM stacking doesn't apply to override-redirect surfaces, so raise
  explicitly to guarantee the popup is on top. Called after show(). }
{ GTK4/X11: Prepare a WM-managed hint window (normal THintWindow) for show.
  Unlike completion popups, hints stay WM-managed (no override-redirect), so
  the WM must be told to leave placement and focus alone:
  - GDK4 writes _NET_WM_WINDOW_TYPE_DIALOG when set_transient_for is called
    (gdksurface-x11.c) — Mutter then auto-places dialogs (centered on parent)
    and may focus them, which deactivates the app and hides the hint again.
    Overwrite the type with _NET_WM_WINDOW_TYPE_TOOLTIP: EWMH WMs exclude
    tooltips from auto-placement and focus.
  - Position via XMoveWindow at the LCL screen coordinates (THintWindow
    bounds are screen-absolute).
  MUST be called after set_transient_for (which would rewrite the type) and
  is idempotent — safe to call again right after map as a placement safety
  net. On Wayland only the realize happens — harmless. }
procedure TGtk4Window.PrepareTooltipShow;
{$IFDEF UNIX}
var
  Display: PGdkDisplay;
  Surface: PGdkWindow;
  XDisplay: Pointer;
  XWindow: PtrUInt;
  TooltipAtom, TypeAtom: PtrUInt;
begin
  if not IsWidgetOk then Exit;

  { Ensure the X window exists (unmapped) so properties can be set pre-map. }
  gtk_widget_realize(Widget);

  if not X11HintsInit then
    InitX11SizeHints;
  if not Assigned(X11pGetXDisplay) or not Assigned(X11pGetXid) then
    Exit;

  Display := gdk_display_get_default;
  if Display = nil then Exit;
  XDisplay := X11pGetXDisplay(Display);
  if XDisplay = nil then Exit;
  Surface := gtk4_native_get_surface(Widget);
  if Surface = nil then Exit;
  XWindow := X11pGetXid(Surface);
  if XWindow = 0 then Exit;

  if Assigned(X11pInternAtom) and Assigned(X11pChangeProperty) then
  begin
    TypeAtom := X11pInternAtom(XDisplay, '_NET_WM_WINDOW_TYPE', False);
    TooltipAtom := X11pInternAtom(XDisplay, '_NET_WM_WINDOW_TYPE_TOOLTIP', False);
    if (TypeAtom <> 0) and (TooltipAtom <> 0) then
      X11pChangeProperty(XDisplay, XWindow, TypeAtom, X11_XA_ATOM, 32,
        X11_PropModeReplace, @TooltipAtom, 1);
  end;

  { Position at the LCL screen coordinates (same as PreparePopupShow). }
  if Assigned(X11pMoveWindow) and Assigned(LCLObject) then
    X11pMoveWindow(XDisplay, XWindow,
      LCLObject.Left * Gtk4X11SurfaceScale(Surface),
      LCLObject.Top * Gtk4X11SurfaceScale(Surface));
end;
{$ELSE}
begin
  { X11-only; on other platforms transient_for placement applies. }
end;
{$ENDIF}

procedure TGtk4Window.RaiseX11Popup;
{$IFDEF UNIX}
var
  Display: PGdkDisplay;
  Surface: PGdkWindow;
  XDisplay: Pointer;
  XWindow: PtrUInt;
begin
  if not IsWidgetOk then Exit;
  if not Assigned(X11pRaiseWindow) or not Assigned(X11pGetXDisplay)
     or not Assigned(X11pGetXid) then
    Exit;
  Display := gdk_display_get_default;
  if Display = nil then Exit;
  XDisplay := X11pGetXDisplay(Display);
  if XDisplay = nil then Exit;
  Surface := gtk4_native_get_surface(Widget);
  if Surface = nil then Exit;
  XWindow := X11pGetXid(Surface);
  if XWindow = 0 then Exit;
  X11pRaiseWindow(XDisplay, XWindow);
end;
{$ELSE}
begin
  { Override-redirect popups are X11-only }
end;
{$ENDIF}

{ The drag image of a TDragImageList (qt5: a frameless window that bypasses the
  window manager, moved to the pointer; gtk2: a GTK_WINDOW_POPUP).

  GTK4 has neither a popup window type nor a call that moves a window, so this
  is the override-redirect window the completion popup uses (PreparePopupShow):
  the window manager does not place, focus or activate it. Its input region is
  empty - the pointer is always on top of the image, and a window that took
  the pointer there would hide the controls under it from the drag (measured
  with qt5 and gtk2: the control under the image never gets OnDragOver).

  X11 only. On any other backend nothing is created and the drag goes on
  without an image, as before. }
var
  Gtk4DragImageWin: PGtkWidget = nil;
  Gtk4DragImageHot: TPoint;

function gtk4_picture_new_for_pixbuf(pixbuf: PGdkPixbuf): PGtkWidget; cdecl;
  external LazGtk4_library name 'gtk_picture_new_for_pixbuf';
function gdk4_display_is_composited(display: PGdkDisplay): gboolean; cdecl;
  external LazGtk4_library name 'gdk_display_is_composited';
function gdk4_display_is_rgba(display: PGdkDisplay): gboolean; cdecl;
  external LazGtk4_library name 'gdk_display_is_rgba';
procedure gdk4_surface_set_input_region(surface: Pointer; region: Pcairo_region_t); cdecl;
  external LazGtk4_library name 'gdk_surface_set_input_region';

procedure Gtk4DragImageEnd;
var
  Win: PGtkWidget;
begin
  Win := Gtk4DragImageWin;
  Gtk4DragImageWin := nil;
  if Win = nil then Exit;
  { destroying twice is harmless (gtk_window_destroy looks the window up in the
    list of toplevels first); the reference of Gtk4DragImageBegin kept the
    object itself alive whatever happened to the window meanwhile }
  gtk4_window_destroy(PGtkWindow(Win));
  g_object_unref(PGObject(Win));
end;

function Gtk4DragImageBegin(const ABitmap: TBitmap; const AHotSpot: TPoint): Boolean;
{$IFDEF UNIX}
var
  Display: PGdkDisplay;
  Win, Pic: PGtkWidget;
  Pixbuf: PGdkPixbuf;
  XDisplay, Surface: Pointer;
  XWindow: PtrUInt;
  Attrs: TX11SetWindowAttributes;
  Rgn: Pcairo_region_t;
begin
  Result := Gtk4DragImageWin <> nil;
  if Result then Exit;
  Display := gdk_display_get_default;
  if Display = nil then Exit;
  if StrPas(g_type_name(PGTypeInstance(Display)^.g_class^.g_type)) <> 'GdkX11Display' then Exit;
  if not X11HintsInit then
    InitX11SizeHints;
  if not Assigned(X11pChangeWindowAttributes) or not Assigned(X11pMoveWindow) then Exit;
  { without input shapes the window would take the pointer (GDK then drops
    the request for the input region without a word): no image }
  if not gdk_display_supports_input_shapes(Display) then Exit;
  Pixbuf := Gtk4BitmapToPixbuf(ABitmap);
  if Pixbuf = nil then Exit;
  Win := gtk4_window_new;
  gtk_window_set_decorated(PGtkWindow(Win), False);
  PGtkWindow(Win)^.set_resizable(False);
  Win^.set_can_focus(False);
  { GtkWindow paints the theme's window colour behind its child (CSS class
    "background"): the transparent parts of the image would be a filled
    rectangle. Where windows can be translucent the class goes; elsewhere it
    stays - the pixels would be undefined without it. }
  if gdk4_display_is_composited(Display) and gdk4_display_is_rgba(Display) then
    gtk4_widget_remove_css_class(Win, 'background');
  Pic := gtk4_picture_new_for_pixbuf(Pixbuf);
  g_object_unref(Pixbuf);
  gtk4_window_set_child(PGtkWindow(Win), Pic);
  { the X window, not mapped yet: override_redirect is read when it is mapped }
  gtk_widget_realize(Win);
  if not Gtk4X11ToplevelInfo(Win, XDisplay, XWindow, Surface) then
  begin
    gtk4_window_destroy(PGtkWindow(Win));
    Exit;
  end;
  FillChar(Attrs, SizeOf(Attrs), 0);
  Attrs.override_redirect := 1;
  X11pChangeWindowAttributes(XDisplay, XWindow, X11_CWOverrideRedirect, @Attrs);
  Rgn := cairo_region_create;
  gdk4_surface_set_input_region(Surface, Rgn);
  cairo_region_destroy(Rgn);
  g_object_ref(PGObject(Win));
  Gtk4DragImageWin := Win;
  Gtk4DragImageHot := AHotSpot;
  Result := True;
end;
{$ELSE}
begin
  Result := False;
end;
{$ENDIF}

function Gtk4DragImageMove(X, Y: Integer): Boolean;
{$IFDEF UNIX}
var
  XDisplay, Surface: Pointer;
  XWindow: PtrUInt;
  Scale: Integer;
begin
  Result := Gtk4DragImageWin <> nil;
  if not Result then Exit;
  if not Gtk4X11ToplevelInfo(Gtk4DragImageWin, XDisplay, XWindow, Surface) then Exit;
  Scale := Gtk4X11SurfaceScale(Surface);
  X11pMoveWindow(XDisplay, XWindow, (X - Gtk4DragImageHot.X) * Scale,
    (Y - Gtk4DragImageHot.Y) * Scale);
  { the window manager does not stack an override-redirect window }
  if Gtk4DragImageWin^.get_visible and Assigned(X11pRaiseWindow) then
    X11pRaiseWindow(XDisplay, XWindow);
end;
{$ELSE}
begin
  Result := False;
end;
{$ENDIF}

function Gtk4DragImageSetVisible(AVisible: Boolean): Boolean;
begin
  Result := Gtk4DragImageWin <> nil;
  if Result and (Gtk4DragImageWin^.get_visible <> AVisible) then
    Gtk4DragImageWin^.set_visible(AVisible);
end;

procedure TGtk4Window.CheckSendLMMove;
{$IFDEF UNIX}
var
  DestX, DestY: LongInt;
  X, Y: SmallInt;
  Msg: TLMMove;
  MaxPlace: Boolean;
begin
  if not IsWidgetOk then Exit;
  if not Assigned(LCLObject) then Exit;
  if not CanSendLCLMessage then Exit;

  { A window that is not mapped has no frame: the window manager gave it
    back to the root window, and its coordinates there are not a position
    of the form (measured: one title bar height of drift per hide/show). }
  if not FWidget^.get_mapped then Exit;
  { While minimized or fullscreen the form keeps the place it had before.
    Maximized, it is where the window manager put the window (qt5, gtk2:
    0,32 under a panel); the place to return to is the form's
    RestoredLeft/Top, which the LCL leaves alone in that state. Only when
    the form knows it is maximized - until then the place would be taken
    for one of the normal state. }
  MaxPlace := False;
  if Gtk4IsGtkWindow(FWidget) and not IsNormalState then
  begin
    if IsIconic or gtk4_window_is_fullscreen(PGtkWindow(FWidget))
    or not PGtkWindow(FWidget)^.is_maximized
    or not (LCLObject is TCustomForm)
    or (TCustomForm(LCLObject).WindowState <> wsMaximized) then Exit;
    MaxPlace := True;
  end;

  { Shown maximized etc. and normal only now. If the program asked for the
    normal state, this is the first chance to put the window where the form
    is (the answer comes back here). If the user or the window manager made
    it normal, the window stays where they put it and that is reported. }
  if FPlacePending and not MaxPlace then
  begin
    FPlacePending := False;
    if FNormalAsked then
    begin
      { Left/Top may be the place of the maximized window by now: the
        form is told where it was put back (a different answer of the
        window manager is reported by the next check) }
      DestX := LCLObject.Left;
      DestY := LCLObject.Top;
      if LCLObject is TCustomForm then
      begin
        DestX := TCustomForm(LCLObject).RestoredLeft;
        DestY := TCustomForm(LCLObject).RestoredTop;
      end;
      PlaceFrame(DestX, DestY, True);
      if (DestX <> LCLObject.Left) or (DestY <> LCLObject.Top) then
      begin
        FillChar(Msg{%H-}, SizeOf(Msg), 0);
        Msg.Msg := LM_MOVE;
        Msg.MoveType := Move_SourceIsInterface;
        Msg.XPos := SmallInt(DestX);
        Msg.YPos := SmallInt(DestY);
        DeliverMessage(Msg);
      end;
      Exit;
    end;
  end;

  { the frame position, so that it matches what PlaceFrame sets (the helper
    answers only for an X11 display) }
  if not Gtk4X11GetFramePos(Widget, DestX, DestY) then Exit;

  X := SmallInt(DestX);
  Y := SmallInt(DestY);

  { Only send if position actually changed }
  if FMoveTracked and (X = FLastMoveX) and (Y = FLastMoveY) then Exit;

  FLastMoveX := X;
  FLastMoveY := Y;
  FMoveTracked := True;

  FillChar(Msg{%H-}, SizeOf(Msg), 0);
  Msg.Msg := LM_MOVE;
  Msg.MoveType := Move_SourceIsInterface;
  Msg.XPos := X;
  Msg.YPos := Y;
  { TWinControl.WMMove takes the size of the moved window from
    GetWindowSize, which for a form answers with the GTK default size -
    while maximized that is the size to go back to (measured: Left := 50 on
    a maximized form, the report of the place made the form 500x400 and the
    next size check 1600x931 again; qt5, gtk2: no change of size). This
    message is about the place alone. }
  FMovePlaceOnly := MaxPlace;
  try
    DeliverMessage(Msg);
  finally
    if MaxPlace and Gtk4IsLiveWidgetPointer(Self) then
      FMovePlaceOnly := False;
  end;
end;

{$ELSE}
begin
  { Window position tracking requires X11 }
end;
{$ENDIF}

{ True once, for the GetWindowSize that TWinControl.WMMove makes while the
  place of a maximized window is reported (CheckSendLMMove) }
function TGtk4Window.MovePlaceOnly: Boolean;
begin
  Result := FMovePlaceOnly;
  FMovePlaceOnly := False;
end;

function TGtk4Window.GetWindowState: TGdkWindowState;
var
  ASurface: PGdkWindow;
  AState: guint;
begin
  Result := [];
  if not IsWidgetOK then Exit;
  if not Gtk4IsGtkWindow(FWidget) then Exit;
  ASurface := gtk4_native_get_surface(FWidget);
  if ASurface = nil then Exit;
  AState := gdk4_toplevel_get_state(ASurface);
  if (AState and GDK_TOPLEVEL_STATE_MINIMIZED) <> 0 then
    Include(Result, GDK_WINDOW_STATE_ICONIFIED);
  if (AState and GDK_TOPLEVEL_STATE_MAXIMIZED) <> 0 then
    Include(Result, GDK_WINDOW_STATE_MAXIMIZED);
  if (AState and GDK_TOPLEVEL_STATE_FULLSCREEN) <> 0 then
    Include(Result, GDK_WINDOW_STATE_FULLSCREEN);
  if (AState and GDK_TOPLEVEL_STATE_FOCUSED) <> 0 then
    Include(Result, GDK_WINDOW_STATE_FOCUSED);
  if (AState and GDK_TOPLEVEL_STATE_ABOVE) <> 0 then
    Include(Result, GDK_WINDOW_STATE_ABOVE);
  if (AState and GDK_TOPLEVEL_STATE_BELOW) <> 0 then
    Include(Result, GDK_WINDOW_STATE_BELOW);
  if (AState and GDK_TOPLEVEL_STATE_STICKY) <> 0 then
    Include(Result, GDK_WINDOW_STATE_STICKY);
end;

{ TGtk4HintWindow }

function TGtk4HintWindow.CreateWidget(const Params: TCreateParams): PGtkWidget;
var
  AForm: THintWindow;
begin
  FText := '';
  FHasPaint := True;
  AForm := THintWindow(LCLObject);

  FWidgetType := [wtWidget, wtContainer, wtWindow, wtHintWindow];

  { GTK4: GTK_WINDOW_POPUP removed. Create undecorated window for tooltip. }
  Result := gtk4_window_new;
  gtk_window_set_decorated(PGtkWindow(Result), False);
  PGtkWindow(Result)^.set_resizable(False);

  FBox := PGtkBox(gtk_box_new(GTK_ORIENTATION_VERTICAL, 0));
  gtk4_window_set_child(PGtkWindow(Result), PGtkWidget(FBox));

  FCentralWidget := TGtkFixed.new;
  { Tag FCentralWidget so LCLGtkFixedSnapshot can find the TGtk4HintWindow
    owner and call GtkEventPaint for hint content painting. }
  g_object_set_data(PGObject(FCentralWidget), 'lclwidget', Self);
  FCentralWidget^.set_size_request(AForm.Width, AForm.Height+1);

  gtk4_box_append(FBox, FCentralWidget);

  PGtkWindow(Result)^.set_can_focus(false);
end;

procedure TGtk4HintWindow.InitializeWidget;
begin
  inherited;
  { GTK4: GdkWindow / set_transient_for via GdkWindow removed.
    Hint window transient relationship will be handled differently. }
end;

procedure TGtk4HintWindow.SetBounds(ALeft, ATop, AWidth, AHeight: integer);
begin
  inherited SetBounds(ALeft, ATop, AWidth, AHeight);
  { Track the current hint size in the central widget's size request —
    CreateWidget sets it only once, so without this the FIRST hint's size
    stays as the window minimum forever (the non-resizable window's natural
    size can never shrink for shorter hints).  The +1 mirrors the
    CreateWidget policy (AForm.Height+1). }
  if IsWidgetOk and Assigned(FCentralWidget) then
    FCentralWidget^.set_size_request(AWidth, AHeight + 1);
end;

{ TGtk4Dialog }

procedure TGtk4Dialog.SetCallbacks;
begin
  // common callbacks for all kind of dialogs
  g_signal_connect_data(fWidget,
    'destroy', TGCallback(@TGtk4Dialog.DestroyCB), Self, nil, G_CONNECT_DEFAULT);
  { GTK4: 'delete-event' removed, use 'close-request' }
  g_signal_connect_data(fWidget,
    'close-request', TGCallback(@TGtk4Dialog.CloseQueryCB), Self, nil, G_CONNECT_DEFAULT);

  g_signal_connect_data(fWidget,
    'response', TGCallback(@TGtk4Dialog.ResponseCB), Self, nil, G_CONNECT_DEFAULT);

  g_signal_connect_data(fWidget,
    'close', TGCallback(@TGtk4Dialog.CloseCB), Self, nil, G_CONNECT_DEFAULT);

  { GTK4: key-press-event/key-release-event removed. Dialogs handle Escape/Enter natively. }

  g_signal_connect_data(fWidget,
    'realize', TGCallback(@TGtk4Dialog.RealizeCB), Self, nil, G_CONNECT_DEFAULT);
end;

class function TGtk4Dialog.RealizeCB(dlg: TGtk4Dialog): GBoolean; cdecl;
begin
  Result := False;
  if (dlg=nil) then exit;
  if (wtDialog in dlg.WidgetType) then
  begin
    if Assigned(dlg.CommonDialog) then
      TCommonDialog(dlg.CommonDialog).DoShow;
  end;
  Result := True;
end;


class function TGtk4Dialog.DestroyCB(dlg:TGtk4Dialog): GBoolean; cdecl;
begin
  Result := True;
  if not Assigned(dlg) then exit;
  dlg.CommonDialog.UserChoice := mrCancel;
  dlg.QuitModalLoop;
  dlg.CommonDialog.Close;
end;

class function TGtk4Dialog.ResponseCB(response_id:gint; dlg: TGtk4Dialog): GBoolean; cdecl;
begin
  if Assigned(dlg) then
    Result:=dlg.response_handler(TGtkResponseType(response_id))
  else
    Result:= false;
end;

function TGtk4Dialog.response_handler(response_id:TGtkResponseType):boolean;
begin
 (* case response_id of
  GTK_RESPONSE_NONE:;
  GTK_RESPONSE_REJECT: ;
  GTK_RESPONSE_ACCEPT:;
  GTK_RESPONSE_DELETE_EVENT:;
  GTK_RESPONSE_OK:;
  GTK_RESPONSE_CANCEL:;
  GTK_RESPONSE_CLOSE:;
  GTK_RESPONSE_YES:;
  GTK_RESPONSE_NO:;
  GTK_RESPONSE_APPLY:;
  GTK_RESPONSE_HELP:;
  end;*)
  if response_id=GTK_RESPONSE_YES then
  begin
    Self.CommonDialog.UserChoice:=mrYes;
  end else
  if response_id=GTK_RESPONSE_NO then
  begin
    Self.CommonDialog.UserChoice:=mrNo;
  end else
  if response_id=GTK_RESPONSE_OK then
  begin
    Self.CommonDialog.UserChoice:=mrOk;
  end else
  if response_id=GTK_RESPONSE_CANCEL then
  begin
    Self.CommonDialog.UserChoice:=mrCancel;
  end else
  if response_id=GTK_RESPONSE_CLOSE then
  begin
    Self.CommonDialog.UserChoice:=mrClose;
  end;
  { GTK4: do NOT hide here. Like gtk2, the response handler only records
    UserChoice; the dialog is torn down by TCommonDialog.Close/DestroyHandle
    once DoExecute's wait loop observes UserChoice (and after DoCanClose has
    had a chance to veto it — hiding first would leave a vetoed dialog
    invisible). }
  QuitModalLoop;
  Result:=false;
end;

function TGtk4Dialog.close_handler(): boolean;
begin
  Result:=false;
end;

class function TGtk4Dialog.CloseCB(dlg: TGtk4Dialog): GBoolean;
  cdecl;
begin
  if Assigned(dlg) then
    Result:=dlg.close_handler()
  else
    Result:= true;
end;

class function TGtk4Dialog.CloseQueryCB(dlg:TGtk4Dialog): GBoolean;
  cdecl;
var
  theDialog : TCommonDialog;
  CanClose: boolean;
begin
  Result := False; // true = do nothing, false = destroy or hide window
  if (dlg=nil) then exit;
  if (dlg <> nil) and (wtDialog in TGtk4Widget(dlg).WidgetType) then
  begin
    theDialog := dlg.CommonDialog;
    if theDialog = nil then exit;
    if theDialog.OnCanClose<>nil then
    begin
      CanClose:=True;
      theDialog.DoCanClose(CanClose);
      Result := not CanClose;
    end;
  end;
end;



function TGtk4Dialog.CreateWidget(const Params: TCreateParams): PGtkWidget;
begin
  FWidgetType := [wtWidget, wtDialog];
  Result := TGtkDialog.new;
  {$IFDEF GTK4DEBUGCORE}
  DebugLn('WARNING: TGtk4Dialog.CreateWidget should be used in real dialog constructor .');
  {$ENDIF}
end;

procedure TGtk4Dialog.InitializeWidget;
begin
  LCLIntf.SetProp(HWND(Self),'lclwidget', Self);
  SetCallbacks;
end;

procedure TGtk4Dialog.CloseDialog;
begin
  QuitModalLoop;
  if fWidget<>nil then
    fWidget^.destroy_;
end;

procedure TGtk4Dialog.QuitModalLoop;
begin
  if (FModalLoop <> nil) and g_main_loop_is_running(FModalLoop) then
    g_main_loop_quit(FModalLoop);
end;


{ TGtk4FileDialog }

function TGtk4FileDialog.CreateWidget(const Params: TCreateParams): PGtkWidget;
begin
  {$IFDEF GTK4DEBUGCORE}
  DebugLn('ERROR: TGtk4FileDialog.CreateWidget error.');
  {$ENDIF}
  Result := TGtkFileChooserDialog.new;
end;

{ GTK4: GtkDialog button-to-response connection is broken in newer GTK4
  (GtkDialog/GtkFileChooserDialog deprecated since 4.10). Manually emit
  the 'response' signal when dialog buttons are clicked. }
type
  PGtk4DialogBtnInfo = ^TGtk4DialogBtnInfo;
  TGtk4DialogBtnInfo = record
    Dialog: PGtkDialog;
    ResponseId: TGtkResponseType;
  end;

procedure Gtk4DialogButtonClickedCB({%H-}button: PGtkWidget; data: gpointer); cdecl;
var
  Info: PGtk4DialogBtnInfo;
begin
  Info := PGtk4DialogBtnInfo(data);
  gtk_dialog_response(Info^.Dialog, Info^.ResponseId);
end;

procedure Gtk4DialogBtnInfoFreeCB(data: gpointer; {%H-}closure: PGClosure); cdecl;
begin
  Dispose(PGtk4DialogBtnInfo(data));
end;

constructor TGtk4FileDialog.Create(const ACommonDialog: TCommonDialog);

var
  FileDialog: TFileDialog absolute ACommonDialog;
  Action: TGtkFileChooserAction;
  AGFile: PGFile;
  Native: PGtkFileChooserNative;
  AFolder, ANameDir: string;
begin
  inherited Create;
  FOwnWidget := True;

  FKeysToEat := [VK_TAB, VK_RETURN, VK_ESCAPE];
  FWidgetType := [wtWidget, wtDialog];

  CommonDialog := ACommonDialog;
  Action := GTK_FILE_CHOOSER_ACTION_OPEN;

  if (FileDialog is TSaveDialog) or (FileDialog is TSavePictureDialog) then
    Action := GTK_FILE_CHOOSER_ACTION_SAVE
  else
  if FileDialog is TSelectDirectoryDialog then
    Action := GTK_FILE_CHOOSER_ACTION_SELECT_FOLDER;

  { Use GtkFileChooserNative (portal / native file dialog) instead of the
    deprecated GtkFileChooserDialog. The native dialog runs out-of-process, so
    it never hits the in-process GtkFileChooserWidget folder-load async that
    GTK 4.6.9 mis-reports as "cannot display folder contents". OK/Cancel are
    provided by the native UI; nil labels let GTK use its own translated
    "_Open"/"_Save"/"_Cancel" (fixed English strings were passed before).
    FWidget holds the native dialog (a GObject, not a GtkWidget). }
  Native := gtk_file_chooser_native_new(PgChar(FileDialog.Title), nil, Action,
    nil, nil);
  FWidget := PGtkWidget(Native);

  { All chooser properties must be set BEFORE gtk_native_dialog_show — native
    dialogs reject changes while visible. }
  AFolder := FileDialog.InitialDir;
  if Action = GTK_FILE_CHOOSER_ACTION_SAVE then
  begin
    { Save: a FileName that names a directory too opens there, before
      InitialDir (as on gtk2 and qt5). The folder is set once: the native
      dialog loads it in the background. }
    ANameDir := ExtractFilePath(FileDialog.FileName);
    if ANameDir <> '' then
    begin
      if (ANameDir[1] <> PathDelim) and (AFolder <> '') then
        ANameDir := IncludeTrailingPathDelimiter(AFolder) + ANameDir;
      ANameDir := ExpandFileName(ANameDir);
      if DirectoryExists(ANameDir) then
        AFolder := ANameDir;
    end;
  end;
  if AFolder <> '' then
  begin
    AGFile := g_file_new_for_path(Pgchar(AFolder));
    gtk4_file_chooser_set_current_folder(PGtkFileChooser(Native), AGFile, nil);
    g_object_unref(PGObject(AGFile));
  end;

  if Action in [GTK_FILE_CHOOSER_ACTION_SAVE, GTK_FILE_CHOOSER_ACTION_CREATE_FOLDER] then
    { set_current_name expects a bare file name, not a path. }
    gtk_file_chooser_set_current_name(PGtkFileChooser(Native),
      Pgchar(ExtractFileName(FileDialog.FileName)));

  InitializeWidget;
end;

procedure TGtk4FileDialog.SetCallbacks;
begin
  { No-op. A GtkNativeDialog has no realize/destroy/close-request signals, so
    the base TGtk4Dialog.SetCallbacks (which connects those) must not run
    against the non-widget native dialog. The 'response'/'notify' handlers
    (Gtk4FileChooserResponseCB / Gtk4FileChooserNotifyCB) live in the widgetset
    unit and are connected there, in TGtk4WSFileDialog.SetCallbacks. }
end;

procedure TGtk4FileDialog.DestroyWidget;
begin
  { FWidget is a GtkFileChooserNative (GObject), not a GtkWidget, so the base
    gtk_window_destroy must not run on it. Destroy the native dialog, drop our
    reference, and clear FWidget so the inherited path becomes a no-op. }
  if FWidget <> nil then
  begin
    gtk_native_dialog_destroy(PGtkNativeDialog(FWidget));
    g_object_unref(PGObject(FWidget));
    FWidget := nil;
  end;
  inherited DestroyWidget;
end;

{ TGtk4FontSelectionDialog }

function Gtk4FontDialogWantedFontTick(data: gpointer): gboolean; cdecl; forward;

{ The description of the row of a font chooser's list that is nearest to a
  description: the face of the named family nearest to it in weight, slant,
  width and variant. The rows are the faces of the families; a family can
  have faces the renderer makes (bold, slanted). The caller frees the result;
  nil when there is no family of that name. }
function Gtk4FontChooserRowDescription(AContext: PPangoContext;
  AFamilyName: PGChar; AWant: PPangoFontDescription): PPangoFontDescription;
var
  ADesc: PPangoFontDescription;
  AFamilies: PPPangoFontFamily;
  AFaces: PPPangoFontFace;
  AFamilyCount, AFaceCount, i, j: gint;
  ADistance, ABestDistance: Integer;
begin
  Result := nil;
  if (AFamilyName = nil) or (AWant = nil) then
    Exit;
  ABestDistance := High(Integer);
  AFamilies := nil;
  AFamilyCount := 0;
  pango_context_list_families(AContext, @AFamilies, @AFamilyCount);
  for i := 0 to AFamilyCount - 1 do
    if CompareText(pango_font_family_get_name(AFamilies[i]), AFamilyName) = 0 then
    begin
      AFaces := nil;
      AFaceCount := 0;
      pango_font_family_list_faces(AFamilies[i], @AFaces, @AFaceCount);
      for j := 0 to AFaceCount - 1 do
      begin
        ADesc := pango_font_face_describe(AFaces[j]);
        if ADesc = nil then
          Continue;
        { weights run from 100 to 1000 }
        ADistance := Abs(Ord(pango_font_description_get_weight(ADesc)) -
          Ord(pango_font_description_get_weight(AWant)));
        if (pango_font_description_get_style(ADesc) = PANGO_STYLE_NORMAL) <>
           (pango_font_description_get_style(AWant) = PANGO_STYLE_NORMAL) then
          Inc(ADistance, 4000);
        if pango_font_description_get_stretch(ADesc) <> pango_font_description_get_stretch(AWant) then
          Inc(ADistance, 1000);
        if pango_font_description_get_variant(ADesc) <> pango_font_description_get_variant(AWant) then
          Inc(ADistance, 1000);
        if ADistance < ABestDistance then
        begin
          if Result <> nil then
            pango_font_description_free(Result);
          Result := ADesc;
          ABestDistance := ADistance;
        end
        else
          pango_font_description_free(ADesc);
      end;
      if AFaces <> nil then
        g_free(AFaces);
      Break;
    end;
  if AFamilies <> nil then
    g_free(AFamilies);
end;

{ The selection model of a font chooser's font list: that of the list view
  whose selection sits on the filter model (the other list view, of the
  languages, sits on a sort model). The caller releases it. Nil when the
  chooser is not built that way. }
function Gtk4FontChooserListSelection(AWidget: PGtkWidget): PGObject;
var
  AChild: PGtkWidget;
  AModel, AInner: PGObject;
begin
  Result := nil;
  if AWidget = nil then
    Exit;
  if g_type_name_from_instance(PGTypeInstance(AWidget)) = 'GtkListView' then
  begin
    AModel := nil;
    g_object_get(PGObject(AWidget), 'model', [@AModel, nil]);
    if AModel = nil then
      Exit;
    if g_type_name_from_instance(PGTypeInstance(AModel)) = 'GtkSingleSelection' then
    begin
      AInner := nil;
      g_object_get(AModel, 'model', [@AInner, nil]);
      if AInner <> nil then
      begin
        if g_type_name_from_instance(PGTypeInstance(AInner)) = 'GtkFilterListModel' then
          Result := AModel;
        g_object_unref(AInner);
      end;
    end;
    if Result = nil then
      g_object_unref(AModel);
    Exit;
  end;
  AChild := gtk4_widget_get_first_child(AWidget);
  while (AChild <> nil) and (Result = nil) do
  begin
    Result := Gtk4FontChooserListSelection(AChild);
    AChild := gtk4_widget_get_next_sibling(AChild);
  end;
end;

procedure TGtk4FontSelectionDialog.InitializeWidget;
var
  Btn: PGtkWidget;
  BtnInfo: PGtk4DialogBtnInfo;
  InitFont: TFont;
  pfd, AExact, ALoaded: PPangoFontDescription;
  AFont: PPangoFont;
  AContext: PPangoContext;
  ASelection: PGObject;
begin
  fWidget:=TGtkFontChooserDialog.new(PChar(CommonDialog.Title),nil);

  { Set the initial font from the dialog's Font property }
  InitFont := TFontDialog(CommonDialog).Font;
  if (InitFont <> nil) and (InitFont.Name <> '') then
  begin
    pfd := pango_font_description_new;
    pango_font_description_set_family(pfd, PGChar(InitFont.Name));
    if InitFont.Size > 0 then
      pango_font_description_set_size(pfd, InitFont.Size * PANGO_SCALE);
    if fsBold in InitFont.Style then
      pango_font_description_set_weight(pfd, PANGO_WEIGHT_BOLD)
    else
      pango_font_description_set_weight(pfd, PANGO_WEIGHT_NORMAL);
    if fsItalic in InitFont.Style then
      pango_font_description_set_style(pfd, PANGO_STYLE_ITALIC)
    else
      pango_font_description_set_style(pfd, PANGO_STYLE_NORMAL);
    { GTK selects a row only when the description equals that of a face in
      every field, and the regular face of a family is not always weight 400
      (DejaVu Sans: "Book", 380). So hand over the description of a row: the
      nearest face of the family as it is named (a general name like Sans has
      rows of its own and stays), else of the family Pango gives for a name
      that does not exist - the font the text is drawn with (qt5 does the
      same). }
    AContext := gtk_widget_get_pango_context(fWidget);
    AExact := Gtk4FontChooserRowDescription(AContext, PGChar(InitFont.Name), pfd);
    if AExact = nil then
    begin
      AFont := pango_context_load_font(AContext, pfd);
      if AFont <> nil then
      begin
        ALoaded := pango_font_describe(AFont);
        if ALoaded <> nil then
        begin
          AExact := Gtk4FontChooserRowDescription(AContext,
            pango_font_description_get_family(ALoaded), ALoaded);
          pango_font_description_free(ALoaded);
        end;
        g_object_unref(AFont);
      end;
    end;
    if AExact <> nil then
    begin
      if InitFont.Size > 0 then
        pango_font_description_set_size(AExact, InitFont.Size * PANGO_SCALE);
      pango_font_description_free(pfd);
      pfd := AExact;
    end;
    { GTK 4.6 fills the list a few rows per frame once the dialog is shown and
      looks for the font again each time, but only while no row is selected
      (gtkfontchooserwidget.c, add_to_fontlist) - and the list selects its
      first row by itself as soon as it has one. Without that, the search
      goes on until the font has been loaded. }
    StopWantedFont;
    ASelection := Gtk4FontChooserListSelection(fWidget);
    if ASelection <> nil then
    begin
      g_object_set(ASelection, 'autoselect', [gboolean(False), nil]);
      g_object_unref(ASelection);
      { GTK's search can still miss the font: the rows also pass a filter a
        few at a time, and the last search may come before the row has passed
        it. While no row is selected, ask again (asking changes nothing then;
        it stops with the first selected row, the user's included). }
      FWantedFont := pango_font_description_copy(pfd);
      { asked again without the size: the user may have changed it meanwhile }
      pango_font_description_unset_fields(FWantedFont, [PANGO_FONT_MASK_SIZE]);
      FWantedFontTries := 0;
      FWantedFontTimer := g_timeout_add(200, @Gtk4FontDialogWantedFontTick, Self);
    end;
    PGtkFontChooser(fWidget)^.set_font_desc(pfd);
    pango_font_description_free(pfd);
  end;

  { PreviewText — GTK2 parity (gtk2wsdialogs sets it only when non-empty,
    keeping GTK's default sample string otherwise). GtkFontChooser still
    ships the preview entry in GTK 4.6 (deprecated in 4.10, present here).
    fdApplyButton has NO GtkFontChooserDialog counterpart — GTK4 removed
    the apply button; that option stays a documented backend limitation. }
  if TFontDialog(CommonDialog).PreviewText <> '' then
    gtk_font_chooser_set_preview_text(PGtkFontChooser(fWidget),
      PGChar(TFontDialog(CommonDialog).PreviewText));

  { GTK4: GtkDialog's internal button→response connection is broken in newer
    GTK4 versions (deprecated API). Manually bridge button clicks. }
  Btn := PGtkDialog(fWidget)^.get_widget_for_response(GTK_RESPONSE_CANCEL);
  if Btn <> nil then
  begin
    New(BtnInfo);
    BtnInfo^.Dialog := PGtkDialog(fWidget);
    BtnInfo^.ResponseId := GTK_RESPONSE_CANCEL;
    g_signal_connect_data(Btn, 'clicked',
      TGCallback(@Gtk4DialogButtonClickedCB), BtnInfo,
      TGClosureNotify(@Gtk4DialogBtnInfoFreeCB), G_CONNECT_DEFAULT);
  end;
  Btn := PGtkDialog(fWidget)^.get_widget_for_response(GTK_RESPONSE_OK);
  if Btn <> nil then
  begin
    New(BtnInfo);
    BtnInfo^.Dialog := PGtkDialog(fWidget);
    BtnInfo^.ResponseId := GTK_RESPONSE_OK;
    g_signal_connect_data(Btn, 'clicked',
      TGCallback(@Gtk4DialogButtonClickedCB), BtnInfo,
      TGClosureNotify(@Gtk4DialogBtnInfoFreeCB), G_CONNECT_DEFAULT);
  end;
  inherited InitializeWidget;
end;

function Gtk4FontDialogWantedFontTick(data: gpointer): gboolean; cdecl;
begin
  Result := TGtk4FontSelectionDialog(data).WantedFontTick;
end;

procedure TGtk4FontSelectionDialog.StopWantedFont;
begin
  if FWantedFontTimer <> 0 then
    g_source_remove(FWantedFontTimer);
  FWantedFontTimer := 0;
  if FWantedFont <> nil then
    pango_font_description_free(FWantedFont);
  FWantedFont := nil;
end;

function TGtk4FontSelectionDialog.WantedFontTick: Boolean;
begin
  Inc(FWantedFontTries);
  Result := (fWidget <> nil) and (FWantedFont <> nil) and (FWantedFontTries <= 50) and
    (gtk_font_chooser_get_font_face(PGtkFontChooser(fWidget)) = nil);
  if Result then
    PGtkFontChooser(fWidget)^.set_font_desc(FWantedFont)
  else
  begin
    { returning False removes the source }
    FWantedFontTimer := 0;
    StopWantedFont;
  end;
end;

procedure TGtk4FontSelectionDialog.DestroyWidget;
begin
  StopWantedFont;
  inherited DestroyWidget;
end;

function TGtk4FontSelectionDialog.response_handler(resp_id: TGtkResponseType): boolean;
var
  fnt: TFont;
  pch: PGtkFontChooser;
  pfd: PPangoFontDescription;
  sz: integer;
  sfamily: string;
  fnts: TFontStyles;
  AWeight: TPangoWeight;
  AStyle: TPangoStyle;
begin
  StopWantedFont;
  if resp_id = GTK_RESPONSE_OK then
  begin
    fnt := TFontDialog(CommonDialog).Font;
    pch := PGtkFontChooser(fWidget);
    pfd := pch^.get_font_desc;
    if pfd <> nil then
    begin
      sfamily := pfd^.get_family();
      sz := pch^.get_font_size() div PANGO_SCALE;
      fnt.Name := sfamily;
      fnt.Size := sz;

      { Use PangoFontDescription weight/style for reliable detection }
      fnts := [];
      AWeight := pfd^.get_weight();
      if AWeight >= PANGO_WEIGHT_BOLD then
        Include(fnts, fsBold);

      AStyle := pfd^.get_style();
      if AStyle in [PANGO_STYLE_ITALIC, PANGO_STYLE_OBLIQUE] then
        Include(fnts, fsItalic);

      { BACKEND LIMITATION: GtkFontChooser exposes no strikeout/underline
        controls, and the PangoFontDescription it returns has no such fields
        — underline/strikeout are Pango TEXT attributes (PangoAttribute), not
        font-description properties, so there is nothing to read back from
        the chooser. (Qt5 maps them because QFontDialog's QFont does carry
        underline/strikeOut.) Preserve the incoming TFont state so a caller
        that pre-set these styles keeps them across the dialog. }
      if fsStrikeOut in fnt.Style then
        Include(fnts, fsStrikeOut);
      if fsUnderline in fnt.Style then
        Include(fnts, fsUnderline);

      fnt.Style := fnts;
      pango_font_description_free(pfd);
    end;
  end;
  Result := inherited response_handler(resp_id);
end;

constructor TGtk4FontSelectionDialog.Create(const ACommonDialog: TCommonDialog);
begin
  inherited Create;
  FOwnWidget := True;

  FKeysToEat := [VK_TAB, VK_RETURN, VK_ESCAPE];
  FWidgetType := [wtWidget, wtDialog];

  CommonDialog := ACommonDialog;
  InitializeWidget;
end;

{ TGtk4newColorSelectionDialog }

procedure TGtk4newColorSelectionDialog.InitializeWidget;
var
  rgba:TGdkRGBA;
  Btn: PGtkWidget;
  BtnInfo: PGtk4DialogBtnInfo;
begin
  fWidget:= TGtkColorChooserDialog.new(PChar(Self.CommonDialog.Title),nil);
  self.color_to_rgba(TColorDialog(Self.CommonDialog).Color,rgba);
  PGtkColorChooser(fWidget)^.use_alpha:=false;
  PGtkColorChooser(fWidget)^.set_rgba(@rgba);
  { GTK4: GtkDialog's internal button→response connection is broken in newer
    GTK4 versions (deprecated API). Manually bridge button clicks. }
  Btn := PGtkDialog(fWidget)^.get_widget_for_response(GTK_RESPONSE_CANCEL);
  if Btn <> nil then
  begin
    New(BtnInfo);
    BtnInfo^.Dialog := PGtkDialog(fWidget);
    BtnInfo^.ResponseId := GTK_RESPONSE_CANCEL;
    g_signal_connect_data(Btn, 'clicked',
      TGCallback(@Gtk4DialogButtonClickedCB), BtnInfo,
      TGClosureNotify(@Gtk4DialogBtnInfoFreeCB), G_CONNECT_DEFAULT);
  end;
  Btn := PGtkDialog(fWidget)^.get_widget_for_response(GTK_RESPONSE_OK);
  if Btn <> nil then
  begin
    New(BtnInfo);
    BtnInfo^.Dialog := PGtkDialog(fWidget);
    BtnInfo^.ResponseId := GTK_RESPONSE_OK;
    g_signal_connect_data(Btn, 'clicked',
      TGCallback(@Gtk4DialogButtonClickedCB), BtnInfo,
      TGClosureNotify(@Gtk4DialogBtnInfoFreeCB), G_CONNECT_DEFAULT);
  end;
  inherited;
end;

function TGtk4newColorSelectionDialog.response_handler(resp_id: TGtkResponseType): boolean;
var
  clr:TColor;
  rgba:TGdkRGBA;
begin
  if resp_id=GTK_RESPONSE_OK then
  begin
    PGtkColorChooser(fWidget)^.get_rgba(@rgba);
    clr:=self.rgba_to_color(rgba);
    TColorDialog(Self.CommonDialog).Color:=clr;
  end;
  Result:=inherited response_handler(resp_id);
end;

constructor TGtk4newColorSelectionDialog.Create(const ACommonDialog: TCommonDialog
  );
begin
  inherited Create;
  FOwnWidget := True;

  LCLObject := nil;
  FKeysToEat := [VK_TAB, VK_RETURN, VK_ESCAPE];
  FWidgetType := [wtWidget, wtDialog];

  CommonDialog := ACommonDialog;
  TGtk4Widget(Self).InitializeWidget;
end;

class procedure TGtk4newColorSelectionDialog.color_to_rgba(clr: TColor; out
  rgba: TgdkRGBA);
begin
  clr:=ColorToRgb(clr);
  rgba.red:=Red(clr)/255;
  rgba.blue:=Blue(clr)/255;
  rgba.green:=Green(clr)/255;
  { The chooser runs without alpha (use_alpha = False); a TColor carries
    none. }
  rgba.alpha:=1;
end;

class function TGtk4newColorSelectionDialog.rgba_to_color(const rgba: TgdkRGBA
  ): TColor;
var
  q:array[0..3] of byte absolute Result;
begin
  q[0]:= round(255*rgba.red);
  q[1]:= round(255*rgba.green);
  q[2]:= round(255*rgba.blue);
  { The top byte of a TColor is not alpha: GTK reports alpha = 1, and $FF
    there turned the result into a system-colour value. }
  q[3]:= 0;
end;


{ TGtk4GLArea }

procedure TGtk4GLArea.Update(ARect: PRect);
begin
  if IsWidgetOK then
    PGtkGLArea(Widget)^.queue_render;
end;

function TGtk4GLArea.CreateWidget(const Params: TCreateParams): PGtkWidget;
begin
  FWidgetType := [wtWidget, wtGLArea];
  Result := TGtkGLArea.new;
end;

initialization
  Gtk4DeferredMouseEvents := TFPList.Create;

finalization
  FreeAndNil(Gtk4DeferredMouseEvents);
  FreeAndNil(Gtk4LiveWidgetObjects);

end.
