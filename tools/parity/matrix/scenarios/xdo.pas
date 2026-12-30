unit xdo;
{ Runs an xdotool command in a thread while the main thread keeps handling messages.  The programs used to call fpSystem in the
  main thread; press and release then waited together in the queue, which hides what qt5 does between them (LCL issue 31574:
  the key-up of the Return that closed a combo list is dropped).  "xdotool key K" is sent as a press held for 60 ms. }
{$mode objfpc}{$H+}
interface
procedure XDoRun(const ACmd: string);
implementation
uses Classes, SysUtils, Unix, Forms;
type
  TX = class(TThread)
    Cmd: string;
    procedure Execute; override;
  end;
procedure TX.Execute; begin fpSystem(Cmd); end;
procedure XDoRun(const ACmd: string);
const P = 'xdotool key ';
var X: TX; K, S: string;
begin
  S := ACmd;
  if (Copy(S, 1, Length(P)) = P) and (Pos('--', S) = 0) then
  begin K := Trim(Copy(S, Length(P) + 1, MaxInt)); if Pos(' ', K) = 0 then S := 'xdotool keydown ' + K + ' sleep 0.06 keyup ' + K; end;
  X := TX.Create(True); X.Cmd := S; X.FreeOnTerminate := False; X.Start;
  while not X.Finished do begin Application.ProcessMessages; Sleep(2); end;
  X.Free;
end;
end.
