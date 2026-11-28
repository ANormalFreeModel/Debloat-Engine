unit newHeaderControl;

{$mode objfpc}{$H+}

interface

uses
  jwawindows, Windows, Classes, SysUtils, Controls, StdCtrls, ComCtrls, CommCtrl;

type
  t_new_header_control = class(THeaderControl)
  private
    darkmode: boolean;
  protected
    procedure ChildHandlesCreated; override;
  public
    procedure Paint; override;
    procedure PaintSection(Index: integer); override;
  end;

implementation

uses betterControls, Graphics;

procedure t_new_header_control.Paint;
var
  r: trect;
begin
  inherited paint;

  if should_apps_use_dark_mode and darkmode then
  begin

    r := Self.GetClientRect;

    if sections.Count > 0 then
      r.left := sections[sections.Count - 1].Right;

    if r.left > clientwidth - 1 then r.left := clientwidth - 1;

    canvas.brush.color := colorset.TextBackground;
    canvas.pen.color := colorset.button_border_color;
    canvas.FillRect(r);
    canvas.Rectangle(r);
  end;

end;

procedure t_new_header_control.PaintSection(Index: integer);
var
  ARect: TRect;
  Section: THeaderSection;
  ts: TTextStyle;
begin
  if should_apps_use_dark_mode and darkmode then
  begin

    Section := Sections[Index];
    if not Section.Visible then Exit;

    if section.Right <= section.Left then
      exit;

    arect.Left := section.left;
    arect.top := 0;
    arect.Bottom := Height;
    arect.Right := section.Right;

    case section.State of
      hsNormal: canvas.brush.color := colorset.TextBackground;
      hsHot: canvas.brush.color := incColor(colorset.TextBackground, 16);
      hsPressed: canvas.brush.color := incColor(colorset.TextBackground, 32);
    end;

    canvas.pen.color := colorset.button_border_color;
    canvas.FillRect(arect);
    canvas.Rectangle(arect);

    ts := canvas.TextStyle;
    ts.Alignment := section.Alignment;
    ts.Layout := tlCenter;
    canvas.TextRect(arect, arect.left + 2, 0, section.Text, ts);

  end
  else
    inherited PaintSection(index);

end;

procedure t_new_header_control.ChildHandlesCreated;
begin
  inherited ChildHandlesCreated;
  if should_apps_use_dark_mode and (Parent <> nil) then
  begin
    if should_apps_use_dark_mode() then
      darkmode := True;
  end;
end;

end.
