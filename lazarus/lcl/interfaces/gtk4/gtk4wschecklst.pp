{
 *****************************************************************************
 *                             Gtk4WSCheckLst.pp                             *
 *                             -----------------                             * 
 *                                                                           *
 *                                                                           *
 *****************************************************************************

 *****************************************************************************
  This file is part of the Lazarus Component Library (LCL)

  See the file COPYING.modifiedLGPL.txt, included in this distribution,
  for details about the license.
 *****************************************************************************
}
unit Gtk4WSCheckLst;

{$mode objfpc}{$H+}
{$i gtk4defines.inc}

interface

uses
  LazGtk4,
  gtk4widgets,
  ////////////////////////////////////////////////////
  // I M P O R T A N T
  ////////////////////////////////////////////////////
  // To get as little as posible circles,
  // uncomment only when needed for registration
  ////////////////////////////////////////////////////
  CheckLst, StdCtrls, Controls, LCLType, SysUtils, Classes, LCLProc,
  ////////////////////////////////////////////////////
   WSCheckLst, WSLCLClasses, WSProc;

type

  { TGtk4WSCheckListBox }

  { TGtk4WSCustomCheckListBox }

  TGtk4WSCustomCheckListBox = class(TWSCustomCheckListBox)
  published
    class function  CreateHandle(const AWinControl: TWinControl; const AParams: TCreateParams): TLCLHandle; override;
    class function GetItemEnabled(const ACheckListBox: TCustomCheckListBox;
      const AIndex: integer): Boolean; override;
    class function GetState(const ACheckListBox: TCustomCheckListBox;
      const AIndex: integer): TCheckBoxState; override;
    class procedure SetItemEnabled(const ACheckListBox: TCustomCheckListBox;
      const AIndex: integer; const AEnabled: Boolean); override;
    class procedure SetState(const ACheckListBox: TCustomCheckListBox;
      const AIndex: integer; const AState: TCheckBoxState); override;
  end;


implementation

uses
  gtk4procs;

{ TGtk4WSCheckListBox }

class function TGtk4WSCustomCheckListBox.CreateHandle(
  const AWinControl: TWinControl; const AParams: TCreateParams): TLCLHandle;
begin
  Result := TLCLHandle(TGtk4CheckListBox.Create(AWinControl, AParams));
end;

{ While the handle exists the LCL item cache is not valid (TCustomListBox.
  GetCachedData raises), so the widget holds the per-item state: the LCL hands
  the cached values over after CreateHandle (AssignCacheToItemData) and reads
  them back before the handle is destroyed (AssignItemDataToCache). }

class function TGtk4WSCustomCheckListBox.GetItemEnabled(
  const ACheckListBox: TCustomCheckListBox; const AIndex: integer): Boolean;
begin
  Result := True;
  if not WSCheckHandleAllocated(ACheckListBox, 'GetItemEnabled') then
    Exit;
  Result := TGtk4CheckListBox(ACheckListBox.Handle).GetItemEnabled(AIndex);
end;

class function TGtk4WSCustomCheckListBox.GetState(
  const ACheckListBox: TCustomCheckListBox; const AIndex: integer
  ): TCheckBoxState;
begin
  Result := cbUnchecked;
  if not WSCheckHandleAllocated(ACheckListBox, 'GetState') then
    Exit;
  Result := TGtk4CheckListBox(ACheckListBox.Handle).GetItemState(AIndex);
end;

class procedure TGtk4WSCustomCheckListBox.SetItemEnabled(
  const ACheckListBox: TCustomCheckListBox; const AIndex: integer;
  const AEnabled: Boolean);
begin
  if not WSCheckHandleAllocated(ACheckListBox, 'SetItemEnabled') then
    Exit;
  TGtk4CheckListBox(ACheckListBox.Handle).SetItemEnabled(AIndex, AEnabled);
end;

class procedure TGtk4WSCustomCheckListBox.SetState(
  const ACheckListBox: TCustomCheckListBox; const AIndex: integer;
  const AState: TCheckBoxState);
begin
  if not WSCheckHandleAllocated(ACheckListBox, 'SetState') then
    Exit;
  TGtk4CheckListBox(ACheckListBox.Handle).SetItemState(AIndex, AState);
end;

end.
