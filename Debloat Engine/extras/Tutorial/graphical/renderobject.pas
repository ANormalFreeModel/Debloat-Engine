unit renderobject;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  Classes, SysUtils, GL, GLext, glu, types;

type
  t_render_object = class(TObject)
  private
    children: array of t_render_object;
    f_texture_coords: record
      x: single;
      y: single;
      x2: single;
      y2: single;
      end;
  protected
    f_children_only: boolean;
    procedure render_relative; virtual;

    function getWidth: single; virtual; abstract;
    procedure setWidth(w: single); virtual;
    function getHeight: single; virtual; abstract;
    procedure setHeight(h: single); virtual;
    function get_texture: integer; virtual; abstract;

    function getLeft: single; virtual;
    function getRight: single; virtual;
    function getTop: single; virtual;
    function getBottom: single; virtual;
  public
    valid: boolean;
    x, y: single;
    rotationpoint: TPointF;

    rotation: single;

    procedure render; virtual;
    procedure addChild(child: t_render_object);
    procedure removeChild(child: t_render_object);
    procedure set_texture_coords(_x: single; _y: single; _x2: single; _y2: single);
    constructor Create;

    property Width: single read getWidth write setWidth;
    property Height: single read getHeight write setHeight;
    property left: single read getLeft;
    property right: single read getRight;
    property top: single read getTop;
    property bottom: single read getBottom;

    property texture: integer read get_texture;
    property childrenonly: boolean read f_children_only write f_children_only;
  end;

implementation

function t_render_object.getLeft: single;
begin

  Result := x - Width * ((rotationpoint.x + 1) / 2);
end;

function t_render_object.getRight: single;
begin

  Result := x + Width * ((rotationpoint.x + 1) / 2);
end;

function t_render_object.getTop: single;
begin
  Result := y - Height * ((rotationpoint.y + 1) / 2);
end;

function t_render_object.getBottom: single;
begin
  Result := y + Height * ((rotationpoint.y + 1) / 2);
end;

procedure t_render_object.setWidth(w: single);
begin

end;

procedure t_render_object.setHeight(h: single);
begin

end;

procedure t_render_object.addChild(child: t_render_object);
begin
  setlength(children, length(children) + 1);
  children[length(children) - 1] := child;
end;

procedure t_render_object.removeChild(child: t_render_object);
var
  i, j: integer;
begin
  for i := 0 to length(children) - 1 do
    if children[i] = child then
    begin
      for j := i to length(children) - 2 do
        children[j] := children[j + 1];

      setlength(children, length(children) - 1);
    end;
end;

procedure t_render_object.set_texture_coords(_x: single; _y: single; _x2: single; _y2: single);
begin
  f_texture_coords.x := _x;
  f_texture_coords.y := _y;
  f_texture_coords.x2 := _x2;
  f_texture_coords.y2 := _y2;
end;

procedure t_render_object.render_relative;
var
  w, h: single;

  dw, dh: single;

  rx, ry: single;
  i: integer;
begin

  glBindTexture(GL_TEXTURE_2D, get_texture);
  glActiveTexture(GL_TEXTURE0);

  w := Width;
  h := Height;

  dw := Width / 2;
  dh := Height / 2;

  glTranslatef(x, -y, 0);
  glRotatef(-rotation, 0, 0, 0.5);

  rx := -rotationpoint.x;
  ry := -rotationpoint.y;

  if rx <> 0 then
    rx := dw * rx;

  if ry <> 0 then
    ry := -1 * dh * ry;

  if not f_children_only then
  begin
    glBegin(GL_QUADS);

    glTexCoord2f(f_texture_coords.x, f_texture_coords.y2);
    glVertex2f(rx + dw * -1, ry + dh * -1);

    glTexCoord2f(f_texture_coords.x2, f_texture_coords.y2);
    glVertex2f(rx + dw, ry + dh * -1);

    glTexCoord2f(f_texture_coords.x2, f_texture_coords.y);
    glVertex2f(rx + dw, ry + dh);

    glTexCoord2f(f_texture_coords.x, f_texture_coords.y);
    glVertex2f(rx + dw * -1, ry + dh);

    glEnd();
  end;

  for i := 0 to length(children) - 1 do
  begin
    glPushMatrix();
    children[i].render_relative;
    glPopMatrix();
  end;
end;

procedure t_render_object.render;
begin
  glLoadIdentity();
  glPushMatrix();

  render_relative();

  glPopMatrix();
end;

constructor t_render_object.Create;
begin
  f_texture_coords.x := 0;
  f_texture_coords.y := 0;
  f_texture_coords.x2 := 1;
  f_texture_coords.y2 := 1;

end;

end.
