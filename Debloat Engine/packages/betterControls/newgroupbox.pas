unit newGroupBox;

{$mode objfpc}{$H+}

interface

uses
  jwawindows, Windows, Classes, SysUtils, Controls, StdCtrls, LCLType,
  lmessages, Graphics, ExtCtrls;

type
  t_new_group_box = class(TGroupBox)
  private
  protected

    procedure ChildHandlesCreated; override;
  public

  end;

function group_box_sub_class(wnd: HWND; msg: UINT; _wparam: WPARAM; _lparam: LPARAM): LRESULT; stdcall;

var
  original_group_box_handler: ptruint;

implementation

uses betterControls, WSLCLClasses, WSStdCtrls, Win32Proc, Win32Int;

type
  t_custom_group_box_helper = class helper for TCustomGroupBox
  public
    procedure paint_controls_helper(DC: HDC; First: TControl);
    function GetParentColor: boolean;
  end;

procedure t_custom_group_box_helper.paint_controls_helper(DC: HDC; First: TControl);
begin
  PaintControls(dc, First);
end;

function t_custom_group_box_helper.GetParentColor: boolean;
begin
  Result := ParentColor;
end;

function group_box_sub_class(wnd: HWND; msg: UINT; _wparam: WPARAM; _lparam: LPARAM): LRESULT; stdcall;
var
  Info: PWin32WindowInfo;
  ps: Windows.TPaintStruct;
  dc: hdc;

  c: TCanvas;

  gb: TCustomGroupBox;
  r: trect;
  h: LPNMHDR;
  i: integer;
  p: tpoint;
begin

  if msg = WM_PAINT then
  begin
    Info := GetWin32WindowInfo(wnd);
    if (info <> nil) and (info^.WinControl is TCustomGroupBox) then
    begin
      gb := TCustomGroupBox(info^.WinControl);

      dc := BeginPaint(wnd, ps);
      if dc <> 0 then
      begin
        c := tcanvas.Create;
        c.handle := dc;
        c.brush.style := bsSolid;

        if (gb.color = clDefault) and gb.getParentColor then
          c.brush.color := gb.GetRGBColorResolvingParent
        else
          c.brush.color := gb.color;

        c.Pen.color := clWindowFrame;
        c.FillRect(ps.rcPaint);

        r := rect(0, c.TextHeight('Q') div 2, gb.Width, gb.Height);
        c.brush.Style := bsClear;
        c.Rectangle(r);

        c.font.color := gb.font.color;
        c.brush.Style := bsSolid;

        c.TextOut(10, 0, gb.Caption);
        c.Free;

        if gb.ControlCount > 0 then
        begin
          p := gb.ScreenToControl(gb.ClientToScreen(point(0, 0)));
          MoveWindowOrg(dc, p.x, p.y);
          gb.paint_controls_helper(dc, gb.Controls[0]);
        end;

        EndPaint(wnd, ps);
        exit(0);
      end;

    end;

  end;

  Result := CallWindowProc(Windows.WNDPROC(original_group_box_handler), wnd, msg, _wparam, _lparam);
end;

procedure t_new_group_box.ChildHandlesCreated;
begin
  inherited ChildHandlesCreated;
  if should_apps_use_dark_mode then
  begin
    if original_group_box_handler = 0 then
      original_group_box_handler :=
        SetWindowLongPtr(handle, GWLP_WNDPROC, UINT_PTR(@group_box_sub_class))
    else
      SetWindowLongPtr(handle, GWLP_WNDPROC, UINT_PTR(@group_box_sub_class));
  end;

end;

end.
