unit FindDialogFix;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Dialogs;

type
  TFindDialog = class(Dialogs.TFindDialog)
  private
    FFormLeft: integer;
    FFormTop: integer;
  protected
    function get_left_fix: integer;
    procedure set_left_fix(l: integer);

    function get_top_fix: integer;
    procedure set_top_fix(t: integer);

    function get_position_fix: TPoint;
    procedure set_position_fix(p: TPoint);
  public
    property Left: integer read get_left_fix write set_left_fix;
    property Position: TPoint read get_position_fix write set_position_fix;
    property Top: integer read get_top_fix write set_top_fix;
  end;

implementation

function TFindDialog.get_left_fix: integer;
begin
  if assigned(FFindForm) then
    Result := FFindForm.Left
  else
    Result := FFormLeft;
end;

procedure TFindDialog.set_left_fix(l: integer);
begin
  FFormLeft := l;
  if Assigned(FFindForm) then FFindForm.Left := FFormLeft;
end;

function TFindDialog.get_top_fix: integer;
begin
  if assigned(FFindForm) then
    Result := FFindForm.Top
  else
    Result := FFormLeft;

end;

procedure TFindDialog.set_top_fix(t: integer);
begin
  FFormTop := t;
  if Assigned(FFindForm) then FFindForm.Top := FFormTop;
end;

function TFindDialog.get_position_fix: TPoint;
begin
  if assigned(FFindForm) then
    Result := Point(FFindForm.Left, FFindForm.Top)
  else
    Result := Point(FFormLeft, FFormTop);
end;

procedure TFindDialog.set_position_fix(p: TPoint);
begin
  FFormLeft := p.x;
  FFormTop := p.y;
  if assigned(FFindForm) then
  begin
    FFindForm.Left := FFormLeft;
    FFindForm.Top := FFormTop;
  end;
end;

end.
