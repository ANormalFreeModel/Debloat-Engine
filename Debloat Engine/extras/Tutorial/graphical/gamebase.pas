unit GameBase;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  t_game_base = class(TObject)
  private
    f_on_win: TNotifyEvent;
    fticking: boolean;
  public
    function is_key_down(key: dword): boolean;
    procedure gametick(currentTime: qword; diff: integer); virtual;
    procedure render; virtual;
    function key_handler(t_game_panel: TObject; keventtype: integer; Key: word;
      Shift: TShiftState): boolean; virtual;
    procedure gamewon;
    property on_win: TNotifyEvent read f_on_win write f_on_win;
    property ticking: boolean read fticking write fticking;
  end;

var
  usedcheats: boolean;

implementation

uses Windows;

procedure t_game_base.gamewon;
begin
  if assigned(f_on_win) then
    f_on_win(self);
end;

function t_game_base.is_key_down(key: dword): boolean;
begin
  Result := (GetKeyState(key) and (1 << 15)) > 0;
end;

function t_game_base.key_handler(t_game_panel: TObject; keventtype: integer;
  Key: word; Shift: TShiftState): boolean;
begin
  Result := False;
end;

procedure t_game_base.gametick(currentTime: qword; diff: integer);
begin
end;

procedure t_game_base.render;
begin
end;

end.
