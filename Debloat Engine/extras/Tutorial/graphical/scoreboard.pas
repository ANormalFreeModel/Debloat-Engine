unit scoreboard;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, guiobject, gamepanel, Controls, Graphics, gl, glu, GLext,
  guitextobject, types, Dialogs, globals;

type
  t_score_board = class(tgui_object)
  private
    instances: integer; static;
    ftexture: integer; static;

    fscore: integer;
    health: integer;

    score_text: tgui_text_object;
    procedure setScore(i: integer);
  protected
    function mhandler(Sender: TObject; meventtype: integer; Button: TMouseButton;
      Shift: TShiftState; mX, mY: integer): boolean; override;
    function get_texture: integer; override;
    function getWidth: single; override;
    function getHeight: single; override;
  public
    property score: integer read fScore write setScore;
    constructor Create(owner: t_game_panel; zpos: integer = -1);
    destructor Destroy; override;
  end;

implementation

procedure t_score_board.setScore(i: integer);
begin
  fscore := i;
  score_text.Text := IntToStr(i);
end;

function t_score_board.getWidth: single;
begin
  Result := 0.6;
end;

function t_score_board.getHeight: single;
begin
  Result := 0.4;
end;

function t_score_board.get_texture: integer;
begin
  Result := ftexture;
end;

function t_score_board.mhandler(Sender: TObject; meventtype: integer;
  Button: TMouseButton; Shift: TShiftState; mX, mY: integer): boolean;
var
  gamepos: TPointF;
  r: TRectF;
begin

  gamepos := t_game_panel(Sender).pixel_pos_to_game_pos(mx, my);

  if meventtype = 0 then
  begin
    if (gamepos.x <= x + Width) and (gamepos.y <= y + Height) and (gamepos.x >= x) and (gamepos.y >= y) then
      ShowMessage('click');
  end;

  Result := False;

end;

destructor t_score_board.Destroy;
begin
  Dec(instances);
  if instances = 0 then
    glDeleteTextures(1, @ftexture);

  score_text.Free;

  inherited Destroy;
end;

constructor t_score_board.Create(owner: t_game_panel; zpos: integer = -1);
var
  pp: pointer;
  p: TPortableNetworkGraphic;
begin
  inherited Create(owner, zpos);

  rotationpoint.x := -1;
  rotationpoint.y := -1;

  if instances = 0 then
  begin
    glGenTextures(1, @ftexture);

    p := TPortableNetworkGraphic.Create;
    p.LoadFromFile(assetsfolder + 'scoreboard.png');

    glBindTexture(GL_TEXTURE_2D, ftexture);
    glActiveTexture(GL_TEXTURE0);

    pp := p.RawImage.Data;

    glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA, p.Width, p.Height, 0, GL_BGRA, GL_UNSIGNED_BYTE, pp);

    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);

    p.Free;
  end;
  Inc(instances);

  score_text := tgui_text_object.Create(owner);
  score_text.font.Size := 16;

  score_text.Width := 0.4;
  score_text.Height := 0.07;

  score_text.textalignment := taLeft;
  score_text.first_text_becomes_min_width := True;
  score_text.Text := '1000';

  score_text.x := 0.1;
  score_text.y := 0.1;

  addChild(score_text);
end;

end.
