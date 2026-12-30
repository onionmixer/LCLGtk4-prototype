{
 *****************************************************************************
 *                               gtk4procs.pas                               *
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
unit Gtk4Procs;

{$mode objfpc}{$H+}
{$i gtk4defines.inc}

interface

uses
  {$IFDEF UNIX}
  Unix,
  {$ENDIF}
  Classes, SysUtils, Math, Controls, StdCtrls, Graphics,
  LazGtk4, LazGdk4, LazGLib2, LazGObject2, LazGio2, LazGdkPixbuf2, LazPango1, LazCairo1,
  LazGtk4_Compat, LCLType, InterfaceBase;

type
  GType = TGType;
  PPWaitHandleEventHandler = ^PWaitHandleEventHandler;
  PWaitHandleEventHandler = ^TWaitHandleEventHandler;
  TWaitHandleEventHandler = record
    Handle: TLCLHandle;
    GIOChannel: PGIOChannel;
    GSourceID: guint;
    UserData: PtrInt;
    OnEvent: TWaitHandleEvent;
    PrevHandler: PWaitHandleEventHandler;
    NextHandler: PWaitHandleEventHandler;
  end;

{$IFDEF UNIX}
  PPChildSignalEventHandler = ^PChildSignalEventHandler;
  PChildSignalEventHandler = ^TChildSignalEventHandler;
  TChildSignalEventHandler = record
    PID: TPid;
    UserData: PtrInt;
    OnEvent: TChildExitEvent;
    PrevHandler: PChildSignalEventHandler;
    NextHandler: PChildSignalEventHandler;
  end;
{$ENDIF}

  // styles -------------------------------------------------------------------

  TLazGtkStyle = (
    lgsGTK_Default, // without anything
    lgsDefault,     // with rc file
    lgsButton,
    lgsLabel,
    lgsWindow,
    lgsCheckbox,
    lgsRadiobutton,
    lgsMenu,
    lgsMenuBar,
    lgsMenuitem,
    lgsList,
    lgsVerticalScrollbar,
    lgsHorizontalScrollbar,
    lgsTooltip,
    lgsVerticalPaned,
    lgsHorizontalPaned,
    lgsNotebook,
    lgsStatusBar,
    lgsHScale,
    lgsVScale,
    lgsGroupBox,
    lgsTreeView,      // for gtk4
    lgsToolBar,       // toolbar
    lgsToolButton,    // button placed on toolbar
    lgsCalendar,      // button placed on toolbar
    lgsScrolledWindow,
    lgsMemo, // memo
    lgsFrame,
    // user defined
    lgsUserDefined
    );


  PStyleObject = ^TStyleObject;
  TStyleObject = record
    Style: PGTKStyle;
    Owner: PGtkWidget;  // The widget that we hold a reference to.
    Widget: PGTKWidget; // This is the style widget.
    FrameBordersValid: boolean;
    FrameBorders: TRect;
  end;

  TGtkScrollStyle = record
    Horizontal,
	  Vertical: TGtkPolicyType;
  end;

const
  SysColorMap: array [0..MAX_SYS_COLORS] of DWORD = (
    $C0C0C0,     {COLOR_SCROLLBAR}
    $808000,     {COLOR_BACKGROUND}
    $800000,     {COLOR_ACTIVECAPTION}
    $808080,     {COLOR_INACTIVECAPTION}
    $C0C0C0,     {COLOR_MENU}
    $FFFFFF,     {COLOR_WINDOW}
    $000000,     {COLOR_WINDOWFRAME}
    $000000,     {COLOR_MENUTEXT}
    $000000,     {COLOR_WINDOWTEXT}
    $FFFFFF,     {COLOR_CAPTIONTEXT}
    $C0C0C0,     {COLOR_ACTIVEBORDER}
    $C0C0C0,     {COLOR_INACTIVEBORDER}
    $808080,     {COLOR_APPWORKSPACE}
    $800000,     {COLOR_HIGHLIGHT}
    $FFFFFF,     {COLOR_HIGHLIGHTTEXT}
    $D0D0D0,     {COLOR_BTNFACE}
    $808080,     {COLOR_BTNSHADOW}
    $808080,     {COLOR_GRAYTEXT}
    $000000,     {COLOR_BTNTEXT}
    $C0C0C0,     {COLOR_INACTIVECAPTIONTEXT}
    $F0F0F0,     {COLOR_BTNHIGHLIGHT}
    $000000,     {COLOR_3DDKSHADOW}
    $C0C0C0,     {COLOR_3DLIGHT}
    $000000,     {COLOR_INFOTEXT}
    $AEF3F3,     {COLOR_INFOBK}
    $000000,     {unassigned}
    $000000,     {COLOR_HOTLIGHT}
    $800000,     {COLOR_GRADIENTACTIVECAPTION}
    $808080,     {COLOR_GRADIENTINACTIVECAPTION}
    $800000,     {COLOR_MENUHILIGHT}
    $D0D0D0,     {COLOR_MENUBAR}
    $D0D0D0      {COLOR_FORM}
  ); {end _SysColors}

  LazGtkStyleNames: array[TLazGtkStyle] of string = (
    'gtk_default',
    'default',
    'button',
    'label',
    'window',
    'checkbox',
    'radiobutton',
    'menu',
    'menubar',
    'menuitem',
    'list',
    'vertical scrollbar',
    'horizontal scrollbar',
    'tooltip',
    'vertical paned',
    'horizontal paned',
    'notebook',
    'statusbar',
    'hscale',
    'vscale',
    'groupbox',
    'treeview',
    'toolbar',
    'toolbutton',
    'calendar',
    'scrolled window',
    'memo',
    'frame',
    ''
    );

  NO_PROPAGATION_TO_PARENT = 127;
  GTK4_LEFT_BUTTON = 1;
  GTK4_MIDDLE_BUTTON = 2;
  GTK4_RIGHT_BUTTON = 3;
  { Back/Forward: GDK numbers them 8 and 9 on X11 and on Wayland; 4..7 are the
    scroll buttons, which GDK turns into scroll events. }
  GTK4_XBUTTON1 = 8;
  GTK4_XBUTTON2 = 9;

  G_TYPE_FUNDAMENTAL_SHIFT = 2;
  G_TYPE_FUNDAMENTAL_MAX = 255 shl G_TYPE_FUNDAMENTAL_SHIFT;

{ Constant fundamental types,
  introduced by g_type_init(). }
  G_TYPE_INVALID = GType(0 shl G_TYPE_FUNDAMENTAL_SHIFT);
  G_TYPE_NONE = GType(1 shl G_TYPE_FUNDAMENTAL_SHIFT);
  G_TYPE_INTERFACE = GType(2 shl G_TYPE_FUNDAMENTAL_SHIFT);
  G_TYPE_CHAR = GType(3 shl G_TYPE_FUNDAMENTAL_SHIFT);
  G_TYPE_UCHAR = GType(4 shl G_TYPE_FUNDAMENTAL_SHIFT);
  G_TYPE_BOOLEAN = GType(5 shl G_TYPE_FUNDAMENTAL_SHIFT);
  G_TYPE_INT = GType(6 shl G_TYPE_FUNDAMENTAL_SHIFT);
  G_TYPE_UINT = GType(7 shl G_TYPE_FUNDAMENTAL_SHIFT);
  G_TYPE_LONG = GType(8 shl G_TYPE_FUNDAMENTAL_SHIFT);
  G_TYPE_ULONG = GType(9 shl G_TYPE_FUNDAMENTAL_SHIFT);
  G_TYPE_INT64 = GType(10 shl G_TYPE_FUNDAMENTAL_SHIFT);
  G_TYPE_UINT64 = GType(11 shl G_TYPE_FUNDAMENTAL_SHIFT);
  G_TYPE_ENUM = GType(12 shl G_TYPE_FUNDAMENTAL_SHIFT);
  G_TYPE_FLAGS = GType(13 shl G_TYPE_FUNDAMENTAL_SHIFT);
  G_TYPE_FLOAT = GType(14 shl G_TYPE_FUNDAMENTAL_SHIFT);
  G_TYPE_DOUBLE = GType(15 shl G_TYPE_FUNDAMENTAL_SHIFT);
  G_TYPE_STRING = GType(16 shl G_TYPE_FUNDAMENTAL_SHIFT);
  G_TYPE_POINTER = GType(17 shl G_TYPE_FUNDAMENTAL_SHIFT);
  G_TYPE_BOXED = GType(18 shl G_TYPE_FUNDAMENTAL_SHIFT);
  G_TYPE_PARAM = GType(19 shl G_TYPE_FUNDAMENTAL_SHIFT);
  G_TYPE_OBJECT = GType(20 shl G_TYPE_FUNDAMENTAL_SHIFT);


  GtkListItemGtkListTag = 'GtkList';
  GtkListItemLCLListTag = 'LCLList';

  AGtkJustification: array[TAlignment] of TGTKJustification =
  (
    GTK_JUSTIFY_LEFT, {0  taLeftJustify}
    GTK_JUSTIFY_RIGHT, {1 taRightJustify}
    GTK_JUSTIFY_CENTER {2 taCenter}
  );

  AGtkJustificationF: array[TAlignment] of gfloat =
  (
    0.0, {GTK_JUSTIFY_LEFT  taLeftJustify}
    1.0, {GTK_JUSTIFY_RIGHT taRightJustify}
    0.5 {GTK_JUSTIFY_CENTER taCenter}
  );

  BorderStyleShadowMap: array[TBorderStyle] of TGtkShadowType =
  (
   GTK_SHADOW_NONE, {0 bsNone   }
   GTK_SHADOW_ETCHED_IN {3 bsSingle }
  );

  StaticBorderShadowMap: array[TStaticBorderStyle] of TGtkShadowType =
  (
    GTK_SHADOW_NONE, {0 sbsNone   }
    GTK_SHADOW_ETCHED_IN, {3 sbsSingle }
    GTK_SHADOW_IN {1 sbsSunken}
  );

  MenuDirection : array[Boolean] of TGtkPackDirection = (
    GTK_PACK_DIRECTION_LTR,
    GTK_PACK_DIRECTION_RTL
    );



  odnScrollArea = 'scroll_area'; // the gtk_scrolled_window of a widget
                                 // used by TCustomForm and TScrollbox
  odnScrollBar = 'ScrollBar'; // Gives the scrollbar the tgtkrange is belonging to
                              // Used by TScrollbar, TScrollbox and TWinApiWidget
  odnScrollBarLastPos = 'ScrollBarLastPos';




function Gtk4IsObject(AWidget: PGObject): GBoolean;
function Gtk4IsButton(AWidget: PGObject): GBoolean;

function Gtk4IsCellView(AWidget: PGObject): GBoolean;
function Gtk4IsComboBox(AWidget: PGObject): GBoolean;
function Gtk4IsEditable(AWidget: PGObject): GBoolean;
function Gtk4IsEntry(AWidget: PGObject): GBoolean;
function Gtk4IsTextView(AWidget: PGObject): GBoolean;

function Gtk4IsBox(AWidget: PGObject): GBoolean;
function Gtk4IsFixed(AWidget: PGObject): GBoolean;
function Gtk4IsLayout(AWidget: PGObject): GBoolean;

function Gtk4IsMenu(AWidget: PGObject): GBoolean;
function Gtk4IsMenuBar(AWidget: PGObject): GBoolean;

function Gtk4IsNoteBook(AWidget: PGObject): GBoolean;

function Gtk4IsHScrollbar(AWidget: PGObject): GBoolean;
function Gtk4IsVScrollbar(AWidget: PGObject): GBoolean;

function Gtk4IsScrolledWindow(AWidget: PGObject): GBoolean;
function Gtk4IsSpinButton(AWidget: PGObject): GBoolean;
function Gtk4IsViewPort(AWidget: PGObject): GBoolean;
function Gtk4IsWidget(AWidget: PGObject): GBoolean;
{ Pixels per inch as GTK uses it for text (gtk-xft-dpi), 96 when not set. }
function Gtk4ScreenDPI: Integer;
{ the same, not rounded: what a pango context is given }
function Gtk4ScreenDPIF: Double;
function Gtk4IsGtkWindow(AWidget: PGObject): GBoolean;
function Gtk4IsGdkPixbuf(AWidget: PGObject): GBoolean;
{ The pixels of a TGtk4Image (blue first, as cairo has them) for GTK, which
  reads a GdkPixbuf red first: a new pixbuf, to be released by the caller. }
function Gtk4PixbufToGdkOrder(APixbuf: PGdkPixbuf): PGdkPixbuf;

function Gtk4WidgetIsA(AWidget: PGtkWidget; AType: TGType): boolean;
function Get3WidgetClassName(AWidget: PGtkWidget): string;

function Gtk4IsPangoContext(APangoContext: PGObject): GBoolean;
function Gtk4IsPangoFontMetrics(APangoFontMetrics: PGObject): GBoolean;

function Gtk4TranslateScrollStyle(const SS: TScrollStyle): TGtkScrollStyle;
function Gtk4ScrollTypeToScrollCode(ScrollType: TGtkScrollType): LongWord;

function TGDKColorToTColor(const value : TGDKColor) : TColor;
function TColorToTGDKColor(const value : TColor) : TGDKColor;
function TGdkRGBAToTColor(const value : TGdkRGBA) : TColor;
function TColortoTGdkRGBA(const value : TColor; IgnoreAlpha: Boolean = True) : TGdkRGBA;
function ColorToCairoRGB(AColor: TColor; out ARed, AGreen, ABlue: Double): Boolean;
function RectFromGtkAllocation(AGtkAllocation: TGtkAllocation): TRect;
function RectFromGdkRect(AGdkRect: TGdkRectangle): TRect;
function RectFromPangoRect(APangoRect: TPangoRectangle): TRect;
function GdkRectFromRect(R: TRect): TGdkRectangle;
function GtkAllocationFromRect(R: TRect): TGtkAllocation;

function GdkKeyToLCLKey(AValue: Word): Word;
function GdkKeycodeToLCLKey(AKeycode: guint; ADigitsOnly: Boolean = False): Word;
function GdkKeyEventToLCLKey(AKeyval, AKeycode: guint): Word;
function LCLKeyToGdkKeyval(AVK: Word): guint;
function ShiftStateToGdkMods(AShift: TShiftState): TGdkModifierType;
function GdkModifierStateToLCL(AState: TGdkModifierType; const AIsKeyEvent: Boolean): PtrInt;
function GdkModifierStateToShiftState(AState: TGdkModifierType): TShiftState;

procedure SetWindowCursor(AWindow: PGdkWindow; ACursor: HCursor;
  ARecursive: Boolean; ASetDefault: Boolean);
procedure SetGlobalCursor(Cursor: HCURSOR);
procedure Gtk4SetWidgetCursor(AWidget: PGtkWidget; ACursor: PGdkCursor);

type
  Charsetstr = string[15];
  PCharSetEncodingRec=^TCharSetEncodingRec;
  TCharSetEncodingRec=record
    CharSet: byte;              // winapi charset value
    CharSetReg:CharSetStr;      // Charset Registry Pattern
    CharSetCod:CharSetStr;      // Charset Encoding Pattern
    EnumMap: boolean;           // this mapping is meanful when enumerating fonts?
    CharsetRegPart: boolean;    // is CharsetReg a partial pattern?
    CharsetCodPart: boolean;    // is CharsetCod a partial pattern?
  end;

  { Per-GType visual overflow cache for WithThemeSpace compensation.
    GTK4 CSS effects (box-shadow etc.) extend outside widget allocation bounds.
    gtk_widget_compute_bounds returns full visual bounds including these effects.
    We cache overflow per widget GType to avoid repeated measurement. }
  TGTypeOverflow = record
    WidgetGType: GType;
    Top, Bottom, Left, Right: Integer;
  end;

var
  CharSetEncodingList: TList;
  StandardStyles: array[TLazGtkStyle] of PStyleObject;
  Styles: TStrings;
  GTypeOverflowCache: array of TGTypeOverflow;
  GTypeOverflowCacheCount: Integer;



  procedure AddCharsetEncoding(CharSet: Byte; CharSetReg, CharSetCod: CharSetStr;
    ToEnum:boolean=true; CrPart:boolean=false; CcPart:boolean=false);
  procedure ClearCharsetEncodings;
  procedure CreateDefaultCharsetEncodings;
  function Gtk4CharSetToPangoLanguage(ACharSet: Byte): PPangoLanguage;

function PANGO_PIXELS(d:integer):integer; inline;
function GetStyleWidget(aStyle: TLazGtkStyle): PGtkWidget;
function GetStyleWidgetWithName(const WName : String) : PGtkWidget;
procedure ReleaseAllStyles;

{ Drawing of theme parts outside a widget (ThemeServices, DrawFrameControl) }
function Gtk4RenderCheckIndicator(cr: Pcairo_t; const R: TRect; ARadio: Boolean;
  AState: TGtkStateFlags): Boolean;
procedure Gtk4RenderArrowGlyph(cr: Pcairo_t; const R: TRect; ADirection: Integer;
  AColor: TColor);
function Gtk4CheckIndicatorSize(ARadio: Boolean): Integer;
function Gtk4FindCssNode(AWidget: PGtkWidget; AName: PChar): PGtkWidget;
function Gtk4RenderStyleNode(cr: Pcairo_t; AWidget: PGtkWidget; const R: TRect;
  AState: TGtkStateFlags; ABackground, AFrame: Boolean): Boolean;
function Gtk4StyleNodeColor(AWidget: PGtkWidget; AState: TGtkStateFlags;
  ADefault: TColor): TColor;
function Gtk4ThemeNamedColor(AName: PChar; ADefault: TColor): TColor;
procedure Gtk4RenderGripDots(cr: Pcairo_t; const R: TRect; AColumn: Boolean;
  AColor: TColor);
procedure Gtk4RenderCaptionGlyph(cr: Pcairo_t; const R: TRect; AKind: Integer;
  AColor: TColor);

{ Per-GType visual overflow cache — used by WithThemeSpace in preferredSize }
function GetGTypeOverflow(AType: GType; out ATop, ABottom, ALeft, ARight: Integer): Boolean;
procedure SetGTypeOverflow(AType: GType; ATop, ABottom, ALeft, ARight: Integer);
procedure ClearGTypeOverflowCache;

implementation
uses LCLProc;

function Gtk4ScreenDPIF: Double;
var
  ASettings: PGtkSettings;
  AValue: gint;
begin
  { gtk-xft-dpi: 1024 * dots per inch, -1 when the system gives none (GTK
    then uses 96). It is per application pixel: the scale factor of a HiDPI
    monitor is not in it (GDK applies that to the whole surface). }
  Result := 96;
  ASettings := gtk_settings_get_default;
  if ASettings = nil then Exit;
  AValue := -1;
  g_object_get(PGObject(ASettings), 'gtk-xft-dpi', [@AValue, nil]);
  { whatever is set is what GTK lays text out with }
  if AValue > 0 then
    Result := AValue / 1024;
end;

function Gtk4ScreenDPI: Integer;
begin
  Result := Round(Gtk4ScreenDPIF);
end;

function PANGO_PIXELS(d:integer):integer;
begin
  Result:=((d + 512) shr 10);
end;

function TGdkRGBAToTColor(const value: TGdkRGBA): TColor;
begin
  Result := Trunc(value.red * $FF)
         or (Trunc(value.green * $FF) shl  8)
         or (Trunc(value.blue * $FF) shl  16)
         or (Trunc(value.alpha * $FF) shl  24);
end;

function TColortoTGdkRGBA(const value: TColor; IgnoreAlpha: Boolean = True): TGdkRGBA;
begin
  Result.red := (value and $FF) / 255;
  Result.green := ((value shr 8) and $FF) / 255;
  Result.blue := ((value shr 16) and $FF) / 255;
  if not IgnoreAlpha then
    Result.alpha := ((value shr 24) and $FF) / 255
  else
    Result.alpha:=1;
end;

function ColorToCairoRGB(AColor: TColor; out ARed, AGreen, ABlue: Double): Boolean;
begin
  Result := True;
  ARed := (AColor and $FF) / 255;
  AGreen := ((AColor shr 8) and $FF) / 255;
  ABlue := ((AColor shr 16) and $FF) / 255;
end;

function RectFromGtkAllocation(AGtkAllocation: TGtkAllocation): TRect;
begin
  with AGtkAllocation do
  begin
    Result.Left := x;
    Result.Top := y;
    Result.Right := Width + x;
    Result.Bottom := Height + y;
  end;
end;

function RectFromGdkRect(AGdkRect: TGdkRectangle): TRect;
begin
  with AGdkRect do
  begin
    Result.Left := x;
    Result.Top := y;
    Result.Right := Width + x;
    Result.Bottom := Height + y;
  end;
end;

function RectFromPangoRect(APangoRect: TPangoRectangle): TRect;
begin
  with APangoRect do
  begin
    Result.Left := PANGO_PIXELS(x);
    Result.Top := PANGO_PIXELS(y);
    Result.Right := PANGO_PIXELS(Width+x);
    Result.Bottom := PANGO_PIXELS(Height+y);
  end;
end;

function GdkRectFromRect(R: TRect): TGdkRectangle;
begin
  with Result do
  begin
    x := R.Left;
    y := R.Top;
    width := R.Right-R.Left;
    height := R.Bottom-R.Top;
  end;
end;

function GtkAllocationFromRect(R: TRect): TGtkAllocation;
begin
  with Result do
  begin
    x := R.Left;
    y := R.Top;
    width := R.Right-R.Left;
    height := R.Bottom-R.Top;
  end;
end;

function Gtk4IsObject(AWidget: PGObject): GBoolean;
begin
  Result := (AWidget <> nil) and g_type_check_instance_is_a(PGTypeInstance(AWidget), g_object_get_type);
end;

function Gtk4IsButton(AWidget: PGObject): GBoolean;
begin
  Result := (AWidget <> nil) and g_type_check_instance_is_a(PGTypeInstance(AWidget), gtk_button_get_type);
end;

function Gtk4IsCellView(AWidget: PGObject): GBoolean;
begin
  Result := (AWidget <> nil) and  g_type_check_instance_is_a(PGTypeInstance(AWidget), gtk_cell_view_get_type);
end;

function Gtk4IsComboBox(AWidget: PGObject): GBoolean;
begin
  Result := (AWidget <> nil) and  g_type_check_instance_is_a(PGTypeInstance(AWidget), gtk_combo_box_get_type);
end;

function Gtk4IsEntry(AWidget: PGObject): GBoolean;
begin
  Result := (AWidget <> nil) and  g_type_check_instance_is_a(PGTypeInstance(AWidget), gtk_entry_get_type);
end;

function Gtk4IsEditable(AWidget: PGObject): GBoolean;
begin
  Result := (AWidget <> nil) and  g_type_check_instance_is_a(PGTypeInstance(AWidget), gtk_editable_get_type);
end;

function Gtk4IsTextView(AWidget: PGObject): GBoolean;
begin
  Result := (AWidget <> nil) and  g_type_check_instance_is_a(PGTypeInstance(AWidget), gtk_text_view_get_type);
end;

function Gtk4IsBox(AWidget: PGObject): GBoolean;
begin
  Result := (AWidget <> nil) and  g_type_check_instance_is_a(PGTypeInstance(AWidget), gtk_box_get_type);
end;

function Gtk4IsFixed(AWidget: PGObject): GBoolean;
begin
  Result := (AWidget <> nil) and  g_type_check_instance_is_a(PGTypeInstance(AWidget), gtk_fixed_get_type);
end;

function Gtk4IsLayout(AWidget: PGObject): GBoolean;
begin
  { GTK4: GtkLayout removed. Check for GtkFixed instead. }
  Result := (AWidget <> nil) and g_type_check_instance_is_a(PGTypeInstance(AWidget), gtk_fixed_get_type);
end;

function Gtk4IsNoteBook(AWidget: PGObject): GBoolean;
begin
  Result := (AWidget <> nil) and  g_type_check_instance_is_a(PGTypeInstance(AWidget), gtk_notebook_get_type);
end;

function Gtk4IsMenu(AWidget: PGObject): GBoolean;
begin
  { GTK4: GtkMenu removed. Check for GtkPopoverMenu instead. }
  Result := (AWidget <> nil) and g_type_check_instance_is_a(PGTypeInstance(AWidget), gtk_popover_menu_get_type);
end;

function Gtk4IsMenuBar(AWidget: PGObject): GBoolean;
begin
  { GTK4: GtkMenuBar removed. Check for GtkPopoverMenuBar instead. }
  Result := (AWidget <> nil) and g_type_check_instance_is_a(PGTypeInstance(AWidget), gtk4_popover_menu_bar_get_type);
end;

function Gtk4IsHScrollbar(AWidget: PGObject): GBoolean;
begin
  { GTK4: GtkHScrollbar removed. Check for GtkScrollbar. }
  Result := (AWidget <> nil) and g_type_check_instance_is_a(PGTypeInstance(AWidget), gtk_scrollbar_get_type);
end;

function Gtk4IsVScrollbar(AWidget: PGObject): GBoolean;
begin
  { GTK4: GtkVScrollbar removed. Check for GtkScrollbar. }
  Result := (AWidget <> nil) and g_type_check_instance_is_a(PGTypeInstance(AWidget), gtk_scrollbar_get_type);
end;

function Gtk4IsScrolledWindow(AWidget: PGObject): GBoolean;
begin
  Result := (AWidget <> nil) and  g_type_check_instance_is_a(PGTypeInstance(AWidget), gtk_scrolled_window_get_type);
end;

function Gtk4IsSpinButton(AWidget: PGObject): GBoolean;
begin
  Result := (AWidget <> nil) and  g_type_check_instance_is_a(PGTypeInstance(AWidget), gtk_spin_button_get_type);
end;

function Gtk4IsViewPort(AWidget: PGObject): GBoolean;
begin
  Result := (AWidget <> nil) and  g_type_check_instance_is_a(PGTypeInstance(AWidget), gtk_viewport_get_type);
end;

function Gtk4IsWidget(AWidget: PGObject): GBoolean;
begin
  Result := (AWidget <> nil) and  g_type_check_instance_is_a(PGTypeInstance(AWidget), gtk_widget_get_type);
end;

function Gtk4IsGtkWindow(AWidget: PGObject): GBoolean;
begin
  Result := (AWidget <> nil) and  g_type_check_instance_is_a(PGTypeInstance(AWidget), gtk_window_get_type);
end;

function Gtk4IsGdkPixbuf(AWidget: PGObject): GBoolean;
begin
  Result := (AWidget <> nil) and  g_type_check_instance_is_a(PGTypeInstance(AWidget), gdk_pixbuf_get_type);
end;

{ The pixel memory of a TGtk4Image is in cairo byte order (blue, green, red,
  alpha): the DC draws on it as a cairo surface. Handed to GTK as it is - an
  image of a widget, a window icon, a cursor, a tray icon - red and blue
  changed places, unless the pixels had been read back from a bitmap before,
  which swapped them once more (RawImage_DescriptionFromBitmap). Every image
  given to GTK goes through here. }
function Gtk4PixbufToGdkOrder(APixbuf: PGdkPixbuf): PGdkPixbuf;
var
  W, H, Stride, Channels, x, y: Integer;
  Row, P: PByte;
  t: Byte;
begin
  Result := nil;
  if not Gtk4IsGdkPixbuf(PGObject(APixbuf)) then Exit;
  Result := gdk_pixbuf_copy(APixbuf);
  if Result = nil then Exit;
  Channels := gdk_pixbuf_get_n_channels(Result);
  { only images with an alpha channel are kept that way (CAIRO_FORMAT_ARGB32);
    one without (CAIRO_FORMAT_RGB24, from gdk_pixbuf_get_from_surface) is
    red first already }
  if (gdk_pixbuf_get_bits_per_sample(Result) <> 8) or (Channels <> 4) then Exit;
  W := gdk_pixbuf_get_width(Result);
  H := gdk_pixbuf_get_height(Result);
  Stride := gdk_pixbuf_get_rowstride(Result);
  Row := PByte(gdk_pixbuf_get_pixels(Result));
  if Row = nil then Exit;
  for y := 0 to H - 1 do
  begin
    P := Row;
    for x := 0 to W - 1 do
    begin
      t := P[0];
      P[0] := P[2];
      P[2] := t;
      Inc(P, Channels);
    end;
    Inc(Row, Stride);
  end;
end;

function Gtk4WidgetIsA(AWidget: PGtkWidget; AType: TGType): boolean;
begin
  Result := (AWidget <> nil) and  g_type_check_instance_is_a(PGTypeInstance(AWidget), AType);
end;

function Get3WidgetClassName(AWidget: PGtkWidget): string;
var
  ClassPGChar: Pgchar;
  ClassLen: Integer;
begin
  Result:='';
  if AWidget=nil then begin
    Result:='nil';
    exit;
  end;
  ClassPGChar:=g_type_name_from_instance(PGTypeInstance(AWidget));
  if ClassPGChar=nil then begin
    Result:='<Widget without classname>';
    exit;
  end;
  ClassLen:=strlen(ClassPGChar);
  SetLength(Result,ClassLen);
  if ClassLen>0 then
    Move(ClassPGChar[0],Result[1],ClassLen);
end;

function Gtk4IsPangoContext(APangoContext: PGObject): GBoolean;
begin
  Result := (APangoContext <> nil) and  g_type_check_instance_is_a(PGTypeInstance(APangoContext), pango_context_get_type);
end;

function Gtk4IsPangoFontMetrics(APangoFontMetrics: PGObject): GBoolean;
begin
  Result := (APangoFontMetrics <> nil);//  and  g_type_check_instance_is_a(PGTypeInstance(APangoFontMetrics), pango_font_metrics_get_type);
end;

function Gtk4TranslateScrollStyle(const SS: TScrollStyle): TGtkScrollStyle;
  { a procedure: in a nested function Result is its own one, and every style
    came out as AUTOMATIC, AUTOMATIC }
  procedure return(Horiz, Vert: TGtkPolicyType);
  begin
    Result.Horizontal := Horiz;
    Result.Vertical := Vert;
  end;
begin
  { No bar is EXTERNAL, not NEVER: the wheel and the keyboard still scroll, as
    in qt5 (QtScrollBarAlwaysOff). NEVER stops the wheel (gtkscrolledwindow.c,
    may_vscroll) and makes the size of the whole content the minimum size of
    the widget (gtk_scrolled_window_measure). }
  case SS of
    ssAutoBoth: return(GTK_POLICY_AUTOMATIC, GTK_POLICY_AUTOMATIC);
    ssAutoHorizontal: return(GTK_POLICY_AUTOMATIC, GTK_POLICY_EXTERNAL);
    ssAutoVertical: return(GTK_POLICY_EXTERNAL, GTK_POLICY_AUTOMATIC);
    ssBoth: return(GTK_POLICY_ALWAYS, GTK_POLICY_ALWAYS);
    ssHorizontal: return(GTK_POLICY_ALWAYS, GTK_POLICY_EXTERNAL);
    ssNone: return(GTK_POLICY_EXTERNAL, GTK_POLICY_EXTERNAL);
    ssVertical: return(GTK_POLICY_EXTERNAL, GTK_POLICY_ALWAYS);
  end;
end;

function Gtk4ScrollTypeToScrollCode(ScrollType: TGtkScrollType): LongWord;
begin
  case ScrollType of
    GTK_SCROLL_NONE {0}           : Result := SB_ENDSCROLL;
    GTK_SCROLL_JUMP {1}           : Result := SB_THUMBTRACK;
    GTK_SCROLL_STEP_BACKWARD {2}  : Result := SB_LINELEFT;
    GTK_SCROLL_STEP_FORWARD {3}   : Result := SB_LINERIGHT;
    GTK_SCROLL_PAGE_BACKWARD {4}  : Result := SB_PAGELEFT;
    GTK_SCROLL_PAGE_FORWARD {5}   : Result := SB_PAGERIGHT;
    GTK_SCROLL_STEP_UP {6}        : Result := SB_LINEUP;
    GTK_SCROLL_STEP_DOWN {7}      : Result := SB_LINEDOWN;
    GTK_SCROLL_PAGE_UP {8}        : Result := SB_PAGEUP;
    GTK_SCROLL_PAGE_DOWN {9}      : Result := SB_PAGEDOWN;
    GTK_SCROLL_STEP_LEFT {10}      : Result := SB_LINELEFT;
    GTK_SCROLL_STEP_RIGHT {11}     : Result := SB_LINERIGHT;
    GTK_SCROLL_PAGE_LEFT {12}      : Result := SB_PAGELEFT;
    GTK_SCROLL_PAGE_RIGHT {13}     : Result := SB_PAGERIGHT;
    GTK_SCROLL_START {14}          : Result := SB_TOP;
    GTK_SCROLL_END {15}            : Result := SB_BOTTOM;
  end;
end;

function TGDKColorToTColor(const value : TGDKColor) : TColor;
begin
  Result := ((Value.Blue shr 8) shl 16) + ((Value.Green shr 8) shl 8)
           + (Value.Red shr 8);
end;

function TColorToTGDKColor(const value : TColor) : TGDKColor;
begin
  if Value<0 then
  begin
    Result.blue := $FF;
    Result.red := $FF;
    Result.green := $FF;
    Result.pixel := 0;
    exit;
  end;
  with Result do
  begin
    pixel := 0;
    red   := (value and $ff) * 257;
    green := ((value shr 8) and $ff) * 257;
    blue  := ((value shr 16) and $ff) * 257;
  end;
end;

{ keyval -> LCL virtual key.
  Letters, digits and space are their own virtual key. The ASCII punctuation
  keyvals are NOT: 0x2E '.' is VK_DELETE, 0x2D '-' VK_INSERT, 0x27 ''' VK_RIGHT,
  0x21 '!' VK_PRIOR ... so they are mapped as the US layout has them (the table
  qt5 and gtk2 report for the same keys). The other keyvals up to 0xFF
  (Latin-1 letters) keep the old value, as qt5 does. }
function GdkKeyToLCLKey(AValue: Word): Word;
begin
  Result := VK_UNKNOWN;
  case AValue of
    Ord('a')..Ord('z'): Result := AValue - 32;
    Ord('!'): Result := VK_1;
    Ord('@'): Result := VK_2;
    Ord('#'): Result := VK_3;
    Ord('$'): Result := VK_4;
    Ord('%'): Result := VK_5;
    Ord('^'): Result := VK_6;
    Ord('&'): Result := VK_7;
    Ord('*'): Result := VK_8;
    Ord('('): Result := VK_9;
    Ord(')'): Result := VK_0;
    Ord(';'), Ord(':'): Result := VK_OEM_1;
    Ord('='), Ord('+'): Result := VK_OEM_PLUS;
    Ord(','), Ord('<'): Result := VK_OEM_COMMA;
    Ord('-'), Ord('_'): Result := VK_OEM_MINUS;
    Ord('.'), Ord('>'): Result := VK_OEM_PERIOD;
    Ord('/'), Ord('?'): Result := VK_OEM_2;
    Ord('`'), Ord('~'): Result := VK_OEM_3;
    Ord('['), Ord('{'): Result := VK_OEM_4;
    Ord('\'), Ord('|'): Result := VK_OEM_5;
    Ord(']'), Ord('}'): Result := VK_OEM_6;
    Ord(''''), Ord('"'): Result := VK_OEM_7;
    GDK_KEY_Alt_L, GDK_KEY_Alt_R, GDK_KEY_Meta_L, GDK_KEY_Meta_R: Result := VK_MENU;
    GDK_KEY_ISO_Level3_Shift: Result := VK_RMENU;
    GDK_KEY_Super_L: Result := VK_LWIN;
    GDK_KEY_Super_R: Result := VK_RWIN;
    GDK_KEY_Caps_Lock: Result := VK_CAPITAL;
    GDK_KEY_Scroll_Lock: Result := VK_SCROLL;
    GDK_KEY_Pause, GDK_KEY_Break: Result := VK_PAUSE;
    { measured: gtk2 and qt5 report VK_PRINT for Print, gtk2 also for
      Alt+Print (Sys_Req) }
    GDK_KEY_Print, GDK_KEY_Sys_Req: Result := VK_PRINT;
    GDK_KEY_Cancel: Result := VK_CANCEL;
    GDK_KEY_Help: Result := VK_HELP;
    GDK_KEY_Return, GDK_KEY_KP_Enter, GDK_KEY_ISO_Enter, GDK_KEY_3270_Enter: Result := VK_RETURN;
    GDK_KEY_Escape: Result := VK_ESCAPE;
    GDK_KEY_BackSpace: Result := VK_BACK;
    GDK_KEY_Home, GDK_KEY_KP_Home: Result := VK_HOME;
    GDK_KEY_End, GDK_KEY_KP_End: Result := VK_END;
    GDK_KEY_Page_Up, GDK_KEY_KP_Page_Up: Result := VK_PRIOR;
    GDK_KEY_Page_Down, GDK_KEY_KP_Page_Down: Result := VK_NEXT;
    GDK_KEY_Insert, GDK_KEY_KP_Insert: Result := VK_INSERT;
    GDK_KEY_Delete, GDK_KEY_KP_Delete: Result := VK_DELETE;
    GDK_KEY_Left, GDK_KEY_KP_Left: Result := VK_LEFT;
    GDK_KEY_Up, GDK_KEY_KP_Up: Result := VK_UP;
    GDK_KEY_Right, GDK_KEY_KP_Right: Result := VK_RIGHT;
    GDK_KEY_Down, GDK_KEY_KP_Down: Result := VK_DOWN;
    GDK_KEY_Menu: Result := VK_APPS;
    GDK_KEY_Tab, GDK_KEY_3270_BackTab, GDK_KEY_ISO_Left_Tab, GDK_KEY_KP_Tab: Result := VK_TAB;
    GDK_KEY_Shift_L, GDK_KEY_Shift_R: Result := VK_SHIFT;
    GDK_KEY_Control_L, GDK_KEY_Control_R: Result := VK_CONTROL;
    GDK_KEY_Num_Lock: Result := VK_NUMLOCK;
    GDK_KEY_KP_0 .. GDK_KEY_KP_9:
      Result := VK_NUMPAD0 + (AValue - GDK_KEY_KP_0);
    GDK_KEY_KP_Multiply: Result := VK_MULTIPLY;
    GDK_KEY_KP_Add: Result := VK_ADD;
    GDK_KEY_KP_Separator: Result := VK_SEPARATOR;
    GDK_KEY_KP_Subtract: Result := VK_SUBTRACT;
    GDK_KEY_KP_Decimal: Result := VK_DECIMAL;
    GDK_KEY_KP_Divide: Result := VK_DIVIDE;
    GDK_KEY_KP_Space, GDK_KEY_KP_Begin: Result := VK_CLEAR;
    GDK_KEY_KP_F1 .. GDK_KEY_KP_F4:
      Result := VK_F1 + (AValue - GDK_KEY_KP_F1);
    GDK_KEY_F1 .. GDK_KEY_F30:
      Result:= VK_F1 + (AValue - GDK_KEY_F1);
  else
    if AValue <= $FF then
      Result := AValue;
  end;
end;

{ Virtual key of a hardware key, from the keymap entries of its keycode.
  ADigitsOnly = False: for a keyval that has no virtual key of its own (a
  Cyrillic or Greek letter, a dead key ...) - the Latin letter, digit or
  punctuation the same key carries in another group or level, so that Ctrl+S is
  VK_S on every layout that has a Latin group. Unshifted entries are preferred.
  ADigitsOnly = True: the digit the key carries unshifted or shifted (levels 0
  and 1 only), for the digit row of layouts that put symbols on it.
  VK_UNKNOWN when the key has no such entry. Note: GTK 4.6.9 on Wayland returns
  the level-0 keyval for every level (gdkkeys-wayland.c), so only unshifted
  entries can be found there. }
function GdkKeycodeToLCLKey(AKeycode: guint; ADigitsOnly: Boolean): Word;
var
  ADisplay: PGdkDisplay;
  AKeys: PGdkKeymapKey;
  AKeyvals: Pguint;
  N, I, Pass: gint;
  KV: guint;
begin
  Result := VK_UNKNOWN;
  if AKeycode = 0 then
    exit;
  ADisplay := gdk_display_get_default;
  if ADisplay = nil then
    exit;
  AKeys := nil;
  AKeyvals := nil;
  N := 0;
  if not gdk4_display_map_keycode(ADisplay, AKeycode, @AKeys, @AKeyvals, @N) then
    exit;
  try
    if (AKeys = nil) or (AKeyvals = nil) then
      exit;
    for Pass := 0 to 1 do
      for I := 0 to N - 1 do
      begin
        if (Pass = 0) and (AKeys[I].level <> 0) then
          continue;
        KV := AKeyvals[I];
        if ADigitsOnly then
        begin
          if (AKeys[I].level <= 1) and (KV >= Ord('0')) and (KV <= Ord('9')) then
          begin
            Result := Word(KV);
            exit;
          end;
        end
        else if (KV > 32) and (KV < 127) then
        begin
          Result := GdkKeyToLCLKey(Word(KV));
          exit;
        end;
      end;
  finally
    if AKeys <> nil then g_free(AKeys);
    if AKeyvals <> nil then g_free(AKeyvals);
  end;
end;

{ The virtual key of a key event: the keyval table, corrected by the keymap.
  - a keyval without a virtual key takes the Latin entry of its hardware key;
  - a symbol (ASCII punctuation or a Latin-1 character) on a key that also
    carries a digit is that digit key: AZERTY has '&' and 'é' on the keys 1
    and 2, QWERTZ has '/' on Shift+7. Windows, gtk2 and (for Ctrl+Shift+digit)
    qt5 report the digit there. On the US layout this changes nothing. }
function GdkKeyEventToLCLKey(AKeyval, AKeycode: guint): Word;
var
  KV: guint;
  D: Word;
begin
  KV := AKeyval;
  if gdk_keyval_is_lower(KV) then
    KV := gdk_keyval_to_upper(KV);
  if KV > $FFFF then                { Unicode keysym: does not fit the table }
    Result := VK_UNKNOWN
  else
    Result := GdkKeyToLCLKey(Word(KV));
  if Result = VK_UNKNOWN then
    exit(GdkKeycodeToLCLKey(AKeycode, False));
  if ((KV > 32) and (KV < Ord('0'))) or ((KV > Ord('9')) and (KV < Ord('A'))) or
     ((KV > Ord('Z')) and (KV < 127)) or ((KV >= $A0) and (KV <= $FF)) then
  begin
    D := GdkKeycodeToLCLKey(AKeycode, True);
    if D <> VK_UNKNOWN then
      Result := D;
  end;
end;

function LCLKeyToGdkKeyval(AVK: Word): guint;
begin
  case AVK of
    VK_BACK:       Result := GDK_KEY_BackSpace;
    VK_TAB:        Result := GDK_KEY_Tab;
    VK_RETURN:     Result := GDK_KEY_Return;
    VK_ESCAPE:     Result := GDK_KEY_Escape;
    VK_DELETE:     Result := GDK_KEY_Delete;
    VK_INSERT:     Result := GDK_KEY_Insert;
    VK_HOME:       Result := GDK_KEY_Home;
    VK_END:        Result := GDK_KEY_End;
    VK_PRIOR:      Result := GDK_KEY_Page_Up;
    VK_NEXT:       Result := GDK_KEY_Page_Down;
    VK_LEFT:       Result := GDK_KEY_Left;
    VK_UP:         Result := GDK_KEY_Up;
    VK_RIGHT:      Result := GDK_KEY_Right;
    VK_DOWN:       Result := GDK_KEY_Down;
    VK_SPACE:      Result := GDK_KEY_space;
    VK_APPS:       Result := GDK_KEY_Menu;
    VK_NUMPAD0..VK_NUMPAD9: Result := GDK_KEY_KP_0 + (AVK - VK_NUMPAD0);
    VK_MULTIPLY:   Result := GDK_KEY_KP_Multiply;
    VK_ADD:        Result := GDK_KEY_KP_Add;
    VK_SEPARATOR:  Result := GDK_KEY_KP_Separator;
    VK_SUBTRACT:   Result := GDK_KEY_KP_Subtract;
    VK_DECIMAL:    Result := GDK_KEY_KP_Decimal;
    VK_DIVIDE:     Result := GDK_KEY_KP_Divide;
    VK_NUMLOCK:    Result := GDK_KEY_Num_Lock;
    VK_F1..VK_F24: Result := GDK_KEY_F1 + (AVK - VK_F1);
    VK_A..VK_Z:   Result := Ord('a') + (AVK - VK_A);
    VK_0..VK_9:   Result := Ord('0') + (AVK - VK_0);
    VK_OEM_PLUS:   Result := Ord('+');
    VK_OEM_MINUS:  Result := Ord('-');
    VK_OEM_COMMA:  Result := Ord(',');
    VK_OEM_PERIOD: Result := Ord('.');
    VK_OEM_1:      Result := Ord(';');
    VK_OEM_2:      Result := Ord('/');
    VK_OEM_3:      Result := Ord('`');
    VK_OEM_4:      Result := Ord('[');
    VK_OEM_5:      Result := Ord('\');
    VK_OEM_6:      Result := Ord(']');
    VK_OEM_7:      Result := Ord('''');
  else
    if AVK <= $FF then
      Result := AVK
    else
      Result := 0;
  end;
end;

function ShiftStateToGdkMods(AShift: TShiftState): TGdkModifierType;
begin
  Result := [];
  if ssShift in AShift then Include(Result, GDK_SHIFT_MASK);
  if ssCtrl in AShift then Include(Result, GDK_CONTROL_MASK);
  if ssAlt in AShift then Include(Result, GDK_META_MASK);
end;

function GdkModifierStateToLCL(AState: TGdkModifierType; const AIsKeyEvent: Boolean): PtrInt;
begin
  Result := 0;
  if GDK_BUTTON1_MASK in AState  then
    Result := Result or MK_LBUTTON;

  if GDK_BUTTON2_MASK in AState  then
    Result := Result or MK_MBUTTON;

  if GDK_BUTTON3_MASK in AState  then
    Result := Result or MK_RBUTTON;

  if GDK_BUTTON4_MASK in AState  then
    Result := Result or MK_XBUTTON1;

  if GDK_BUTTON5_MASK in AState  then
    Result := Result or MK_XBUTTON2;

  if GDK_SHIFT_MASK in AState  then
    Result := Result or MK_SHIFT;

  if GDK_CONTROL_MASK in AState  then
    Result := Result or MK_CONTROL;

  { Alt is MOD1 (GDK_ALT_MASK). META is a virtual modifier X11 adds next to
    MOD1 only when Meta shares it; Wayland never adds it while Alt is set. }
  if GDK_MOD1_MASK in AState  then
    Result := Result or MK_ALT;
end;

function GdkModifierStateToShiftState(AState: TGdkModifierType): TShiftState;
begin
  Result := [];
  if GDK_BUTTON1_MASK in AState  then
    Include(Result, ssLeft);

  if GDK_BUTTON2_MASK in AState  then
    Include(Result, ssMiddle);

  if GDK_BUTTON3_MASK in AState  then
    Include(Result, ssRight);

  if GDK_BUTTON4_MASK in AState  then
    Include(Result, ssExtra1);

  if GDK_BUTTON5_MASK in AState  then
    Include(Result, ssExtra2);

  if GDK_SHIFT_MASK in AState  then
    Include(Result, ssShift);

  if GDK_CONTROL_MASK in AState  then
    Include(Result, ssCtrl);

  if GDK_MOD1_MASK in AState  then
    Include(Result, ssAlt);

  if GDK_LOCK_MASK in AState  then
    Include(Result, ssCaps);

  if GDK_MOD2_MASK in AState  then
    Include(Result, ssNum);
end;

procedure AddCharsetEncoding(CharSet: Byte; CharSetReg, CharSetCod: CharSetStr;
  ToEnum:boolean=true; CrPart:boolean=false; CcPart:boolean=false);
var
  Rec: PCharsetEncodingRec;
begin
   New(Rec);
   Rec^.Charset := CharSet;
   Rec^.CharsetReg := CharSetReg;
   Rec^.CharsetCod := CharSetCod;
   Rec^.EnumMap := ToEnum;
   Rec^.CharsetRegPart := CrPart;
   Rec^.CharsetCodPart := CcPart;
   CharSetEncodingList.Add(Rec);
end;

procedure ClearCharsetEncodings;
var
  Rec: PCharsetEncodingRec;
  i: Integer;
begin
  for i:=0 to CharsetEncodingList.Count-1 do
  begin
    Rec := CharsetEncodingList[i];
    if Rec<>nil then
      Dispose(Rec);
  end;
  CharsetEncodingList.Clear;
end;

procedure CreateDefaultCharsetEncodings;
begin
  ClearCharsetEncodings;

  AddCharsetEncoding(ANSI_CHARSET,        'iso8859',  '1',    false);
  AddCharsetEncoding(ANSI_CHARSET,        'iso8859',  '3',    false);
  AddCharsetEncoding(ANSI_CHARSET,        'iso8859',  '15',   false);
  AddCharsetEncoding(ANSI_CHARSET,        'ansi',     '0');
  AddCharsetEncoding(ANSI_CHARSET,        '*',        'cp1252');
  AddCharsetEncoding(ANSI_CHARSET,        'iso8859',  '*');
  AddCharsetEncoding(DEFAULT_CHARSET,     '*',        '*');
  AddCharsetEncoding(SYMBOL_CHARSET,      '*',        'fontspecific');
  AddCharsetEncoding(MAC_CHARSET,         '*',        'cp10000');
  AddCharsetEncoding(SHIFTJIS_CHARSET,    'jis',      '0',    true, true);
  AddCharsetEncoding(SHIFTJIS_CHARSET,    '*',        'cp932');
  AddCharsetEncoding(HANGEUL_CHARSET,     '*',        'cp949');
  AddCharsetEncoding(JOHAB_CHARSET,       '*',        'cp1361');
  AddCharsetEncoding(GB2312_CHARSET,      'gb2312',   '0',    true, true);
  AddCharsetEncoding(CHINESEBIG5_CHARSET, 'big5',     '0',    true, true);
  AddCharsetEncoding(CHINESEBIG5_CHARSET, '*',        'cp950');
  AddCharsetEncoding(GREEK_CHARSET,       'iso8859',  '7');
  AddCharsetEncoding(GREEK_CHARSET,       '*',        'cp1253');
  AddCharsetEncoding(TURKISH_CHARSET,     'iso8859',  '9');
  AddCharsetEncoding(TURKISH_CHARSET,     '*',        'cp1254');
  AddCharsetEncoding(VIETNAMESE_CHARSET,  '*',        'cp1258');
  AddCharsetEncoding(HEBREW_CHARSET,      'iso8859',  '8');
  AddCharsetEncoding(HEBREW_CHARSET,      '*',        'cp1255');
  AddCharsetEncoding(ARABIC_CHARSET,      'iso8859',  '6');
  AddCharsetEncoding(ARABIC_CHARSET,      '*',        'cp1256');
  AddCharsetEncoding(BALTIC_CHARSET,      'iso8859',  '13');
  AddCharsetEncoding(BALTIC_CHARSET,      'iso8859',  '4');  // northern europe
  AddCharsetEncoding(BALTIC_CHARSET,      'iso8859',  '14'); // CELTIC_CHARSET
  AddCharsetEncoding(BALTIC_CHARSET,      '*',        'cp1257');
  AddCharsetEncoding(RUSSIAN_CHARSET,     'iso8859',  '5');
  AddCharsetEncoding(RUSSIAN_CHARSET,     'koi8',     '*');
  AddCharsetEncoding(RUSSIAN_CHARSET,     '*',        'cp1251');
  AddCharsetEncoding(THAI_CHARSET,        'iso8859',  '11');
  AddCharsetEncoding(THAI_CHARSET,        'tis620',   '*',  true, true);
  AddCharsetEncoding(THAI_CHARSET,        '*',        'cp874');
  AddCharsetEncoding(EASTEUROPE_CHARSET,  'iso8859',  '2');
  AddCharsetEncoding(EASTEUROPE_CHARSET,  '*',        'cp1250');
  AddCharsetEncoding(OEM_CHARSET,         'ascii',    '0');
  AddCharsetEncoding(OEM_CHARSET,         'iso646',   '*',  true, true);
  AddCharsetEncoding(FCS_ISO_10646_1,     'iso10646', '1');
  AddCharsetEncoding(FCS_ISO_8859_1,      'iso8859',  '1');
  AddCharsetEncoding(FCS_ISO_8859_2,      'iso8859',  '2');
  AddCharsetEncoding(FCS_ISO_8859_3,      'iso8859',  '3');
  AddCharsetEncoding(FCS_ISO_8859_4,      'iso8859',  '4');
  AddCharsetEncoding(FCS_ISO_8859_5,      'iso8859',  '5');
  AddCharsetEncoding(FCS_ISO_8859_6,      'iso8859',  '6');
  AddCharsetEncoding(FCS_ISO_8859_7,      'iso8859',  '7');
  AddCharsetEncoding(FCS_ISO_8859_8,      'iso8859',  '8');
  AddCharsetEncoding(FCS_ISO_8859_9,      'iso8859',  '9');
  AddCharsetEncoding(FCS_ISO_8859_10,     'iso8859',  '10');
  AddCharsetEncoding(FCS_ISO_8859_15,     'iso8859',  '15');
end;

function Gtk4CharSetToPangoLanguage(ACharSet: Byte): PPangoLanguage;
begin
  case ACharSet of
    RUSSIAN_CHARSET:
      Result := pango_language_from_string(PgChar('ru'));
    GREEK_CHARSET:
      Result := pango_language_from_string(PgChar('el'));
    HEBREW_CHARSET:
      Result := pango_language_from_string(PgChar('he'));
    ARABIC_CHARSET:
      Result := pango_language_from_string(PgChar('ar'));
    THAI_CHARSET:
      Result := pango_language_from_string(PgChar('th'));
    SHIFTJIS_CHARSET:
      Result := pango_language_from_string(PgChar('ja'));
    HANGEUL_CHARSET:
      Result := pango_language_from_string(PgChar('ko'));
    GB2312_CHARSET:
      Result := pango_language_from_string(PgChar('zh-cn'));
    CHINESEBIG5_CHARSET:
      Result := pango_language_from_string(PgChar('zh-tw'));
    TURKISH_CHARSET:
      Result := pango_language_from_string(PgChar('tr'));
    VIETNAMESE_CHARSET:
      Result := pango_language_from_string(PgChar('vi'));
  else
    Result := nil;
  end;
end;

function IndexOfStyleWithName(const WName : String): integer;
begin
  if Styles<>nil then
  begin
    for Result := 0 to Styles.Count-1 do
      if CompareText(WName, Styles[Result]) = 0 then
        exit;
  end;
  Result:=-1;
end;

function NewStyleObject: PStyleObject;
begin
  New(Result);
  FillChar(Result^, SizeOf(TStyleObject), 0);
end;

{ GTK4: Extract system colors from CSS theme via GtkStyleContext.
  Uses lookup_color for standard CSS named colors defined by GTK themes (Adwaita etc.),
  and get_color with state flags for foreground/text colors. }
procedure UpdateSysColorMap(Widget: PGtkWidget; Lgs: TLazGtkStyle);

  function LookupColor(ctx: PGtkStyleContext; const AName: PgChar): TColor;
  var
    rgba: TGdkRGBA;
  begin
    if gtk_style_context_lookup_color(ctx, AName, @rgba) then
      Result := TGdkRGBAToTColor(rgba) and $00FFFFFF
    else
      Result := -1; { not found }
  end;

  function GetFgColor(ctx: PGtkStyleContext): TColor;
  var
    rgba: TGdkRGBA;
  begin
    { GTK4: get_color no longer takes state flags }
    ctx^.get_color(@rgba);
    Result := TGdkRGBAToTColor(rgba) and $00FFFFFF;
  end;

var
  ctx: PGtkStyleContext;
  c: TColor;
begin
  if Widget = nil then exit;
  if not (Lgs in [lgsButton, lgsWindow, lgsMenuBar, lgsMenuitem,
    lgsVerticalScrollbar, lgsHorizontalScrollbar, lgsTooltip]) then exit;

  ctx := gtk_widget_get_style_context(Widget);
  if ctx = nil then exit;

  case Lgs of
    lgsButton:
    begin
      c := LookupColor(ctx, 'theme_bg_color');
      if c >= 0 then
      begin
        SysColorMap[COLOR_BTNFACE]        := c;
        SysColorMap[COLOR_ACTIVEBORDER]   := c;
        SysColorMap[COLOR_INACTIVEBORDER] := c;
        SysColorMap[COLOR_3DLIGHT]        := c;
      end;
      c := LookupColor(ctx, 'theme_fg_color');
      if c >= 0 then
        SysColorMap[COLOR_BTNTEXT] := c;
      c := LookupColor(ctx, 'insensitive_bg_color');
      if c >= 0 then
        SysColorMap[COLOR_BTNHIGHLIGHT] := c;
      c := LookupColor(ctx, 'borders');
      if c >= 0 then
      begin
        SysColorMap[COLOR_BTNSHADOW]  := c;
        SysColorMap[COLOR_WINDOWFRAME]:= c;
        SysColorMap[COLOR_3DDKSHADOW] := c;
      end;
    end;
    lgsWindow:
    begin
      c := LookupColor(ctx, 'theme_base_color');
      if c >= 0 then
      begin
        SysColorMap[COLOR_WINDOW]       := c;
        SysColorMap[COLOR_APPWORKSPACE] := c;
        SysColorMap[COLOR_GRADIENTINACTIVECAPTION] := c;
      end;
      c := LookupColor(ctx, 'theme_text_color');
      if c >= 0 then
        SysColorMap[COLOR_WINDOWTEXT] := c;
      c := LookupColor(ctx, 'theme_bg_color');
      if c >= 0 then
      begin
        SysColorMap[COLOR_FORM]       := c;
        SysColorMap[COLOR_BACKGROUND] := c;
      end;
      c := LookupColor(ctx, 'theme_selected_bg_color');
      if c >= 0 then
      begin
        SysColorMap[COLOR_HIGHLIGHT]                := c;
        SysColorMap[COLOR_ACTIVECAPTION]            := c;
        SysColorMap[COLOR_HOTLIGHT]                 := c;
        SysColorMap[COLOR_GRADIENTACTIVECAPTION]    := c;
        SysColorMap[COLOR_MENUHILIGHT]              := c;
      end;
      c := LookupColor(ctx, 'theme_selected_fg_color');
      if c >= 0 then
      begin
        SysColorMap[COLOR_HIGHLIGHTTEXT]     := c;
        SysColorMap[COLOR_CAPTIONTEXT]       := c;
      end;
      c := LookupColor(ctx, 'insensitive_fg_color');
      if c >= 0 then
      begin
        SysColorMap[COLOR_GRAYTEXT]             := c;
        SysColorMap[COLOR_INACTIVECAPTIONTEXT]  := c;
      end;
      c := LookupColor(ctx, 'insensitive_bg_color');
      if c >= 0 then
        SysColorMap[COLOR_INACTIVECAPTION] := c;
    end;
    lgsMenuBar:
    begin
      c := LookupColor(ctx, 'theme_bg_color');
      if c >= 0 then
        SysColorMap[COLOR_MENUBAR] := c;
    end;
    lgsMenuitem:
    begin
      c := LookupColor(ctx, 'theme_bg_color');
      if c >= 0 then
        SysColorMap[COLOR_MENU] := c;
      c := LookupColor(ctx, 'theme_fg_color');
      if c >= 0 then
        SysColorMap[COLOR_MENUTEXT] := c;
      c := LookupColor(ctx, 'theme_selected_bg_color');
      if c >= 0 then
        SysColorMap[COLOR_MENUHILIGHT] := c;
    end;
    lgsVerticalScrollbar,
    lgsHorizontalScrollbar:
    begin
      c := LookupColor(ctx, 'theme_bg_color');
      if c >= 0 then
        SysColorMap[COLOR_SCROLLBAR] := c;
    end;
    lgsTooltip:
    begin
      { Adwaita 4.6 does not define tooltip named colors. Use get_color for
        the foreground and default yellow for background as fallback. }
      SysColorMap[COLOR_INFOTEXT] := GetFgColor(ctx);
      c := LookupColor(ctx, 'theme_bg_color');
      if c >= 0 then
        SysColorMap[COLOR_INFOBK] := c;
    end;
  end;
end;

{ GTK3 UpdateSysColorMap_GTK3 removed. GTK4 uses GtkStyleContext + CSS.
  See UpdateSysColorMap above for the GTK4 implementation. }

function GetStyleWithName(const WName: String): PStyleObject;
var
  StyleObject : PStyleObject;
  AIndex: Integer;
  lgs: TLazGtkStyle;
  WidgetName: String;
  AModel: PGMenuModel;
  APeer: PGtkWidget;
begin
  Result := nil;
  if (WName='') then exit;
  AIndex := IndexOfStyleWithName(WName);
  if AIndex >= 0 then
  begin
    Result := PStyleObject(Styles.Objects[AIndex]);
  end else
  begin
    StyleObject := NewStyleObject;
    Result:=StyleObject;
    lgs := lgsUserDefined;
    WidgetName := 'LazStyle' + WName;
    if CompareText(WName, LazGtkStyleNames[lgsButton]) = 0 then
    begin
      StyleObject^.Widget := TGtkButton.new;
      lgs := lgsButton;
    end else
    if CompareText(WName, LazGtkStyleNames[lgsNotebook]) = 0 then
    begin
      StyleObject^.Widget := TGtkNoteBook.new;
      lgs := lgsNotebook;
    end else
    if CompareText(WName, LazGtkStyleNames[lgsHScale]) = 0 then
    begin
      StyleObject^.Widget := PGtkWidget(gtk_scale_new(GTK_ORIENTATION_HORIZONTAL, nil));
      lgs := lgsHScale;
    end else
    if CompareText(WName, LazGtkStyleNames[lgsVScale]) = 0 then
    begin
      StyleObject^.Widget := PGtkWidget(gtk_scale_new(GTK_ORIENTATION_VERTICAL, nil));
      lgs := lgsVScale;
    end else
    if CompareText(WName, LazGtkStyleNames[lgsGroupBox]) = 0 then
    begin
      StyleObject^.Widget := PGtkWidget(gtk_frame_new(nil));
      lgs := lgsGroupBox;
    end else
    { styles without a TLazGtkStyle of their own, asked for by name }
    if CompareText(WName, 'entry') = 0 then
      StyleObject^.Widget := PGtkWidget(gtk_entry_new)
    else
    if CompareText(WName, 'progressbar') = 0 then
    begin
      StyleObject^.Widget := PGtkWidget(gtk_progress_bar_new);
      { with a fraction of 0 the "progress" node is drawn with nothing
        (measured) }
      gtk_progress_bar_set_fraction(PGtkProgressBar(StyleObject^.Widget), 0.5);
    end else
    if CompareText(WName, 'headerbar') = 0 then
      StyleObject^.Widget := PGtkWidget(gtk_header_bar_new)
    else
    if CompareText(WName, 'notebook tab') = 0 then
    begin
      { a tab only exists with a page }
      StyleObject^.Widget := PGtkWidget(TGtkNoteBook.new);
      gtk_notebook_append_page(PGtkNotebook(StyleObject^.Widget),
        PGtkWidget(gtk_box_new(GTK_ORIENTATION_VERTICAL, 0)), nil);
    end else
    if CompareText(WName, LazGtkStyleNames[lgsCheckbox]) = 0 then
    begin
      StyleObject^.Widget := PGtkWidget(gtk_check_button_new);
      lgs := lgsCheckbox;
    end else
    if CompareText(WName, LazGtkStyleNames[lgsRadiobutton]) = 0 then
    begin
      { a check button in a group draws the round indicator (CSS node
        "radio", gtkcheckbutton.c); the second button of the group lives as
        long as this one }
      StyleObject^.Widget := PGtkWidget(gtk_check_button_new);
      APeer := PGtkWidget(gtk_check_button_new);
      g_object_ref_sink(PGObject(APeer));
      gtk4_check_button_set_group(PGtkCheckButton(StyleObject^.Widget), PGtkCheckButton(APeer));
      g_object_set_data_full(PGObject(StyleObject^.Widget), 'lcl-group-peer', APeer,
        TGDestroyNotify(@g_object_unref));
      lgs := lgsRadiobutton;
    end else
    if CompareText(WName, LazGtkStyleNames[lgsWindow]) = 0 then
    begin
      { GTK4: gtk_window_new takes no args }
      StyleObject^.Widget := gtk4_window_new;
      lgs := lgsWindow;
    end else
    if CompareText(WName, LazGtkStyleNames[lgsTreeView]) = 0 then
    begin
      StyleObject^.Widget := TGtkTreeView.new;
      lgs := lgsTreeView;
    end else
    if CompareText(WName, LazGtkStyleNames[lgsMemo]) = 0 then
    begin
      StyleObject^.Widget := TGtkTextView.new;
      lgs := lgsMemo;
    end else
    if CompareText(WName, LazGtkStyleNames[lgsFrame]) = 0 then
    begin
      StyleObject^.Widget := TGtkFixed.new;
      lgs := lgsFrame;
    end else
    if CompareText(WName, LazGtkStyleNames[lgsVerticalScrollbar]) = 0 then
    begin
      StyleObject^.Widget := TGtkScrollbar.new(GTK_ORIENTATION_VERTICAL, nil);
      lgs := lgsVerticalScrollbar;
    end else
    if CompareText(WName, LazGtkStyleNames[lgsHorizontalScrollbar]) = 0 then
    begin
      StyleObject^.Widget := TGtkScrollbar.new(GTK_ORIENTATION_HORIZONTAL, nil);
      lgs := lgsHorizontalScrollbar;
    end else
    if CompareText(WName, LazGtkStyleNames[lgsMenuBar]) = 0 then
    begin
      { GTK4: GtkPopoverMenuBar expects a valid GMenuModel. }
      AModel := PGMenuModel(g_menu_new);
      StyleObject^.Widget := gtk4_popover_menu_bar_new_from_model(AModel);
      if (AModel <> nil) and Gtk4IsObject(PGObject(AModel)) then
        g_object_unref(PGObject(AModel));
      lgs := lgsMenuBar;
    end else
    if CompareText(WName, LazGtkStyleNames[lgsMenu]) = 0 then
    begin
      { GTK4: GtkPopoverMenu expects a valid GMenuModel. }
      AModel := PGMenuModel(g_menu_new);
      StyleObject^.Widget := gtk4_popover_menu_new_from_model(AModel);
      if (AModel <> nil) and Gtk4IsObject(PGObject(AModel)) then
        g_object_unref(PGObject(AModel));
      lgs := lgsMenu;
    end else
    if CompareText(WName, LazGtkStyleNames[lgsMenuitem]) = 0 then
    begin
      { GTK4: GtkMenuItem removed. Use GtkButton as style proxy. }
      StyleObject^.Widget := TGtkButton.new;
      lgs := lgsMenuItem;
    end else
    begin
    end;
    if Gtk4IsWidget(StyleObject^.Widget) then
    begin
      StyleObject^.Widget^.set_name(PgChar(WidgetName));
      { GTK4: Do not realize/show detached probe widgets.
        Realizing a widget without a toplevel triggers criticals and can
        destabilize subsequent painting/state queries. }
      Styles.AddObject(WName, TObject(StyleObject));
      if lgs <> lgsUserDefined then
        StandardStyles[lgs] := StyleObject;

      UpdateSysColorMap(StyleObject^.Widget, lgs);
    end else
    begin
    end;
  end;
end;

function GetStyleWidgetWithName(const WName : String) : PGtkWidget;
var
  aStyle: PStyleObject;
begin
  aStyle := GetStyleWithName(WName);
  if aStyle<>nil then
    Result:=aStyle^.Widget
  else
    Result:=nil;
end;

function GetStyleWidget(aStyle: TLazGtkStyle) : PGtkWidget;
begin
  if aStyle in [lgsUserDefined] then
    raise Exception.Create('Gtk4: user styles are defined by name');

  if StandardStyles[aStyle]<>nil then
    // already created
    Result := StandardStyles[aStyle]^.Widget
  else
    // create it
    Result := GetStyleWidgetWithName(LazGtkStyleNames[aStyle]);
end;

procedure Gtk4SetCairoColor(cr: Pcairo_t; AColor: TColor);
var
  AC: TColor;
begin
  AC := ColorToRGB(AColor);
  cairo_set_source_rgb(cr, (AC and $FF) / 255, ((AC shr 8) and $FF) / 255,
    ((AC shr 16) and $FF) / 255);
end;

{ A state for the style of a style widget, to draw with, and back.
  gtk_style_context_save is of no use here: the node it draws with is a
  child of the node of the widget (gtkstylecontext.c, gtk_style_context_save),
  so a rule with a child selector - "progressbar > trough" - no longer
  applies to it and the part is drawn with nothing. }
function Gtk4StyleStatePush(AContext: PGtkStyleContext; AState: TGtkStateFlags): TGtkStateFlags;
begin
  Result := gtk_style_context_get_state(AContext);
  gtk_style_context_set_state(AContext,
    AState + (Result * [GTK_STATE_FLAG_DIR_LTR, GTK_STATE_FLAG_DIR_RTL]));
end;

procedure Gtk4StyleStatePop(AContext: PGtkStyleContext; AOldState: TGtkStateFlags);
begin
  gtk_style_context_set_state(AContext, AOldState);
end;

{ The indicator child of the style check button or radio button (CSS node
  "check" or "radio") and the side of its box. The measured size has the
  margin of the node in it; the box has not. }
function Gtk4CheckIndicatorNode(ARadio: Boolean; out ASize: Integer): PGtkWidget;
var
  AButton: PGtkWidget;
  AContext: PGtkStyleContext;
  AMin, ANat: gint;
  AMargin: TGtkBorder;
begin
  Result := nil;
  ASize := 0;
  if ARadio then
    AButton := GetStyleWidget(lgsRadiobutton)
  else
    AButton := GetStyleWidget(lgsCheckbox);
  if AButton = nil then exit;
  Result := gtk4_widget_get_first_child(AButton);
  if Result = nil then exit;
  AContext := gtk_widget_get_style_context(Result);
  if AContext = nil then
  begin
    Result := nil;
    exit;
  end;
  AMin := 0;
  ANat := 0;
  gtk4_widget_measure(Result, GTK_ORIENTATION_HORIZONTAL, -1, @AMin, @ANat, nil, nil);
  FillChar(AMargin{%H-}, SizeOf(AMargin), 0);
  gtk_style_context_get_margin(AContext, @AMargin);
  ASize := ANat - AMargin.left - AMargin.right;
  if ASize <= 0 then
    ASize := 14;
end;

function Gtk4CheckIndicatorSize(ARadio: Boolean): Integer;
begin
  if Gtk4CheckIndicatorNode(ARadio, Result) = nil then
    Result := 14;
end;

{ The box of a check box or radio button, as the theme draws it: GTK 4 draws
  it from the style of the indicator child of the check button, not from the
  button itself - gtk_render_check on the context of the button draws
  nothing. Drawn in its natural size, centred in R (smaller if R is). False
  when there is nothing to draw with. }
function Gtk4RenderCheckIndicator(cr: Pcairo_t; const R: TRect; ARadio: Boolean;
  AState: TGtkStateFlags): Boolean;
var
  AIndicator: PGtkWidget;
  AContext: PGtkStyleContext;
  ASize, AMarkW, AMarkH, ALeft, ATop: Integer;
  X, Y: Double;
  AOld: TGtkStateFlags;
  ABorder, APadding: TGtkBorder;
begin
  Result := False;
  if cr = nil then exit;
  AIndicator := Gtk4CheckIndicatorNode(ARadio, ASize);
  if AIndicator = nil then exit;
  ASize := Min(ASize, Min(R.Right - R.Left, R.Bottom - R.Top));
  if ASize <= 0 then exit;
  AContext := gtk_widget_get_style_context(AIndicator);
  AOld := Gtk4StyleStatePush(AContext, AState);
  X := R.Left + (R.Right - R.Left - ASize) div 2;
  Y := R.Top + (R.Bottom - R.Top - ASize) div 2;
  gtk_render_background(AContext, cr, X, Y, ASize, ASize);
  gtk_render_frame(AContext, cr, X, Y, ASize, ASize);
  { the mark goes inside border and padding, as GTK draws it
    (gtkbuiltinicon.c draws into the content size of the widget) }
  FillChar(ABorder{%H-}, SizeOf(ABorder), 0);
  FillChar(APadding{%H-}, SizeOf(APadding), 0);
  gtk_style_context_get_border(AContext, @ABorder);
  gtk_style_context_get_padding(AContext, @APadding);
  ALeft := Max(0, ABorder.left + APadding.left);
  ATop := Max(0, ABorder.top + APadding.top);
  AMarkW := ASize - ALeft - Max(0, ABorder.right + APadding.right);
  AMarkH := ASize - ATop - Max(0, ABorder.bottom + APadding.bottom);
  if (AMarkW > 0) and (AMarkH > 0) then
  begin
    X := X + ALeft;
    Y := Y + ATop;
    if ARadio then
      gtk_render_option(AContext, cr, X, Y, AMarkW, AMarkH)
    else
      gtk_render_check(AContext, cr, X, Y, AMarkW, AMarkH);
  end;
  Gtk4StyleStatePop(AContext, AOld);
  Result := True;
end;

{ AWidget or the first widget below it whose CSS node has this name
  (depth first): the parts of a GTK 4 widget - trough, slider, progress,
  tab - are child widgets with a style of their own. }
function Gtk4FindCssNode(AWidget: PGtkWidget; AName: PChar): PGtkWidget;
var
  AChild: PGtkWidget;
  ANodeName: Pgchar;
begin
  Result := nil;
  if AWidget = nil then exit;
  ANodeName := gtk4_widget_get_css_name(AWidget);
  if (ANodeName <> nil) and (StrComp(ANodeName, AName) = 0) then
    exit(AWidget);
  AChild := gtk4_widget_get_first_child(AWidget);
  while AChild <> nil do
  begin
    Result := Gtk4FindCssNode(AChild, AName);
    if Result <> nil then exit;
    AChild := gtk4_widget_get_next_sibling(AChild);
  end;
end;

{ Background and/or frame of the style of a widget in a state. False when
  there is no widget. }
function Gtk4RenderStyleNode(cr: Pcairo_t; AWidget: PGtkWidget; const R: TRect;
  AState: TGtkStateFlags; ABackground, AFrame: Boolean): Boolean;
var
  AContext: PGtkStyleContext;
  AOld: TGtkStateFlags;
begin
  Result := False;
  if (cr = nil) or (AWidget = nil) then exit;
  AContext := gtk_widget_get_style_context(AWidget);
  if AContext = nil then exit;
  Result := True;
  if (R.Right <= R.Left) or (R.Bottom <= R.Top) then exit;
  AOld := Gtk4StyleStatePush(AContext, AState);
  if ABackground then
    gtk_render_background(AContext, cr, R.Left, R.Top, R.Right - R.Left, R.Bottom - R.Top);
  if AFrame then
    gtk_render_frame(AContext, cr, R.Left, R.Top, R.Right - R.Left, R.Bottom - R.Top);
  Gtk4StyleStatePop(AContext, AOld);
end;

{ The text colour of the style of a widget in a state }
function Gtk4StyleNodeColor(AWidget: PGtkWidget; AState: TGtkStateFlags;
  ADefault: TColor): TColor;
var
  AContext: PGtkStyleContext;
  ARGBA: TGdkRGBA;
  AOld: TGtkStateFlags;
begin
  Result := ADefault;
  if AWidget = nil then exit;
  AContext := gtk_widget_get_style_context(AWidget);
  if AContext = nil then exit;
  AOld := Gtk4StyleStatePush(AContext, AState);
  gtk_style_context_get_color(AContext, @ARGBA);
  Gtk4StyleStatePop(AContext, AOld);
  Result := TGdkRGBAToTColor(ARGBA) and $00FFFFFF;
end;

{ A named colour of the theme ("borders", "theme_bg_color", ...) }
function Gtk4ThemeNamedColor(AName: PChar; ADefault: TColor): TColor;
var
  AWidget: PGtkWidget;
  AContext: PGtkStyleContext;
  ARGBA: TGdkRGBA;
begin
  Result := ADefault;
  AWidget := GetStyleWidget(lgsButton);
  if AWidget = nil then exit;
  AContext := gtk_widget_get_style_context(AWidget);
  if AContext = nil then exit;
  if gtk_style_context_lookup_color(AContext, AName, @ARGBA) then
    Result := TGdkRGBAToTColor(ARGBA) and $00FFFFFF;
end;

{ The grip of a splitter or a tool bar band: a line of dots in the middle of
  R, one above the other (AColumn) or side by side. GTK 4 has no grip of its
  own to take from the theme. }
procedure Gtk4RenderGripDots(cr: Pcairo_t; const R: TRect; AColumn: Boolean;
  AColor: TColor);
const
  DotSize = 2;
  DotPitch = 4;
  MaxDots = 5;
var
  ACount, ALen, i, X, Y: Integer;
begin
  if cr = nil then exit;
  if (R.Right - R.Left < DotSize) or (R.Bottom - R.Top < DotSize) then exit;
  if AColumn then
    ALen := R.Bottom - R.Top
  else
    ALen := R.Right - R.Left;
  ACount := Min(MaxDots, (ALen + DotPitch - DotSize) div DotPitch);
  if ACount < 1 then exit;
  ALen := (ACount - 1) * DotPitch + DotSize;
  cairo_save(cr);
  Gtk4SetCairoColor(cr, AColor);
  cairo_new_path(cr);
  for i := 0 to ACount - 1 do
  begin
    if AColumn then
    begin
      X := R.Left + (R.Right - R.Left - DotSize) div 2;
      Y := R.Top + (R.Bottom - R.Top - ALen) div 2 + i * DotPitch;
    end else
    begin
      X := R.Left + (R.Right - R.Left - ALen) div 2 + i * DotPitch;
      Y := R.Top + (R.Bottom - R.Top - DotSize) div 2;
    end;
    cairo_rectangle(cr, X, Y, DotSize, DotSize);
  end;
  cairo_fill(cr);
  cairo_restore(cr);
end;

{ The sign of a title bar button in the middle of R. AKind: 0 close,
  1 minimize, 2 maximize, 3 restore. }
procedure Gtk4RenderCaptionGlyph(cr: Pcairo_t; const R: TRect; AKind: Integer;
  AColor: TColor);
var
  S, D: Integer;
  X0, Y0, X1, Y1: Double;
begin
  if cr = nil then exit;
  S := Min(R.Right - R.Left, R.Bottom - R.Top) - 2;
  if S > 9 then S := 9;
  if S < 3 then exit;
  { whole pixels, the stroke of one pixel through their middle }
  X0 := R.Left + (R.Right - R.Left - S) div 2 + 0.5;
  Y0 := R.Top + (R.Bottom - R.Top - S) div 2 + 0.5;
  X1 := X0 + S - 1;
  Y1 := Y0 + S - 1;
  cairo_save(cr);
  Gtk4SetCairoColor(cr, AColor);
  cairo_set_line_width(cr, 1);
  cairo_new_path(cr);
  case AKind of
    0:
      begin
        cairo_set_line_width(cr, 1.4);
        cairo_move_to(cr, X0, Y0); cairo_line_to(cr, X1, Y1);
        cairo_move_to(cr, X1, Y0); cairo_line_to(cr, X0, Y1);
      end;
    1:
      begin
        cairo_move_to(cr, X0, Y1); cairo_line_to(cr, X1, Y1);
      end;
    2:
      cairo_rectangle(cr, X0, Y0, X1 - X0, Y1 - Y0);
  else
    begin
      D := S div 4;
      if D < 1 then D := 1;
      cairo_rectangle(cr, X0, Y0 + D, X1 - X0 - D, Y1 - Y0 - D);
      cairo_move_to(cr, X0 + D, Y0 + D); cairo_line_to(cr, X0 + D, Y0);
      cairo_line_to(cr, X1, Y0); cairo_line_to(cr, X1, Y1 - D);
      cairo_line_to(cr, X1 - D, Y1 - D);
    end;
  end;
  cairo_stroke(cr);
  cairo_restore(cr);
end;

{ A filled triangle in the middle of R. ADirection: 0 up, 1 right, 2 down,
  3 left. gtk_render_arrow draws the icon of a style context, which the
  contexts at hand here do not have. The base of the triangle is twice its
  height, at most 10, and no more than R has room for. }
procedure Gtk4RenderArrowGlyph(cr: Pcairo_t; const R: TRect; ADirection: Integer;
  AColor: TColor);
var
  CX, CY, S, H: Double;
  AW, AH: Integer;
begin
  if cr = nil then exit;
  AW := R.Right - R.Left;
  AH := R.Bottom - R.Top;
  if (AW <= 0) or (AH <= 0) then exit;
  if ADirection in [0, 2] then
    S := Min(AW div 2, AH)
  else
    S := Min(AH div 2, AW);
  if S > 5 then S := 5;
  if S < 1 then exit;
  H := S / 2;
  CX := (R.Left + R.Right) / 2;
  CY := (R.Top + R.Bottom) / 2;
  cairo_save(cr);
  Gtk4SetCairoColor(cr, AColor);
  cairo_new_path(cr);
  case ADirection of
    0: begin cairo_move_to(cr, CX - S, CY + H); cairo_line_to(cr, CX + S, CY + H); cairo_line_to(cr, CX, CY - H); end;
    1: begin cairo_move_to(cr, CX - H, CY - S); cairo_line_to(cr, CX - H, CY + S); cairo_line_to(cr, CX + H, CY); end;
    3: begin cairo_move_to(cr, CX + H, CY - S); cairo_line_to(cr, CX + H, CY + S); cairo_line_to(cr, CX - H, CY); end;
  else
    begin cairo_move_to(cr, CX - S, CY - H); cairo_line_to(cr, CX + S, CY - H); cairo_line_to(cr, CX, CY + H); end;
  end;
  cairo_close_path(cr);
  cairo_fill(cr);
  cairo_restore(cr);
end;

procedure FreeStyleObject(var StyleObject : PStyleObject);
// internal function to dispose a styleobject
// it does *not* remove it from the style lists
begin
  if StyleObject <> nil then
  begin
    if (StyleObject^.Owner <> nil) and Gtk4IsObject(StyleObject^.Owner) then
    begin
      // GTK owns the reference to top level widgets created by application,
      // so they cannot be destroyed by unreferencing.
      { GTK4: gtk_widget_destroy removed. Use g_object_unref. }
      g_object_unref(StyleObject^.Owner);
    end;
    Dispose(StyleObject);
    StyleObject := nil;
  end;
end;

procedure ReleaseAllStyles;
var
  StyleObject: PStyleObject;
  lgs: TLazGtkStyle;
  i: Integer;
begin
  if Styles = nil then
    exit;
  for i:=Styles.Count-1 downto 0 do
  begin
    StyleObject := PStyleObject(Styles.Objects[i]);
    FreeStyleObject(StyleObject);
  end;
  Styles.Clear;
  for lgs:=Low(TLazGtkStyle) to High(TLazGtkStyle) do
    StandardStyles[lgs]:=nil;
end;

{------------------------------------------------------------------------------
  procedure: SetWindowCursor
  Params:  AWindow : PGDkWindow, ACursor: PGdkCursor, ASetDefault: Boolean
  Returns: Nothing

  Sets the cursor for a window.
  Tries to avoid messing with the cursors of implicitly created
  child windows (e.g. headers in TListView) with the following logic:
  - If Cursor <> nil, saves the old cursor (if not already done or ASetDefault = true)
    before setting the new one.
  - If Cursor = nil, restores the old cursor (if not already done).
  ------------------------------------------------------------------------------}
{ GTK4: gdk_window_set_cursor, gdk_window_get_cursor, gdk_window_get_children removed.
  Cursor handling in GTK4 uses gtk_widget_set_cursor.
  Stubbed for Phase 1. }
procedure SetWindowCursor(AWindow: PGdkWindow; ACursor: HCursor;
  ARecursive: Boolean; ASetDefault: Boolean);
begin
  { GTK4: GdkWindow cursor API removed. Per-widget cursors are set
    via TGtk4Widget.SetCursor using gtk_widget_set_cursor. }
  if AWindow=nil then ;
  if ACursor=0 then ;
  if ARecursive then ;
  if ASetDefault then ;
end;

{ The global cursor (Screen.Cursor, the drag cursors) has to win over the
  cursors of the single widgets, as QApplication's override cursor does. GTK4
  has nothing of the kind: the cursor shown is the one of the widget under the
  pointer, or of its nearest ancestor that has one - and every LCL control
  sets one. So while a global cursor is set, every widget that has a cursor
  of its own shows the global one instead and its own cursor is kept in the
  widget's data, to be put back afterwards. }
const
  Gtk4OvrCursorFlag = 'lcl-ovr-cursor-set';
  Gtk4OvrCursorSaved = 'lcl-ovr-cursor';
  Gtk4OvrCursorHandler = 'lcl-ovr-cursor-hid';
var
  Gtk4OverrideCursor: PGdkCursor = nil;

procedure Gtk4OvrCursorKeep(AWidget: PGtkWidget; ACursor: PGdkCursor); forward;

{ GtkText and GtkTextView put their "text" cursor back on every state change
  (the pointer entering is one): what a widget sets while the global cursor
  is shown becomes its kept cursor }
procedure Gtk4OvrCursorNotify(AObject: PGObject; {%H-}APSpec: PGParamSpec; {%H-}AData: gpointer); cdecl;
var
  Now: PGdkCursor;
begin
  if Gtk4OverrideCursor = nil then exit;
  Now := gtk4_widget_get_cursor(PGtkWidget(AObject));
  if Now = Gtk4OverrideCursor then exit;
  Gtk4OvrCursorKeep(PGtkWidget(AObject), Now);
  gtk4_widget_set_cursor(PGtkWidget(AObject), Gtk4OverrideCursor);
end;

procedure Gtk4OvrCursorUnref(Data: gpointer); cdecl;
begin
  if Data <> nil then
    g_object_unref(Data);
end;

procedure Gtk4OvrCursorKeep(AWidget: PGtkWidget; ACursor: PGdkCursor);
begin
  if ACursor <> nil then
    g_object_ref(PGObject(ACursor));
  g_object_set_data_full(PGObject(AWidget), Gtk4OvrCursorSaved, ACursor, @Gtk4OvrCursorUnref);
  g_object_set_data(PGObject(AWidget), Gtk4OvrCursorFlag, {%H-}Pointer(1));
  if g_object_get_data(PGObject(AWidget), Gtk4OvrCursorHandler) = nil then
    g_object_set_data(PGObject(AWidget), Gtk4OvrCursorHandler,
      {%H-}Pointer(PtrUInt(g_signal_connect_data(AWidget, 'notify::cursor',
        TGCallback(@Gtk4OvrCursorNotify), nil, nil, G_CONNECT_DEFAULT))));
end;

{ what TGtk4Widget.SetCursor calls: while a global cursor is shown the new
  cursor only replaces the kept one }
procedure Gtk4SetWidgetCursor(AWidget: PGtkWidget; ACursor: PGdkCursor);
begin
  if AWidget = nil then exit;
  if Gtk4OverrideCursor <> nil then
  begin
    Gtk4OvrCursorKeep(AWidget, ACursor);
    gtk4_widget_set_cursor(AWidget, Gtk4OverrideCursor);
  end
  else
    gtk4_widget_set_cursor(AWidget, ACursor);
end;

procedure Gtk4OvrCursorWalk(AWidget: PGtkWidget; AIsToplevel: Boolean);
var
  Child, Next: PGtkWidget;
  Own: PGdkCursor;
begin
  if Gtk4OverrideCursor <> nil then
  begin
    if g_object_get_data(PGObject(AWidget), Gtk4OvrCursorFlag) = nil then
    begin
      Own := gtk4_widget_get_cursor(AWidget);
      if (Own <> nil) or AIsToplevel then
        Gtk4OvrCursorKeep(AWidget, Own);
    end;
    if g_object_get_data(PGObject(AWidget), Gtk4OvrCursorFlag) <> nil then
      gtk4_widget_set_cursor(AWidget, Gtk4OverrideCursor);
  end
  else if g_object_get_data(PGObject(AWidget), Gtk4OvrCursorFlag) <> nil then
  begin
    if g_object_get_data(PGObject(AWidget), Gtk4OvrCursorHandler) <> nil then
    begin
      g_signal_handler_disconnect(PGObject(AWidget),
        {%H-}PtrUInt(g_object_get_data(PGObject(AWidget), Gtk4OvrCursorHandler)));
      g_object_set_data(PGObject(AWidget), Gtk4OvrCursorHandler, nil);
    end;
    gtk4_widget_set_cursor(AWidget, PGdkCursor(g_object_get_data(PGObject(AWidget), Gtk4OvrCursorSaved)));
    g_object_set_data(PGObject(AWidget), Gtk4OvrCursorSaved, nil);
    g_object_set_data(PGObject(AWidget), Gtk4OvrCursorFlag, nil);
  end;
  Child := gtk4_widget_get_first_child(AWidget);
  while Child <> nil do
  begin
    Next := gtk4_widget_get_next_sibling(Child);
    Gtk4OvrCursorWalk(Child, False);
    Child := Next;
  end;
end;

procedure SetGlobalCursor(Cursor: HCURSOR);
var
  AList, AItem: PGList;
  Display: PGdkDisplay;
begin
  { kept with a reference: the LCL may free the cursor (Screen.Cursors[i] := x)
    while it is still the global one }
  if Cursor <> 0 then
    g_object_ref(PGObject({%H-}PGdkCursor(Cursor)));
  if Gtk4OverrideCursor <> nil then
    g_object_unref(PGObject(Gtk4OverrideCursor));
  Gtk4OverrideCursor := {%H-}PGdkCursor(Cursor);
  AList := gtk_window_list_toplevels;
  AItem := AList;
  while AItem <> nil do
  begin
    if AItem^.Data <> nil then
      Gtk4OvrCursorWalk(PGtkWidget(AItem^.Data), True);
    AItem := AItem^.Next;
  end;
  g_list_free(AList);
  { a wait cursor is usually set right before a long piece of work that does
    not return to the main loop: send it to the display now }
  Display := gdk_display_get_default;
  if Display <> nil then
    gdk_display_flush(Display);
end;

{ ------------------------------------------------------------------------------
  Per-GType visual overflow cache
  GTK4 CSS effects (box-shadow etc.) extend outside widget allocation bounds.
  We cache the measured overflow per GType so each widget type is measured once.
  ------------------------------------------------------------------------------}

function GetGTypeOverflow(AType: GType; out ATop, ABottom, ALeft, ARight: Integer): Boolean;
var
  i: Integer;
begin
  for i := 0 to GTypeOverflowCacheCount - 1 do
    if GTypeOverflowCache[i].WidgetGType = AType then
    begin
      ATop := GTypeOverflowCache[i].Top;
      ABottom := GTypeOverflowCache[i].Bottom;
      ALeft := GTypeOverflowCache[i].Left;
      ARight := GTypeOverflowCache[i].Right;
      Result := True;
      Exit;
    end;
  ATop := 0;
  ABottom := 0;
  ALeft := 0;
  ARight := 0;
  Result := False;
end;

procedure SetGTypeOverflow(AType: GType; ATop, ABottom, ALeft, ARight: Integer);
var
  i: Integer;
begin
  { Update existing entry if present }
  for i := 0 to GTypeOverflowCacheCount - 1 do
    if GTypeOverflowCache[i].WidgetGType = AType then
    begin
      GTypeOverflowCache[i].Top := ATop;
      GTypeOverflowCache[i].Bottom := ABottom;
      GTypeOverflowCache[i].Left := ALeft;
      GTypeOverflowCache[i].Right := ARight;
      Exit;
    end;
  { Append new entry }
  if GTypeOverflowCacheCount >= Length(GTypeOverflowCache) then
    SetLength(GTypeOverflowCache, GTypeOverflowCacheCount + 16);
  GTypeOverflowCache[GTypeOverflowCacheCount].WidgetGType := AType;
  GTypeOverflowCache[GTypeOverflowCacheCount].Top := ATop;
  GTypeOverflowCache[GTypeOverflowCacheCount].Bottom := ABottom;
  GTypeOverflowCache[GTypeOverflowCacheCount].Left := ALeft;
  GTypeOverflowCache[GTypeOverflowCacheCount].Right := ARight;
  Inc(GTypeOverflowCacheCount);
end;

procedure ClearGTypeOverflowCache;
begin
  GTypeOverflowCache := nil;
  GTypeOverflowCacheCount := 0;
end;

end.
