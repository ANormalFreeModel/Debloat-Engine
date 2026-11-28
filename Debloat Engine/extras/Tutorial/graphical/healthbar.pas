unit healthbar;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, guiobject, gl, GLext;

type
  t_health_bar = class(tgui_object)
  private
    fpercentage: single;
    w, h: single;
    fborder: single;
  protected
    procedure render_relative; override;
    function getWidth: single; override;
    function getHeight: single; override;
    procedure setWidth(nv: single); override;
    procedure setHeight(nv: single); override;
  public
    constructor Create;

    procedure render; override;
    property border: single read fborder write fborder;
    property percentage: single read fpercentage write fpercentage;
  end;

implementation

function t_health_bar.getWidth: single;
begin
  Result := w;
end;

function t_health_bar.getHeight: single;
begin
  Result := h;
end;

procedure t_health_bar.setWidth(nv: single);
begin
  w := nv;
end;

procedure t_health_bar.setHeight(nv: single);
begin
  h := nv;
end;

procedure t_health_bar.render_relative;
var
  dw, dh: single;

  ry: single;
  percentagewidth: single;
begin

  glDisable(GL_TEXTURE_2D);

  dw := w / 2;
  dh := h / 2;

  ry := -y;

  percentagewidth := (w - 2 * fborder) * ((100 - fpercentage) / 100);

  glColor3f(1, 0, 0);
  glBegin(GL_QUADS);

  glVertex2f(x + dw * -1, ry + dh * -1);

  glVertex2f(x + dw, ry + dh * -1);

  glVertex2f(x + dw, ry + dh);

  glVertex2f(x + dw * -1, ry + dh);
  glEnd();

  glColor3f(0, 0, 1);
  glBegin(GL_QUADS);

  glVertex2f(x + dw * -1 + fborder, ry + dh * -1 + fborder);

  glVertex2f(x + dw - fborder, ry + dh * -1 + fborder);

  glVertex2f(x + dw - fborder, ry + dh - fborder);

  glVertex2f(x + dw * -1 + fborder, ry + dh - fborder);
  glEnd();

  glColor3f(0, 1, 0);
  glBegin(GL_QUADS);

  glVertex2f(x + dw * -1 + fborder, ry + dh * -1 + fborder);

  glVertex2f(x + dw - fborder - percentagewidth, ry + dh * -1 + fborder);

  glVertex2f(x + dw - fborder - percentagewidth, ry + dh - fborder);

  glVertex2f(x + dw * -1 + fborder, ry + dh - fborder);
  glEnd();

  glColor4f(1, 1, 1, 1);

  glEnable(GL_TEXTURE_2D);
end;

procedure t_health_bar.render;
begin
  render_relative;
end;

constructor t_health_bar.Create;
begin
  w := 0.1;
  h := 0.1;
  fborder := 0.008;

  percentage := 50;

end;

end.
