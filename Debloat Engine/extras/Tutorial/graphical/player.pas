unit player;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, gl, glext, glu, globals, gameobject, renderobject, Graphics;

type
  TPlayer = class(t_game_object)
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
    constructor Create;
    destructor Destroy; override;
  end;

implementation

function TPlayer.getWidth: single;
begin
  Result := 0.2;
end;

function TPlayer.getHeight: single;
begin
  Result := 0.2 * 1.52;
end;

function TPlayer.get_texture: integer;
begin
  Result := ftexture;
end;

constructor TPlayer.Create;
var
  img: tpicture;
  pp: pointer;
begin
  inherited Create;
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

  end;

  Inc(instances);
end;

destructor TPlayer.Destroy;
begin
  Dec(instances);
  if instances = 0 then
    glDeleteTextures(1, @ftexture);

  inherited Destroy;
end;

end.
