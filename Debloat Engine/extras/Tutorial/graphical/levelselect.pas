unit LevelSelect;

{$mode objfpc}{$H+}

interface

uses
  Windows, Classes, SysUtils, gamepanel, guitextobject, staticguiobject, gamebase, player,
  target, bullet, Dialogs, Graphics;

type
  t_level_select = class(t_game_base)
  private
    fpanel: t_game_panel;
    player: TPlayer;

    target1: Ttarget;
    target2: Ttarget;
    target3: Ttarget;
    bullets: array[0..4] of t_bullet;

    lastshot: qword;
    rotatedirection: single;

    info: tgui_text_object;
    infobutton: t_static_gui_object;

    l1text, l2text, l3text: tgui_text_object;

    function info_popup(Sender: TObject): boolean;
    function hide_info(Sender: TObject): boolean;
  public
    level: integer;
    procedure gametick(currentTime: qword; diff: integer); override;
    procedure render; override;
    function key_handler(t_game_panel: TObject; keventtype: integer; Key: word;
      Shift: TShiftState): boolean; override;
    constructor Create(p: t_game_panel);
    destructor Destroy; override;
  end;

implementation

uses registry;

function t_level_select.key_handler(t_game_panel: TObject; keventtype: integer;
  Key: word; Shift: TShiftState): boolean;
var
  x: boolean;
  i: integer;
  ct: qword;
begin
  if is_key_down(VK_W) and is_key_down(VK_I) and is_key_down(VK_N) then
  begin
    ShowMessage('You lose instead!');
    ExitProcess(0);
  end;

  if keventtype = 0 then
  begin
    ct := GetTickCount64;

    if key = vk_space then
    begin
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
          lastshot := ct;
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

procedure t_level_select.render;
var
  i: integer;
begin
  player.render;
  if target1 <> nil then target1.render;
  if target2 <> nil then target2.render;
  if target3 <> nil then target3.render;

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

  if l1text <> nil then l1text.render;
  if l2text <> nil then l2text.render;
  if l3text <> nil then l3text.render;

end;

procedure t_level_select.gametick(currentTime: qword; diff: integer);
var
  i, j: integer;
begin
  if not ticking then exit;

  if player <> nil then
    player.rotation := player.rotation + rotatedirection * diff;

  for i := 0 to 4 do
    if bullets[i] <> nil then
    begin
      bullets[i].travel(diff);

      if (target1 <> nil) and (not target1.isdead) and bullets[i].check_collision(target1) then
      begin
        target1.health := target1.health - 24;

        if target1.health <= 0 then
          target1.explode;

        FreeAndNil(bullets[i]);
        continue;
      end;

      if (target2 <> nil) and (not target2.isdead) and bullets[i].check_collision(target2) then
      begin
        target2.health := target2.health - 24;

        if target2.health <= 0 then
          target2.explode;

        FreeAndNil(bullets[i]);
        continue;
      end;

      if (target3 <> nil) and (not target3.isdead) and bullets[i].check_collision(target3) then
      begin
        target3.health := target3.health - 24;

        if target3.health <= 0 then
          target3.explode;

        FreeAndNil(bullets[i]);
        continue;
      end;

      if (bullets[i] <> nil) and ((bullets[i].x > 1) or (bullets[i].y > 1) or
        (bullets[i].x < -1) or (bullets[i].y < -1)) then
      begin
        FreeAndNil(bullets[i]);

      end;
    end;

  if (target1 <> nil) and target1.isdead and (target1.blownup) then
  begin
    FreeAndNil(target1);
    level := 1;
    ticking := False;
    gamewon();
    exit;
  end;

  if (target2 <> nil) and target2.isdead and (target2.blownup) then
  begin
    FreeAndNil(target2);
    level := 2;
    ticking := False;
    gamewon();
    exit;
  end;

  if (target3 <> nil) and target3.isdead and (target3.blownup) then
  begin
    FreeAndNil(target3);
    level := 3;
    ticking := False;
    gamewon();
    exit;
  end;
end;

function t_level_select.info_popup(Sender: TObject): boolean;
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
  info.Text := 'Level Select:'#13#10'Destroy the target for the specific level.'#13#10' '#13#10'(Click to hide)';

  info.OnClick := @hide_info;
  Result := True;
end;

function t_level_select.hide_info(Sender: TObject): boolean;
begin
  FreeAndNil(info);
  Result := True;
end;

destructor t_level_select.Destroy;
begin
  if player <> nil then
    FreeAndNil(player);

  if target1 <> nil then
    FreeAndNil(target1);

  if target2 <> nil then
    FreeAndNil(target2);

  if target3 <> nil then
    FreeAndNil(target3);

  if infobutton <> nil then
    FreeAndNil(infobutton);

  if info <> nil then
    FreeAndNil(info);

  if l1text <> nil then
    l1text.Destroy;

  if l2text <> nil then
    l2text.Destroy;

  if l3text <> nil then
    l3text.Destroy;

  inherited Destroy;
end;

constructor t_level_select.Create(p: t_game_panel);
var
  reg: tregistry;
begin
  fpanel := p;
  player := tplayer.Create;
  player.x := 0;
  player.y := 0.8;

  target1 := TTarget.Create;
  target1.x := -0.4;
  target1.y := -0.8;
  target1.health := 100;

  l1text := tgui_text_object.Create(p);

  l1text.first_text_becomes_min_width := True;
  l1text.textalignment := taCenter;
  l1text.Width := target1.Width;
  l1text.Height := 0.1;
  l1text.x := target1.x;
  l1text.y := target1.y + target1.Height;
  l1text.rotationpoint.x := 0;
  l1text.rotationpoint.y := 1;
  l1text.color := clRed;
  l1text.bcolor := clBlack;
  l1text.backgroundAlpha := 190;
  l1text.font.Size := 9;
  l1text.Text := 'Level 1';

  reg := tregistry.Create;
  if reg.OpenKey('\Software\Debloat Engine\GTutorial', False) then
  begin
    if reg.ValueExists('This does not count as a solution for tutorial 1') then
    begin
      target2 := TTarget.Create;
      target2.x := 0;
      target2.y := -0.8;
      target2.health := 100;

      l2text := tgui_text_object.Create(p);
      l2text.first_text_becomes_min_width := True;
      l2text.textalignment := taCenter;
      l2text.Width := target2.Width;
      l2text.Height := 0.1;
      l2text.x := target2.x;
      l2text.y := target2.y + target2.Height;
      l2text.rotationpoint.x := 0;
      l2text.rotationpoint.y := 1;
      l2text.color := clRed;
      l2text.bcolor := clBlack;
      l2text.backgroundAlpha := 190;
      l2text.font.Size := 9;
      l2text.Text := 'Level 2';
    end;
  end;

  reg := tregistry.Create;
  if reg.OpenKey('\Software\Debloat Engine\GTutorial', False) then
  begin
    if reg.ValueExists('This does not count as a solution for tutorial 2') then
    begin
      target3 := TTarget.Create;
      target3.x := 0.4;
      target3.y := -0.8;
      target3.health := 100;

      l3text := tgui_text_object.Create(p);
      l3text.first_text_becomes_min_width := True;
      l3text.textalignment := taCenter;
      l3text.Width := target1.Width;
      l3text.Height := 0.1;
      l3text.x := target3.x;
      l3text.y := target3.y + target3.Height;
      l3text.rotationpoint.x := 0;
      l3text.rotationpoint.y := 1;
      l3text.color := clRed;
      l3text.bcolor := clBlack;
      l3text.backgroundAlpha := 190;
      l3text.font.Size := 9;
      l3text.Text := 'Level 3';
    end;
  end;

  infobutton := t_static_gui_object.Create(p, 'infobutton.png', 0.1, 0.1);
  infobutton.rotationpoint.y := 1;
  infobutton.x := -1;
  infobutton.y := 1;

  infobutton.OnClick := @info_popup;
  info_popup(infobutton);

  ticking := True;

  level := 1;

end;

end.
