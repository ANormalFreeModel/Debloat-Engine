unit newCheckbox;

{$mode objfpc}{$H+}

interface

uses
  jwawindows, Windows, Classes, SysUtils, StdCtrls, LCLType, Graphics, LMessages,
  Controls, BetterControlColorSet;

type
  t_new_check_box = class(StdCtrls.TCheckBox)
  private
    painted: boolean;
    fCanvas: TCanvas;
    f_custom_draw: boolean;
    fOnPaint: TNotifyEvent;
    autosizewidth: integer;
    procedure pp(var msg: TMessage); message WM_NOTIFY;

  protected
    procedure default_custom_paint;
    procedure CreateParams(var Params: TCreateParams); override;
    procedure WMPaint(var Msg: TLMPaint); message LM_PAINT;
    procedure PaintWindow(DC: HDC); override;
    procedure FontChanged(Sender: TObject); override;
    procedure MouseMove(Shift: TShiftState; X, Y: integer); override;
  public
    procedure GetPreferredSize(var PreferredWidth, PreferredHeight: integer;
      Raw: boolean = False; WithThemeSpace: boolean = True); override;
  published
  end;

implementation

uses Forms, win32proc, betterControls;

procedure t_new_check_box.GetPreferredSize(var PreferredWidth, PreferredHeight: integer;
  Raw: boolean = False; WithThemeSpace: boolean = True);
var
  r: trect;
  x: integer;
  dpiscale: single;
  w, h: integer;
begin
  inherited GetPreferredSize(PreferredWidth, PreferredHeight, Raw, WithThemeSpace);

  if should_apps_use_dark_mode and (font <> nil) then
  begin
    if fcanvas = nil then
    begin
      fcanvas := TControlCanvas.Create;
      TControlCanvas(FCanvas).Control := Self;

    end;

    dpiscale := Screen.PixelsPerInch / 96;
    fcanvas.font := font;
    r := rect(trunc(dpiscale) - 1, trunc(3 * dpiscale), (trunc(dpiscale) - 1) * 2 + PreferredHeight - trunc(
      (3 * dpiscale) * 2), (trunc(dpiscale) - 1) + PreferredHeight - trunc((3 * dpiscale)));
    x := r.right + trunc(3 * dpiscale);

    MeasureTextForWnd(Handle, Text, w, h);
    x := x + w;

    PreferredWidth := x + 4;
  end;

end;

procedure t_new_check_box.pp(var msg: TMessage);
var
  p1: LPNMHDR;
begin
  p1 := LPNMHDR(msg.lparam);
  if p1^.code = UINT(NM_CUSTOMDRAW) then
  begin
    asm
      NOP
    end;

  end;
end;

procedure t_new_check_box.MouseMove(Shift: TShiftState; X, Y: integer);
begin
  painted := False;

  inherited MouseMove(shift, x, y);
  if should_apps_use_dark_mode then
  begin
    if not painted then
      repaint;
  end;
end;

procedure t_new_check_box.FontChanged(Sender: TObject);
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

procedure t_new_check_box.PaintWindow(DC: HDC);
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
    inherited PaintWindow(DC);
end;

procedure t_new_check_box.default_custom_paint;
var
  ts: TTextStyle;
  face_color: TColor;
  r: trect;

  dpiscale: single;

  x: integer;
begin
  if fcanvas.Handle <> 0 then
  begin
    face_color := parent.color;

    fcanvas.brush.style := bsSolid;
    fcanvas.brush.color := face_color;
    fcanvas.Clear;
    fcanvas.font.size := font.size;

    fcanvas.pen.Width := 1;
    if Enabled then
    begin
      fcanvas.pen.color := colorset.checkbox_check_mark_color;
      fcanvas.brush.color := colorset.checkbox_fill_color;
    end
    else
    begin
      fcanvas.pen.color := colorset.inactive_checkbox_check_mark_color;
      fcanvas.brush.color := colorset.inactive_checkbox_fill_color;
    end;

    dpiscale := Screen.PixelsPerInch / 96;

    fcanvas.pen.Width := trunc(1 * dpiscale);
    fcanvas.Pen.JoinStyle := pjsBevel;

    r := rect(trunc(dpiscale) - 1, trunc(3 * dpiscale), (trunc(dpiscale) - 1) * 2 + clientheight - trunc(
      (3 * dpiscale) * 2), (trunc(dpiscale) - 1) + clientheight - trunc((3 * dpiscale)));

    fcanvas.Rectangle(r);

    case state of
      cbChecked:
      begin
        fCanvas.Pen.Width := 2;

        fCanvas.PenPos := point(r.left + trunc(1.5 * dpiscale), r.top + (r.Height div 2) -
          (trunc(dpiscale) - 1));
        fcanvas.LineTo(r.left + (r.Width div 3), r.Bottom - trunc(4 * dpiscale));
        fcanvas.LineTo(r.right - trunc(2 * dpiscale), r.top + trunc(2 * dpiscale));

      end;

      cbUnchecked:
      begin

      end;

      cbGrayed:
      begin
        fCanvas.Pen.Width := 1;
        fcanvas.brush.color := fcanvas.pen.color;
        fcanvas.FillRect(r.Left + r.Width div 4, r.top + r.Height div 4,
          r.Right - r.Width div 4 - (trunc(dpiscale) - 1), r.Bottom - r.Height div 4 - (trunc(dpiscale) - 1));
      end;
    end;

    if Enabled then
      fcanvas.font.color := colorset.FontColor
    else
      fcanvas.font.color := colorset.inactive_font_color;

    ts := fcanvas.TextStyle;
    ts.Alignment := taLeftJustify;

    x := r.right + trunc(3 * dpiscale);

    fcanvas.TextRect(rect(0, 0, Width - 4, Height), x, (Height div 2) -
      (fcanvas.TextHeight(Caption) div 2), Caption, ts);

    autosizewidth := x + fcanvas.TextHeight(Caption) + 4;

    if self.Focused then
      fcanvas.DrawFocusRect(rect(x, 2, x + fcanvas.TextWidth(Caption), Height - 2));
  end;
end;

procedure t_new_check_box.WMPaint(var Msg: TLMPaint);
begin
  if should_apps_use_dark_mode then
  begin
    if (csDestroying in ComponentState) or (not HandleAllocated) then exit;

    if f_custom_draw or global_custom_draw then Include(FControlState, csCustomPaint);
    inherited WMPaint(msg);
    if f_custom_draw or global_custom_draw then Exclude(FControlState, csCustomPaint);
  end
  else
    inherited WMPaint(msg);
end;

procedure t_new_check_box.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  if should_apps_use_dark_mode then
  begin
    if fcanvas = nil then
      fcanvas := TControlCanvas.Create;

    TControlCanvas(FCanvas).Control := Self;

    if should_apps_use_dark_mode() then
      f_custom_draw := True;
  end;
end;

end.
