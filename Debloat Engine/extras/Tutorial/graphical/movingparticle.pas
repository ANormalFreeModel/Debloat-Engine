unit movingparticle;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, gl, glu, glext, particle, Math;

type
  t_moving_particle = class(t_particle)
  public
    starttime: qword;
    speed: single;
    direction: single;
    initialx: single;
    initialy: single;
    procedure render_relative; override;
  end;

implementation

procedure t_moving_particle.render_relative;
var
  distance: single;
  d: single;
begin
  glRotatef(rotation, 0, 0, 0.5);

  distance := speed * (gettickcount64 - starttime);

  x := initialx + distance * sin(degtorad(direction));
  y := initialy + distance * -cos(degtorad(direction));

  inherited render_relative;
end;

end.
