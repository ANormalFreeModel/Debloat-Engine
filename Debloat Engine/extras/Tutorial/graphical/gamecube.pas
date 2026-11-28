unit gamecube;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, gl, glu, glext, gameobject;

type
  t_game_cube = class(t_game_object)
  private
    w, h: single;
  protected
    procedure render_relative; override;
    function getWidth: single; override;
    function getHeight: single; override;
    procedure setWidth(nv: single); override;
    procedure setHeight(nv: single); override;
  public
    color: record
      r, g, b: single;
      end;

    constructor Create;
  end;

implementation

procedure t_game_cube.render_relative;
var
  dw, dh: single;
begin
  glDisable(GL_TEXTURE_2D);

  dw := w / 2;
  dh := h / 2;

  glTranslatef(x, -y, 0);

  glColor3f(color.r, color.g, color.b);
  glBegin(GL_QUADS);
  glVertex2f(dw * -1, dh * -1);
  glVertex2f(dw, dh * -1);
  glVertex2f(dw, dh);
  glVertex2f(dw * -1, dh);
  glEnd();

  glEnable(GL_TEXTURE_2D);
  glColor4f(1, 1, 1, 1);
end;

function t_game_cube.getWidth: single;
begin
  Result := w;
end;

function t_game_cube.getHeight: single;
begin
  Result := h;

end;

procedure t_game_cube.setWidth(nv: single);
begin
  w := nv;
end;

procedure t_game_cube.setHeight(nv: single);
begin
  h := nv;

end;

constructor t_game_cube.Create;
begin
  collision_type := ct_unrotated_rectangles;
  inherited Create;
end;

end.
