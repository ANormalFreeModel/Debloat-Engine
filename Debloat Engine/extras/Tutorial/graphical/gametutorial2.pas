unit GameTutorial2;

{$mode objfpc}{$H+}

interface

uses
  Windows, Classes, SysUtils, gamepanel, guitextobject, staticguiobject, gamebase,
  target, bullet, Dialogs, Graphics, playerwithhealth, Math;

type
  t_game2 = class(t_game_base)
  private
    fpanel: t_game_panel;
    player: t_player_with_health;
    target1, target2: t_player_with_health;

    bullets: array of t_bullet;

    shotsfired: integer;

    lastshot: qword;
    rotatedirection: single;

    usemegabombs: boolean;

    speedup: boolean;
    speed: single;

    status: tgui_text_object;

    info: tgui_text_object;
    infobutton: t_static_gui_object;

    pausescreen: tgui_text_object;
    pausebutton: t_static_gui_object;

    enemytext: tgui_text_object;
    enemytext_start_time: qword;

    gametime: qword;

    function get_next_bullet_pos: integer;
    function pauseclick(Sender: TObject): boolean;
    function info_popup(Sender: TObject): boolean;
    function hide_info(Sender: TObject): boolean;
    procedure spawn_player;
    procedure spawn_target1;
    procedure spawn_target2;
  public
    procedure spawn_enemy_text;
    procedure gametick(currentTime: qword; diff: integer); override;
    procedure render; override;
    function key_handler(t_game_panel: TObject; keventtype: integer; Key: word;
      Shift: TShiftState): boolean; override;
    constructor Create(p: t_game_panel);
    destructor Destroy; override;
  end;

implementation

uses registry;

function t_game2.get_next_bullet_pos: integer;
var
  i: integer;
begin
  for i := 0 to length(bullets) - 1 do
    if bullets[i] = nil then exit(i);

  Result := length(bullets);
  if Result = 0 then
    setlength(bullets, 8)
  else
    setlength(bullets, length(bullets) * 2);
  for i := Result to length(bullets) - 1 do
    bullets[i] := nil;
end;

function t_game2.key_handler(t_game_panel: TObject; keventtype: integer;
  Key: word; Shift: TShiftState): boolean;
var
  x: boolean;
  i: integer;
  bulletpos: integer;
  ct: qword;
begin
  if is_key_down(VK_W) and is_key_down(VK_I) and is_key_down(VK_N) then
  begin
    usedcheats := True;
    target1.explode;
    target2.explode;
    exit;
  end;

  if is_key_down(VK_D) and is_key_down(VK_I) and is_key_down(VK_E) then
  begin
    rotatedirection := 0;
    player.explode;
    exit;
  end;

  if player.isdead then exit;

  if keventtype = 0 then
  begin
    ct := GetTickCount64;

    if key = vk_space then
    begin
      if ct < lastshot + 100 then exit;

      i := get_next_bullet_pos;

      bullets[i] := t_bullet.Create(player);
      bullets[i].x := player.x;
      bullets[i].y := player.y;
      bullets[i].rotation := player.rotation;
      bullets[i].damage := 1;

      lastshot := ct;

      if target1 <> nil then
        target1.rotation := ((arctan2(player.y - target1.y, player.x - target1.x)) * (180) / pi) + 90;

      if target2 <> nil then
        target2.rotation := ((arctan2(player.y - target2.y, player.x - target2.x)) * (180) / pi) + 90;

      if target1 <> nil then
      begin
        i := get_next_bullet_pos;

        bullets[i] := t_bullet.Create(target1);
        bullets[i].x := target1.x;
        bullets[i].y := target1.y;
        bullets[i].rotation := target1.rotation;
        bullets[i].damage := 2;

        if usemegabombs then
        begin
          bullets[i].speed := bullets[i].speed * 0.4;
          bullets[i].megabomb := True;
          bullets[i].damage := player.Health + 1;
        end;
      end;

      if target2 <> nil then
      begin
        i := get_next_bullet_pos;
        bullets[i] := t_bullet.Create(target2);
        bullets[i].x := target2.x;
        bullets[i].y := target2.y;
        bullets[i].rotation := target2.rotation;
        bullets[i].damage := 2;

        if usemegabombs then
        begin
          bullets[i].speed := bullets[i].speed * 0.4;
          bullets[i].megabomb := True;
          bullets[i].damage := player.Health + 1;
        end;
      end;

    end
    else
    begin
      case key of
        VK_LEFT, VK_A: if RotateDirection >= 0 then
            rotatedirection := -0.1 * (ifthen(ssShift in shift, 3, 1));
        VK_RIGHT, VK_D: if RotateDirection <= 0 then
            rotatedirection := +0.1 * (ifthen(ssShift in shift, 3, 1));
        VK_UP, VK_W: speedup := True;
        VK_DOWN, VK_S: speedup := False;
      end;
    end;
  end
  else
  begin
    case key of
      VK_LEFT, VK_A: if RotateDirection < 0 then rotatedirection := 0;
      VK_RIGHT, VK_D: if RotateDirection > 0 then rotatedirection := 0;
      vk_UP, VK_W: speedup := False;
      vk_DOWN, VK_S: speedup := False;
    end;
  end;
  Result := False;
end;

procedure t_game2.render;
var
  i: integer;
begin
  player.render;
  if target1 <> nil then
    target1.render;

  if target2 <> nil then
    target2.render;

  for i := 0 to length(bullets) - 1 do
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

  pausebutton.render;
  if pausescreen <> nil then
    pausescreen.render;

  if enemytext <> nil then
    enemytext.render;
end;

procedure t_game2.gametick(currentTime: qword; diff: integer);
var
  i, j: integer;
  megabombsecleft: integer;
begin
  if not ticking then exit;

  if pausescreen <> nil then
    exit;

  Inc(gametime, diff);

  if player <> nil then
  begin
    if speedup then
    begin
      speed := speed + 0.0001;
      if speed > 0.003 then speed := 0.003;

    end
    else
    begin
      if speed > 0 then
        speed := speed - 0.0002;

      if speed < 0 then speed := 0;
    end;

    player.rotation := player.rotation + rotatedirection * diff;
    player.x := player.x + (diff * speed) * sin(degtorad(player.rotation));
    player.y := player.y + (diff * speed) * -cos(degtorad(player.rotation));

    if player.x > 1 then player.x := 1;
    if player.x < -1 then player.x := -1;
    if player.y > 1 then player.y := 1;
    if player.y < -1 then player.y := -1;
  end;

  if target1 <> nil then
    target1.rotation := ((arctan2(player.y - target1.y, player.x - target1.x)) * (180) / pi) + 90;

  if target2 <> nil then
    target2.rotation := ((arctan2(player.y - target2.y, player.x - target2.x)) * (180) / pi) + 90;

  for i := 0 to length(bullets) - 1 do
    if bullets[i] <> nil then
    begin
      if bullets[i].megabomb then
      begin
        bullets[i].rotation := ((arctan2(player.y - bullets[i].y, player.x - bullets[i].x)) * (180) / pi) + 90;
        bullets[i].speed := bullets[i].speed + 0.00001 * (diff / 100);
      end;

      bullets[i].travel(diff);

      if bullets[i].check_collision(player) then
      begin
        player.damage(bullets[i].damage);

        if player.isdead then
        begin
          player.explode;

          for j := 0 to length(bullets) - 1 do
            FreeAndNil(bullets[j]);
        end;

        status.Text := format('Player Health: '#13#10'%d', [player.health]);

        if bullets[i] <> nil then
          FreeAndNil(bullets[i]);
      end;

      if (bullets[i] <> nil) and (not bullets[i].megabomb) and (target1 <> nil) and
        (not target1.isdead) and bullets[i].check_collision(target1) then
      begin
        target1.damage(bullets[i].damage);

        if target1.isdead then
        begin
          target1.explode;
          if (target2 <> nil) and (not target2.isdead) then
          begin
            spawn_enemy_text;
            target2.health := min(target2.health + 20, target2.max_health);
          end;
        end;

        FreeAndNil(bullets[i]);
      end;

      if (bullets[i] <> nil) and (not bullets[i].megabomb) and (target2 <> nil) and
        (not target2.isdead) and bullets[i].check_collision(target2) then
      begin
        target2.damage(bullets[i].damage);

        if target2.isdead then
        begin
          target2.explode;
          if (target1 <> nil) and (not target1.isdead) then
          begin
            spawn_enemy_text;
            target1.health := min(target1.health + 20, target1.max_health);
          end;
        end;

        FreeAndNil(bullets[i]);
      end;

      if (bullets[i] <> nil) and ((bullets[i].x > 1) or (bullets[i].y > 1) or
        (bullets[i].x < -1) or (bullets[i].y < -1)) then
      begin
        FreeAndNil(bullets[i]);
        exit;
      end;
    end;

  if enemytext <> nil then
  begin
    megabombsecleft := ceil(integer((3000 - (gametime - enemytext_start_time))) / 1000);
    enemytext.Text := 'You will pay for this!'#13#10'Activating megabombs'#13#10'' +
      IntToStr(megabombsecleft);
    if megabombsecleft < 0 then
    begin
      if target1 <> nil then
        target1.enemycharged := True;

      if target2 <> nil then
        target2.enemycharged := True;

      usemegabombs := True;
      FreeAndNil(enemytext);
    end;
  end;

  if (target1 <> nil) and target1.isdead and (target1.blownup) then
    FreeAndNil(target1);

  if (target2 <> nil) and target2.isdead and (target2.blownup) then
    FreeAndNil(target2);

  if (player <> nil) and player.isdead and (player.blownup) then
  begin

    usemegabombs := False;
    if target1 <> nil then
      target1.enemycharged := False;

    if target2 <> nil then
      target2.enemycharged := False;

    FreeAndNil(player);
    spawn_player;

    if target1 = nil then
      spawn_target1;

    target1.health := 200;

    if target2 = nil then
      spawn_target2;

    target2.health := 200;

    status.Text := format('Player Health: '#13#10'%d', [player.health]);
  end;

  if (target1 = nil) and (target2 = nil) then
  begin
    ticking := False;
    ShowMessage('well done');

    with tregistry.Create do
    begin
      if OpenKey('\Software\Debloat Engine\GTutorial', True) then
        WriteBool('This does not count as a solution for tutorial 2', True);

      Free;
    end;

    gamewon();
    exit;
  end;

end;

procedure t_game2.spawn_enemy_text;
begin
  enemytext := tgui_text_object.Create(nil);
  enemytext.first_text_becomes_min_width := True;
  enemytext.Width := 0.8;
  enemytext.Height := 0.8;
  enemytext.x := 0;
  enemytext.y := 0;
  enemytext.rotationpoint.x := 0;
  enemytext.rotationpoint.y := 0;
  enemytext.color := clRED;
  enemytext.bcolor := clWhite;
  enemytext.font.Size := 18;
  enemytext.Text := 'You will pay for this!'#13#10'Activating megabombs'#13#10'' + IntToStr(3);
  enemytext_start_time := gametime;
end;

function t_game2.pauseclick(Sender: TObject): boolean;
begin
  if pausescreen <> nil then
    FreeAndNil(pausescreen)
  else
  begin
    pausescreen := tgui_text_object.Create(fpanel);
    pausescreen.first_text_becomes_min_width := True;
    pausescreen.Width := 0.8;
    pausescreen.Height := 0.8;
    pausescreen.x := 0;
    pausescreen.y := 0;
    pausescreen.rotationpoint.x := 0;
    pausescreen.rotationpoint.y := 0;
    pausescreen.color := clRED;
    pausescreen.bcolor := clWhite;
    pausescreen.font.Size := 18;
    pausescreen.Text := '!PAUSED!';
  end;
  Result := True;
end;

function t_game2.info_popup(Sender: TObject): boolean;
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
  info.Text := 'Step 2:'#13#10 + 'These two enemies have more health'#13#10 +
    'and do more damage to you than'#13#10 +
    'you do to them. Destroy them'#13#10 + ' '#13#10 +
    'Tip/Warning: Enemy and player are related'#13#10 +
    ' '#13#10'(Click to hide)';

  info.OnClick := @hide_info;
  Result := True;
end;

function t_game2.hide_info(Sender: TObject): boolean;
begin
  FreeAndNil(info);
  Result := True;
end;

procedure t_game2.spawn_player;
begin
  player := t_player_with_health.Create(False);
  player.x := 0;
  player.y := 0.8;
  player.health := 100;
  player.max_health := 100;
end;

procedure t_game2.spawn_target1;
begin
  target1 := t_player_with_health.Create(True);
  target1.x := 0 - target1.Width - 0.005;
  target1.y := -0.8;
  target1.health := 200;
  target1.max_health := 200;
  target1.rotation := 180;
end;

procedure t_game2.spawn_target2;
begin
  target2 := t_player_with_health.Create(True);
  target2.x := target2.Width + 0.005;
  target2.y := -0.8;
  target2.health := 200;
  target2.max_health := 200;
  target2.rotation := 180;
end;

destructor t_game2.Destroy;
begin
  if player <> nil then
    FreeAndNil(player);

  if target1 <> nil then
    FreeAndNil(target1);

  if target2 <> nil then
    FreeAndNil(target2);

  if status <> nil then
    FreeAndNil(status);

  if infobutton <> nil then
    FreeAndNil(infobutton);

  if info <> nil then
    FreeAndNil(info);

  inherited Destroy;
end;

constructor t_game2.Create(p: t_game_panel);
begin
  fpanel := p;

  spawn_player;
  spawn_target1;
  spawn_target2;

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

  status.Text := 'Player Health: '#13#10'100';

  infobutton := t_static_gui_object.Create(p, 'infobutton.png', 0.1, 0.1);
  infobutton.rotationpoint.y := 1;
  infobutton.x := -1;
  infobutton.y := 1;
  infobutton.OnClick := @info_popup;

  pausebutton := t_static_gui_object.Create(p, 'pausebutton.png', 0.1, 0.1);
  pausebutton.rotationpoint.y := 1;
  pausebutton.x := -1 + 0.1;
  pausebutton.y := 1;
  pausebutton.OnClick := @pauseclick;

  info_popup(infobutton);
  ticking := True;
end;

end.
