unit newButton;

{$mode objfpc}{$H+}

interface

uses
  Windows, UxTheme, Classes, SysUtils, StdCtrls, LCLType, Graphics, LMessages, Controls;

type
  t_new_button = class(StdCtrls.TButton)
  private
    painted: boolean;
    MouseIsDown: boolean;
    fCanvas: TCanvas;
    f_custom_draw: boolean;
    fOnPaint: TNotifyEvent;

    f_face_color_disabled: TColor;
    f_face_color_up: TColor;
    f_face_color_down: TColor;
    f_face_color_hover: TColor;
    fBorderColor: TColor;
    f_inactive_border_color: TColor;
    f_inactive_font_color: TColor;
    f_pen_color_hover: TColor;

    f_dark_mode: boolean;
    function getColor: TColor;
  protected
    procedure SetColor(c: TColor); override;
    procedure default_custom_paint;
    procedure CreateParams(var Params: TCreateParams); override;
    procedure WMPaint(var Msg: TLMPaint); message LM_PAINT;
    procedure PaintWindow(DC: HDC); override;
    procedure FontChanged(Sender: TObject); override;
    procedure MouseMove(Shift: TShiftState; X, Y: integer); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: integer); override;
    procedure ChildHandlesCreated; override;
  published
  end;

implementation

uses betterControls;

procedure t_new_button.ChildHandlesCreated;
begin
  inherited ChildHandlesCreated;
  if should_apps_use_dark_mode and (Parent <> nil) then
  begin
    allow_dark_mode_for_window(handle, 1);
    SetWindowTheme(handle, 'EXPLORER', nil);
  end;
end;

function t_new_button.getColor: Tcolor;
begin
  Result := inherited color;
end;

procedure t_new_button.setColor(c: TColor);
var
  newc: longint;
  r, g, b: byte;
begin
  inherited setColor(c);

  if should_apps_use_dark_mode then
  begin

    f_face_color_up := c;

    ;
    f_face_color_disabled := clDkGray;
    fBorderColor := clActiveBorder;
    f_pen_color_hover := clBlue;
    f_inactive_border_color := clInactiveBorder;
    f_inactive_font_color := clInactiveCaption;

    if (c = clDefault) or (c = 0) then
    begin

      f_face_color_down := c;
      f_face_color_hover := clBtnHiLight;

    end
    else
    begin
      f_face_color_down := DecColor(c, 14);

      newc := ColorToRGB(c);
      r := Red(newc);
      g := Green(newc);
      b := Blue(newc);
      if r < 255 then Inc(r, 14)
      else
        r := 255;
      if g < 255 then Inc(g, 14)
      else
        g := 255;
      if b < 255 then Inc(b, 14)
      else
        b := 255;
      f_face_color_hover := RGBToColor(r, g, b);
    end;

  end;

end;

procedure t_new_button.MouseMove(Shift: TShiftState; X, Y: integer);
begin
  painted := False;

  inherited MouseMove(shift, x, y);
  if should_apps_use_dark_mode and (not painted) then
    repaint;
end;

procedure t_new_button.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: integer);
begin
  inherited mousedown(button, shift, x, y);
  MouseIsDown := True;
end;

procedure t_new_button.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: integer);
begin
  inherited MouseUp(Button, shift, x, y);
  MouseIsDown := False;
end;

procedure t_new_button.FontChanged(Sender: TObject);
begin
  if should_apps_use_dark_mode then
  begin
    if self = nil then exit;

    if fcanvas <> nil then
    begin
      fCanvas.Font.BeginUpdate;
      try
        fCanvas.Font.PixelsPerInch := Font.PixelsPerInch;
        fCanvas.Font := Font;
      finally
        fCanvas.Font.EndUpdate;
      end;
    end;

  end;
  inherited FontChanged(Sender);
end;

procedure t_new_button.PaintWindow(DC: HDC);
var
  DCChanged: boolean;
begin
  if should_apps_use_dark_mode then
  begin
    DCChanged := (not FCanvas.HandleAllocated) or (FCanvas.Handle <> DC);

    if DCChanged then
      FCanvas.Handle := DC;
    try
      default_custom_paint;
    finally
      if DCChanged then FCanvas.Handle := 0;
    end;

    painted := True;
  end
  else
    inherited paintwindow(dc);
end;

procedure t_new_button.default_custom_paint;
var
  ts: TTextStyle;
  face_color: TColor;
  GKS: TShiftState;
begin
  if fcanvas.Handle <> 0 then
  begin
    if Enabled then
    begin
      if self.MouseInClient then
      begin
        fborderColor := f_pen_color_hover;

        if MouseIsDown then
          face_color := f_face_color_down
        else
          face_color := f_face_color_hover;
      end
      else
        face_color := f_face_color_up;
    end
    else
    begin
      face_color := f_face_color_disabled;
    end;

    fcanvas.brush.style := bsSolid;
    fcanvas.brush.color := face_color;
    fcanvas.Clear;

    fcanvas.pen.Width := 1;
    if Enabled then
      fcanvas.pen.color := fBorderColor
    else
      fcanvas.pen.color := f_inactive_border_color;

    fcanvas.Rectangle(0, 0, clientwidth, clientheight);

    if Enabled then
      fcanvas.font.color := font.color
    else
      fcanvas.font.color := f_inactive_font_color;

    ts := fcanvas.TextStyle;
    ts.Alignment := taCenter;
    fcanvas.TextRect(rect(0, 0, Width, Height), 0, (Height div 2) -
      (fcanvas.TextHeight(Caption) div 2), Caption, ts);

    if self.Focused then
    begin

      fcanvas.DrawFocusRect(rect(2, 2, Width - 2, Height - 2));
    end;

  end;
end;

procedure t_new_button.WMPaint(var Msg: TLMPaint);
begin
  if should_apps_use_dark_mode then
  begin
    if (csDestroying in ComponentState) or (not HandleAllocated) then exit;

    if (not f_dark_mode) and (f_custom_draw or global_custom_draw) then
      Include(FControlState, csCustomPaint);
    inherited WMPaint(msg);
    if (not f_dark_mode) and (f_custom_draw or global_custom_draw) then
      Exclude(FControlState, csCustomPaint);

  end
  else
    inherited WMPaint(msg);

end;

procedure t_new_button.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  if should_apps_use_dark_mode then
  begin
    fcanvas := TControlCanvas.Create;
    TControlCanvas(FCanvas).Control := Self;

    FDoubleBuffered := True;
    setcolor(clDefault);
  end;

end;

end.
