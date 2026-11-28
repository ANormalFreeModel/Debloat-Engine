unit newSpeedButton;

{$mode objfpc}{$H+}

interface

uses
  jwawindows, Windows, Classes, SysUtils, Controls, StdCtrls, Buttons;

type
  t_new_speed_button = class(TSpeedButton)
  private
    darkmode: boolean;
  protected
    procedure PaintBackground(var PaintRect: TRect); override;
    procedure SetParent(NewParent: TWinControl); override;
  public
  end;

implementation

uses betterControls, Themes, Graphics;

procedure t_new_speed_button.PaintBackground(var PaintRect: TRect);
begin
  if should_apps_use_dark_mode and darkmode then
  begin
    case FState of
      bsUp: Canvas.Brush.Color := Color;
      bsDisabled: Canvas.brush.Color := Color xor $aaaaaa;
      bsHot: Canvas.Brush.Color := incColor(color, 15);
      bsDown: Canvas.Brush.Color := incColor(color, 32);
    end;

    Canvas.FillRect(PaintRect);
    canvas.pen.color := color xor $aaaaaa;
    Canvas.Rectangle(PaintRect);
  end
  else
    inherited PaintBackground(paintrect);
end;

procedure t_new_speed_button.SetParent(NewParent: TWinControl);
begin
  inherited SetParent(newparent);

  if (NewParent <> nil) and should_apps_use_dark_mode then
  begin
    darkmode := True;
    color := ColorSet.TextBackground;
  end;
end;

end.
