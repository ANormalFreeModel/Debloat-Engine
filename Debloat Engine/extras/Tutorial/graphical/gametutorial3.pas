unit GameTutorial3;

{$mode objfpc}{$H+}

interface

uses
  Windows, Classes, SysUtils, gamepanel, guitextobject, staticguiobject, gamebase,
  target, bullet, Dialogs, Graphics, playerwithhealth, Math, gl, glext, glu,
  gamecube, platformenemy, platformplayer;

type

  Tdoor = class(TObject)
  private
    w: single;
    h: single;

    fx, fy: single;
    flocked: boolean;
    door: t_static_gui_object;
    lock: t_static_gui_object;
  public
    function isinside(_x, _y: single): boolean;
    procedure render;
    constructor Create;
    destructor Destroy; override;
    property locked: boolean read flocked write flocked;
    property x: single read fx write fx;
    property y: single read fy write fy;
  end;

  t_game3 = class(t_game_base)
  private
    fpanel: t_game_panel;
    pplayer: t_platform_player;
    platforms: array of t_game_cube;
    enemies: array of t_platform_enemy;

    info: tgui_text_object;
    infobutton: t_static_gui_object;

    pausescreen: tgui_text_object;
    pausebutton: t_static_gui_object;

    door: Tdoor;

    gametime: qword;

    walkdirection: single;

    jumpkeydown: boolean;
    yvelocity: single;
    falling: boolean;

    fuckplayer: boolean;
    fuckplayertime: qword;

    procedure fuckplayercode;

    function pauseclick(Sender: TObject): boolean;
    function info_popup(Sender: TObject): boolean;
    function hide_info(Sender: TObject): boolean;
    procedure spawn_player;
    procedure resetgame;
  public
    greencount: integer;
    procedure gametick(currentTime: qword; diff: integer); override;
    procedure render; override;
    function key_handler(t_game_panel: TObject; keventtype: integer; Key: word;
      Shift: TShiftState): boolean; override;
    constructor Create(p: t_game_panel);
    destructor Destroy; override;
  end;

implementation

uses registry;

function TDoor.isinside(_x, _y: single): boolean;
begin
  Result := (_x > x - w / 2) and (_x < x + w / 2) and (_y > y - h / 2) and
    (_y < y + h / 2);
end;

procedure TDoor.render;
begin
  door.x := fx;
  door.y := fy;
  lock.x := fx;
  lock.y := fy;

  door.render;
  if flocked then lock.render;
end;

destructor TDoor.Destroy;
begin
  FreeAndNil(door);
  FreeAndNil(lock);
  inherited Destroy;
end;

constructor TDoor.Create;
begin
  flocked := True;
  w := 0.08;
  h := 0.18;
  door := t_static_gui_object.Create(nil, 'door.png', h, w);
  lock := t_static_gui_object.Create(nil, 'lock.png', h, w);

  door.rotationpoint.x := 0;
  door.rotationpoint.y := 0;

  lock.rotationpoint.x := 0;
  lock.rotationpoint.y := 0;

  x := 1 - (w / 2);
  y := 1 - (h / 2) - 0.05;
end;

function t_game3.key_handler(t_game_panel: TObject; keventtype: integer;
  Key: word; Shift: TShiftState): boolean;
var
  x: boolean;
  i: integer;
  bulletpos: integer;
  ct: qword;
begin
  if (pplayer = nil) or (pplayer.blownup) then exit;

  if is_key_down(VK_W) and is_key_down(VK_I) and is_key_down(VK_N) then
  begin
    usedcheats := True;
    for i := 0 to length(enemies) - 1 do
      enemies[i].explode;

    door.locked := False;
    exit;
  end;

  if is_key_down(VK_D) and is_key_down(VK_I) and is_key_down(VK_E) then
  begin
    pplayer.explode;
    exit;
  end;

  if is_key_down(VK_F) and is_key_down(VK_C) and is_key_down(VK_K) then
  begin
    door.locked := False;
    fuckplayer := True;
    fuckplayertime := gametime;
    exit;
  end;

  if keventtype = 0 then
  begin
    ct := GetTickCount64;

    case key of
      VK_P: pauseclick(nil);
      VK_LEFT, VK_A: if walkdirection >= 0 then walkdirection := -0.1;
      VK_RIGHT, VK_D: if walkdirection <= 0 then walkdirection := 0.1;
      VK_SPACE, VK_W, VK_UP:
      begin
        jumpkeydown := True;
        if not falling then
        begin
          yvelocity := 1.45;
        end;
      end;
    end;

  end
  else
  begin
    case key of
      VK_LEFT, VK_A: if walkdirection < 0 then walkdirection := 0;
      VK_RIGHT, VK_D: if walkdirection > 0 then walkdirection := 0;
      VK_SPACE, VK_W, VK_UP:
      begin
        jumpkeydown := False;
      end;
    end;
  end;

  Result := False;
end;

procedure t_game3.render;
var
  i: integer;
begin
  for i := 0 to length(platforms) - 1 do
    platforms[i].render;

  if info <> nil then
    info.render
  else
  begin
    if infobutton <> nil then
      infobutton.render;
  end;

  pausebutton.render;
  if pausescreen <> nil then
    pausescreen.render;

  if pplayer <> nil then
    pplayer.render;

  for i := 0 to length(enemies) - 1 do
  begin
    if enemies[i] <> nil then
      enemies[i].render;
  end;

  if door <> nil then
    door.render;
end;

procedure t_game3.fuckplayercode;
var
  t: qword;
  pos: single;

  targetx, targety: single;

  distance: single;
begin
  t := gametime - fuckplayertime;
  pos := t / 2000;

  if length(enemies) >= 3 then
  begin
    if enemies[0] <> nil then
    begin

      targetx := door.x - (door.w / 2) - (enemies[0].Width / 2);

      if pos >= 1 then
      begin
        enemies[0].rotation := 360 - 90;
        enemies[0].x := targetx;
      end
      else
      begin
        enemies[0].rotation := 360 - (90 * pos);

        distance := targetx - enemies[0].x;
        enemies[0].x := enemies[0].x + distance * pos;
      end;
    end;

    if enemies[1] <> nil then
    begin

      targetx := door.x - (door.w / 2) - (enemies[0].Width / 2);
      targety := enemies[0].y - (enemies[0].Height / 2) - (enemies[1].Height / 2);
      if pos >= 1 then
      begin
        enemies[1].rotation := 360 - 90;
        enemies[1].x := targetx;
        enemies[1].y := targety;
      end
      else
      begin
        enemies[1].rotation := 360 - (90 * pos);
        distance := targetx - enemies[1].x;
        enemies[1].x := enemies[1].x + distance * pos;

        distance := targety - enemies[1].y;
        enemies[1].y := enemies[1].y + distance * pos;
      end;
    end;

    if enemies[2] <> nil then
    begin

      targetx := door.x;
      targety := door.y - (door.h / 2) - (enemies[2].Width / 2);

      if pos >= 1 then
      begin
        enemies[2].x := targetx;
        enemies[2].y := targety;
      end
      else
      begin
        distance := targetx - enemies[2].x;
        enemies[2].x := enemies[2].x + distance * pos;

        distance := targety - enemies[2].y;
        enemies[2].y := enemies[2].y + distance * pos;
      end;
    end;

  end;
end;

procedure t_game3.gametick(currentTime: qword; diff: integer);
var
  i, j: integer;
  oldx, oldy: single;
  newx, newy: single;
  oldplayerfeet, newplayerfeet: single;
  platformwalky: single;
begin
  if not ticking then exit;

  if pausescreen <> nil then
    exit;

  Inc(gametime, diff);

  oldx := pplayer.x;
  oldy := pplayer.y;

  newy := pplayer.y - (yvelocity * (diff / 1000));

  oldplayerfeet := oldy + pplayer.Height / 2;
  newplayerfeet := newy + pplayer.Height / 2;

  pplayer.y := newy;
  if yvelocity < 0 then
  begin

    for i := 0 to length(platforms) - 1 do
    begin
      platformwalky := platforms[i].y - (platforms[i].Height / 2);
      if (oldplayerfeet <= platformwalky) and (newplayerfeet >= platformwalky) then
      begin

        if (pplayer.x > platforms[i].x - platforms[i].Width / 2) and
          (pplayer.x < platforms[i].x + platforms[i].Width / 2) then
        begin

          if platforms[i].color.g = 0 then
            Inc(greencount);

          platforms[i].color.r := 0;
          platforms[i].color.g := 1;

          falling := False;
          yvelocity := 0;
          pplayer.y := platformwalky - pplayer.Height / 2;
          break;
        end;
      end;
    end;
  end;

  if yvelocity <> 0 then
    falling := True;

  if jumpkeydown and not falling then
  begin
    yvelocity := 1.45;
  end
  else
    yvelocity := yvelocity - 0.1;

  if walkdirection <> 0 then
    walkdirection := walkdirection * 1.035;

  if walkdirection < -0.7 then walkdirection := -0.7;
  if walkdirection > 0.7 then walkdirection := 0.7;

  if (pplayer <> nil) and (walkdirection <> 0) then
  begin
    pplayer.x := pplayer.x + (walkdirection * (diff / 1000));

  end;

  if pplayer.x > (1 - pplayer.Width / 2) then pplayer.x := (1 - pplayer.Width / 2);
  if pplayer.x < (-1 + pplayer.Width / 2) then pplayer.x := (-1 + pplayer.Width / 2);

  if fuckplayer then
    fuckplayercode
  else
  begin
    for i := 0 to length(enemies) - 1 do
    begin
      if enemies[i] <> nil then
        enemies[i].travel(diff);
    end;
  end;

  for i := 0 to length(enemies) - 1 do
  begin
    if (enemies[i] <> nil) then
    begin
      if (not enemies[i].exploding) and enemies[i].check_collision(pplayer) then
        pplayer.explode;

      if enemies[i].blownup then
        FreeAndNil(enemies[i]);
    end;
  end;

  if (door.locked) and (greencount >= length(platforms)) then
  begin
    door.locked := False;
    fuckplayer := True;
    fuckplayertime := gametime;
  end;

  if (pplayer <> nil) and (not pplayer.exploding) and (not door.locked) and
    door.isinside(pplayer.x, pplayer.y) then
  begin
    ticking := False;
    ShowMessage('well done');
    with tregistry.Create do
    begin
      if OpenKey('\Software\Debloat Engine\GTutorial', True) then
        WriteBool('This does not count as a solution for tutorial 3', True);

      Free;
    end;
    gamewon;
  end;

  if (pplayer <> nil) and (pplayer.blownup) then
  begin

    FreeAndNil(pplayer);
    resetgame;
  end;
end;

function t_game3.pauseclick(Sender: TObject): boolean;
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

function t_game3.info_popup(Sender: TObject): boolean;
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
  info.Text := 'Step 3:'#13#10 + 'Mark all platforms green to'#13#10 +
    'unlock the door'#13#10 + ' '#13#10 +
    'Beware: Enemies are 1 hit kill'#13#10 + '        (and bad losers)'#13#10 +
    ' '#13#10 + ' '#13#10 + 'Have fun!'#13#10 +
    ' '#13#10 + 'Hint: There are multiple solutions'#13#10 +
    ' e.g: Find collisiton detect with '#13#10 +
    '      enemies, or teleport, or fly'#13#10 + '      or ....'#13#10;

  info.OnClick := @hide_info;
  Result := True;
end;

function t_game3.hide_info(Sender: TObject): boolean;
begin
  FreeAndNil(info);
  Result := True;
end;

procedure t_game3.spawn_player;
begin
  if pplayer = nil then
    pplayer := t_platform_player.Create;

  pplayer.x := -1 + 0.1;
  pplayer.y := 1 - 0.05 - 0.15 / 2;
end;

procedure t_game3.resetgame;
var
  i: integer;
begin
  spawn_player;

  if length(platforms) < 12 then
    setlength(platforms, 12);

  for i := 0 to length(platforms) - 1 do
  begin
    if platforms[i] = nil then
      platforms[i] := t_game_cube.Create;

    platforms[i].color.b := 0;
    platforms[i].color.r := 0.8;
    platforms[i].color.g := 0;
  end;

  platforms[0].Width := 2;
  platforms[0].Height := 0.05;
  platforms[0].x := 0;
  platforms[0].y := 0.975;

  platforms[1].Width := 0.3;
  platforms[1].Height := 0.05;
  platforms[1].x := -0.4;
  platforms[1].y := 0.7;

  platforms[2].Width := 0.3;
  platforms[2].Height := 0.05;
  platforms[2].x := 0.1;
  platforms[2].y := 0.7;

  platforms[3].Width := 0.2;
  platforms[3].Height := 0.05;
  platforms[3].x := 0;
  platforms[3].y := 0.42;

  platforms[4].Width := 0.2;
  platforms[4].Height := 0.05;
  platforms[4].x := 0.4;
  platforms[4].y := 0.2;

  platforms[5].Width := 0.2;
  platforms[5].Height := 0.05;
  platforms[5].x := 0.6;
  platforms[5].y := -0.05;

  platforms[6].Width := 0.4;
  platforms[6].Height := 0.05;
  platforms[6].x := 0.75;
  platforms[6].y := -0.3;

  platforms[7].Width := 0.1;
  platforms[7].Height := 0.05;
  platforms[7].x := 0.0;
  platforms[7].y := -0.3;

  platforms[8].Width := 0.4;
  platforms[8].Height := 0.05;
  platforms[8].x := -0.3;
  platforms[8].y := -0.5;

  platforms[9].Width := 0.2;
  platforms[9].Height := 0.05;
  platforms[9].x := -0.4;
  platforms[9].y := -0.7;

  platforms[10].Width := 0.2;
  platforms[10].Height := 0.05;
  platforms[10].x := -0.8;
  platforms[10].y := -0.7;

  platforms[11].Width := 0.1;
  platforms[11].Height := 0.05;
  platforms[11].x := -0.8;
  platforms[11].y := 0;

  fuckplayer := False;

  if length(enemies) < 3 then
    setlength(enemies, 3);

  if enemies[0] = nil then
    enemies[0] := t_platform_enemy.Create;

  enemies[0].x := -0.5;
  enemies[0].y := 1 - enemies[0].Height / 2 - platforms[0].Height;
  enemies[0].minx := -0.6;
  enemies[0].maxx := 0 - enemies[0].Width / 2;
  enemies[0].rotation := 0;

  if enemies[1] = nil then
    enemies[1] := t_platform_enemy.Create;

  enemies[1].x := 0 + enemies[0].Width / 2;
  enemies[1].y := 1 - enemies[1].Height / 2 - platforms[2].Height;
  enemies[1].minx := 0;
  enemies[1].maxx := 0.9;
  enemies[1].rotation := 0;

  if enemies[2] = nil then
    enemies[2] := t_platform_enemy.Create;

  enemies[2].x := 0 + enemies[0].Width / 2;
  enemies[2].y := platforms[8].y - (enemies[2].Height / 2) - (platforms[8].Height / 2);
  enemies[2].minx := platforms[8].x - platforms[8].Width / 2;
  enemies[2].maxx := platforms[8].x + platforms[8].Width / 2;
  enemies[2].speed := enemies[1].speed / 2;

  greencount := 0;

  door.locked := True;
end;

destructor t_game3.Destroy;
begin
  if pplayer <> nil then
    FreeAndNil(pplayer);

  if infobutton <> nil then
    FreeAndNil(infobutton);

  if info <> nil then
    FreeAndNil(info);

  inherited Destroy;
end;

constructor t_game3.Create(p: t_game_panel);
var
  i: integer;
begin
  fpanel := p;

  infobutton := t_static_gui_object.Create(p, 'infobutton.png', 0.1, 0.1);
  infobutton.rotationpoint.y := 1;
  infobutton.x := -1;
  infobutton.y := 1 - 0.05;
  infobutton.OnClick := @info_popup;

  pausebutton := t_static_gui_object.Create(p, 'pausebutton.png', 0.1, 0.1);
  pausebutton.rotationpoint.y := 1;
  pausebutton.x := -1 + 0.1;
  pausebutton.y := 1 - 0.05;
  pausebutton.OnClick := @pauseclick;

  door := Tdoor.Create;

  resetgame;

  info_popup(infobutton);
  ticking := True;

end;

end.
