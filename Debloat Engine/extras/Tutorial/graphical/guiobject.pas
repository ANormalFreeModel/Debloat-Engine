unit guiobject;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, renderobject, gamepanel, types;

type
  t_notify_event_f = function(Sender: TObject): boolean of object;

  tgui_object = class(t_render_object)
  private
    fOwner: t_game_panel;

  protected
    fOnClick: t_notify_event_f;
    function getWidth: single; override;
    function getHeight: single; override;
    function get_top_left_corner: tpointf;
    function mhandler(Sender: TObject; meventtype: integer; Button: TMouseButton;
      Shift: TShiftState; mX, mY: integer): boolean; virtual;
  public
    constructor Create(owner: t_game_panel = nil; zpos: integer = -1);
    destructor Destroy; override;
    property OnClick: t_notify_event_f read fOnClick write fOnClick;
  end;

implementation

function tgui_object.get_top_left_corner: TPointF;
begin

  Result.x := x - (Width / 2) * (rotationpoint.x + 1);
  Result.y := y - (Height / 2) * (rotationpoint.y + 1);
end;

function tgui_object.getWidth: single;
begin
  Result := 2;
end;

function tgui_object.getHeight: single;
begin
  Result := 2;
end;

function tgui_object.mhandler(Sender: TObject; meventtype: integer;
  Button: TMouseButton; Shift: TShiftState; mX, mY: integer): boolean;
var
  gamepos, objectpos: tpointf;
begin
  if meventtype = 0 then
  begin
    gamepos := t_game_panel(Sender).pixel_pos_to_game_pos(mx, my);
    objectpos := get_top_left_corner;

    if (gamepos.x >= objectpos.x) and (gamepos.x < objectpos.x + Width) and
      (gamepos.y >= objectpos.y) and (gamepos.y < objectpos.y + Height) then
    begin
      if assigned(fOnClick) then
        exit(fOnClick(self));
    end;
  end;

  Result := False;
end;

constructor tgui_object.Create(owner: t_game_panel; zpos: integer);
begin
  fowner := owner;
  if owner <> nil then
    owner.add_mouse_event_handler(@mhandler, zpos);

  inherited Create;
end;

destructor tgui_object.Destroy;
begin
  if fowner <> nil then
    fowner.remove_mouse_event_handler(@mhandler);

  inherited Destroy;
end;

end.
