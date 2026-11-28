unit target;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, gl, glext, glu, gameobject, renderobject, Graphics, healthbar,
  globals;

type
  TTarget = class(t_game_object)
  private
    instances: integer; static;
    ftextures: record
      normal: integer;
      shielded: integer;
      end; static;
    fwidth: single; static;
    fheight: single; static;

    f_shielded: boolean;

    healthbar: t_health_bar;
    f_health: integer;
    max_health: integer;
    procedure set_health(h: integer);
  protected
    function getWidth: single; override;
    function getHeight: single; override;
    function get_texture: integer; override;
  public
    procedure explode; override;
    function isdead: boolean;
    property health: integer read f_health write set_health;
    property shielded: boolean read f_shielded write f_shielded;
    constructor Create;
    destructor Destroy; override;
  end;

implementation

procedure TTarget.explode;
begin
  f_health := 0;
  removeChild(healthbar);
  FreeAndNil(healthbar);
  inherited explode;
end;

function TTarget.isdead: boolean;
var
  h: integer;
begin
  h := health;
  if h <= 0 then Result := True
  else
    Result := False;
end;

procedure TTarget.set_health(h: integer);
begin
  f_health := h;
  if healthbar <> nil then
    healthbar.percentage := f_health / max_health * 100;
end;

function TTarget.getWidth: single;
begin
  Result := 0.25;
end;

function TTarget.getHeight: single;
begin
  Result := 0.25;
end;

function TTarget.get_texture: integer;
begin
  if f_shielded then
    Result := ftextures.shielded
  else
    Result := ftextures.normal;

end;

constructor TTarget.Create;
var
  img: tpicture;
  pp: pointer;
begin
  inherited Create;
  if instances = 0 then
  begin
    glGenTextures(2, @ftextures);

    img := tpicture.Create;
    img.LoadFromFile(assetsfolder + 'target.png');

    glBindTexture(GL_TEXTURE_2D, ftextures.normal);
    glActiveTexture(GL_TEXTURE0);

    pp := img.BITMAP.RawImage.Data;

    glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA, img.Width, img.Height, 0, GL_BGRA,
      GL_UNSIGNED_BYTE, pp);

    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);

    img.LoadFromFile(assetsfolder + 'shieldedtarget.png');

    glBindTexture(GL_TEXTURE_2D, ftextures.shielded);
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

  healthbar := t_health_bar.Create;
  healthbar.Width := Width;
  healthbar.Height := 0.05;
  healthbar.y := (-(Height / 2)) - (healthbar.Height / 2);

  self.addChild(healthbar);

  max_health := 100;
  health := 100;
end;

destructor TTarget.Destroy;
begin
  Dec(instances);
  if instances = 0 then
    glDeleteTextures(2, @ftextures);

  if healthbar <> nil then
    FreeAndNil(healthbar);

  inherited Destroy;
end;

end.
