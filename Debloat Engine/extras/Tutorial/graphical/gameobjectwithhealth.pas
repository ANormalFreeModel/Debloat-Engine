unit gameobjectwithhealth;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, renderobject, Math, gameobject, healthbar, gl, GLext;

type
  t_game_object_with_health = class(t_game_object)
  private
    f_health: integer;
    fmaxhealth: integer;
    healthbar: t_health_bar;
    f_show_healthbar: boolean;
    procedure set_show_healthbar(state: boolean);
  protected
    procedure render_relative; override;
  public
    procedure explode; override;
    function isdead: boolean;

    procedure Damage(amount: integer);
    destructor Destroy; override;
    property Health: integer read f_health write f_health;
    property max_health: integer read fMaxHealth write fMaxHealth;
    property show_healthbar: boolean read f_show_healthbar write set_show_healthbar;
  end;

implementation

function t_game_object_with_health.isdead: boolean;
begin
  Result := health <= 0;
end;

procedure t_game_object_with_health.explode;
begin
  if f_health >= 0 then
    f_health := 0;

  if healthbar <> nil then
  begin
    removeChild(healthbar);
    FreeAndNil(healthbar);
  end;
  inherited;
end;

procedure t_game_object_with_health.render_relative;
begin
  inherited;

  if healthbar <> nil then
  begin
    glRotatef(rotation, 0, 0, 0.5);
    healthbar.percentage := f_health / fmaxhealth * 100;
    healthbar.render;
  end;
end;

procedure t_game_object_with_health.set_show_healthbar(state: boolean);
begin
  f_show_healthbar := state;
  if state then
  begin
    if healthbar = nil then
      healthbar := t_health_bar.Create;

    healthbar.Width := Width;
    healthbar.Height := 0.05;
    healthbar.y := (-(Height / 2)) - (healthbar.Height / 2);
  end
  else
  begin
    if healthbar <> nil then
      FreeAndNil(healthbar);
  end;
end;

procedure t_game_object_with_health.Damage(amount: integer);
begin
  f_health := f_health - amount;
end;

destructor t_game_object_with_health.Destroy;
begin
  if healthbar <> nil then
    FreeAndNil(healthbar);

  inherited Destroy;
end;

end.
