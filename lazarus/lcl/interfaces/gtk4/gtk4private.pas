{
 *****************************************************************************
 *                               gtk4private.pas                             *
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

unit Gtk4Private;

{$mode objfpc}{$H+}
{$i gtk4defines.inc}

interface

uses
  Classes, SysUtils,
  // LCL
  Controls, LazGtk4, LazGLib2, LazGio2, LazGtk4_Compat;

const
  { Per-item data a widget keeps on the model item (GtkStringObject). The
    string list carries it over when it has to replace the item object
    (Put, Move, Exchange, Sort): a GtkStringObject cannot change its string. }
  Gtk4CLBStateKey = 'lcl-clb-state';        { Ord(TCheckBoxState); absent = cbUnchecked }
  Gtk4CLBDisabledKey = 'lcl-clb-disabled';  { 1 = disabled; absent = enabled }

type

  TGtkListStringsState = (glsItemCacheNeedsUpdate, glsCountNeedsUpdate);
  TGtkListStringsStates = set of TGtkListStringsState;

  { TGtkListStoreStringList }

  TGtkListStoreStringList = class(TStrings)
  private
    FChangeStamp: Integer;
    FColumnIndex: Integer;
    FGtkListStore: PGtkListStore;
    FOwner: TWinControl;
    FSorted: Boolean;
    FStates: TGtkListStringsStates;
    FCachedCount: Integer;
    FCachedCapacity: Integer;
    FCachedSize: Integer;
    FCachedItems: PGtkTreeIter;
    FUpdateCount: Integer;
  protected
    function GetCount: Integer; override;
    function Get(Index: Integer): String; override;
    function GetObject(Index: Integer): TObject; override;
    procedure Put(Index: Integer; const S: String); override;
    procedure PutObject(Index: Integer; AnObject: TObject); override;
    procedure SetSorted(Val: Boolean);
    procedure UpdateItemCache;
    procedure GrowCache;
    procedure ShrinkCache;
    procedure IncreaseChangeStamp;
  public
    constructor Create(AListStore: PGtkListStore;
                       ColumnIndex: Integer; AOwner: TWinControl);
    destructor Destroy; override;
    function Add(const S: String): Integer; override;
    procedure Assign(Source: TPersistent); override;
    procedure Clear; override;
    procedure Delete(Index: Integer); override;
    function Find(const S: String; out Index: Integer): Boolean;
    function IndexOf(const S: String): Integer; override;
    procedure Insert(Index: Integer; const S: String); override;
    procedure Move(CurIndex, NewIndex: Integer); override;
    procedure Sort;
    function IsEqual(List: TStrings): Boolean;
    procedure BeginUpdate;
    procedure EndUpdate;
  public
    property Sorted: Boolean read FSorted write SetSorted;
    property Owner: TWinControl read FOwner;
    property ChangeStamp: Integer read FChangeStamp;
  end;

  { TGtkStringListStrings — wraps GtkStringList as TStrings for GtkDropDown.
    Unlike TGtkListStoreStringList (which uses GtkListStore/TreeModel),
    this class uses the GtkStringList API (GListModel-based). }

  TGtkStringListStrings = class(TStrings)
  private
    FStringList: PGtkStringList;
    FOwner: TWinControl;
    FObjects: TFPList;
    FSorted: Boolean;
    FUpdateCount: Integer;
    function SortedInsertPos(const S: String): Integer;
    function OwnerWidget: TObject;
    function ItemSelected(Index: Integer): Boolean;
    procedure SelectItemNoNotify(Index: Integer);
    procedure GetItemData(Index: Integer; out AState, ADisabled: Pointer);
    procedure SetItemData(Index: Integer; AState, ADisabled: Pointer);
    procedure Reorder(const AOrder: array of Integer);
    function NoSelectionBefore: Boolean;
    procedure KeepNoSelection(WasNone: Boolean);
  protected
    function GetCount: Integer; override;
    function Get(Index: Integer): String; override;
    function GetObject(Index: Integer): TObject; override;
    procedure Put(Index: Integer; const S: String); override;
    procedure PutObject(Index: Integer; AnObject: TObject); override;
    procedure SetSorted(Val: Boolean);
  public
    constructor Create(AStringList: PGtkStringList; AOwner: TWinControl);
    destructor Destroy; override;
    function Add(const S: String): Integer; override;
    procedure Clear; override;
    procedure Delete(Index: Integer); override;
    procedure Insert(Index: Integer; const S: String); override;
    procedure Move(CurIndex, NewIndex: Integer); override;
    procedure Exchange(Index1, Index2: Integer); override;
    procedure Sort;
    procedure BeginUpdate;
    procedure EndUpdate;
  public
    property Sorted: Boolean read FSorted write SetSorted;
    property Owner: TWinControl read FOwner;
  end;

  { TGtk4MemoStrings }

  TGtk4MemoStrings = class(TStrings)
  private
    FGtkText : PGtkTextView;
    FGtkBuf: PGtkTextBuffer;
    FTimerMove: guint;
    FTimerSel: guint;
    FOwner: TWinControl;
    FQueueCursorMove: Integer;
    FQueueSelLength: Integer;
  protected
    function GetTextStr: string; override;
    function GetCount: integer; override;
    function Get(Index : Integer) : string; override;
    procedure Put(Index: Integer; const S: string); override;
  public
    constructor Create(TheOwner: TWinControl);
    destructor Destroy; override;
    procedure Assign(Source : TPersistent); override;
    procedure AddStrings(TheStrings: TStrings); override;
    procedure Clear; override;
    procedure Delete(Index : integer); override;
    procedure Insert(Index : integer; const S: string); override;
    procedure SetTextStr(const Value: string); override;
    procedure LoadFromFile(const FileName: string); override;
    procedure SaveToFile(const FileName: string); override;
    procedure QueueCursorMove(APosition: Integer);
    procedure QueueSelectLength(ALength: Integer);
  public
    property Owner: TWinControl read FOwner;
    property QueueSelLength: Integer read FQueueSelLength;
  end;

implementation
uses StdCtrls, CheckLst, LCLProc, LazLoggerBase, LazTracer, LazGObject2, gtk4widgets, gtk4procs, Gtk4WSStdCtrls, Gtk4WSCheckLst;

{*************************************************************}
{                      TGtkListStoreStringList methods             }
{*************************************************************}

{------------------------------------------------------------------------------
  Method: TGtkListStoreStringList.Create
  Params:
  Returns:

 ------------------------------------------------------------------------------}
constructor TGtkListStoreStringList.Create(AListStore: PGtkListStore;
  ColumnIndex: Integer; AOwner: TWinControl);
begin
  inherited Create;
  if AListStore = nil
  then RaiseGDBException('TGtkListStoreStringList.Create Unspecified list store');

  FGtkListStore := AListStore;

  if (ColumnIndex < 0) or (ColumnIndex >= gtk_tree_model_get_n_columns(PGtkTreeModel(FGtkListStore))) then
    RaiseGDBException('TGtkListStoreStringList.Create Invalid Column Index');
  FColumnIndex := ColumnIndex;

  if AOwner = nil then
    RaiseGDBException('TGtkListStoreStringList.Create Unspecified owner');
  FOwner := AOwner;
  FStates := [glsItemCacheNeedsUpdate, glsCountNeedsUpdate];
end;

destructor TGtkListStoreStringList.Destroy;
begin
  FGtkListStore := nil;
  // don't destroy the widgets
  ReAllocMem(FCachedItems, 0);
  inherited Destroy;
end;

function TGtkListStoreStringList.Add(const S: String): Integer;
begin
  if FSorted then
    Find(S, Result)
  else
    Result := Count;

  Insert(Result, S);
end;

{------------------------------------------------------------------------------
  Method: TGtkListStringList.SetSorted
  Params:
  Returns:

 ------------------------------------------------------------------------------}
procedure TGtkListStoreStringList.SetSorted(Val: Boolean);
var
  i: Integer;
begin
  if Val = FSorted then Exit;

  FSorted := Val;
  if not FSorted then Exit;

  for i := 0 to Count - 2 do
  begin
    if AnsiCompareText(Strings[i], Strings[i + 1]) < 0 then
    begin
      Sort;
      Break;
    end;
  end;
end;

{------------------------------------------------------------------------------
  procedure TGtkListStoreStringList.RemoveAllCallbacks;

 ------------------------------------------------------------------------------}

procedure TGtkListStoreStringList.UpdateItemCache;
var
  i: Integer;
begin
  if not (glsItemCacheNeedsUpdate in FStates) then exit;

  FCachedSize := Count;
  FCachedCapacity := Count;
  ReAllocMem(FCachedItems, SizeOf(TGtkTreeIter) * FCachedCapacity);
  if FGtkListStore <> nil then
    for I := 0 to FCachedSize - 1 do
      gtk_tree_model_iter_nth_child(PGtkTreeModel(FGtkListStore),
        @FCachedItems[i], nil, I);
  Exclude(FStates, glsItemCacheNeedsUpdate);
end;

procedure TGtkListStoreStringList.GrowCache;
begin
  FCachedCapacity := ((FCachedCapacity * 5) div 4) + 10;
  ReAllocMem(FCachedItems, SizeOf(TGtkTreeIter) * FCachedCapacity);
end;

procedure TGtkListStoreStringList.ShrinkCache;
begin
  FCachedCapacity := FCachedSize + 1;
  ReAllocMem(FCachedItems, SizeOf(TGtkTreeIter) * FCachedCapacity);
end;

procedure TGtkListStoreStringList.IncreaseChangeStamp;
begin
  if FChangeStamp < High(FChangeStamp) then
    Inc(FChangeStamp)
  else
    FChangeStamp := Low(FChangeStamp);
end;

procedure TGtkListStoreStringList.PutObject(Index: Integer; AnObject: TObject);
var
  ListItem: TGtkTreeIter;
begin
  if (Index < 0) or (Index >= Count)
  then begin
    RaiseGDBException('TGtkListStoreStringList.PutObject Out of bounds.');
    Exit;
  end;

  if FGtkListStore = nil then Exit;

  UpdateItemCache;
  ListItem := FCachedItems[Index];
  gtk_list_store_set(FGtkListStore, @ListItem, [FColumnIndex + 1, Pointer(AnObject), -1]);
  IncreaseChangeStamp;
end;

{------------------------------------------------------------------------------
  Method: TGtkListStoreStringList.Sort
  Params:
  Returns:

 ------------------------------------------------------------------------------}
procedure TGtkListStoreStringList.Sort;
var
  sl: TStringList;
  OldSorted: Boolean;
begin
  BeginUpdate;
  // sort internally (sorting in the widget would be slow and unpretty ;)
  sl := TStringList.Create;
  sl.Assign(Self);
  sl.Sort;
  OldSorted := Sorted;
  FSorted := False;
  Assign(sl);
  FSorted := OldSorted;
  sl.Free;
  EndUpdate;
end;

function TGtkListStoreStringList.IsEqual(List: TStrings): Boolean;
var
  i, Cnt: Integer;
begin
  if List = Self then Exit(True);
  if List = nil then Exit(False);

  Cnt := Count;
  if (Cnt <> List.Count) then Exit(False);

  for i := 0 to Cnt - 1 do
  begin
    if Strings[i] <> List[i] then Exit(False);
    if Objects[i] <> List.Objects[i] then Exit(False);
  end;

  Result := True;
end;

procedure TGtkListStoreStringList.BeginUpdate;
begin
  Inc(FUpdateCount);
end;

procedure TGtkListStoreStringList.EndUpdate;
begin
  Dec(FUpdateCount);
end;

{------------------------------------------------------------------------------
  Method: TGtkListStoreStringList.Assign
  Params:
  Returns:

 ------------------------------------------------------------------------------}
procedure TGtkListStoreStringList.Assign(Source: TPersistent);
var
  i, Cnt: Integer;
  CmpList: TStrings;
  OldSorted: Boolean;
begin
  if (Source = Self) or (Source = nil) then Exit;

  if ((Source is TGtkListStoreStringList)
  and (TGtkListStoreStringList(Source).FGtkListStore = FGtkListStore)) then
    RaiseGDBException('TGtkListStoreStringList.Assign: There are 2 lists with the same FGtkListStore');

  BeginUpdate;
  OldSorted := Sorted;
  CmpList := nil;
  try
    if Source is TStrings then
    begin
      // clearing and resetting can change other properties of the widget,
      // => don't change if the content is already the same
      if Sorted then
      begin
        CmpList := TStringList.Create;
        CmpList.Assign(TStrings(Source));
        TStringList(CmpList).Sort;
      end
      else
        CmpList := TStrings(Source);

      if IsEqual(CmpList) then Exit;

      Clear;
      FSorted := False;
      Cnt := TStrings(Source).Count;
      for i := 0 to Cnt - 1 do
      begin
        AddObject(CmpList[i], CmpList.Objects[i]);
      end;
      { Sorted state is saved/restored via OldSorted/fSorted.
        Other settings (selection, etc.) are not restored — same as GTK2. }

      // Do not call inherited Assign as it does things we do not want to happen
    end
    else
      inherited Assign(Source);
  finally
    fSorted := OldSorted;
    if CmpList <> Source
    then CmpList.Free;

    EndUpdate;
  end;
end;

{------------------------------------------------------------------------------
  Method: TGtkListStoreStringList.Get
  Params:
  Returns:

 ------------------------------------------------------------------------------}
function TGtkListStoreStringList.Get(Index: Integer): String;
var
  Item: PChar;
  ListItem: TGtkTreeIter;
begin
  Result := '';
  if (Index < 0) or (Index >= Count)
  then begin
    RaiseGDBException('TGtkListStoreStringList.Get Out of bounds.');
    Exit;
  end;

  if not Assigned(FOwner) or not FOwner.HandleAllocated then
  begin
    {$IFDEF GTK4DEBUGCORE}
    DebugLn('TGtkListStoreStringList.Get exiting, no owner or handle ');
    {$ENDIF}
    exit;
  end;
  UpdateItemCache;
  ListItem := FCachedItems[Index];

  Item := nil;

  if Gtk4IsWidget(TGtk4Widget(FOwner.Handle).Widget) and
      (wtTreeModel in TGtk4Widget(FOwner.Handle).WidgetType) then
    gtk_tree_model_get(PGtkTreeModel(FGtkListStore), @ListItem, [FColumnIndex, @Item, -1]);

  if Item = nil then
    Exit('');

  Result := Item;

  g_free(Item);
end;

function TGtkListStoreStringList.GetObject(Index: Integer): TObject;
var
  ListItem: TGtkTreeIter;
begin
  Result := nil;
  if (Index < 0) or (Index >= Count)
  then begin
    RaiseGDBException('TGtkListStoreStringList.GetObject Out of bounds.');
    Exit(nil);
  end;
  if FGtkListStore = nil then Exit(nil);

  if not Assigned(FOwner) or not FOwner.HandleAllocated then
  begin
    exit(nil);
  end;

  UpdateItemCache;
  ListItem := FCachedItems[Index];
  if Gtk4IsWidget(TGtk4Widget(FOwner.Handle).Widget) and
    (wtTreeModel in TGtk4Widget(FOwner.Handle).WidgetType) then
      gtk_tree_model_get(PGtkTreeModel(FGtkListStore), @ListItem, [FColumnIndex + 1, @Result, -1]);
end;

procedure TGtkListStoreStringList.Put(Index: Integer; const S: String);
var
  ListItem: TGtkTreeIter;
begin
  if (Index < 0) or (Index >= Count)
  then begin
    RaiseGDBException('TGtkListStoreStringList.Put Out of bounds.');
    Exit;
  end;
  if FGtkListStore = nil then Exit;

  UpdateItemCache;
  ListItem := FCachedItems[Index];
  gtk_list_store_set(FGtkListStore, @ListItem, [FColumnIndex, PChar(S), -1]);
  IncreaseChangeStamp;
end;

{------------------------------------------------------------------------------
  Method: TGtkListStoreStringList.GetCount
  Params:
  Returns:

 ------------------------------------------------------------------------------}
function TGtkListStoreStringList.GetCount: Integer;
begin
  if (glsCountNeedsUpdate in FStates) then
  begin
    if FGtkListStore <> nil then
      FCachedCount := gtk_tree_model_iter_n_children(PGtkTreeModel(FGtkListStore), nil)
    else
      FCachedCount := 0;
    Exclude(FStates, glsCountNeedsUpdate);
  end;
  Result := FCachedCount;
end;

{------------------------------------------------------------------------------
  Method: TGtkListStoreStringList.Clear
  Params:
  Returns:

 ------------------------------------------------------------------------------}
procedure TGtkListStoreStringList.Clear;
begin
  { Lock the widget to avoid trigger events.
    Note: Assign/Clear is called inside CreateHandle before Handle is set }
  if FOwner.HandleAllocated then
  begin
    TGtk4Widget(FOwner.Handle).BeginUpdate;
    try
      gtk_list_store_clear(FGtkListStore);
      { Resize columns to optimal width. See issue #17837 }
      if wtListBox in TGtk4Widget(FOwner.Handle).WidgetType then
        gtk_tree_view_columns_autosize(PGtkTreeView(TGtk4Widget(FOwner.Handle).GetContainerWidget));
    finally
      TGtk4Widget(FOwner.Handle).EndUpdate;
    end;
  end;

  IncreaseChangeStamp;

  ReAllocMem(FCachedItems, 0);
  FCachedCapacity := 0;
  FCachedSize := 0;
  Exclude(FStates, glsItemCacheNeedsUpdate);
  FCachedCount := 0;
  Exclude(FStates, glsCountNeedsUpdate);
end;

{------------------------------------------------------------------------------
  Method: TGtkListStoreStringList.Delete
  Params:
  Returns:

 ------------------------------------------------------------------------------}
procedure TGtkListStoreStringList.Delete(Index: Integer);
var
  ListItem: TGtkTreeIter;
begin
  if not (glsItemCacheNeedsUpdate in FStates) then
    ListItem := FCachedItems[Index]
  else
    gtk_tree_model_iter_nth_child(PGtkTreeModel(FGtkListStore), @ListItem, nil, Index);

  TGtk4Widget(FOwner.Handle).BeginUpdate;
  gtk_list_store_remove(FGtkListStore, @ListItem);
  TGtk4Widget(FOwner.Handle).EndUpdate;
  IncreaseChangeStamp;

  if not (glsCountNeedsUpdate in FStates) then
    Dec(FCachedCount);
  if (not (glsItemCacheNeedsUpdate in FStates)) and (Index = Count) then
  begin
    // cache is valid and the last item was deleted -> just remove last item
    Dec(FCachedSize);
    if (FCachedSize < FCachedCapacity div 2) then
      ShrinkCache;
  end
  else
    Include(FStates, glsItemCacheNeedsUpdate);

  if wtComboBox in TGtk4Widget(FOwner.Handle).WidgetType then
  begin
    TGtk4WSCustomComboBox.SetText(FOwner, '');
    //Update the internal Index cache
    // PInteger(WidgetInfo^.UserData)^ := -1;
  end;
end;

function TGtkListStoreStringList.Find(const S: String; out Index: Integer): Boolean;
var
  L, R, I: Integer;
  CompareRes: Integer;
begin
  Result := False;
  // Use binary search.
  L := 0;
  R := Count - 1;
  while (L <= R) do
  begin
    I := L + (R - L) div 2;
    CompareRes := AnsiCompareText(S, Strings[I]);
    if (CompareRes > 0) then
      L := I + 1
    else
    begin
      R := I - 1;
      if (CompareRes = 0) then
      begin
        Result := True;
        L := I; // forces end of while loop
      end;
    end;
  end;
  Index := L;
end;

function TGtkListStoreStringList.IndexOf(const S: String): Integer;
begin
  Result := -1;
  BeginUpdate;
  if FSorted then
  begin
    //Binary Search
    if not Find(S, Result) then
      Result := -1;
  end else
    Result := inherited IndexOf(S);
  EndUpdate;
end;

{------------------------------------------------------------------------------
  Method: TGtkListStoreStringList.Insert
  Params:
  Returns:

 ------------------------------------------------------------------------------}
procedure TGtkListStoreStringList.Insert(Index: Integer; const S: String);
var
  li: TGtkTreeIter;
begin
  if (Index < 0) or (Index > Count)
  then begin
    RaiseGDBException('TGtkListStoreStringList.Insert: Index ' + IntToStr(Index) + ' out of bounds. Count=' + IntToStr(Count));
    Exit;
  end;

  if Owner = nil
  then begin
    RaiseGDBException('TGtkListStoreStringList.Insert Unspecified owner');
    Exit;
  end;

  BeginUpdate;
  try
    // this call is few times faster than gtk_list_store_insert, gtk_list_store_set
    gtk_list_store_insert_with_values(FGtkListStore, @li, Index, [FColumnIndex, PChar(S), -1]);
    IncreaseChangeStamp;


    if not (glsCountNeedsUpdate in FStates) then
      Inc(FCachedCount);

    if (not (glsItemCacheNeedsUpdate in FStates)) and (Index = Count - 1) then
    begin
      // cache is valid and item was added as last
      // Add item to cache (instead of updating the whole cache)
      // This accelerates Assign.
      if FCachedSize = FCachedCapacity then GrowCache;
      FCachedItems[FCachedSize] := li;
      Inc(FCachedSize);
    end
    else
      Include(FStates, glsItemCacheNeedsUpdate);
  finally
    EndUpdate;
  end;
end;

procedure TGtkListStoreStringList.Move(CurIndex, NewIndex: Integer);
const
  AState: Array[Boolean] of TCheckBoxState = (cbUnchecked, cbChecked);
var
  AItemChecked: Boolean;
begin
  if FOwner is TCheckListBox then
    AItemChecked := TCheckListBox(FOwner).Checked[CurIndex];
  inherited Move(CurIndex, NewIndex);
  if FOwner is TCheckListBox then
    TGtk4WSCustomCheckListBox.SetState(TCustomCheckListBox(FOwner),
      NewIndex, AState[AItemChecked]);

end;

{*************************************************************}
{                  TGtkStringListStrings methods               }
{*************************************************************}

constructor TGtkStringListStrings.Create(AStringList: PGtkStringList;
  AOwner: TWinControl);
begin
  inherited Create;
  FStringList := AStringList;
  FOwner := AOwner;
  FObjects := TFPList.Create;
  FSorted := False;
  FUpdateCount := 0;
end;

destructor TGtkStringListStrings.Destroy;
begin
  FObjects.Free;
  inherited Destroy;
end;

function TGtkStringListStrings.GetCount: Integer;
begin
  if FStringList <> nil then
    Result := g_list_model_get_n_items(PGListModel(FStringList))
  else
    Result := 0;
end;

function TGtkStringListStrings.Get(Index: Integer): String;
var
  P: Pgchar;
begin
  Result := '';
  if (Index < 0) or (Index >= Count) then
  begin
    RaiseGDBException('TGtkStringListStrings.Get Out of bounds.');
    Exit;
  end;
  P := gtk4_string_list_get_string(FStringList, guint(Index));
  if P <> nil then
    Result := StrPas(P);
end;

function TGtkStringListStrings.GetObject(Index: Integer): TObject;
begin
  Result := nil;
  if (Index < 0) or (Index >= FObjects.Count) then Exit;
  Result := TObject(FObjects[Index]);
end;

{ The widget behind the list, or nil without a handle. }
function TGtkStringListStrings.OwnerWidget: TObject;
begin
  Result := nil;
  if (FOwner <> nil) and FOwner.HandleAllocated then
    Result := TObject(FOwner.Handle);
end;

function TGtkStringListStrings.ItemSelected(Index: Integer): Boolean;
var
  W: TObject;
begin
  Result := False;
  W := OwnerWidget;
  if W = nil then Exit;
  if W is TGtk4ListBox then
    Result := TGtk4ListBox(W).GetItemSelected(Index)
  else if W is TGtk4DropDown then
    Result := TGtk4DropDown(W).ItemIndex = Index
  else if W is TGtk4ComboBox then
    Result := TGtk4ComboBox(W).ModelIndex = Index;
end;

{ Call inside BeginUpdate: restores a selection the model dropped because the
  item object was replaced. Not a change the LCL has to hear about. }
procedure TGtkStringListStrings.SelectItemNoNotify(Index: Integer);
var
  W: TObject;
begin
  W := OwnerWidget;
  if W = nil then Exit;
  if W is TGtk4ListBox then
    TGtk4ListBox(W).SelectItem(Index, True)
  else if W is TGtk4DropDown then
    TGtk4DropDown(W).ItemIndex := Index
  else if W is TGtk4ComboBox then
    TGtk4ComboBox(W).ModelIndex := Index;
end;

procedure TGtkStringListStrings.GetItemData(Index: Integer; out AState,
  ADisabled: Pointer);
var
  Item: PGObject;
begin
  AState := nil;
  ADisabled := nil;
  if (FStringList = nil) or (Index < 0) or (Index >= Count) then Exit;
  Item := PGObject(g_list_model_get_item(PGListModel(FStringList), guint(Index)));
  if Item = nil then Exit;
  AState := g_object_get_data(Item, Gtk4CLBStateKey);
  ADisabled := g_object_get_data(Item, Gtk4CLBDisabledKey);
  g_object_unref(Item);
end;

procedure TGtkStringListStrings.SetItemData(Index: Integer; AState,
  ADisabled: Pointer);
var
  Item: PGObject;
begin
  if (AState = nil) and (ADisabled = nil) then Exit; { a new item has neither }
  if (FStringList = nil) or (Index < 0) or (Index >= Count) then Exit;
  Item := PGObject(g_list_model_get_item(PGListModel(FStringList), guint(Index)));
  if Item = nil then Exit;
  g_object_set_data(Item, Gtk4CLBStateKey, AState);
  g_object_set_data(Item, Gtk4CLBDisabledKey, ADisabled);
  g_object_unref(Item);
end;

procedure TGtkStringListStrings.Put(Index: Integer; const S: String);
var
  Arr: array[0..1] of Pgchar;
  WasSelected, ShowsItem: Boolean;
  AState, ADisabled: Pointer;
  W: TObject;
  Committed: Integer;
begin
  if (Index < 0) or (Index >= Count) then
  begin
    RaiseGDBException('TGtkStringListStrings.Put Out of bounds.');
    Exit;
  end;
  { GtkStringList cannot change a string in place: the item object is
    replaced, and with it the selection model drops the selection and the
    per-item data is gone. Changing a caption is neither a selection change
    nor a state change, so carry both over, unreported. }
  if Get(Index) = S then Exit; { nothing to replace }
  BeginUpdate;
  try
    WasSelected := ItemSelected(Index);
    GetItemData(Index, AState, ADisabled);
    W := OwnerWidget;
    { an editable combo showing this item shows its new caption afterwards
      (qt5). While dropped down the model's selection is only a preview: the
      committed row is the one the edit shows. }
    Committed := -1;
    ShowsItem := False;
    if (W <> nil) and (W is TGtk4ComboBox) then
    begin
      Committed := TGtk4ComboBox(W).CommittedIndex;
      ShowsItem := (TGtk4ComboBox(W).ItemIndex = Index) and
        (TGtk4ComboBox(W).Text = Get(Index));
    end;
    Arr[0] := Pgchar(PChar(S));
    Arr[1] := nil;
    { splice: remove 1 item at Index, insert 1 replacement }
    gtk4_string_list_splice(FStringList, guint(Index), 1, @Arr[0]);
    SetItemData(Index, AState, ADisabled);
    { the row was bound inside the splice, before its data was back }
    if (W <> nil) and (W is TGtk4CheckListBox) then
      TGtk4CheckListBox(W).SyncRow(Index);
    if WasSelected then
      SelectItemNoNotify(Index);
    if (W <> nil) and (W is TGtk4ComboBox) then
    begin
      TGtk4ComboBox(W).CommittedIndex := Committed;
      if ShowsItem then
        TGtk4ComboBox(W).Text := S;
    end;
  finally
    EndUpdate;
  end;
end;

procedure TGtkStringListStrings.PutObject(Index: Integer; AnObject: TObject);
begin
  if (Index < 0) or (Index >= FObjects.Count) then Exit;
  FObjects[Index] := Pointer(AnObject);
end;

procedure TGtkStringListStrings.SetSorted(Val: Boolean);
begin
  if FSorted = Val then Exit;
  FSorted := Val;
  if FSorted then Sort;
end;

{ GtkDropDown owns a GtkSingleSelection with autoselect on and offers no way
  to turn it off: the first item added to an empty list becomes selected. For
  the LCL a combo without a selection stays at ItemIndex = -1 until the
  application or the user picks something (qt5, gtk2). }
function TGtkStringListStrings.NoSelectionBefore: Boolean;
var
  W: TObject;
begin
  W := OwnerWidget;
  Result := (W <> nil) and (W is TGtk4DropDown) and (TGtk4DropDown(W).ItemIndex < 0);
end;

procedure TGtkStringListStrings.KeepNoSelection(WasNone: Boolean);
var
  W: TObject;
begin
  if not WasNone then Exit;
  W := OwnerWidget;
  if (W <> nil) and (W is TGtk4DropDown) and (TGtk4DropDown(W).ItemIndex >= 0) then
    TGtk4DropDown(W).ItemIndex := -1;
end;

function TGtkStringListStrings.Add(const S: String): Integer;
var
  WasNone: Boolean;
begin
  if FSorted then
  begin
    { the list is kept sorted: insert at the position that keeps it so and
      return that position (TStringList.Add semantics) }
    Result := SortedInsertPos(S);
    Insert(Result, S);
  end else
  begin
    Result := Count;
    { A model change is not a user selection: the first item of a single
      selection model gets auto-selected and would be reported as a change.
      TStrings.Assign/AddStrings call the non-virtual TStrings.BeginUpdate,
      not ours, so guard here like Insert does. }
    BeginUpdate;
    try
      WasNone := NoSelectionBefore;
      gtk4_string_list_append(FStringList, Pgchar(PChar(S)));
      FObjects.Add(nil);
      KeepNoSelection(WasNone);
    finally
      EndUpdate;
    end;
  end;
end;

procedure TGtkStringListStrings.Clear;
var
  Cnt: Integer;
begin
  Cnt := Count;
  if Cnt > 0 then
  begin
    if FOwner.HandleAllocated then
      TGtk4Widget(FOwner.Handle).BeginUpdate;
    try
      gtk4_string_list_splice(FStringList, 0, guint(Cnt), nil);
      if FOwner.HandleAllocated and (TGtk4Widget(FOwner.Handle) is TGtk4ListBox) then
        TGtk4ListBox(FOwner.Handle).ItemsCleared;
    finally
      if FOwner.HandleAllocated then
        TGtk4Widget(FOwner.Handle).EndUpdate;
    end;
  end;
  FObjects.Clear;
end;

procedure TGtkStringListStrings.Delete(Index: Integer);
begin
  if (Index < 0) or (Index >= Count) then
  begin
    RaiseGDBException('TGtkStringListStrings.Delete Out of bounds.');
    Exit;
  end;
  if FOwner.HandleAllocated then
    TGtk4Widget(FOwner.Handle).BeginUpdate;
  gtk4_string_list_remove(FStringList, guint(Index));
  if FOwner.HandleAllocated and (TGtk4Widget(FOwner.Handle) is TGtk4ComboBox) then
    TGtk4ComboBox(FOwner.Handle).ItemsShifted(Index, -1);
  if FOwner.HandleAllocated then
    TGtk4Widget(FOwner.Handle).EndUpdate;
  if (Index < FObjects.Count) then
    FObjects.Delete(Index);
end;

procedure TGtkStringListStrings.Insert(Index: Integer; const S: String);
var
  Arr: array[0..1] of Pgchar;
  WasNone: Boolean;
  W: TObject;
begin
  if (Index < 0) or (Index > Count) then
  begin
    RaiseGDBException('TGtkStringListStrings.Insert Out of bounds.');
    Exit;
  end;
  BeginUpdate;
  try
    WasNone := NoSelectionBefore;
    Arr[0] := Pgchar(PChar(S));
    Arr[1] := nil;
    { the object slot first: GTK binds visible rows inside the splice }
    if Index <= FObjects.Count then
      FObjects.Insert(Index, nil)
    else
      FObjects.Add(nil);
    gtk4_string_list_splice(FStringList, guint(Index), 0, @Arr[0]);
    W := OwnerWidget;
    if (W <> nil) and (W is TGtk4ComboBox) then
      TGtk4ComboBox(W).ItemsShifted(Index, 1);
    KeepNoSelection(WasNone);
  finally
    EndUpdate;
  end;
end;

{ First position after all items that compare <= S, with the comparison a
  default TStringList uses (not case sensitive), i.e. the order Sort produces. }
function TGtkStringListStrings.SortedInsertPos(const S: String): Integer;
var
  L, H, M: Integer;
begin
  L := 0;
  H := Count;
  while L < H do
  begin
    M := (L + H) div 2;
    if AnsiCompareText(Get(M), S) <= 0 then
      L := M + 1
    else
      H := M;
  end;
  Result := L;
end;

{ Rebuild the list so that position i holds the old item AOrder[i], carrying
  each item's object, per-item data and selection along. One guarded model
  change: nothing is reported to the LCL. }
procedure TGtkStringListStrings.Reorder(const AOrder: array of Integer);
var
  N, i, Lo, Hi, Cnt, Committed: Integer;
  Strs: array of String;
  Arr: array of Pgchar;
  Objs, States, Disableds: array of Pointer;
  Sels: array of Boolean;
  W: TObject;
begin
  N := Count;
  if (N <= 1) or (Length(AOrder) <> N) then Exit;
  { only the rows between the first and the last one that move are replaced,
    in one splice of equal size: GTK then keeps the scroll position, and rows
    it binds inside the splice already see the final strings and objects }
  Lo := 0;
  while (Lo < N) and (AOrder[Lo] = Lo) do Inc(Lo);
  if Lo >= N then Exit;
  Hi := N - 1;
  while AOrder[Hi] = Hi do Dec(Hi);
  Cnt := Hi - Lo + 1;
  SetLength(Strs, Cnt);
  SetLength(Arr, Cnt + 1);
  SetLength(Objs, Cnt);
  SetLength(States, Cnt);
  SetLength(Disableds, Cnt);
  SetLength(Sels, N);
  BeginUpdate;
  try
    W := OwnerWidget;
    Committed := -1;
    if (W <> nil) and (W is TGtk4ComboBox) then
      Committed := TGtk4ComboBox(W).CommittedIndex;
    for i := 0 to N - 1 do
      Sels[i] := ItemSelected(AOrder[i]);
    for i := 0 to Cnt - 1 do
    begin
      Strs[i] := Get(AOrder[Lo + i]);
      Objs[i] := Pointer(GetObject(AOrder[Lo + i]));
      GetItemData(AOrder[Lo + i], States[i], Disableds[i]);
    end;
    for i := 0 to Cnt - 1 do
    begin
      Arr[i] := Pgchar(PChar(Strs[i]));
      if Lo + i < FObjects.Count then
        FObjects[Lo + i] := Objs[i];
    end;
    Arr[Cnt] := nil;
    gtk4_string_list_splice(FStringList, guint(Lo), guint(Cnt), @Arr[0]);
    for i := 0 to Cnt - 1 do
      SetItemData(Lo + i, States[i], Disableds[i]);
    { rows were bound inside the splice, before their data was back }
    if (W <> nil) and (W is TGtk4CheckListBox) then
      TGtk4CheckListBox(W).SyncRow(-1);
    { the selection models dropped (GtkDropDown: replaced) the selection of
      replaced rows }
    if (W <> nil) and (W is TGtk4ComboBox) then
      TGtk4ComboBox(W).ModelIndex := -1
    else if (W <> nil) and (W is TGtk4DropDown) then
      TGtk4DropDown(W).ItemIndex := -1;
    for i := 0 to N - 1 do
      if Sels[i] then
        SelectItemNoNotify(i);
    { an editable combo: the committed row follows its item }
    if (W <> nil) and (W is TGtk4ComboBox) then
    begin
      TGtk4ComboBox(W).CommittedIndex := -1;
      if Committed >= 0 then
        for i := 0 to N - 1 do
          if AOrder[i] = Committed then
          begin
            TGtk4ComboBox(W).CommittedIndex := i;
            Break;
          end;
    end;
  finally
    EndUpdate;
  end;
end;

procedure TGtkStringListStrings.Move(CurIndex, NewIndex: Integer);
var
  Order: array of Integer;
  N, i, k: Integer;
begin
  N := Count;
  if (CurIndex < 0) or (CurIndex >= N) or (NewIndex < 0) or (NewIndex >= N) then
  begin
    RaiseGDBException('TGtkStringListStrings.Move Out of bounds.');
    Exit;
  end;
  if CurIndex = NewIndex then Exit;
  { the inherited Delete + Insert would create a new item object and lose
    the item's selection and per-item data }
  SetLength(Order, N);
  k := 0;
  for i := 0 to N - 1 do
  begin
    if i = NewIndex then
    begin
      Order[i] := CurIndex;
      Continue;
    end;
    if k = CurIndex then Inc(k);
    Order[i] := k;
    Inc(k);
  end;
  Reorder(Order);
end;

procedure TGtkStringListStrings.Exchange(Index1, Index2: Integer);
var
  Order: array of Integer;
  N, i: Integer;
begin
  N := Count;
  if (Index1 < 0) or (Index1 >= N) or (Index2 < 0) or (Index2 >= N) then
  begin
    RaiseGDBException('TGtkStringListStrings.Exchange Out of bounds.');
    Exit;
  end;
  if Index1 = Index2 then Exit;
  SetLength(Order, N);
  for i := 0 to N - 1 do
    Order[i] := i;
  Order[Index1] := Index2;
  Order[Index2] := Index1;
  Reorder(Order);
end;

function Gtk4StringListSortCompare(List: TStringList; Index1, Index2: Integer): Integer;
begin
  { not case sensitive, like a default TStringList; equal strings keep their order }
  Result := AnsiCompareText(List[Index1], List[Index2]);
  if Result = 0 then
    Result := PtrInt(List.Objects[Index1]) - PtrInt(List.Objects[Index2]);
end;

procedure TGtkStringListStrings.Sort;
var
  TmpList: TStringList;
  Order: array of Integer;
  i, N: Integer;
  Changed: Boolean;
begin
  N := Count;
  if N <= 1 then Exit;
  TmpList := TStringList.Create;
  try
    { sort the old positions by their strings }
    for i := 0 to N - 1 do
      TmpList.AddObject(Get(i), TObject(PtrInt(i)));
    TmpList.CustomSort(@Gtk4StringListSortCompare);
    SetLength(Order, N);
    Changed := False;
    for i := 0 to N - 1 do
    begin
      Order[i] := Integer(PtrInt(TmpList.Objects[i]));
      if Order[i] <> i then Changed := True;
    end;
  finally
    TmpList.Free;
  end;
  if Changed then
    Reorder(Order);
end;

procedure TGtkStringListStrings.BeginUpdate;
begin
  Inc(FUpdateCount);
  if (FUpdateCount = 1) and FOwner.HandleAllocated then
    TGtk4Widget(FOwner.Handle).BeginUpdate;
end;

procedure TGtkStringListStrings.EndUpdate;
begin
  Dec(FUpdateCount);
  if (FUpdateCount = 0) and FOwner.HandleAllocated then
    TGtk4Widget(FOwner.Handle).EndUpdate;
end;

function UpdateMemoCursorCB(AStrings: TGtk4MemoStrings): gboolean; cdecl;
var
  TextMark: PGtkTextMark;
  CursorIter: TGtkTextIter;
begin
  Result := False; // stop this timer

  if (AStrings = nil) or (AStrings.FGtkBuf = nil) or (AStrings.FGtkText = nil) then
    exit;

  if AStrings.FQueueCursorMove = -1 then
  begin
    // always scroll so the cursor is visible
    TextMark := gtk_text_buffer_get_insert(AStrings.FGtkBuf);
    gtk_text_buffer_get_iter_at_mark(AStrings.FGtkBuf, @CursorIter, TextMark);
  end
  else begin
    // SelStart was used and we should move to that location
    gtk_text_buffer_get_iter_at_offset(AStrings.FGtkBuf, @CursorIter, AStrings.FQueueCursorMove);
    gtk_text_buffer_place_cursor(AStrings.FGtkBuf, @CursorIter); // needed to move the cursor
    TextMark := gtk_text_buffer_get_insert(AStrings.FGtkBuf);
  end;
  gtk_text_view_scroll_to_mark(AStrings.FGtkText, TextMark, 0, True, 0, 1);

  AStrings.FQueueCursorMove := 0;
  AStrings.FTimerMove := 0; { timer auto-removed on False return; clear ID }
end;

function UpdateMemoSelLengthCB(AStrings: TGtk4MemoStrings): gboolean; cdecl;
var
  TextMark: PGtkTextMark;
  StartIter,
  EndIter: TGtkTextIter;
  Offset: Integer;
begin
  Result := False; // stop this timer

  if (AStrings = nil) or (AStrings.FGtkBuf = nil) then
    exit;

  TextMark := gtk_text_buffer_get_insert(AStrings.FGtkBuf);
  gtk_text_buffer_get_iter_at_mark(AStrings.FGtkBuf, @StartIter, TextMark);

  Offset := gtk_text_iter_get_offset(@StartIter);

  gtk_text_buffer_get_iter_at_offset(AStrings.FGtkBuf, @EndIter, Offset+AStrings.FQueueSelLength);

  gtk_text_buffer_select_range(AStrings.FGtkBuf, @StartIter, @EndIter);

  AStrings.FQueueSelLength := -1;
  AStrings.FTimerSel := 0; { timer auto-removed on False return; clear ID }
end;

function TGtk4MemoStrings.GetTextStr: string;
var
  StartIter, EndIter: TGtkTextIter;
  AText: PgChar;
begin
  Result := '';
  gtk_text_buffer_get_start_iter(FGtkBuf, @StartIter);
  gtk_text_buffer_get_end_iter(FGtkBuf, @EndIter);

  AText := gtk_text_iter_get_text(@StartIter, @EndIter);
  Result := StrPas(AText);
  if AText <> nil then
    g_free(AText);
end;

function TGtk4MemoStrings.GetCount: integer;
begin
  Result := gtk_text_buffer_get_line_count(FGtkBuf);
  if Get(Result-1) = '' then Dec(Result);
end;

function TGtk4MemoStrings.Get(Index: Integer): string;
var
  StartIter, EndIter: TGtkTextIter;
  AText: PgChar;
begin
  gtk_text_buffer_get_iter_at_line(FGtkBuf, @StartIter, Index);
  if Index = gtk_text_buffer_get_line_count(FGtkBuf) then
    gtk_text_buffer_get_end_iter(FGtkBuf, @EndIter)
  else begin
    gtk_text_buffer_get_iter_at_line(FGtkBuf, @EndIter, Index);
    gtk_text_iter_forward_to_line_end(@EndIter);
  end;
  // if a row is blank gtk_text_iter_forward_to_line_end will goto the row ahead
  // this is not desired. so if it jumped ahead a row then the row we want is blank
  if gtk_text_iter_get_line(@StartIter) = gtk_text_iter_get_line(@EndIter) then
  begin
    AText := gtk_text_iter_get_text(@StartIter, @EndIter);
    Result := StrPas(AText);
    g_free(AText);
  end
  else
    Result := '';
end;

{ Lines[i] := S is Delete + Insert (TStrings.Put): one OnChange }
procedure TGtk4MemoStrings.Put(Index: Integer; const S: string);
var
  AMemo: TGtk4Widget;
begin
  AMemo := TGtk4Widget(FOwner.Handle);
  if AMemo is TGtk4Memo then
    TGtk4Memo(AMemo).LockChange;
  try
    inherited Put(Index, S);
  finally
    { the last statement: OnChange may free the memo }
    if AMemo is TGtk4Memo then
      TGtk4Memo(AMemo).UnlockChange;
  end;
end;

constructor TGtk4MemoStrings.Create(TheOwner: TWinControl);
begin
  inherited Create;
  if TheOwner = nil then RaiseGDBException(
    'TGtk4MemoStrings.Create Unspecified owner');
  FGtkText:= PGtkTextView(TGtk4Widget(TheOwner.Handle).GetContainerWidget);
  FGtkBuf := FGtkText^.get_buffer;
  FOwner:=TheOwner;
  FQueueSelLength := -1;
  FTimerMove := 0;
  FTimerSel := 0;
end;

destructor TGtk4MemoStrings.Destroy;
begin
  { Remove pending timers so callbacks don't fire on freed object }
  if FTimerMove <> 0 then
  begin
    g_source_remove(FTimerMove);
    FTimerMove := 0;
  end;
  if FTimerSel <> 0 then
  begin
    g_source_remove(FTimerSel);
    FTimerSel := 0;
  end;
  inherited Destroy;
end;

procedure TGtk4MemoStrings.Assign(Source: TPersistent);
var
  S: TStrings absolute Source;
begin
  if Source is TStrings then
  begin
    // to prevent Clear and then SetText we need to use our own Assign
    QuoteChar := S.QuoteChar;
    Delimiter := S.Delimiter;
    NameValueSeparator := S.NameValueSeparator;
    TextLineBreakStyle := S.TextLineBreakStyle;
    Text := S.Text;
  end
  else
    inherited Assign(Source);
end;

procedure TGtk4MemoStrings.AddStrings(TheStrings: TStrings);
begin
  SetTextStr(GetTextStr + TStrings(TheStrings).Text);
end;

procedure TGtk4MemoStrings.Clear;
begin
  SetText('');
end;

procedure TGtk4MemoStrings.Delete(Index: integer);
var
StartIter,
EndIter: TGtkTextIter;
begin
  gtk_text_buffer_get_iter_at_line(FGtkBuf, @StartIter, Index);
  if Index = Count-1 then
  begin
    gtk_text_iter_backward_char(@StartIter);
    gtk_text_buffer_get_end_iter(FGtkBuf, @EndIter)
  end else
    gtk_text_buffer_get_iter_at_line(FGtkBuf, @EndIter, Index+1);
  gtk_text_buffer_delete(FGtkBuf, @StartIter, @EndIter);
end;

procedure TGtk4MemoStrings.Insert(Index: integer; const S: string);
var
  StartIter,
  CursorIter: TGtkTextIter;
  NewLine: String;
  TextMark: PGtkTextMark;
begin
  if Index < gtk_text_buffer_get_line_count(FGtkBuf) then begin
    //insert with LineEnding
    NewLine := S+LineEnding;
    gtk_text_buffer_get_iter_at_line(FGtkBuf, @StartIter, Index);
  end
  else begin
    //append with a preceding LineEnding
    gtk_text_buffer_get_end_iter(FGtkBuf, @StartIter);
    if gtk_text_buffer_get_line_count(FGtkBuf) = Count then
      NewLine := LineEnding+S+LineEnding
    else
      NewLine := S+LineEnding;
  end;

  if FQueueCursorMove = 0 then
  begin
    TextMark := gtk_text_buffer_get_insert(FGtkBuf);
    gtk_text_buffer_get_iter_at_mark(FGtkBuf, @CursorIter, TextMark);
    if gtk_text_iter_equal(@StartIter, @CursorIter) then
      QueueCursorMove(-1);
  end;

  // and finally insert the new text
  gtk_text_buffer_insert(FGtkBuf, @StartIter, PChar(NewLine) ,-1);
end;

procedure TGtk4MemoStrings.SetTextStr(const Value: string);
var
  It: TGtkTextIter;
begin
  if (Value <> Text) then
  begin
    TGtk4Widget(FOwner.Handle).BeginUpdate;
    { set_text deletes, then inserts: one OnChange }
    if TGtk4Widget(FOwner.Handle) is TGtk4Memo then
      TGtk4Memo(FOwner.Handle).LockChange;
    try
      gtk_text_buffer_set_text(FGtkBuf, PChar(Value), -1);
      { the caret in front of the new text (qt5 and gtk2; set_text leaves
        it behind the text - measured: SelStart was the length and the next
        character typed was appended) }
      gtk_text_buffer_get_start_iter(FGtkBuf, @It);
      gtk_text_buffer_place_cursor(FGtkBuf, @It);
    finally
      { EndUpdate first: the unlock may run OnChange, which may free the memo }
      TGtk4Widget(FOwner.Handle).EndUpdate;
      if TGtk4Widget(FOwner.Handle) is TGtk4Memo then
        TGtk4Memo(FOwner.Handle).UnlockChange;
    end;
  end;
end;

procedure TGtk4MemoStrings.LoadFromFile(const FileName: string);
var
  TheStream: TFileStream;
begin
  TheStream:=TFileStream.Create(FileName,fmOpenRead or fmShareDenyWrite);
  try
    LoadFromStream(TheStream);
  finally
    TheStream.Free;
  end;
end;

procedure TGtk4MemoStrings.SaveToFile(const FileName: string);
var
  TheStream: TFileStream;
begin
  TheStream:=TFileStream.Create(FileName,fmCreate);
  try
    SaveToStream(TheStream);
  finally
    TheStream.Free;
  end;
end;

procedure TGtk4MemoStrings.QueueCursorMove(APosition: Integer);
begin
  // needed because there is a callback that updates the GtkBuffer
  // internally so that it actually knows where the cursor is
  if FQueueCursorMove = 0 then
    FTimerMove := g_timeout_add(0,TGSourceFunc(@UpdateMemoCursorCB), Pointer(Self));
  FQueueCursorMove := APosition;
end;

procedure TGtk4MemoStrings.QueueSelectLength(ALength: Integer);
begin
  // needed because there is a callback that updates the GtkBuffer
  // internally so that it actually knows where the cursor is
  if FQueueSelLength = -1 then
    FTimerSel := g_timeout_add(0,TGSourceFunc(@UpdateMemoSelLengthCB), Pointer(Self));
  FQueueSelLength := ALength;
end;

end.
