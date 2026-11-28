unit playerwithhealth;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, gl, glext, glu, globals, gameobject, renderobject, Graphics,
  gameobjectwithhealth, healthbar;

type
  t_player_with_health = class(t_game_object_with_health)
  private
    instances: integer; static;
    ftexture: integer; static;
    ftexture_enemy: integer; static;
    ftexture_enemy_charged: integer; static;
    fwidth: single; static;
    fheight: single; static;
    f_enemy_charged: boolean;
    isenemy: boolean;
  protected
    function getWidth: single; override;
    function getHeight: single; override;
    function get_texture: integer; override;
  public
    property enemycharged: boolean read f_enemy_charged write f_enemy_charged;
    constructor Create(enemy: boolean);
    destructor Destroy; override;

  end;

implementation

function t_player_with_health.getWidth: single;
begin
  Result := 0.2;
end;

function t_player_with_health.getHeight: single;
begin
  Result := 0.2 * 1.52;
end;

function t_player_with_health.get_texture: integer;
begin
  if isenemy then
  begin
    if f_enemy_charged then
      Result := ftexture_enemy_charged
    else
      Result := ftexture_enemy;
  end
  else
    Result := ftexture;
end;

constructor t_player_with_health.Create(enemy: boolean);
var
  img: tpicture;
  pp: pointer;
begin
  inherited Create;

  isenemy := enemy;
  if instances = 0 then
  begin
    glGenTextures(1, @ftexture);

    img := tpicture.Create;
    img.LoadFromFile(assetsfolder + 'xxx.png');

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

    glGenTextures(1, @ftexture_enemy);

    img := tpicture.Create;
    img.LoadFromFile(assetsfolder + 'xxx2.png');

    glBindTexture(GL_TEXTURE_2D, ftexture_enemy);
    glActiveTexture(GL_TEXTURE0);

    pp := img.BITMAP.RawImage.Data;

    glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA, img.Width, img.Height, 0, GL_BGRA,
      GL_UNSIGNED_BYTE, pp);

    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);

    img.Free;

    glGenTextures(1, @ftexture_enemy_charged);

    img := tpicture.Create;
    img.LoadFromFile(assetsfolder + 'xxx3.png');

    glBindTexture(GL_TEXTURE_2D, ftexture_enemy_charged);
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

  show_healthbar := isenemy;
end;

destructor t_player_with_health.Destroy;
begin
  Dec(instances);
  if instances = 0 then
  begin
    glDeleteTextures(1, @ftexture);
    glDeleteTextures(1, @ftexture_enemy);
    glDeleteTextures(1, @ftexture_enemy_charged);
  end;

  inherited Destroy;
end;

end.
