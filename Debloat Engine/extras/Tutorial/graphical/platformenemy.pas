unit platformenemy;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, gl, glext, glu, gameobject, renderobject, Graphics, healthbar,
  globals;

type
  t_platform_enemy = class(t_game_object)
  private
    instances: integer; static;
    ftexture: integer; static;
    fwidth: single; static;
    fheight: single; static;
  protected
    function getWidth: single; override;
    function getHeight: single; override;
    function get_texture: integer; override;
  public
    minx, maxx: single;
    speed: single;
    procedure travel(time: single);
    constructor Create;
    destructor Destroy; override;
  end;

implementation

procedure t_platform_enemy.travel(time: single);
var
  distance: single;
begin
  distance := speed * time;
  x := x + distance;

  if x > maxx then
  begin
    speed := -speed;
    x := maxx;
  end;

  if x < minx then
  begin
    speed := -speed;
    x := minx;
  end;
end;

function t_platform_enemy.getWidth: single;
begin
  Result := 0.08;
end;

function t_platform_enemy.getHeight: single;
begin
  Result := 0.1;
end;

function t_platform_enemy.get_texture: integer;
begin
  Result := ftexture;
end;

constructor t_platform_enemy.Create;
var
  img: tpicture;
  pp: pointer;
begin
  inherited Create;
  collision_type := ct_unrotated_rectangles;
  if instances = 0 then
  begin
    glGenTextures(1, @ftexture);

    img := tpicture.Create;
    img.LoadFromFile(assetsfolder + 'platformenemy.png');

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

  Inc(instances);

  speed := 0.0005;
end;

destructor t_platform_enemy.Destroy;
begin
  Dec(instances);
  if instances = 0 then
    glDeleteTextures(1, @ftexture);

  inherited Destroy;
end;

end.
