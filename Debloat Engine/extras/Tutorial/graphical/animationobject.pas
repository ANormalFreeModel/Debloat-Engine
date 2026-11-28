unit animationobject;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, renderobject;

type
  t_animation_object = class(t_render_object)
  protected
    current_texture: integer;
    last_texture_time: qword;
    textures: array of integer;

    function getWidth: single; override;
    function getHeight: single; override;
    function get_texture: integer; override;
  public
    speed: integer;
  end;

implementation

function t_animation_object.getWidth: single;
begin
  Result := 2;
end;

function t_animation_object.getHeight: single;
begin
  Result := 2;
end;

function t_animation_object.get_texture: integer;
var
  t: qword;
begin
  t := GetTickCount64;
  if t > (last_texture_time + speed) then
  begin
    current_texture := (texture + 1) mod length(textures);
    last_texture_time := t;
  end;

  Result := textures[current_texture];
end;

end.
