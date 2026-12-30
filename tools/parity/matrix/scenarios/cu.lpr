program cu;
{ undo in the text of an editable combo box (and of an edit): steps from CU_STEPS, separated by blanks:
  k=<xdotool key>  t=<Text:=>  i=<ItemIndex:=>  s=<start,len>  p=<SelText:=>  d (DroppedDown toggle)  y=<Style 0/1 -> recreate>  b=<clipboard> }
{$mode objfpc}{$H+}
uses {$IFDEF UNIX}cthreads, Unix, xdo,{$ENDIF} Interfaces, Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, LCLType, Clipbrd;
type
  TF = class(TForm)
  public
    C: TComboBox; E: TEdit; T: TTimer; NCh: Integer; Busy: Boolean;
    procedure L(const A: string);
    procedure Run(Sender: TObject);
    procedure Ch(Sender: TObject);
    procedure Settle(ms: Integer);
    procedure St(const A: string);
    constructor CreateNew(AOwner: TComponent; Num: Integer = 0); override;
  end;
function Env(const S: string): string; begin Result := GetEnvironmentVariable(S); end;
constructor TF.CreateNew(AOwner: TComponent; Num: Integer);
begin
  inherited CreateNew(AOwner, Num);
  SetBounds(100, 100, 400, 300); Caption := 'cu';
  if Env('CU_KIND') = 'edit' then
  begin
    E := TEdit.Create(Self); E.Parent := Self; E.SetBounds(10, 10, 200, 28); E.Text := 'abc'; E.OnChange := @Ch;
  end else
  begin
    C := TComboBox.Create(Self); C.Parent := Self; C.SetBounds(10, 10, 200, 28);
    C.Items.CommaText := 'one,two,three,alpha,beta'; C.Text := 'abc'; C.OnChange := @Ch;
    if Env('CU_KIND') = 'od' then C.Style := csOwnerDrawEditableFixed;
    if Env('CU_AC') <> '' then begin C.AutoComplete := True; end;
    if Env('CU_UP') <> '' then C.CharCase := ecUpperCase;
    if Env('CU_IDX') <> '' then C.ItemIndex := StrToInt(Env('CU_IDX'));
    if Env('CU_MAX') <> '' then C.MaxLength := StrToInt(Env('CU_MAX'));
  end;
  T := TTimer.Create(Self); T.Interval := 700; T.OnTimer := @Run;
end;
procedure TF.L(const A: string); begin WriteLn(A); Flush(Output); end;
procedure TF.Ch(Sender: TObject);
var S: string;
begin
  Inc(NCh);
  if C <> nil then S := C.Text else S := E.Text;
  L('   change "' + S + '"');
  if (Env('CU_OC') = 'abc') then begin if (S = 'abc') and not Busy then begin Busy := True; if C <> nil then C.Text := 'zzz' else E.Text := 'zzz'; Busy := False; end; end
  else if (Env('CU_OC') <> '') and not Busy then
  begin
    Busy := True;
    if Env('CU_OC') = 'low' then S := LowerCase(S) else S := S + '!';
    if C <> nil then C.Text := S else E.Text := S;
    Busy := False;
  end;
end;
procedure TF.Settle(ms: Integer);
var X: QWord;
begin X := GetTickCount64 + ms; repeat Application.ProcessMessages; Sleep(5); until GetTickCount64 >= X; end;
procedure TF.St(const A: string);
begin
  if C <> nil then L(Format('%-16s "%s" idx=%d sel=%d+%d n=%d', [A, C.Text, C.ItemIndex, C.SelStart, C.SelLength, NCh]))
  else L(Format('%-16s "%s" sel=%d+%d n=%d', [A, E.Text, E.SelStart, E.SelLength, NCh]));
end;
procedure TF.Run(Sender: TObject);
var P: TStringList; i, q: Integer; S, V: string;
begin
  T.Enabled := False;
  if C <> nil then C.SetFocus else E.SetFocus;
  Settle(300); St('start');
  P := TStringList.Create; P.Delimiter := ' '; P.StrictDelimiter := True; P.DelimitedText := Env('CU_STEPS');
  for i := 0 to P.Count - 1 do
  begin
    S := P[i]; V := Copy(S, 3, MaxInt); q := Pos(',', V);
    case S[1] of
      'k': XDoRun('xdotool key ' + V);
      't': if C <> nil then C.Text := V else E.Text := V;
      'i': if C <> nil then C.ItemIndex := StrToInt(V);
      's': if C <> nil then begin C.SelStart := StrToInt(Copy(V, 1, q-1)); C.SelLength := StrToInt(Copy(V, q+1, 9)); end
           else begin E.SelStart := StrToInt(Copy(V, 1, q-1)); E.SelLength := StrToInt(Copy(V, q+1, 9)); end;
      'p': if C <> nil then C.SelText := V else E.SelText := V;
      'd': if C <> nil then C.DroppedDown := not C.DroppedDown;
      'y': if C <> nil then begin C.Style := TComboBoxStyle(StrToInt(V)); C.SetFocus; end;
      'b': Clipboard.AsText := V;
      'c': if C <> nil then C.Items.Clear;
    end;
    Settle(300); St(S);
  end;
  P.Free; L('DONE'); Application.Terminate;
end;
var F: TF;
begin
  Application.Initialize; F := TF.CreateNew(Application); F.Show; Application.Run;
end.
