unit platformplayer;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, gl, glext, glu, globals, gameobject, renderobject, Graphics,
  gameobjectwithhealth, healthbar;

type
  t_platform_player = class(t_game_object)
  private
    instances: integer;
    ftexture: integer; static;
    fwidth: single;
    fheight: single;

  protected
    function getWidth: single; override;
    function getHeight: single; override;
    function get_texture: integer; override;
  public
    constructor Create;
    destructor Destroy; override;
  end;

implementation

function t_platform_player.getWidth: single;
begin
  Result := 0.06;
end;

function t_platform_player.getHeight: single;
begin
  Result := 0.15;
end;

function t_platform_player.get_texture: integer;
begin
  Result := ftexture;
end;

constructor t_platform_player.Create;
var
  img: tpicture;
  pp: pointer;
begin
  inherited Create;

  collision_type := ct_unrotated_rectangles;

  glGenTextures(1, @ftexture);

  img := tpicture.Create;
  img.LoadFromFile(assetsfolder + 'platformplayer.png');

  glBindTexture(GL_TEXTURE_2D, ftexture);
  glActiveTexture(GL_TEXTURE0);

  pp := img.BITMAP.RawImage.Data;

  glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA, img.Width, img.Height, 0, GL_BGRA,
    GL_UNSIGNED_BYTE, pp);

  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);

  img.Free;
end;

destructor t_platform_player.Destroy;
begin
  Dec(instances);
  if instances = 0 then
    glDeleteTextures(1, @ftexture);

  inherited Destroy;
end;

end.
