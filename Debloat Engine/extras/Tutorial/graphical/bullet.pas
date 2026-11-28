unit bullet;

{$mode objfpc}{$H+}

interface

uses
  Windows, Classes, SysUtils, gameobject, Graphics, gl, glext, Math, globals;

type
  t_bullet = class(t_game_object)
  private
    instances2: integer; static;
    ftexture2: integer; static;
    fowner: t_game_object;
    fmegabomb: boolean;
  protected
    function getWidth: single; override;
    function getHeight: single; override;
    function get_texture: integer; override;
  public
    speed: single;
    damage: integer;
    function check_collision(other: t_game_object): boolean; override;

    property megabomb: boolean read fmegabomb write fmegabomb;
    procedure travel(time: single);
    constructor Create(owner: t_game_object);
    destructor Destroy; override;
  end;

implementation

function t_bullet.check_collision(other: t_game_object): boolean;
begin
  if other = fowner then
    Result := False
  else
    Result := inherited check_collision(other);
end;

procedure t_bullet.travel(time: single);
var
  distance: single;
  d: single;
begin
  distance := speed * time;

  x := x + distance * sin(degtorad(rotation));
  y := y + distance * -cos(degtorad(rotation));

end;

function t_bullet.getWidth: single;
begin
  Result := 0.05;
  if megabomb then Result := Result * 3;
end;

function t_bullet.getHeight: single;
begin
  Result := 0.05 * 1.6;
  if megabomb then Result := Result * 3;
end;

function t_bullet.get_texture: integer;
begin
  Result := ftexture2;
end;

constructor t_bullet.Create(owner: t_game_object);
var
  img: tpicture;
  pp: pointer;
begin
  inherited Create;

  fowner := owner;

  speed := 0.001;
  if instances2 = 0 then
  begin
    glGenTextures(1, @ftexture2);

    img := tpicture.Create;
    img.LoadFromFile(assetsfolder + 'bullet.png');

    glBindTexture(GL_TEXTURE_2D, ftexture2);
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

  Inc(instances2);
end;

destructor t_bullet.Destroy;
begin
  Dec(instances2);
  if instances2 = 0 then
    glDeleteTextures(1, @ftexture2);

  inherited Destroy;
end;

end.
