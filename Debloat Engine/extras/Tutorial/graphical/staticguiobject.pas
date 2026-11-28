unit staticguiobject;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, gamepanel, guiobject, gl, glext, globals, Graphics, Controls, types;

type
  t_static_gui_object = class(tgui_object)
  private
    fheight, fwidth: single;
    ftexture: integer;
    img: TPortableNetworkGraphic;
  protected
    function get_texture: integer; override;
    function getWidth: single; override;
    function getHeight: single; override;
    function mhandler(Sender: TObject; meventtype: integer; Button: TMouseButton;
      Shift: TShiftState; mX, mY: integer): boolean; override;
  public
    constructor Create(owner: t_game_panel; image: string; h, w: single);
    destructor Destroy; override;
  end;

implementation

function t_static_gui_object.mhandler(Sender: TObject; meventtype: integer;
  Button: TMouseButton; Shift: TShiftState; mX, mY: integer): boolean;
var
  gamepos: TPointF;

  objectpos: TPointF;
  objectx: single;
  objecty: single;
  pp: pdword;

  ppos: tpoint;
  iw, ih: integer;
begin

  Result := False;

  if meventtype = 0 then
  begin

    objectPos := get_top_left_corner;

    gamepos := t_game_panel(Sender).pixel_pos_to_game_pos(mx, my);

    objectpos := get_top_left_corner;
    objectx := objectpos.x;
    objecty := objectpos.y;

    if (gamepos.x >= objectx) and (gamepos.x < objectx + Width) and (gamepos.y >= objecty) and
      (gamepos.y < objecty + Height) then
    begin

      iw := img.Width;
      ih := img.Height;

      ppos := t_game_panel(Sender).game_pos_to_pixel_pos(-1 + (gamepos.x - objectx) * 2,
        -1 + (gamepos.y - objecty) * 2);

      pp := pdword(img.RawImage.Data);

      if (pp[iw * ppos.y + ppos.x] shr 24) > 127 then
      begin
        if assigned(fOnClick) then
          exit(fOnClick(self));
      end;
    end;
  end;
end;

function t_static_gui_object.getWidth: single;
begin
  Result := fwidth;
end;

function t_static_gui_object.getHeight: single;
begin
  Result := fheight;
end;

function t_static_gui_object.get_texture: integer;
begin
  Result := ftexture;
end;

constructor t_static_gui_object.Create(owner: t_game_panel; image: string; h, w: single);
var
  pp: pointer;
begin
  inherited Create(owner);

  fheight := h;
  fwidth := w;
  rotationpoint.x := -1;
  rotationpoint.y := -1;

  glGenTextures(1, @ftexture);
  img := TPortableNetworkGraphic.Create;
  img.LoadFromFile(assetsfolder + image);

  glBindTexture(GL_TEXTURE_2D, ftexture);
  glActiveTexture(GL_TEXTURE0);

  pp := img.RawImage.Data;

  glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA, img.Width, img.Height, 0, GL_BGRA,
    GL_UNSIGNED_BYTE, pp);

  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);

end;

destructor t_static_gui_object.Destroy;
begin
  glDeleteTextures(1, @ftexture);
  img.Free;
  inherited Destroy;
end;

end.
