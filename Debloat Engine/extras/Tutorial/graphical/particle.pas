unit particle;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, guiobject, gl, GLext;

type
  t_particle = class(tgui_object)
  private
    ftexture: integer;
    fwidth: single;
    fheight: single;
  protected
    function getWidth: single; override;
    function getHeight: single; override;
    procedure setWidth(w: single); override;
    procedure setHeight(h: single); override;

    function get_texture: integer; override;
  public
    constructor Create(t: integer);
  end;

implementation

procedure t_particle.setWidth(w: single);
begin
  fwidth := w;
end;

procedure t_particle.setHeight(h: single);
begin
  fheight := h;
end;

function t_particle.getWidth: single;
begin
  Result := fwidth;
end;

function t_particle.getHeight: single;
begin
  Result := fheight;
end;

function t_particle.get_texture: integer;
begin
  Result := ftexture;
end;

constructor t_particle.Create(t: integer);
begin
  fwidth := 0.1;
  fheight := 0.1;
  fTexture := t;
  inherited Create;
end;

end.
