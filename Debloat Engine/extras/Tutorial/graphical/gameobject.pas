unit gameobject;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, renderobject, Math, movingparticle;

type
  t_collision_type = (ct_circles, ct_unrotated_rectangles);

  t_game_object = class(t_render_object)
  private
    explodetime: qword;
    f_is_exploding: boolean;
    fRange: single;
    f_render_collision: boolean;
    explosion: array of t_moving_particle;

    function getRange: single;
  protected
    collision_type: t_collision_type;
  public
    procedure explode; virtual;
    function exploding: boolean;
    function blownup: boolean;

    function check_collision(other: t_game_object): boolean; virtual;

    property range: single read getRange;
    property render_collision: boolean read f_render_collision write f_render_collision;

    destructor Destroy; override;
  end;

implementation

function t_game_object.blownup: boolean;
begin
  if f_is_exploding then
    Result := gettickcount64 >= explodetime + 2000
  else
    Result := False;
end;

function t_game_object.exploding: boolean;
begin
  Result := f_is_exploding;
end;

procedure t_game_object.explode;
var
  t: integer;
  i: integer;
  f: single;
begin

  if f_is_exploding then exit;

  f_is_exploding := True;
  explodetime := gettickcount64;

  setlength(explosion, 64);

  f_children_only := True;
  Width := 0;
  Height := 0;

  t := get_texture;
  for i := 0 to 63 do
  begin
    explosion[i] := t_moving_particle.Create(t);
    explosion[i].starttime := explodetime;
    explosion[i].speed := 0.001 + 0.0001 * (5 + random(10));
    explosion[i].direction := random(360);
    explosion[i].x := 0;
    explosion[i].initialx := 0;
    explosion[i].y := 0;
    explosion[i].initialy := 0;
    explosion[i].Width := 0.02;
    explosion[i].Height := 0.02;

    explosion[i].set_texture_coords((i mod 8) / 8, i / 8 / 8, (i mod 8) / 8 + 0.125, i / 8 / 8 + 0.125);

    addChild(explosion[i]);
  end;
end;

function t_game_object.getRange: single;
begin
  if fRange = 0 then
    frange := (Width + Height) / 4;

  Result := frange;
end;

function t_game_object.check_collision(other: t_game_object): boolean;
var
  range_other: single;
  range_self: single;
  distance: single;
begin
  Result := False;
  if collision_type = ct_circles then
  begin
    range_other := other.range;
    range_self := range;
    distance := sqrt(sqr(abs(other.x - x)) + sqr(abs(other.y - y)));

    Result := distance < (range_other + range_self);
  end
  else
  if collision_type = ct_unrotated_rectangles then
  begin

    Result := (Left < other.Right) and (other.Left < Right) and (Top < other.Bottom) and
      (other.Top < Bottom);

  end;
end;

destructor t_game_object.Destroy;
var
  i: integer;
begin
  for i := 0 to length(explosion) - 1 do
  begin
    removeChild(explosion[i]);
    explosion[i].Free;
  end;

  setlength(explosion, 0);

  inherited Destroy;
end;

end.
