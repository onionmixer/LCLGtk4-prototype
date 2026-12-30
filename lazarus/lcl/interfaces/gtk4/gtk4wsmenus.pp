{
 *****************************************************************************
 *                              Gtk4WSMenus.pp                               *
 *                              --------------                               *
 *                                                                           *
 *   GTK4 implementation using GMenu model + GtkPopoverMenuBar/PopoverMenu   *
 *                                                                           *
 *****************************************************************************

 *****************************************************************************
  This file is part of the Lazarus Component Library (LCL)

  See the file COPYING.modifiedLGPL.txt, included in this distribution,
  for details about the license.
 *****************************************************************************
}
unit Gtk4WSMenus;

{$mode objfpc}{$H+}
{$i gtk4defines.inc}

interface

uses
  Classes, SysUtils,
  LazGObject2, LazGlib2, LazGio2, LazGdk4, LazGtk4, LazGtk4_Compat, LazGdkPixbuf2,
  gtk4procs,
  LazLoggerBase,
  WSLCLClasses, WSMenus,
  LCLType, Graphics, Menus, Forms, Controls, ImgList, LCLIntf;

type

  { TGtk4WSMenuItem }

  TGtk4WSMenuItem = class(TWSMenuItem)
  published
    class procedure AttachMenu(const AMenuItem: TMenuItem); override;
    class function CreateHandle(const AMenuItem: TMenuItem): HMENU; override;
    class procedure DestroyHandle(const AMenuItem: TMenuItem); override;
    class procedure SetCaption(const AMenuItem: TMenuItem; const ACaption: string); override;
    class procedure SetShortCut(const AMenuItem: TMenuItem; const ShortCutK1, ShortCutK2: TShortCut); override;
    class procedure SetVisible(const AMenuItem: TMenuItem; const Visible: boolean); override;
    class function SetCheck(const AMenuItem: TMenuItem; const Checked: boolean): boolean; override;
    class function SetEnable(const AMenuItem: TMenuItem; const Enabled: boolean): boolean; override;
    class function SetRadioItem(const AMenuItem: TMenuItem; const {%H-}RadioItem: boolean): boolean; override;
    class function SetRightJustify(const AMenuItem: TMenuItem; const Justified: boolean): boolean; override;
    class procedure UpdateMenuIcon(const AMenuItem: TMenuItem; const HasIcon: Boolean; const {%H-}AIcon: TBitmap); override;
  end;

  { TGtk4WSMenu }

  TGtk4WSMenu = class(TWSMenu)
  published
    class function CreateHandle(const AMenu: TMenu): HMENU; override;
    class procedure SetBiDiMode(const AMenu: TMenu; UseRightToLeftAlign, {%H-}UseRightToLeftReading : Boolean); override;
  end;

  { TGtk4WSMainMenu }

  TGtk4WSMainMenu = class(TWSMainMenu)
  published
  end;

  { TGtk4WSPopupMenu }

  TGtk4WSPopupMenu = class(TWSPopupMenu)
  published
    class function CreateHandle(const AMenu: TMenu): HMENU; override;
    class procedure Popup(const APopupMenu: TPopupMenu; const X, Y: integer); override;
  end;

{ Helper: rebuild the GMenu model for a TMenu from the LCL TMenuItem tree }
procedure Gtk4RebuildMenuModel(AMenu: TMenu);
{ Does now what the idle callback of the deferred rebuilds would do. }
procedure Gtk4FlushDeferredMenuRebuilds;

implementation
uses Types, LMessages, gtk4widgets, gtk4objects;

{ LCLKeyToGdkKeyval and ShiftStateToGdkMods are in gtk4procs.pas }

var
  Gtk4MenuRebuildInProgress: Boolean = False;
  Gtk4PendingMenuRebuilds: TFPList = nil;
  Gtk4DeferredRebuildId: guint = 0;
  { The popup menu currently displayed by TGtk4WSPopupMenu.Popup's nested
    loop — its model must not be rebuilt while shown. }
  Gtk4ActivePopupMenu: TMenu = nil;
  { Menus whose rebuild was postponed because their popover is on screen.
    Kept SEPARATE from Gtk4PendingMenuRebuilds: re-queueing into the same
    list would spin the drain loop in Gtk4RebuildMenuModel forever. }
  Gtk4RetryRebuilds: TFPList = nil;
  Gtk4RetryTimerId: guint = 0;
  { the lists Gtk4RebuildRetryCB took out of Gtk4RetryRebuilds and is working
    through: one per running call (a second one runs if a rebuild ends up
    in a nested main loop) }
  Gtk4RetryBatches: TFPList = nil;
  { The popover of that popup menu (icons and hint controllers are applied
    to it again when one of its submenus is refilled while open). }
  Gtk4ActivePopupWidget: PGtkWidget = nil;
  { Set by every rebuild request. Gtk4SubMenuActionChangeState clears it
    before it delivers the OnClick of a submenu that is opening and reads it
    afterwards: did the handler change the menu? }
  Gtk4MenuChangeSeen: Boolean = False;

{ True when any popover in W's subtree is currently mapped (an open
  menubar dropdown or submenu).  Rebuilding a menu model with remove_all
  while its popover is open destroys the open dropdown's widgets and
  leaves GtkPopoverMenuBar's active state stuck — after a few open/hover/
  click cycles the menu bar (and with a broken grab, all popups) stops
  opening entirely. }
function Gtk4SubtreeHasMappedPopover(W: PGtkWidget): Boolean;
var
  Child: PGtkWidget;
begin
  Result := False;
  if W = nil then Exit;
  Child := gtk4_widget_get_first_child(W);
  while Child <> nil do
  begin
    if g_type_check_instance_is_a(PGTypeInstance(Child), gtk_popover_get_type) then
    begin
      if Child^.get_mapped then
        Exit(True);
    end;
    if Gtk4SubtreeHasMappedPopover(Child) then
      Exit(True);
    Child := gtk4_widget_get_next_sibling(Child);
  end;
end;

procedure Gtk4DeferredRebuildMenuModel(AMenu: TMenu); forward;
procedure Gtk4ScheduleRebuildRetry(AMenu: TMenu); forward;
function Gtk4MenuHasPendingRebuild(AMenu: TMenu): Boolean; forward;



procedure Gtk4SafeUnref(AObj: PGObject); inline;
begin
  if (AObj <> nil) and Gtk4IsObject(AObj) then
    g_object_unref(AObj);
end;

function Gtk4CreateMenuIconFromPixbuf(const APixbuf: PGdkPixbuf): PGIcon;
var
  Encoded: Pgchar;
  EncodedSize: gsize;
  GErr: PGError;
  GBytes: PGBytes;
  BytesIcon: PGBytesIcon;
begin
  Result := nil;
  if APixbuf = nil then
    Exit;

  Encoded := nil;
  EncodedSize := 0;
  GErr := nil;
  if not gdk_pixbuf_save_to_bufferv(APixbuf, @Encoded, @EncodedSize, 'png', nil, nil, @GErr) then
  begin
    {$IFDEF GTK4DEBUGMENUS}
    DebugLn('Gtk4CreateMenuIconFromPixbuf: PNG encode failed');
    {$ENDIF}
    if GErr <> nil then
      g_error_free(GErr);
    Exit;
  end;

  try
    if (Encoded = nil) or (EncodedSize = 0) then
      Exit;

    GBytes := glib2_bytes_new(Encoded, EncodedSize);
    if GBytes = nil then
      Exit;
    try
      BytesIcon := g_bytes_icon_new(GBytes);
      if BytesIcon <> nil then
      begin
        Result := PGIcon(BytesIcon);
        {$IFDEF GTK4DEBUGMENUS}
        DebugLn('Gtk4CreateMenuIconFromPixbuf: created icon bytes=', dbgs(EncodedSize));
        {$ENDIF}
      end;
    finally
      g_bytes_unref(GBytes);
    end;
  finally
    if Encoded <> nil then
      g_free(Encoded);
  end;
end;

function Gtk4CreateMenuIconFromBitmap(const AIcon: TBitmap): PGIcon;
var
  APixbuf: PGdkPixbuf;
begin
  Result := nil;
  if (AIcon = nil) or AIcon.Empty then
    Exit;

  APixbuf := Gtk4BitmapToPixbuf(AIcon);
  if APixbuf = nil then Exit;
  try
    Result := Gtk4CreateMenuIconFromPixbuf(APixbuf);
  finally
    g_object_unref(APixbuf);
  end;
end;

function Gtk4CreateMenuIconFromMenuItem(const AMenuItem: TMenuItem): PGIcon;
var
  AImageList: TCustomImageList;
  ABmp: TBitmap;
begin
  Result := nil;
  if (AMenuItem = nil) or (not AMenuItem.HasIcon) then
    Exit;

  AImageList := AMenuItem.GetImageList;
  if (AImageList <> nil) and (AMenuItem.ImageIndex >= 0) and
     (AMenuItem.ImageIndex < AImageList.Count) then
  begin
    ABmp := TBitmap.Create;
    try
      AImageList.GetBitmap(AMenuItem.ImageIndex, ABmp);
      Result := Gtk4CreateMenuIconFromBitmap(ABmp);
      if Result <> nil then
        Exit;
    finally
      ABmp.Free;
    end;
  end;

  if (AMenuItem.Bitmap <> nil) and (not AMenuItem.Bitmap.Empty) then
    Result := Gtk4CreateMenuIconFromBitmap(AMenuItem.Bitmap);
end;

procedure Gtk4QueuePendingMenuRebuild(AMenu: TMenu);
var
  i: Integer;
begin
  if AMenu = nil then
    Exit;
  Gtk4MenuChangeSeen := True;
  if Gtk4PendingMenuRebuilds = nil then
    Gtk4PendingMenuRebuilds := TFPList.Create;
  for i := 0 to Gtk4PendingMenuRebuilds.Count - 1 do
    if Gtk4PendingMenuRebuilds[i] = Pointer(AMenu) then
      Exit;
  Gtk4PendingMenuRebuilds.Add(Pointer(AMenu));
end;

{ ---- Helper to find the GMenu and GSimpleActionGroup for a menu item ---- }

{ The form a main menu is shown in: the one it was given to
  (TCustomForm.SetMenu sets the menu's Parent) and whose Menu it is, as gtk2
  takes it (gtk2wsmenus.pp, TGtk2WSMenu.CreateHandle). Not
  the Owner: that may be a data module or the application, and a form may own
  a second main menu that is not its Menu. }
function Gtk4MainMenuForm(AMenu: TMenu): TCustomForm;
begin
  if (AMenu is TMainMenu) and (AMenu.Parent is TCustomForm)
  and (TCustomForm(AMenu.Parent).Menu = AMenu) then
    Result := TCustomForm(AMenu.Parent)
  else
    Result := nil;
end;

procedure GetMenuModelAndActionGroup(const AMenuItem: TMenuItem;
  out AModel: PGMenu; out AActionGroup: PGSimpleActionGroup);
var
  AMenu: TMenu;
  AForm: TCustomForm;
  AWin: TGtk4Window;
begin
  AModel := nil;
  AActionGroup := nil;
  AMenu := AMenuItem.GetParentMenu;
  if AMenu = nil then exit;

  AForm := Gtk4MainMenuForm(AMenu);
  if AForm <> nil then
  begin
    if AForm.HandleAllocated then
    begin
      AWin := TGtk4Window(AForm.Handle);
      AModel := AWin.GetMenuModel;
      AActionGroup := AWin.GetMenuActionGroup;
    end;
  end
  else if AMenu.HandleAllocated then
  begin
    AModel := TGtk4MenuShell(AMenu.Handle).FMenuModel;
    AActionGroup := TGtk4MenuShell(AMenu.Handle).FActionGroup;
  end;
end;

procedure Gtk4SubMenuActionChangeState(action: PGSimpleAction;
  value: PGVariant; {%H-}user_data: gpointer); cdecl; forward;

{ The action GTK switches on while the submenu of AItem is shown, created on
  first use and registered in the group. }
function Gtk4EnsureSubMenuAction(AItem: TGtk4MenuItem;
  AActionGroup: PGSimpleActionGroup): Boolean;
var
  AName: string;
begin
  Result := False;
  if (AItem = nil) or (AActionGroup = nil) or (AItem.ActionName = '') then Exit;
  AName := AItem.ActionName + '-sub';
  if (AItem.FSubAction <> nil) and not Gtk4IsObject(PGObject(AItem.FSubAction)) then
    AItem.FSubAction := nil;
  if AItem.FSubAction = nil then
  begin
    AItem.FSubAction := g_simple_action_new_stateful(PgChar(AName), nil,
      g_variant_new_boolean(False));
    if AItem.FSubAction = nil then Exit;
    g_object_set_data(PGObject(AItem.FSubAction), 'lcl-menuitem', AItem.MenuItem);
    g_signal_connect_data(AItem.FSubAction, 'change-state',
      TGCallback(@Gtk4SubMenuActionChangeState), nil, nil, G_CONNECT_DEFAULT);
  end;
  if g_action_map_lookup_action(PGActionMap(AActionGroup), PgChar(AName)) = nil then
    g_action_map_add_action(PGActionMap(AActionGroup), PGAction(AItem.FSubAction));
  Result := True;
end;

{ ---- Recursively build a GMenu from LCL TMenuItem children ---- }

procedure BuildMenuItems(AParentModel: PGMenu; AActionGroup: PGSimpleActionGroup;
  AParent: TMenuItem);
var
  i: Integer;
  Child: TMenuItem;
  Item: TGtk4MenuItem;
  AMenuIcon: PGIcon;
  ASubMenu: PGMenu;
  ASubItem: PGMenuItem;
  ASection: PGMenu;
  InSection: Boolean;
begin
  {$IFDEF GTK4DEBUGMENUS}
  DebugLn('BuildMenuItems: parent="', AParent.Caption, '" children=', IntToStr(AParent.Count));
  {$ENDIF}
  ASection := nil;
  InSection := False;

  for i := 0 to AParent.Count - 1 do
  begin
    Child := AParent.Items[i];
    if not Child.Visible then
      Continue;

    if not Child.HandleAllocated then
      Continue;

    Item := TGtk4MenuItem(Child.Handle);

    { Register the action in the action group.
      Keep existing action objects alive across model rebuilds (GTK2/Qt5-like
      behavior) to avoid stale-object churn while menus are opening/updating. }
    if (AActionGroup <> nil) and (Item.Action <> nil) and (Item.ActionName <> '') then
    begin
      if not Gtk4IsObject(PGObject(Item.Action)) then
        Continue;
      if g_action_map_lookup_action(PGActionMap(AActionGroup), PgChar(Item.ActionName)) = nil then
        g_action_map_add_action(PGActionMap(AActionGroup), PGAction(Item.Action));
    end;

    if Child.Caption = cLineCaption then
    begin
      { Separator: start a new section in the parent.
        Flush the current section if we have one, then start fresh. }
      if InSection and (ASection <> nil) then
      begin
        g_menu_append_section(AParentModel, nil, PGMenuModel(ASection));
        Gtk4SafeUnref(PGObject(ASection));
      end;
      ASection := PGMenu(g_menu_new);
      InSection := True;
      Continue;
    end;

    if Child.Count > 0 then
    begin
      { Item has children - create a submenu }
      if AParent.HandleAllocated and (TObject(AParent.Handle) is TGtk4MenuItem) then
        TGtk4MenuItem(AParent.Handle).FSubHasNested := True;
      Item.FSubHasNested := False;
      ASubMenu := PGMenu(g_menu_new);
      BuildMenuItems(ASubMenu, AActionGroup, Child);
      Item.SetSubMenuModel(ASubMenu);
      ASubItem := g_menu_item_new_submenu(
        PgChar(ReplaceAmpersandsWithUnderscores(Child.Caption)), PGMenuModel(ASubMenu));
      if ASubItem <> nil then
      begin
        { "action": GTK takes the sensitivity of the entry from it (a
          submenu entry is never activated: gtkmenusectionbox.c connects
          'clicked' for plain entries only). Only the action of a plain
          command - one with a state would turn the entry into a check or
          radio entry. }
        if (Item.Action <> nil) and (Item.ActionName <> '')
        and (g_action_get_state_type(PGAction(Item.Action)) = nil) then
          g_menu_item_set_attribute_value(ASubItem, 'action',
            g_variant_new_string(PgChar('menu.' + Item.ActionName)));
        { "submenu-action": GTK asks for the state True when it shows the
          submenu and False when it hides it (gtkmenutrackeritem.c,
          gtk_menu_tracker_item_request_submenu_shown) - the moment gtk2
          and qt5 deliver the OnClick of an item that has a submenu. }
        if Gtk4EnsureSubMenuAction(Item, AActionGroup) then
          g_menu_item_set_attribute_value(ASubItem, 'submenu-action',
            g_variant_new_string(PgChar('menu.' + Item.ActionName + '-sub')));
        AMenuIcon := Gtk4CreateMenuIconFromMenuItem(Child);
        try
          if AMenuIcon <> nil then
            g_menu_item_set_icon(ASubItem, AMenuIcon);
        finally
          Gtk4SafeUnref(PGObject(AMenuIcon));
        end;
        if InSection then
          g_menu_append_item(ASection, ASubItem)
        else
          g_menu_append_item(AParentModel, ASubItem);
        g_object_unref(PGObject(ASubItem));
      end;
      Gtk4SafeUnref(PGObject(ASubMenu));
    end
    else
    begin
      { Leaf item - add with action reference }
      if Item.FGMenuItem <> nil then
      begin
        AMenuIcon := Gtk4CreateMenuIconFromMenuItem(Child);
        try
          g_menu_item_set_icon(Item.FGMenuItem, AMenuIcon);
        finally
          Gtk4SafeUnref(PGObject(AMenuIcon));
        end;

        if InSection then
          g_menu_append_item(ASection, Item.FGMenuItem)
        else
          g_menu_append_item(AParentModel, Item.FGMenuItem);
      end;
    end;
  end;

  { Flush remaining section }
  if InSection and (ASection <> nil) then
  begin
    g_menu_append_section(AParentModel, nil, PGMenuModel(ASection));
    Gtk4SafeUnref(PGObject(ASection));
  end;
end;

{ GTK4's GtkModelButton.update_visibility() hides GtkImage when text is
  present in non-iconic mode (gtkmodelbutton.c:638). After model rebuild,
  walk the popover widget tree and force-show all GtkImage widgets that
  have content. get_first_child/get_next_sibling include hidden widgets,
  so we find the hidden images. Recursion traverses into nested popover
  submenus (popovers are children of GtkModelButton). }
procedure Gtk4ForceMenuIconsVisible(AWidget: PGtkWidget);
var
  Child: PGtkWidget;
begin
  Child := gtk4_widget_get_first_child(AWidget);
  while Child <> nil do
  begin
    if g_type_check_instance_is_a(PGTypeInstance(Child), gtk_image_get_type()) then
    begin
      if gtk_image_get_storage_type(PGtkImage(Child)) <> GTK_IMAGE_EMPTY then
        Child^.set_visible(True);
    end
    else
      Gtk4ForceMenuIconsVisible(Child);
    Child := gtk4_widget_get_next_sibling(Child);
  end;
end;

{ ---- Menu hover hint delivery ----------------------------------------------
  GTK4 menus are GMenu-model based and rendered by GtkPopoverMenu/Bar into
  internal GtkModelButtons, which (unlike gtk2's GtkMenuItem or qt5's QAction)
  the widgetset does not own and which expose no queryable action name or
  hover/select signal. So there is no clean per-item identity: we instead attach
  motion (mouse) + focus (keyboard) controllers to each rendered button and, on
  enter, read the button's own caption label and match it back to a TMenuItem to
  deliver the hint the way gtk2/qt5 do (TMenuItem.IntfDoSelect -> Application.
  Hint). Caption matching is robust for the normal case; two items with the same
  caption resolve to the first match (a documented limitation). }

function Gtk4NormMenuCaption(const S: string): string;
var
  i: Integer;
begin
  Result := '';
  for i := 1 to Length(S) do
    if not (S[i] in ['&', '_']) then    { strip LCL '&' and GTK '_' mnemonics }
      Result := Result + S[i];
  Result := Trim(Result);
end;

{ First non-empty GtkLabel text in AWidget's subtree — a GtkModelButton's
  caption label (its accelerator label, if any, is separate and comes later). }
function Gtk4FindFirstLabelText(AWidget: PGtkWidget): string;
var
  Child: PGtkWidget;
begin
  Result := '';
  Child := gtk4_widget_get_first_child(AWidget);
  while Child <> nil do
  begin
    if g_type_check_instance_is_a(PGTypeInstance(Child), gtk_label_get_type()) then
    begin
      Result := string(gtk_label_get_text(PGtkLabel(Child)));
      if Result <> '' then
        Exit;
    end;
    Result := Gtk4FindFirstLabelText(Child);
    if Result <> '' then
      Exit;
    Child := gtk4_widget_get_next_sibling(Child);
  end;
end;

{ Depth-first search for the first visible, non-separator menu item whose
  normalized caption equals ANorm. }
function Gtk4FindMenuItemByCaption(AParent: TMenuItem; const ANorm: string): TMenuItem;
var
  i: Integer;
  Child: TMenuItem;
begin
  Result := nil;
  if AParent = nil then
    Exit;
  for i := 0 to AParent.Count - 1 do
  begin
    Child := AParent.Items[i];
    if Child.Visible and (Child.Caption <> cLineCaption)
       and (Gtk4NormMenuCaption(Child.Caption) = ANorm) then
      Exit(Child);
    if Child.Count > 0 then
    begin
      Result := Gtk4FindMenuItemByCaption(Child, ANorm);
      if Result <> nil then
        Exit;
    end;
  end;
end;

{ True when ARoot is the root item of a menu that is shown now: the Menu of a
  form, or the popup menu that is open. Compares the pointer only. The rows
  of a menu can outlive it for a moment (a main menu freed under its open
  dropdown: Gtk4MenuHandleGoes), and their controllers still carry its root. }
function Gtk4MenuHintRootShown(ARoot: Pointer): Boolean;
var
  i: Integer;
begin
  Result := True;
  if (Gtk4ActivePopupMenu <> nil) and (Pointer(Gtk4ActivePopupMenu.Items) = ARoot) then Exit;
  for i := 0 to Screen.CustomFormCount - 1 do
    if (Screen.CustomForms[i].Menu <> nil)
    and (Pointer(Screen.CustomForms[i].Menu.Items) = ARoot) then Exit;
  Result := False;
end;

{ Shared: resolve the controller's button to a TMenuItem and deliver its hint.
  user_data is the owning TMenu's root TMenuItem. }
procedure Gtk4MenuHintDeliver(AController: PGtkEventController; user_data: gpointer);
var
  W: PGtkWidget;
  Cap: string;
  Item: TMenuItem;
begin
  if user_data = nil then
    Exit;
  if not Gtk4MenuHintRootShown(user_data) then
    Exit;
  W := gtk_event_controller_get_widget(AController);
  if W = nil then
    Exit;
  Cap := Gtk4NormMenuCaption(Gtk4FindFirstLabelText(W));
  if Cap = '' then
    Exit;
  Item := Gtk4FindMenuItemByCaption(TMenuItem(user_data), Cap);
  if Item <> nil then
    Item.IntfDoSelect;
end;

procedure Gtk4MenuMotionEnterCB(controller: PGtkEventControllerMotion;
  {%H-}x, {%H-}y: gdouble; user_data: gpointer); cdecl;
begin
  Gtk4MenuHintDeliver(PGtkEventController(controller), user_data);
end;

procedure Gtk4MenuFocusEnterCB(controller: PGtkEventController; user_data: gpointer); cdecl;
begin
  Gtk4MenuHintDeliver(controller, user_data);
end;

procedure Gtk4MenuHintClearCB({%H-}controller: Pointer; {%H-}user_data: gpointer); cdecl;
begin
  { Mirror gtk2's 'deselect'. Moving to an adjacent item fires leave(old) before
    enter(new), so the new item's hint is re-set immediately afterward. }
  Application.Hint := '';
end;

procedure Gtk4MenuPopoverMapCB(widget: PGtkWidget; user_data: gpointer); cdecl; forward;

{ Walk the rendered popover/menubar tree and attach hint controllers to each
  button once. GtkPopoverMenuBar builds dropdown buttons lazily, so we also hook
  each popover's 'map' to (re-)attach when its buttons appear; the popup-menu
  popover is built up front, so the initial walk covers it. ARootItem is the
  owning TMenu's root item, used to resolve captions. }
procedure Gtk4AttachMenuHintControllers(AWidget: PGtkWidget; ARootItem: TMenuItem);
var
  Child: PGtkWidget;
  MC, FC: PGtkEventController;
begin
  if (AWidget = nil) or (ARootItem = nil) then
    Exit;
  Child := gtk4_widget_get_first_child(AWidget);
  while Child <> nil do
  begin
    if g_type_check_instance_is_a(PGTypeInstance(Child), gtk_actionable_get_type())
       and (g_object_get_data(PGObject(Child), 'lcl-menu-hint') = nil) then
    begin
      MC := gtk4_event_controller_motion_new;
      g_signal_connect_data(MC, 'enter', TGCallback(@Gtk4MenuMotionEnterCB), ARootItem, nil, G_CONNECT_DEFAULT);
      g_signal_connect_data(MC, 'leave', TGCallback(@Gtk4MenuHintClearCB), nil, nil, G_CONNECT_DEFAULT);
      gtk4_widget_add_controller(Child, MC);
      FC := gtk4_event_controller_focus_new;
      g_signal_connect_data(FC, 'enter', TGCallback(@Gtk4MenuFocusEnterCB), ARootItem, nil, G_CONNECT_DEFAULT);
      g_signal_connect_data(FC, 'leave', TGCallback(@Gtk4MenuHintClearCB), nil, nil, G_CONNECT_DEFAULT);
      gtk4_widget_add_controller(Child, FC);
      g_object_set_data(PGObject(Child), 'lcl-menu-hint', Pointer(1));
    end;
    if g_type_check_instance_is_a(PGTypeInstance(Child), gtk_popover_get_type())
       and (g_object_get_data(PGObject(Child), 'lcl-menu-hint-map') = nil) then
    begin
      g_signal_connect_data(PGObject(Child), 'map', TGCallback(@Gtk4MenuPopoverMapCB), ARootItem, nil, G_CONNECT_DEFAULT);
      g_object_set_data(PGObject(Child), 'lcl-menu-hint-map', Pointer(1));
    end;
    Gtk4AttachMenuHintControllers(Child, ARootItem);
    Child := gtk4_widget_get_next_sibling(Child);
  end;
end;

procedure Gtk4MenuPopoverMapCB(widget: PGtkWidget; user_data: gpointer); cdecl;
begin
  if (widget <> nil) and (user_data <> nil) then
    Gtk4AttachMenuHintControllers(widget, TMenuItem(user_data));
end;

function gtk_widget_observe_controllers(widget: PGtkWidget): PGListModel; cdecl;
  external LazGtk4_library name 'gtk_widget_observe_controllers';

{ GtkPopoverMenuBar keeps a pointer to the item the pointer rests on
  (active_item, set by the item's "enter") and does not drop it when the
  model takes that item away (tracker_remove in gtkpopovermenubar.c only
  unparents it): the next click or enter then reads the freed widget
  (Gtk-CRITICAL gtk_widget_get_mapped ... GTK_IS_WIDGET). The bar forgets
  the item in the "leave" handler of its own motion controller, when no
  dropdown is open - which is the only state the model is rebuilt in. So
  that "leave" is emitted before the items go. }
procedure Gtk4MenuBarForgetActiveItem(ABar: PGtkWidget);
var
  AList: PGListModel;
  i, n: guint;
  ACtl: PGObject;
begin
  if (ABar = nil) or not Gtk4IsWidget(PGObject(ABar)) then Exit;
  AList := gtk_widget_observe_controllers(ABar);
  if AList = nil then Exit;
  try
    n := g_list_model_get_n_items(AList);
    i := 0;
    while i < n do
    begin
      ACtl := g_list_model_get_object(AList, i);
      if ACtl <> nil then
      begin
        if g_type_check_instance_is_a(PGTypeInstance(ACtl), gtk_event_controller_motion_get_type) then
          g_signal_emit_by_name(ACtl, 'leave', []);
        g_object_unref(ACtl);
      end;
      Inc(i);
    end;
  finally
    g_object_unref(PGObject(AList));
  end;
end;

{ Fills the submenu of AItem again, in the GMenu its popover is showing.
  Only that one model: the popover belongs to the entry in the model above
  and stays; its rows are replaced. (The model of the whole menu must not be
  rebuilt while a popover is open - see Gtk4DoRebuildMenuModel; that rebuild
  stays postponed and runs when the menu has closed.) }
procedure Gtk4RefillOpenSubMenu(AItem: TMenuItem);
var
  Item: TGtk4MenuItem;
  AModel: PGMenu;
  AActionGroup: PGSimpleActionGroup;
  AMenu: TMenu;
  AForm: TCustomForm;
  ARoot: PGtkWidget;
begin
  if (AItem = nil) or not AItem.HandleAllocated then Exit;
  if not (TObject(AItem.Handle) is TGtk4MenuItem) then Exit;
  Item := TGtk4MenuItem(AItem.Handle);
  if (Item.FSubMenu = nil) or not Gtk4IsObject(PGObject(Item.FSubMenu)) then Exit;
  GetMenuModelAndActionGroup(AItem, AModel, AActionGroup);
  if AActionGroup = nil then Exit;
  AMenu := AItem.GetParentMenu;
  { A popup menu shows its submenus as pages of one GtkStack, named by
    their captions. Rows are built inside sections, and a section that goes
    does not take the pages of the submenus in it along
    (gtk_menu_section_box_remove_func looks at the removed row only): the
    refill would add those pages a second time (Gtk-WARNING "duplicate child
    name in GtkStack"). Such a submenu keeps its rows until the next popup;
    the dropdowns of a menu bar own their submenu popovers and have no
    such pages. }
  if (Gtk4MainMenuForm(AMenu) = nil) and Item.FSubHasNested then Exit;
  Item.FSubHasNested := False;
  g_menu_remove_all(Item.FSubMenu);
  BuildMenuItems(Item.FSubMenu, AActionGroup, AItem);

  { the new rows: icons and hints, as after a full rebuild }
  ARoot := nil;
  AForm := Gtk4MainMenuForm(AMenu);
  if AForm <> nil then
  begin
    if AForm.HandleAllocated then
      ARoot := TGtk4Window(AForm.Handle).GetMenuBar;
  end
  else if (AMenu <> nil) and (AMenu = Gtk4ActivePopupMenu) then
    ARoot := Gtk4ActivePopupWidget;
  if (ARoot <> nil) and Gtk4IsWidget(PGObject(ARoot)) and (AMenu <> nil) then
  begin
    Gtk4ForceMenuIconsVisible(ARoot);
    Gtk4AttachMenuHintControllers(ARoot, AMenu.Items);
  end;
end;

{ 'change-state' of an item's submenu action: GTK is showing (True) or has
  hidden (False) the submenu. Showing is when gtk2 ('activate' of the item)
  and qt5 (aboutToShow) run the item's OnClick - applications fill or update
  the submenu there. }
procedure Gtk4SubMenuActionChangeState(action: PGSimpleAction;
  value: PGVariant; {%H-}user_data: gpointer); cdecl;
var
  LCLMenuItem: TMenuItem;
  AState: PGVariant;
  WantShown, IsShown, SavedSeen, Changed: Boolean;
  Msg: TLMessage;
begin
  if (action = nil) or (value = nil) then Exit;
  if not Gtk4IsObject(PGObject(action)) then Exit;
  WantShown := g_variant_get_boolean(value);
  IsShown := False;
  AState := g_action_get_state(PGAction(action));
  if AState <> nil then
  begin
    IsShown := g_variant_get_boolean(AState);
    g_variant_unref(AState);
  end;
  { GTK asks twice for one opening: the second request comes from inside
    our set_state below (gtk_menu_tracker_opener_update) }
  if WantShown = IsShown then Exit;

  { the handler may free the item; its destructor clears the data (as in
    Gtk4MenuActionChangeState) }
  g_object_ref(PGObject(action));
  try
    if WantShown then
    begin
      LCLMenuItem := TMenuItem(g_object_get_data(PGObject(action), 'lcl-menuitem'));
      if Assigned(LCLMenuItem) and not (csDestroying in LCLMenuItem.ComponentState) then
      begin
        SavedSeen := Gtk4MenuChangeSeen;
        Gtk4MenuChangeSeen := False;
        try
          FillChar(Msg{%H-}, SizeOf(Msg), #0);
          Msg.Msg := LM_ACTIVATE;
          LCLMenuItem.Dispatch(Msg);
        finally
          Changed := Gtk4MenuChangeSeen;
          Gtk4MenuChangeSeen := SavedSeen or Changed;
        end;
        LCLMenuItem := TMenuItem(g_object_get_data(PGObject(action), 'lcl-menuitem'));
        { also when a rebuild of the menu is still waiting (a change made
          before, anywhere in the menu, while a dropdown was open): this
          submenu is shown now and would show the old rows }
        if Assigned(LCLMenuItem)
        and not (csDestroying in LCLMenuItem.ComponentState)
        and (Changed or Gtk4MenuHasPendingRebuild(LCLMenuItem.GetParentMenu)) then
          Gtk4RefillOpenSubMenu(LCLMenuItem);
      end;
    end;
    if g_object_get_data(PGObject(action), 'lcl-menuitem') <> nil then
      g_simple_action_set_state(action, g_variant_new_boolean(WantShown));
  finally
    g_object_unref(PGObject(action));
  end;
end;

procedure Gtk4DoRebuildMenuModel(AMenu: TMenu);
var
  AModel: PGMenu;
  AActionGroup: PGSimpleActionGroup;
  AForm: TCustomForm;
  AWin: TGtk4Window;
begin
  if AMenu = nil then
    Exit;
  AWin := nil;
  if AMenu is TMainMenu then
  begin
    AForm := Gtk4MainMenuForm(AMenu);
    if AForm = nil then exit;
    if not AForm.HandleAllocated then exit;
    AWin := TGtk4Window(AForm.Handle);
    AModel := AWin.GetMenuModel;
    AActionGroup := AWin.GetMenuActionGroup;
  end
  else if AMenu.HandleAllocated then
  begin
    AModel := TGtk4MenuShell(AMenu.Handle).FMenuModel;
    AActionGroup := TGtk4MenuShell(AMenu.Handle).FActionGroup;
  end
  else
    exit;

  if (AModel = nil) or (AActionGroup = nil) then
  begin
    {$IFDEF GTK4DEBUGMENUS}
    DebugLn('Gtk4RebuildMenuModel: model or action group is nil');
    {$ENDIF}
    exit;
  end;

  { NEVER rebuild a model that is currently on screen: g_menu_remove_all
    tears down the open dropdown/popup widgets mid-interaction and leaves
    GtkPopoverMenuBar (or the popup grab) in a stuck state.  Postpone and
    retry after the popover closes. }
  if (AMenu = Gtk4ActivePopupMenu) or
     ((AWin <> nil) and Gtk4SubtreeHasMappedPopover(AWin.GetMenuBar)) then
  begin
    Gtk4ScheduleRebuildRetry(AMenu);
    exit;
  end;

  { Clear existing model }
  if (AWin <> nil) and (AWin.GetMenuBar <> nil) then
  begin
    { this rebuild is what a waiting Gtk4StaleBarClearCB would do }
    g_object_set_data(PGObject(AWin.GetMenuBar), 'lcl-menu-stale', nil);
    Gtk4MenuBarForgetActiveItem(AWin.GetMenuBar);
  end;
  g_menu_remove_all(AModel);
  { Rebuild from LCL menu items }
  {$IFDEF GTK4DEBUGMENUS}
  DebugLn('Gtk4RebuildMenuModel: rebuilding menu with ', IntToStr(AMenu.Items.Count), ' top-level items');
  {$ENDIF}
  BuildMenuItems(AModel, AActionGroup, AMenu.Items);
  { a bar without items is hidden (also the bar of a form whose menu was
    taken away, below): it takes no height then }
  if (AWin <> nil) and (AWin.GetMenuBar <> nil) then
    AWin.GetMenuBar^.set_visible(g_menu_model_get_n_items(PGMenuModel(AModel)) > 0);

  { GTK4: Force menu icon visibility. GtkModelButton hides GtkImage when
    text is present. Walk the widget tree and force-show them. }
  if (AWin <> nil) and (AWin.GetMenuBar <> nil) then
  begin
    Gtk4ForceMenuIconsVisible(AWin.GetMenuBar);
    Gtk4AttachMenuHintControllers(AWin.GetMenuBar, AMenu.Items);
  end
  else if AMenu.HandleAllocated and (TGtk4MenuShell(AMenu.Handle).Widget <> nil) then
  begin
    Gtk4ForceMenuIconsVisible(TGtk4MenuShell(AMenu.Handle).Widget);
    Gtk4AttachMenuHintControllers(TGtk4MenuShell(AMenu.Handle).Widget, AMenu.Items);
  end;
  { last: the new size can reach handlers of the form (LM_SIZE), and
    nothing here may use the window after them }
  if AWin <> nil then
    AWin.SyncNonClientOverhead;
end;

procedure Gtk4RebuildMenuModel(AMenu: TMenu);
var
  NextMenu: TMenu;
begin
  if AMenu = nil then
    Exit;
  Gtk4MenuChangeSeen := True;
  if Gtk4MenuRebuildInProgress then
  begin
    Gtk4QueuePendingMenuRebuild(AMenu);
    Exit;
  end;

  Gtk4MenuRebuildInProgress := True;
  try
    Gtk4DoRebuildMenuModel(AMenu);
    while (Gtk4PendingMenuRebuilds <> nil) and (Gtk4PendingMenuRebuilds.Count > 0) do
    begin
      NextMenu := TMenu(Gtk4PendingMenuRebuilds[0]);
      Gtk4PendingMenuRebuilds.Delete(0);
      if (NextMenu <> nil) and not (csDestroying in NextMenu.ComponentState) then
        Gtk4DoRebuildMenuModel(NextMenu);
    end;
  finally
    Gtk4MenuRebuildInProgress := False;
  end;
end;

{ Idle callback: processes all deferred menu rebuilds in one pass }
function Gtk4DeferredRebuildIdleCB({%H-}data: gpointer): gboolean; cdecl;
var
  AMenu: TMenu;
begin
  Result := False; { G_SOURCE_REMOVE }
  Gtk4DeferredRebuildId := 0;
  if Gtk4PendingMenuRebuilds = nil then
    Exit;
  while Gtk4PendingMenuRebuilds.Count > 0 do
  begin
    AMenu := TMenu(Gtk4PendingMenuRebuilds[0]);
    Gtk4PendingMenuRebuilds.Delete(0);
    if (AMenu <> nil) and not (csDestroying in AMenu.ComponentState) then
      Gtk4RebuildMenuModel(AMenu);
  end;
end;

procedure Gtk4FlushDeferredMenuRebuilds;
begin
  if Gtk4DeferredRebuildId = 0 then
    Exit;
  if Gtk4MenuRebuildInProgress then
    Exit;
  g_source_remove(Gtk4DeferredRebuildId);
  Gtk4DeferredRebuildIdleCB(nil);
end;

{ Queue a menu rebuild to run at idle time.
  Multiple calls with the same menu coalesce into a single rebuild.
  This turns O(n²) menu initialization into O(n). }
procedure Gtk4DeferredRebuildMenuModel(AMenu: TMenu);
begin
  if AMenu = nil then
    Exit;
  Gtk4QueuePendingMenuRebuild(AMenu);
  if Gtk4DeferredRebuildId = 0 then
    Gtk4DeferredRebuildId := g_idle_add(@Gtk4DeferredRebuildIdleCB, nil);
end;

{ Retry timer for rebuilds postponed while their popover was on screen.
  Timer-based (not idle) so a menu held open does not busy-spin the idle
  loop; each tick re-attempts, and Gtk4DoRebuildMenuModel re-postpones
  as long as the popover stays mapped. }
function Gtk4RebuildRetryCB({%H-}data: gpointer): gboolean; cdecl;
var
  AMenu: TMenu;
  Batch: TFPList;
  i: Integer;
begin
  Result := False; { G_SOURCE_REMOVE }
  Gtk4RetryTimerId := 0;
  if (Gtk4RetryRebuilds = nil) or (Gtk4RetryRebuilds.Count = 0) then
    Exit;
  { Detach the current batch: a menu still on screen gets re-postponed by
    the guard in Gtk4DoRebuildMenuModel INTO Gtk4RetryRebuilds — iterating
    the shared list directly would pop that re-added entry immediately and
    spin this callback forever while the menu stays open.  Re-postponed
    entries land in a fresh global list and run at the NEXT timer tick. }
  Batch := Gtk4RetryRebuilds;
  Gtk4RetryRebuilds := nil;
  if Gtk4RetryBatches = nil then
    Gtk4RetryBatches := TFPList.Create;
  Gtk4RetryBatches.Add(Batch);
  try
    for i := 0 to Batch.Count - 1 do
    begin
      { read each time: a menu whose handle goes meanwhile is taken out
        (Gtk4ForgetMenuRebuilds) }
      AMenu := TMenu(Batch[i]);
      if (AMenu <> nil) and not (csDestroying in AMenu.ComponentState) then
        Gtk4RebuildMenuModel(AMenu);
    end;
  finally
    if Gtk4RetryBatches <> nil then
      Gtk4RetryBatches.Remove(Batch);
    Batch.Free;
  end;
end;

procedure Gtk4ScheduleRebuildRetry(AMenu: TMenu);
var
  i: Integer;
begin
  if AMenu = nil then
    Exit;
  if Gtk4RetryRebuilds = nil then
    Gtk4RetryRebuilds := TFPList.Create;
  for i := 0 to Gtk4RetryRebuilds.Count - 1 do
    if Gtk4RetryRebuilds[i] = Pointer(AMenu) then
    begin
      if Gtk4RetryTimerId = 0 then
        Gtk4RetryTimerId := g_timeout_add(150, @Gtk4RebuildRetryCB, nil);
      Exit;
    end;
  Gtk4RetryRebuilds.Add(Pointer(AMenu));
  if Gtk4RetryTimerId = 0 then
    Gtk4RetryTimerId := g_timeout_add(150, @Gtk4RebuildRetryCB, nil);
end;

function Gtk4MenuHasPendingRebuild(AMenu: TMenu): Boolean;
begin
  Result := (AMenu <> nil) and
    (((Gtk4PendingMenuRebuilds <> nil) and (Gtk4PendingMenuRebuilds.IndexOf(Pointer(AMenu)) >= 0)) or
     ((Gtk4RetryRebuilds <> nil) and (Gtk4RetryRebuilds.IndexOf(Pointer(AMenu)) >= 0)));
end;

{ The handle of a menu is being destroyed (the menu is taken from its form,
  or freed). Its queued rebuilds go - the queues hold the bare TMenu - and
  the model of the form's menu bar is emptied: it is the form's, the items
  in it are this menu's and their actions are gone. }
procedure Gtk4ForgetMenuRebuilds(AMenu: TMenu);
var
  i, j: Integer;
  ABatch: TFPList;
begin
  if AMenu = nil then Exit;
  if Gtk4PendingMenuRebuilds <> nil then
    Gtk4PendingMenuRebuilds.Remove(Pointer(AMenu));
  if Gtk4RetryRebuilds <> nil then
    Gtk4RetryRebuilds.Remove(Pointer(AMenu));
  { the batches Gtk4RebuildRetryCB is working through: keep their length }
  if Gtk4RetryBatches <> nil then
    for j := 0 to Gtk4RetryBatches.Count - 1 do
    begin
      ABatch := TFPList(Gtk4RetryBatches[j]);
      for i := 0 to ABatch.Count - 1 do
        if ABatch[i] = Pointer(AMenu) then
          ABatch[i] := nil;
    end;
end;

function Gtk4StaleBarClearCB(data: gpointer): gboolean; cdecl;
var
  ABar, ARoot: PGtkWidget;
  AModel: PGObject;
  AOwner: gpointer;
begin
  Result := False; { G_SOURCE_REMOVE }
  ABar := PGtkWidget(data);
  if ABar = nil then Exit;
  if g_object_get_data(PGObject(ABar), 'lcl-menu-stale') <> nil then
  begin
    if Gtk4SubtreeHasMappedPopover(ABar) then
      Exit(True);
    { first, and the mark is read after it: the "leave" it emits runs
      handlers, and a rebuild from one of them takes the mark off }
    Gtk4MenuBarForgetActiveItem(ABar);
    AModel := PGObject(g_object_get_data(PGObject(ABar), 'lcl-menu-stale'));
    if AModel <> nil then
    begin
      g_object_ref(AModel);
      g_object_set_data(PGObject(ABar), 'lcl-menu-stale', nil);
      g_menu_remove_all(PGMenu(AModel));
      g_object_unref(AModel);
      { the bar is empty now: the window gives its height back, as in
        Gtk4MenuHandleGoes }
      ABar^.set_visible(False);
      ARoot := PGtkWidget(gtk4_widget_get_root(ABar));
      if (ARoot <> nil) and Gtk4IsGtkWindow(PGObject(ARoot)) then
      begin
        AOwner := g_object_get_data(PGObject(ARoot), 'lclwidget');
        if Gtk4IsLiveWidgetPointer(AOwner) and (TObject(AOwner) is TGtk4Window) then
          TGtk4Window(AOwner).SyncNonClientOverhead;
      end;
    end;
  end;
  g_object_unref(PGObject(ABar));
end;

procedure Gtk4MenuHandleGoes(AMenu: TMenu);
var
  AForm: TCustomForm;
  AWin: TGtk4Window;
  ABar: PGtkWidget;
  AModel: PGMenu;
begin
  if AMenu = nil then Exit;
  Gtk4ForgetMenuRebuilds(AMenu);
  AForm := Gtk4MainMenuForm(AMenu);
  if (AForm = nil) or not AForm.HandleAllocated then Exit;
  if csDestroying in AForm.ComponentState then Exit;
  AWin := TGtk4Window(AForm.Handle);
  { GetMenuBar first: GetMenuModel would create a bar for a form that has
    none (a dialog) }
  ABar := AWin.GetMenuBar;
  if (ABar = nil) or not Gtk4IsWidget(PGObject(ABar)) then Exit;
  AModel := AWin.GetMenuModel;
  if (AModel = nil) or not Gtk4IsObject(PGObject(AModel)) then Exit;
  if Gtk4SubtreeHasMappedPopover(ABar) then
  begin
    { under an open dropdown (the menu is taken away by one of its own
      items: 'activate' comes before GTK hides the dropdown) the model must
      stay - see Gtk4DoRebuildMenuModel. It is emptied when the dropdown
      has closed, unless a rebuild (of the next menu of the form) has done
      it by then. The mark holds the model, the timer holds the bar. }
    if g_object_get_data(PGObject(ABar), 'lcl-menu-stale') = nil then
    begin
      g_object_set_data_full(PGObject(ABar), 'lcl-menu-stale',
        g_object_ref(PGObject(AModel)), TGDestroyNotify(@g_object_unref));
      g_timeout_add(150, @Gtk4StaleBarClearCB, g_object_ref(PGObject(ABar)));
    end;
    Exit;
  end;
  Gtk4MenuBarForgetActiveItem(ABar);
  g_menu_remove_all(AModel);
  { an empty GtkPopoverMenuBar keeps its height: without a menu the form
    has no bar (as gtk2 and qt5), and the window gives the height back }
  ABar^.set_visible(False);
  AWin.SyncNonClientOverhead;
end;

{ ---- TGtk4WSMenuItem ---- }

class procedure TGtk4WSMenuItem.AttachMenu(const AMenuItem: TMenuItem);
begin
  {$IFDEF GTK4DEBUGMENUS}
  DebugLn('AttachMenu: "', AMenuItem.Caption, '"');
  {$ENDIF}
  if not AMenuItem.HandleAllocated then
  begin
    {$IFDEF GTK4DEBUGMENUS}
    DebugLn('WARNING: AttachMenu handle not allocated ', AMenuItem.Caption);
    {$ENDIF}
    exit;
  end;

  { GTK4: Defer the GMenu model rebuild to idle time.
    During menu initialization, AttachMenu is called once per item.
    Deferring coalesces n calls into a single rebuild → O(n) instead of O(n²). }
  Gtk4DeferredRebuildMenuModel(AMenuItem.GetParentMenu);
end;

class function TGtk4WSMenuItem.CreateHandle(const AMenuItem: TMenuItem): HMENU;
begin
  {$IFDEF GTK4DEBUGMENUS}
  DebugLn('TGtk4WSMenuItem.CreateHandle: "', AMenuItem.Caption, '"');
  {$ENDIF}
  Result := HMENU(TGtk4MenuItem.Create(AMenuItem));
end;

class procedure TGtk4WSMenuItem.DestroyHandle(const AMenuItem: TMenuItem);
var
  AModel: PGMenu;
  AActionGroup: PGSimpleActionGroup;
  Item: TGtk4MenuItem;
begin
  if not AMenuItem.HandleAllocated then
    Exit;
  if not (TObject(AMenuItem.Handle) is TGtk4MenuItem) then
  begin
    { TMenu.Items: its handle is the menu (a TGtk4MenuShell, from
      TGtk4WSMenu.CreateHandle), not an item }
    Gtk4MenuHandleGoes(AMenuItem.GetParentMenu);
    TObject(AMenuItem.Handle).Free;
    Exit;
  end;
  Item := TGtk4MenuItem(AMenuItem.Handle);
  { TMenu.Items with an item handle (Items.HandleNeeded called directly) }
  if AMenuItem.Parent = nil then
    Gtk4MenuHandleGoes(AMenuItem.GetParentMenu);
  GetMenuModelAndActionGroup(AMenuItem, AModel, AActionGroup);
  if (AActionGroup <> nil) and (Item.ActionName <> '') then
  begin
    g_action_map_remove_action(PGActionMap(AActionGroup), PgChar(Item.ActionName));
    if Item.FSubAction <> nil then
      g_action_map_remove_action(PGActionMap(AActionGroup), PgChar(Item.ActionName + '-sub'));
  end;
  { an item taken out of a submenu that is opening is a change to show too }
  Gtk4MenuChangeSeen := True;
  Item.Free;
end;

class procedure TGtk4WSMenuItem.SetCaption(const AMenuItem: TMenuItem;
  const ACaption: string);
var
  Item: TGtk4MenuItem;
begin
  if not WSCheckMenuItem(AMenuItem, 'SetCaption') then
    Exit;
  { GTK4: Update the GMenuItem label and rebuild the model.
    Deferred (idle-coalesced): popup OnPopup handlers update dozens of
    items in a row, and one immediate full rebuild per item made the
    context menu take ~1s to appear.  TGtk4WSPopupMenu.Popup performs a
    synchronous rebuild with the final state before showing. }
  Item := TGtk4MenuItem(AMenuItem.Handle);
  if Item.FGMenuItem <> nil then
    g_menu_item_set_label(Item.FGMenuItem,
      PgChar(ReplaceAmpersandsWithUnderscores(ACaption)));
  Gtk4DeferredRebuildMenuModel(AMenuItem.GetParentMenu);
end;

class procedure TGtk4WSMenuItem.SetShortCut(const AMenuItem: TMenuItem;
  const ShortCutK1, ShortCutK2: TShortCut);
var
  Item: TGtk4MenuItem;
  AKey: Word;
  AShift: TShiftState;
  AKeyval: guint;
  AMods: TGdkModifierType;
  AAccelStr: PgChar;
begin
  if not WSCheckMenuItem(AMenuItem, 'SetShortCut') then Exit;

  Item := TGtk4MenuItem(AMenuItem.Handle);
  if Item.FGMenuItem = nil then Exit;
  if not Gtk4IsObject(PGObject(Item.FGMenuItem)) then Exit;

  if ShortCutK1 = 0 then
  begin
    { Keep accel attribute non-NULL to avoid GTK regex warnings on popup. }
    g_menu_item_set_attribute_value(Item.FGMenuItem, 'accel',
      g_variant_new_string(''));
    Gtk4DeferredRebuildMenuModel(AMenuItem.GetParentMenu);
    Exit;
  end
  else
  begin
    { Convert TShortCut to VK key + shift state }
    ShortCutToKey(ShortCutK1, AKey, AShift);
    AKeyval := LCLKeyToGdkKeyval(AKey);
    if AKeyval = 0 then
    begin
      g_menu_item_set_attribute_value(Item.FGMenuItem, 'accel',
        g_variant_new_string(''));
      Gtk4DeferredRebuildMenuModel(AMenuItem.GetParentMenu);
      Exit;
    end;
    AMods := ShiftStateToGdkMods(AShift);

    { Build GTK accelerator string (e.g. "<Control>s") }
    AAccelStr := gtk_accelerator_name(AKeyval, AMods);
    if AAccelStr <> nil then
    begin
      g_menu_item_set_attribute_value(Item.FGMenuItem, 'accel',
        g_variant_new_string(AAccelStr));
      g_free(AAccelStr);
    end;
  end;

  { Rebuild the menu model so the shortcut label appears }
  Gtk4DeferredRebuildMenuModel(AMenuItem.GetParentMenu);
end;

class procedure TGtk4WSMenuItem.SetVisible(const AMenuItem: TMenuItem;
  const Visible: boolean);
begin
  if not WSCheckMenuItem(AMenuItem, 'SetVisible') then
    Exit;
  { GTK4: Rebuild the model - invisible items are simply not added }
  Gtk4DeferredRebuildMenuModel(AMenuItem.GetParentMenu);
end;

class function TGtk4WSMenuItem.SetCheck(const AMenuItem: TMenuItem;
  const Checked: boolean): boolean;
var
  Item: TGtk4MenuItem;
  AModel: PGMenu;
  AActionGroup: PGSimpleActionGroup;
begin
  Result := False;
  if not WSCheckMenuItem(AMenuItem, 'SetCheck') then
    Exit;
  if AMenuItem.HandleAllocated then
  begin
    Item := TGtk4MenuItem(AMenuItem.Handle);
    { An item created as a plain command has an action without state and
      cannot show a mark: it gets an action that has one, under the same
      name (no new handle, no rebuild: the rows of an open menu follow). }
    if Checked and (Item.Action <> nil) and Gtk4IsObject(PGObject(Item.Action))
    and (g_action_get_state_type(PGAction(Item.Action)) = nil) then
    begin
      if AMenuItem.RadioItem then
      begin
        { became a radio item without the widgetset being told
          (TMenuItem.SetRadioItem sets the field of the other items of the
          group directly): the radio action and target come with a new
          handle, as in SetRadioItem }
        AMenuItem.RecreateHandle;
        { the other items of the group: TGtk4MenuItem.SetCheck takes their
          marks off (the LCL has only cleared their fields) }
        if AMenuItem.HandleAllocated and (TObject(AMenuItem.Handle) is TGtk4MenuItem) then
          TGtk4MenuItem(AMenuItem.Handle).SetCheck(True);
        Exit(True);
      end;
      GetMenuModelAndActionGroup(AMenuItem, AModel, AActionGroup);
      { the new action is created with the state; Item is not used after }
      if Item.MakeCheckAction(AActionGroup, True) then
        Exit(True);
    end;
    Item.SetCheck(Checked);
    Result := True;
  end;
end;

class function TGtk4WSMenuItem.SetEnable(const AMenuItem: TMenuItem;
  const Enabled: boolean): boolean;
var
  Item: TGtk4MenuItem;
begin
  Result := False;
  if not WSCheckMenuItem(AMenuItem, 'SetEnable') then
    Exit;
  if AMenuItem.HandleAllocated then
  begin
    Item := TGtk4MenuItem(AMenuItem.Handle);
    Item.SetEnabled(Enabled and (AMenuItem.Caption <> cLineCaption));
    Result := True;
  end;
end;

class function TGtk4WSMenuItem.SetRadioItem(const AMenuItem: TMenuItem;
  const RadioItem: boolean): boolean;
var
  i: Integer;
  Sibling: TMenuItem;
begin
  { GTK4: radio items use STRING-state GActions with a target, check items
    boolean — a RadioItem flip changes the action shape, so the handle must
    be recreated. The LCL setter also flips same-group sibling FRadioItem
    fields DIRECTLY (no WS call for them), so recreate their handles too or
    they keep the old action shape and render the wrong indicator. }
  AMenuItem.RecreateHandle;
  if AMenuItem.Parent <> nil then
    for i := 0 to AMenuItem.Parent.Count - 1 do
    begin
      Sibling := AMenuItem.Parent.Items[i];
      if (Sibling <> AMenuItem) and (Sibling.GroupIndex = AMenuItem.GroupIndex) and
         (Sibling.GroupIndex <> 0) and Sibling.HandleAllocated and
         (Sibling.RadioItem = RadioItem) then
        Sibling.RecreateHandle;
    end;
  Result := True;
end;

class function TGtk4WSMenuItem.SetRightJustify(const AMenuItem: TMenuItem;
  const Justified: boolean): boolean;
begin
  Result := False;
  if not WSCheckMenuItem(AMenuItem, 'SetRightJustify') then
    Exit;
  { GTK4: Right-justify is not supported in GtkPopoverMenuBar }
  Result := False;
end;

class procedure TGtk4WSMenuItem.UpdateMenuIcon(const AMenuItem: TMenuItem;
  const HasIcon: Boolean; const AIcon: TBitmap);
var
  Item: TGtk4MenuItem;
  AMenuIcon: PGIcon;
begin
  if not WSCheckMenuItem(AMenuItem, 'UpdateMenuIcon') then
    Exit;

  if not (TObject(AMenuItem.Handle) is TGtk4MenuItem) then
    Exit;
  Item := TGtk4MenuItem(AMenuItem.Handle);
  if Item.FGMenuItem = nil then Exit;
  if not Gtk4IsObject(PGObject(Item.FGMenuItem)) then Exit;

  AMenuIcon := nil;
  if HasIcon then
    AMenuIcon := Gtk4CreateMenuIconFromMenuItem(AMenuItem);
  try
    g_menu_item_set_icon(Item.FGMenuItem, AMenuIcon);
  finally
    Gtk4SafeUnref(PGObject(AMenuIcon));
  end;

  Gtk4DeferredRebuildMenuModel(AMenuItem.GetParentMenu);
end;

{ ---- TGtk4WSMenu ---- }

class function TGtk4WSMenu.CreateHandle(const AMenu: TMenu): HMENU;
var
  AWin: TGtk4Window;
begin
  {$IFDEF GTK4DEBUGMENUS}
  DebugLn('TGtk4WSMenu.CreateHandle: ', AMenu.ClassName);
  {$ENDIF}
  if Gtk4MainMenuForm(AMenu) <> nil then
  begin
    { For main menus, wrap the form's existing GtkPopoverMenuBar widget }
    AWin := TGtk4Window(Gtk4MainMenuForm(AMenu).Handle);
    Result := HMENU(TGtk4MenuBar.Create(AMenu, AWin.GetMenuBar));
    { Share the form's model and action group }
    TGtk4MenuBar(Result).FMenuModel := AWin.GetMenuModel;
    TGtk4MenuBar(Result).FActionGroup := AWin.GetMenuActionGroup;
  end
  else
  begin
    Result := HMENU(TGtk4MenuBar.Create(AMenu, nil));
  end;
end;

class procedure TGtk4WSMenu.SetBiDiMode(const AMenu : TMenu;
  UseRightToLeftAlign, UseRightToLeftReading : Boolean);
begin
  { GTK4: GtkPopoverMenuBar handles BiDi through GTK's own CSS direction.
    Set the text direction on the widget. }
  if (AMenu is TMainMenu) and AMenu.HandleAllocated then
  begin
    if TGtk4MenuBar(AMenu.Handle).Widget <> nil then
    begin
      if UseRightToLeftReading then
        TGtk4MenuBar(AMenu.Handle).Widget^.set_direction(GTK_TEXT_DIR_RTL)
      else
        TGtk4MenuBar(AMenu.Handle).Widget^.set_direction(GTK_TEXT_DIR_LTR);
    end;
  end;
end;

{ ---- TGtk4WSPopupMenu ---- }

type
  { Helper record for popup menu event loop }
  TPopupMenuInfo = record
    Loop: PGMainLoop;
    Menu: TGtk4Menu;
    Closed: Boolean;
  end;
  PPopupMenuInfo = ^TPopupMenuInfo;

procedure Gtk4PopupMenuClosed({%H-}popover: PGtkWidget; data: gpointer); cdecl;
var
  Info: PPopupMenuInfo;
begin
  Info := PPopupMenuInfo(data);
  Info^.Closed := True;
  if (Info^.Loop <> nil) and g_main_loop_is_running(Info^.Loop) then
    g_main_loop_quit(Info^.Loop);
end;

class function TGtk4WSPopupMenu.CreateHandle(const AMenu: TMenu): HMENU;
begin
  Result := HMENU(TGtk4Menu.Create(AMenu, nil));
end;

class procedure TGtk4WSPopupMenu.Popup(const APopupMenu: TPopupMenu; const X,
  Y: integer);
var
  AMenuObj: TGtk4Menu;
  APopover: PGtkWidget;
  ARect: TGdkRectangle;
  AForm: TCustomForm;
  AFormWidget: PGtkWidget;
  Info: TPopupMenuInfo;
  HandlerId: gulong;
  APos: TPoint;
  ASavedFocus: TObject;
  AAlignment: TPopupAlignment;
  AContents: PGtkWidget;
  AMinW, ANatW: gint;
begin
  if not APopupMenu.HandleAllocated then exit;
  AMenuObj := TGtk4Menu(APopupMenu.Handle);
  ASavedFocus := Gtk4SaveFocusOwner;

  { Rebuild model before showing }
  Gtk4RebuildMenuModel(APopupMenu);

  if AMenuObj.FMenuModel = nil then exit;

  { Create a FRESH GtkPopoverMenu from the (now final) model for every
    Popup.  The persistent popover created in TGtk4Menu.CreateWidget is
    bound to a model that gets remove_all+rebuilt on every item change —
    LCL's OnPopup handlers update dozens of items before this point, and
    each rebuild makes GtkPopoverMenu re-add submenu stack pages while the
    old ones are still registered ("duplicate child name in GtkStack"
    warnings), leaving the popover's internal stack broken (nothing is
    rendered).  A fresh popover syncs the finished model exactly once. }
  APopover := gtk4_popover_menu_new_from_model(PGMenuModel(AMenuObj.FMenuModel));
  if APopover = nil then exit;
  gtk4_popover_set_has_arrow(APopover, False);
  if AMenuObj.FActionGroup <> nil then
    gtk_widget_insert_action_group(APopover, PgChar('menu'),
      PGActionGroup(AMenuObj.FActionGroup));

  { GtkPopoverMenu needs a parent widget to position relative to.
    Find the form that owns this popup menu. }
  AForm := nil;
  if APopupMenu.PopupComponent is TControl then
    AForm := GetParentForm(TControl(APopupMenu.PopupComponent))
  else if APopupMenu.Owner is TCustomForm then
    AForm := TCustomForm(APopupMenu.Owner);

  { The popover parent must be a widget whose size_allocate runs through a
    GtkLayoutManager: popover children are presented ONLY by
    gtk_layout_manager_allocate -> allocate_native_children
    (gtklayoutmanager.c).  GtkWindow has a custom size_allocate that only
    allocates its set_child — a popover parented to the WINDOW is never
    presented (grab + Escape work, but nothing is drawn).  Use the form's
    content GtkBox (GtkBoxLayout) instead; gtk_widget_should_layout
    excludes surface-owning children, so the popover does not disturb the
    box layout. }
  { Fallback for programmatic popups (PopupComponent=nil, owner not a
    form — allowed by TPopupMenu.PopUp, e.g. tray icons). }
  if AForm = nil then
    AForm := Screen.ActiveCustomForm;
  if AForm = nil then
    AForm := Application.MainForm;

  if (AForm <> nil) and AForm.HandleAllocated then
  begin
    AFormWidget := PGtkWidget(TGtk4Window(AForm.Handle).GetBox);
    if AFormWidget = nil then
      AFormWidget := TGtk4Window(AForm.Handle).Widget;
  end
  else
    exit;


  { Set the popover parent to the form's content box }
  PGtkWidget(APopover)^.set_parent(AFormWidget);

  { Apply the menu icon visibility workaround to THIS popover (the rebuild
    path only walks the persistent one created in TGtk4Menu.CreateWidget). }
  Gtk4ForceMenuIconsVisible(APopover);
  Gtk4AttachMenuHintControllers(APopover, APopupMenu.Items);

  { Position the popover: TPopupMenu.PopUp passes SCREEN coordinates, but
    gtk_popover_set_pointing_to expects them relative to the popover's
    parent (the form content box).  ScreenToClient yields form CLIENT
    coordinates (below the menu bar); FBox starts at the window content
    origin, so add the client-area offset back. }
  APos := Point(X, Y);
  TGtk4Window(AForm.Handle).ScreenToClient(APos);
  with TGtk4Window(AForm.Handle).GetClientAreaOffset do
  begin
    Inc(APos.X, X);
    Inc(APos.Y, Y);
  end;
  ARect.x := APos.X;
  ARect.y := APos.Y;
  ARect.width := 1;
  ARect.height := 1;
  gtk4_popover_set_pointing_to(APopover, @ARect);

  { TPopupMenu.Alignment. GtkPopover CENTERS itself on the pointing-to
    rect, so unshifted popups behave like paCenter. Measure the popover's
    natural width (valid after set_parent) and shift by half of it via
    gtk_popover_set_offset: +w/2 puts the LEFT edge on the point (paLeft,
    the LCL default), -w/2 the RIGHT edge (paRight). RTL swaps left/right,
    same rule as gtk2's GtkWS_Popup. gtk2's vertical monitor clamp has no
    GTK4 equivalent duty: GDK popup slide/flip anchor hints already keep
    the surface visible. }
  begin
    AAlignment := APopupMenu.Alignment;
    if APopupMenu.UseRightToLeftAlignment then
    begin
      if AAlignment = paLeft then
        AAlignment := paRight
      else if AAlignment = paRight then
        AAlignment := paLeft;
    end;
    if AAlignment <> paCenter then
    begin
      { The popover itself is still visible=FALSE (popup() maps it later),
        and gtk_widget_measure reports 0 for invisible widgets. Its
        contents child IS visible, and its width is the visual menu box
        (padding included, shadow excluded) — exactly the edge Alignment
        must align. }
      AContents := gtk4_widget_get_first_child(APopover);
      if AContents <> nil then
      begin
        AMinW := 0;
        ANatW := 0;
        gtk4_widget_measure(AContents, GTK_ORIENTATION_HORIZONTAL, -1,
          @AMinW, @ANatW, nil, nil);
        case AAlignment of
          paLeft: gtk4_popover_set_offset(APopover, ANatW div 2, 0);
          paRight: gtk4_popover_set_offset(APopover, -(ANatW div 2), 0);
        end;
      end;
    end;
  end;

  { Prepare the nested loop and connect 'closed' BEFORE popup() — a popover
    that fails or closes synchronously must not leave the loop running. }
  FillChar(Info, SizeOf(Info), 0);
  Info.Menu := AMenuObj;
  Info.Closed := False;
  Info.Loop := g_main_loop_new(nil, False);
  HandlerId := g_signal_connect_data(APopover, 'closed',
    TGCallback(@Gtk4PopupMenuClosed), @Info, nil, G_CONNECT_DEFAULT);

  { Show the popover }
  gtk4_popover_popup(APopover);

  { Run a nested main loop until the popover closes.  While it runs, block
    model rebuilds for THIS menu (deferred rebuilds fire inside the nested
    loop and would destroy the open popup's widgets). }
  Gtk4ActivePopupMenu := APopupMenu;
  Gtk4ActivePopupWidget := APopover;
  try
    if not Info.Closed then
      g_main_loop_run(Info.Loop);
  finally
    Gtk4ActivePopupMenu := nil;
    Gtk4ActivePopupWidget := nil;
  end;

  g_main_loop_unref(Info.Loop);
  { A menu action may have destroyed the owning form (and with it the
    parent box and this popover) — validate before touching the widget. }
  if Gtk4IsWidget(PGObject(APopover)) then
  begin
    g_signal_handler_disconnect(APopover, HandlerId);
    { Unparent the popover after closing — the parent held the only
      reference (new_from_model returned a floating ref sunk by
      set_parent), so this also disposes the per-popup popover. }
    PGtkWidget(APopover)^.unparent;
  end;

  { Restore keyboard focus to the pre-menu control (win32 semantics) —
    GTK's fallback focus after the popover disappears lands on an
    arbitrary widget otherwise.  Skipped if a menu action moved focus to
    another (now active) window. }
  Gtk4RestoreFocusOwner(ASavedFocus);

  { Notify LCL }
  APopupMenu.Close;
end;

finalization
  if Gtk4DeferredRebuildId <> 0 then
  begin
    g_source_remove(Gtk4DeferredRebuildId);
    Gtk4DeferredRebuildId := 0;
  end;
  if Gtk4RetryTimerId <> 0 then
  begin
    g_source_remove(Gtk4RetryTimerId);
    Gtk4RetryTimerId := 0;
  end;
  FreeAndNil(Gtk4PendingMenuRebuilds);
  FreeAndNil(Gtk4RetryRebuilds);
  FreeAndNil(Gtk4RetryBatches);

end.
