{
 *****************************************************************************
 *                               gtk4themes.pas                              *
 *                               --------------                              *
 *                                                                           *
 *****************************************************************************

 *****************************************************************************
  This file is part of the Lazarus Component Library (LCL)

  See the file COPYING.modifiedLGPL.txt, included in this distribution,
  for details about the license.
 *****************************************************************************
}
unit gtk4themes;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, Math,
  // LCL
  LCLType, LCLProc, Graphics, InterfaceBase, Themes, TmSchema,
  // GTK4
  LazGtk4, LazGlib2, LazCairo1,
  gtk4objects, gtk4procs;

type

  { TGtk4ThemeServices }

  TGtk4ThemeServices = class(TThemeServices)
  private
    function GetGtkStateFlags(Details: TThemedElementDetails): TGtkStateFlags;
  protected
    function InitThemes: Boolean; override;
    function UseThemes: Boolean; override;
    function ThemedControlsEnabled: Boolean; override;
  public
    procedure DrawElement(DC: HDC; Details: TThemedElementDetails;
      const R: TRect; ClipRect: PRect = nil); override;
    function GetDetailSizeForPPI(Details: TThemedElementDetails;
      PPI: Integer): TSize; override;
    function ContentRect(DC: HDC; Details: TThemedElementDetails;
      BoundingRect: TRect): TRect; override;
    function HasTransparentParts(Details: TThemedElementDetails): Boolean; override;
    function GetOption(AOption: TThemeOption): Integer; override;
    procedure DrawText(DC: HDC; Details: TThemedElementDetails;
      const S: String; R: TRect; Flags, Flags2: Cardinal); override;
  end;

implementation

{ TGtk4ThemeServices }

function TGtk4ThemeServices.InitThemes: Boolean;
begin
  Result := True;
end;

function TGtk4ThemeServices.UseThemes: Boolean;
begin
  Result := True;
end;

function TGtk4ThemeServices.ThemedControlsEnabled: Boolean;
begin
  Result := True;
end;

function TGtk4ThemeServices.GetGtkStateFlags(
  Details: TThemedElementDetails): TGtkStateFlags;
begin
  Result := [];
  case Details.Element of
    teButton:
      case Details.Part of
        BP_PUSHBUTTON:
          case Details.State of
            PBS_HOT: Include(Result, GTK_STATE_FLAG_PRELIGHT);
            PBS_PRESSED: Include(Result, GTK_STATE_FLAG_ACTIVE);
            PBS_DISABLED: Include(Result, GTK_STATE_FLAG_INSENSITIVE);
          end;
        BP_RADIOBUTTON:
          begin
            case Details.State of
              RBS_UNCHECKEDHOT, RBS_CHECKEDHOT:
                Include(Result, GTK_STATE_FLAG_PRELIGHT);
              RBS_UNCHECKEDPRESSED, RBS_CHECKEDPRESSED:
                Include(Result, GTK_STATE_FLAG_ACTIVE);
              RBS_UNCHECKEDDISABLED, RBS_CHECKEDDISABLED:
                Include(Result, GTK_STATE_FLAG_INSENSITIVE);
            end;
            if Details.State >= RBS_CHECKEDNORMAL then
              Include(Result, GTK_STATE_FLAG_CHECKED);
          end;
        BP_GROUPBOX:
          if Details.State = GBS_DISABLED then
            Include(Result, GTK_STATE_FLAG_INSENSITIVE);
        BP_CHECKBOX:
          begin
            case Details.State of
              CBS_UNCHECKEDHOT, CBS_CHECKEDHOT, CBS_MIXEDHOT:
                Include(Result, GTK_STATE_FLAG_PRELIGHT);
              CBS_UNCHECKEDPRESSED, CBS_CHECKEDPRESSED, CBS_MIXEDPRESSED:
                Include(Result, GTK_STATE_FLAG_ACTIVE);
              CBS_UNCHECKEDDISABLED, CBS_CHECKEDDISABLED, CBS_MIXEDDISABLED:
                Include(Result, GTK_STATE_FLAG_INSENSITIVE);
            end;
            if (Details.State >= CBS_CHECKEDNORMAL) and
               (Details.State <= CBS_CHECKEDDISABLED) then
              Include(Result, GTK_STATE_FLAG_CHECKED)
            else if Details.State >= CBS_MIXEDNORMAL then
              Include(Result, GTK_STATE_FLAG_INCONSISTENT);
          end;
      end;
    teTreeView:
      case Details.Part of
        TVP_GLYPH, TVP_HOTGLYPH:
          begin
            if Details.Part = TVP_HOTGLYPH then
              Include(Result, GTK_STATE_FLAG_PRELIGHT);
            if Details.State <> GLPS_CLOSED then
              Include(Result, GTK_STATE_FLAG_CHECKED);
          end;
        TVP_TREEITEM:
          case Details.State of
            TREIS_HOT:
              Include(Result, GTK_STATE_FLAG_PRELIGHT);
            TREIS_SELECTED:
              begin
                Include(Result, GTK_STATE_FLAG_SELECTED);
                Include(Result, GTK_STATE_FLAG_FOCUSED);
              end;
            TREIS_DISABLED:
              Include(Result, GTK_STATE_FLAG_INSENSITIVE);
            TREIS_SELECTEDNOTFOCUS:
              Include(Result, GTK_STATE_FLAG_SELECTED);
            TREIS_HOTSELECTED:
              begin
                Include(Result, GTK_STATE_FLAG_SELECTED);
                Include(Result, GTK_STATE_FLAG_PRELIGHT);
              end;
          end;
      end;
    teToolBar:
      begin
        if IsPushed(Details) or IsChecked(Details) then
          Include(Result, GTK_STATE_FLAG_ACTIVE)
        else if IsHot(Details) then
          Include(Result, GTK_STATE_FLAG_PRELIGHT);
        if IsDisabled(Details) then
          Include(Result, GTK_STATE_FLAG_INSENSITIVE);
      end;
    teHeader:
      begin
        if IsPushed(Details) then
          Include(Result, GTK_STATE_FLAG_ACTIVE)
        else if IsHot(Details) then
          Include(Result, GTK_STATE_FLAG_PRELIGHT);
      end;
    teComboBox, teSpin:
      { normal, hot, pressed, disabled }
      case Details.State of
        2: Include(Result, GTK_STATE_FLAG_PRELIGHT);
        3: Include(Result, GTK_STATE_FLAG_ACTIVE);
        4: Include(Result, GTK_STATE_FLAG_INSENSITIVE);
      end;
    teEdit:
      case Details.State of
        ETS_HOT: Include(Result, GTK_STATE_FLAG_PRELIGHT);
        ETS_DISABLED: Include(Result, GTK_STATE_FLAG_INSENSITIVE);
        ETS_FOCUSED: Include(Result, GTK_STATE_FLAG_FOCUSED);
      end;
    teScrollBar:
      if Details.Part = SBP_ARROWBTN then
      begin
        { four states for each of up, down, left, right; then the four
          "hover" states - the pointer is over another part of the scroll
          bar - which are drawn as normal, like SCRBS_HOVER below }
        if Details.State <= ABS_RIGHTDISABLED then
          case (Details.State - 1) mod 4 of
            1: Include(Result, GTK_STATE_FLAG_PRELIGHT);
            2: Include(Result, GTK_STATE_FLAG_ACTIVE);
            3: Include(Result, GTK_STATE_FLAG_INSENSITIVE);
          end;
      end else
        case Details.State of
          SCRBS_HOT: Include(Result, GTK_STATE_FLAG_PRELIGHT);
          SCRBS_PRESSED:
            begin
              { the theme has the pressed slider as ":hover:active" }
              Include(Result, GTK_STATE_FLAG_PRELIGHT);
              Include(Result, GTK_STATE_FLAG_ACTIVE);
            end;
          SCRBS_DISABLED: Include(Result, GTK_STATE_FLAG_INSENSITIVE);
        end;
    teTrackBar:
      if Details.Part in [TKP_THUMB, TKP_THUMBBOTTOM, TKP_THUMBTOP,
        TKP_THUMBVERT, TKP_THUMBLEFT, TKP_THUMBRIGHT] then
        case Details.State of
          TUS_HOT: Include(Result, GTK_STATE_FLAG_PRELIGHT);
          TUS_PRESSED: Include(Result, GTK_STATE_FLAG_ACTIVE);
          TUS_FOCUSED: Include(Result, GTK_STATE_FLAG_FOCUSED);
          TUS_DISABLED: Include(Result, GTK_STATE_FLAG_INSENSITIVE);
        end;
    teListView:
      case Details.State of
        LISS_HOT: Include(Result, GTK_STATE_FLAG_PRELIGHT);
        LISS_SELECTED:
          begin
            Include(Result, GTK_STATE_FLAG_SELECTED);
            Include(Result, GTK_STATE_FLAG_FOCUSED);
          end;
        LISS_DISABLED: Include(Result, GTK_STATE_FLAG_INSENSITIVE);
        LISS_SELECTEDNOTFOCUS: Include(Result, GTK_STATE_FLAG_SELECTED);
        LISS_HOTSELECTED:
          begin
            Include(Result, GTK_STATE_FLAG_SELECTED);
            Include(Result, GTK_STATE_FLAG_PRELIGHT);
          end;
      end;
    teTab:
      if Details.Part in [TABP_TABITEM..TABP_TOPTABITEMBOTHEDGE] then
        case Details.State of
          TIS_HOT: Include(Result, GTK_STATE_FLAG_PRELIGHT);
          TIS_SELECTED: Include(Result, GTK_STATE_FLAG_CHECKED);
          TIS_DISABLED: Include(Result, GTK_STATE_FLAG_INSENSITIVE);
          TIS_FOCUSED:
            begin
              Include(Result, GTK_STATE_FLAG_CHECKED);
              Include(Result, GTK_STATE_FLAG_FOCUSED);
            end;
        end;
    teWindow:
      if Details.Part in [WP_CAPTION..WP_SMALLFRAMEBOTTOM] then
      begin
        { active, inactive, disabled }
        if Details.State <> CS_ACTIVE then
          Include(Result, GTK_STATE_FLAG_BACKDROP);
      end else
        { normal, hot, pushed, disabled, inactive }
        case Details.State of
          2: Include(Result, GTK_STATE_FLAG_PRELIGHT);
          3: Include(Result, GTK_STATE_FLAG_ACTIVE);
          4: Include(Result, GTK_STATE_FLAG_INSENSITIVE);
          5: Include(Result, GTK_STATE_FLAG_BACKDROP);
        end;
  end;
end;

{ The text of an element on a device context: with the font and the colour
  the device context has, on what is already drawn there (the element itself
  is drawn with DrawElement). The base class leaves this to the widgetset. }
procedure TGtk4ThemeServices.DrawText(DC: HDC; Details: TThemedElementDetails;
  const S: String; R: TRect; Flags, Flags2: Cardinal);
var
  AOldMode: Integer;
begin
  if (DC = 0) or not (TObject(DC) is TGtk4DeviceContext) then exit;
  if S = '' then exit;
  AOldMode := WidgetSet.SetBkMode(DC, TRANSPARENT);
  try
    WidgetSet.DrawText(DC, PChar(S), Length(S), R, Flags);
  finally
    WidgetSet.SetBkMode(DC, AOldMode);
  end;
end;

procedure TGtk4ThemeServices.DrawElement(DC: HDC;
  Details: TThemedElementDetails; const R: TRect; ClipRect: PRect);
var
  DevCtx: TGtk4DeviceContext;
  pcr: Pcairo_t;
  w: PGtkWidget;
  Context: PGtkStyleContext;
  StateFlags: TGtkStateFlags;
  ARect: TRect;
  x, y, dw, dh: Double;
  GlyphDir: Integer;
begin
  if (DC = 0) or not (TObject(DC) is TGtk4DeviceContext) then
  begin
    inherited;
    exit;
  end;

  DevCtx := TGtk4DeviceContext(DC);
  pcr := DevCtx.pcr;
  if pcr = nil then
  begin
    inherited;
    exit;
  end;

  ARect := R;
  x := ARect.Left;
  y := ARect.Top;
  dw := ARect.Right - ARect.Left;
  dh := ARect.Bottom - ARect.Top;
  StateFlags := GetGtkStateFlags(Details);

  case Details.Element of
    teTreeView:
      case Details.Part of
        TVP_GLYPH, TVP_HOTGLYPH:
          begin
            w := GetStyleWidget(lgsTreeView);
            if w = nil then begin inherited; exit; end;
            Context := w^.get_style_context;
            gtk_style_context_save(Context);
            gtk_style_context_add_class(Context, 'expander');
            gtk_style_context_set_state(Context, StateFlags);
            gtk_render_expander(Context, pcr, x, y, dw, dh);
            gtk_style_context_restore(Context);
          end;
        TVP_TREEITEM:
          begin
            w := GetStyleWidget(lgsTreeView);
            if w = nil then begin inherited; exit; end;
            Context := w^.get_style_context;
            gtk_style_context_save(Context);
            gtk_style_context_set_state(Context, StateFlags);
            gtk_render_background(Context, pcr, x, y, dw, dh);
            if Details.State in [TREIS_SELECTED, TREIS_HOTSELECTED,
                                 TREIS_SELECTEDNOTFOCUS] then
              gtk_render_focus(Context, pcr, x, y, dw, dh);
            gtk_style_context_restore(Context);
          end;
      else
        inherited;
      end;

    teButton:
      case Details.Part of
        BP_CHECKBOX:
          begin
            { the box is the indicator node of the check button, not the
              button: see Gtk4RenderCheckIndicator }
            if not Gtk4RenderCheckIndicator(pcr, ARect, False, StateFlags) then
              inherited;
          end;
        BP_RADIOBUTTON:
          begin
            if not Gtk4RenderCheckIndicator(pcr, ARect, True, StateFlags) then
              inherited;
          end;
        BP_PUSHBUTTON:
          begin
            w := GetStyleWidget(lgsButton);
            if w = nil then begin inherited; exit; end;
            Context := w^.get_style_context;
            gtk_style_context_save(Context);
            gtk_style_context_set_state(Context, StateFlags);
            gtk_render_background(Context, pcr, x, y, dw, dh);
            gtk_render_frame(Context, pcr, x, y, dw, dh);
            gtk_style_context_restore(Context);
          end;
        BP_GROUPBOX:
          { only the frame: the base class would draw a whole push button
            over the content of the group }
          if not Gtk4RenderStyleNode(pcr, GetStyleWidget(lgsGroupBox), ARect,
            StateFlags, False, True) then
            inherited;
      else
        inherited;
      end;

    teComboBox:
      if Details.Part = CP_DROPDOWNBUTTON then
      begin
        w := GetStyleWidget(lgsButton);
        if not Gtk4RenderStyleNode(pcr, w, ARect, StateFlags, True, True) then
        begin inherited; exit; end;
        Gtk4RenderArrowGlyph(pcr, ARect, 2, Gtk4StyleNodeColor(w, StateFlags, clBtnText));
      end
      else
        inherited;

    teSpin:
      if Details.Part in [SPNP_UP, SPNP_DOWN, SPNP_UPHORZ, SPNP_DOWNHORZ] then
      begin
        w := GetStyleWidget(lgsButton);
        if not Gtk4RenderStyleNode(pcr, w, ARect, StateFlags, True, True) then
        begin inherited; exit; end;
        case Details.Part of
          SPNP_UP: GlyphDir := 0;
          SPNP_DOWN: GlyphDir := 2;
          SPNP_UPHORZ: GlyphDir := 1;
        else
          GlyphDir := 3;
        end;
        Gtk4RenderArrowGlyph(pcr, ARect, GlyphDir, Gtk4StyleNodeColor(w, StateFlags, clBtnText));
      end
      else
        inherited;

    teEdit:
      if Details.Part = EP_EDITTEXT then
      begin
        if not Gtk4RenderStyleNode(pcr, GetStyleWidgetWithName('entry'), ARect,
          StateFlags, True, True) then
          inherited;
      end
      else
        inherited;

    teProgress:
      case Details.Part of
        PP_BAR, PP_BARVERT:
          if not Gtk4RenderStyleNode(pcr, Gtk4FindCssNode(
            GetStyleWidgetWithName('progressbar'), 'trough'), ARect,
            StateFlags, True, True) then
            inherited;
        PP_CHUNK, PP_CHUNKVERT, PP_FILL, PP_FILLVERT:
          if not Gtk4RenderStyleNode(pcr, Gtk4FindCssNode(
            GetStyleWidgetWithName('progressbar'), 'progress'), ARect,
            StateFlags, True, True) then
            inherited;
      else
        inherited;
      end;

    teScrollBar:
      case Details.Part of
        SBP_ARROWBTN:
          begin
            { GTK 4 scroll bars have no buttons: the ground of the bar and
              an arrow }
            if Details.State > ABS_RIGHTDISABLED then
              GlyphDir := Details.State - ABS_RIGHTDISABLED - 1
            else
              GlyphDir := (Details.State - 1) div 4;
            { the states go up, down, left, right }
            case GlyphDir of
              0: GlyphDir := 0;
              1: GlyphDir := 2;
              2: GlyphDir := 3;
            else
              GlyphDir := 1;
            end;
            if GlyphDir in [0, 2] then
              w := GetStyleWidget(lgsVerticalScrollbar)
            else
              w := GetStyleWidget(lgsHorizontalScrollbar);
            if not Gtk4RenderStyleNode(pcr, w, ARect, StateFlags, True, False) then
            begin inherited; exit; end;
            { the text colour of a button: a scroll bar has none of its own }
            Gtk4RenderArrowGlyph(pcr, ARect, GlyphDir,
              Gtk4StyleNodeColor(GetStyleWidget(lgsButton), StateFlags, clBtnText));
          end;
        SBP_THUMBBTNHORZ, SBP_THUMBBTNVERT:
          begin
            if Details.Part = SBP_THUMBBTNVERT then
              w := GetStyleWidget(lgsVerticalScrollbar)
            else
              w := GetStyleWidget(lgsHorizontalScrollbar);
            if not Gtk4RenderStyleNode(pcr, Gtk4FindCssNode(w, 'slider'), ARect,
              StateFlags, True, True) then
              inherited;
          end;
        SBP_LOWERTRACKHORZ, SBP_UPPERTRACKHORZ, SBP_LOWERTRACKVERT, SBP_UPPERTRACKVERT:
          begin
            if Details.Part in [SBP_LOWERTRACKVERT, SBP_UPPERTRACKVERT] then
              w := GetStyleWidget(lgsVerticalScrollbar)
            else
              w := GetStyleWidget(lgsHorizontalScrollbar);
            if not Gtk4RenderStyleNode(pcr, w, ARect, StateFlags, True, False) then
            begin inherited; exit; end;
            Gtk4RenderStyleNode(pcr, Gtk4FindCssNode(w, 'trough'), ARect,
              StateFlags, True, True);
          end;
      else
        inherited;
      end;

    teTrackBar:
      case Details.Part of
        TKP_TRACK, TKP_TRACKVERT:
          begin
            if Details.Part = TKP_TRACKVERT then
              w := GetStyleWidget(lgsVScale)
            else
              w := GetStyleWidget(lgsHScale);
            if not Gtk4RenderStyleNode(pcr, Gtk4FindCssNode(w, 'trough'), ARect,
              StateFlags, True, True) then
              inherited;
          end;
        TKP_THUMB, TKP_THUMBBOTTOM, TKP_THUMBTOP, TKP_THUMBVERT, TKP_THUMBLEFT,
        TKP_THUMBRIGHT:
          begin
            if Details.Part in [TKP_THUMBVERT, TKP_THUMBLEFT, TKP_THUMBRIGHT] then
              w := GetStyleWidget(lgsVScale)
            else
              w := GetStyleWidget(lgsHScale);
            if not Gtk4RenderStyleNode(pcr, Gtk4FindCssNode(w, 'slider'), ARect,
              StateFlags, True, True) then
              inherited;
          end;
      else
        inherited;
      end;

    teRebar:
      { the grip of TSplitter, TCoolBar and TDividerBevel }
      case Details.Part of
        RP_GRIPPER:
          Gtk4RenderGripDots(pcr, ARect, True, Gtk4ThemeNamedColor('borders', clBtnShadow));
        RP_GRIPPERVERT:
          Gtk4RenderGripDots(pcr, ARect, False, Gtk4ThemeNamedColor('borders', clBtnShadow));
      else
        inherited;
      end;

    teListView:
      if Details.Part = LVP_LISTITEM then
      begin
        if not Gtk4RenderStyleNode(pcr, GetStyleWidget(lgsTreeView), ARect,
          StateFlags, True, False) then
          inherited;
      end
      else
        inherited;

    teToolBar:
      case Details.Part of
        TP_BUTTON, TP_SPLITBUTTON:
          begin
            w := GetStyleWidget(lgsToolButton);
            if w = nil then
              w := GetStyleWidget(lgsButton);
            if w = nil then begin inherited; exit; end;
            Context := w^.get_style_context;
            gtk_style_context_save(Context);
            gtk_style_context_set_state(Context, StateFlags);
            if IsPushed(Details) or IsHot(Details) or IsChecked(Details) then
            begin
              gtk_render_background(Context, pcr, x, y, dw, dh);
              gtk_render_frame(Context, pcr, x, y, dw, dh);
            end;
            gtk_style_context_restore(Context);
          end;
        TP_DROPDOWNBUTTON, TP_SPLITBUTTONDROPDOWN:
          begin
            w := GetStyleWidget(lgsToolButton);
            if w = nil then
              w := GetStyleWidget(lgsButton);
            if w = nil then begin inherited; exit; end;
            Context := w^.get_style_context;
            gtk_style_context_save(Context);
            gtk_style_context_set_state(Context, StateFlags);
            if IsPushed(Details) or IsHot(Details) then
            begin
              gtk_render_background(Context, pcr, x, y, dw, dh);
              gtk_render_frame(Context, pcr, x, y, dw, dh);
            end;
            gtk_style_context_restore(Context);
            { the arrow: gtk_render_arrow draws the icon of the style, and a
              button has none }
            Gtk4RenderArrowGlyph(pcr, ARect, 2, Gtk4StyleNodeColor(w, StateFlags, clBtnText));
          end;
        TP_SEPARATOR:
          begin
            w := GetStyleWidget(lgsToolBar);
            if w = nil then begin inherited; exit; end;
            Context := w^.get_style_context;
            gtk_style_context_save(Context);
            gtk_style_context_set_state(Context, StateFlags);
            gtk_render_line(Context, pcr,
              x + dw / 2, y + 2, x + dw / 2, y + dh - 2);
            gtk_style_context_restore(Context);
          end;
        TP_SEPARATORVERT:
          begin
            w := GetStyleWidget(lgsToolBar);
            if w = nil then begin inherited; exit; end;
            Context := w^.get_style_context;
            gtk_style_context_save(Context);
            gtk_style_context_set_state(Context, StateFlags);
            gtk_render_line(Context, pcr,
              x + 2, y + dh / 2, x + dw - 2, y + dh / 2);
            gtk_style_context_restore(Context);
          end;
      else
        inherited;
      end;

    teHeader:
      case Details.Part of
        HP_HEADERITEM, HP_HEADERITEMLEFT, HP_HEADERITEMRIGHT:
          begin
            w := GetStyleWidget(lgsButton);
            if w = nil then begin inherited; exit; end;
            Context := w^.get_style_context;
            gtk_style_context_save(Context);
            gtk_style_context_set_state(Context, StateFlags);
            gtk_render_background(Context, pcr, x, y, dw, dh);
            gtk_render_frame(Context, pcr, x, y, dw, dh);
            gtk_style_context_restore(Context);
          end;
        HP_HEADERSORTARROW:
          begin
            w := GetStyleWidget(lgsButton);
            if w = nil then begin inherited; exit; end;
            if Details.State = HSAS_SORTEDDOWN then
              GlyphDir := 2
            else
              GlyphDir := 0;
            Gtk4RenderArrowGlyph(pcr, ARect, GlyphDir, Gtk4StyleNodeColor(w, StateFlags, clBtnText));
          end;
      else
        inherited;
      end;

    teWindow:
      case Details.Part of
        WP_MINBUTTON, WP_MDIMINBUTTON, WP_MAXBUTTON, WP_CLOSEBUTTON,
        WP_SMALLCLOSEBUTTON, WP_MDICLOSEBUTTON, WP_RESTOREBUTTON,
        WP_MDIRESTOREBUTTON:
          begin
            { as the buttons of a GTK 4 title bar: a sign, with the ground
              of a button under it only while hot or pressed }
            w := GetStyleWidget(lgsButton);
            if w = nil then begin inherited; exit; end;
            if (GTK_STATE_FLAG_PRELIGHT in StateFlags) or (GTK_STATE_FLAG_ACTIVE in StateFlags) then
              Gtk4RenderStyleNode(pcr, w, ARect, StateFlags, True, True);
            case Details.Part of
              WP_MINBUTTON, WP_MDIMINBUTTON: GlyphDir := 1;
              WP_MAXBUTTON: GlyphDir := 2;
              WP_RESTOREBUTTON, WP_MDIRESTOREBUTTON: GlyphDir := 3;
            else
              GlyphDir := 0;
            end;
            Gtk4RenderCaptionGlyph(pcr, ARect, GlyphDir, Gtk4StyleNodeColor(w, StateFlags, clBtnText));
          end;
        WP_CAPTION, WP_SMALLCAPTION, WP_MINCAPTION, WP_SMALLMINCAPTION,
        WP_MAXCAPTION, WP_SMALLMAXCAPTION:
          if not Gtk4RenderStyleNode(pcr, GetStyleWidgetWithName('headerbar'),
            ARect, StateFlags, True, True) then
            inherited;
        WP_FRAMELEFT, WP_FRAMERIGHT, WP_FRAMEBOTTOM, WP_SMALLFRAMELEFT,
        WP_SMALLFRAMERIGHT, WP_SMALLFRAMEBOTTOM:
          if not Gtk4RenderStyleNode(pcr, GetStyleWidgetWithName('headerbar'),
            ARect, StateFlags, True, False) then
            inherited;
      else
        inherited;
      end;

    teTab:
      case Details.Part of
        TABP_PANE, TABP_BODY:
          begin
            w := GetStyleWidget(lgsNotebook);
            if w = nil then begin inherited; exit; end;
            Context := w^.get_style_context;
            gtk_style_context_save(Context);
            gtk_style_context_set_state(Context, StateFlags);
            gtk_render_background(Context, pcr, x, y, dw, dh);
            gtk_render_frame(Context, pcr, x, y, dw, dh);
            gtk_style_context_restore(Context);
          end;
        TABP_TABITEM..TABP_TOPTABITEMBOTHEDGE:
          if not Gtk4RenderStyleNode(pcr, Gtk4FindCssNode(
            GetStyleWidgetWithName('notebook tab'), 'tab'), ARect,
            StateFlags, True, True) then
            inherited;
      else
        inherited;
      end;

    teToolTip:
      if Details.Part = TTP_STANDARD then
      begin
        w := GetStyleWidget(lgsTooltip);
        if w = nil then begin inherited; exit; end;
        Context := w^.get_style_context;
        gtk_style_context_save(Context);
        gtk_style_context_set_state(Context, StateFlags);
        gtk_render_background(Context, pcr, x, y, dw, dh);
        gtk_render_frame(Context, pcr, x, y, dw, dh);
        gtk_style_context_restore(Context);
      end
      else
        inherited;

  else
    inherited;
  end;
end;

function TGtk4ThemeServices.GetDetailSizeForPPI(
  Details: TThemedElementDetails; PPI: Integer): TSize;
begin
  case Details.Element of
    teTreeView:
      if Details.Part in [TVP_GLYPH, TVP_HOTGLYPH] then
      begin
        Result := Size(16, 16);
        Result.cx := MulDiv(Result.cx, PPI, 96);
        Result.cy := MulDiv(Result.cy, PPI, 96);
      end
      else
        Result := inherited;
    teButton:
      if Details.Part in [BP_CHECKBOX, BP_RADIOBUTTON] then
      begin
        { the box the theme draws (Adwaita: 14 and a border of 1) }
        Result.cx := Gtk4CheckIndicatorSize(Details.Part = BP_RADIOBUTTON);
        Result.cy := Result.cx;
        Result.cx := MulDiv(Result.cx, PPI, 96);
        Result.cy := MulDiv(Result.cy, PPI, 96);
      end
      else
        Result := inherited;
    teToolBar:
      if Details.Part in [TP_SPLITBUTTONDROPDOWN, TP_DROPDOWNBUTTON] then
      begin
        Result.cx := MulDiv(12, PPI, 96);
        Result.cy := -1;
      end
      else
        Result := inherited;
  else
    Result := inherited;
  end;
end;

function TGtk4ThemeServices.ContentRect(DC: HDC;
  Details: TThemedElementDetails; BoundingRect: TRect): TRect;
begin
  Result := BoundingRect;
  case Details.Element of
    teButton:
      if Details.Part = BP_PUSHBUTTON then
        InflateRect(Result, -2, -2);
    teToolBar:
      if Details.Part in [TP_BUTTON, TP_SPLITBUTTON] then
        InflateRect(Result, -1, -1);
  else
    Result := inherited;
  end;
end;

function TGtk4ThemeServices.HasTransparentParts(
  Details: TThemedElementDetails): Boolean;
begin
  Result := True;
end;

function TGtk4ThemeServices.GetOption(AOption: TThemeOption): Integer;
begin
  case AOption of
    toShowButtonImages: Result := 1;
    toShowMenuImages: Result := 1;
  else
    Result := inherited;
  end;
end;

end.
