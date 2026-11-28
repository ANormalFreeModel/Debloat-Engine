unit GameTutorial1;

{$mode objfpc}{$H+}

interface

uses
  Windows, Classes, SysUtils, gamepanel, guitextobject, staticguiobject, gamebase, player,
  target, bullet, Dialogs, Graphics;

type
  t_game1 = class(t_game_base)
  private
    fpanel: t_game_panel;
    player: TPlayer;

    target: Ttarget;
    bullets: array[0..4] of t_bullet;

    reloading: qword;
    reloadingtargetstarthp: integer;
    shotsfired: integer;

    lastshot: qword;
    rotatedirection: single;

    status: tgui_text_object;

    info: tgui_text_object;
    infobutton: t_static_gui_object;

    function info_popup(Sender: TObject): boolean;
    function hide_info(Sender: TObject): boolean;
  public
    procedure gametick(currentTime: qword; diff: integer); override;
    procedure render; override;
    function key_handler(t_game_panel: TObject; keventtype: integer; Key: word;
      Shift: TShiftState): boolean; override;
    constructor Create(p: t_game_panel);
    destructor Destroy; override;
  end;

implementation

uses registry;

function t_game1.key_handler(t_game_panel: TObject; keventtype: integer;
  Key: word; Shift: TShiftState): boolean;
var
  x: boolean;
  i: integer;
  ct: qword;
begin
  if is_key_down(VK_W) and is_key_down(VK_I) and is_key_down(VK_N) then
  begin
    usedcheats := True;
    if target <> nil then
      target.explode;

    exit;
  end;

  if keventtype = 0 then
  begin
    ct := GetTickCount64;

    if key = vk_space then
    begin
      if reloading <> 0 then exit;

      if ct < lastshot + 100 then exit;

      x := False;
      for i := 0 to 4 do
        if bullets[i] = nil then
        begin

          bullets[i] := t_bullet.Create(player);
          bullets[i].x := player.x;
          bullets[i].y := player.y;
          bullets[i].rotation := player.rotation;
          x := True;
          Inc(shotsfired);
          lastshot := ct;

          status.Text := format('Ammo till reload:'#13#10'%d', [5 - shotsfired]);

          if shotsfired = 5 then
          begin

            reloading := ct;

            if target <> nil then
            begin
              reloadingtargetstarthp := target.health;
              target.shielded := True;
            end;

            status.Text := '<RELOADING>';
            shotsfired := 0;

          end;
          break;
        end;

    end
    else
    begin
      case key of
        VK_LEFT, VK_A: if RotateDirection >= 0 then rotatedirection := -0.1;
        VK_RIGHT, VK_D: if RotateDirection <= 0 then rotatedirection := +0.1;

      end;
    end;
  end
  else
  begin
    case key of
      VK_LEFT, VK_A: if RotateDirection < 0 then rotatedirection := 0;
      VK_RIGHT, VK_D: if RotateDirection > 0 then rotatedirection := 0;
    end;
  end;
  Result := False;
end;

procedure t_game1.render;
var
  i: integer;
begin
  player.render;
  if target <> nil then
    target.render;

  for i := 0 to 4 do
    if bullets[i] <> nil then
      bullets[i].render;

  if info <> nil then
    info.render
  else
  begin
    if infobutton <> nil then
      infobutton.render;
  end;

  status.render;
end;

procedure t_game1.gametick(currentTime: qword; diff: integer);
var
  i: integer;
begin
  if not ticking then exit;

  if reloading <> 0 then
  begin
    if target <> nil then
      target.health := reloadingtargetstarthp + trunc((currenttime - reloading) / 2000 *
        (100 - reloadingtargetstarthp));

    if currenttime > (reloading + 2000) then
    begin
      status.Text := 'Ammo till reload:'#13#10'5';
      reloading := 0;

      target.health := 100;
      target.shielded := False;
    end;
  end;

  if player <> nil then
  begin
    player.rotation := player.rotation + rotatedirection * diff;
  end;

  for i := 0 to 4 do
    if bullets[i] <> nil then
    begin
      bullets[i].travel(diff);

      if (target <> nil) and (not target.isdead) and bullets[i].check_collision(target) then
      begin
        if reloading = 0 then
          target.health := target.health - 24;

        if target.health <= 0 then
          target.explode;

        FreeAndNil(bullets[i]);
      end;

      if (bullets[i] <> nil) and ((bullets[i].x > 1) or (bullets[i].y > 1) or
        (bullets[i].x < -1) or (bullets[i].y < -1)) then
      begin
        FreeAndNil(bullets[i]);

      end;
    end;

  if (target <> nil) and target.isdead and (target.blownup) then
  begin
    FreeAndNil(target);

    ticking := False;
    ShowMessage('well done');

    with tregistry.Create do
    begin
      if OpenKey('\Software\Debloat Engine\GTutorial', True) then
        WriteBool('This does not count as a solution for tutorial 1', True);

      Free;
    end;

    gamewon();
  end;
end;

function t_game1.info_popup(Sender: TObject): boolean;
begin
  if info <> nil then exit(False);

  info := tgui_text_object.Create(fpanel);
  info.first_text_becomes_min_width := True;
  info.Width := 0.8;
  info.Height := 0.8;
  info.x := 0;
  info.y := 0;
  info.rotationpoint.x := 0;
  info.rotationpoint.y := 0;
  info.color := clBlack;
  info.bcolor := clWhite;
  info.backgroundAlpha := 190;
  info.font.Size := 9;
  info.Text := 'Step 1:'#13#10'Every 5 shots you have to reload,'#13#10'after which the target will heal'#13#10'Try to find a way to destroy the target'#13#10' '#13#10'(Click to hide)';

  info.OnClick := @hide_info;
  Result := True;
end;

function t_game1.hide_info(Sender: TObject): boolean;
begin
  FreeAndNil(info);
  Result := True;
end;

destructor t_game1.Destroy;
begin
  if player <> nil then
    FreeAndNil(player);

  if target <> nil then
    FreeAndNil(target);

  if status <> nil then
    FreeAndNil(status);

  if infobutton <> nil then
    FreeAndNil(infobutton);

  if info <> nil then
    FreeAndNil(info);

  inherited Destroy;
end;

constructor t_game1.Create(p: t_game_panel);
begin
  fpanel := p;
  player := tplayer.Create;
  player.x := 0;
  player.y := 0.8;

  target := TTarget.Create;
  target.x := 0;
  target.y := -0.8;
  target.health := 100;

  status := tgui_text_object.Create;
  status.first_text_becomes_min_width := True;
  status.font.Size := 78;

  status.Width := 0.4;
  status.Height := 0.3;
  status.x := 1 - status.Width;
  status.y := 1 - status.Height;

  status.textalignment := taCenter;
  status.first_text_becomes_min_width := True;
  status.color := clred;
  status.bcolor := clgreen;

  status.Text := 'Ammo till reload:'#13#10'5';

  infobutton := t_static_gui_object.Create(p, 'infobutton.png', 0.1, 0.1);
  infobutton.rotationpoint.y := 1;
  infobutton.x := -1;
  infobutton.y := 1;

  infobutton.OnClick := @info_popup;
  info_popup(infobutton);

  ticking := True;

end;

end.
